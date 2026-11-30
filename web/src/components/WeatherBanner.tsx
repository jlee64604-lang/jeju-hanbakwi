// 홈 큰 사진 위에 얹는 작은 날씨 상자. 데이터는 부모(홈)가 불러와서 넘겨 줍니다.
// 사진 위에서도 글자가 읽히도록 반투명 어두운 바탕 + 흰 글자를 씁니다.
import Link from "next/link";
import { Cloud, CloudFog, CloudRain, Snowflake, Sun, type LucideIcon } from "lucide-react";
import { weatherText } from "@/lib/format";
import type { Weather, WeatherDay } from "@/lib/types";

const ICONS: Record<WeatherDay["icon"], LucideIcon> = {
  sun: Sun,
  cloud: Cloud,
  rain: CloudRain,
  snow: Snowflake,
  fog: CloudFog,
};

const box = "rounded-card bg-ink/45 px-4 py-3 text-white backdrop-blur-md";

type Props = { weather: Weather | null; error: string | null };

export function WeatherBanner({ weather, error }: Props) {
  if (error) {
    return (
      <p role="status" className={`${box} text-sm`}>
        날씨를 불러오지 못했어요.
      </p>
    );
  }
  if (!weather) return null; // 불러오는 중에는 사진만 보여 줍니다

  return (
    <section aria-label="오늘의 제주 날씨" className={`${box} space-y-2`}>
      <p className="text-sm font-semibold">{weather.message}</p>
      <ul className="space-y-1">
        {weather.areas.map(({ area, days }) => {
          const today = days[0]; // days 는 오늘부터 4일이라 첫 번째가 오늘
          if (!today) return null;
          const Icon = ICONS[today.icon] ?? Cloud;
          return (
            <li key={area} className="flex items-center gap-2 text-sm">
              <Icon size={18} aria-hidden="true" />
              <span className="font-semibold">{area}</span>
              <span>{today.label}</span>
              <span className="text-white/80">{weatherText(today)}</span>
            </li>
          );
        })}
      </ul>
      {weather.rainy_today && (
        <Link
          href="/explore?indoor=true"
          className="inline-flex rounded-pill bg-primary px-4 py-1.5 text-sm font-semibold text-white hover:bg-primary-dark"
        >
          실내 코스 보기
        </Link>
      )}
    </section>
  );
}
