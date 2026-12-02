// TAMRA 화면(public/tamra/index.html)의 음주운전 금지 안내를 확인합니다.
// 술이 중심인 서비스라, 어느 언어로 보든 투어 일정 옆에 이 안내가 빠지면 안 됩니다.
import { readFileSync } from "node:fs";
import path from "node:path";
import { describe, expect, it } from "vitest";

const html = readFileSync(path.resolve(import.meta.dirname, "../../public/tamra/index.html"), "utf8");

/** 문구 표(I18N)에서 한 언어 덩어리만 잘라 냅니다. (다음 언어가 시작하기 전까지) */
function langBlock(start: string, next: string | null): string {
  const from = html.indexOf(start);
  const to = next ? html.indexOf(next, from) : html.indexOf("\n};", from);
  return html.slice(from, to);
}

describe("음주운전 금지 안내", () => {
  const blocks = {
    ko: langBlock("  ko: {", '  "zh-TW": {'),
    zhTw: langBlock('  "zh-TW": {', "  en: {"),
    en: langBlock("  en: {", null),
  };

  it.each(Object.entries(blocks))("%s 문구가 있고 비어 있지 않다", (_lang, block) => {
    const m = block.match(/noDrive: "([^"]+)"/);
    expect(m?.[1].length).toBeGreaterThan(10);
  });

  it("세 언어가 각자 맞는 말로 적혀 있다", () => {
    expect(blocks.ko).toMatch(/noDrive: "[^"]*음주운전/);
    expect(blocks.zhTw).toMatch(/noDrive: "[^"]*酒後/);
    expect(blocks.en).toMatch(/noDrive: "[^"]*drink and drive/);
  });

  it("AI 신탁 결과(퀴즈 · 내 리스트 모두 같은 그리기)에도 그린다", () => {
    const plan = html.slice(html.indexOf("function planHtml("), html.indexOf("async function runPlan("));
    expect(plan).toContain('t("noDrive")');
    expect(plan).toContain('t("tastingDay")');   // 시음 날 → 대중교통 · 택시
    expect(plan).toContain('t("soberTitle")');   // 논알코올 대안
  });

  it("메뉴 이름은 AI 신탁 플래너(세 언어)", () => {
    expect(blocks.ko).toContain('navOracle: "AI 신탁 플래너"');
    expect(blocks.zhTw).toContain('navOracle: "AI 神諭規劃"');
    expect(blocks.en).toContain('navOracle: "AI Oracle Planner"');
  });

  it("투어 코스 상세에서 추천 일정 바로 위에 그린다", () => {
    const detail = html.slice(html.indexOf("function renderDetail()"), html.indexOf("function renderDishes()"));
    const warn = detail.indexOf('t("noDrive")');
    expect(warn).toBeGreaterThan(-1);
    expect(warn).toBeLessThan(detail.indexOf('t("itinTitle")'));
  });
});
