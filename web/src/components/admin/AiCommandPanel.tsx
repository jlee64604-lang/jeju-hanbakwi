"use client";

// 이 파일이 하는 일: 관리자 "AI 명령" 탭 화면. 명령 입력 → AI 수정안 미리보기(체크) → 저장 → 기록에서 되돌리기.
// 상태와 서버 부르기는 hooks/useAdminAi.ts, 계산은 lib/adminAi.ts 에 있습니다.
import { useState } from "react";
import { Sparkles, Undo2 } from "lucide-react";
import { Empty, ErrorBox, Loading } from "@/components/States";
import { btnOutline, btnPrimary, btnSmall, card, chip, inputClass } from "@/components/ui";
import { useAdminAi } from "@/hooks/useAdminAi";
import { useAsync } from "@/hooks/useAsync";
import { AI_EXAMPLES, AI_FIELD_LABELS, TRANSLATE_LANGS, formatAiValue, proposalKey, type TranslateLang } from "@/lib/adminAi";
import { getMeta } from "@/lib/api";
import type { AiEditLine } from "@/lib/types";

export function AiCommandPanel({ token }: { token: string }) {
  const ai = useAdminAi(token);
  const meta = useAsync(getMeta); // 대상 분류 고르기
  const [command, setCommand] = useState("");
  const [category, setCategory] = useState("");
  const [lang, setLang] = useState<TranslateLang>("en");
  const categories = meta.data ? [...meta.data.categories, ...(meta.data.place_categories ?? []), ...(meta.data.food_categories ?? [])] : [];
  const canSend = command.trim().length >= 2 && ai.busy === null;

  return (
    <section className="space-y-5" aria-label="AI 명령">
      <form
        className={`${card} space-y-3 p-4`}
        onSubmit={(e) => {
          e.preventDefault();
          if (canSend) ai.propose(command.trim(), category);
        }}
      >
        <label htmlFor="ai-command" className="block font-semibold">AI 에게 시킬 일</label>
        <textarea
          id="ai-command"
          value={command}
          onChange={(e) => setCommand(e.target.value)}
          maxLength={300}
          rows={2}
          placeholder="예: 요약이 비어 있는 관광지에 한 줄 요약 채워 줘"
          className={`${inputClass} rounded-card`}
        />
        <div className="flex flex-wrap gap-2" aria-label="예시 명령">
          {AI_EXAMPLES.map((example) => (
            <button key={example} type="button" className={chip(command === example)} onClick={() => setCommand(example)}>
              {example}
            </button>
          ))}
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <label htmlFor="ai-category" className="text-sm text-muted">대상</label>
          <select id="ai-category" value={category} onChange={(e) => setCategory(e.target.value)} className={`${inputClass} !w-auto max-w-full`}>
            <option value="">전체(보이는 곳, 최대 150곳)</option>
            {categories.map((c) => <option key={c} value={c}>{c}</option>)}
          </select>
          <button type="submit" disabled={!canSend} className={`${btnPrimary} ml-auto`}>
            <Sparkles size={16} aria-hidden="true" />
            {ai.busy === "propose" ? "AI 가 살펴보는 중..." : "수정안 받기"}
          </button>
        </div>
        <p className="text-xs text-muted">
          AI 는 한 줄 요약 · 분류 · 지역 · 테마 · 실내/실외만 제안합니다. 저장하기 전에는 아무것도 바뀌지 않아요.
        </p>
      </form>

      <section className={`${card} space-y-3 border-primary p-4`} aria-label="여행지 번역 제안">
        <h2 className="font-semibold">여행지 번역 제안</h2>
        <p className="text-sm text-muted">
          번역이 아직 없는 여행지의 이름 · 한 줄 요약을 30곳씩 번역해 제안해요. 다 끝나면 다시 눌러 이어서 하세요. 저장하기 전에는 아무것도 바뀌지 않아요.
        </p>
        <div className="flex flex-wrap items-center gap-2">
          {TRANSLATE_LANGS.map((l) => (
            <button key={l.value} type="button" className={chip(lang === l.value)} aria-pressed={lang === l.value} onClick={() => setLang(l.value)}>
              {l.label}
            </button>
          ))}
          <button type="button" className={`${btnPrimary} ml-auto`} disabled={ai.busy !== null} onClick={() => ai.translate(lang)}>
            <Sparkles size={16} aria-hidden="true" />
            {ai.busy === "propose" ? "AI 가 번역하는 중..." : "번역 제안 받기"}
          </button>
        </div>
      </section>

      {ai.error && <ErrorBox message={ai.error} />}
      {ai.busy === "propose" && <Loading text="AI 가 여행지를 살펴보고 있어요. 10~30초쯤 걸려요." />}
      {ai.applied && <ResultNote title="저장했어요" done={ai.applied.applied} conflicts={ai.applied.conflicts} />}
      {ai.undone && <ResultNote title="되돌렸어요" done={ai.undone.restored} conflicts={ai.undone.conflicts} />}

      {ai.preview && (
        <section className="space-y-3" aria-label="AI 수정안 미리보기">
          <div className={`${card} bg-sand p-4`}>
            <p className="font-semibold">{ai.preview.summary || "AI 가 요약을 남기지 않았어요."}</p>
            <p className="text-sm text-muted">살펴본 곳 {ai.preview.checked}곳 · 수정안 {ai.preview.proposals.length}줄</p>
            {ai.preview.dropped > 0 && (
              <p className="text-sm text-muted">AI 가 낸 {ai.preview.dropped}줄은 규칙에 맞지 않거나 이미 같은 값이라 뺐어요.</p>
            )}
          </div>
          {ai.preview.proposals.length === 0 ? (
            <Empty title="바꿀 곳이 없대요" hint="명령을 바꾸거나 대상을 넓혀 보세요." />
          ) : (
            <>
              <div className="flex flex-wrap items-center gap-2">
                <button type="button" className={btnSmall} onClick={() => ai.toggleAll(true)}>모두 고르기</button>
                <button type="button" className={btnSmall} onClick={() => ai.toggleAll(false)}>모두 빼기</button>
                <span className="text-sm text-muted">{ai.selected.size}줄 골랐어요</span>
              </div>
              <ul className="space-y-2">
                {ai.preview.proposals.map((p) => {
                  const key = proposalKey(p);
                  return (
                    <li key={key} className={`${card} p-3`}>
                      <label className="flex cursor-pointer gap-3">
                        <input type="checkbox" aria-label={`${p.title} ${AI_FIELD_LABELS[p.field]} 고치기`} className="mt-1 size-5 shrink-0" checked={ai.selected.has(key)} onChange={() => ai.toggle(key)} />
                        <span className="min-w-0 flex-1 space-y-1">
                          <span className="block"><strong>{p.title}</strong> <span className="text-sm text-muted">#{p.spot_id} · {AI_FIELD_LABELS[p.field]}</span></span>
                          <span className="block text-sm text-muted line-through">{formatAiValue(p.field, p.before)}</span>
                          <span className="block text-sm font-semibold">→ {formatAiValue(p.field, p.after)}</span>
                          {p.reason && <span className="block text-xs text-muted">{p.reason}</span>}
                        </span>
                      </label>
                    </li>
                  );
                })}
              </ul>
              <button type="button" className={btnPrimary} disabled={ai.selected.size === 0 || ai.busy !== null} onClick={ai.apply}>
                {ai.busy === "apply" ? "저장하는 중..." : `고른 ${ai.selected.size}줄 저장`}
              </button>
            </>
          )}
        </section>
      )}

      <section className="space-y-3" aria-label="AI 수정 기록">
        <h2 className="text-lg font-bold">저장 기록</h2>
        {ai.edits.loading ? (
          <Loading />
        ) : ai.edits.error ? (
          <ErrorBox message={ai.edits.error} onRetry={ai.edits.reload} />
        ) : !ai.edits.data?.items.length ? (
          <Empty title="아직 AI 로 고친 기록이 없어요" />
        ) : (
          <ul className="space-y-2">
            {ai.edits.data.items.map((edit) => (
              <li key={edit.id} className={`${card} flex flex-wrap items-center gap-3 p-3`}>
                <span className="min-w-0 flex-1">
                  <strong className="block truncate">{edit.command || "(명령 없음)"}</strong>
                  <span className="text-xs text-muted">
                    {new Date(edit.created_at).toLocaleString("ko-KR")} · {edit.admin_email} · {edit.changes.length}칸
                    {edit.undone_at && " · 되돌림"}
                  </span>
                </span>
                <button
                  type="button"
                  className={edit.undone_at ? btnSmall : btnOutline}
                  disabled={!!edit.undone_at || ai.busy !== null}
                  onClick={() => ai.undo(edit.id)}
                >
                  <Undo2 size={14} aria-hidden="true" />
                  {ai.busy === edit.id ? "되돌리는 중..." : edit.undone_at ? "되돌림" : "되돌리기"}
                </button>
              </li>
            ))}
          </ul>
        )}
      </section>
    </section>
  );
}

function ResultNote({ title, done, conflicts }: { title: string; done: AiEditLine[]; conflicts: AiEditLine[] }) {
  return (
    <div role="status" className={`${card} space-y-1 p-4`}>
      <p className="font-semibold">{title} — {done.length}칸</p>
      {conflicts.length > 0 && (
        <p className="text-sm text-primary">
          그사이 값이 바뀌어 건너뛴 칸 {conflicts.length}개: {conflicts.map((c) => `${c.title}(${AI_FIELD_LABELS[c.field]})`).join(", ")}
        </p>
      )}
    </div>
  );
}
