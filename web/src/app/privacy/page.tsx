// 개인정보 처리방침 — 글은 lib/privacyPolicy.ts 한 곳에 있습니다(동의창과 같은 내용).
import type { Metadata } from "next";
import { PRIVACY_CONTACT, POLICY_SECTIONS, POLICY_UPDATED } from "@/lib/privacyPolicy";
import { card } from "@/components/ui";

export const metadata: Metadata = { title: "개인정보 처리방침" };

export default function PrivacyPage() {
  return (
    <article className="mx-auto max-w-2xl space-y-4">
      <h1 className="text-2xl font-bold">개인정보 처리방침</h1>
      <p className="text-sm text-muted">시행일 {POLICY_UPDATED} · 학습용으로 쓴 글이며 법률 검토를 받은 것이 아닙니다.</p>
      {POLICY_SECTIONS.map((section) => (
        <section key={section.title} className={`${card} space-y-2 p-5`}>
          <h2 className="font-semibold">{section.title}</h2>
          {section.body.map((line) => (
            <p key={line} className="text-sm leading-relaxed">
              {line}
            </p>
          ))}
        </section>
      ))}
      <section className={`${card} space-y-2 p-5`}>
        <h2 className="font-semibold">7. 문의 · 삭제 요청</h2>
        <p className="text-sm">{PRIVACY_CONTACT || "문의처는 준비 중이에요. (운영자가 채워야 하는 값입니다)"}</p>
      </section>
    </article>
  );
}
