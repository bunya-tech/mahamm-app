// Supabase Edge Function: send-push
// Sends an FCM (HTTP v1) push to every device token of a user.
//
// Secrets (Edge Functions -> Secrets):
//   FCM_SERVICE_ACCOUNT = the whole Firebase service-account JSON, one line
//   (SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are injected by Supabase)
//
// Called by the on_notification_push trigger with {record: {...notifications row}}
// or manually with {"to_user":"<uuid>","title":"...","body":"...","task_id":"<uuid>"}.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.45.4';

type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
};

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? '';
const SERVICE_ROLE = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const SA: ServiceAccount = JSON.parse(Deno.env.get('FCM_SERVICE_ACCOUNT') ?? '{}');

function b64url(bytes: Uint8Array): string {
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function pemToDer(pem: string): Uint8Array {
  const body = pem
    .replace(/-----BEGIN [^-]+-----/g, '')
    .replace(/-----END [^-]+-----/g, '')
    .replace(/\s+/g, '');
  const raw = atob(body);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
  return out;
}

async function accessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const enc = new TextEncoder();
  const header = { alg: 'RS256', typ: 'JWT' };
  const claims = {
    iss: SA.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  };
  const unsigned =
    `${b64url(enc.encode(JSON.stringify(header)))}.${b64url(enc.encode(JSON.stringify(claims)))}`;
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToDer(SA.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, enc.encode(unsigned)),
  );
  const assertion = `${unsigned}.${b64url(sig)}`;
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  const json = await res.json();
  if (!json.access_token) throw new Error(`google token failed: ${JSON.stringify(json)}`);
  return json.access_token as string;
}


/// دور صاحب التوكن من الـJWT (البوابة بتتحقق من التوقيع، إحنا بس بنقرأ الـclaim).
function jwtRole(token: string): string | null {
  try {
    const payload = token.split('.')[1];
    if (!payload) return null;
    const json = JSON.parse(atob(payload.replace(/-/g, '+').replace(/_/g, '/')));
    return (json.role as string) ?? null;
  } catch {
    return null;
  }
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'POST only' }), { status: 405 });
  }

  // الدالة دي للاستخدام الداخلي بس (الترigger بيبعت بالـservice role).
  // أي حد معاه الـanon key المعلن مايقدرش يبعت إشعارات لمستخدمين.
  const authHeader = req.headers.get('Authorization') ?? '';
  const callerToken = authHeader.replace(/^Bearer\s+/i, '');
  if (jwtRole(callerToken) !== 'service_role') {
    return new Response(JSON.stringify({ error: 'forbidden' }), { status: 403 });
  }
  let body: Record<string, unknown> = {};
  try {
    body = await req.json();
  } catch {
    return new Response(JSON.stringify({ error: 'bad json' }), { status: 400 });
  }

  const record = (body.record ?? body) as Record<string, unknown>;
  const userId = (record.user_id ?? body.to_user) as string | undefined;
  const title = (record.title ?? body.title ?? 'مهامّ') as string;
  const text = (record.body ?? body.body ?? '') as string;
  const taskId = (record.task_id ?? body.task_id ?? '') as string;
  const kind = (record.kind ?? body.kind ?? 'system') as string;

  if (!userId) {
    return new Response(JSON.stringify({ error: 'user_id required' }), { status: 400 });
  }
  if (!SA.project_id || !SA.client_email || !SA.private_key) {
    return new Response(JSON.stringify({ error: 'FCM_SERVICE_ACCOUNT secret missing' }), {
      status: 500,
    });
  }

  const sb = createClient(SUPABASE_URL, SERVICE_ROLE);
  const { data: tokens, error } = await sb
    .from('device_tokens')
    .select('id, token')
    .eq('user_id', userId);
  if (error) {
    return new Response(JSON.stringify({ error: error.message }), { status: 500 });
  }
  if (!tokens || tokens.length === 0) {
    return new Response(JSON.stringify({ sent: 0, reason: 'no device tokens' }), { status: 200 });
  }

  const bearer = await accessToken();
  const endpoint =
    `https://fcm.googleapis.com/v1/projects/${SA.project_id}/messages:send`;
  const results: Array<Record<string, unknown>> = [];
  const dead: string[] = [];

  for (const row of tokens) {
    const res = await fetch(endpoint, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${bearer}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          token: row.token,
          notification: { title, body: text },
          data: { task_id: taskId, kind },
          android: {
            priority: 'high',
            notification: {
              // قناة v2: أندرويد بيتجاهل تغيير النغمة على قناة موجودة، فبنستخدم قناة جديدة
              channel_id: 'mahamm_default_v2',
              sound: 'notification_sound',
              image: 'https://bunya-tech.github.io/mahamm-app/icons/Icon-192.png',
              default_vibrate_timings: true,
              notification_priority: 'PRIORITY_HIGH',
            },
          },
        },
      }),
    });
    const out = await res.json().catch(() => ({}));
    results.push({ token: String(row.token).slice(0, 12), status: res.status, out });
    if (res.status === 404 || res.status === 400) {
      const errStatus = JSON.stringify(out);
      if (errStatus.includes('UNREGISTERED') || errStatus.includes('INVALID_ARGUMENT')) {
        dead.push(row.id as string);
      }
    }
  }

  if (dead.length) {
    await sb.from('device_tokens').delete().in('id', dead);
  }

  return new Response(JSON.stringify({ sent: results.length, dead: dead.length, results }), {
    headers: { 'Content-Type': 'application/json' },
    status: 200,
  });
});
