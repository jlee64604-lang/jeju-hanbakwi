// 탐라 가이드 항목 공유 주소 — public/tamra/planner.js 의 parseItemHash · itemShareUrl 을 화면 없이 확인합니다.
import { readFileSync } from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { beforeAll, describe, expect, it } from "vitest";

type P = { parseItemHash: (h: string | null | undefined) => string | null; itemShareUrl: (origin: string, id: string) => string };

let T: P;
beforeAll(() => {
  const sandbox: Record<string, unknown> = {};
  vm.runInNewContext(readFileSync(path.join(process.cwd(), "public/tamra/planner.js"), "utf8"), Object.assign(sandbox, { globalThis: sandbox }));
  T = sandbox.TamraPlanner as P;
});

describe("parseItemHash", () => {
  it("#item=아이디 에서 id 를 꺼낸다", () => {
    expect(T.parseItemHash("#item=spot-12")).toBe("spot-12");
    expect(T.parseItemHash("#item=myth-seolmundae")).toBe("myth-seolmundae");
  });
  it("다른 주소 · 빈 값은 null", () => {
    expect(T.parseItemHash("#archive")).toBeNull();
    expect(T.parseItemHash("")).toBeNull();
    expect(T.parseItemHash(null)).toBeNull();
    expect(T.parseItemHash(undefined)).toBeNull();
  });
  it("이상한 글자가 들어 있으면 믿지 않고 null", () => {
    expect(T.parseItemHash("#item=<script>")).toBeNull();
    expect(T.parseItemHash("#item=a b")).toBeNull();
    expect(T.parseItemHash("#item=")).toBeNull();
    expect(T.parseItemHash(`#item=${"a".repeat(65)}`)).toBeNull();
  });
});

describe("itemShareUrl", () => {
  it("주소 + #item=id", () => {
    expect(T.itemShareUrl("https://example.com", "spot-12")).toBe("https://example.com/tamra#item=spot-12");
  });
  it("만든 주소는 다시 읽으면 같은 id", () => {
    const url = T.itemShareUrl("http://localhost:3000", "myth-a");
    expect(T.parseItemHash(url.slice(url.indexOf("#")))).toBe("myth-a");
  });
});
