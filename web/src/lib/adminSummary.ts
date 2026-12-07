// 관리자 첫 화면 요약 숫자를 세는 순수 함수들입니다. 화면(AdminHome)과 분리해 서버 없이 테스트합니다.
import type { AdminArchiveItem, AdminSpot, AiEdit, UsageSummary } from "./types";

export type CountSummary = { total: number; hidden: number; noPhoto: number };

/** 여행지: 전체 · 숨김 · 사진 없음(숨긴 곳은 사진 없음에서 뺀다 — 손볼 일이 아니라서). */
export function summarizeSpots(spots: Pick<AdminSpot, "hidden" | "image_url">[]): CountSummary {
  return {
    total: spots.length,
    hidden: spots.filter(s => s.hidden).length,
    noPhoto: spots.filter(s => !s.hidden && !s.image_url).length,
  };
}

/** 탐라 가이드 항목: 전체 · 숨김 · 사진 없음(숨긴 것은 뺀다). */
export function summarizeArchive(items: Pick<AdminArchiveItem, "hidden" | "image">[]): CountSummary {
  return {
    total: items.length,
    hidden: items.filter(i => i.hidden).length,
    noPhoto: items.filter(i => !i.hidden && !i.image).length,
  };
}

/** 오늘 AI 사용: 전체 요청 · AI 가 답한 수 · 규칙으로 답한 수. */
export function summarizeToday(today: Pick<UsageSummary, "requests" | "ai_requests" | "rule_requests">) {
  return { requests: today.requests, ai: today.ai_requests, rule: today.rule_requests };
}

/** 최근 AI 수정 n 건. 서버가 최근 순으로 주지만, 순서가 바뀌어도 날짜로 다시 정렬해 믿을 수 있게 한다. */
export function recentEdits(edits: AiEdit[], n = 3): AiEdit[] {
  return [...edits].sort((a, b) => b.created_at.localeCompare(a.created_at)).slice(0, n);
}
