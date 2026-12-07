import { describe, expect, it } from "vitest";
import {
  archiveEntry, archiveFormBody, archiveRows, archiveToForm, emptyArchiveForm, searchAdminArchive, searchArchive,
} from "./adminArchive";
import type { AdminArchiveItem } from "./types";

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

describe("아카이브 편집 자료", () => {
  const item: AdminArchiveItem = {
    id: "food-a1b2c3", category: "food", course: "yeongdeung",
    name: { ko: "몸국", en: "Momguk", zh: "海藻湯" },
    summary: { ko: "모자반국", en: "Seaweed soup", zh: "海藻湯" },
    location: { lat: 33.5, lng: 126.5 }, image: null,
    source: { type: "sample", name: "직접 등록" }, weather: ["rain"],
    guide: ["transit"], hidden: false,
  };

  it("수정할 때 현재 다국어 글과 위치를 폼에 채운다", () => {
    const values = archiveToForm(item);
    expect(values.nameEn).toBe("Momguk");
    expect(values.lat).toBe("33.5");
    expect(values.weather).toEqual(["rain"]);
  });

  it("필수 한국어 글과 선택 위치·사진을 서버 본문으로 바꾼다", () => {
    const values = { ...emptyArchiveForm(), nameKo: "몸국", summaryKo: "제주 음식" };
    const body = archiveFormBody(values);
    expect(body.name).toEqual({ ko: "몸국", en: "", zh: "" });
    expect(body.location).toBeNull();
    expect(body.image).toBeNull();
    expect(searchAdminArchive([{ ...item, name: body.name, summary: body.summary }], "몸국")).toHaveLength(1);
  });
});

it("TAMRA 로그인 복귀와 메뉴 이동은 전용 관리 주소를 유지한다", () => {
  expect(archiveEntry(null, "/tamra/admin").next).toBe("/tamra/admin");
  expect(archiveEntry("archive", "/tamra/admin").next).toBe("/tamra/admin?tab=archive");
});
