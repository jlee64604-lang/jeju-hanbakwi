// 이 파일이 하는 일: 관리자 "AI 명령" 탭의 계산(칸 이름 · 값 글자로 바꾸기 · 고른 줄만 고르기). 화면 없이 테스트합니다.
import type { AiChange, AiField, AiProposal, AiValue } from "./types";

/** 입력창 아래 예시. 누르면 입력창이 채워집니다. */
export const AI_EXAMPLES = [
  "요약이 비어 있는 관광지에 한 줄 요약 채워 줘",
  "카테고리가 틀린 곳 찾아 줘",
  "테마 태그가 빠진 곳 채워 줘",
  "지역이 주소와 안 맞는 곳 찾아 줘",
] as const;

export const AI_FIELD_LABELS: Record<AiField, string> = {
  one_liner: "한 줄 요약",
  category: "분류",
  area: "지역",
  theme_tags: "테마",
  indoor: "실내/실외",
  "title.en": "영어 이름",
  "title.zh": "번체 이름",
  "one_liner.en": "영어 한 줄 요약",
  "one_liner.zh": "번체 한 줄 요약",
};

/** 번역 제안에서 고르는 언어. 서버 lang 값과 같습니다. */
export const TRANSLATE_LANGS = [
  { value: "en", label: "영어" },
  { value: "zh", label: "繁體中文" },
] as const;
export type TranslateLang = (typeof TRANSLATE_LANGS)[number]["value"];

/** 저장 기록에 남길 명령 글. */
export const translateCommand = (lang: TranslateLang) =>
  `여행지 번역 제안 (${TRANSLATE_LANGS.find((l) => l.value === lang)?.label})`;

/** 칸의 값을 사람이 읽는 글자로. 빈 값은 "(비어 있음)". */
export function formatAiValue(field: AiField, value: AiValue): string {
  if (field === "indoor") return value === true ? "실내" : "실외";
  if (Array.isArray(value)) return value.length ? value.join(" · ") : "(비어 있음)";
  return value === "" ? "(비어 있음)" : String(value);
}

/** 수정안 한 줄을 가리키는 열쇠. 같은 곳 · 같은 칸은 한 줄뿐이라 이것으로 체크 상태를 기억합니다. */
export const proposalKey = (p: { spot_id: number; field: AiField }) => `${p.spot_id}:${p.field}`;

/** 체크한 줄만 저장 요청 모양으로. (제목 · 이유는 서버가 다시 읽으므로 보내지 않습니다) */
export function pickChanges(proposals: AiProposal[], selected: ReadonlySet<string>): AiChange[] {
  return proposals
    .filter((p) => selected.has(proposalKey(p)))
    .map(({ spot_id, field, before, after }) => ({ spot_id, field, before, after }));
}
