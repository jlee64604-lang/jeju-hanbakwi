"use client";

// 이 파일이 하는 일: 관리자 제주어 낱말의 요약과 수정·숨김·공개 단추를 보여 줍니다.
import { btnSmall } from "@/components/ui";
import { dialectStatus } from "@/lib/adminDialect";
import type { AdminDialectItem } from "@/lib/types";
import { StatusBadge } from "./StatusBadge";

export function AdminDialectTable({ items, busyId, onEdit, onChange }: {
  items: AdminDialectItem[];
  busyId: string | null;
  onEdit: (item: AdminDialectItem) => void;
  onChange: (item: AdminDialectItem, changes: { hidden?: boolean; verified?: boolean }) => void;
}) {
  return (
    <ul className="grid gap-3 lg:grid-cols-2">
      {items.map((item) => {
        const status = dialectStatus(item);
        const busy = busyId === item.id;
        return (
          <li key={item.id} className="min-w-0 rounded-card border border-line bg-surface p-4">
            <div className="flex items-start justify-between gap-3">
              <div className="min-w-0">
                <p className="break-words font-bold">{item.word}</p>
                <p className="mt-1 text-sm text-muted">{item.category} · {item.id}</p>
              </div>
              <StatusBadge warn={status !== "공개"}>{status}</StatusBadge>
            </div>
            <p className="mt-3 break-words text-sm font-semibold">{item.standard}</p>
            <p className="mt-1 line-clamp-3 whitespace-pre-wrap text-sm">{item.explain}</p>
            <p className="mt-2 text-xs text-muted">출처 {item.sources.length}곳{item.also.length > 0 && ` · 다른 표기 ${item.also.join(", ")}`}</p>
            {item.note && <p className="mt-1 break-words text-xs text-muted">메모: {item.note}</p>}
            <div className="mt-4 flex flex-wrap justify-end gap-2">
              <button type="button" className={btnSmall} onClick={() => onEdit(item)}>수정</button>
              {!item.verified && (
                <button type="button" className={btnSmall} disabled={busy} onClick={() => onChange(item, { verified: true })}>
                  {busy ? "저장 중…" : "출처 확인함 · 공개"}
                </button>
              )}
              <button type="button" className={btnSmall} disabled={busy} onClick={() => onChange(item, { hidden: !item.hidden })}>
                {busy ? "저장 중…" : item.hidden ? "복구" : "숨기기"}
              </button>
            </div>
          </li>
        );
      })}
    </ul>
  );
}
