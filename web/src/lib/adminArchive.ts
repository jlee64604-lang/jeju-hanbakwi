import type { AdminArchiveItem, ArchiveBody, TamraCategory, TamraCourse } from "./types";

const categories = { myth: "신화", spirit: "전통주", food: "향토음식", place: "장소" };
const kinds = { traditional: "전통주", soju: "소주", beer: "맥주", fruit: "과실주", wine: "와인" };

export type ArchiveItem = { id: string; category: keyof typeof categories; name: { ko: string; en: string; zh: string } };
export type ArchiveBrewery = { id: string; name: string; area: string; kind: keyof typeof kinds };

export function archiveRows(items: ArchiveItem[], breweries: ArchiveBrewery[]) {
  return [
    ...items.map(item => ({
      id: item.id, name: item.name.ko, category: categories[item.category],
      detail: [item.name.en, item.name.zh].filter(Boolean).join(" · "),
    })),
    ...breweries.map(brewery => ({
      id: brewery.id, name: brewery.name, category: "양조장",
      detail: [kinds[brewery.kind], brewery.area].filter(Boolean).join(" · "),
    })),
  ];
}

export function searchArchive(rows: ReturnType<typeof archiveRows>, query: string) {
  const term = query.trim().normalize().toLowerCase();
  return rows.filter(row => Object.values(row).some(value => value.normalize().toLowerCase().includes(term)));
}

export const archiveCategoryLabels: Record<TamraCategory, string> = {
  myth: "신화", spirit: "전통주", food: "향토음식", place: "장소",
};

export const archiveCourseLabels: Record<TamraCourse, string> = {
  seolmundae: "설문대", yeongdeung: "영등", jacheongbi: "자청비",
};

export type ArchiveFormValues = {
  category: TamraCategory;
  course: TamraCourse;
  nameKo: string; nameEn: string; nameZh: string;
  summaryKo: string; summaryEn: string; summaryZh: string;
  weather: ArchiveBody["weather"];
  guide: ArchiveBody["guide"];
  lat: string; lng: string;
  imageUrl: string; imageShows: string; imageLicense: string; imageAuthor: string; imageSourceUrl: string;
};

export const emptyArchiveForm = (): ArchiveFormValues => ({
  category: "myth", course: "seolmundae",
  nameKo: "", nameEn: "", nameZh: "", summaryKo: "", summaryEn: "", summaryZh: "",
  weather: [], guide: [], lat: "", lng: "", imageUrl: "", imageShows: "", imageLicense: "", imageAuthor: "", imageSourceUrl: "",
});

export function archiveToForm(item: AdminArchiveItem): ArchiveFormValues {
  return {
    category: item.category, course: item.course,
    nameKo: item.name.ko, nameEn: item.name.en, nameZh: item.name.zh,
    summaryKo: item.summary.ko, summaryEn: item.summary.en, summaryZh: item.summary.zh,
    weather: item.weather, guide: item.guide,
    lat: item.location ? String(item.location.lat) : "", lng: item.location ? String(item.location.lng) : "",
    imageUrl: item.image?.url ?? "", imageShows: item.image?.shows ?? "", imageLicense: item.image?.license ?? "",
    imageAuthor: item.image?.author ?? "", imageSourceUrl: item.image?.source_url ?? "",
  };
}

export function archiveFormBody(values: ArchiveFormValues): ArchiveBody {
  const hasLat = values.lat.trim() !== "";
  const hasLng = values.lng.trim() !== "";
  const hasImage = values.imageUrl.trim() !== "";
  return {
    category: values.category, course: values.course,
    name: { ko: values.nameKo.trim(), en: values.nameEn.trim(), zh: values.nameZh.trim() },
    summary: { ko: values.summaryKo.trim(), en: values.summaryEn.trim(), zh: values.summaryZh.trim() },
    weather: values.weather, guide: values.guide,
    location: hasLat && hasLng ? { lat: Number(values.lat), lng: Number(values.lng) } : null,
    image: hasImage ? {
      url: values.imageUrl.trim(), shows: values.imageShows.trim(), license: values.imageLicense.trim(),
      author: values.imageAuthor.trim(), source_url: values.imageSourceUrl.trim(),
    } : null,
  };
}

export function searchAdminArchive(items: AdminArchiveItem[], query: string) {
  const term = query.trim().normalize().toLowerCase();
  if (!term) return items;
  return items.filter((item) => [
    item.id, archiveCategoryLabels[item.category], archiveCourseLabels[item.course],
    ...Object.values(item.name), ...Object.values(item.summary), item.source.name,
  ].some((value) => value.normalize().toLowerCase().includes(term)));
}

export const adminSections = [
  { id: "users", label: "사용자", detail: "회원 검색과 이용 정지·해제" },
  { id: "spots", label: "여행지", detail: "여행지 등록·수정과 숨김·복구" },
  { id: "ai", label: "AI 명령", detail: "글로 시키면 AI 가 여행지 수정안을 내요(승인 뒤 저장)" },
  { id: "archive", label: "탐라 가이드", detail: "신화·전통주·음식·장소 추가와 수정" },
  { id: "breweries", label: "양조장 코스", detail: "하루 코스 숫자 칸(운영 요일·시간, 투어, 근처 장소) 고치기" },
  { id: "dialect", label: "제주어 사전", detail: "낱말 추가·수정과 숨김·복구(출처 필수)" },
  { id: "usage", label: "AI 사용량", detail: "기간별·사용자별 이용 현황" },
] as const;

// 관리자 화면 주소는 TAMRA 로 통일했습니다(예전 /admin 은 next.config.ts 가 /tamra/admin 으로 넘김).
export function archiveEntry(tab: string | null, base = "/tamra/admin") {
  const section = adminSections.find(item => item.id === tab);
  return section
    ? { tab: section.id, next: `${base}?tab=${section.id}` }
    : { tab: "home" as const, next: base };
}
