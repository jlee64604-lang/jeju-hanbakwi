// TAMRA 화면(public/tamra/index.html)이 쓰는 계산 — public/tamra/planner.js 를 화면 없이 확인합니다.
import { readFileSync } from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { beforeAll, describe, expect, it } from "vitest";

type Text = { ko: string; en: string; zh: string };
type Item = { id: string; category: string; course: string; name: Text; location: { lat: number; lng: number } | null; related?: string[] };
type Course = { id: string; emoji: string; ko: Record<string, string>; en: Record<string, string> };
type Planner = {
  MAX_STOPS: number;
  ro: (word: string) => string;
  taxiLine: (name: string) => string;
  orderLine: (korean: string, qty: number, unit: string) => string;
  snapshot: (item: Item) => Item;
  isSaved: (list: Item[], id: string) => boolean;
  toggleSaved: (list: Item[], item: Item) => Item[];
  mapsUrl: (items: Item[]) => { url: string | null; count: number; skipped: number };
  relatedItems: (item: Item, index: Record<string, Item>) => Item[];
  stampRecord: (stamps: Record<string, boolean[]>, courses: Course[], lang: string) => { rows: { id: string; deity: string; visited: string[] }[]; total: number };
  apiLang: (lang: string) => string;
  cleanNote: (note: string) => string;
  addNoteChip: (note: string, chip: string) => string;
  oracleRequest: (answers: Record<string, string | null>, note: string, lang: string, asked?: number) => Record<string, unknown> | null;
  oraclePath: (body: Record<string, unknown>) => string;
  noteCount: (note: string) => string;
  askedFor: (askedNote: string, note: string, asked: number) => number;
  listRequest: (list: Item[], note: string, lang: string) => { item_ids: string[]; note: string; lang: string } | null;
  dayMaps: (day: { slots: { item_id: string }[] }, items: Record<string, Item>) => { url: string | null; count: number; skipped: number };
  PHOTO_MAX_SIDE: number;
  fitSize: (width: number, height: number, max?: number) => { width: number; height: number };
  menuDecodeRequest: (dataUrl: string) => { image: string; media_type: string } | null;
  menuErrorKey: (status: number, code?: string) => string;
  scanCounts: (items: ScanLine[]) => { matched: number; confirm: number; unknown: number };
  chooseCandidate: (items: ScanLine[], index: number, menuId: string) => ScanLine[];
  rejectCandidates: (items: ScanLine[], index: number) => ScanLine[];
  AI_KEY_STORAGE: string;
  readUserKey: (session: FakeStore | null, local: FakeStore | null) => string | null;
  aiHeaders: (parts?: { token?: string | null; userKey?: string | null; botToken?: string | null }) => Record<string, string>;
  aiErrorKey: (status: number, code?: string) => string | null;
  waitSeconds: (body: unknown) => number;
  quotaView: (quota: unknown, who: { loggedIn: boolean; hasUserKey: boolean }) => { kind: string; remaining?: number; limit?: number };
  factState: (fact: { ok: boolean | null } | null | undefined) => "yes" | "no" | "unknown";
  ARCHIVE_PAGE: number;
  pageSlice: <T>(list: T[], page: number) => { items: T[]; page: number; pages: number };
  pageNumbers: (page: number, pages: number) => (number | null)[];
  archiveView: (category: string, sub: string) => { fetchCategory: string | null; showMakers: boolean; makerGroup: string };
  placeType: (kind: string) => string;
  breweriesFor: (list: { id: string; kind: string; course?: string }[], category: string, course?: string) => { id: string; kind: string }[];
  breweryMapUrl: (b: { name: string; address: string }) => string;
  telHref: (tel: string) => string | null;
  tourRows: (tour: Record<string, unknown>) => { key: string; value: string | null; unknown: boolean }[];
  tourBookingUrl: (tour: { booking_url?: string | null }) => string | null;
  COURSE_DAYS: string[];
  todayKey: (d: Date) => string;
  courseAvailable: (b: { open_days?: string[] }) => boolean;
  toursOnDay: (b: { tours?: { id: string; days?: string[] }[] }, day: string) => { id: string }[];
  coursePath: (id: string, q: { day: string; tour?: string; at?: string }) => string;
  tourMailto: (tour: { kind: string; name: string; inquiry_email?: string | null }, brewery: { name: string }) => string | null;
  autoNearRows: (brewery: { nearby_auto?: unknown } | null) => { name: string; category: string; km: number; approx: boolean }[];
  CONSENT_KEY: string;
  consentOk: (raw: string | null) => boolean;
  consentRecord: (now?: Date) => string;
};
type FakeStore = { getItem: (name: string) => string | null };
type ScanMenu = { id: string };
type ScanLine = { original: string; status: string; menu: ScanMenu | null; candidates: ScanMenu[]; chosen?: boolean };

let P: Planner;
beforeAll(() => {
  // planner.js 는 모듈이 아니라 <script> 로 읽히는 파일이라, 화면과 똑같이 "파일을 그대로 실행"해서 붙은 함수를 꺼냅니다.
  const source = readFileSync(path.resolve(import.meta.dirname, "../../public/tamra/planner.js"), "utf8");
  const sandbox: { TamraPlanner?: Planner } = {};
  vm.runInNewContext(source, { globalThis: sandbox, URLSearchParams, encodeURIComponent });
  P = sandbox.TamraPlanner!;
});

const item = (id: string, ko: string, location: Item["location"] = null, extra: Partial<Item> = {}): Item => ({
  id, category: "place", course: "yeongdeung", name: { ko, en: ko, zh: ko }, location, ...extra,
});

describe("조사와 카드 문장", () => {
  it("받침에 따라 로/으로", () => {
    expect(P.ro("성산일출봉")).toBe("으로");
    expect(P.ro("우도")).toBe("로");
    expect(P.ro("제주돌문화공원")).toBe("으로");
    expect(P.ro("용두암")).toBe("으로");
    expect(P.ro("서울")).toBe("로"); // ㄹ 받침
    expect(P.ro("Udo")).toBe("(으)로");
  });
  it("기사님 카드와 주문 카드", () => {
    expect(P.taxiLine("우도")).toBe("기사님, 우도로 가 주세요.");
    expect(P.orderLine("몸국", 2, "인분")).toBe("몸국 2인분 주세요.");
    expect(P.orderLine("오메기술", 0, "병")).toBe("오메기술 1병 주세요.");
    expect(P.orderLine("오메기술", 12, "병")).toBe("오메기술 9병 주세요.");
  });
});

describe("내 탐라 리스트", () => {
  it("담고 다시 누르면 빠지며 원래 목록은 그대로", () => {
    const udo = item("place-udo", "우도", { lat: 33.5, lng: 126.95 });
    const empty: Item[] = [];
    const one = P.toggleSaved(empty, udo);
    expect(one.map((x) => x.id)).toEqual(["place-udo"]);
    expect(empty).toEqual([]);
    expect(P.isSaved(one, "place-udo")).toBe(true);
    expect(P.toggleSaved(one, udo)).toEqual([]);
  });
  it("저장하는 것은 이름 · 위치 등 필요한 것만", () => {
    const saved = P.snapshot({ ...item("food-momguk", "몸국"), related: ["spirit-omegi"] });
    expect(saved).toEqual({ id: "food-momguk", category: "place", course: "yeongdeung", name: { ko: "몸국", en: "몸국", zh: "몸국" }, location: null });
  });
});

describe("구글 지도 주소", () => {
  it("비어 있으면 주소 없음", () => {
    expect(P.mapsUrl([])).toEqual({ url: null, count: 0, skipped: 0 });
  });
  it("한 곳이면 검색, 위치가 없으면 이름으로", () => {
    const { url, count } = P.mapsUrl([item("food-momguk", "몸국")]);
    expect(count).toBe(1);
    expect(url).toBe("https://www.google.com/maps/search/?api=1&query=" + encodeURIComponent("몸국 제주"));
  });
  it("여러 곳이면 길찾기: 마지막이 목적지, 나머지는 거쳐 가는 곳", () => {
    const url = new URL(P.mapsUrl([item("a", "우도", { lat: 33.5, lng: 126.95 }), item("b", "몸국"), item("c", "성산일출봉", { lat: 33.46, lng: 126.94 })]).url!);
    expect(url.pathname).toBe("/maps/dir/");
    expect(url.searchParams.get("destination")).toBe("33.46,126.94");
    expect(url.searchParams.get("waypoints")).toBe("33.5,126.95|몸국 제주");
  });
  it("위치가 없는 신화는 지도에서 빼고, 신화만 있으면 주소 없음", () => {
    const myth = item("myth-seolmundae", "설문대할망", null, { category: "myth" });
    expect(P.mapsUrl([myth])).toEqual({ url: null, count: 0, skipped: 0 });
    const { url, count } = P.mapsUrl([myth, item("food-momguk", "몸국", null, { category: "food" })]);
    expect(count).toBe(1);
    expect(url).toContain(encodeURIComponent("몸국 제주"));
  });
  it("10곳이 넘으면 앞의 10곳만 넣고 뺀 수를 알려 준다", () => {
    const many = Array.from({ length: 12 }, (_, i) => item(`p${i}`, `곳${i}`));
    const result = P.mapsUrl(many);
    expect([result.count, result.skipped]).toEqual([P.MAX_STOPS, 2]);
  });
});

describe("함께 보기와 기념 카드", () => {
  it("함께 보기는 목록에 있는 항목만", () => {
    const omegi = item("spirit-omegi", "오메기술");
    const momguk = item("food-momguk", "몸국", null, { related: ["spirit-omegi", "nope"] });
    expect(P.relatedItems(momguk, { "spirit-omegi": omegi }).map((x) => x.id)).toEqual(["spirit-omegi"]);
    expect(P.relatedItems(item("x", "x"), {})).toEqual([]);
  });
  it("스탬프를 찍은 코스만, 찍은 곳만 적는다", () => {
    const courses: Course[] = [
      { id: "seolmundae", emoji: "⛰️", ko: { deity: "설문대할망", spirit: "오메기술", food: "몸국", place: "보롬왓" }, en: { deity: "Seolmundae", spirit: "Omegi", food: "Mom-guk", place: "Boromwat" } },
      { id: "yeongdeung", emoji: "🌊", ko: { deity: "영등할망", spirit: "감귤 와인", food: "성게미역국", place: "김녕 카페" }, en: { deity: "Yeongdeung", spirit: "Wine", food: "Soup", place: "Cafe" } },
    ];
    const record = P.stampRecord({ seolmundae: [true, false, true], yeongdeung: [false, false, false] }, courses, "ko");
    expect(record.total).toBe(2);
    expect(record.rows).toEqual([{ id: "seolmundae", emoji: "⛰️", deity: "설문대할망", visited: ["오메기술", "보롬왓"] }]);
    expect(P.stampRecord({}, courses, "en")).toEqual({ rows: [], total: 0 });
  });
});

describe("AI 신탁 플래너 요청 만들기", () => {
  it("화면 언어를 서버 언어로", () => {
    expect([P.apiLang("ko"), P.apiLang("zh-TW"), P.apiLang("en"), P.apiLang("xx")]).toEqual(["ko", "zh", "en", "ko"]);
  });
  it("자유 입력은 한 줄로 다듬고 500자까지", () => {
    expect(P.cleanNote("  운전 못 해요\n\n 비 오는 날 ")).toBe("운전 못 해요 비 오는 날");
    expect(P.cleanNote("가".repeat(600))).toHaveLength(500);
  });
  it("예시 칩은 끝에 쉼표로 붙이고, 이미 있으면 그대로", () => {
    expect(P.addNoteChip("", "부모님과")).toBe("부모님과");
    expect(P.addNoteChip("부모님과", "2박 3일")).toBe("부모님과, 2박 3일");
    expect(P.addNoteChip("부모님과, 2박 3일", "2박 3일")).toBe("부모님과, 2박 3일");
  });
  it("퀴즈 셋을 다 골라야 요청, 하나라도 비면 null", () => {
    expect(P.oracleRequest({ flavor: "citrus", scene: "east", pace: null }, "", "ko")).toBeNull();
    expect(P.oracleRequest({ flavor: "citrus", scene: "east", pace: "deep" }, " 비 오는 날 ", "zh-TW")).toEqual({
      flavor: "citrus", scene: "east", pace: "deep", note: "비 오는 날", lang: "zh", asked: 0,
    });
    expect(P.oracleRequest({ flavor: "citrus", scene: "east", pace: "deep" }, "혼자", "ko", 1)).toMatchObject({ asked: 1 });
    expect(P.oracleRequest({ flavor: "citrus", scene: "east", pace: "deep" }, "  ", "ko")).not.toHaveProperty("asked");
  });
  it("STEP 4 가 비면 규칙 신탁, 문장이 있으면 AI 신탁, 담은 항목은 기존 주소", () => {
    expect(P.oraclePath({ note: "" })).toBe("/tamra/oracle-rule");
    expect(P.oraclePath({ note: "부모님과" })).toBe("/tamra/oracle-chat");
    expect(P.oraclePath({ item_ids: ["a"], note: "부모님과" })).toBe("/tamra/oracle");
  });
  it("되묻기 횟수는 덧붙인 문장에서만 이어 가고, 새 문장이면 0", () => {
    expect(P.askedFor("렌트 안 했어요", "렌트 안 했어요, 친구", 1)).toBe(1);
    expect(P.askedFor("렌트 안 했어요", "좋은 데 추천해줘", 1)).toBe(0);
    expect(P.askedFor("", "혼자", 1)).toBe(0);
  });
  it("STEP 4 글자 수 표시", () => {
    expect(P.noteCount("")).toBe("0/500");
    expect(P.noteCount("엄마랑")).toBe("3/500");
  });
  it("내 탐라 리스트는 담은 id 만 30개까지, 비었으면 null", () => {
    expect(P.listRequest([], "", "ko")).toBeNull();
    const many = Array.from({ length: 35 }, (_, i) => item(`p${i}`, `곳${i}`));
    const body = P.listRequest(many, "부모님과", "en")!;
    expect(body.item_ids).toHaveLength(30);
    expect(body).toMatchObject({ note: "부모님과", lang: "en" });
  });
  it("하루 일정 → 대중교통 길찾기(목록에 없는 id 는 뺌)", () => {
    const udo = item("place-udo", "우도", { lat: 33.5, lng: 126.95 });
    const momguk = item("food-momguk", "몸국", null, { category: "food" });
    const r = P.dayMaps({ slots: [{ item_id: "food-momguk" }, { item_id: "nope" }, { item_id: "place-udo" }] }, { "place-udo": udo, "food-momguk": momguk });
    expect(r.count).toBe(2);
    expect(r.url).toContain("travelmode=transit");
  });
});


describe("메뉴판 사진 읽기", () => {
  it("긴 변을 1500px 로 같은 비율로 줄인다", () => {
    expect(P.PHOTO_MAX_SIDE).toBe(1500);
    expect(P.fitSize(4032, 3024)).toEqual({ width: 1500, height: 1125 }); // 가로 사진
    expect(P.fitSize(3024, 4032)).toEqual({ width: 1125, height: 1500 }); // 세로 사진
  });
  it("작은 사진은 키우지 않는다", () => {
    expect(P.fitSize(800, 600)).toEqual({ width: 800, height: 600 });
    expect(P.fitSize(1500, 20)).toEqual({ width: 1500, height: 20 });
  });
  it("이상한 크기도 1px 아래로는 안 내려간다", () => {
    expect(P.fitSize(0, 0)).toEqual({ width: 1, height: 1 });
    expect(P.fitSize(30000, 10)).toEqual({ width: 1500, height: 1 });
  });
  it("JPEG data URL 만 요청 본문으로 바꾼다", () => {
    expect(P.menuDecodeRequest("data:image/jpeg;base64,/9j/AAAA")).toEqual({ image: "/9j/AAAA", media_type: "image/jpeg" });
    expect(P.menuDecodeRequest("data:image/png;base64,iVBOR")).toBeNull();
    expect(P.menuDecodeRequest("data:,")).toBeNull();
    expect(P.menuDecodeRequest("")).toBeNull();
  });
  it("서버 응답 코드 → 화면 문구", () => {
    expect(P.menuErrorKey(422)).toBe("scanRetake");
    expect(P.menuErrorKey(413)).toBe("scanTooLarge");
    expect(P.menuErrorKey(503)).toBe("scanNotReady");
    expect(P.menuErrorKey(502)).toBe("scanAiDown");
    expect(P.menuErrorKey(0)).toBe("scanOffline");
    expect(P.menuErrorKey(500)).toBe("scanOffline");
  });
  it("로그인 · 횟수 · 봇 확인으로 막힌 것은 AI 안내 문구가 먼저", () => {
    expect(P.menuErrorKey(401)).toBe("aiLogin");
    expect(P.menuErrorKey(429, "quota_exhausted")).toBe("aiQuotaOut");
    expect(P.menuErrorKey(429, "rate_limited")).toBe("aiSlowDown");
    expect(P.menuErrorKey(403, "bot_check_failed")).toBe("aiBotCheck");
  });
});

describe("AI 이용 규칙(로그인 · 봇 확인 · 무료 횟수 · 개인 키)", () => {
  const store = (value: string | null): FakeStore => ({ getItem: (name) => (name === P.AI_KEY_STORAGE ? value : null) });
  const KEY = "AIza" + "x".repeat(30);

  it("설정 화면과 같은 이름으로 키를 읽는다(이 탭 → 이 기기)", () => {
    expect(P.AI_KEY_STORAGE).toBe("jeju-hanbakwi:ai-key");
    expect(P.readUserKey(store(KEY), store(null))).toBe(KEY);
    expect(P.readUserKey(store(null), store(KEY))).toBe(KEY);
    expect(P.readUserKey(store("짧은 키"), store(null))).toBeNull();
    expect(P.readUserKey(null, { getItem: () => { throw new Error("막힘"); } })).toBeNull();
  });
  it("헤더는 있는 것만 붙인다", () => {
    expect(P.aiHeaders()).toEqual({ "Content-Type": "application/json" });
    expect(P.aiHeaders({ token: "t", userKey: KEY, botToken: "b" })).toEqual({
      "Content-Type": "application/json", Authorization: "Bearer t", "X-Gemini-Key": KEY, "X-Turnstile-Token": "b",
    });
    expect(P.aiHeaders({ token: "t", userKey: null, botToken: "" })).not.toHaveProperty("X-Gemini-Key");
  });
  it("막힌 까닭 → 문구 이름, AI 규칙과 상관없으면 null", () => {
    expect(P.aiErrorKey(403, "bad_origin")).toBe("aiBlocked");
    expect(P.aiErrorKey(429)).toBe("aiSlowDown");
    expect(P.aiErrorKey(502)).toBeNull();
    expect(P.aiErrorKey(200)).toBeNull();
  });
  it("기다릴 초는 retry_after, 없으면 60", () => {
    expect(P.waitSeconds({ retry_after: 42.2 })).toBe(43);
    expect(P.waitSeconds(null)).toBe(60);
    expect(P.waitSeconds({ retry_after: "x" })).toBe(60);
  });
  it("남은 횟수 한 줄: 로그인 필요 · 내 키 · 무료 n/5 · 다 씀", () => {
    const q = { limit: 5, used: 3, remaining: 2 };
    expect(P.quotaView(q, { loggedIn: false, hasUserKey: true })).toEqual({ kind: "login" });
    expect(P.quotaView(q, { loggedIn: true, hasUserKey: true })).toEqual({ kind: "own" });
    expect(P.quotaView(q, { loggedIn: true, hasUserKey: false })).toEqual({ kind: "free", remaining: 2, limit: 5 });
    expect(P.quotaView({ limit: 5, remaining: 0 }, { loggedIn: true, hasUserKey: false })).toEqual({ kind: "out", remaining: 0, limit: 5 });
    expect(P.quotaView(null, { loggedIn: true, hasUserKey: false })).toEqual({ kind: "unknown" });
  });
});

describe("메뉴판 읽기 결과 3가지", () => {
  const lines = (): ScanLine[] => [
    { original: "몸국", status: "matched", menu: { id: "momguk" }, candidates: [] },
    { original: "전복밥", status: "confirm", menu: null, candidates: [{ id: "jeonbok-juk" }, { id: "jeonbok-gui" }] },
    { original: "한라산 짜장면", status: "unknown", menu: null, candidates: [] },
  ];
  it("결과별로 센다", () => {
    expect(P.scanCounts(lines())).toEqual({ matched: 1, confirm: 1, unknown: 1 });
    expect(P.scanCounts([])).toEqual({ matched: 0, confirm: 0, unknown: 0 });
  });
  it("후보를 고르면 그 줄만 성공으로, 원래 목록은 그대로", () => {
    const before = lines();
    const after = P.chooseCandidate(before, 1, "jeonbok-gui");
    expect(after[1]).toMatchObject({ status: "matched", menu: { id: "jeonbok-gui" }, candidates: [], chosen: true });
    expect(after[0]).toBe(before[0]);
    expect(before[1].status).toBe("confirm");
    expect(P.scanCounts(after)).toEqual({ matched: 2, confirm: 0, unknown: 1 });
  });
  it("후보에 없는 id 나 없는 줄이면 그대로", () => {
    const before = lines();
    expect(P.chooseCandidate(before, 1, "momguk")).toBe(before);
    expect(P.chooseCandidate(before, 9, "jeonbok-juk")).toBe(before);
  });
  it("아니에요 → 실패로", () => {
    const after = P.rejectCandidates(lines(), 1);
    expect(after[1]).toMatchObject({ status: "unknown", menu: null, candidates: [] });
    expect(P.scanCounts(after)).toEqual({ matched: 1, confirm: 0, unknown: 2 });
  });
});

describe("술길 양조장", () => {
  it("투어 · 시음 · 구매 칸은 확인한 것만 가능/안 함, 나머지는 확인 못 함", () => {
    expect(P.factState({ ok: true })).toBe("yes");
    expect(P.factState({ ok: false })).toBe("no");
    expect(P.factState({ ok: null })).toBe("unknown");
    expect(P.factState(undefined)).toBe("unknown");
  });

  it("아카이브 분류로 거른다: 전통주는 전통주 · 소주, 와이너리는 와인 · 과실주, 브루어리는 맥주", () => {
    const list = [
      { id: "t", kind: "traditional" }, { id: "s", kind: "soju" }, { id: "w", kind: "wine" },
      { id: "f", kind: "fruit" }, { id: "b", kind: "beer" },
    ];
    const ids = (c: string) => P.breweriesFor(list, c).map((b) => b.id);
    expect(ids("spirit")).toEqual(["t", "s"]);
    expect(ids("winery")).toEqual(["w", "f"]);
    expect(ids("brewery")).toEqual(["b"]);
    expect(ids("")).toHaveLength(5);
    expect(ids("myth")).toEqual([]);
  });

  it("아카이브 분류 두 단계: 양조장 안에서 전통주 · 와인 · 맥주로 나뉜다", () => {
    // 전체: 샘플 전부 + 양조장 묶음 전부
    expect(P.archiveView("", "")).toEqual({ fetchCategory: "", showMakers: true, makerGroup: "" });
    // 양조장 전체 · 전통주: 술 샘플(spirit)도 함께, 양조장은 전체 / 전통주 · 소주만
    expect(P.archiveView("maker", "")).toEqual({ fetchCategory: "spirit", showMakers: true, makerGroup: "" });
    expect(P.archiveView("maker", "spirit")).toEqual({ fetchCategory: "spirit", showMakers: true, makerGroup: "spirit" });
    // 와인 · 맥주: 샘플은 없어서 받지 않고(null) 양조장만
    expect(P.archiveView("maker", "winery")).toEqual({ fetchCategory: null, showMakers: true, makerGroup: "winery" });
    expect(P.archiveView("maker", "brewery")).toEqual({ fetchCategory: null, showMakers: true, makerGroup: "brewery" });
    // 술과 무관한 분류: 서버 분류 그대로, 양조장 묶음은 숨김
    for (const c of ["myth", "food", "place"]) expect(P.archiveView(c, "")).toEqual({ fetchCategory: c, showMakers: false, makerGroup: "" });
  });

  it("두 단계 분류의 하위 값이 양조장 거르기(breweriesFor)와 같은 말을 쓴다", () => {
    const list = [{ id: "t", kind: "traditional" }, { id: "s", kind: "soju" }, { id: "w", kind: "wine" }, { id: "f", kind: "fruit" }, { id: "b", kind: "beer" }];
    const shown = (cat: string, sub: string) => P.breweriesFor(list, P.archiveView(cat, sub).makerGroup).map((b) => b.id);
    expect(shown("maker", "")).toHaveLength(5);
    expect(shown("maker", "spirit")).toEqual(["t", "s"]);
    expect(shown("maker", "winery")).toEqual(["w", "f"]);
    expect(shown("maker", "brewery")).toEqual(["b"]);
  });

  it("양조장 딱지의 장소 이름: 전통주 · 소주 = 양조장, 와인 · 과실주 = 와이너리, 맥주 = 브루어리", () => {
    expect(["traditional", "soju", "wine", "fruit", "beer"].map(P.placeType)).toEqual(["maker", "maker", "winery", "winery", "brewery"]);
    expect(P.placeType("모르는 종류")).toBe("maker"); // 새 종류가 생겨도 딱지가 비지 않게
  });

  it("코스로도 거르고, 코스가 비면 모든 코스", () => {
    const list = [
      { id: "a", kind: "wine", course: "seolmundae" }, { id: "b", kind: "beer", course: "yeongdeung" },
      { id: "c", kind: "traditional", course: "jacheongbi" },
    ];
    expect(P.breweriesFor(list, "", "yeongdeung").map((b) => b.id)).toEqual(["b"]);
    expect(P.breweriesFor(list, "winery", "jacheongbi")).toEqual([]);
    expect(P.breweriesFor(list, "", "")).toHaveLength(3);
  });

  it("지도는 주소로, 주소가 비공개면 이름 + 제주로 찾는다", () => {
    expect(P.breweryMapUrl({ name: "제주샘주", address: "제주시 애월읍 애원로 283" })).toContain(encodeURIComponent("애원로 283"));
    expect(P.breweryMapUrl({ name: "벨라페트라", address: "" })).toContain(encodeURIComponent("벨라페트라 제주"));
  });

  it("전화 링크는 숫자만 남기고, 번호가 없으면 null", () => {
    expect(P.telHref("064-799-4225")).toBe("tel:0647994225");
    expect(P.telHref("")).toBeNull();
  });

  it("투어 칸: 요금 · 시간은 늘 보이고(없으면 '예약 페이지에서 확인'), 나머지는 값이 있을 때만", () => {
    const rows = P.tourRows({ price: null, schedule: null, duration: null, group: "2인 이상", age: null, language: null });
    expect(rows.map((r) => r.key)).toEqual(["price", "schedule", "group"]);
    expect(rows.find((r) => r.key === "price")).toMatchObject({ value: null, unknown: true });
    expect(rows.find((r) => r.key === "group")).toMatchObject({ value: "2인 이상", unknown: false });
    expect(P.tourRows({ price: "1인 20,000원", schedule: "토 13:00" }).every((r) => !r.unknown)).toBe(true);
  });

  it("근처 더 보기는 올바른 줄만 가까운 순으로 돌려준다", () => {
    const rows = P.autoNearRows({ nearby_auto: [
      { spot_id: 2, name: "먼 곳", category: "관광지", distance_km: 6.6, approx: true },
      { spot_id: 1, name: "가까운 곳", category: "관광지", distance_km: 1.1 },
      { spot_id: 3, name: "", distance_km: 2 },            // 이름 없음 → 버림
      { spot_id: 4, name: "거리 없음", distance_km: null }, // 거리 없음 → 버림
      { spot_id: 5, name: "음수 거리", distance_km: -1 },   // 이상한 값 → 버림
    ] });
    expect(rows.map((r) => r.name)).toEqual(["가까운 곳", "먼 곳"]);
    expect(rows[0]).toMatchObject({ km: 1.1, approx: false });
    expect(rows[1]).toMatchObject({ km: 6.6, approx: true });
  });

  it("근처 더 보기가 없거나 이상한 모양이면 빈 목록이다", () => {
    expect(P.autoNearRows({})).toEqual([]);
    expect(P.autoNearRows({ nearby_auto: null })).toEqual([]);
    expect(P.autoNearRows({ nearby_auto: "x" })).toEqual([]);
    expect(P.autoNearRows(null)).toEqual([]);
  });

  it("예약 주소는 https 만 연결한다", () => {
    expect(P.tourBookingUrl({ booking_url: "https://naver.me/IDFUT0oh" })).toBe("https://naver.me/IDFUT0oh");
    expect(P.tourBookingUrl({ booking_url: "http://a.b" })).toBeNull();
    expect(P.tourBookingUrl({ booking_url: "javascript:alert(1)" })).toBeNull();
    expect(P.tourBookingUrl({ booking_url: null })).toBeNull();
  });

  it("영어 투어 문의 메일: 문의 주소가 있을 때만, 제목에 [Tour] 또는 [Tasting Class]", () => {
    const brewery = { name: "맥파이 브루어리" };
    const tour = P.tourMailto({ kind: "guided", name: "양조장 투어", inquiry_email: "info@magpiebrewing.com" }, brewery)!;
    expect(tour.startsWith("mailto:info@magpiebrewing.com?subject=")).toBe(true);
    expect(decodeURIComponent(tour)).toContain("[Tour] English tour request");
    expect(decodeURIComponent(tour)).toContain("Number of people:");
    const cls = P.tourMailto({ kind: "class", name: "비어테이스팅 클래스", inquiry_email: "info@magpiebrewing.com" }, brewery)!;
    expect(decodeURIComponent(cls)).toContain("[Tasting Class]");
    expect(P.tourMailto({ kind: "guided", name: "x", inquiry_email: null }, brewery)).toBeNull();
  });
});

describe("개인정보 동의 기록 (TAMRA 화면)", () => {
  it("동의 기록을 만들면 같은 버전으로 통과하고, 이름 · 이메일은 넣지 않는다", () => {
    const raw = P.consentRecord(new Date("2026-12-04T01:00:00Z"));
    expect(P.consentOk(raw)).toBe(true);
    expect(Object.keys(JSON.parse(raw)).sort()).toEqual(["at", "version"]);
  });

  it("없거나 깨졌거나 옛 버전이면 다시 묻는다", () => {
    expect(P.consentOk(null)).toBe(false);
    expect(P.consentOk("not json")).toBe(false);
    expect(P.consentOk(JSON.stringify({ version: "2020-01-01", at: "2020-01-01T00:00:00Z" }))).toBe(false);
  });
});

describe("아카이브 쪽 넘기기 (pageSlice · pageNumbers)", () => {
  const list = Array.from({ length: 13 }, (_, i) => i);
  it("한 쪽에 6건씩, 마지막 쪽은 남은 만큼", () => {
    expect(P.ARCHIVE_PAGE).toBe(6);
    expect(P.pageSlice(list, 1)).toEqual({ items: list.slice(0, 6), page: 1, pages: 3 });
    expect(P.pageSlice(list, 2).items).toEqual(list.slice(6, 12));
    expect(P.pageSlice(list, 3).items).toEqual([12]);
  });
  it("범위 밖 쪽 · 빈 목록 · 6건 이하는 가까운 쪽으로 바로잡고 쪽 수는 1", () => {
    expect(P.pageSlice(list, 0).page).toBe(1);
    expect(P.pageSlice(list, 99)).toEqual({ items: [12], page: 3, pages: 3 });
    expect(P.pageSlice([], 1)).toEqual({ items: [], page: 1, pages: 1 });
    expect(P.pageSlice(list.slice(0, 6), 1).pages).toBe(1);
  });
  it("번호 줄: 6쪽 이하는 모두, 많으면 1 2 3 · 지금 쪽 앞뒤 · 끝 쪽 사이를 …(null)로 (앱과 같은 규칙)", () => {
    expect(P.pageNumbers(1, 1)).toEqual([1]);
    expect(P.pageNumbers(2, 6)).toEqual([1, 2, 3, 4, 5, 6]);
    expect(P.pageNumbers(1, 12)).toEqual([1, 2, 3, null, 12]);
    expect(P.pageNumbers(6, 12)).toEqual([1, 2, 3, null, 5, 6, 7, null, 12]);
    expect(P.pageNumbers(4, 12)).toEqual([1, 2, 3, 4, 5, null, 12]);
    expect(P.pageNumbers(12, 12)).toEqual([1, 2, 3, null, 11, 12]);
  });
  describe("하루 코스 (4단계 서버 주소 · 5단계 화면)", () => {
    it("Date 를 월요일 시작 요일 키로 바꾼다 (일요일 = sun)", () => {
      expect(P.todayKey(new Date(2026, 11, 7))).toBe("mon"); // 2026-12-07 월요일
      expect(P.todayKey(new Date(2026, 11, 13))).toBe("sun");
    });
    it("open_days 가 있는 양조장만 코스를 짤 수 있다", () => {
      expect(P.courseAvailable({ open_days: ["wed"] })).toBe(true);
      expect(P.courseAvailable({ open_days: [] })).toBe(false);
      expect(P.courseAvailable({})).toBe(false);
    });
    it("그 요일에 있는 투어만 고른다 (days 칸 없는 투어는 뺀다)", () => {
      const b = { tours: [{ id: "a", days: ["sat", "sun"] }, { id: "b", days: ["wed"] }, { id: "c" }] };
      expect(P.toursOnDay(b, "sat").map((t) => t.id)).toEqual(["a"]);
      expect(P.toursOnDay(b, "mon")).toEqual([]);
    });
    it("서버 주소: 값이 있는 것만 붙이고 id 는 인코딩한다", () => {
      expect(P.coursePath("magpie", { day: "wed" })).toBe("/tamra/breweries/magpie/course?day=wed");
      expect(P.coursePath("magpie", { day: "sat", tour: "magpie-weekend", at: "16:00" })).toBe("/tamra/breweries/magpie/course?day=sat&tour=magpie-weekend&at=16%3A00");
      expect(P.coursePath("a b", { day: "mon" })).toContain("/a%20b/");
    });
  });
});
