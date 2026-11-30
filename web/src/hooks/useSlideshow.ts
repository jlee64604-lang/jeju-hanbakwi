"use client";

// 이 파일이 하는 일: 사진 슬라이드의 "지금 몇 번째인지"와 자동 넘김·멈춤 상태를 관리합니다.
// 왜 멈춤 단추가 있나: 저절로 움직이는 화면은 읽는 데 방해가 될 수 있어, 사용자가 멈출 수 있어야 합니다(접근성).
//                     "동작 줄이기"를 켠 사용자에게는 처음부터 멈춘 채로 보여 줍니다.
import { useEffect, useState } from "react";
import { wrapIndex } from "@/lib/heroSlides";
import { useHydrated } from "./useHydrated";

function prefersReducedMotion(): boolean {
  return typeof window !== "undefined" && window.matchMedia?.("(prefers-reduced-motion: reduce)").matches === true;
}

export function useSlideshow(length: number, intervalMs = 6000) {
  const [rawIndex, setRawIndex] = useState(0);
  // null = 사용자가 아직 고르지 않음 → 브라우저 설정(동작 줄이기)을 따릅니다
  const [userPaused, setUserPaused] = useState<boolean | null>(null);
  // 서버가 만든 첫 화면에는 브라우저 설정이 없어서, 이어 붙은 뒤(hydrated)에만 읽습니다(하이드레이션 오류 방지).
  const hydrated = useHydrated();
  const paused = userPaused ?? (hydrated && prefersReducedMotion());
  const index = wrapIndex(rawIndex, length); // 장면 수가 줄어도 범위를 벗어나지 않게

  useEffect(() => {
    if (paused || length < 2) return;
    const timer = window.setInterval(() => setRawIndex((i) => wrapIndex(i + 1, length)), intervalMs);
    return () => window.clearInterval(timer);
  }, [paused, length, intervalMs, rawIndex]); // rawIndex: 손으로 넘기면 시간을 처음부터 다시 셉니다

  return {
    index,
    paused,
    next: () => setRawIndex(wrapIndex(index + 1, length)),
    prev: () => setRawIndex(wrapIndex(index - 1, length)),
    togglePause: () => setUserPaused(!paused),
  };
}
