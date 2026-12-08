// docs/api.md 의 "자료 모양"을 그대로 옮긴 타입입니다.

export type Spot = {
  id: number;
  title: string;
  category: string;
  area: string;
  address: string;
  lat: number | null; // 위치가 없는 곳은 null (지도에 그리지 않음)
  lng: number | null;
  image_url: string | null; // 사진이 없으면 null → 대체 그림
  image_credit: string | null; // 사진 저작자·라이선스. 있으면 상세에서 반드시 표시
  image_source_url: string | null; // 사진 원본 설명 쪽 주소
  overview: string;
  one_liner: string;
  theme_tags: string[];
  indoor: boolean;
};

export type ItineraryItem = {
  time: "오전" | "점심" | "오후" | "저녁";
  spot_id: number;
  title: string;
  reason: string;
};

export type ItineraryDay = {
  day: number;
  date: string | null;
  weather: string | null;
  items: ItineraryItem[];
};

export type Itinerary = ItineraryDay[];

/** place_categories 는 편의 시설 분류(숙소 · 병원 · 약국 …). 골랐을 때만 목록에 나옵니다. 옛 서버에는 없을 수 있어 선택 값입니다. */
export type Meta = {
  themes: string[];
  areas: string[];
  categories: string[];
  place_categories?: string[];
  /** 추천 식당 분류(한식 · 해산물 · 고기구이 · 국수 · 카페). 편의 시설처럼 골랐을 때만 목록에 나옵니다. */
  food_categories?: string[];
};

/** 가까운 곳 한 건. 기준이 된 곳에서의 직선 거리(km, 소수 한 자리)가 붙습니다. */
export type NearbySpot = Spot & { distance_km: number };

/**
 * 커서 방식으로 나눠 받는 목록의 한 묶음(docs/api.md "목록을 나눠 받기").
 * next_cursor 가 null 이면 끝, 숫자면 그 값을 다음 요청의 cursor 로 그대로 돌려보냅니다.
 */
export type CursorPage<T> = { items: T[]; next_cursor: number | null };

/** 목록 주소에 공통으로 붙이는 쿼리. cursor 는 처음에는 보내지 않습니다. */
export type CursorParams = { cursor?: number | null; size?: number };

/** total(전체 개수)은 첫 묶음에서만 숫자이고, 이어지는 묶음에서는 null 입니다. */
export type SpotList = CursorPage<Spot> & { total: number | null; size: number };

export type SpotsParams = CursorParams & {
  q?: string;
  theme?: string;
  area?: string;
  category?: string;
  indoor?: boolean;
};

export type WeatherDay = {
  date: string;
  label: string;
  icon: "sun" | "cloud" | "rain" | "snow" | "fog";
  temp_min: number | null; // 서버가 값을 못 구하면 null
  temp_max: number | null;
  rain_prob: number | null;
};

export type Weather = {
  rainy_today: boolean;
  message: string;
  areas: { area: string; days: WeatherDay[] }[];
};

export type PlanRequest = {
  message: string;
  days?: number;
  companions?: string;
  start_date?: string;
};

/** 플래너 입력칸의 값(화면용). 서버로 보낼 때는 PlanRequest 로 바꿉니다. */
export type PlanInput = {
  message: string;
  days: number;
  companions: string; // "" = 고르지 않음
  startDate: string; // "" = 고르지 않음
};

export type PlanResponse = {
  mode: "ai" | "rule";
  answer: string;
  itinerary: Itinerary;
  sources: Spot[];
  /** 보낸 내 AI 키로 일정을 받지 못해 다른 방식으로 대신했을 때만 오는 안내 글 */
  notice?: string | null;
  /** 로그인한 채로 짰으면 서버가 "내 여행"에 자동 저장하고 그 일정의 번호와 제목을 알려 줍니다. 아니면 null */
  saved_trip?: { id: number; title: string } | null;
};

/** AI 사용량을 더한 값. server_tokens_total 은 서버 키로 쓴 토큰(서비스가 내는 몫) */
export type UsageSummary = {
  requests: number;
  ai_requests: number;
  rule_requests: number;
  user_key_requests: number;
  server_key_requests: number;
  tokens_in: number;
  tokens_out: number;
  tokens_total: number;
  server_tokens_total: number;
};
export type UsageDay = UsageSummary & { date: string };
export type UsageUser = UsageSummary & { user_id: string | null; email: string | null };
/** GET /me/ai-usage · GET /admin/ai-usage 응답. by_user 는 관리자 주소에만 있습니다. */
export type UsageReport = {
  days: number;
  total: UsageSummary;
  today: UsageSummary;
  by_day: UsageDay[];
  by_user?: UsageUser[] | null;
  truncated: boolean;
};

/** POST /agent/key-check 응답 */
export type KeyCheck = { ok: boolean; message: string };

export type Me = {
  id: string;
  email: string | null;
  is_admin: boolean; // 관리자 메뉴를 보일지 정할 때만 씁니다(막는 일은 서버가 합니다)
  suspended: boolean; // 이용 정지된 계정이면 찜·일정 주소가 403
};

export type Trip = {
  id: number;
  title: string;
  itinerary: Itinerary;
  created_at: string;
};

// ---------- 관리자 화면 (docs/api.md "관리자 주소") ----------

export type AdminUser = {
  id: string;
  email: string | null;
  suspended: boolean;
  created_at: string;
  favorite_count: number;
  trip_count: number;
};

export type AdminUsersParams = CursorParams & { q?: string };

/** Spot 에 숨김 여부와 출처(sample · tourapi · admin)가 더해진 모양. */
export type AdminSpot = Spot & { hidden: boolean; source: string };

export type AdminSpotPage = CursorPage<AdminSpot> & { total: number | null };

// ---------- 관리자 TAMRA 아카이브 항목 (/admin/archive) ----------
export type TamraCategory = "myth" | "spirit" | "food" | "place";
export type TamraCourse = "seolmundae" | "yeongdeung" | "jacheongbi";
export type TamraWeather = "rain" | "wind" | "clear";
export type TamraGuide = "transit" | "delivery" | "corkage";
export type TamraText = { ko: string; en: string; zh: string };
export type TamraImage = { url: string; shows: string; license: string; author: string; source_url: string };

/** 아카이브 항목(신화 · 전통주 · 향토음식 · 장소) + 숨김 여부. */
export type AdminArchiveItem = {
  id: string;
  category: TamraCategory;
  course: TamraCourse;
  name: TamraText;
  summary: TamraText;
  location: { lat: number; lng: number } | null;
  image: TamraImage | null;
  source: { type: string; name: string };
  weather: TamraWeather[];
  guide: TamraGuide[];
  hidden: boolean;
};

/** POST /admin/archive 본문. PATCH 는 이 모양의 일부 + hidden. */
export type ArchiveBody = {
  category: TamraCategory;
  course: TamraCourse;
  name: TamraText;
  summary: TamraText;
  weather: TamraWeather[];
  guide: TamraGuide[];
  location: { lat: number; lng: number } | null;
  image: TamraImage | null;
};

// ---------- 관리자 제주어 사전 (/admin/dialect) ----------
export type DialectSource = { name: string; url: string };

/** 제주어 사전 낱말 + 확인 여부 · 숨김 여부 · 내부 메모(관리자에게만). */
export type AdminDialectItem = {
  id: string;
  word: string;
  category: string;
  standard: string;
  explain: string;
  en: string;
  also: string[];
  sources: DialectSource[];
  verified: boolean;
  hidden: boolean;
  note: string;
};

/** POST /admin/dialect 본문. PATCH 는 이 모양의 일부 + hidden. */
export type DialectBody = Omit<AdminDialectItem, "id" | "hidden">;

// ---------- 관리자 양조장 하루 코스 숫자 칸 (GET/PUT/DELETE /admin/breweries/…/course) ----------
export type CourseDay = "mon" | "tue" | "wed" | "thu" | "fri" | "sat" | "sun";
export type CourseTourValues = { days: CourseDay[]; starts: string[]; minutes: number | null };
export type CourseNearValues = {
  km: number | null; open: string | null; closed_days: CourseDay[];
  slot: "before" | "after" | "both" | null; meal: "lunch" | "dinner" | "both" | null;
};
/** 양조장 하나의 코스 숫자 칸. tours 의 키 = 투어 id, nearby 의 키 = 근처 장소 이름. */
export type BreweryCourseValues = {
  open_days: CourseDay[]; open: string | null;
  tours: Record<string, CourseTourValues>; nearby: Record<string, CourseNearValues>;
};
export type AdminBreweryCourse = { brewery_id: string; name: string; edited: boolean; course: BreweryCourseValues };

// ---------- 관리자 AI 명령 (POST /admin/ai/*) ----------
/** AI 가 바꿀 수 있는 칸. 이름 · 주소 · 사진 · 숨김 · 소개는 바꾸지 못합니다. */
export type AiField =
  | "one_liner" | "category" | "area" | "theme_tags" | "indoor"
  | "title.en" | "title.zh" | "one_liner.en" | "one_liner.zh"; // 뒤 넷은 번역 칸("칸.언어")
export type AiValue = string | boolean | string[];

/** 여행지 한 곳의 한 칸을 before → after 로 바꾸는 줄. */
export type AiChange = { spot_id: number; field: AiField; before: AiValue; after: AiValue };
export type AiEditLine = AiChange & { title: string };
export type AiProposal = AiEditLine & { reason: string };
export type AiProposalPage = { summary: string; checked: number; proposals: AiProposal[]; dropped: number };
export type AiApplyResult = { edit_id: number | null; applied: AiEditLine[]; conflicts: AiEditLine[] };
export type AiUndoResult = { edit_id: number; restored: AiEditLine[]; conflicts: AiEditLine[] };
export type AiEdit = {
  id: number;
  admin_email: string;
  command: string;
  changes: AiEditLine[];
  created_at: string;
  undone_at: string | null;
};

export type AdminSpotsParams = CursorParams & { q?: string; hidden?: boolean };

/** POST /admin/spots 본문. 필수는 title · category · area. */
export type SpotCreate = {
  title: string;
  category: string;
  area: string;
  address?: string;
  one_liner?: string;
  overview?: string;
  theme_tags?: string[];
  indoor?: boolean;
  lat?: number;
  lng?: number;
  image_url?: string;
  image_credit?: string;
  image_source_url?: string;
};

/** PATCH /admin/spots/{id} 본문. 보낸 칸만 고칩니다(위치는 고치지 않음). 출처 두 칸은 "" 로 보내면 지워집니다. */
export type SpotPatch = Partial<
  Pick<
    SpotCreate,
    "title" | "category" | "area" | "address" | "one_liner" | "overview" | "theme_tags" | "indoor" | "image_url" | "image_credit" | "image_source_url"
  >
> & { hidden?: boolean };

// ---------- 기업 주제 (docs/api.md "기업 주제") ----------
export type TopicId = "coast" | "global" | "local";

/** 기업이 과제 소개에서 내건 조건: 범위 · 대상 · 형식, 만들 때 지킬 것(rules), 발표에서 보여 줄 것(present). */
export type TopicBrief = {
  scope: string;
  target: string;
  format: string;
  story: string; // 이 샘플이 담은 제주 이야기
  rules: string[];
  present: string[];
  notice: string; // "학습용 결과물" 표시
};

/** 기업이 낸 주제 하나와, 그것을 푼 샘플 기능의 이름. */
export type Topic = {
  id: TopicId;
  company: string;
  field: string;
  question: string;
  title: string;
  summary: string;
  brief: TopicBrief;
};

export type CoastSectionId = "north" | "east" | "south" | "west";
export type CoastSpot = Spot & { kind: string; section: CoastSectionId };
/** 해안 한 바퀴. items 는 북쪽에서 시작해 시계 방향 순서입니다. */
export type CoastTour = {
  sections: { id: CoastSectionId; label: string; count: number }[];
  kinds: string[];
  items: CoastSpot[];
  story: { title: string; intro: string; words: { word: string; meaning: string }[] }; // 해녀의 바다 낱말
  manners: string[]; // 보기만 할 곳 안내
  official: { note: string; links: { label: string; what: string; url: string }[] }; // 운항 · 요금은 공식 안내로
};

export type GuideText = { title: string; body: string };
/** spot 은 DB 에서 같은 이름을 못 찾았으면 null (글만 보여 줍니다). maps_url 도 위치를 모르면 null. */
export type GuidePick = {
  theme: string;
  name: string;
  blurb: string;
  korean: string; // 우리말 이름 — 택시 · 식당에서 보여 주는 용도
  seogwipo: boolean;
  maps_url: string | null;
  spot: Spot | null;
};
/** 번역 앱이 틀리는 제주 음식 한 가지. wrong 은 앱이 내놓는 틀린 이름(없으면 null). */
export type MenuCard = { korean: string; roman: string; wrong: string | null; name: string; what: string };
export type QuizQuestion = { id: string; text: string; options: { theme: string; label: string }[] };
/** 외국인용 소개 한 벌. 모든 글이 lang 으로 되어 있습니다. */
export type GlobalGuide = {
  lang: string;
  langs: { code: string; label: string }[];
  labels: Record<string, string>;
  hero: GuideText;
  reasons: GuideText[];
  tips: GuideText[];
  themes: Record<string, string>;
  picks: GuidePick[];
  menu: MenuCard[];
  links: { label: string; url: string }[];
  quiz: QuizQuestion[];
};

export type LocalDrink = { id: string; name: string; kind: string; strength: string; story: string; taste: string; pairing: string[] };
export type LocalProduct = { id: string; name: string; kind: string; area: string; months: number[]; note: string; in_season: boolean };
export type Brewery = { id: string; name: string; area: string; town: string; lat: number; lng: number; drinks: string[]; note: string };
/** 주제를 낸 양조장 소개. 과제 소개 영상에 나온 것만 담습니다(도수 · 원료는 없음). */
export type LocalCompany = {
  name: string;
  where: string;
  name_story: string;
  history: string[];
  lineup: { group: string; items: string[] }[];
  source: string;
  confirm: string;
};
export type LocalFlower = { id: string; name: string; months: number[]; story: string; in_bloom: boolean };
/** products 는 month 에 제철인 것이 앞에 옵니다. */
export type LocalGuide = {
  month: number;
  notice: string;
  company: LocalCompany;
  flowers: LocalFlower[];
  drinks: LocalDrink[];
  products: LocalProduct[];
  breweries: Brewery[];
};
