"use client";

// 이 파일이 하는 일: 제주어 낱말 한 건의 추가·수정 입력을 받습니다. 출처가 1개 이상 있어야 저장됩니다.
import { useState, type FormEvent } from "react";
import { X } from "lucide-react";
import { btnOutline, btnPrimary, inputClass } from "@/components/ui";
import { errorMessage } from "@/lib/api";
import {
  MAX_SOURCES, dialectFormBody, dialectFormProblem, dialectToForm, emptyDialectForm, type DialectFormValues,
} from "@/lib/adminDialect";
import type { AdminDialectItem, DialectBody } from "@/lib/types";

const labelClass = "block space-y-1.5 text-sm";
const textareaClass = "w-full rounded-card border border-line bg-surface px-4 py-2.5 text-sm placeholder:text-muted";

export function DialectForm({ item, onSubmit, onClose }: {
  item: AdminDialectItem | null;
  onSubmit: (body: DialectBody) => Promise<void>;
  onClose: () => void;
}) {
  const isNew = item === null;
  const [values, setValues] = useState<DialectFormValues>(() => item ? dialectToForm(item) : emptyDialectForm());
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const set = <K extends keyof DialectFormValues>(key: K, value: DialectFormValues[K]) =>
    setValues((previous) => ({ ...previous, [key]: value }));
  const setSource = (index: number, key: "name" | "url", value: string) =>
    set("sources", values.sources.map((source, i) => i === index ? { ...source, [key]: value } : source));

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const problem = dialectFormProblem(values);
    if (problem) { setError(problem); return; }
    setBusy(true);
    setError(null);
    try {
      await onSubmit(dialectFormBody(values));
      onClose();
    } catch (cause) {
      setError(errorMessage(cause));
    } finally {
      setBusy(false);
    }
  }

  const title = isNew ? "제주어 낱말 추가" : "제주어 낱말 수정";
  return (
    <div className="fixed inset-0 z-50 overflow-y-auto bg-black/40 p-4">
      <form role="dialog" aria-modal="true" aria-label={title} onSubmit={submit}
        className="mx-auto my-6 w-full max-w-2xl space-y-5 rounded-card bg-surface p-5 sm:p-7">
        <div className="flex items-start justify-between gap-4">
          <div>
            <h2 className="text-lg font-bold">{title}</h2>
            {item && <p className="mt-1 text-xs text-muted">{item.id}</p>}
          </div>
          <button type="button" onClick={onClose} aria-label="닫기" className="text-muted hover:text-ink"><X size={20} aria-hidden="true" /></button>
        </div>

        <div className="grid gap-3 sm:grid-cols-2">
          <label className={labelClass}><span className="font-semibold">제주어 낱말 · 필수</span>
            <input required maxLength={40} value={values.word} onChange={(e) => set("word", e.target.value)} className={inputClass} /></label>
          <label className={labelClass}><span className="font-semibold">분류 · 필수</span>
            <input required maxLength={30} placeholder="예: 세시풍속, 바다·해녀" value={values.category} onChange={(e) => set("category", e.target.value)} className={inputClass} /></label>
        </div>
        <label className={labelClass}><span className="font-semibold">표준어 풀이 · 필수</span>
          <input required maxLength={200} value={values.standard} onChange={(e) => set("standard", e.target.value)} className={inputClass} /></label>
        <label className={labelClass}><span className="font-semibold">설명 · 필수</span>
          <textarea required rows={4} maxLength={1200} value={values.explain} onChange={(e) => set("explain", e.target.value)} className={textareaClass} />
          <span className="text-xs text-muted">출처 내용을 우리 말로 풀어 써 주세요. 출처 글을 그대로 옮기지 않습니다.</span></label>
        <label className={labelClass}><span className="font-semibold">English · 선택</span>
          <input maxLength={300} value={values.en} onChange={(e) => set("en", e.target.value)} className={inputClass} /></label>
        <label className={labelClass}><span className="font-semibold">한자 · 다른 표기 · 선택</span>
          <input placeholder="쉼표(,)로 나눠 적기" value={values.also} onChange={(e) => set("also", e.target.value)} className={inputClass} /></label>

        <fieldset className="space-y-3 rounded-card bg-sand p-4"><legend className="font-semibold">출처 · 1개 이상 필수</legend>
          <p className="text-xs text-muted">직접 열어 확인한 출처만 적어 주세요. 주소는 http:// 또는 https:// 로 시작해야 합니다.</p>
          {values.sources.map((source, index) => (
            <div key={index} className="grid gap-2 sm:grid-cols-[1fr_1.4fr_auto]">
              <input aria-label={`출처 ${index + 1} 이름`} placeholder="출처 이름" maxLength={200} value={source.name} onChange={(e) => setSource(index, "name", e.target.value)} className={inputClass} />
              <input aria-label={`출처 ${index + 1} 주소`} placeholder="https://" maxLength={500} value={source.url} onChange={(e) => setSource(index, "url", e.target.value)} className={inputClass} />
              <button type="button" className={btnOutline} disabled={values.sources.length === 1}
                onClick={() => set("sources", values.sources.filter((_, i) => i !== index))}>빼기</button>
            </div>
          ))}
          {values.sources.length < MAX_SOURCES && (
            <button type="button" className={btnOutline} onClick={() => set("sources", [...values.sources, { name: "", url: "" }])}>출처 더하기</button>
          )}
        </fieldset>

        <label className="flex items-start gap-2 text-sm">
          <input type="checkbox" checked={values.verified} onChange={(e) => set("verified", e.target.checked)} className="mt-0.5 size-4 accent-primary" />
          <span><strong>출처를 열어 확인했어요</strong> — 체크해야 공개 사전에 나옵니다. 체크하지 않으면 임시 저장입니다.</span>
        </label>
        <label className={labelClass}><span className="font-semibold">내부 메모 · 선택(공개 안 됨)</span>
          <textarea rows={2} maxLength={500} value={values.note} onChange={(e) => set("note", e.target.value)} className={textareaClass} /></label>

        {error && <p role="alert" className="text-sm text-primary">{error}</p>}
        <div className="flex flex-wrap justify-end gap-2">
          <button type="button" onClick={onClose} className={btnOutline}>취소</button>
          <button type="submit" disabled={busy} className={btnPrimary}>{busy ? "저장 중…" : "저장"}</button>
        </div>
      </form>
    </div>
  );
}
