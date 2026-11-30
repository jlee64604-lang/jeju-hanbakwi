"use client";

// 홈 맨 위 큰 사진 슬라이드. 사진 위에 인사말 · 날씨 · 지금 장소 이름을 얹고, 검색바는 사진 아래 끝에 걸쳐 둡니다.
// (관광 포털의 "큰 풍경 사진 + 날씨 + 검색" 배치만 참고했고, 사진은 우리 DB 의 관광지 사진입니다)
import Link from "next/link";
import { ChevronLeft, ChevronRight, Pause, Play } from "lucide-react";
import type { ReactNode } from "react";
import { BRAND } from "@/lib/brand";
import type { HeroSlide } from "@/lib/heroSlides";
import { useSlideshow } from "@/hooks/useSlideshow";

const roundBtn =
  "inline-flex size-9 items-center justify-center rounded-pill bg-ink/40 text-white backdrop-blur-md hover:bg-ink/60";

type Props = {
  slides: HeroSlide[]; // 비어 있으면(불러오는 중·오류·사진 없음) 그라데이션 바탕만 보여 줍니다
  weather: ReactNode;
  search: ReactNode;
};

export function HomeHero({ slides, weather, search }: Props) {
  const show = useSlideshow(slides.length);
  const current = slides[show.index];

  return (
    <section aria-label="오늘의 제주" className="relative -mx-4 -mt-6 md:mx-0 md:mt-0">
      <div className="relative h-[460px] overflow-hidden bg-linear-to-br from-secondary to-primary md:h-[520px] md:rounded-card">
        {/* 사진을 겹쳐 두고 지금 것만 보이게 해서 부드럽게 바뀌게 합니다 */}
        {slides.map((slide, i) => (
          <img
            key={slide.id}
            src={slide.imageUrl}
            alt=""
            aria-hidden="true"
            loading={i === 0 ? "eager" : "lazy"}
            className={`absolute inset-0 size-full object-cover transition-opacity duration-1000 motion-reduce:transition-none ${
              i === show.index ? "opacity-100" : "opacity-0"
            }`}
          />
        ))}
        {/* 위·아래를 어둡게 해서 흰 글자가 어떤 사진 위에서도 읽히게 합니다 */}
        <div className="absolute inset-0 bg-linear-to-b from-ink/55 via-ink/10 to-ink/70" aria-hidden="true" />

        <div className="relative flex h-full flex-col justify-between gap-4 p-5 pb-12 text-white md:p-10 md:pb-14">
          <div className="flex flex-col gap-4 md:flex-row md:items-start md:justify-between">
            <div className="space-y-2">
              <h1 className="text-3xl font-extrabold drop-shadow md:text-5xl">{BRAND.greeting}</h1>
              <p className="text-base text-white/90 md:text-lg">{BRAND.heroSub}</p>
            </div>
            <div className="md:w-80">{weather}</div>
          </div>

          {current && (
            <div className="flex flex-wrap items-end justify-between gap-3">
              <div className="min-w-0 space-y-1" aria-live={show.paused ? "polite" : "off"}>
                <p className="text-sm text-white/80">{current.area}</p>
                <Link href={`/spots/${current.id}`} className="block text-2xl font-bold hover:underline md:text-3xl">
                  {current.title}
                </Link>
                <p className="line-clamp-1 text-sm text-white/90 md:text-base">{current.caption}</p>
                {current.credit &&
                  (current.creditUrl ? (
                    <a
                      href={current.creditUrl}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="block text-xs text-white/70 hover:underline"
                    >
                      {current.credit}
                    </a>
                  ) : (
                    <p className="text-xs text-white/70">{current.credit}</p>
                  ))}
              </div>

              {slides.length > 1 && (
                <div className="flex items-center gap-2">
                  <button type="button" onClick={show.prev} className={roundBtn} aria-label="이전 사진">
                    <ChevronLeft size={18} aria-hidden="true" />
                  </button>
                  <span className="min-w-12 text-center text-sm tabular-nums">
                    {show.index + 1} / {slides.length}
                  </span>
                  <button type="button" onClick={show.next} className={roundBtn} aria-label="다음 사진">
                    <ChevronRight size={18} aria-hidden="true" />
                  </button>
                  <button
                    type="button"
                    onClick={show.togglePause}
                    className={roundBtn}
                    aria-label={show.paused ? "자동 넘김 켜기" : "자동 넘김 멈추기"}
                  >
                    {show.paused ? <Play size={16} aria-hidden="true" /> : <Pause size={16} aria-hidden="true" />}
                  </button>
                </div>
              )}
            </div>
          )}
        </div>
      </div>

      {/* 검색바를 사진 아래 끝에 반쯤 걸쳐 눈에 잘 띄게 둡니다 */}
      <div className="relative z-10 mx-4 -mt-7 md:mx-auto md:max-w-2xl">{search}</div>
    </section>
  );
}
