"use client";

// 이 파일이 하는 일: 관리자 아카이브 항목의 요약과 수정·숨김 단추를 보여 줍니다.
import { btnSmall } from "@/components/ui";
import { archiveCategoryLabels, archiveCourseLabels } from "@/lib/adminArchive";
import type { AdminArchiveItem } from "@/lib/types";
import { StatusBadge } from "./StatusBadge";

export function AdminArchiveTable({ items, busyId, onEdit, onSetHidden }: {
  items: AdminArchiveItem[];
  busyId: string | null;
  onEdit: (item: AdminArchiveItem) => void;
  onSetHidden: (item: AdminArchiveItem, hidden: boolean) => void;
}) {
  return (
    <ul className="grid gap-3 lg:grid-cols-2">
      {items.map((item) => (
        <li key={item.id} className="min-w-0 rounded-card border border-line bg-surface p-4">
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <p className="break-words font-bold">{item.name.ko}</p>
              <p className="mt-1 text-sm text-muted">{archiveCategoryLabels[item.category]} · {archiveCourseLabels[item.course]} · {item.id}</p>
            </div>
            <StatusBadge warn={item.hidden}>{item.hidden ? "숨김" : "공개"}</StatusBadge>
          </div>
          <p className="mt-3 line-clamp-3 whitespace-pre-wrap text-sm">{item.summary.ko}</p>
          <p className="mt-2 break-words text-xs text-muted">EN: {item.name.en} · 繁中: {item.name.zh}</p>
          <div className="mt-4 flex flex-wrap justify-end gap-2">
            <button type="button" className={btnSmall} onClick={() => onEdit(item)}>수정</button>
            <button type="button" className={btnSmall} disabled={busyId === item.id}
              onClick={() => onSetHidden(item, !item.hidden)}>
              {busyId === item.id ? "저장 중…" : item.hidden ? "복구" : "숨기기"}
            </button>
          </div>
        </li>
      ))}
    </ul>
  );
}
