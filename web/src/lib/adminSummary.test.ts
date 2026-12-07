import { describe, expect, it } from "vitest";
import { recentEdits, summarizeArchive, summarizeSpots, summarizeToday } from "./adminSummary";
import type { AiEdit } from "./types";

describe("summarizeSpots", () => {
  it("전체 · 숨김 · 사진 없음을 센다(숨긴 곳은 사진 없음에서 뺀다)", () => {
    const r = summarizeSpots([
      { hidden: false, image_url: "a.jpg" },
      { hidden: false, image_url: null },
      { hidden: true, image_url: null },
      { hidden: true, image_url: "b.jpg" },
    ]);
    expect(r).toEqual({ total: 4, hidden: 2, noPhoto: 1 });
  });
  it("비어 있으면 모두 0", () => {
    expect(summarizeSpots([])).toEqual({ total: 0, hidden: 0, noPhoto: 0 });
  });
});

describe("summarizeArchive", () => {
  it("사진(image)이 null 이고 숨기지 않은 항목만 사진 없음", () => {
    const img = { url: "u", shows: "s", license: "l", author: "a", source_url: "x" };
    const r = summarizeArchive([
      { hidden: false, image: img },
      { hidden: false, image: null },
      { hidden: true, image: null },
    ]);
    expect(r).toEqual({ total: 3, hidden: 1, noPhoto: 1 });
  });
});

describe("summarizeToday", () => {
  it("요청 · AI · 규칙 수를 그대로 골라 준다", () => {
    expect(summarizeToday({ requests: 12, ai_requests: 9, rule_requests: 3 })).toEqual({ requests: 12, ai: 9, rule: 3 });
  });
});

describe("recentEdits", () => {
  const edit = (id: number, created_at: string): AiEdit => ({ id, admin_email: "a@b.c", command: "c", changes: [], created_at, undone_at: null });
  it("날짜 최근 순으로 n 건만", () => {
    const r = recentEdits([edit(1, "2026-12-01T00:00:00Z"), edit(3, "2026-12-07T00:00:00Z"), edit(2, "2026-12-05T00:00:00Z"), edit(4, "2026-11-01T00:00:00Z")], 3);
    expect(r.map(e => e.id)).toEqual([3, 2, 1]);
  });
  it("원본 배열을 바꾸지 않는다", () => {
    const list = [edit(1, "2026-12-01T00:00:00Z"), edit(2, "2026-12-05T00:00:00Z")];
    recentEdits(list);
    expect(list.map(e => e.id)).toEqual([1, 2]);
  });
});

import { filterSpotGap, parseSpotGap } from "./adminSummary";

describe("parseSpotGap", () => {
  it("photo · coords 만 받고 나머지는 전체(\"\")", () => {
    expect(parseSpotGap("photo")).toBe("photo");
    expect(parseSpotGap("coords")).toBe("coords");
    expect(parseSpotGap("x")).toBe("");
    expect(parseSpotGap(null)).toBe("");
  });
});

describe("filterSpotGap", () => {
  const spots = [
    { id: 1, image_url: "a.jpg", lat: 33.1, lng: 126.5 },
    { id: 2, image_url: null, lat: 33.2, lng: 126.6 },
    { id: 3, image_url: "c.jpg", lat: null, lng: null },
    { id: 4, image_url: null, lat: null, lng: 126.1 },
  ];
  it("사진 없음", () => expect(filterSpotGap(spots, "photo").map(s => s.id)).toEqual([2, 4]));
  it("좌표 없음(위도나 경도 하나라도 없으면)", () => expect(filterSpotGap(spots, "coords").map(s => s.id)).toEqual([3, 4]));
  it("전체는 그대로", () => expect(filterSpotGap(spots, "")).toHaveLength(4));
});
