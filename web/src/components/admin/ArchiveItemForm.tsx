"use client";

// 이 파일이 하는 일: TAMRA 아카이브 항목 한 건의 추가·수정 입력을 받습니다.
import { useState, type FormEvent } from "react";
import { X } from "lucide-react";
import { btnOutline, btnPrimary, inputClass } from "@/components/ui";
import { errorMessage } from "@/lib/api";
import {
  archiveCategoryLabels, archiveCourseLabels, archiveFormBody, archiveToForm, emptyArchiveForm,
  type ArchiveFormValues,
} from "@/lib/adminArchive";
import type { AdminArchiveItem, TamraGuide, TamraWeather } from "@/lib/types";

const labelClass = "block space-y-1.5 text-sm";
const labelText = "font-semibold";
const selectClass = "w-full rounded-pill border border-line bg-surface px-4 py-2.5 text-sm";
const textareaClass = "w-full rounded-card border border-line bg-surface px-4 py-2.5 text-sm placeholder:text-muted";
const categoryOptions = Object.entries(archiveCategoryLabels);
const courseOptions = Object.entries(archiveCourseLabels);
const weatherOptions: { value: TamraWeather; label: string }[] = [
  { value: "rain", label: "비 오는 날" }, { value: "wind", label: "바람 부는 날" }, { value: "clear", label: "맑은 날" },
];
const guideOptions: { value: TamraGuide; label: string }[] = [
  { value: "transit", label: "대중교통" }, { value: "delivery", label: "배달" }, { value: "corkage", label: "콜키지" },
];

export function ArchiveItemForm({
  item, onSubmit, onClose,
}: {
  item: AdminArchiveItem | null;
  onSubmit: (body: ReturnType<typeof archiveFormBody>) => Promise<void>;
  onClose: () => void;
}) {
  const isNew = item === null;
  const [values, setValues] = useState<ArchiveFormValues>(() => item ? archiveToForm(item) : emptyArchiveForm());
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const set = <K extends keyof ArchiveFormValues>(key: K, value: ArchiveFormValues[K]) =>
    setValues((previous) => ({ ...previous, [key]: value }));

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const hasLat = values.lat.trim() !== "";
    const hasLng = values.lng.trim() !== "";
    if (hasLat !== hasLng) {
      setError("위치 좌표는 위도와 경도를 함께 입력해 주세요.");
      return;
    }
    if (hasLat && (Number(values.lat) < 32.5 || Number(values.lat) > 34.5 || Number(values.lng) < 125.5 || Number(values.lng) > 127.5)) {
      setError("제주 근처의 위도 32.5~34.5, 경도 125.5~127.5를 입력해 주세요.");
      return;
    }
    setBusy(true);
    setError(null);
    try {
      await onSubmit(archiveFormBody(values));
      onClose();
    } catch (cause) {
      setError(errorMessage(cause));
    } finally {
      setBusy(false);
    }
  }

  function toggle<T extends string>(key: "weather" | "guide", value: T) {
    setValues((previous) => {
      const current = previous[key] as string[];
      const next = current.includes(value) ? current.filter((entry) => entry !== value) : [...current, value];
      return { ...previous, [key]: next } as ArchiveFormValues;
    });
  }

  return (
    <div className="fixed inset-0 z-50 overflow-y-auto bg-black/40 p-4">
      <form role="dialog" aria-modal="true" aria-label={isNew ? "아카이브 항목 추가" : "아카이브 항목 수정"}
        onSubmit={submit} className="mx-auto my-6 w-full max-w-2xl space-y-5 rounded-card bg-surface p-5 sm:p-7">
        <div className="flex items-start justify-between gap-4">
          <div>
            <h2 className="text-lg font-bold">{isNew ? "아카이브 항목 추가" : "아카이브 항목 수정"}</h2>
            {item && <p className="mt-1 text-xs text-muted">{item.id} · {item.hidden ? "숨김" : "공개 중"}</p>}
          </div>
          <button type="button" onClick={onClose} aria-label="닫기" className="text-muted hover:text-ink"><X size={20} aria-hidden="true" /></button>
        </div>

        <div className="grid gap-3 sm:grid-cols-2">
          <label className={labelClass}><span className={labelText}>분류</span>
            <select value={values.category} onChange={(event) => set("category", event.target.value as ArchiveFormValues["category"])} className={selectClass}>
              {categoryOptions.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
            </select>
          </label>
          <label className={labelClass}><span className={labelText}>코스</span>
            <select value={values.course} onChange={(event) => set("course", event.target.value as ArchiveFormValues["course"])} className={selectClass}>
              {courseOptions.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
            </select>
          </label>
        </div>

        <fieldset className="space-y-3"><legend className="mb-2 font-semibold">이름 (한국어 필수)</legend>
          {([ ["nameKo", "한국어", 60], ["nameEn", "English", 120], ["nameZh", "繁體中文", 120] ] as const).map(([key, label, max]) => (
            <label key={key} className={labelClass}><span>{label}{key === "nameKo" ? " · 필수" : ""}</span>
              <input required={key === "nameKo"} maxLength={max} value={values[key]} onChange={(event) => set(key, event.target.value)} className={inputClass} />
            </label>
          ))}
        </fieldset>

        <fieldset className="space-y-3"><legend className="mb-2 font-semibold">소개 (한국어 필수)</legend>
          {([ ["summaryKo", "한국어", 300], ["summaryEn", "English", 600], ["summaryZh", "繁體中文", 600] ] as const).map(([key, label, max]) => (
            <label key={key} className={labelClass}><span>{label}{key === "summaryKo" ? " · 필수" : ""}</span>
              <textarea required={key === "summaryKo"} rows={3} maxLength={max} value={values[key]} onChange={(event) => set(key, event.target.value)} className={textareaClass} />
            </label>
          ))}
        </fieldset>

        <ChoiceGroup title="날씨 안내" options={weatherOptions} values={values.weather} onToggle={(value) => toggle("weather", value)} />
        <ChoiceGroup title="이용 안내" options={guideOptions} values={values.guide} onToggle={(value) => toggle("guide", value)} />

        <fieldset className="space-y-3 rounded-card bg-sand p-4"><legend className="font-semibold">지도 위치 · 선택</legend>
          <p className="text-xs text-muted">위도와 경도를 함께 입력해 주세요. 비우면 위치를 지웁니다.</p>
          <div className="grid grid-cols-2 gap-3">
            <label className={labelClass}><span>위도</span><input type="number" step="any" min="32.5" max="34.5" value={values.lat} onChange={(event) => set("lat", event.target.value)} className={inputClass} /></label>
            <label className={labelClass}><span>경도</span><input type="number" step="any" min="125.5" max="127.5" value={values.lng} onChange={(event) => set("lng", event.target.value)} className={inputClass} /></label>
          </div>
        </fieldset>

        <fieldset className="space-y-3 rounded-card bg-sand p-4"><legend className="font-semibold">사진 · 선택</legend>
          <label className={labelClass}><span>사진 주소 (https)</span><input type="url" pattern="https://.+" maxLength={300} value={values.imageUrl} onChange={(event) => set("imageUrl", event.target.value)} className={inputClass} /></label>
          <label className={labelClass}><span>사진이 실제로 보여 주는 것</span><input maxLength={200} value={values.imageShows} onChange={(event) => set("imageShows", event.target.value)} className={inputClass} /></label>
          <div className="grid gap-3 sm:grid-cols-2">
            <label className={labelClass}><span>라이선스</span><input maxLength={200} value={values.imageLicense} onChange={(event) => set("imageLicense", event.target.value)} className={inputClass} /></label>
            <label className={labelClass}><span>저작자</span><input maxLength={200} value={values.imageAuthor} onChange={(event) => set("imageAuthor", event.target.value)} className={inputClass} /></label>
          </div>
          <label className={labelClass}><span>사진 원본 주소 (https)</span><input type="url" pattern="https://.+" maxLength={300} value={values.imageSourceUrl} onChange={(event) => set("imageSourceUrl", event.target.value)} className={inputClass} /></label>
        </fieldset>

        {error && <p role="alert" className="text-sm text-primary">{error}</p>}
        <div className="flex flex-wrap justify-end gap-2">
          <button type="button" onClick={onClose} className={btnOutline}>취소</button>
          <button type="submit" disabled={busy} className={btnPrimary}>{busy ? "저장 중…" : "저장"}</button>
        </div>
      </form>
    </div>
  );
}

function ChoiceGroup<T extends string>({ title, options, values, onToggle }: {
  title: string; options: { value: T; label: string }[]; values: T[]; onToggle: (value: T) => void;
}) {
  return (
    <fieldset className="space-y-2"><legend className="font-semibold">{title}</legend>
      <div className="flex flex-wrap gap-3">
        {options.map((option) => <label key={option.value} className="inline-flex items-center gap-2 text-sm">
          <input type="checkbox" checked={values.includes(option.value)} onChange={() => onToggle(option.value)} className="size-4 accent-primary" />
          {option.label}
        </label>)}
      </div>
    </fieldset>
  );
}
