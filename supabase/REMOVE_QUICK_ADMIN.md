# شيل «الدخول السريع كأدمن»

الزرار كان بيدي أي حد معاه المفتاح العام (publishable key) توكن دخول لحساب الأدمن
من غير باسورد، عن طريق edge function اسمها `quick-admin`. ده باب خلفي ولازم يتشال.

## اللي اتعمل في الكود (الفرع `remove-quick-admin`)
- `lib/screens/login_screen.dart`: الزرار «دخول سريع كأدمن» اتشال.
- `lib/state/app_state.dart`: `quickAdminSignIn()` اتشالت.
- `lib/services/api.dart`: `Api.quickAdminSignIn()` اتشالت.

## اللي لازم يتعمل على Supabase وقت الموافقة
1. امسح الـ edge function:
   - من الداشبورد: Edge Functions → `quick-admin` → Delete.
   - أو من CLI: `supabase functions delete quick-admin --project-ref iaqmatokqsuqesdtaugl`
2. اتأكد إن مفيش أي نسخة تانية متسمّاة `quick-admin` أو بتعمل نفس الحاجة (magic link جاهز).
3. الأدمن يدخل بعد كده بالإيميل والباسورد العادي بس.

## قبل الدمج
متدمجش الفرع على `main` غير بعد ما الأدمن يغيّر الباسورد ويجرّب يدخل بيه،
عشان مايتقفلش برة حسابه.
