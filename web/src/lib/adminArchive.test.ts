import { describe, expect, it } from "vitest";
import { archiveEntry, archiveRows, searchArchive } from "./adminArchive";

const rows = () => archiveRows([
  { id: "myth-a", category: "myth", name: { ko: "설문대할망", en: "Seolmundae", zh: "創世女神" } },
], [{ id: "brew-a", name: "제주 와이너리", area: "애월", kind: "wine" }]);

describe("관리자 아카이브 검색", () => {
  it("검색어가 비면 두 자료의 목록을 모두 돌려준다", () => {
    expect(searchArchive(rows(), "  ")).toHaveLength(2);
  });
  it.each([" 설문대 ", "SEOLMUNDAE", "創世", "신화", "myth-a"])("%s 로 콘텐츠를 찾는다", q => {
    expect(searchArchive(rows(), q).map(row => row.id)).toEqual(["myth-a"]);
  });
  it.each(["와이너리", "애월", "와인", "양조장"])("%s 로 양조장을 찾는다", q => {
    expect(searchArchive(rows(), q).map(row => row.id)).toEqual(["brew-a"]);
  });
  it("일치하는 자료가 없으면 빈 목록이다", () => {
    expect(searchArchive(rows(), "없는 곳")).toEqual([]);
  });
});

describe("관리자 진입 경로", () => {
  it.each(["users", "spots", "archive", "usage"])("%s 관리 메뉴는 로그인 후 같은 화면으로 돌아간다", tab => {
    expect(archiveEntry(tab)).toEqual({ tab, next: `/admin?tab=${tab}` });
  });
  it.each([null, "other"])("기본 주소와 알 수 없는 메뉴는 통합 관리 홈을 연다", tab => {
    expect(archiveEntry(tab)).toEqual({ tab: "home", next: "/admin" });
  });
});

it("TAMRA 로그인 복귀와 메뉴 이동은 전용 관리 주소를 유지한다", () => {
  expect(archiveEntry(null, "/tamra/admin").next).toBe("/tamra/admin");
  expect(archiveEntry("archive", "/tamra/admin").next).toBe("/tamra/admin?tab=archive");
});
