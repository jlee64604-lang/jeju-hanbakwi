"use client";

// 이 파일이 하는 일: 양조장별 코스 숫자 칸 요약과 수정 · 원본으로 되돌리기 단추를 보여 줍니다.
import { btnSmall } from "@/components/ui";
import { courseSummary } from "@/lib/adminBreweryCourse";
import type { AdminBreweryCourse } from "@/lib/types";
import { StatusBadge } from "./StatusBadge";

export function AdminBreweryCourseList({ items, busyId, onEdit, onReset }: {
  items: AdminBreweryCourse[];
  busyId: string | null;
  onEdit: (item: AdminBreweryCourse) => void;
  onReset: (item: AdminBreweryCourse) => void;
}) {
  return (
    <ul className="grid gap-3 lg:grid-cols-2">
      {items.map((item) => {
        const busy = busyId === item.brewery_id;
        return (
          <li key={item.brewery_id} className="min-w-0 rounded-card border border-line bg-surface p-4">
            <div className="flex items-start justify-between gap-3">
              <div className="min-w-0">
                <p className="break-words font-bold">{item.name}</p>
                <p className="mt-1 text-xs text-muted">{item.brewery_id}</p>
              </div>
              <StatusBadge warn={item.edited}>{item.edited ? "고쳐 쓰는 중" : "원본 값"}</StatusBadge>
            </div>
            <p className="mt-3 text-sm">{courseSummary(item)}</p>
            <div className="mt-4 flex flex-wrap justify-end gap-2">
              <button type="button" className={btnSmall} onClick={() => onEdit(item)}>수정</button>
              {item.edited && (
                <button type="button" className={btnSmall} disabled={busy}
                  onClick={() => { if (window.confirm(`${item.name} 의 고친 값을 지우고 원본 값으로 되돌릴까요?`)) onReset(item); }}>
                  {busy ? "처리 중…" : "원본으로 되돌리기"}
                </button>
              )}
            </div>
          </li>
        );
      })}
    </ul>
  );
}
