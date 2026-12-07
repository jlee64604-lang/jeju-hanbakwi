"use client";

// 이 파일이 하는 일: 관리자 아카이브 목록을 받고, 추가·수정·숨김 요청 뒤 목록을 다시 받습니다.
import { useCallback, useState } from "react";
import {
  createArchiveItem, errorMessage, getAdminArchiveItems, updateArchiveItem,
} from "@/lib/api";
import type { AdminArchiveItem, ArchiveBody } from "@/lib/types";
import { useAsync } from "./useAsync";

export type ArchiveHiddenFilter = "" | "true" | "false";

export function useAdminArchive(token: string, hidden: ArchiveHiddenFilter) {
  const load = useCallback(
    () => getAdminArchiveItems(token, hidden === "" ? undefined : hidden === "true"),
    [token, hidden],
  );
  const result = useAsync(load);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);

  async function save(item: AdminArchiveItem | null, body: ArchiveBody) {
    setBusyId(item?.id ?? "new");
    setActionError(null);
    try {
      if (item) await updateArchiveItem(token, item.id, body);
      else await createArchiveItem(token, body);
      result.reload();
    } catch (error) {
      const message = errorMessage(error);
      setActionError(message);
      throw error;
    } finally {
      setBusyId(null);
    }
  }

  async function setHidden(item: AdminArchiveItem, hidden: boolean) {
    setBusyId(item.id);
    setActionError(null);
    try {
      await updateArchiveItem(token, item.id, { hidden });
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
    setHidden,
  };
}
