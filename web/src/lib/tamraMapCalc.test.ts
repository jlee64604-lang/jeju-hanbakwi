// TAMRA 3D 지도(팝업)의 계산 — public/tamra/map.js 를 화면 없이 확인합니다.
import { readFileSync } from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { beforeAll, describe, expect, it } from "vitest";

type Place = { id: string; kind: string; location: { lat: number; lng: number } };
type Calc = {
  KINDS: string[];
  COLORS: Record<string, string>;
  kindsPresent: (p: Place[]) => string[];
  filterByKind: (p: Place[], k: string) => Place[];
  visitedCount: (p: Place[], v: Set<string>) => number;
  toggled: (v: Set<string>, id: string) => Set<string>;
  boundsOf: (p: Place[]) => number[][] | null;
  mapStyle: () => { layers: { id: string }[]; terrain: { source: string } };
};

let C: Calc;
beforeAll(() => {
  const sandbox: Record<string, unknown> = {};
  vm.runInNewContext(readFileSync(path.join(process.cwd(), "public/tamra/map.js"), "utf8"), Object.assign(sandbox, { globalThis: sandbox }));
  C = sandbox.TamraMapCalc as Calc;
});

const at = (id: string, kind: string, lat = 33.4, lng = 126.5): Place => ({ id, kind, location: { lat, lng } });
const PLACES = [at("a", "food", 33.3, 126.2), at("b", "brewery", 33.5, 126.9), at("c", "food")];

describe("TamraMapCalc", () => {
  it("모든 종류에 색이 있다", () => C.KINDS.forEach((k) => expect(C.COLORS[k]).toMatch(/^#[0-9a-f]{6}$/)));
  it("있는 종류만 정해진 순서로", () => expect(C.kindsPresent(PLACES)).toEqual(["brewery", "food"]));
  it("종류로 거르고, 빈 값이면 전체", () => {
    expect(C.filterByKind(PLACES, "food").map((p) => p.id)).toEqual(["a", "c"]);
    expect(C.filterByKind(PLACES, "")).toHaveLength(3);
  });
  it("다녀온 곳은 목록에 있는 것만 센다", () => expect(C.visitedCount(PLACES, new Set(["a", "zzz"]))).toBe(1));
  it("toggled 는 원본을 바꾸지 않고 더하고 지운다", () => {
    const base = new Set(["a"]);
    expect([...C.toggled(base, "b")]).toEqual(["a", "b"]);
    expect([...C.toggled(base, "a")]).toEqual([]);
    expect([...base]).toEqual(["a"]);
  });
  it("점을 모두 담는 범위, 없으면 null", () => {
    expect(C.boundsOf(PLACES)).toEqual([[126.2, 33.3], [126.9, 33.5]]);
    expect(C.boundsOf([])).toBeNull();
  });
  it("지도 모양은 땅 높이(3D)와 그림자를 쓴다", () => {
    const s = C.mapStyle();
    expect(s.terrain.source).toBe("dem");
    expect(s.layers.map((l) => l.id)).toEqual(["base", "hills"]);
  });
});
