const SB='https://iaqmatokqsuqesdtaugl.supabase.co';
const ANON='sb_publishable_4oIou52JAJjKPpoSl_8xwA_sGyngsCy';
const k=Object.keys(localStorage).find(x=>x.includes('auth-token'));
const tok=JSON.parse(localStorage.getItem(k)).access_token;
const H={apikey:ANON,Authorization:'Bearer '+tok};
const r=await fetch(SB+'/rest/v1/profiles?select=id,role,email&limit=10',{headers:H});
const j=await r.json();
return j.map(p=>({role:p.role,email:(p.email||'').slice(0,20)}));
