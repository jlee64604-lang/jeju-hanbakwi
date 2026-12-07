// 탐라 가이드(아카이브) 검색 — public/tamra/planner.js 의 filterArchive · filterBreweries 를 화면 없이 확인합니다.
import { readFileSync } from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { beforeAll, describe, expect, it } from "vitest";

type Text = { ko: string; en: string; zh: string };
type Item = { id: string; name: Text; summary: Text };
type Brew = { id: string; name: string; area: string; summary: string; highlight: { name: string } };
type P = { filterArchive: (i: Item[], q: string) => Item[]; filterBreweries: (b: Brew[], q: string) => Brew[] };

let T: P;
beforeAll(() => {
  const sandbox: Record<string, unknown> = {};
  vm.runInNewContext(readFileSync(path.join(process.cwd(), "public/tamra/planner.js"), "utf8"), Object.assign(sandbox, { globalThis: sandbox }));
  T = sandbox.TamraPlanner as P;
});

const text = (ko: string, en = ko, zh = ko): Text => ({ ko, en, zh });
const ITEMS: Item[] = [
  { id: "myth-a", name: text("설문대할망", "Seolmundae Halmang", "設門大奶奶"), summary: text("한라산을 만든 거인 여신", "The giant goddess who made Hallasan", "創造漢拏山的巨人女神") },
  { id: "spot-3", name: text("만장굴"), summary: text("용암이 만든 긴 동굴입니다.") },
  { id: "spot-7", name: text("정방폭포"), summary: text("바다로 곧장 떨어지는 폭포입니다.") },
];
const BREWS: Brew[] = [
  { id: "b1", name: "제주 와이너리", area: "애월", summary: "감귤 와인을 빚는 곳", highlight: { name: "감귤 와인" } },
  { id: "b2", name: "고소리술 양조장", area: "서귀포", summary: "고소리로 증류한 술", highlight: { name: "고소리술" } },
];
const ids = (list: { id: string }[]) => list.map((i) => i.id);

describe("가이드 항목 검색", () => {
  it("검색어가 비거나 공백이면 모두 돌려준다", () => {
    expect(T.filterArchive(ITEMS, "")).toHaveLength(3);
    expect(T.filterArchive(ITEMS, "   ")).toHaveLength(3);
  });
  it.each(["만장", "  폭포 ", "HALLASAN", "漢拏", "myth-a"])("%s 로 찾는다(이름 · 소개 · 영어 · 번체 · id)", (q) => {
    expect(T.filterArchive(ITEMS, q)).toHaveLength(1);
  });
  it("화면 언어와 상관없이 다른 언어 글로도 찾는다", () => {
    expect(ids(T.filterArchive(ITEMS, "seolmundae"))).toEqual(["myth-a"]);
    expect(ids(T.filterArchive(ITEMS, "설문대"))).toEqual(["myth-a"]);
  });
  it("띄어쓰기로 나눈 낱말이 모두 들어 있어야 한다", () => {
    expect(ids(T.filterArchive(ITEMS, "바다 폭포"))).toEqual(["spot-7"]);
    expect(T.filterArchive(ITEMS, "바다 동굴")).toEqual([]);
  });
  it("일치하는 것이 없으면 빈 목록이고, 목록이 없어도 오류 없이 빈 목록", () => {
    expect(T.filterArchive(ITEMS, "없는곳")).toEqual([]);
    expect(T.filterArchive(undefined as unknown as Item[], "a")).toEqual([]);
  });
});

describe("양조장 검색", () => {
  it.each([["와이너리", "b1"], ["서귀포", "b2"], ["감귤", "b1"], ["고소리술", "b2"]])("%s → %s", (q, id) => {
    expect(ids(T.filterBreweries(BREWS, q))).toEqual([id]);
  });
  it("검색어가 비면 모두, 없으면 빈 목록", () => {
    expect(T.filterBreweries(BREWS, "")).toHaveLength(2);
    expect(T.filterBreweries(BREWS, "맥주")).toEqual([]);
  });
});
