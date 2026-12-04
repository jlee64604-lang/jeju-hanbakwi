"use client";

// 이 파일이 하는 일: 구글 로그인(회원가입) 바로 앞에서 개인정보 수집 · 이용 동의를 받는 창.
// 글은 lib/privacyPolicy.ts 한 곳에서 가져옵니다(방침 페이지와 같은 내용). 동의 기록은 lib/consent.ts 가 만듭니다.
import { useEffect, useRef, useState } from "react";
import { ShieldCheck } from "lucide-react";
import { CONSENT_SUMMARY } from "@/lib/privacyPolicy";
import { PRIVACY_LINK_TEXT } from "@/lib/brand";
import { btnOutline, btnPrimary } from "./ui";

export function ConsentDialog({ onAgree, onCancel }: { onAgree: () => void; onCancel: () => void }) {
  const [agreed, setAgreed] = useState(false);
  const [adult, setAdult] = useState(false);
  const closeRef = useRef<HTMLButtonElement>(null);

  // 열리면 키보드 초점을 창 안으로, Esc 로 닫기
  useEffect(() => {
    closeRef.current?.focus();
    const onKey = (event: KeyboardEvent) => event.key === "Escape" && onCancel();
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [onCancel]);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4" onClick={onCancel}>
      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby="consent-title"
        onClick={(event) => event.stopPropagation()}
        className="w-full max-w-md space-y-4 rounded-card bg-surface p-6"
      >
        <h2 id="consent-title" className="flex items-center gap-2 font-semibold">
          <ShieldCheck size={20} aria-hidden="true" />
          가입 전에 확인해 주세요
        </h2>
        <dl className="space-y-2 rounded-card bg-sand p-4 text-sm">
          {CONSENT_SUMMARY.map((row) => (
            <div key={row.label}>
              <dt className="font-semibold">{row.label}</dt>
              <dd className="text-muted">{row.text}</dd>
            </div>
          ))}
        </dl>
        <a href="/privacy" target="_blank" rel="noopener noreferrer" className="block text-sm underline">
          {PRIVACY_LINK_TEXT} 전체 보기
        </a>
        <label className="flex items-start gap-2 text-sm">
          <input type="checkbox" checked={agreed} onChange={(e) => setAgreed(e.target.checked)} className="mt-1" />
          <span>(필수) 개인정보 수집 · 이용에 동의합니다.</span>
        </label>
        <label className="flex items-start gap-2 text-sm">
          <input type="checkbox" checked={adult} onChange={(e) => setAdult(e.target.checked)} className="mt-1" />
          <span>(필수) 만 14세 이상입니다.</span>
        </label>
        <p className="text-xs text-muted">동의하지 않아도 로그인이 필요 없는 기능은 쓸 수 있어요.</p>
        <div className="flex gap-2">
          <button type="button" ref={closeRef} onClick={onCancel} className={`${btnOutline} flex-1`}>
            동의하지 않음
          </button>
          <button type="button" disabled={!(agreed && adult)} onClick={onAgree} className={`${btnPrimary} flex-1`}>
            동의하고 구글로 계속
          </button>
        </div>
      </div>
    </div>
  );
}
