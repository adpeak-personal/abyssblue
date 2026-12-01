import { notFound, redirect } from "next/navigation";
import { apiGet } from "@/lib/api";
import { authHeaders, getSessionUser } from "@/lib/session";
import { LogForm } from "@/components/diving/LogForm";
import { PageTitle } from "@/components/ui";
import type { DiveLog, DivePoint } from "@/types";

export const metadata = { title: "로그 수정" };

export default async function EditLogPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const me = await getSessionUser();
  if (!me) redirect(`/login?next=/logbook/${id}/edit`);

  const headers = await authHeaders();
  const [log, points] = await Promise.all([
    apiGet<DiveLog>(`/logs/${id}`, headers),
    apiGet<DivePoint[]>("/points"),
  ]);

  if (!log) notFound();
  // 남의 로그는 공개여도 고칠 수 없다. 서버도 막지만 화면에서 먼저 돌려보낸다
  if (log.userId !== me.id) redirect("/logbook");

  return (
    <div>
      <PageTitle
        title={`${log.diveNo}번째 다이빙 수정`}
        desc="잘못 적은 값을 고칠 수 있어요. 다이브 번호와 작성자는 바뀌지 않습니다."
      />
      <LogForm points={points ?? []} nextDiveNo={log.diveNo} log={log} />
    </div>
  );
}
