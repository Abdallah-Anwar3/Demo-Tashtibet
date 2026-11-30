-- 022: الباقة هي مصدر الحقيقة الوحيد للحدود (vendor-controlled plan limits).
-- المشكلة التي يصلحها: في 018 كانت الباقة (plan) والحدود (max_projects/max_users)
-- حقلين مستقلين؛ فإذا غُيّرت الباقة وحدها (مثلاً إلى basic) بقيت الحدود NULL
-- أي «بلا حد»، وسمح النظام بإنشاء مشاريع فوق حد الباقة. كما كانت صفحة
-- إعدادات الشركة تتيح لمدير الشركة (صاحب الشركة العميلة) تعديل الحدود بنفسه،
-- مع أن الباقة والحدود يحددهما مزوّد النظام عند التعاقد.
--
-- بعد هذا الملف:
--   1. حدود أي باقة مشتقة تلقائياً من نوع الباقة، ولا يمكن أن تنحرف عنها أبداً.
--   2. مدير الشركة لا يستطيع تعديل الباقة ولا الحدود من التطبيق؛ صفحة
--      الإعدادات تعرضها قراءة فقط. تغيير الباقة يتم من SQL Editor (المزوّد)
--      أو من سكربت new-company.mjs عند تجهيز شركة جديدة.
--   3. أي صف موجود يُصحَّح فور تشغيل الملف (مثلاً basic مع حدود NULL تصبح 3/10).
--
-- التشغيل: في SQL Editor على أي مشروع قائم (بعد 018). لا يحتوي هذا الملف على
-- YOUR_PROJECT_REF ولا على أي رابط خارجي، فلا حاجة لاستبدال شيء قبل التشغيل.
-- للمشاريع الجديدة يُضاف تلقائياً عبر scripts/bundle-migrations.mjs.

-- ============ حدود كل باقة (جدول الحقيقة الوحيد) ============
CREATE OR REPLACE FUNCTION public.company_plan_limits(p_plan text)
RETURNS TABLE(max_projects int, max_users int)
LANGUAGE sql IMMUTABLE SET search_path = public AS $$
  SELECT
    CASE p_plan WHEN 'basic' THEN 3 WHEN 'pro' THEN 7 ELSE NULL END,
    CASE p_plan WHEN 'basic' THEN 10 WHEN 'pro' THEN 20 ELSE NULL END
$$;

-- ============ مزامنة الحدود مع الباقة عند كل إدخال أو تغيير للباقة ============
CREATE OR REPLACE FUNCTION public.trg_sync_plan_limits() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
DECLARE v_limits record;
BEGIN
  SELECT * INTO v_limits FROM public.company_plan_limits(NEW.plan);
  NEW.max_projects := v_limits.max_projects;
  NEW.max_users := v_limits.max_users;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_sync_plan_limits ON public.company_settings;
CREATE TRIGGER trg_sync_plan_limits
  BEFORE INSERT OR UPDATE OF plan ON public.company_settings
  FOR EACH ROW EXECUTE FUNCTION public.trg_sync_plan_limits();

-- ============ تصحيح الصفوف الموجودة (باقة بلا حدود مطابقة) ============
-- ملاحظة: لا يمكن استدعاء دالة بعمود من الجدول نفسه داخل FROM في UPDATE
-- (Postgres يرفض ذلك بالخطأ 42P10)، لذا التصحيح هنا بـ CASE مباشرة.
UPDATE public.company_settings
SET max_projects = CASE plan WHEN 'basic' THEN 3 WHEN 'pro' THEN 7 ELSE NULL END,
    max_users = CASE plan WHEN 'basic' THEN 10 WHEN 'pro' THEN 20 ELSE NULL END;

-- ============ قفل تعديل الحدود من التطبيق ============
-- الدالة القديمة update_company_settings(int, int) كانت تتيح لمدير الشركة
-- تعديل الحدود من صفحة الإعدادات. تُستبدل بنسخة ترفض بوضوح، مع بقاء التوقيع
-- نفسه حتى لا تنكسر أي نسخة قديمة من الواجهة بصمت، بل تظهر رسالة مفهومة.
CREATE OR REPLACE FUNCTION public.update_company_settings(p_max_projects int, p_max_users int)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  RAISE EXCEPTION 'حدود الباقة يحددها مزود النظام عند التعاقد ولا يمكن تعديلها من التطبيق. للترقية أو التعديل تواصل مع الإدارة.';
END $$;
