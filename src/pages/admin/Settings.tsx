import { useEffect, useState } from "react";
import { BRAND } from "@/config/brand";
import {
  useCompanySettings,
  useProjects,
  useTeam,
  useUpdateCompanySettings,
} from "@/hooks/useData";
import {
  Button,
  Card,
  ErrorNote,
  Field,
  Input,
  Spinner,
  useToast,
} from "@/components/ui";

const PLAN_LABEL: Record<string, string> = {
  basic: "أساسية",
  pro: "احترافية",
  full: "متكاملة",
};

/** إعدادات الشركة: الباقة وحدود المشاريع والمستخدمين (للمدير فقط). */
export default function Settings() {
  const toast = useToast();
  const settings = useCompanySettings();
  const projects = useProjects();
  const team = useTeam();
  const save = useUpdateCompanySettings();
  const [maxProjects, setMaxProjects] = useState("");
  const [maxUsers, setMaxUsers] = useState("");
  const [synced, setSynced] = useState(false);

  useEffect(() => {
    if (settings.data && !synced) {
      setMaxProjects(
        settings.data.max_projects == null
          ? ""
          : String(settings.data.max_projects),
      );
      setMaxUsers(
        settings.data.max_users == null ? "" : String(settings.data.max_users),
      );
      setSynced(true);
    }
  }, [settings.data, synced]);

  const activeProjects =
    projects.data?.filter((p) => p.status === "active" || p.status === "paused")
      .length ?? 0;
  const activeUsers = team.data?.filter((u) => u.is_active).length ?? 0;

  if (settings.isLoading || projects.isLoading || team.isLoading)
    return <Spinner />;
  if (settings.isError) return <ErrorNote error={settings.error} />;

  const plan = settings.data?.plan ?? BRAND.plan;

  /** عدد صحيح 0 أو أكثر، أو null عندما يكون الحقل فارغاً (بلا حد)؛ undefined عند قيمة غير صالحة. */
  const parseLimit = (v: string): number | null | undefined => {
    const t = v.trim();
    if (t === "") return null;
    if (!/^\d+$/.test(t)) return undefined;
    return Number(t);
  };

  const onSave = () => {
    const pMax = parseLimit(maxProjects);
    const uMax = parseLimit(maxUsers);
    if (pMax === undefined || uMax === undefined) {
      toast(
        "أدخل عدداً صحيحاً لا يقل عن صفر، أو اترك الحقل فارغاً بلا حد",
        "bad",
      );
      return;
    }
    if (pMax !== null && pMax < activeProjects) {
      toast(
        `الحد الجديد أقل من عدد المشاريع النشطة الحالية (${activeProjects})`,
        "bad",
      );
      return;
    }
    if (uMax !== null && uMax < activeUsers) {
      toast(
        `الحد الجديد أقل من عدد المستخدمين النشطين الحاليين (${activeUsers})`,
        "bad",
      );
      return;
    }
    save.mutate(
      { p_max_projects: pMax, p_max_users: uMax },
      { onSuccess: () => toast("تم حفظ إعدادات الشركة") },
    );
  };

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
              المشاريع النشطة: {activeProjects} من{" "}
              {settings.data?.max_projects ?? "بلا حد"}
            </p>
            <p>
              المستخدمون النشطون: {activeUsers} من{" "}
              {settings.data?.max_users ?? "بلا حد"}
            </p>
          </div>
          <Field
            label="الحد الأقصى للمشاريع النشطة"
            hint="عدد صحيح 0 أو أكثر — اتركه فارغاً بلا حد"
          >
            <Input
              dir="ltr"
              inputMode="numeric"
              value={maxProjects}
              onChange={(e) => setMaxProjects(e.target.value)}
              placeholder="بلا حد"
            />
          </Field>
          <Field
            label="الحد الأقصى للمستخدمين النشطين"
            hint="عدد صحيح 0 أو أكثر — اتركه فارغاً بلا حد"
          >
            <Input
              dir="ltr"
              inputMode="numeric"
              value={maxUsers}
              onChange={(e) => setMaxUsers(e.target.value)}
              placeholder="بلا حد"
            />
          </Field>
          <div>
            <Button loading={save.isPending} onClick={onSave}>
              حفظ الإعدادات
            </Button>
          </div>
          <ErrorNote error={save.error} />
        </div>
      </Card>
    </div>
  );
}
