"use client";

// 이 파일이 하는 일: 관리자 첫 화면 요약 네 가지를 각각 따로 불러옵니다(하나가 실패해도 나머지는 보이게).
import { useCallback } from "react";
import { getAdminAiEdits, getAdminAiUsage, getAdminArchiveItems, getAllAdminSpots } from "@/lib/api";
import { recentEdits, summarizeArchive, summarizeSpots, summarizeToday } from "@/lib/adminSummary";
import { useAsync } from "@/hooks/useAsync";

export function useAdminHome(token: string) {
  const spots = useAsync(useCallback(async () => summarizeSpots(await getAllAdminSpots(token)), [token]));
  const archive = useAsync(useCallback(async () => summarizeArchive((await getAdminArchiveItems(token)).items), [token]));
  const usage = useAsync(useCallback(async () => summarizeToday((await getAdminAiUsage(token, 1)).today), [token]));
  const edits = useAsync(useCallback(async () => recentEdits((await getAdminAiEdits(token)).items, 3), [token]));
  return { spots, archive, usage, edits };
}
