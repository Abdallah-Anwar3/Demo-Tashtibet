-- 021: رفع حد حجم الملف في باكتَي الإيصالات وصور التقارير إلى 10MB.
-- الصور تُضغط في المتصفح إلى ~350KB أصلاً، فالرفع هنا أساساً لإيصالات PDF
-- (قد تكون أكبر من الحد القديم 2MB).

UPDATE storage.buckets SET file_size_limit = 10485760
WHERE id IN ('receipts', 'site-reports');
