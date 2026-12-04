// 제주어 사전의 묶음 · 검색 — public/tamra/planner.js 를 화면 없이 확인합니다.
import { readFileSync } from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { beforeAll, describe, expect, it } from "vitest";

type D = { id: string; word: string; category: string; standard: string; explain: string; en: string; also?: string[] };
type P = { dialectGroup: (c: string) => string; dialectGroups: (i: D[]) => string[]; filterDialect: (i: D[], g: string, q: string) => D[] };

let T: P;
beforeAll(() => {
  const sandbox: Record<string, unknown> = {};
  vm.runInNewContext(readFileSync(path.join(process.cwd(), "public/tamra/planner.js"), "utf8"), Object.assign(sandbox, { globalThis: sandbox }));
  T = sandbox.TamraPlanner as P;
});

const d = (id: string, word: string, category: string, extra: Partial<D> = {}): D => ({ id, word, category, standard: "뜻", explain: "설명", en: "english", ...extra });
const ITEMS = [d("a", "올레", "주거·생활", { standard: "골목길" }), d("b", "숨비소리", "바다·해녀"), d("c", "감저", "음식·농사", { standard: "고구마", en: "Sweet Potato" }), d("e", "테왁", "바다·해녀", { also: ["테왁"] })];

describe("제주어 사전", () => {
  it("분류의 첫 마디로 묶는다", () => {
    expect(T.dialectGroup("바다·해녀")).toBe("바다");
    expect(T.dialectGroup("방언 · 인사말")).toBe("방언");
    expect(T.dialectGroup("자연")).toBe("자연");
  });
  it("묶음은 처음 나온 순서, 중복 없이", () => expect(T.dialectGroups(ITEMS)).toEqual(["주거", "바다", "음식"]));
  it("묶음으로 거르고, 빈 값이면 전체", () => {
    expect(T.filterDialect(ITEMS, "바다", "").map((i) => i.id)).toEqual(["b", "e"]);
    expect(T.filterDialect(ITEMS, "", "")).toHaveLength(4);
  });
  it("검색은 제주어 · 표준어 뜻 · 영어를 대소문자 · 공백 무시하고 찾는다", () => {
    expect(T.filterDialect(ITEMS, "", " 고구마 ").map((i) => i.id)).toEqual(["c"]);
    expect(T.filterDialect(ITEMS, "", "sweet potato").map((i) => i.id)).toEqual(["c"]);
    expect(T.filterDialect(ITEMS, "", "올레").map((i) => i.id)).toEqual(["a"]);
  });
  it("묶음과 검색어를 함께 쓰고, 없으면 빈 목록", () => {
    expect(T.filterDialect(ITEMS, "바다", "숨비").map((i) => i.id)).toEqual(["b"]);
    expect(T.filterDialect(ITEMS, "음식", "올레")).toEqual([]);
  });
});

describe("음성 → WAV", () => {
  it("16kHz 모노 16비트 WAV 머리말과 표본 크기가 맞다", () => {
    const W = (T as unknown as { wavFromSamples: (s: number[], r: number) => Uint8Array }).wavFromSamples;
    const wav = W([0, 1, -1, 2, -2], 16000), v = new DataView(wav.buffer);
    const tag = (at: number) => String.fromCharCode(...wav.slice(at, at + 4));
    expect([tag(0), tag(8), tag(12), tag(36)]).toEqual(["RIFF", "WAVE", "fmt ", "data"]);
    expect(wav.length).toBe(44 + 5 * 2);
    expect([v.getUint32(24, true), v.getUint16(22, true), v.getUint16(34, true)]).toEqual([16000, 1, 16]);
    expect([v.getInt16(44, true), v.getInt16(46, true), v.getInt16(48, true), v.getInt16(50, true), v.getInt16(52, true)]).toEqual([0, 32767, -32768, 32767, -32768]); // 범위 밖은 잘라 냄
  });
});

describe("여행 제주어", () => {
  type TP = { category: string; jeju: string };
  const TT = () => T as unknown as { travelCategories: (i: TP[]) => string[]; filterTravel: (i: TP[], c: string) => TP[] };
  const TRAVEL: TP[] = [
    { category: "인사", jeju: "혼저 옵서" },
    { category: "관광지", jeju: "오름" },
    { category: "인사", jeju: "안녕 하우꽈?" },
  ];

  it("분류를 처음 나온 순서대로 한 번씩만 돌려준다", () => {
    expect(TT().travelCategories(TRAVEL)).toEqual(["인사", "관광지"]);
  });

  it("분류를 고르면 그것만, 비우면 전체를 돌려준다", () => {
    expect(TT().filterTravel(TRAVEL, "인사").map((i) => i.jeju)).toEqual(["혼저 옵서", "안녕 하우꽈?"]);
    expect(TT().filterTravel(TRAVEL, "")).toHaveLength(3);
    expect(TT().filterTravel(TRAVEL, "없는분류")).toEqual([]);
  });
});
