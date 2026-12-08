"use client";

// 이 파일이 하는 일: 관리자 첫 화면의 현황 요약(여행지 · 탐라 가이드 · 오늘 AI 사용 · 최근 AI 수정).
// 카드마다 불러오는 중 / 오류 / 결과를 따로 보여 주고, 누르면 해당 탭으로 갑니다. 숫자 계산은 lib/adminSummary.ts.
import Link from "next/link";
import { useAdminHome } from "@/hooks/useAdminHome";
import { TAMRA_ADMIN } from "@/lib/brand";
import type { AiEdit } from "@/lib/types";

type Load<T> = { loading: boolean; data: T | null; error: string | null; reload: () => void };

function Card<T>({ title, tab, load, children }: { title: string; tab: string; load: Load<T>; children: (data: T) => React.ReactNode }) {
  return (
    <div className="rounded-card border border-line bg-surface p-4">
      <Link href={`${TAMRA_ADMIN.path}?tab=${tab}`} className="text-sm text-muted hover:text-primary">{title} →</Link>
      {load.loading ? (
        <p role="status" className="mt-2 text-sm text-muted">불러오는 중이에요...</p>
      ) : load.error || load.data === null ? (
        <div role="alert" className="mt-2 space-y-2 text-sm">
          <p className="text-muted">불러오지 못했어요{load.error ? ` (${load.error})` : ""}</p>
          <button type="button" onClick={load.reload} className="underline">다시 시도</button>
        </div>
      ) : children(load.data)}
    </div>
  );
}

function Big({ n, unit = "" }: { n: number; unit?: string }) {
  return <p className="mt-1 text-2xl font-extrabold text-primary">{n.toLocaleString("ko-KR")}{unit}</p>;
}

export function AdminHome({ token }: { token: string }) {
  const { spots, archive, usage, edits } = useAdminHome(token);
  return (
    <section className="space-y-3" aria-label="현황 요약">
      <div className="grid gap-3 sm:grid-cols-3">
        <Card title="여행지" tab="spots" load={spots}>
          {d => <><Big n={d.total} /><p className="text-sm text-muted">숨김 {d.hidden} · <Link href={`${TAMRA_ADMIN.path}?tab=spots&gap=photo`} className="underline">사진 없음 {d.noPhoto}</Link></p></>}
        </Card>
        <Card title="탐라 가이드 항목" tab="archive" load={archive}>
          {d => <><Big n={d.total} /><p className="text-sm text-muted">숨김 {d.hidden} · 사진 없음 {d.noPhoto}</p></>}
        </Card>
        <Card title="오늘 AI 사용" tab="usage" load={usage}>
          {d => <><Big n={d.requests} unit="회" /><p className="text-sm text-muted">AI {d.ai} · 규칙 {d.rule}</p></>}
        </Card>
      </div>
      <Card title="최근 AI 수정" tab="ai" load={edits}>
        {list => list.length === 0 ? (
          <p className="mt-2 text-sm text-muted">아직 저장한 AI 수정이 없어요.</p>
        ) : (
          <ul className="mt-2 divide-y divide-line text-sm">{list.map(e => <EditRow key={e.id} edit={e} />)}</ul>
        )}
      </Card>
    </section>
  );
}

function EditRow({ edit }: { edit: AiEdit }) {
  return (
    <li className="py-2">
      {new Date(edit.created_at).toLocaleString("ko-KR")} · “{edit.command}” · {edit.changes.length}칸
      {edit.undone_at && <span className="ml-1 text-primary">되돌림</span>}
    </li>
  );
}
