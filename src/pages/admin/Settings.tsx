import { BRAND } from "@/config/brand";
import { PushToggle } from "@/components/PushToggle";
import { useCompanySettings, useProjects, useTeam } from "@/hooks/useData";
import { Card, ErrorNote, Field, Input, Spinner } from "@/components/ui";

const PLAN_LABEL: Record<string, string> = {
  basic: "أساسية",
  pro: "احترافية",
  full: "متكاملة",
};

/**
 * إعدادات الشركة — قراءة فقط (للمدير).
 * الباقة والحدود يحددهما مزوّد النظام عند التعاقد حسب نوع الباقة، ولا يعدّلهما
 * مدير الشركة (صاحب الشركة العميلة) من التطبيق؛ أي تغيير يتم من قاعدة البيانات
 * (المزوّد) وحدود الباقة تُشتق تلقائياً من نوعها (migration 022).
 */
export default function Settings() {
  const settings = useCompanySettings();
  const projects = useProjects();
  const team = useTeam();

  if (settings.isLoading || projects.isLoading || team.isLoading)
    return <Spinner />;
  if (settings.isError) return <ErrorNote error={settings.error} />;

  const plan = settings.data?.plan ?? BRAND.plan;
  const maxProjects = settings.data?.max_projects ?? null;
  const maxUsers = settings.data?.max_users ?? null;
  const activeProjects =
    projects.data?.filter((p) => p.status === "active" || p.status === "paused")
      .length ?? 0;
  const activeUsers = team.data?.filter((u) => u.is_active).length ?? 0;

  const fmtLimit = (v: number | null) => (v == null ? "بلا حد" : String(v));

  return (
    <div className="flex flex-col gap-4">
      <h1 className="text-lg font-extrabold">إعدادات الشركة</h1>
      <Card className="p-5">
        <div className="flex flex-col gap-4">
          <Field label="اسم الشركة">
            <Input value={BRAND.name} disabled readOnly />
          </Field>
          <div className="text-sm">
            <span className="font-bold">الباقة: </span>
            {PLAN_LABEL[plan] ?? plan}
          </div>
          <div className="flex flex-col gap-1 text-sm text-muted">
            <p>
              المشاريع النشطة: {activeProjects} من {fmtLimit(maxProjects)}
            </p>
            <p>
              المستخدمون النشطون: {activeUsers} من {fmtLimit(maxUsers)}
            </p>
          </div>
          <div className="flex flex-col gap-1 text-sm">
            <p>
              <span className="font-bold">الحد الأقصى للمشاريع النشطة: </span>
              {fmtLimit(maxProjects)}
            </p>
            <p>
              <span className="font-bold">
                الحد الأقصى للمستخدمين النشطين:{" "}
              </span>
              {fmtLimit(maxUsers)}
            </p>
          </div>
          <p className="text-sm text-muted">
            الباقة والحدود يحددها مزوّد النظام عند التعاقد حسب نوع الباقة.
            للترقية إلى باقة أعلى أو تعديل الحدود، تواصل مع الإدارة.
          </p>
        </div>
      </Card>

      <Card className="p-5">
        <div className="flex flex-col gap-2">
          <h2 className="font-extrabold">إشعارات الموبايل</h2>
          <p className="text-sm text-muted">
            فعّل الإشعارات على هذا الجهاز ليصلك تنبيه عند وصول إشعار جديد. زر
            «إرسال إشعار تجريبي» يظهر للمدير فقط.
          </p>
          <div className="-mx-5">
            <PushToggle />
          </div>
        </div>
      </Card>
    </div>
  );
}
