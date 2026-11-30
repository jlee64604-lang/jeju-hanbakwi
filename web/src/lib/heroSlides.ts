// 이 파일이 하는 일: 홈 맨 위 큰 사진 슬라이드에 쓸 장면을 고르고, 다음·이전 번호를 계산합니다.
// 왜 따로 두나: 화면 없이 테스트할 수 있게 계산만 순수 함수로 뺐습니다.
import { photoCreditText } from "./format";
import type { Spot } from "./types";

export type HeroSlide = {
  id: number;
  title: string;
  caption: string; // 한 줄 소개
  area: string;
  imageUrl: string;
  credit: string | null; // 공개 라이선스 사진은 출처를 꼭 보여 줘야 합니다
  creditUrl: string | null;
};

/** 사진이 있는 관광지만 골라 앞에서부터 max 장까지 슬라이드로 만듭니다. 사진 없는 곳은 큰 화면에서 대체 그림이 어색해 뺍니다. */
export function pickHeroSlides(spots: Spot[], max = 5): HeroSlide[] {
  return spots
    .filter((spot): spot is Spot & { image_url: string } => Boolean(spot.image_url?.trim()))
    .slice(0, max)
    .map((spot) => ({
      id: spot.id,
      title: spot.title,
      caption: spot.one_liner,
      area: spot.area,
      imageUrl: spot.image_url,
      credit: photoCreditText(spot),
      creditUrl: spot.image_source_url,
    }));
}

/** 끝에서 다음으로 가면 처음으로, 처음에서 이전으로 가면 끝으로 돌아가는 번호. 장면이 없으면 0. */
export function wrapIndex(index: number, length: number): number {
  if (length <= 0) return 0;
  return ((index % length) + length) % length;
}
