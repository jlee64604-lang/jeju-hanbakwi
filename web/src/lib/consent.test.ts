import { readFileSync } from "node:fs";
import path from "node:path";
import { describe, expect, it } from "vitest";
import { CONSENT_KEY, CONSENT_VERSION, hasConsented, makeRecord } from "./consent";

describe("개인정보 동의 기록", () => {
  it("동의하면 기록이 남고, 같은 버전이면 다시 묻지 않는다", () => {
    const raw = makeRecord(new Date("2026-12-04T01:00:00Z"));
    expect(JSON.parse(raw)).toEqual({ version: CONSENT_VERSION, at: "2026-12-04T01:00:00.000Z" });
    expect(hasConsented(raw)).toBe(true);
  });

  it("기록이 없거나 깨졌거나 옛 버전이면 다시 묻는다", () => {
    expect(hasConsented(null)).toBe(false);
    expect(hasConsented("")).toBe(false);
    expect(hasConsented("not json")).toBe(false);
    expect(hasConsented("null")).toBe(false);
    expect(hasConsented(JSON.stringify({ version: "2020-01-01", at: "2020-01-01T00:00:00Z" }))).toBe(false);
    expect(hasConsented(JSON.stringify({ version: CONSENT_VERSION }))).toBe(false); // 시각이 없으면 동의로 치지 않음
  });

  it("기록에는 이름 · 이메일 같은 개인정보를 넣지 않는다", () => {
    expect(Object.keys(JSON.parse(makeRecord())).sort()).toEqual(["at", "version"]);
  });

  it("TAMRA 화면(planner.js)과 같은 키 · 같은 버전을 쓴다", () => {
    const source = readFileSync(path.resolve(import.meta.dirname, "../../public/tamra/planner.js"), "utf8");
    expect(source).toContain(`CONSENT_KEY = "${CONSENT_KEY}"`);
    expect(source).toContain(`CONSENT_VERSION = "${CONSENT_VERSION}"`);
  });
});
