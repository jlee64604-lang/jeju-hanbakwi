"use client";

// 이 파일이 하는 일: 관리자 제주어 사전 목록을 받고, 추가·수정·숨김·확인 요청 뒤 목록을 다시 받습니다.
import { useCallback, useState } from "react";
import { createDialect, errorMessage, getAdminDialect, updateDialect } from "@/lib/api";
import type { AdminDialectItem, DialectBody } from "@/lib/types";
import { useAsync } from "./useAsync";

export type DialectHiddenFilter = "" | "true" | "false";

export function useAdminDialect(token: string, hidden: DialectHiddenFilter) {
  const load = useCallback(
    () => getAdminDialect(token, hidden === "" ? undefined : hidden === "true"),
    [token, hidden],
  );
  const result = useAsync(load);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);

  async function save(item: AdminDialectItem | null, body: DialectBody) {
    setBusyId(item?.id ?? "new");
    setActionError(null);
    try {
      if (item) await updateDialect(token, item.id, body);
      else await createDialect(token, body);
      result.reload();
    } catch (error) {
      setActionError(errorMessage(error));
      throw error;
    } finally {
      setBusyId(null);
    }
  }

  /** 숨김 · 복구 · 확인 표시처럼 한두 칸만 바꾸는 요청. */
  async function change(item: AdminDialectItem, changes: { hidden?: boolean; verified?: boolean }) {
    setBusyId(item.id);
    setActionError(null);
    try {
      await updateDialect(token, item.id, changes);
      result.reload();
    } catch (error) {
      setActionError(errorMessage(error));
    } finally {
      setBusyId(null);
    }
  }

  return {
    ...result,
    items: result.data?.items ?? [],
    total: result.data?.total ?? 0,
    busyId,
    actionError,
    save,
    change,
  };
}
