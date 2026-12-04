// TAMRA 미니게임 연결 파일(public/tamra/games/tamra-link.js) — 게임에서 찍은 스탬프가 패스포트와 같은 모양으로 저장되는지.
import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { describe, expect, it } from "vitest";

type Stamps = Record<string, boolean[]>;
type Link = {
  STAMP_KEY: string;
  addStamp: (stamps: unknown, courseId: string) => { stamps: Stamps; index: number };
  stampCourse: (courseId: string) => number;
  text: (key: string) => string;
};

/** 파일을 화면처럼 그대로 실행합니다. store 는 가짜 브라우저 저장소(없으면 쓰기 실패하는 저장소). */
function load(store: Record<string, string> | null): Link {
  const source = readFileSync(path.resolve(import.meta.dirname, "../../public/tamra/games/tamra-link.js"), "utf8");
  const localStorage = store
    ? { getItem: (k: string) => store[k] ?? null, setItem: (k: string, v: string) => { store[k] = v; } }
    : { getItem: () => { throw new Error("막힘"); }, setItem: () => { throw new Error("막힘"); } };
  const sandbox: { TamraLink?: Link } = {};
  vm.runInNewContext(source, { globalThis: sandbox, localStorage });
  return sandbox.TamraLink!;
}

describe("미니게임 → 주신 패스포트 스탬프", () => {
  it("그 코스의 첫 빈 칸을 채우고, 다른 코스는 건드리지 않는다", () => {
    const L = load({});
    const before = { yeongdeung: [true, false, false], seolmundae: [true, true, false] };
    const r = L.addStamp(before, "yeongdeung");
    expect(r.index).toBe(1);
    expect(r.stamps).toEqual({ yeongdeung: [true, true, false], seolmundae: [true, true, false] });
    expect(before.yeongdeung).toEqual([true, false, false]); // 원래 표는 그대로
  });

  it("세 칸이 다 차 있으면 -1, 모양이 틀린 값(게임이 예전에 쓰던 배열)은 빈 표로 본다", () => {
    const L = load({});
    expect(L.addStamp({ jacheongbi: [true, true, true] }, "jacheongbi").index).toBe(-1);
    expect(L.addStamp([true, false, false], "jacheongbi")).toEqual({ stamps: { jacheongbi: [true, false, false] }, index: 0 });
    expect(L.addStamp(null, "seolmundae").index).toBe(0);
  });

  it("stampCourse 는 TAMRA 페이지와 같은 키(tamra-stamps)에 저장한다", () => {
    const store: Record<string, string> = { "tamra-stamps": JSON.stringify({ seolmundae: [false, false, false] }) };
    const L = load(store);
    expect(L.STAMP_KEY).toBe("tamra-stamps");
    expect(L.stampCourse("seolmundae")).toBe(0);
    expect(JSON.parse(store["tamra-stamps"])).toEqual({ seolmundae: [true, false, false] });
  });

  it("저장소를 못 쓰면(시크릿 창 등) 오류 없이 -1, 안내는 한국어 기본", () => {
    const L = load(null);
    expect(L.stampCourse("yeongdeung")).toBe(-1);
    expect(L.text("back")).toBe("← TAMRA 로 돌아가기");
  });

  it("사이트에서 고른 언어로 안내한다", () => {
    expect(load({ "tamra-lang": JSON.stringify("en") }).text("back")).toBe("← Back to TAMRA");
    expect(load({ "tamra-lang": JSON.stringify("zh-TW") }).text("stamped")).toContain("護照");
  });
});

describe("투어 코스 → 그 수호신 미니게임 단추", () => {
  const tamra = path.resolve(import.meta.dirname, "../../public/tamra");
  const html = readFileSync(path.join(tamra, "index.html"), "utf8");
  const ids = [...html.matchAll(/^\s*id: "(\w+)", emoji:/gm)].map((m) => m[1]);

  it("코스마다 같은 이름의 게임 파일이 있다", () => {
    expect(ids).toEqual(["seolmundae", "yeongdeung", "jacheongbi"]);
    for (const id of ids) expect(existsSync(path.join(tamra, "games", `${id}.html`))).toBe(true);
  });

  it("코스 상세가 games/<코스>.html 로 잇고, 단추 문구가 세 언어 모두 있다", () => {
    const detail = html.slice(html.indexOf("function renderDetail("), html.indexOf("function renderDishes("));
    expect(detail).toContain('href="games/${c.id}.html"');
    expect(html.match(/gameBtn: "[^"]*\{deity\}[^"]*"/g)).toHaveLength(3);
    expect(html.match(/gameNote: "[^"]+"/g)).toHaveLength(3);
  });
});
