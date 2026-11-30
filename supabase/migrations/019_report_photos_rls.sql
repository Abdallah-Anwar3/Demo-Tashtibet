-- 019: صور التقارير والإيصالات — من يستطيع قراءتها؟
--
-- نتيجة الفحص: لا يوجد أي تعديل لسياسة جدول daily_reports بعد 001.
-- سياسة "reports_read" في 001 تسمح للمدير/مدير المشاريع أو لصاحب التقرير فقط،
-- فالمهندس المكلّف بالمشروع لا يستطيع قراءة تقارير زملائه في نفس المشروع.
-- لذلك يوسّع هذا الملف سياسة الجدول أولاً، ثم يربط سياسات التخزين بنفس القاعدة
-- عبر دالتين مساعدتين (بدل الاعتماد على اسم مجلد الملف فقط).
--
-- القاعدة بعد هذا الملف:
-- - صور التقارير (site-reports): المدير/مدير المشاريع، أو صاحب التقرير،
--   أو أي مهندس مكلّف بنفس المشروع (يستطيع قراءة تقارير زملائه فيه).
-- - الإيصالات (receipts): المدير/مدير المشاريع أو صاحب المصروف فقط
--   (نفس قاعدة جدول expenses — لا تتسع).

-- ============ 1) توسيع سياسة جدول daily_reports ============
DROP POLICY IF EXISTS "reports_read" ON public.daily_reports;
CREATE POLICY "reports_read" ON public.daily_reports FOR SELECT USING (
  is_admin_or_pm()
  OR engineer_id = auth.uid()
  OR EXISTS (
    SELECT 1 FROM public.projects p
    WHERE p.id = daily_reports.project_id
      AND auth.uid() = ANY(p.assigned_engineer_ids)
  )
);

-- ============ 2) دالتان مساعدتان لسياسات التخزين ============
-- هل يستطيع المستخدم الحالي قراءة صورة تقرير بهذا المسار؟
CREATE OR REPLACE FUNCTION public.can_read_report_photo(p_path text)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT is_admin_or_pm()
  OR EXISTS (
    SELECT 1 FROM public.daily_reports r
    WHERE p_path = ANY(r.photos_urls)
      AND (
        r.engineer_id = auth.uid()
        OR EXISTS (
          SELECT 1 FROM public.projects p
          WHERE p.id = r.project_id
            AND auth.uid() = ANY(p.assigned_engineer_ids)
        )
      )
  );
$$;

-- هل يستطيع المستخدم الحالي قراءة إيصال بهذا المسار؟ (صاحبه أو الإدارة فقط)
CREATE OR REPLACE FUNCTION public.can_read_receipt(p_path text)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT is_admin_or_pm()
  OR EXISTS (
    SELECT 1 FROM public.expenses e
    WHERE e.receipt_url = p_path
      AND e.engineer_id = auth.uid()
  );
$$;

REVOKE EXECUTE ON FUNCTION public.can_read_report_photo(text), public.can_read_receipt(text)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_report_photo(text), public.can_read_receipt(text)
  TO authenticated;

-- ============ 3) سياسات التخزين تتبع نفس القاعدة ============
DROP POLICY IF EXISTS "reports_read" ON storage.objects;
CREATE POLICY "reports_read" ON storage.objects FOR SELECT
  USING (bucket_id = 'site-reports' AND public.can_read_report_photo(name));

DROP POLICY IF EXISTS "receipts_read" ON storage.objects;
CREATE POLICY "receipts_read" ON storage.objects FOR SELECT
  USING (bucket_id = 'receipts' AND public.can_read_receipt(name));
