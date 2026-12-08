import { describe, expect, it } from "vitest";
import { courseFormBody, courseFormProblem, courseSummary, courseToForm, splitTimes, toggleDay } from "./adminBreweryCourse";
import type { AdminBreweryCourse } from "./types";

const item: AdminBreweryCourse = {
  brewery_id: "magpie", name: "맥파이 브루어리", edited: false,
  course: {
    open_days: ["wed", "thu", "fri", "sat", "sun"], open: "12:00-20:00",
    tours: { "magpie-weekday": { days: ["mon", "tue", "wed", "thu", "fri"], starts: ["18:00"], minutes: 40 }, "magpie-class": { days: ["wed"], starts: [], minutes: null } },
    nearby: { 금뽕똘: { km: 2.5, open: "11:00-16:00", closed_days: ["sun"], slot: null, meal: "lunch" }, "절물자연휴양림": { km: null, open: null, closed_days: [], slot: "before", meal: null } },
  },
};

describe("양조장 코스 숫자 칸 폼", () => {
  it("서버 값 → 폼 → 서버 본문으로 돌려도 같다", () => {
    expect(courseFormBody(courseToForm(item.course))).toEqual(item.course);
  });
  it("글로 적은 값을 숫자 · 목록으로 바꾸고 빈 칸은 null 이다", () => {
    const form = courseToForm(item.course);
    form.open = " 11:00-21:00 ";
    form.tours["magpie-weekday"].starts = "17:00, 19:00,17:00";
    form.tours["magpie-weekday"].minutes = "";
    form.nearby["금뽕똘"].km = "3";
    form.nearby["금뽕똘"].open = "";
    const body = courseFormBody(form);
    expect(body.open).toBe("11:00-21:00");
    expect(body.tours["magpie-weekday"]).toMatchObject({ starts: ["17:00", "19:00"], minutes: null });
    expect(body.nearby["금뽕똘"]).toMatchObject({ km: 3, open: null });
  });
  it("요일 칸: 누르면 넣고 빼며 월~일 순서를 지킨다", () => {
    expect(toggleDay(["wed", "fri"], "mon")).toEqual(["mon", "wed", "fri"]);
    expect(toggleDay(["mon", "wed"], "wed")).toEqual(["mon"]);
  });
  it("시각 목록: 쉼표 · 줄바꿈으로 나누고 겹침은 뺀다", () => {
    expect(splitTimes("13:00,\n14:00 , 13:00,")).toEqual(["13:00", "14:00"]);
  });
  it("문제가 없으면 null, 있으면 어디가 문제인지 알려 준다", () => {
    expect(courseFormProblem(courseToForm(item.course))).toBeNull();
    const bad = (change: (f: ReturnType<typeof courseToForm>) => void) => { const f = courseToForm(item.course); change(f); return courseFormProblem(f); };
    expect(bad((f) => { f.open = "25:00-26:00"; })).toContain("운영 시간");
    expect(bad((f) => { f.open = "18:00-09:00"; })).toContain("앞이어야");
    expect(bad((f) => { f.tours["magpie-weekday"].starts = "7시"; })).toContain("magpie-weekday");
    expect(bad((f) => { f.tours["magpie-weekday"].minutes = "0"; })).toContain("안내 시간");
    expect(bad((f) => { f.nearby["금뽕똘"].km = "-1"; })).toContain("금뽕똘");
    expect(bad((f) => { f.nearby["금뽕똘"].open = "9-18"; })).toContain("금뽕똘");
  });
  it("요약: 요일 · 시간 · 개수", () => {
    expect(courseSummary(item)).toBe("수목금토일 · 12:00-20:00 · 투어 2 · 장소 2");
    expect(courseSummary({ ...item, course: { ...item.course, open_days: ["mon", "tue", "wed", "thu", "fri", "sat", "sun"], open: null } })).toBe("매일 · 시간 미정 · 투어 2 · 장소 2");
  });
});
