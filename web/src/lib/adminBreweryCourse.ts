import type { AdminBreweryCourse, BreweryCourseValues, CourseDay, CourseNearValues } from "./types";

// 이 파일이 하는 일: 양조장 코스 숫자 칸 관리 화면의 계산(폼 값 ↔ 서버 본문, 검사, 요약). 화면 없이 테스트합니다.

export const COURSE_DAYS: CourseDay[] = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"];
export const DAY_LABEL: Record<CourseDay, string> = { mon: "월", tue: "화", wed: "수", thu: "목", fri: "금", sat: "토", sun: "일" };
export const SLOT_LABEL = { "": "구분 없음", before: "투어 전", after: "투어 후", both: "전후 모두" } as const;
export const MEAL_LABEL = { "": "식사 아님", lunch: "점심", dinner: "저녁", both: "점심 · 저녁" } as const;

const HHMM = "([01]\\d|2[0-3]):[0-5]\\d";
const OPEN_RE = new RegExp(`^${HHMM}-(${HHMM}|24:00)$`);
const TIME_RE = new RegExp(`^${HHMM}$`);

/** 입력 칸에 쓰는 문자열 모양(숫자 · 목록도 글로 들고 있다가 저장할 때 바꿉니다). */
export type CourseFormValues = {
  openDays: CourseDay[]; open: string;
  tours: Record<string, { days: CourseDay[]; starts: string; minutes: string }>;
  nearby: Record<string, { km: string; open: string; closedDays: CourseDay[]; slot: string; meal: string }>;
};

export function courseToForm(course: BreweryCourseValues): CourseFormValues {
  return {
    openDays: [...course.open_days], open: course.open ?? "",
    tours: Object.fromEntries(Object.entries(course.tours).map(([id, t]) => [id, {
      days: [...t.days], starts: t.starts.join(", "), minutes: t.minutes === null ? "" : String(t.minutes),
    }])),
    nearby: Object.fromEntries(Object.entries(course.nearby).map(([name, n]) => [name, {
      km: n.km === null ? "" : String(n.km), open: n.open ?? "", closedDays: [...n.closed_days], slot: n.slot ?? "", meal: n.meal ?? "",
    }])),
  };
}

/** 요일 칸을 눌렀을 때: 있으면 빼고 없으면 넣는다(월 → 일 순서 유지). */
export function toggleDay(days: CourseDay[], day: CourseDay): CourseDay[] {
  const next = days.includes(day) ? days.filter((d) => d !== day) : [...days, day];
  return COURSE_DAYS.filter((d) => next.includes(d));
}

/** 쉼표나 줄바꿈으로 나눈 시각 목록. 빈 칸 · 겹침은 뺀다. */
export function splitTimes(text: string): string[] {
  return [...new Set(text.split(/[,\n]/).map((t) => t.trim()).filter(Boolean))];
}

export function courseFormBody(values: CourseFormValues): BreweryCourseValues {
  const num = (text: string) => (text.trim() === "" ? null : Number(text));
  return {
    open_days: values.openDays, open: values.open.trim() === "" ? null : values.open.trim(),
    tours: Object.fromEntries(Object.entries(values.tours).map(([id, t]) => [id, { days: t.days, starts: splitTimes(t.starts), minutes: num(t.minutes) }])),
    nearby: Object.fromEntries(Object.entries(values.nearby).map(([name, n]) => [name, {
      km: num(n.km), open: n.open.trim() === "" ? null : n.open.trim(), closed_days: n.closedDays,
      slot: (n.slot || null) as CourseNearValues["slot"], meal: (n.meal || null) as CourseNearValues["meal"],
    }])),
  };
}

const validOpen = (text: string) => {
  const t = text.trim();
  return t === "" || (OPEN_RE.test(t) && t.split("-")[0] < t.split("-")[1]);
};

/** 서버로 보내기 전에 화면에서 먼저 알려 줄 문제. 없으면 null (최종 확인은 서버가 한다). */
export function courseFormProblem(values: CourseFormValues): string | null {
  if (!validOpen(values.open)) return '양조장 운영 시간은 "09:00-18:00" 모양이고 여는 시각이 닫는 시각보다 앞이어야 해요.';
  for (const [id, t] of Object.entries(values.tours)) {
    if (splitTimes(t.starts).some((s) => !TIME_RE.test(s))) return `투어 ${id} 의 시작 시각은 "18:00" 모양으로, 쉼표로 나눠 적어 주세요.`;
    if (t.minutes.trim() !== "" && !(Number.isInteger(Number(t.minutes)) && Number(t.minutes) >= 1 && Number(t.minutes) <= 600)) return `투어 ${id} 의 안내 시간은 1~600 사이 정수(분)로 적어 주세요.`;
  }
  for (const [name, n] of Object.entries(values.nearby)) {
    if (n.km.trim() !== "" && !(Number(n.km) >= 0 && Number(n.km) <= 100)) return `${name} 의 거리는 0~100 사이 숫자(km)로 적어 주세요.`;
    if (!validOpen(n.open)) return `${name} 의 운영 시간은 "09:00-18:00" 모양이고 여는 시각이 닫는 시각보다 앞이어야 해요.`;
  }
  return null;
}

/** 목록 카드에 보일 한 줄 요약. 예: "수~일 · 12:00-20:00 · 투어 3 · 장소 6". */
export function courseSummary(item: AdminBreweryCourse): string {
  const { course } = item;
  const days = course.open_days.length === 0 ? "요일 미정" : course.open_days.length === 7 ? "매일" : course.open_days.map((d) => DAY_LABEL[d]).join("");
  return [days, course.open ?? "시간 미정", `투어 ${Object.keys(course.tours).length}`, `장소 ${Object.keys(course.nearby).length}`].join(" · ");
}
