const SB = 'https://iaqmatokqsuqesdtaugl.supabase.co';
const ANON = 'sb_publishable_4oIou52JAJjKPpoSl_8xwA_sGyngsCy';
const key = Object.keys(localStorage).find(k => k.includes('auth-token'));
const tok = JSON.parse(localStorage.getItem(key)).access_token;
const H = { apikey: ANON, Authorization: 'Bearer ' + tok, 'Content-Type': 'application/json' };
const out = {};
const email = 'qa.delete.' + Date.now() + '@mahamm.app';

// 1) مستخدم تجريبي
const su = await fetch(SB + '/auth/v1/signup', {
  method: 'POST',
  headers: { apikey: ANON, 'Content-Type': 'application/json' },
  body: JSON.stringify({ email, password: 'QaTest!2026' }),
});
const suj = await su.json();
out.signup = su.status;
const uid = suj.user?.id || suj.id;
out.uid = uid ? uid.slice(0, 8) : null;
if (!uid) return out;

// 2) تاسك ونحفظ إسناده الأصلي
const tr = await fetch(SB + '/rest/v1/tasks?select=id,assignee_id&limit=1', { headers: H });
const tasks = await tr.json();
out.task = tasks[0]?.id?.slice(0, 8);
const original = tasks[0]?.assignee_id ?? null;
await fetch(SB + '/rest/v1/tasks?id=eq.' + tasks[0].id, {
  method: 'PATCH', headers: H, body: JSON.stringify({ assignee_id: uid }),
});

// 3) حذف المستخدم عبر الـEdge Function
const del = await fetch(SB + '/functions/v1/admin-delete-user', {
  method: 'POST', headers: H, body: JSON.stringify({ user_id: uid }),
});
out.deleteStatus = del.status;
out.deleteBody = await del.text();

// 4) تحقق: التاسك بقت غير معيّن + سطر في admin_audit
const vr = await fetch(SB + '/rest/v1/tasks?select=assignee_id&id=eq.' + tasks[0].id, { headers: H });
const vj = await vr.json();
out.taskAssigneeAfter = vj[0] ? vj[0].assignee_id : 'missing';
const ar = await fetch(SB + '/rest/v1/admin_audit?select=action,target_id&order=created_at.desc&limit=1', { headers: H });
const aj = await ar.json();
out.audit = aj[0] || null;

// 5) نرجّع التاسك زي ما كانت
await fetch(SB + '/rest/v1/tasks?id=eq.' + tasks[0].id, {
  method: 'PATCH', headers: H, body: JSON.stringify({ assignee_id: original }),
});
out.restored = true;
return out;
