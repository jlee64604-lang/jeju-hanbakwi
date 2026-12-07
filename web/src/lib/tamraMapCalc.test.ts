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
  VIEWS: string[];
  HALLA: number[];
  HOME: { center: number[]; zoom: number; pitch: number; bearing: number };
  SUNSET: { sky: Record<string, unknown>; hills: Record<string, unknown> };
  pickView: (current: string, clicked: string) => string;
  MOODS: Record<string, { sky: Record<string, unknown>; hills: Record<string, unknown> }>;
  HEIGHT: { normal: number; high: number };
  heightFor: (view: string) => number;
  LANDMARKS: { id: string; icon: string; at: number[]; name: Record<string, string> }[];
  landmarkName: (m: { name: Record<string, string> }, lang: string) => string;
  viewCamera: (id: string, cur: { zoom: number; bearing: number }) => { center?: number[]; zoom?: number; pitch: number; bearing: number } | null;
  orbitBearing: (b: number, ms: number, degPerSec?: number) => number;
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

  it("시점마다 카메라 값이 있고, 모두 비스듬히(3D) 본다", () => {
    const cur = { zoom: 10, bearing: 30 };
    C.VIEWS.forEach((v) => expect(C.viewCamera(v, cur)!.pitch).toBeGreaterThanOrEqual(45));
    expect(C.VIEWS).not.toContain("top");   // 위에서 보기는 나침반이 맡음
    expect(C.viewCamera("nope", cur)).toBeNull();
  });
  it("낮게 보기는 방향을 그대로 두고, 여러 번 눌러도 더 확대되지 않는다", () => {
    const first = C.viewCamera("low", { zoom: 9.2, bearing: 30 })!;
    expect(first).toEqual({ pitch: 78, bearing: 30, zoom: 10 });
    expect(C.viewCamera("low", { zoom: first.zoom!, bearing: 30 })!.zoom).toBe(10);   // 한 번 더 계산해도 같음
    expect(C.viewCamera("low", { zoom: 12, bearing: 0 })!.zoom).toBe(12);            // 이미 가까우면 그대로
    expect(C.viewCamera("low", { zoom: 15, bearing: 0 })!.zoom).toBe(13);
  });
  it("같은 단추를 한 번 더 누르면 처음 시점으로", () => {
    expect(C.pickView("low", "low")).toBe("home");
    expect(C.pickView("orbit", "orbit")).toBe("home");
    expect(C.pickView("low", "halla")).toBe("halla");
    expect(C.pickView("", "tilt")).toBe("tilt");
    expect(C.HOME).toEqual({ center: [126.55, 33.38], zoom: 9.2, pitch: 60, bearing: -15 });
  });
  it("일출은 성산 · 우도 쪽을 동쪽 빛으로 본다", () => {
    const cam = C.viewCamera("sunrise", { zoom: 9, bearing: 0 })!;
    expect(cam.center![0]).toBeGreaterThan(126.9);   // 섬 동쪽 끝
    expect(C.MOODS.sunrise.hills["hillshade-illumination-direction"]).toBe(90);
    expect(Object.keys(C.MOODS)).toEqual(["low", "sunrise"]);   // 나머지 시점은 평소 밤바다
  });
  it("높이 강조는 한라산 바라보기에서만, 나머지 · 처음 시점은 평소 높이", () => {
    expect(C.HEIGHT.high).toBeGreaterThan(C.HEIGHT.normal);
    expect(C.heightFor("halla")).toBe(C.HEIGHT.high);
    ["tilt", "low", "sunrise", "orbit", "home"].forEach((v) => expect(C.heightFor(v)).toBe(C.HEIGHT.normal));
  });
  it("명소 이름표는 5곳, 제주 안, 세 언어 이름", () => {
    expect(C.LANDMARKS.map((m) => m.id)).toEqual(["seongsan", "udo", "halla", "sanbang", "biyang"]);
    C.LANDMARKS.forEach(({ at: [lng, lat] }) => { expect(lng).toBeGreaterThan(126.1); expect(lng).toBeLessThan(127); expect(lat).toBeGreaterThan(33.1); expect(lat).toBeLessThan(33.6); });
    expect(C.landmarkName(C.LANDMARKS[1], "en")).toBe("Udo Island");
    expect(C.landmarkName(C.LANDMARKS[1], "ja")).toBe("우도");   // 없는 언어는 한국어
  });
  it("노을은 서쪽에서 비추는 색 값", () => {
    expect(C.SUNSET.hills["hillshade-illumination-direction"]).toBe(270);
    Object.values(C.SUNSET.sky).filter((v) => typeof v === "string").forEach((v) => expect(v).toMatch(/^#[0-9a-f]{6}$/));
  });
  it("한라산 보기는 한라산 가운데로", () => expect(C.viewCamera("halla", { zoom: 9, bearing: 90 })!.center).toEqual(C.HALLA));
  it("한 바퀴 돌기는 시간만큼 돌고 -180 ~ 180 안에 머문다", () => {
    expect(C.orbitBearing(0, 1000)).toBeCloseTo(6);
    expect(C.orbitBearing(178, 1000)).toBeCloseTo(-176);
    expect(C.orbitBearing(-15, 500, 10)).toBeCloseTo(-10);
  });
});
