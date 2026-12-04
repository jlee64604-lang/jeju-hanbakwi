// 로그인(회원가입) 전에 받는 개인정보 동의 — 계산만 모은 파일(화면 · 저장소를 직접 부르지 않음).
// TAMRA 화면(public/tamra/planner.js)도 같은 키 · 같은 버전을 씁니다. 한쪽에서 동의하면 다른 쪽에서 다시 묻지 않게 하려는 것입니다.
// 두 파일의 값이 같은지는 consent.test.ts 가 확인합니다.

/** 방침 내용이 바뀌면 이 날짜를 올립니다. 그러면 이미 동의한 사람에게도 다시 묻습니다. */
export const CONSENT_VERSION = "2026-12-04";
export const CONSENT_KEY = "tamra-privacy-consent";

export type ConsentRecord = { version: string; at: string };

/** 저장된 글(JSON)이 지금 방침 버전에 대한 동의인가. 비었거나 깨졌거나 옛 버전이면 false. */
export function hasConsented(raw: string | null | undefined, version: string = CONSENT_VERSION): boolean {
  if (!raw) return false;
  try {
    const record = JSON.parse(raw) as Partial<ConsentRecord> | null;
    return !!record && record.version === version && typeof record.at === "string" && record.at.length > 0;
  } catch {
    return false;
  }
}

/** 동의했다는 기록 한 줄. 언제 · 어느 버전에 동의했는지만 남깁니다(이름 · 이메일은 넣지 않음). */
export function makeRecord(now: Date = new Date(), version: string = CONSENT_VERSION): string {
  return JSON.stringify({ version, at: now.toISOString() } satisfies ConsentRecord);
}
