"use client";

// 이 파일이 하는 일: 설정 화면의 "내 Gemini API 키 입력" 묶음(안내 · 입력 · 기억하기 · 저장하면 바로 확인 · 키 삭제).
// 키를 다루는 일은 hooks/useAiKey.ts 가 하고, 여기는 그리기만 합니다. 저장한 키는 화면에 다시 그리지 않고 앞 4자만 보여 줍니다.
// TAMRA 화면에서 무료 이용을 다 쓰면 이 칸(/settings#ai-key)으로 안내합니다.
import { useState } from "react";
import { CheckCircle2, ExternalLink, KeyRound, ShieldAlert, Trash2 } from "lucide-react";
import { btnOutline, btnPrimary, card, inputClass } from "@/components/ui";
import { useAiKey } from "@/hooks/useAiKey";

const AI_STUDIO_KEYS = "https://aistudio.google.com/apikey";

export function AiKeySettings() {
  const { hasKey, masked, remembered, save, clear, check, runCheck } = useAiKey();
  const [draft, setDraft] = useState("");
  const [remember, setRemember] = useState(false);
  const [error, setError] = useState<string | null>(null);

  function submit() {
    const result = save(draft, remember); // 저장하면 곧바로 쓸 수 있는 키인지 확인합니다
    if (result.ok) {
      setDraft(""); // 저장한 키는 입력칸에 남기지 않습니다
      setError(null);
    } else {
      setError(result.message);
    }
  }

  return (
    <section id="ai-key" aria-labelledby="ai-key-title" className={`${card} scroll-mt-24 space-y-4 p-5`}>
      <h2 id="ai-key-title" className="flex items-center gap-2 text-lg font-bold">
        <KeyRound size={20} className="text-primary" aria-hidden="true" />
        내 Gemini API 키 입력
      </h2>

      <div className="space-y-1 text-sm text-muted">
        <p>AI 기능(AI 신탁 플래너 · 메뉴판 읽기 · AI 일정)은 로그인하면 하루 무료로 몇 번 쓸 수 있어요. 무료 횟수를 다 쓴 뒤에는 내 키로 계속 이용할 수 있어요.</p>
        <p>
          입력한 키는 이 브라우저에만 저장되며 타무라 서버에는 저장되지 않아요. 사용 요금은 본인 Google 계정 기준으로 적용돼요.
        </p>
        <p>
          <a href={AI_STUDIO_KEYS} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-1 font-semibold text-primary underline">
            Google AI Studio 에서 키 받는 방법 <ExternalLink size={14} aria-hidden="true" />
          </a>
          {" "}— 구글 계정으로 들어가 <b>Create API key</b> 를 누르면 만들어져요.
        </p>
      </div>

      <p className="flex items-start gap-2 rounded-card bg-sand p-3 text-sm">
        <ShieldAlert size={18} className="mt-0.5 shrink-0 text-primary" aria-hidden="true" />
        <span>여럿이 쓰는 PC 에서는 &quot;이 기기에 기억하기&quot;를 켜지 마세요. 다 쓴 뒤에는 키 삭제를 눌러 주세요.</span>
      </p>

      {hasKey ? (
        <div className="space-y-3">
          <p className="text-sm">
            저장된 키: <code className="rounded bg-sand px-2 py-0.5">{masked}</code>
            <span className="ml-2 text-muted">({remembered ? "이 기기에 기억됨" : "이 탭을 닫으면 지워짐"})</span>
          </p>
          <div className="flex flex-wrap gap-2">
            <button type="button" onClick={runCheck} disabled={check.state === "checking"} className={btnOutline}>
              <CheckCircle2 size={18} aria-hidden="true" />
              {check.state === "checking" ? "확인하는 중..." : "키 다시 확인"}
            </button>
            <button type="button" onClick={clear} className={btnOutline}>
              <Trash2 size={18} aria-hidden="true" />
              키 삭제
            </button>
          </div>
          {check.state === "checking" && <p role="status" className="text-sm text-muted">쓸 수 있는 키인지 확인하는 중이에요…</p>}
          {check.state === "done" && (
            <p role="status" className={`text-sm ${check.ok ? "text-secondary" : "text-primary"}`}>
              {check.ok ? "✅ " : "⚠️ "}
              {check.message}
            </p>
          )}
        </div>
      ) : (
        <form
          onSubmit={(event) => {
            event.preventDefault();
            submit();
          }}
          className="space-y-3"
        >
          <label className="block space-y-2">
            <span className="text-sm font-semibold">Gemini API 키</span>
            {/* 화면에 글자가 보이지 않게 password 로 두고, 브라우저가 기억하지 않게 합니다. */}
            <input
              type="password"
              value={draft}
              onChange={(event) => setDraft(event.target.value)}
              autoComplete="off"
              spellCheck={false}
              placeholder="AIza..."
              className={inputClass}
            />
          </label>
          <label className="flex items-center gap-2 text-sm">
            <input type="checkbox" checked={remember} onChange={(event) => setRemember(event.target.checked)} />
            이 기기에 기억하기 <span className="text-muted">(끄면 이 탭을 닫을 때 지워져요)</span>
          </label>
          {error && (
            <p role="alert" className="text-sm text-primary">
              {error}
            </p>
          )}
          <button type="submit" disabled={!draft.trim()} className={btnPrimary}>
            저장하고 확인
          </button>
        </form>
      )}
    </section>
  );
}
