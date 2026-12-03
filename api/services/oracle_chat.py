"""AI 신탁 플래너 STEP 4(자유 문장)의 계산 — AI 를 부르지 않는 부분만 모았습니다. (POST /tamra/oracle-chat)

흐름
  0) STEP 1~3 선택값으로 규칙 신탁(수호신 카드)을 먼저 만듭니다(services/tamra_oracle.RuleOracle).
  1) 문장 이해: Gemini 가 STEP 4 문장을 '조건 JSON'으로 바꿉니다(services/oracle_chat_ai.py).
     STEP 1~3 으로 알 수 있는 조건은 미리 채우고(prefill), 문장이 다르게 말하면 문장을 따릅니다(overrides 로 밝힘).
  2) 추천: Gemini 가 조건 + 타무라 데이터 안에서만 일정을 짭니다. 서버가 다시 검사합니다(clean_itinerary).

이 파일이 하는 일(화면 없이 tests/test_oracle_chat.py 로 확인):
- 조건 다듬기(clean_conditions) · 되묻기 / 기본값 / 주제 밖(decide) · 반영 요약(applied) · 충돌 안내(overrides)
- AI 일정 검사: 없는 id · 신화 · 겹침 버리기, 술 안 마심 → 전통주 빼기, 거동 제약 → 오르막 · 긴 도보 빼기,
  비 → 실외 장소 빼기, 날 수 · 하루 칸 수 맞추기
"""

import json
from functools import lru_cache
from pathlib import Path
from typing import Literal

MAX_DAYS = 3        # 신탁 일정은 최대 3일(services/tamra_oracle.MAX_DAYS 와 같음)
MAX_SLOTS = 4       # 하루 칸 수(services/tamra_oracle.MAX_SLOTS 와 같음)
QUESTION_LIMIT = 1  # 되묻는 횟수. 화면이 몇 번 되물었는지(asked) 함께 보냅니다(서버는 대화를 저장하지 않음)
SLOT_CATEGORIES = ("spirit", "food", "place")

COMPANIONS = ["혼자", "친구", "연인", "아이", "부모님"]
TRANSPORTS = ["car", "public", "taxi"]
DRINKING = ["yes", "light", "no"]
WEATHERS = ["rain", "wind", "clear"]
REGIONS = ["east", "south", "west", "city"]
PACES = ["core", "balanced"]

# STEP 1~3 → 조건. 풍경은 지역으로, 페이스는 그대로, 풍미는 관심사로 넘깁니다.
SCENE_REGION = {"east": "east", "halla": "south", "west": "west"}
PACE_VALUE = {"deep": "core", "balance": "balanced"}
FLAVOR_INTEREST = {"citrus": "감귤 · 과실향 술", "grain": "곡물 · 청주", "nutty": "고소한 증류주"}

# 오르막 · 긴 도보가 있는 곳(거동 제약이 있으면 뺍니다). 데이터에 칸이 없어 여기 표로 둡니다 — 늘면 한 줄씩 더하세요.
HARD_WALK = {
    "place-seongsan": "성산일출봉은 정상까지 오르막 계단이 길어요",
    "place-udo": "우도는 배를 타고 건너 섬 안을 오래 걸어요",
    "place-jusangjeolli": "주상절리대는 계단 산책로를 오르내려요",
}

DICT_FILE = Path(__file__).parent.parent / "data" / "menu-dictionary.json"


def _nullable(enum: list) -> dict:
    return {"type": ["string", "null"], "enum": [*enum, None]}


# 1단계 조건 JSON 의 모양(Gemini 에게 이 모양으로만 답하게 합니다)
CONDITION_SCHEMA = {
    "type": "object",
    "properties": {
        "companion": _nullable(COMPANIONS),
        "days": {"type": ["integer", "null"]},
        "transport": _nullable(TRANSPORTS),
        "drinking": _nullable(DRINKING),
        "weather": _nullable(WEATHERS),
        "region": _nullable(REGIONS),
        "pace": _nullable(PACES),
        "mobility_limits": {"type": ["string", "null"]},
        "interests": {"type": "array", "items": {"type": "string"}},
        "language": {"type": "string", "enum": ["ko", "zh-TW", "en"]},
        "missing_info": {"type": "array", "items": {"type": "string"}},
        "off_topic": {"type": "boolean"},
    },
    "required": ["companion", "days", "transport", "drinking", "weather", "region", "pace",
                 "mobility_limits", "interests", "language", "missing_info", "off_topic"],
}

# 2단계 추천 답의 모양
ITINERARY_SCHEMA = {
    "type": "object",
    "properties": {
        "message": {"type": "string"},
        "itinerary": {"type": "array", "items": {
            "type": "object",
            "properties": {
                "day": {"type": "integer"}, "time": {"type": "string"},
                "kind": {"type": "string", "enum": ["core", "light"]},
                "item_id": {"type": "string"}, "reason": {"type": "string"},
            },
            "required": ["day", "time", "item_id", "reason"],
        }},
    },
    "required": ["message", "itinerary"],
}

# 되묻는 질문(신탁 말투)과 빠른 답 버튼. 버튼 글자는 그대로 STEP 4 입력창에 덧붙습니다.
QUESTIONS = {
    "companion": {
        "ko": ("누구와 함께 가세요? 동행에 따라 신이 고르는 길이 달라집니다.", ["혼자", "친구", "연인", "부모님과", "아이와"]),
        "en": ("Who are you travelling with? The deity chooses a different path for each.",
               ["Solo", "With friends", "With my partner", "With my parents", "With kids"]),
        "zh": ("你和誰一起去？守護神會依同伴選擇不同的路。", ["一個人", "和朋友", "和戀人", "和父母", "帶小孩"]),
    },
    "days": {
        "ko": ("며칠 머무르세요? 날 수에 맞춰 신탁을 나누겠습니다.", ["당일", "1박 2일", "2박 3일"]),
        "en": ("How many days will you stay? I will divide the oracle by days.", ["Day trip", "2 days", "3 days"]),
        "zh": ("你會停留幾天？我會依天數分配神諭。", ["當天來回", "兩天一夜", "三天兩夜"]),
    },
}

REDIRECT = {
    "ko": "저는 제주 신화와 전통주 여행을 안내하는 신탁이에요. 코스는 STEP 1~3 으로 고른 결과로 보여 드릴게요.",
    "en": "I am the oracle of Jeju myths and traditional spirits. Here is the course from your STEP 1–3 choices.",
    "zh": "我是引導濟州神話與傳統酒之旅的神諭。以下是依 STEP 1~3 選擇排出的行程。",
}

NOT_FOUND = {
    "ko": "조건에 맞는 곳을 아카이브에서 찾지 못했어요. STEP 1~3 으로 고른 코스를 보여 드릴게요.",
    "en": "I couldn't find places in the archive that fit. Here is the course from your STEP 1–3 choices.",
    "zh": "在資料庫中找不到符合條件的地方。以下是依 STEP 1~3 選擇排出的行程。",
}

ASSUME = {
    "days": {"ko": "당일 여행", "en": "a day trip", "zh": "當天來回"},
    "transport": {"ko": "렌터카 없이 대중교통 · 택시", "en": "public transport or taxi (no car)", "zh": "不開車，搭大眾運輸或計程車"},
    "companion": {"ko": "누구나 다닐 수 있는 코스", "en": "a course anyone can enjoy", "zh": "人人都適合的行程"},
}

# "이렇게 반영했어요" 요약 줄에 쓰는 말
APPLIED = {
    "companion": {
        "ko": {"혼자": "혼자", "친구": "친구와", "연인": "연인과", "아이": "아이와", "부모님": "부모님과"},
        "en": {"혼자": "solo", "친구": "with friends", "연인": "with a partner", "아이": "with kids", "부모님": "with parents"},
        "zh": {"혼자": "一個人", "친구": "和朋友", "연인": "和戀人", "아이": "帶小孩", "부모님": "和父母"},
    },
    "transport": {
        "ko": {"car": "렌터카", "public": "대중교통", "taxi": "택시"},
        "en": {"car": "rental car", "public": "public transport", "taxi": "taxi"},
        "zh": {"car": "租車", "public": "大眾運輸", "taxi": "計程車"},
    },
    "drinking": {
        "ko": {"yes": "시음 즐김", "light": "술은 가볍게", "no": "술 없이"},
        "en": {"yes": "tastings", "light": "a glass or two", "no": "no alcohol"},
        "zh": {"yes": "享受品酒", "light": "淺嚐即止", "no": "不喝酒"},
    },
    "weather": {
        "ko": {"rain": "비 오는 날", "wind": "바람 부는 날", "clear": "맑은 날"},
        "en": {"rain": "rainy day", "wind": "windy day", "clear": "clear day"},
        "zh": {"rain": "下雨天", "wind": "颳風天", "clear": "晴天"},
    },
    "region": {
        "ko": {"east": "동부", "south": "서귀포 · 남부", "west": "서부", "city": "제주시"},
        "en": {"east": "east", "south": "Seogwipo · south", "west": "west", "city": "Jeju City"},
        "zh": {"east": "東部", "south": "西歸浦・南部", "west": "西部", "city": "濟州市"},
    },
    "days": {"ko": "{n}일", "en": "{n} day(s)", "zh": "{n} 天"},
    "mobility": {"ko": "걷기 편한 곳 위주", "en": "easy walking", "zh": "以好走的地方為主"},
}

# STEP 1~3 와 문장이 다를 때 밝히는 말
OVERRIDE = {
    "region": {"ko": "STEP 2 는 {old}였지만 문장대로 {new}(으)로 짰어요",
               "en": "STEP 2 said {old}, but I followed your words: {new}", "zh": "STEP 2 選了{old}，但依你的描述改為{new}"},
    "pace": {"ko": "STEP 3 는 {old}였지만 문장대로 {new}(으)로 짰어요",
             "en": "STEP 3 said {old}, but I followed your words: {new}", "zh": "STEP 3 選了{old}，但依你的描述改為{new}"},
}
PACE_NAME = {"ko": {"core": "양조장 · 미식 중심", "balanced": "신화 + 카페 균형"},
             "en": {"core": "brewery & food", "balanced": "myth & café balance"},
             "zh": {"core": "酒廠與美食", "balanced": "神話與咖啡平衡"}}

Action = Literal["question", "redirect", "plan"]


def lang_key(value: str | None, fallback: str = "ko") -> str:
    """AI · 화면이 쓰는 언어 표기를 서버 키(ko · zh · en)로. zh-TW · zh-Hant 등은 zh."""
    v = (value or "").lower()
    for key in ("zh", "en", "ko"):
        if v.startswith(key):
            return key
    return fallback


def prefill(picks: dict | None) -> dict:
    """STEP 1~3 선택값으로 미리 알 수 있는 조건. 고르지 않은 것은 넣지 않습니다."""
    picks = picks or {}
    known: dict = {}
    if picks.get("scene") in SCENE_REGION:
        known["region"] = SCENE_REGION[picks["scene"]]
    if picks.get("pace") in PACE_VALUE:
        known["pace"] = PACE_VALUE[picks["pace"]]
    if picks.get("flavor") in FLAVOR_INTEREST:
        known["interests"] = [FLAVOR_INTEREST[picks["flavor"]]]
    return known


def _pick(value, allowed: list):
    return value if value in allowed else None


def clean_conditions(raw: dict, known: dict, lang: str) -> dict:
    """AI 가 준 조건 → 허용된 값만. AI 가 비운 칸은 STEP 1~3 으로 알던 값(known)으로 채웁니다.
    days 는 1 ~ MAX_DAYS 로 묶습니다. language 가 이상하면 화면 언어(lang)."""
    raw = raw if isinstance(raw, dict) else {}
    days = raw.get("days")
    days = max(1, min(MAX_DAYS, days)) if isinstance(days, int) and not isinstance(days, bool) else None
    limits = raw.get("mobility_limits")
    limits = limits.strip()[:200] if isinstance(limits, str) and limits.strip() else None
    interests = [x.strip()[:40] for x in (raw.get("interests") or []) if isinstance(x, str) and x.strip()]
    for extra in known.get("interests", []):
        if extra not in interests:
            interests.append(extra)
    out = {
        "companion": _pick(raw.get("companion"), COMPANIONS),
        "days": days,
        "transport": _pick(raw.get("transport"), TRANSPORTS),
        "drinking": _pick(raw.get("drinking"), DRINKING),
        "weather": _pick(raw.get("weather"), WEATHERS),
        "region": _pick(raw.get("region"), REGIONS) or known.get("region"),
        "pace": _pick(raw.get("pace"), PACES) or known.get("pace"),
        "mobility_limits": limits,
        "interests": interests[:10],
        "language": lang_key(raw.get("language"), lang),
        "off_topic": raw.get("off_topic") is True,
    }
    out["missing_info"] = [k for k in ("companion", "days") if out[k] is None]
    return out


def overrides(cond: dict, known: dict, lang: str) -> list[str]:
    """문장이 STEP 2(풍경) · STEP 3(페이스)와 다르게 말해 문장을 따른 곳 → 안내 문장."""
    notes = []
    region_name = APPLIED["region"][lang]
    if known.get("region") and cond["region"] and cond["region"] != known["region"]:
        notes.append(OVERRIDE["region"][lang].format(old=region_name[known["region"]], new=region_name[cond["region"]]))
    if known.get("pace") and cond["pace"] and cond["pace"] != known["pace"]:
        notes.append(OVERRIDE["pace"][lang].format(old=PACE_NAME[lang][known["pace"]], new=PACE_NAME[lang][cond["pace"]]))
    return notes


def decide(cond: dict, asked: int) -> dict:
    """조건 → 다음 행동. question(되묻기) · redirect(주제 밖) · plan(코스 짜기, 필요하면 기본값과 가정).

    돌려주는 모양: {"action", "message", "quick_replies", "assumptions", "conditions"}
    """
    lang = cond["language"]
    if cond["off_topic"]:
        return {"action": "redirect", "message": REDIRECT[lang], "quick_replies": [], "assumptions": [], "conditions": cond}
    missing = cond["missing_info"]
    if missing and asked < QUESTION_LIMIT:
        text, replies = QUESTIONS[missing[0]][lang]   # 한 번에 하나만 묻습니다(동행 먼저)
        return {"action": "question", "message": text, "quick_replies": replies, "assumptions": [], "conditions": cond}
    filled = dict(cond)
    assumptions = []
    if filled["days"] is None:
        filled["days"] = 1
        assumptions.append(ASSUME["days"][lang])
    if filled["transport"] is None:
        filled["transport"] = "public"
        assumptions.append(ASSUME["transport"][lang])
    if filled["companion"] is None:
        assumptions.append(ASSUME["companion"][lang])
    filled["missing_info"] = []
    return {"action": "plan", "message": "", "quick_replies": [], "assumptions": assumptions, "conditions": filled}


def applied(cond: dict, known: dict | None = None) -> list[str]:
    """"이렇게 반영했어요" 요약 — 예: 부모님과 · 대중교통 · 비 오는 날 · 2일.
    지역은 STEP 2 와 같으면 문장에서 온 것이 아니므로 넣지 않습니다."""
    lang = cond["language"]
    parts = []
    for key in ("companion", "transport", "drinking", "weather", "region"):
        if key == "region" and cond.get(key) == (known or {}).get("region"):
            continue
        if cond.get(key):
            parts.append(APPLIED[key][lang][cond[key]])
    if cond.get("mobility_limits"):
        parts.append(APPLIED["mobility"][lang])
    if cond.get("days"):
        parts.append(APPLIED["days"][lang].format(n=cond["days"]))
    return parts


@lru_cache(maxsize=1)
def pairings() -> dict[str, str]:
    """메뉴 사전의 페어링: 아카이브 음식 id → 어울리는 전통주 아카이브 id."""
    data = json.loads(DICT_FILE.read_text(encoding="utf-8"))
    return {item["tamra_id"]: item["pairing"] for item in data["items"] if item.get("tamra_id") and item.get("pairing")}


def allowed(item: dict, cond: dict) -> bool:
    """서버가 지키는 규칙 — 조건에 맞지 않는 항목은 AI 가 골라도 뺍니다."""
    if item["category"] not in SLOT_CATEGORIES:
        return False   # 신화는 칸에 넣지 않습니다(신탁 글에만)
    if cond.get("drinking") == "no" and item["category"] == "spirit":
        return False
    if cond.get("mobility_limits") and item["id"] in HARD_WALK:
        return False
    if cond.get("weather") == "rain" and item["category"] == "place" and "rain" not in item["weather"]:
        return False   # 비 오는 날은 실내 · 비에 어울리는 곳만
    return True


def clean_itinerary(raw: list, pool: dict[str, dict], cond: dict) -> list[list[dict]]:
    """AI 일정 → 검사를 통과한 칸만 날짜별로. 없는 id · 겹침 · 규칙 위반 · 날 수 · 하루 칸 수 초과는 버립니다."""
    n_days = cond.get("days") or 1
    days: list[list[dict]] = [[] for _ in range(n_days)]
    seen = set()
    for stop in raw if isinstance(raw, list) else []:
        if not isinstance(stop, dict):
            continue
        item = pool.get(str(stop.get("item_id")))
        day = stop.get("day")
        if not item or item["id"] in seen or not allowed(item, cond):
            continue
        if not isinstance(day, int) or not 1 <= day <= n_days or len(days[day - 1]) >= MAX_SLOTS:
            continue
        if (cond.get("drinking") == "light" and item["category"] == "spirit"
                and any(pool[s["item_id"]]["category"] == "spirit" for s in days[day - 1])):
            continue   # "한두 잔만"이면 전통주는 하루 하나까지
        seen.add(item["id"])
        days[day - 1].append({"item_id": item["id"], "time": stop.get("time"), "reason": stop.get("reason")})
    return [d for d in days if d]


def decorate(plan: dict, cond: dict, pool: dict[str, dict]) -> dict:
    """finish() 로 만든 일정에 화면용 표시를 더합니다.
    음식 칸 → 메뉴 사전의 페어링 전통주(pairing), 렌터카 운전자 → 전통주는 시음 대신 구매 · 택배(buy_only)."""
    pair = pairings()
    driver = cond.get("transport") == "car"
    names = {item["id"] for item in plan["items"]}
    for day in plan["days"]:
        for slot in day["slots"]:
            slot["pairing"] = pair.get(slot["item_id"]) if cond.get("drinking") != "no" else None
            slot["buy_only"] = driver and pool[slot["item_id"]]["category"] == "spirit"
            if slot["pairing"] and slot["pairing"] not in names and slot["pairing"] in pool:
                plan["items"].append(pool[slot["pairing"]])   # 화면이 페어링 술 이름을 알 수 있게
                names.add(slot["pairing"])
        if driver:
            day["tasting"] = False   # 운전자는 시음하지 않으므로 '시음 날'이 아닙니다
    return plan
