import { describe, expect, it } from "vitest";
import {
  dialectFormBody, dialectFormProblem, dialectStatus, dialectToForm, emptyDialectForm, searchAdminDialect, splitAlso,
} from "./adminDialect";
import type { AdminDialectItem } from "./types";

const item: AdminDialectItem = {
  id: "singugan", word: "신구간", category: "세시풍속", standard: "신이 자리를 비우는 때", explain: "대한 후 5일부터 입춘 전 3일까지",
  en: "Singugan", also: ["新舊間", "신구간"], sources: [{ name: "제주어사전", url: "https://example.com/a" }],
  verified: true, hidden: false, note: "메모",
};

describe("제주어 사전 폼 계산", () => {
  it("수정할 때 현재 값을 채우고 다른 표기는 쉼표로 이어 보여 준다", () => {
    const values = dialectToForm(item);
    expect(values.also).toBe("新舊間, 신구간");
    expect(values.sources).toEqual(item.sources);
    expect(values.verified).toBe(true);
  });

  it("출처가 없는 낱말도 빈 출처 줄 하나는 보여 준다", () => {
    expect(dialectToForm({ ...item, sources: [] }).sources).toEqual([{ name: "", url: "" }]);
  });

  it("다른 표기는 쉼표·줄바꿈으로 나누고 빈 칸과 겹침을 뺀다", () => {
    expect(splitAlso("a, b,, a\n c ")).toEqual(["a", "b", "c"]);
    expect(splitAlso("")).toEqual([]);
  });

  it("본문을 만들 때 공백을 다듬고 빈 출처 줄은 버린다", () => {
    const body = dialectFormBody({ ...emptyDialectForm(), word: " 혼저옵서예 ", sources: [{ name: " 사전 ", url: " https://a.b " }, { name: "", url: "" }] });
    expect(body.word).toBe("혼저옵서예");
    expect(body.sources).toEqual([{ name: "사전", url: "https://a.b" }]);
    expect(body.verified).toBe(false);
  });

  it("출처가 없거나 주소가 http(s) 가 아니면 화면에서 먼저 알려 준다", () => {
    const base = { ...emptyDialectForm(), word: "a" };
    expect(dialectFormProblem(base)).toContain("1개 이상");
    expect(dialectFormProblem({ ...base, sources: [{ name: "x", url: "javascript:alert(1)" }] })).toContain("https://");
    expect(dialectFormProblem({ ...base, sources: [{ name: "", url: "https://a.b" }] })).toContain("이름");
    expect(dialectFormProblem({ ...base, sources: [{ name: "x", url: "https://a.b" }] })).toBeNull();
  });
});

describe("상태와 검색", () => {
  it("숨김이 가장 앞서고 확인 안 한 낱말은 '확인 전'이다", () => {
    expect(dialectStatus({ hidden: true, verified: true })).toBe("숨김");
    expect(dialectStatus({ hidden: false, verified: false })).toBe("확인 전");
    expect(dialectStatus({ hidden: false, verified: true })).toBe("공개");
  });

  it("낱말·표준어·다른 표기·ID 로 찾고, 빈 검색어는 전부 보여 준다", () => {
    expect(searchAdminDialect([item], "新舊")).toHaveLength(1);
    expect(searchAdminDialect([item], "SINGUGAN")).toHaveLength(1);
    expect(searchAdminDialect([item], "없는말")).toHaveLength(0);
    expect(searchAdminDialect([item], "  ")).toHaveLength(1);
  });
});
