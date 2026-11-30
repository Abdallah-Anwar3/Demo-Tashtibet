# دليل Supabase — تشغيل مشروع Tashtibet جديد أو تحديث مشروع قائم

> هذا الدليل يغطي ملفات `supabase/migrations/` من `001` إلى `021` والدوال الأربع
> `admin-users` و`send-client-update` و`send-weekly-report` و`send-push`.
> نفّذ الخطوات بالترتيب، ولا تتخطَّ خطوة التحقق في النهاية.

---

## قبل أن تبدأ: مرجع المشروع `YOUR_PROJECT_REF`

مرجع المشروع هو الـ Reference ID في Supabase ← Project Settings ← General.
ملفات `007` و`008` و`016` و`018` تحتوي على `YOUR_PROJECT_REF` في روابط الدوال،
**ويجب استبداله بمرجع مشروعك قبل التشغيل** — وإلا ستتصل المهام المجدولة
ودالة الإشعارات بمشروع خاطئ ولن يعمل التقرير الأسبوعي ولا الإشعارات.

الطريقة الأسهل: استخدم السكربت (يستبدلها تلقائياً):

```bash
node scripts/new-company.mjs --ref <PROJECT_REF> ...
```

أو عند تجميع الملفات في ملف واحد:

```bash
node scripts/bundle-migrations.mjs --ref <PROJECT_REF>
```

أما إذا شغّلت الملفات يدوياً من SQL Editor، فابحث في كل ملف عن
`YOUR_PROJECT_REF` واستبدله بنفسك قبل التشغيل.

---

## (أ) مشروع عميل جديد — من الصفر

### 1. شغّل ملفات SQL بالترتيب

في Supabase ← SQL Editor، شغّل الملفات بالترتيب من `001` إلى `021`:

```
supabase/migrations/001_schema.sql
supabase/migrations/002_admin_security.sql
supabase/migrations/003_server_side_rules.sql
supabase/migrations/004_features_and_hardening.sql
supabase/migrations/005_client_portal.sql
supabase/migrations/006_client_extras.sql
supabase/migrations/007_weekly_report_cron.sql          ← استبدل YOUR_PROJECT_REF أولاً
supabase/migrations/008_push_and_approvals.sql           ← استبدل YOUR_PROJECT_REF أولاً
supabase/migrations/009_schedule_suppliers_inventory_finance.sql
supabase/migrations/010_documents.sql
supabase/migrations/011_supplier_payments_performance.sql
supabase/migrations/012_project_whatsapp_group.sql
supabase/migrations/013_boq_quotes_changes_subcontracts_reminders.sql
supabase/migrations/014_project_finance_group.sql
supabase/migrations/015_progress_managers_only.sql
supabase/migrations/016_lock_payroll_and_cron_secret.sql ← استبدل YOUR_PROJECT_REF أولاً
supabase/migrations/017_custody_returns.sql
supabase/migrations/018_plan_limits.sql                 ← استبدل YOUR_PROJECT_REF أولاً
supabase/migrations/019_report_photos_rls.sql
supabase/migrations/020_expenses_total.sql
supabase/migrations/021_receipts_limit.sql
supabase/migrations/022_vendor_plan_limits.sql  ← الباقة مصدر الحقيقة الوحيد للحدود؛ يصحح أي صف منحرف
```

> ملاحظة: `016` ينشئ سرّاً عشوائياً مشتركاً بين المهمة المجدولة ودالة
> التقرير الأسبوعي (`cron_secret`)، و`007` يجدول التقرير كل خميس 15:00 UTC
> (17:00–18:00 بتوقيت القاهرة).

### 2. انشر الدوال الأربع (Edge Functions)

من مجلد المشروع (بعد `supabase login` و`supabase link --project-ref <PROJECT_REF>`):

```bash
supabase functions deploy admin-users
supabase functions deploy send-client-update
supabase functions deploy send-weekly-report --no-verify-jwt
supabase functions deploy send-push --no-verify-jwt
```

**لماذا `--no-verify-jwt` للدالتين الأخيرتين؟**

- `send-weekly-report` تستدعيها المهمة المجدولة `pg_cron` من داخل قاعدة
  البيانات، وليس معها JWT لمستخدم — فلو بقي التحقق مفعّلاً سيرفض Supabase
  الاستدعاء وينقطع التقرير الأسبوعي. الأمان هنا ليس بالـ JWT بل بالسرّ
  المشترك `x-cron-secret` (ملف `016`) الذي لا يعرفه إلا `pg_cron`.
- `send-push` يستدعيها الـ trigger في قاعدة البيانات عند إنشاء أي إشعار
  (`trg_notification_push`)، وهي أيضاً بلا JWT لمستخدم — لنفس السبب.
- أما `admin-users` و`send-client-update` فيستدعيهما مستخدم مسجّل دخوله
  من الواجهة، فيبقى التحقق بالـ JWT مفعّلاً عليهما.

البديل عن كتابة `--no-verify-jwt` في كل مرة: ملف `supabase/config.toml`
المرفق مع المشروع يضبط نفس الشيء (`verify_jwt = false` للدالتين، و`true`
للدالتين الأخريين)، فيكفي نشرهما بأمر `deploy` العادي بعدها.

### 3. اضبط الأسرار (Secrets)

في Supabase ← Edge Functions ← Secrets (أو بالأمر
`supabase secrets set KEY=value`):

| السر                | القيمة                                                                                                                                     |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `RESEND_API_KEY`    | مفتاح Resend                                                                                                                               |
| `MAIL_FROM`         | بريد الإرسال، مثل `Company <updates@yourdomain.com>` — **يجب أن يكون من دومين موثّق في Resend**، وإلا لن تصل الرسائل إلا لصاحب حساب Resend |
| `APP_URL`           | رابط الموقع (مثل `https://app.example.com`)                                                                                                |
| `VAPID_PUBLIC_KEY`  | المفتاح العام لإشعارات الموبايل                                                                                                            |
| `VAPID_PRIVATE_KEY` | المفتاح الخاص                                                                                                                              |
| `VAPID_SUBJECT`     | مثل `mailto:you@example.com`                                                                                                               |

توليد مفاتيح VAPID مرة واحدة:

```bash
node scripts/gen-vapid.mjs
# أو: npx web-push generate-vapid-keys
```

ثم ضع المفتاح العام أيضاً في Vercel كمتغير بيئة `VITE_VAPID_PUBLIC_KEY`
وأعد النشر، حتى يستطيع المتصفح تسجيل الاشتراك في الإشعارات.

### 4. أنشئ أول مدير (مرة واحدة فقط)

1. في Supabase ← Authentication ← Users ← Add user (فعّل "Auto confirm")،
   وانسخ الـ UUID الخاص بالمستخدم الجديد.
2. في SQL Editor:

```sql
insert into public.profiles (id, full_name, role)
values ('<UUID>', 'اسم المدير', 'admin');
```

بعدها ينشئ المدير كل الحسابات الأخرى من صفحة **الفريق والحسابات** في التطبيق،
ولا حاجة لتكرار هذه الخطوة.

### 5. حدّد باقة الشركة (اختياري)

الافتراضي بعد `018` هو باقة `full` بلا حدود. لتفعيل حدود باقة مدفوعة
(مثلاً `basic`: 3 مشاريع / 10 مستخدمين)، غيّر الباقة وحدها من SQL Editor —
والـ trigger في `022` يملأ الحدود المطابقة تلقائياً:

```sql
update public.company_settings
set plan = 'basic'
where id = true;
```

> الباقة هي مصدر الحقيقة الوحيد للحدود: `basic` = 3 مشاريع / 10 مستخدمين،
> و`pro` = 7 / 20، و`full` = بلا حد. لا تضبط `max_projects` أو `max_users`
> يدوياً، ولا يمكن تعديلهما من التطبيق — مدير الشركة يراهما قراءة فقط في
> صفحة الإعدادات، وتغيير الباقة يتم من هنا (المزوّد) فقط.

### 6. التحقق

نفّذ هذه الاستعلامات في SQL Editor:

```sql
-- 1) إعدادات الشركة موجودة
select * from public.company_settings;

-- 2) جرّب حد المشاريع: على باقة basic (max_projects = 3) وأثناء وجود
--    3 مشاريع نشطة، يجب أن يرفض هذا الإدخال بخطأ «وصلت الشركة إلى الحد الأقصى...»
insert into public.projects (title, client_name, status)
values ('مشروع اختبار الحد', 'اختبار', 'active');

-- 3) بعد تشغيل تجريبي للتقرير الأسبوعي (الخطوة 7)، يجب أن يظهر سجل هنا
select * from public.weekly_report_log order by sent_at desc limit 10;

-- 4) سجل فشل الإشعارات (يجب أن يكون فارغاً إذا كان كل شيء يعمل)
select * from public.push_delivery_log order by attempted_at desc limit 10;
```

### 7. اختبار التقرير الأسبوعي يدوياً

لا تنتظر يوم الخميس. احصل على السرّ المشترك ثم استدعِ الدالة:

```sql
-- انسخ القيمة من النتيجة
select value from public.cron_secret where id = true;
```

```bash
curl -X POST "https://<PROJECT_REF>.supabase.co/functions/v1/send-weekly-report" \
  -H "Content-Type: application/json" \
  -H "x-cron-secret: <القيمة المنسوخة>" \
  -d '{}'
```

يجب أن يصل بريد تجريبي للعملاء النشطين، وأن يظهر سجل في
`weekly_report_log` بحالة `sent` (راجع الاستعلام رقم 3 أعلاه).
بدون الترويسة `x-cron-secret` الصحيحة ترفض الدالة الاستدعاء — وهذا مقصود.

### 8. اختبار إشعارات الموبايل

1. سجّل دخولك كمدير من المتصفح على الهاتف (أو من متصفح يدعم الإشعارات)
   ووافق على طلب الإذن بالإشعارات عند ظهوره.
2. من لوحة المدير اضغط زر **«إرسال إشعار تجريبي»** — هذا يستدعي الدالة
   `send_test_push()` التي تنشئ إشعاراً لك، فيرسله الـ trigger عبر `send-push`.
3. يجب أن يصلك الإشعار على الجهاز خلال ثوانٍ. إذا لم يصل:
   - تأكد من نشر `send-push` مع `--no-verify-jwt` (أو `config.toml`)،
   - وتأكد من أسرار VAPID،
   - ثم راجع `select * from public.push_delivery_log order by attempted_at desc`
     لمعرفة رسالة الخطأ المسجّلة.

---

## (ب) مشروع عميل قائم — سبق أن شغّل 001–017

### 1. شغّل ملف التحديثات

في SQL Editor شغّل الملف **`supabase-new-migrations.sql`** كاملاً
(وهو نفس محتوى `018` + `019` + `020` + `021` مجمّعة في ملف واحد)،
ثم شغّل **`supabase/migrations/022_vendor_plan_limits.sql`** بعده
(لا يحتاج استبدال أي مرجع — يصحح حدود أي صف منحرف عن باقته).

> **قبل التشغيل: استبدل `YOUR_PROJECT_REF` بمرجع مشروعك داخل الملف.**
> لا تشغّل هذا الملف على مشروع جديد — المشروع الجديد يشغّل `001`→`022`
> بالترتيب كما في القسم (أ).

### 2. أعد نشر الدالتين

```bash
supabase functions deploy send-push --no-verify-jwt
supabase functions deploy send-weekly-report --no-verify-jwt
```

(أو اعتمد على `supabase/config.toml` إن كان مفعّلاً في المشروع.)

### 3. وجّه المهمة المجدولة الأسبوعية إلى مرجع مشروعك

ملف `018` لا يغيّر رابط الـ cron الأسبوعي عمداً. نفّذ في SQL Editor
مقتطف `cron.alter_job` من ملف `016` بعد استبدال `YOUR_PROJECT_REF`
بمرجع مشروعك — هذا يحدّث المهمة المجدولة لتستدعي دالة مشروعك أنت،
مع ترويسة السرّ المشترك:

```sql
-- ملاحظة: استبدل YOUR_PROJECT_REF بمرجع مشروع الشركة
SELECT cron.alter_job(
  (SELECT jobid FROM cron.job WHERE jobname = 'weekly-client-report'),
  command := $cmd$
  SELECT net.http_post(
    url := 'https://YOUR_PROJECT_REF.supabase.co/functions/v1/send-weekly-report',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', (SELECT value FROM public.cron_secret WHERE id)),
    body := '{}'::jsonb);
  $cmd$);
```

> ملاحظة: إذا كان مشروعك القائم ما زال يعمل بالمرجع القديم المكتوب في `007`
> (`rragdyhfitbckoznomxm`) فهذه الخطوة إلزامية، وإلا بقي التقرير الأسبوعي
> يُرسل إلى مشروع آخر.

### 4. التحقق

نفس استعلامات القسم (أ) — الخطوة 6:

```sql
select * from public.company_settings;
select * from public.weekly_report_log order by sent_at desc limit 10;
select * from public.push_delivery_log order by attempted_at desc limit 10;
```

وجرّب إدخال مشروع رابع على باقة `basic` للتأكد أن الـ trigger يرفضه،
ثم اختبر التقرير الأسبوعي يدوياً (القسم (أ) — الخطوة 7)
وإشعاراً تجريبياً من زر **«إرسال إشعار تجريبي»** (القسم (أ) — الخطوة 8).

> **مهم للمشاريع القائمة:** إذا كان مشروعك يعمل بباقة محدودة، راجع الحدود
> الحالية قبل تطبيق `018`: الافتراضي `full` بلا حدود، ولن يمنع شيئاً
> حتى تضبط `plan` بنفسك (القسم (أ) — الخطوة 5) — و`022` يملأ الحدود
> المطابقة للباقة تلقائياً. شغّل `022` على أي مشروع قائم بعد `018`–`021`
> لتصحيح أي صف انحرفت حدوده عن باقته.

---

## (ج) ما الذي يجب ألا يُفعل أبداً

1. **لا تشغّل `demo/02-demo-seed.sql` على مشروع عميل حقيقي أبداً.**
   الملف ينشئ حسابات وهمية وبيانات وهمية ويمسح البيانات الموجودة عند
   إعادة الضبط (`demo_reset`)، وهو مخصّص لمشروع الديمو المنفصل فقط.
   كحماية إضافية، ترفض دالة `demo_seed()` الآن العمل إذا وجدت بيانات
   حقيقية في مشروع بلا علامة الديمو (`demo_marker`) — لكن لا تعتمد على
   الحارس وحده: لا تشغّل الملف أصلاً خارج مشروع الديمو.
2. **لا تضبط `VITE_DEMO=1` على أي نشر حقيقي.** هذا المتغير يفعّل وضع
   الديمو في الواجهة.
3. **لا تعدّل ملفات الهجرات القديمة `001`–`017` على مشروع سبق أن شغّلها.**
   تعديل ملف قديم لا يعيد تشغيله على قاعدة بيانات شغّلته من قبل، فينشأ
   اختلاف صامت بين الكود وقاعدة البيانات. أي تغيير جديد يذهب في ملف
   هجرة جديد (`022`، `023`، …) يُشغَّل على كل المشاريع.
4. لا تشارك سرّ `cron_secret` ولا مفاتيح VAPID الخاصة ولا مفتاح
   `RESEND_API_KEY` مع أحد، ولا تضعها في الكود أو في مستودع git.
5. لا تنشر `send-weekly-report` أو `send-push` بدون `--no-verify-jwt`
   (أو بدون `supabase/config.toml`) — سيتوقف التقرير الأسبوعي والإشعارات
   بصمت.

---

## استكشاف الأخطاء السريع

| العرض                                            | افحص                                                                                                                                                                                                                       |
| ------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| التقرير الأسبوعي لا يصل                          | هل نُشرت `send-weekly-report` مع `--no-verify-jwt`؟ هل أسرار Resend مضبوطة؟ هل الدومين في `MAIL_FROM` موثّق؟ هل المهمة المجدولة تشير إلى مرجع مشروعك (القسم (ب) — الخطوة 3)؟ وماذا في `weekly_report_log.status` و`error`؟ |
| الإشعار التجريبي لا يصل                          | هل نُشرت `send-push` مع `--no-verify-jwt`؟ هل أسرار VAPID مضبوطة؟ هل وافق المستخدم على إذن الإشعارات؟ وماذا في `push_delivery_log.error`؟                                                                                  |
| خطأ «وصلت الشركة إلى الحد الأقصى للمشاريع»       | الباقة الحالية وصلت حدّها — راجع `company_settings`، وارفع الحد أو رقِّ الباقة                                                                                                                                             |
| خطأ «بيانات حقيقية موجودة — لا تشغّل ملف الديمو» | أنت تحاول تشغيل ملف الديمو على مشروع حقيقي — توقف فوراً (القسم (ج) — البند 1)                                                                                                                                              |
