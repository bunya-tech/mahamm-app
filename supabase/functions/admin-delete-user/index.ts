// حذف مستخدم نهائيًا من auth.users — بيتنفذ بمفتاح service role على السيرفر بس.
// الشروط: الطالب أدمن، مش بيحذف نفسه، ومش بيحذف آخر أدمن.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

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

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);

  const url = Deno.env.get('SUPABASE_URL')!;
  // Supabase بتحقن المفتاح بأكتر من اسم حسب نوع المشروع
  const pick = (...names: string[]) => {
    for (const n of names) {
      const v = Deno.env.get(n) || '';
      if (v.length > 20) return v;
    }
    return '';
  };
  let serviceKey = pick('SUPABASE_SERVICE_ROLE_KEY', 'SUPABASE_SECRET_KEY', 'SERVICE_ROLE_KEY');
  if (!serviceKey) {
    const raw = Deno.env.get('SUPABASE_SECRET_KEYS') || '';
    if (raw) {
      try {
        const o = JSON.parse(raw) as Record<string, string>;
        serviceKey = o.default || Object.values(o)[0] || '';
      } catch (_) { /* ignore */ }
    }
  }
  if (!serviceKey) {
    return json({ error: 'no_service_key', envs: ['SUPABASE_SERVICE_ROLE_KEY','SUPABASE_SECRET_KEY','SUPABASE_SECRET_KEYS','SERVICE_ROLE_KEY'].map(n=>[n, (Deno.env.get(n)||'').length]) }, 500);
  }

  const authHeader = req.headers.get('Authorization') ?? '';
  if (!authHeader.startsWith('Bearer ')) return json({ error: 'unauthorized' }, 401);

  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });

  // 1) نتأكد مين اللي بيطلب
  const { data: userData, error: userErr } = await admin.auth.getUser(authHeader.replace('Bearer ', ''));
  if (userErr || !userData?.user) return json({ error: 'unauthorized' }, 401);
  const callerId = userData.user.id;

  const { data: caller, error: callerErr } = await admin
    .from('profiles').select('id, role, full_name').eq('id', callerId).maybeSingle();
  if (callerErr) return json({ error: 'caller_lookup_failed', detail: callerErr.message }, 500);
  if (!caller) return json({ error: 'caller_not_found', serviceKeyPresent: serviceKey.length > 0 }, 403);
  if (caller.role !== 'admin') return json({ error: 'forbidden', role: caller.role }, 403);

  // 2) الهدف
  let body: { user_id?: string } = {};
  try { body = await req.json(); } catch { /* ignore */ }
  const targetId = body.user_id;
  if (!targetId) return json({ error: 'missing_user_id' }, 400);
  if (targetId === callerId) return json({ error: 'cannot_delete_self', message: 'مش مسموح تحذف حسابك انت.' }, 400);

  const { data: target, error: targetErr } = await admin
    .from('profiles').select('id, role, full_name, email').eq('id', targetId).single();
  if (targetErr || !target) return json({ error: 'not_found' }, 404);

  // 3) منع حذف آخر أدمن
  if (target.role === 'admin') {
    const { count } = await admin
      .from('profiles').select('id', { count: 'exact', head: true }).eq('role', 'admin');
    if ((count ?? 0) <= 1) return json({ error: 'last_admin', message: 'ده آخر أدمن في النظام، مينفعش يتحذف.' }, 400);
  }

  // 4) إسناد التاسكات يتحول لغير معيّن (FK on delete set null)، والملاحظات لمستخدم محذوف
  const { count: assigned } = await admin
    .from('tasks').select('id', { count: 'exact', head: true }).eq('assignee_id', targetId);

  const { error: delErr } = await admin.auth.admin.deleteUser(targetId);
  if (delErr) return json({ error: 'delete_failed', message: delErr.message }, 400);

  await admin.from('admin_audit').insert({
    actor_id: callerId,
    action: 'delete_user',
    target_id: targetId,
    details: { email: target.email, full_name: target.full_name, role: target.role, reassigned_tasks: assigned ?? 0 },
  });

  return json({ ok: true, deleted: targetId, reassigned_tasks: assigned ?? 0 });
});
