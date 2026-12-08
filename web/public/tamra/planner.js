/*
  TAMRA 화면의 계산만 모은 파일 (화면 · 저장소 · 서버를 부르지 않는 순수 함수).
  왜 따로 두나: index.html 은 빌드 없이 열리는 한 파일 시안이라 그 안의 함수는 테스트하기 어렵습니다.
  여기 두면 화면은 <script src> 로, 테스트(web/src/lib/tamraPlanner.test.ts)는 import 로 같은 코드를 씁니다.
  모듈 문법(export)을 쓰지 않고 globalThis.TamraPlanner 에 붙이는 것도 같은 이유입니다(옛 방식 <script> 에서도 읽히게).
*/
(function (root) {
  const MAX_STOPS = 10; // 구글 지도 길찾기 주소에 넣을 수 있는 곳(목적지 1 + 거쳐 가는 곳 9)

  /** 한국어 조사 '로/으로'. 받침이 없거나 ㄹ 받침이면 '로', 다른 받침이면 '으로', 한글이 아니면 '(으)로'. */
  function ro(word) {
    const last = String(word).trim().slice(-1);
    const code = last.charCodeAt(0) - 0xac00;
    if (!(code >= 0 && code <= 11171)) return "(으)로";
    const jong = code % 28;
    return jong === 0 || jong === 8 ? "로" : "으로";
  }

  /** 기사님께 보여 줄 한 줄. 예: "기사님, 성산일출봉으로 가 주세요." */
  function taxiLine(name) {
    return `기사님, ${name}${ro(name)} 가 주세요.`;
  }

  /** 직원에게 보여 줄 한 줄. 술은 '병', 음식은 '인분'. 수량은 1 ~ 9. */
  function orderLine(korean, qty, unit) {
    const n = Math.max(1, Math.min(9, Math.round(Number(qty) || 1)));
    return `${korean} ${n}${unit} 주세요.`;
  }

  /** 서버의 항목 → 리스트에 담을 만큼만(서버가 꺼져도 리스트는 보이게 이름 · 위치까지 저장). */
  function snapshot(item) {
    return {
      id: item.id,
      category: item.category,
      course: item.course,
      name: { ko: item.name.ko, en: item.name.en, zh: item.name.zh },
      location: item.location ? { lat: item.location.lat, lng: item.location.lng } : null,
    };
  }

  function isSaved(list, id) {
    return list.some((x) => x.id === id);
  }

  /** 담겨 있으면 빼고, 없으면 맨 뒤에 담은 새 목록. (원래 목록은 그대로) */
  function toggleSaved(list, item) {
    return isSaved(list, item.id) ? list.filter((x) => x.id !== item.id) : [...list, snapshot(item)];
  }

  /** 지도에 찍을 글자. 위치가 있으면 좌표, 없으면 "이름 제주"로 찾게 합니다. */
  function stopOf(item) {
    return item.location ? `${item.location.lat},${item.location.lng}` : `${item.name.ko} 제주`;
  }

  /**
   * 담은 곳들을 구글 지도 한 주소로. 한 곳이면 검색, 두 곳 이상이면 길찾기(지금 위치에서 출발).
   * 지도 주소에 넣을 수 있는 곳은 10곳이라 넘치는 것은 빼고, 몇 곳을 뺐는지 함께 돌려줍니다. (위치 없는 신화는 처음부터 셈하지 않음)
   */
  function mapsUrl(items) {
    // 위치가 없는 신화는 지도에 찍을 곳이 아니라서 뺍니다(코스 카드로 이어 줌). 술 · 음식은 이름으로 찾게 둡니다.
    const mappable = items.filter((x) => x.location || x.category !== "myth");
    if (!mappable.length) return { url: null, count: 0, skipped: 0 };
    const stops = mappable.slice(0, MAX_STOPS).map(stopOf);
    const skipped = mappable.length - stops.length;
    if (stops.length === 1) {
      return { url: "https://www.google.com/maps/search/?api=1&query=" + encodeURIComponent(stops[0]), count: 1, skipped };
    }
    const params = new URLSearchParams({ api: "1", destination: stops[stops.length - 1], travelmode: "transit" });
    params.set("waypoints", stops.slice(0, -1).join("|"));
    return { url: "https://www.google.com/maps/dir/?" + params.toString(), count: stops.length, skipped };
  }

  /** item.related 의 id → 항목. 목록(index: id → 항목)에 없는 것은 조용히 뺍니다. */
  function relatedItems(item, index) {
    return (item.related || []).map((id) => index[id]).filter(Boolean);
  }

  /**
   * 스탬프 기록 → 기념 카드에 적을 줄. stamps 는 { 코스 id: [양조장, 식당, 핫플] } 모양.
   * courses 는 화면의 COURSES(코스마다 언어별 deity · spirit · food · place).
   */
  function stampRecord(stamps, courses, lang) {
    const rows = [];
    for (const course of courses) {
      const got = stamps[course.id] || [];
      const text = course[lang] || course.ko;
      const titles = [text.spirit, text.food, text.place];
      const visited = titles.filter((_, i) => got[i]);
      if (visited.length) rows.push({ id: course.id, emoji: course.emoji, deity: text.deity, visited });
    }
    return { rows, total: rows.reduce((sum, r) => sum + r.visited.length, 0) };
  }

  // ───────── AI 신탁 플래너(POST /tamra/oracle) 요청 만들기 ─────────
  const NOTE_MAX = 500; // 서버가 받는 자유 입력 길이(api: MAX_CHAT_CHARS)

  /** 화면 언어 → 서버 언어(ko · en · zh). */
  function apiLang(lang) {
    return lang === "zh-TW" ? "zh" : lang === "en" ? "en" : "ko";
  }

  /** 자유 입력을 한 줄로 다듬고 500자로 자릅니다. */
  function cleanNote(note) {
    return String(note || "").replace(/\s+/g, " ").trim().slice(0, NOTE_MAX);
  }

  /** 예시 칩을 누르면 자유 입력 끝에 붙입니다. 이미 있으면 그대로. */
  function addNoteChip(note, chip) {
    const now = cleanNote(note);
    if (now.includes(chip)) return now;
    return cleanNote(now ? `${now}, ${chip}` : chip);
  }

  /** 퀴즈 세 답 + STEP 4 문장 → 요청 본문. 셋 중 하나라도 비었으면 null(화면은 "모두 골라 주세요").
   *  asked 는 이번 신탁에서 이미 되물은 횟수(서버는 대화를 저장하지 않아 화면이 알려 줌). */
  function oracleRequest(answers, note, lang, asked = 0) {
    if (!answers.flavor || !answers.scene || !answers.pace) return null;
    const body = { flavor: answers.flavor, scene: answers.scene, pace: answers.pace, note: cleanNote(note), lang: apiLang(lang) };
    if (body.note) body.asked = asked;
    return body;
  }

  /** 신탁 요청을 보낼 주소. STEP 4 가 비면 AI 없는 규칙 신탁(로그인 · 차감 없음), 문장이 있으면 Gemini 신탁. */
  function oraclePath(body) {
    if (body.item_ids) return "/tamra/oracle";
    return body.note ? "/tamra/oracle-chat" : "/tamra/oracle-rule";
  }

  /** 이번 요청의 되묻기 횟수. 되물었을 때의 문장(askedNote)에 덧붙인 문장이면 이어 가고, 새 문장이면 0. */
  function askedFor(askedNote, note, asked) {
    const before = cleanNote(askedNote);
    return before && cleanNote(note).startsWith(before) ? asked : 0;
  }

  /** STEP 4 글자 수 표시 "123/500". */
  function noteCount(note) {
    return `${String(note || "").length}/${NOTE_MAX}`;
  }

  /** 내 탐라 리스트 → 요청 본문("내 탐라 리스트로 코스 짜기"). 비었으면 null. 서버는 30개까지 받습니다. */
  function listRequest(list, note, lang) {
    if (!list.length) return null;
    return { item_ids: list.slice(0, 30).map((x) => x.id), note: cleanNote(note), lang: apiLang(lang) };
  }

  /** 신탁 일정의 하루 → 구글 지도 대중교통 길찾기(mapsUrl). items 는 응답의 items 를 id → 항목으로 만든 표. */
  function dayMaps(day, items) {
    return mapsUrl(day.slots.map((s) => items[s.item_id]).filter(Boolean).map(snapshot));
  }

  // ───────── 메뉴판 사진 읽기 (POST /tamra/menu-decode) ─────────
  const PHOTO_MAX_SIDE = 1500; // 긴 변 1500px 이하로 줄여 보냄 (Vercel 요청 크기 4.5MB 제한 대비)

  /** 사진 크기 → 줄인 크기. 긴 변이 max 이하가 되게 같은 비율로 줄이고, 원래 작으면 그대로(키우지 않음). */
  function fitSize(width, height, max = PHOTO_MAX_SIDE) {
    const w = Math.max(1, Math.round(Number(width) || 1)), h = Math.max(1, Math.round(Number(height) || 1));
    const scale = Math.min(1, max / Math.max(w, h));
    return { width: Math.max(1, Math.round(w * scale)), height: Math.max(1, Math.round(h * scale)) };
  }

  /** canvas.toDataURL("image/jpeg") 의 결과 → 서버 요청 본문. JPEG data URL 이 아니면 null. */
  function menuDecodeRequest(dataUrl) {
    const m = /^data:image\/jpeg;base64,([A-Za-z0-9+/=]+)$/.exec(String(dataUrl || ""));
    return m ? { image: m[1], media_type: "image/jpeg" } : null;
  }

  /** 서버의 응답 코드 → 화면에 보일 문구 이름. 0 은 서버에 닿지 못함(꺼짐 · 네트워크).
   *  로그인 · 횟수 · 봇 확인으로 막힌 것은 aiErrorKey 가 먼저 고릅니다. */
  function menuErrorKey(status, code) {
    const blocked = aiErrorKey(status, code);
    if (blocked) return blocked;
    if (status === 422) return "scanRetake";   // 메뉴판을 다시 찍어 주세요 (못 읽음 · 사진이 아님)
    if (status === 413) return "scanTooLarge";
    if (status === 503) return "scanNotReady"; // 서버에 AI 키가 없음
    if (status === 502) return "scanAiDown";
    return "scanOffline";
  }

  // ───────── 메뉴판 읽기 결과(3가지): matched 성공 · confirm 확인 필요 · unknown 실패 ─────────

  /** 결과 줄들 → 결과별 개수. 화면 위쪽 "✅ 3 · 🤔 1 · ❌ 1" 에 씀. */
  function scanCounts(items) {
    const counts = { matched: 0, confirm: 0, unknown: 0 };
    for (const x of items || []) if (x.status in counts) counts[x.status] += 1;
    return counts;
  }

  /** "혹시 ○○인가요?" 에서 후보를 고르면 그 줄을 성공으로. 후보에 없는 id 면 그대로. (원래 목록은 그대로) */
  function chooseCandidate(items, index, menuId) {
    const line = items[index];
    const menu = line && (line.candidates || []).find((c) => c.id === menuId);
    if (!menu) return items;
    return items.map((x, i) => (i === index ? { ...x, status: "matched", menu, candidates: [], chosen: true } : x));
  }

  /** "아니에요"를 누르면 그 줄을 실패(사전에 없는 메뉴)로. */
  function rejectCandidates(items, index) {
    if (!items[index]) return items;
    return items.map((x, i) => (i === index ? { ...x, status: "unknown", menu: null, candidates: [] } : x));
  }

  // ───────── AI 이용 규칙: 로그인 · 봇 확인 · 하루 무료 횟수 · 개인 키 (docs/api.md "AI 공통 규칙") ─────────
  const AI_KEY_STORAGE = "jeju-hanbakwi:ai-key"; // 설정 화면(web/src/lib/aiKey.ts)이 쓰는 이름과 같아야 함

  /** 설정 화면에서 넣은 내 Gemini 키를 읽습니다(이 탭 → 이 기기 순서). 없거나 모양이 틀리면 null. */
  function readUserKey(session, local) {
    for (const store of [session, local]) {
      try {
        const value = store && store.getItem(AI_KEY_STORAGE);
        if (value && /^[A-Za-z0-9_.-]{20,200}$/.test(value)) return value;
      } catch { /* 저장소를 쓸 수 없는 창(사생활 보호 등) */ }
    }
    return null;
  }

  /** AI 요청 헤더. 로그인 토큰 · 개인 키 · 봇 확인 토큰은 있을 때만 붙입니다. */
  function aiHeaders({ token, userKey, botToken } = {}) {
    const headers = { "Content-Type": "application/json" };
    if (token) headers.Authorization = `Bearer ${token}`;
    if (userKey) headers["X-Gemini-Key"] = userKey;
    if (botToken) headers["X-Turnstile-Token"] = botToken;
    return headers;
  }

  /** 막힌 까닭(응답 코드 + 서버의 code) → 화면 문구 이름. AI 규칙 때문이 아니면 null. */
  function aiErrorKey(status, code) {
    if (status === 401) return "aiLogin";
    if (status === 429) return code === "quota_exhausted" ? "aiQuotaOut" : "aiSlowDown";
    if (status === 403) return code === "bot_check_failed" ? "aiBotCheck" : "aiBlocked";
    return null;
  }

  /** "n초 뒤에 다시" 의 n. 서버가 주는 retry_after(초)를 쓰고, 없으면 60초. */
  function waitSeconds(body) {
    const n = Math.ceil(Number(body && body.retry_after));
    return Number.isFinite(n) && n > 0 ? n : 60;
  }

  /** AI 버튼 옆 한 줄의 모양. login: 로그인 필요 · own: 내 키로 이용 중 · free: 무료 n/5 남음 · out: 다 씀 · unknown: 아직 모름. */
  function quotaView(quota, { loggedIn, hasUserKey }) {
    if (!loggedIn) return { kind: "login" };
    if (hasUserKey) return { kind: "own" };
    if (!quota || typeof quota.remaining !== "number" || typeof quota.limit !== "number") return { kind: "unknown" };
    const remaining = Math.max(0, quota.remaining);
    return { kind: remaining > 0 ? "free" : "out", remaining, limit: quota.limit };
  }

  /** 술길 양조장의 투어 · 시음 · 구매 한 칸 → yes(가능) · no(안 함) · unknown(확인 못 함). 값이 없으면 추측하지 않고 unknown. */
  function factState(fact) {
    if (!fact || fact.ok === null || fact.ok === undefined) return "unknown";
    return fact.ok ? "yes" : "no";
  }

  /** 양조장 종류 → 아카이브 분류. 전통주 · 소주는 기존 "전통주"(spirit), 와인 · 과실주는 winery, 맥주는 brewery. */
  const BREW_GROUP = { traditional: "spirit", soju: "spirit", wine: "winery", fruit: "winery", beer: "brewery" };

  /** 양조장 종류 → 장소 이름 갈래. 카드 딱지에 "📍 와이너리 · 와인"처럼 장소임을 보이려는 것.
      전통주 · 소주 = maker(양조장), 와인 · 과실주 = winery(와이너리), 맥주 = brewery(브루어리). */
  const PLACE_TYPE = { traditional: "maker", soju: "maker", wine: "winery", fruit: "winery", beer: "brewery" };
  const placeType = (kind) => PLACE_TYPE[kind] || "maker";

  /** 아카이브에서 고른 분류 · 코스에 보여 줄 양조장. 분류가 전체("")면 모두, 신화 · 음식 · 장소처럼 술과 무관하면 없음.
      코스가 비면 모든 코스. 날씨는 받지 않습니다 — 양조장은 어느 날씨에도 방문할 수 있어서. */
  function breweriesFor(list, category, course) {
    return (list || []).filter((b) =>
      (!category || BREW_GROUP[b.kind] === category) && (!course || b.course === course));
  }

  /** 검색어를 낱말로 쪼개 모두 들어 있는 것만(띄어쓰기는 "그리고"). 대소문자 · 앞뒤 공백은 무시, 빈 검색어면 전부. */
  function searchMatches(parts, query) {
    const words = String(query || "").trim().toLowerCase().split(/\s+/).filter(Boolean);
    if (!words.length) return true;
    const text = parts.map((x) => String(x == null ? "" : x).toLowerCase()).join("\n");
    return words.every((w) => text.includes(w));
  }
  /** 아카이브 항목을 검색어로 거릅니다. 이름 · 소개를 한국어 · 영어 · 번체 어느 쪽 글로든(화면 언어와 무관) + id. */
  function filterArchive(items, query) {
    return (items || []).filter((i) => searchMatches([i.id, ...Object.values(i.name || {}), ...Object.values(i.summary || {})], query));
  }
  /** 양조장을 검색어로 거릅니다. 이름 · 지역 · 소개 · 대표 상품 이름. */
  /** 공유 주소(#item=아이디)에서 아카이브 항목 id 를 꺼냅니다. 모양이 다르면 null (주소에 든 글자를 믿지 않음). */
  function parseItemHash(hash) {
    const m = /^#item=([A-Za-z0-9_-]{1,64})$/.exec(String(hash || ""));
    return m ? m[1] : null;
  }

  /** 항목 하나를 가리키는 공유 주소. */
  function itemShareUrl(origin, id) { return `${origin}/tamra#item=${encodeURIComponent(id)}`; }

  function filterBreweries(list, query) {
    return (list || []).filter((b) => searchMatches([b.name, b.area, b.summary, b.highlight && b.highlight.name], query));
  }

  /** 아카이브 분류(큰 분류 + 양조장 하위 분류) → 무엇을 보여 줄지.
      큰 분류: ""(전체) · maker(양조장) · myth · food · place. 하위: ""(전체) · spirit(전통주 · 소주) · winery(와인 · 과실주) · brewery(맥주).
      fetchCategory: 서버 샘플 목록에 보낼 분류 (null 이면 샘플을 받지 않음 — 와인 · 맥주 샘플은 없어서)
      showMakers: 양조장 카드 묶음을 보일지 / makerGroup: 그 묶음을 거를 하위 분류 */
  function archiveView(category, sub) {
    if (category === "maker") {
      const noSamples = sub === "winery" || sub === "brewery";
      return { fetchCategory: noSamples ? null : "spirit", showMakers: true, makerGroup: sub || "" };
    }
    return { fetchCategory: category || "", showMakers: !category, makerGroup: "" };
  }

  /** 구글 지도 검색 주소. 주소가 있으면 주소로, 없으면(비공개) 이름 + 제주로. */
  function breweryMapUrl(b) {
    const query = b.address || `${b.name} 제주`;
    return `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(query)}`;
  }

  /** 투어 한 가지의 보여 줄 칸. 요금 · 시간표는 늘 보이고(없으면 unknown → "예약 페이지에서 확인"), 나머지는 값이 있을 때만. */
  function tourRows(tour) {
    const always = ["price", "schedule"], optional = ["duration", "group", "age", "language"];
    return [...always, ...optional]
      .map((key) => ({ key, value: tour[key] ?? null, unknown: tour[key] == null }))
      .filter((row) => !row.unknown || always.includes(row.key));
  }

  /** 서버가 DB 관광지에서 거리순으로 붙여 준 "근처 더 보기"(nearby_auto). 이름 · 거리가 올바른 것만, 가까운 순으로 돌려줍니다. */
  function autoNearRows(brewery) {
    return (Array.isArray(brewery && brewery.nearby_auto) ? brewery.nearby_auto : [])
      .filter((row) => row && typeof row.name === "string" && row.name && typeof row.distance_km === "number" && isFinite(row.distance_km) && row.distance_km >= 0)
      .map((row) => ({ name: row.name, category: row.category || "", km: row.distance_km, approx: row.approx === true }))
      .sort((a, b) => a.km - b.km);
  }

  /** 예약 주소. 우리는 예약을 대신하지 않고 https 공식 주소로 연결만 합니다. 아니면 null. */
  function tourBookingUrl(tour) {
    return /^https:\/\/\S+$/.test(tour.booking_url || "") ? tour.booking_url : null;
  }

  /** 영어 투어 문의 메일 초안. 문의 주소가 있는 투어만(없으면 null). 제목에 [Tour] 또는 [Tasting Class] 를 붙입니다. */
  function tourMailto(tour, brewery) {
    if (!tour.inquiry_email) return null;
    const tag = tour.kind === "class" ? "Tasting Class" : "Tour";
    const subject = `[${tag}] English tour request - ${brewery.name}`;
    const body = [
      "Hello,", "",
      `I would like to book an English-language session: ${tour.name} at ${brewery.name}.`, "",
      "Date:", "Time:", "Number of people:", "Language: English", "", "Thank you.",
    ].join("\n");
    return `mailto:${tour.inquiry_email}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(body)}`;
  }

  /** 하루 코스 요일 키(서버 `day` 값과 같음). Date.getDay() 는 일요일이 0 이라 월요일부터로 다시 줄 세웁니다. */
  const COURSE_DAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"];
  function todayKey(date) { return COURSE_DAYS[(date.getDay() + 6) % 7]; }
  /** 코스 계산용 숫자 칸(open_days)이 있는 양조장만 코스를 짤 수 있습니다. */
  function courseAvailable(brewery) { return Array.isArray(brewery.open_days) && brewery.open_days.length > 0; }
  /** 그 요일에 있는 투어(days 칸이 있는 것만). 없으면 빈 목록 → "투어 없이 들르기"만 */
  function toursOnDay(brewery, day) { return (brewery.tours || []).filter((t) => (t.days || []).includes(day)); }
  /** 서버 코스 주소. 비어 있는 값은 붙이지 않습니다. */
  function coursePath(id, q) {
    const p = new URLSearchParams({ day: q.day });
    if (q.tour) p.set("tour", q.tour);
    if (q.at) p.set("at", q.at);
    return `/tamra/breweries/${encodeURIComponent(id)}/course?${p.toString()}`;
  }

  /** 전화 걸기 링크. 숫자만 남깁니다. 번호가 없으면 null. */
  function telHref(tel) {
    const digits = String(tel || "").replace(/[^0-9+]/g, "");
    return digits ? `tel:${digits}` : null;
  }

  // 개인정보 동의 기록. src/lib/consent.ts 와 같은 키 · 같은 버전을 씁니다(한쪽에서 동의하면 다른 쪽에서 다시 묻지 않게).
  // 값이 같은지는 src/lib/consent.test.ts 가 확인합니다. 방침 글을 고치면 두 곳의 버전을 함께 올리세요.
  const CONSENT_KEY = "tamra-privacy-consent";
  const CONSENT_VERSION = "2026-12-04";

  /** 저장된 글(JSON)이 지금 방침 버전에 대한 동의인가. 비었거나 깨졌거나 옛 버전이면 false. */
  function consentOk(raw) {
    if (!raw) return false;
    try {
      const record = JSON.parse(raw);
      return !!record && record.version === CONSENT_VERSION && typeof record.at === "string" && record.at.length > 0;
    } catch { return false; }
  }

  /** 동의 기록 한 줄(JSON 글). 언제 · 어느 버전인지만 남기고 이름 · 이메일은 넣지 않습니다. */
  function consentRecord(now) {
    return JSON.stringify({ version: CONSENT_VERSION, at: (now || new Date()).toISOString() });
  }

  // ── 제주어 사전: 분류 묶음 · 거르기 ──
  /** 분류 이름의 첫 마디('바다·해녀' → '바다'). 단추가 너무 많아지지 않게 묶습니다. */
  function dialectGroup(category) {
    return String(category).split(/\s*[·・]\s*/)[0];
  }
  /** 항목에 실제로 있는 묶음을 처음 나온 순서대로. */
  function dialectGroups(items) {
    return [...new Set(items.map((i) => dialectGroup(i.category)))];
  }
  /** 여행 제주어의 분류를 처음 나온 순서대로. */
  function travelCategories(items) {
    return [...new Set(items.map((i) => i.category))];
  }
  /** 분류(빈 값이면 전체)로 거릅니다. */
  function filterTravel(items, category) {
    return category ? items.filter((i) => i.category === category) : items.slice();
  }
  /** 묶음(빈 값이면 전체)과 검색어(제주어 · 표기 · 표준어 뜻 · 설명 · 영어 어디든)로 거릅니다. 대소문자 · 앞뒤 공백은 무시. */
  function filterDialect(items, group, query) {
    const q = String(query || "").trim().toLowerCase();
    return items.filter((i) => {
      if (group && dialectGroup(i.category) !== group) return false;
      if (!q) return true;
      return [i.word, ...(i.also || []), i.standard, i.explain, i.en].some((t) => String(t).toLowerCase().includes(q));
    });
  }

  // ───────── 음성: 브라우저 녹음 → 16kHz 모노 WAV (브라우저마다 녹음 형식이 달라 서버에는 늘 WAV 로 보냅니다) ─────────
  const VOICE_RATE = 16000, VOICE_MAX_SECONDS = 30;
  /** 소리 표본(-1~1 실수 목록) → WAV 바이트(16비트 모노). */
  function wavFromSamples(samples, rate) {
    const n = samples.length, view = new DataView(new ArrayBuffer(44 + n * 2));
    const tag = (at, text) => { for (let i = 0; i < text.length; i++) view.setUint8(at + i, text.charCodeAt(i)); };
    tag(0, "RIFF"); view.setUint32(4, 36 + n * 2, true); tag(8, "WAVE"); tag(12, "fmt ");
    view.setUint32(16, 16, true); view.setUint16(20, 1, true); view.setUint16(22, 1, true);
    view.setUint32(24, rate, true); view.setUint32(28, rate * 2, true); view.setUint16(32, 2, true); view.setUint16(34, 16, true);
    tag(36, "data"); view.setUint32(40, n * 2, true);
    for (let i = 0; i < n; i++) {
      const x = Math.max(-1, Math.min(1, samples[i]));
      view.setInt16(44 + i * 2, x < 0 ? x * 0x8000 : x * 0x7fff, true);
    }
    return new Uint8Array(view.buffer);
  }

  // 아카이브 목록은 한꺼번에 띄우지 않고 ARCHIVE_PAGE 건씩 한 쪽으로 나눠 번호 줄로 넘깁니다. 앱 tamra_planner.dart 의 pageSlice 와 같습니다.
  const ARCHIVE_PAGE = 6;
  // list 의 page 쪽(1부터, 범위 밖이면 가까운 쪽)만 잘라 주고, 전체 쪽 수도 알려 줍니다.
  function pageSlice(list, page) {
    const pages = Math.max(1, Math.ceil(list.length / ARCHIVE_PAGE));
    const p = Math.min(pages, Math.max(1, page | 0));
    return { items: list.slice((p - 1) * ARCHIVE_PAGE, p * ARCHIVE_PAGE), page: p, pages };
  }
  // 번호 줄에 그릴 번호: 1 · 2 · 3 · 지금 쪽과 앞뒤 · 마지막 쪽. 건너뛴 자리는 null(…). 6쪽 이하면 모두 보여 줍니다.
  function pageNumbers(page, pages) {
    if (pages <= 6) return Array.from({ length: pages }, (_, i) => i + 1);
    const shown = [...new Set([1, 2, 3, page - 1, page, page + 1, pages])].filter((n) => n >= 1 && n <= pages).sort((x, y) => x - y);
    const out = [];
    shown.forEach((n, i) => { if (i > 0 && n - shown[i - 1] > 1) out.push(null); out.push(n); });
    return out;
  }

  root.TamraPlanner = {
    ARCHIVE_PAGE, pageSlice, pageNumbers,
    VOICE_RATE, VOICE_MAX_SECONDS, wavFromSamples,
    MAX_STOPS, ro, taxiLine, orderLine, snapshot, isSaved, toggleSaved, mapsUrl, relatedItems, stampRecord,
    apiLang, cleanNote, addNoteChip, oracleRequest, oraclePath, askedFor, noteCount, listRequest, dayMaps,
    PHOTO_MAX_SIDE, fitSize, menuDecodeRequest, menuErrorKey, scanCounts, chooseCandidate, rejectCandidates,
    AI_KEY_STORAGE, readUserKey, aiHeaders, aiErrorKey, waitSeconds, quotaView,
    factState, breweriesFor, filterArchive, filterBreweries, parseItemHash, itemShareUrl, archiveView, placeType, breweryMapUrl, telHref, tourRows, tourBookingUrl, tourMailto, COURSE_DAYS, todayKey, courseAvailable, toursOnDay, coursePath, autoNearRows,
    CONSENT_KEY, consentOk, consentRecord,
    dialectGroup, dialectGroups, filterDialect, travelCategories, filterTravel,
  };
})(typeof globalThis !== "undefined" ? globalThis : window);
