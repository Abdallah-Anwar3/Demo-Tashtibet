-- 020: مجموع المصروفات حسب الفلاتر (تستخدمه واجهة المصروفات بدل تحميل كل الصفوف).
-- - المدير/مدير المشاريع: يرى مجموع الكل، ويمكنه التصفية بمهندس معيّن (p_engineer_id).
-- - المهندس العادي: يرى مجموع مصروفاته هو فقط مهما مرّر من فلاتر.
-- - بدون تحديد حالة (p_status): تُستبعد المصروفات المرفوضة تلقائياً.

CREATE OR REPLACE FUNCTION public.expenses_total(
  p_project_id uuid DEFAULT NULL,
  p_engineer_id uuid DEFAULT NULL,
  p_category text DEFAULT NULL,
  p_status text DEFAULT NULL,
  p_from timestamptz DEFAULT NULL,
  p_to timestamptz DEFAULT NULL,
  p_q text DEFAULT NULL
)
RETURNS numeric LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT COALESCE(SUM(amount), 0) FROM public.expenses
  WHERE (p_project_id IS NULL OR project_id = p_project_id)
    AND (
      (NOT public.is_admin_or_pm() AND engineer_id = auth.uid())
      OR (public.is_admin_or_pm() AND (p_engineer_id IS NULL OR engineer_id = p_engineer_id))
    )
    AND (p_category IS NULL OR category = p_category)
    AND ((p_status IS NULL AND status <> 'rejected') OR status = p_status)
    AND (p_from IS NULL OR created_at >= p_from)
    AND (p_to IS NULL OR created_at <= p_to)
    AND (p_q IS NULL OR description ILIKE p_q);
$$;

REVOKE EXECUTE ON FUNCTION public.expenses_total(uuid, uuid, text, text, timestamptz, timestamptz, text)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.expenses_total(uuid, uuid, text, text, timestamptz, timestamptz, text)
  TO authenticated;
