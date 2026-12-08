import type { AdminDialectItem, DialectBody, DialectSource } from "./types";

// 이 파일이 하는 일: 제주어 사전 관리 화면의 계산(폼 값 ↔ 서버 본문, 검색, 상태 이름). 화면 없이 테스트합니다.

export const MAX_SOURCES = 5;

export type DialectFormValues = {
  word: string; category: string; standard: string; explain: string; en: string;
  also: string;                 // 쉼표로 나눠 적은 다른 표기
  sources: DialectSource[];     // 열어 확인한 출처(1~5개)
  verified: boolean; note: string;
};

export const emptyDialectForm = (): DialectFormValues => ({
  word: "", category: "", standard: "", explain: "", en: "", also: "",
  sources: [{ name: "", url: "" }], verified: false, note: "",
});

export const dialectToForm = (item: AdminDialectItem): DialectFormValues => ({
  word: item.word, category: item.category, standard: item.standard, explain: item.explain, en: item.en,
  also: item.also.join(", "),
  sources: item.sources.length > 0 ? item.sources.map((source) => ({ ...source })) : [{ name: "", url: "" }],
  verified: item.verified, note: item.note,
});

/** 쉼표(,)나 줄바꿈으로 나눈 다른 표기를 목록으로. 빈 칸 · 겹침은 뺀다. */
export function splitAlso(text: string): string[] {
  return [...new Set(text.split(/[,\n]/).map((part) => part.trim()).filter(Boolean))];
}

/** 이름과 주소가 모두 빈 줄은 버린다(서버는 1~5개의 완성된 출처만 받는다). */
export const filledSources = (sources: DialectSource[]) =>
  sources.map((s) => ({ name: s.name.trim(), url: s.url.trim() })).filter((s) => s.name !== "" || s.url !== "");

export function dialectFormBody(values: DialectFormValues): DialectBody {
  return {
    word: values.word.trim(), category: values.category.trim(), standard: values.standard.trim(),
    explain: values.explain.trim(), en: values.en.trim(), also: splitAlso(values.also),
    sources: filledSources(values.sources), verified: values.verified, note: values.note.trim(),
  };
}

/** 서버로 보내기 전에 화면에서 먼저 알려 줄 문제. 없으면 null (최종 확인은 서버가 한다). */
export function dialectFormProblem(values: DialectFormValues): string | null {
  const sources = filledSources(values.sources);
  if (sources.length === 0) return "출처를 1개 이상 적어 주세요. 열어 확인한 출처가 있어야 저장할 수 있어요.";
  if (sources.some((s) => s.name === "" || !/^https?:\/\/\S+$/.test(s.url))) {
    return "출처마다 이름과 http:// 또는 https:// 로 시작하는 주소를 함께 적어 주세요.";
  }
  return null;
}

export type DialectStatus = "공개" | "확인 전" | "숨김";

/** 숨김이 가장 앞서고, 확인(verified) 안 한 낱말은 공개 사전에 나오지 않는다. */
export const dialectStatus = (item: Pick<AdminDialectItem, "hidden" | "verified">): DialectStatus =>
  item.hidden ? "숨김" : item.verified ? "공개" : "확인 전";

export function searchAdminDialect(items: AdminDialectItem[], query: string) {
  const term = query.trim().normalize().toLowerCase();
  if (!term) return items;
  return items.filter((item) => [
    item.id, item.word, item.category, item.standard, item.explain, item.en, ...item.also,
  ].some((value) => value.normalize().toLowerCase().includes(term)));
}
