// TAMRA 3D 지도(팝업)의 계산 — public/tamra/map.js 를 화면 없이 확인합니다.
import { readFileSync } from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { beforeAll, describe, expect, it } from "vitest";

type Style = { layers: { id: string; type: string; paint?: Record<string, unknown>; layout?: Record<string, unknown> }[]; sources: Record<string, unknown>; terrain?: { source: string }; sky?: unknown };
type Place = { id: string; kind: string; location: { lat: number; lng: number } };
type Calc = {
  KINDS: string[];
  COLORS: Record<string, string>;
  EMOJI: Record<string, string>;
  themeStyle: (b: Style) => Style;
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
  it("모든 종류에 이모지가 있다", () => C.KINDS.forEach((k) => expect(C.EMOJI[k]).toBeTruthy()));

  describe("themeStyle", () => {
    const base: Style = {
      sources: { openmaptiles: {} },
      layers: [
        { id: "background", type: "background", paint: { "background-color": "#fff" } },
        { id: "water", type: "fill", paint: { "fill-color": "#ccc" } },
        { id: "waterway", type: "line", paint: {} },
        { id: "building", type: "fill", paint: {} },
        { id: "railway", type: "line", paint: {} },
        { id: "label_city", type: "symbol", paint: { "text-color": "#000" }, layout: { "text-field": ["get", "name:latin"] } },
      ],
    };
    it("원본은 건드리지 않고 새 스타일을 돌려준다", () => {
      const before = JSON.stringify(base);
      C.themeStyle(base);
      expect(JSON.stringify(base)).toBe(before);
    });
    it("번잡한 층은 빼고, 해안선 빛 · 그림자 · 3D · 하늘을 더한다", () => {
      const s = C.themeStyle(base);
      const ids = s.layers.map((l) => l.id);
      expect(ids).not.toContain("building");
      expect(ids).not.toContain("railway");
      expect(ids).toEqual(expect.arrayContaining(["coast", "hills"]));
      expect(ids.indexOf("hills")).toBeLessThan(ids.indexOf("waterway"));
      expect(s.terrain?.source).toBe("dem");
      expect(s.sky).toBeTruthy();
      expect(Object.keys(s.sources)).toEqual(expect.arrayContaining(["openmaptiles", "dem", "shade"]));
    });
    it("바탕 · 물을 탐라 어두운 색으로 칠한다", () => {
      const s = C.themeStyle(base);
      expect(s.layers.find((l) => l.id === "background")?.paint?.["background-color"]).not.toBe("#fff");
      expect(s.layers.find((l) => l.id === "water")?.paint?.["fill-color"]).not.toBe("#ccc");
    });
    it("지명은 한글 이름을 먼저 쓴다", () => {
      const label = C.themeStyle(base).layers.find((l) => l.id === "label_city");
      expect(JSON.stringify(label?.layout?.["text-field"])).toContain("name:ko");
    });
  });
});
