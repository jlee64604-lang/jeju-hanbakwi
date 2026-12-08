"use client";

// 이 파일이 하는 일: 양조장 하나의 코스 숫자 칸(운영 요일 · 시간, 투어 요일 · 시각, 근처 장소 거리 · 시간 · 휴무)을 고칩니다.
// 소개 · 투어 설명 · 출처 같은 글은 여기서 고치지 않습니다(서버 자료 파일).
import { useState, type FormEvent } from "react";
import { X } from "lucide-react";
import { btnOutline, btnPrimary, chip, inputClass } from "@/components/ui";
import { errorMessage } from "@/lib/api";
import {
  COURSE_DAYS, DAY_LABEL, MEAL_LABEL, SLOT_LABEL, courseFormBody, courseFormProblem, courseToForm, toggleDay, type CourseFormValues,
} from "@/lib/adminBreweryCourse";
import type { AdminBreweryCourse, BreweryCourseValues, CourseDay } from "@/lib/types";

const labelClass = "block space-y-1.5 text-sm";

function DayChips({ label, value, onChange }: { label: string; value: CourseDay[]; onChange: (days: CourseDay[]) => void }) {
  return (
    <div className="flex flex-wrap gap-1.5" role="group" aria-label={label}>
      {COURSE_DAYS.map((day) => (
        <button key={day} type="button" aria-pressed={value.includes(day)} onClick={() => onChange(toggleDay(value, day))} className={chip(value.includes(day))}>
          {DAY_LABEL[day]}
        </button>
      ))}
    </div>
  );
}

export function BreweryCourseForm({ item, onSubmit, onClose }: {
  item: AdminBreweryCourse;
  onSubmit: (body: BreweryCourseValues) => Promise<void>;
  onClose: () => void;
}) {
  const [values, setValues] = useState<CourseFormValues>(() => courseToForm(item.course));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const setTour = (id: string, change: Partial<CourseFormValues["tours"][string]>) =>
    setValues((v) => ({ ...v, tours: { ...v.tours, [id]: { ...v.tours[id], ...change } } }));
  const setNear = (name: string, change: Partial<CourseFormValues["nearby"][string]>) =>
    setValues((v) => ({ ...v, nearby: { ...v.nearby, [name]: { ...v.nearby[name], ...change } } }));

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const problem = courseFormProblem(values);
    if (problem) { setError(problem); return; }
    setBusy(true);
    setError(null);
    try {
      await onSubmit(courseFormBody(values));
      onClose();
    } catch (cause) {
      setError(errorMessage(cause));
    } finally {
      setBusy(false);
    }
  }

  const title = `${item.name} 코스 숫자 칸`;
  return (
    <div className="fixed inset-0 z-50 overflow-y-auto bg-black/40 p-4">
      <form role="dialog" aria-modal="true" aria-label={title} onSubmit={submit}
        className="mx-auto my-6 w-full max-w-2xl space-y-5 rounded-card bg-surface p-5 sm:p-7">
        <div className="flex items-start justify-between gap-4">
          <div>
            <h2 className="text-lg font-bold">{title}</h2>
            <p className="mt-1 text-xs text-muted">{item.brewery_id} · 시각은 18:00, 운영 시간은 12:00-20:00 모양으로 적어요. 비우면 자료 없음이라 코스에서 빠집니다.</p>
          </div>
          <button type="button" onClick={onClose} aria-label="닫기" className="text-muted hover:text-ink"><X size={20} aria-hidden="true" /></button>
        </div>

        <fieldset className="space-y-3 rounded-card bg-sand p-4"><legend className="font-semibold">양조장 운영</legend>
          <DayChips label="운영 요일" value={values.openDays} onChange={(openDays) => setValues((v) => ({ ...v, openDays }))} />
          <label className={labelClass}><span className="font-semibold">운영 시간</span>
            <input placeholder="12:00-20:00" value={values.open} onChange={(e) => setValues((v) => ({ ...v, open: e.target.value }))} className={inputClass} /></label>
        </fieldset>

        {Object.entries(values.tours).map(([id, tour]) => (
          <fieldset key={id} className="space-y-3 rounded-card bg-sand p-4"><legend className="font-semibold">투어 · {id}</legend>
            <DayChips label={`${id} 요일`} value={tour.days} onChange={(days) => setTour(id, { days })} />
            <div className="grid gap-3 sm:grid-cols-2">
              <label className={labelClass}><span className="font-semibold">시작 시각 (쉼표로 여러 개)</span>
                <input placeholder="13:00, 14:00" value={tour.starts} onChange={(e) => setTour(id, { starts: e.target.value })} className={inputClass} /></label>
              <label className={labelClass}><span className="font-semibold">안내 시간 (분)</span>
                <input inputMode="numeric" placeholder="40" value={tour.minutes} onChange={(e) => setTour(id, { minutes: e.target.value })} className={inputClass} /></label>
            </div>
          </fieldset>
        ))}

        {Object.entries(values.nearby).map(([name, near]) => (
          <fieldset key={name} className="space-y-3 rounded-card bg-sand p-4"><legend className="font-semibold">근처 · {name}</legend>
            <div className="grid gap-3 sm:grid-cols-2">
              <label className={labelClass}><span className="font-semibold">거리 (km, 직선)</span>
                <input inputMode="decimal" placeholder="2.5" value={near.km} onChange={(e) => setNear(name, { km: e.target.value })} className={inputClass} /></label>
              <label className={labelClass}><span className="font-semibold">운영 시간</span>
                <input placeholder="11:00-16:00" value={near.open} onChange={(e) => setNear(name, { open: e.target.value })} className={inputClass} /></label>
            </div>
            <div className="space-y-1.5 text-sm"><span className="font-semibold">쉬는 요일</span>
              <DayChips label={`${name} 쉬는 요일`} value={near.closedDays} onChange={(closedDays) => setNear(name, { closedDays })} /></div>
            <div className="grid gap-3 sm:grid-cols-2">
              <label className={labelClass}><span className="font-semibold">관광지라면</span>
                <select value={near.slot} onChange={(e) => setNear(name, { slot: e.target.value })} className={inputClass}>
                  {Object.entries(SLOT_LABEL).map(([value, text]) => <option key={value} value={value}>{text}</option>)}</select></label>
              <label className={labelClass}><span className="font-semibold">식당이라면</span>
                <select value={near.meal} onChange={(e) => setNear(name, { meal: e.target.value })} className={inputClass}>
                  {Object.entries(MEAL_LABEL).map(([value, text]) => <option key={value} value={value}>{text}</option>)}</select></label>
            </div>
          </fieldset>
        ))}

        {error && <p role="alert" className="text-sm text-primary">{error}</p>}
        <div className="flex justify-end gap-2">
          <button type="button" onClick={onClose} className={btnOutline}>취소</button>
          <button type="submit" disabled={busy} className={btnPrimary}>{busy ? "저장 중…" : "저장"}</button>
        </div>
      </form>
    </div>
  );
}
