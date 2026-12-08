"use client";

// 이 파일이 하는 일: 관리자 양조장 코스 숫자 칸 목록을 받고, 저장 · 원본으로 되돌리기 뒤 목록을 다시 받습니다.
import { useCallback, useState } from "react";
import { errorMessage, getAdminBreweryCourse, resetBreweryCourse, saveBreweryCourse } from "@/lib/api";
import type { AdminBreweryCourse, BreweryCourseValues } from "@/lib/types";
import { useAsync } from "./useAsync";

export function useAdminBreweryCourse(token: string) {
  const load = useCallback(() => getAdminBreweryCourse(token), [token]);
  const result = useAsync(load);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);

  async function save(item: AdminBreweryCourse, body: BreweryCourseValues) {
    setBusyId(item.brewery_id);
    setActionError(null);
    try {
      await saveBreweryCourse(token, item.brewery_id, body);
      result.reload();
    } catch (error) {
      setActionError(errorMessage(error));
      throw error; // 폼이 오류를 보여 주고 열린 채로 둡니다
    } finally {
      setBusyId(null);
    }
  }

  /** 덮어쓴 값을 지워 JSON 원본 값으로 되돌립니다. */
  async function reset(item: AdminBreweryCourse) {
    setBusyId(item.brewery_id);
    setActionError(null);
    try {
      await resetBreweryCourse(token, item.brewery_id);
      result.reload();
    } catch (error) {
      setActionError(errorMessage(error));
    } finally {
      setBusyId(null);
    }
  }

  return { ...result, items: result.data?.items ?? [], total: result.data?.total ?? 0, busyId, actionError, save, reset };
}
