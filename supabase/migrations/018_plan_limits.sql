-- 018: حدود الباقات (plan limits) + تتبّع حالة التقرير الأسبوعي + تسجيل فشل إرسال الإشعارات.
-- - جدول company_settings: صف واحد يحدّد باقة الشركة وحدودها (عدد المشاريع / عدد المستخدمين).
--   القيم NULL تعني بلا حد. الباقة الافتراضية 'full' بلا حدود (لا تكسر المشاريع القائمة).
-- - دالة send_test_push للمدير لاختبار إشعارات الموبايل من زر «إرسال إشعار تجريبي».
-- - مهم: استبدل YOUR_PROJECT_REF بمرجع مشروعك قبل التشغيل
--   (أو استخدم scripts/new-company.mjs / scripts/bundle-migrations.mjs فهما يستبدلانه تلقائياً).
-- - لا يغيّر هذا الملف رابط الـ cron الأسبوعي؛ المشاريع القائمة تعيد تشغيل
--   cron.alter_job من 016 بمرجعها الخاص (انظر SUPABASE_GUIDE.md).

-- ============ company_settings: صف واحد فقط ============
CREATE TABLE IF NOT EXISTS public.company_settings (
  id            boolean PRIMARY KEY DEFAULT true CHECK (id),
  plan          text NOT NULL DEFAULT 'full' CHECK (plan IN ('basic', 'pro', 'full')),
  max_projects  int CHECK (max_projects IS NULL OR max_projects >= 0),
  max_users     int CHECK (max_users IS NULL OR max_users >= 0)
);
ALTER TABLE public.company_settings ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.company_settings FROM anon, authenticated;
INSERT INTO public.company_settings (id, plan, max_projects, max_users)
VALUES (true, 'full', NULL, NULL)
ON CONFLICT DO NOTHING;

-- ============ عدّادات ============
-- عدد المستخدمين النشطين
CREATE OR REPLACE FUNCTION public.count_active_users()
RETURNS int LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT count(*)::int FROM public.profiles WHERE is_active;
$$;

-- عدد المشاريع النشطة (الجارية أو المتوقفة مؤقتاً — المكتملة والملغاة لا تُحسب)
CREATE OR REPLACE FUNCTION public.count_active_projects()
RETURNS int LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT count(*)::int FROM public.projects WHERE status IN ('active', 'paused');
$$;

-- ============ قراءة حدود الشركة (أي مستخدم مسجّل دخوله يستطيع قراءة الحدود) ============
CREATE OR REPLACE FUNCTION public.get_company_settings()
RETURNS TABLE(plan text, max_projects int, max_users int)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT s.plan, s.max_projects, s.max_users FROM public.company_settings s LIMIT 1;
$$;

-- ============ تعديل الحدود (المدير فقط) ============
CREATE OR REPLACE FUNCTION public.update_company_settings(p_max_projects int, p_max_users int)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF public.get_my_role() <> 'admin' THEN
    RAISE EXCEPTION 'صلاحيات المدير مطلوبة';
  END IF;
  IF p_max_projects IS NOT NULL AND p_max_projects < 0 THEN
    RAISE EXCEPTION 'الحد يجب أن يكون رقماً موجباً أو فارغاً (بلا حد)';
  END IF;
  IF p_max_users IS NOT NULL AND p_max_users < 0 THEN
    RAISE EXCEPTION 'الحد يجب أن يكون رقماً موجباً أو فارغاً (بلا حد)';
  END IF;
  IF p_max_projects IS NOT NULL AND p_max_projects < public.count_active_projects() THEN
    RAISE EXCEPTION 'الحد الجديد أقل من عدد المشاريع النشطة الحالية';
  END IF;
  IF p_max_users IS NOT NULL AND p_max_users < public.count_active_users() THEN
    RAISE EXCEPTION 'الحد الجديد أقل من عدد المستخدمين النشطين الحاليين';
  END IF;
  UPDATE public.company_settings
  SET max_projects = p_max_projects, max_users = p_max_users
  WHERE id = true;
END $$;

-- ============ إشعار تجريبي (المدير فقط — زر «إرسال إشعار تجريبي») ============
-- ينشئ إشعاراً للمدير نفسه؛ الـ trigger في 008 يرسله فوراً عبر دالة send-push.
CREATE OR REPLACE FUNCTION public.send_test_push()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF public.get_my_role() <> 'admin' THEN
    RAISE EXCEPTION 'صلاحيات المدير مطلوبة';
  END IF;
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated';
  END IF;
  INSERT INTO public.notifications (user_id, kind, title, body, link)
  VALUES (auth.uid(), 'test', 'إشعار تجريبي', 'هذا إشعار تجريبي للتأكد من عمل إشعارات الموبايل', '/admin');
END $$;

REVOKE EXECUTE ON FUNCTION
  public.count_active_users(), public.count_active_projects(),
  public.get_company_settings(), public.update_company_settings(int, int),
  public.send_test_push()
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION
  public.count_active_users(), public.count_active_projects(),
  public.get_company_settings(), public.update_company_settings(int, int),
  public.send_test_push()
  TO authenticated;

-- ============ حد المشاريع: منع إنشاء مشروع جديد فوق حد الباقة ============
CREATE OR REPLACE FUNCTION public.trg_enforce_project_limit() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_max int;
BEGIN
  SELECT max_projects INTO v_max FROM public.company_settings WHERE id = true;
  IF v_max IS NOT NULL AND public.count_active_projects() >= v_max THEN
    RAISE EXCEPTION 'وصلت الشركة إلى الحد الأقصى للمشاريع في باقتها (%). للترقية تواصل مع الإدارة.', v_max;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER trg_project_limit BEFORE INSERT ON public.projects
  FOR EACH ROW EXECUTE FUNCTION public.trg_enforce_project_limit();

-- ============ تتبّع حالة التقرير الأسبوعي (تملؤها دالة send-weekly-report) ============
ALTER TABLE public.weekly_report_log ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'pending';
ALTER TABLE public.weekly_report_log ADD COLUMN IF NOT EXISTS error text;
ALTER TABLE public.weekly_report_log ADD COLUMN IF NOT EXISTS resend_id text;

-- ============ سجل فشل إرسال الإشعارات (للمشاريع القائمة التي شغّلت 008 قبل هذا الإصلاح) ============
CREATE TABLE IF NOT EXISTS public.push_delivery_log (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  notification_id uuid,
  attempted_at    timestamptz NOT NULL DEFAULT now(),
  ok              boolean NOT NULL DEFAULT false,
  error           text
);
ALTER TABLE public.push_delivery_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.push_delivery_log FROM anon, authenticated;

-- استبدل YOUR_PROJECT_REF بمرجع مشروعك قبل التشغيل.
-- هذه هي النسخة التي تعمل بها المشاريع القائمة (لأن 008 القديم سبق أن شُغّل عندها)،
-- فهي تستبدل دالة الـ trigger القديمة بنسخة تسجّل الفشل بدل ابتلاعه بصمت.
CREATE OR REPLACE FUNCTION public.trg_notification_push() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  BEGIN
    PERFORM net.http_post(
      url := 'https://YOUR_PROJECT_REF.supabase.co/functions/v1/send-push',
      headers := '{"Content-Type": "application/json"}'::jsonb,
      body := jsonb_build_object('id', NEW.id));
  EXCEPTION WHEN OTHERS THEN
    -- a push failure must never block the business transaction, but it must be recorded
    INSERT INTO public.push_delivery_log (notification_id, ok, error)
    VALUES (NEW.id, false, SQLERRM);
    RAISE WARNING 'push failed for %: %', NEW.id, SQLERRM;
  END;
  RETURN NEW;
END $$;
