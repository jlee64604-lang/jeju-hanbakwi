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

export const adminSections = [
  { id: "users", label: "사용자", detail: "회원 검색과 이용 정지·해제" },
  { id: "spots", label: "여행지", detail: "여행지 등록·수정과 숨김·복구" },
  { id: "ai", label: "AI 명령", detail: "글로 시키면 AI 가 여행지 수정안을 내요(승인 뒤 저장)" },
  { id: "archive", label: "TAMRA 아카이브", detail: "양조장과 신화·전통주·음식·장소 검색" },
  { id: "usage", label: "AI 사용량", detail: "기간별·사용자별 이용 현황" },
] as const;

export function archiveEntry(tab: string | null, base: "/admin" | "/tamra/admin" = "/admin") {
  const section = adminSections.find(item => item.id === tab);
  return section
    ? { tab: section.id, next: `${base}?tab=${section.id}` }
    : { tab: "home" as const, next: base };
}
