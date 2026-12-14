// حذف مستخدم نهائيًا من auth.users — بمفتاح سيرفر بس.
// الشروط: الطالب أدمن، مش بيحذف نفسه، ومش بيحذف آخر أدمن.
// ملاحظة: المشروع بيستخدم نظام المفاتيح الجديد (sb_secret_...) — فبنتكلم REST مباشرة
// بدل supabase-js، اللي بيرفض المفتاح الجديد لما يتحط في هيدر Authorization.

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });
}

function keyCandidates(): string[] {
  const out: string[] = [];
  const add = (v?: string) => {
    const k = (v || '').trim();
    if (k.length > 20 && !out.includes(k)) out.push(k);
  };
  add(Deno.env.get('SERVICE_ROLE_KEY'));
  add(Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'));
  add(Deno.env.get('SUPABASE_SECRET_KEY'));
  const raw = Deno.env.get('SUPABASE_SECRET_KEYS') || '';
  if (raw) {
    try {
      const o = JSON.parse(raw) as Record<string, string>;
      for (const v of Object.values(o)) add(v);
    } catch (_) { /* ignore */ }
  }
  // المفاتيح الجديدة الأول
  out.sort((a, b) => Number(b.startsWith('sb_secret_')) - Number(a.startsWith('sb_secret_')));
  return out;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);

  const url = (Deno.env.get('SUPABASE_URL') || '').replace(/\/$/, '');
  if (!url) return json({ error: 'no_url' }, 500);

  const authHeader = req.headers.get('Authorization') ?? '';
  if (!authHeader.startsWith('Bearer ')) return json({ error: 'unauthorized' }, 401);
  const callerToken = authHeader.slice(7).trim();

  const anonKey = (Deno.env.get('SUPABASE_ANON_KEY') || Deno.env.get('SUPABASE_PUBLISHABLE_KEY') || '').trim();

  // 1) مين اللي بيطلب — بنسأل GoTrue بالتوكن بتاعه
  const userRes = await fetch(url + '/auth/v1/user', {
    headers: { apikey: anonKey, Authorization: 'Bearer ' + callerToken },
  });
  if (!userRes.ok) return json({ error: 'unauthorized' }, 401);
  const callerUser = await userRes.json() as { id?: string };
  const callerId = callerUser.id;
  if (!callerId) return json({ error: 'unauthorized' }, 401);

  // 2) بنجرّب المفاتيح لحد ما واحد يقرا profiles بصلاحية سيرفر
  let sk = '';
  const reasons: string[] = [];
  for (const k of keyCandidates()) {
    const r = await fetch(url + '/rest/v1/profiles?select=id&limit=1', {
      headers: { apikey: k, Authorization: 'Bearer ' + k },
    });
    if (r.ok) { sk = k; break; }
    let msg = '';
    try { msg = (await r.text()).slice(0, 80); } catch (_) { msg = 'status ' + r.status; }
    reasons.push(r.status + ':' + msg);
  }
  if (!sk) return json({ error: 'no_service_key_working', reasons }, 500);

  const svc = (path: string, init: RequestInit = {}) =>
    fetch(url + path, {
      ...init,
      headers: {
        apikey: sk,
        Authorization: 'Bearer ' + sk,
        'Content-Type': 'application/json',
        ...(init.headers || {}),
      },
    });

  // 3) الطالب لازم يكون أدمن
  const cRes = await svc('/rest/v1/profiles?select=id,role,full_name&id=eq.' + callerId);
  if (!cRes.ok) return json({ error: 'caller_lookup_failed', detail: (await cRes.text()).slice(0, 120) }, 500);
  const cRows = await cRes.json() as Array<{ role?: string }>;
  const caller = cRows[0];
  if (!caller) return json({ error: 'caller_not_found' }, 403);
  if (caller.role !== 'admin') return json({ error: 'forbidden', role: caller.role }, 403);

  // 4) الهدف
  let body: { user_id?: string } = {};
  try { body = await req.json(); } catch (_) { /* ignore */ }
  const targetId = body.user_id;
  if (!targetId) return json({ error: 'missing_user_id' }, 400);
  if (targetId === callerId) return json({ error: 'cannot_delete_self', message: 'مش مسموح تحذف حسابك انت.' }, 400);

  const tRes = await svc('/rest/v1/profiles?select=id,role,full_name,email&id=eq.' + targetId);
  const tRows = await tRes.json() as Array<{ role?: string; full_name?: string; email?: string }>;
  const target = tRows[0];
  if (!target) return json({ error: 'not_found' }, 404);

  if (target.role === 'admin') {
    const aRes = await svc('/rest/v1/profiles?select=id&role=eq.admin');
    const admins = await aRes.json() as unknown[];
    if (admins.length <= 1) {
      return json({ error: 'last_admin', message: 'ده آخر أدمن في النظام، مينفعش يتحذف.' }, 400);
    }
  }

  const asRes = await svc('/rest/v1/tasks?select=id&assignee_id=eq.' + targetId);
  const assigned = asRes.ok ? (await asRes.json() as unknown[]).length : 0;

  const dRes = await svc('/auth/v1/admin/users/' + targetId, { method: 'DELETE' });
  if (!dRes.ok) {
    return json({ error: 'delete_failed', message: (await dRes.text()).slice(0, 160) }, 400);
  }

  await svc('/rest/v1/admin_audit', {
    method: 'POST',
    headers: { Prefer: 'return=minimal' },
    body: JSON.stringify({
      actor_id: callerId,
      action: 'delete_user',
      target_id: targetId,
      details: { email: target.email, full_name: target.full_name, role: target.role, reassigned_tasks: assigned },
    }),
  });

  return json({ ok: true, deleted: targetId, reassigned_tasks: assigned });
});
