import { describe, expect, it } from "vitest";
import { pickHeroSlides, wrapIndex } from "./heroSlides";
import type { Spot } from "./types";

function spot(id: number, image_url: string | null, extra: Partial<Spot> = {}): Spot {
  return {
    id,
    title: `장소${id}`,
    category: "관광지",
    area: "제주시",
    address: "",
    lat: null,
    lng: null,
    image_url,
    image_credit: null,
    image_source_url: null,
    overview: "",
    one_liner: `소개${id}`,
    theme_tags: [],
    indoor: false,
    ...extra,
  };
}

describe("pickHeroSlides", () => {
  it("사진이 있는 곳만 고른다", () => {
    const slides = pickHeroSlides([spot(1, "https://x/1.jpg"), spot(2, null), spot(3, "  "), spot(4, "https://x/4.jpg")]);
    expect(slides.map((s) => s.id)).toEqual([1, 4]);
  });
  it("max 장까지만 만든다", () => {
    const spots = [1, 2, 3, 4, 5, 6].map((id) => spot(id, `https://x/${id}.jpg`));
    expect(pickHeroSlides(spots, 3)).toHaveLength(3);
  });
  it("제목·소개·사진 출처를 옮긴다", () => {
    const [slide] = pickHeroSlides([
      spot(7, "https://x/7.jpg", { image_credit: "Jane · CC BY 4.0", image_source_url: "https://src/7" }),
    ]);
    expect(slide).toEqual({
      id: 7,
      title: "장소7",
      caption: "소개7",
      area: "제주시",
      imageUrl: "https://x/7.jpg",
      credit: "사진: Jane · CC BY 4.0",
      creditUrl: "https://src/7",
    });
  });
  it("관광지가 없으면 빈 목록", () => {
    expect(pickHeroSlides([])).toEqual([]);
  });
});

describe("wrapIndex", () => {
  it("끝 다음은 처음, 처음 이전은 끝", () => {
    expect(wrapIndex(5, 5)).toBe(0);
    expect(wrapIndex(-1, 5)).toBe(4);
    expect(wrapIndex(2, 5)).toBe(2);
  });
  it("장면이 없으면 0", () => {
    expect(wrapIndex(3, 0)).toBe(0);
  });
});
