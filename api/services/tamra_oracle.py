"""AI 신탁 플래너(POST /tamra/oracle)의 입구 · 공통 규칙 · 규칙 방식.

일정을 짜는 방식은 두 가지이고, 앞의 것이 실패하면 다음으로 넘어갑니다. (services/planner.py 와 같은 전략 패턴)

  1) AI 방식   services/tamra_oracle_ai.py  후보 목록을 주고 그 안에서 조합하게 함 → mode "ai"
  2) 규칙 방식 이 파일의 RuleOracle          코스 · 분류 순서대로 채움            → mode "rule"

어느 방식이든 마지막에 finish() 를 거칩니다. 안전 규칙(시음 날 표시 · 논알코올 대안)은 AI 에 맡기지 않고
여기서 항상 붙입니다. 술이 중심인 서비스라 이 부분만큼은 AI 가 빠뜨려도 빠지면 안 되기 때문입니다.
"""

import logging
import re

from constants import TAMRA_COURSES
from schemas import TamraOracleRequest
from services import tamra

log = logging.getLogger("tamra_oracle")

# 퀴즈 답 → 코스. (웹 TAMRA 화면의 COURSES 와 같은 짝)
SCENE_COURSE = {"halla": "seolmundae", "east": "yeongdeung", "west": "jacheongbi"}
FLAVOR_COURSE = {"grain": "seolmundae", "citrus": "yeongdeung", "nutty": "jacheongbi"}

CORE = ("spirit", "food")          # 신화 · 미식 칸
SLOT_CATEGORIES = ("spirit", "food", "place")   # 신화는 위치가 없어 칸에 넣지 않고 신탁 글에만 씁니다
TIMES = ["11:00", "12:30", "14:30", "16:00"]   # 하루 4칸까지. 전통주 → 음식 → 장소 순으로 이 시간에 놓습니다
MAX_SLOTS = len(TIMES)
MAX_DAYS = 3

# 운전자를 위한 논알코올 대안(샘플 글). 일정에 전통주가 들어가면 그 술마다 하나씩 붙입니다.
SOBER = {
    "spirit-omegi": {
        "ko": "오메기떡과 따뜻한 보리차 — 같은 차좁쌀의 구수함을 술 없이 즐겨요.",
        "en": "Omegi rice cake with warm barley tea — the same nutty millet, no alcohol.",
        "zh": "Omegi 年糕配熱大麥茶 — 同樣的小米香氣，不含酒精。",
    },
    "spirit-gosori": {
        "ko": "향만 맡아 보는 노징(nosing)과 탄산수 — 증류주의 향은 즐기고 마시지는 않아요.",
        "en": "Nosing only, with sparkling water — enjoy the aroma without drinking.",
        "zh": "只聞香（nosing）配氣泡水 — 品味香氣而不飲用。",
    },
    "spirit-tangerine-wine": {
        "ko": "감귤 착즙 주스 · 감귤 에이드 — 같은 감귤의 산뜻함을 그대로.",
        "en": "Fresh-pressed tangerine juice or tangerine ade — the same bright citrus.",
        "zh": "現榨柑橘汁或柑橘氣泡飲 — 同樣清爽的柑橘香。",
    },
    "spirit-barley-makgeolli": {
        "ko": "보리 미숫가루 라떼 · 식혜 — 보리의 고소함과 은은한 단맛.",
        "en": "Roasted barley latte or sikhye (sweet rice drink) — nutty barley, gentle sweetness.",
        "zh": "大麥麩炒粉拿鐵或食醯（甜米釀）— 大麥香與淡淡甜味。",
    },
}
SOBER_DEFAULT = {
    "ko": "시음 대신 향만 맡고, 감귤 주스나 차를 곁들이세요.",
    "en": "Skip the tasting — enjoy the aroma and pair it with tangerine juice or tea.",
    "zh": "以聞香代替品飲，搭配柑橘汁或茶。",
}

# 규칙 방식의 신탁 글. {deity} 자리에 그 코스 신화의 이름이 들어갑니다.
ORACLE_TEXT = {
    "seolmundae": {
        "ko": "{deity}{i_ga} 당신을 한라산 자락의 돌길로 이끕니다. 그녀가 빚은 오름 아래에서 땅이 키운 곡식의 술을 맛보세요.",
        "en": "{deity} leads you along the stone paths of Hallasan’s foothills. Taste the grain spirits of the earth beneath the oreum she shaped.",
        "zh": "{deity}引領你走上漢拏山麓的石路。在她親手堆成的山丘下，品嚐大地孕育的穀物之酒。",
    },
    "yeongdeung": {
        "ko": "{deity}{i_ga} 당신을 동쪽 바람길로 이끕니다. 바람이 지나는 바다 마을에서 감귤 향 잔을 기울이세요.",
        "en": "{deity} leads you along the eastern wind road. Raise a citrus-scented glass in the seaside villages where the wind passes.",
        "zh": "{deity}引領你走上東方的風之路。在風吹過的海邊村落，舉起帶著柑橘香的酒杯。",
    },
    "jacheongbi": {
        "ko": "{deity}{i_ga} 당신을 서쪽 들녘의 곡식길로 이끕니다. 그녀가 하늘에서 가져온 메밀과 보리의 맛을 따라가세요.",
        "en": "{deity} leads you along the grain fields of the west. Follow the taste of the buckwheat and barley she brought down from the heavens.",
        "zh": "{deity}引領你走上西方田野的五穀之路。追隨她從天上帶來的蕎麥與大麥的滋味。",
    },
}


# ---------- 요청 읽기 ----------
class NothingToPlan(ValueError):
    """후보 중 일정 칸에 넣을 항목(전통주 · 음식 · 장소)이 하나도 없음. 규칙 방식도 짤 수 없어 422 로 알려 줍니다."""


def days_in_note(note: str) -> int | None:
    """자유 입력에서 며칠짜리인지 읽습니다. "2박 3일" → 3, "2일" → 2, 말하지 않았으면 None. 최대 3."""
    nights = re.search(r"(\d)\s*박", note)
    days = re.search(r"(\d)\s*(일|days?|天)", note, re.IGNORECASE)
    if days:
        n = int(days.group(1))
    elif nights:
        n = int(nights.group(1)) + 1
    else:
        return None
    return max(1, min(MAX_DAYS, n))


def trip_days(note: str) -> int:
    """며칠짜리 일정인지. 말하지 않았으면 1일."""
    return days_in_note(note) or 1


def rainy_note(note: str) -> bool:
    """자유 입력에 비 이야기가 있는지. (비 오는 날 어울리는 항목을 먼저 고르려고)"""
    return bool(re.search(r"비\s*(오|와|내)|우천|rain|雨", note, re.IGNORECASE))


def i_ga(word: str) -> str:
    """받침이 있으면 '이', 없으면 '가'. (영등할망이 · 자청비가)"""
    last = word[-1:] if word else ""
    if "가" <= last <= "힣":
        return "이" if (ord(last) - ord("가")) % 28 else "가"
    return "이(가)"


def name_of(item: dict, lang: str) -> str:
    return item["name"].get(lang) or item["name"]["ko"]


# ---------- 모든 방식이 함께 쓰는 마무리 ----------
def kind_of(item: dict) -> str:
    """칸의 종류는 AI 말을 믿지 않고 분류로 정합니다."""
    return "core" if item["category"] in CORE else "light"


def finish(mode: str, course: str, oracle: str, days: list[list[dict]], pool: dict[str, dict], request: TamraOracleRequest) -> dict:
    """하루씩 고른 칸들(days) → 응답 모양. 안전 규칙(시음 날 · 논알코올 대안)을 여기서 항상 붙입니다.

    days 의 칸은 {"item_id", "time"(없으면 순서대로), "reason"} 입니다. pool 에 없는 id 는 이미 걸러져 와야 합니다.
    """
    lang = request.lang
    out_days, used = [], []
    for raw_slots in days:
        slots = []
        for index, raw in enumerate(raw_slots[:MAX_SLOTS]):
            item = pool[raw["item_id"]]
            time = raw.get("time") if re.fullmatch(r"\d{2}:\d{2}", str(raw.get("time") or "")) else TIMES[index]
            reason = str(raw.get("reason") or "")[:200] or tamra_summary(item, lang)
            slots.append({"time": time, "kind": kind_of(item), "item_id": item["id"], "title": name_of(item, lang), "reason": reason})
            used.append(item["id"])
        if slots:
            slots.sort(key=lambda s: s["time"])
            tasting = any(pool[s["item_id"]]["category"] == "spirit" for s in slots)
            out_days.append({"day": len(out_days) + 1, "tasting": tasting, "slots": slots})
    if not out_days:
        raise NothingToPlan("일정에 넣을 수 있는 항목(전통주 · 음식 · 장소)이 없습니다.")
    sober = [
        {"item_id": item_id, "text": SOBER.get(item_id, SOBER_DEFAULT)[lang]}
        for item_id in used
        if pool[item_id]["category"] == "spirit"
    ]
    asked = request.item_ids or []
    skipped = [item_id for item_id in dict.fromkeys(asked) if item_id not in used]
    return {
        "mode": mode,
        "course": course,
        "oracle": oracle[:600],
        "days": out_days,
        "sober": sober,
        "items": [pool[item_id] for item_id in used],
        "skipped": skipped,
    }


def tamra_summary(item: dict, lang: str) -> str:
    return item["summary"].get(lang) or item["summary"]["ko"]


def candidates(request: TamraOracleRequest, repo) -> dict[str, dict]:
    """후보 = DB 의 TAMRA 항목. 담은 항목으로 짜는 경우에는 그 항목들만. (id → 항목, 주고받는 모양)"""
    items = [tamra.from_row(row) for row in repo.list_tamra_items()]
    if request.item_ids:
        wanted = set(request.item_ids)
        items = [item for item in items if item["id"] in wanted]
    return {item["id"]: item for item in items}


def answer_course(request: TamraOracleRequest, pool: dict[str, dict]) -> str:
    """이 여행을 이끌 수호신의 코스. 퀴즈를 했으면 풍경으로, 담은 항목으로 짜면 가장 많이 담긴 코스로."""
    if request.scene:
        return SCENE_COURSE[request.scene]
    counts: dict[str, int] = {}
    for item in pool.values():
        counts[item["course"]] = counts.get(item["course"], 0) + 1
    return max(counts, key=lambda c: counts[c]) if counts else "seolmundae"


# ---------- 규칙 방식 ----------
class RuleOracle:
    """AI 없이 짜는 방식. 바깥 서비스를 부르지 않아 항상 답을 줍니다. (마지막 보루)

    퀴즈: 고른 코스 → 풍미가 가리킨 코스 → 나머지 순으로, 하루에 전통주 · 음식 · 장소를 하나씩.
    담은 항목: 담은 것만, 전통주 · 음식 · 장소 순으로 하루 4칸까지 채웁니다.
    """

    name = "rule"

    def __init__(self, repo):
        self.repo = repo
        self.last_usage: dict | None = None

    def plan(self, request: TamraOracleRequest) -> dict:
        pool = candidates(request, self.repo)
        course = answer_course(request, pool)
        days = self.pick_days(request, pool, course)
        return finish("rule", course, self.oracle_text(course, request.lang), days, pool, request)

    def pick_days(self, request: TamraOracleRequest, pool: dict[str, dict], course: str) -> list[list[dict]]:
        rainy = rainy_note(request.note)
        order = [course]
        if request.flavor and FLAVOR_COURSE[request.flavor] != course:
            order.append(FLAVOR_COURSE[request.flavor])
        order += [c for c in TAMRA_COURSES if c not in order]

        def rank(item: dict) -> tuple:
            # 코스가 앞선 것 → (비 오는 날이면) 비 오는 날 어울리는 것 → 원래 순서
            return (order.index(item["course"]), 0 if (rainy and "rain" in item["weather"]) else 1)

        left = sorted((i for i in pool.values() if i["category"] in SLOT_CATEGORIES), key=rank)
        n_days = trip_days(request.note)
        if request.item_ids:
            # 담은 항목은 하루 3곳 정도로 묶습니다. 말한 기간(없으면 최대 3일)보다 길게 늘리지 않고,
            # 담은 것이 적으면 날을 줄입니다(3곳을 "2박 3일"로 하루 한 곳씩 흩지 않게).
            wanted = days_in_note(request.note) or MAX_DAYS
            n_days = max(1, min(wanted, -(-len(left) // 3)))
            per_day = -(-len(left) // n_days)
            chunks = [left[i * per_day:(i + 1) * per_day] for i in range(n_days)]
            return [[{"item_id": item["id"]} for item in sorted(chunk[:MAX_SLOTS], key=category_order)] for chunk in chunks]
        days = []
        for _ in range(n_days):
            today = []
            for category in SLOT_CATEGORIES:
                found = next((item for item in left if item["category"] == category), None)
                if found:
                    left.remove(found)
                    today.append({"item_id": found["id"]})
            days.append(today)
        return days

    def oracle_text(self, course: str, lang: str) -> str:
        myth = self.repo.get_tamra_item(f"myth-{course}")
        deity = name_of(tamra.from_row(myth), lang) if myth else course
        return ORACLE_TEXT[course][lang].format(deity=deity, i_ga=i_ga(deity))


def category_order(item: dict) -> int:
    return SLOT_CATEGORIES.index(item["category"])


# ---------- 입구 ----------
def choose_oracles(repo, ask_ai=None, has_key: bool = False) -> list:
    """지금 쓸 수 있는 방식을 시도할 순서대로. 서버에 AI 키가 있으면 AI → 규칙, 없으면 규칙만."""
    from services.tamra_oracle_ai import AiOracle  # 순환 import 를 피하려고 안에서 부릅니다

    oracles: list = []
    if has_key and ask_ai is not None:
        oracles.append(AiOracle(repo, ask_ai))
    oracles.append(RuleOracle(repo))
    return oracles


def make_oracle(request: TamraOracleRequest, repo, ask_ai=None, has_key: bool = False, key_source: str = "server") -> dict:
    """앞 방식부터 시도하고 처음 성공한 결과를 돌려줍니다. 결과의 usage 는 사용량 기록용(응답에는 싣지 않음)."""
    oracles = choose_oracles(repo, ask_ai, has_key)
    tried = []
    for oracle in oracles[:-1]:
        tried.append(oracle)
        try:
            result = oracle.plan(request)
            result["usage"] = usage_of(tried, key_source)
            return result
        except Exception as error:  # 키 · 한도 · 시간 초과 · 이상한 답 — 무엇이든 규칙으로 넘깁니다
            log.warning("%s 방식 실패, 규칙으로 넘어갑니다: %s", oracle.name, error)
    result = oracles[-1].plan(request)
    result["usage"] = usage_of(tried, key_source if tried else "none")
    return result


def usage_of(tried: list, key_source: str) -> dict:
    names = ("ai_calls", "tokens_in", "tokens_out", "tokens_total")
    total = {name: sum(int((o.last_usage or {}).get(name, 0)) for o in tried) for name in names}
    return {"key_source": key_source, **total}


def record_usage(repo, result: dict, duration_ms: int, user_id: str | None = None) -> None:
    """이번 요청의 사용량을 ai_usage 표에 한 줄 적습니다(/agent/plan 과 같은 표). 적지 못해도 결과는 그대로 돌려줍니다.

    요청 글(note) · 키는 적지 않습니다. 로그인한 사람의 id 와 어떤 키로 불렀는지(user · server · none)만 적습니다.
    """
    used = result.pop("usage")   # 응답에는 싣지 않습니다
    row = {"user_id": user_id, "mode": result["mode"], "days": len(result["days"]), "duration_ms": duration_ms, **used}
    try:
        repo.add_ai_usage(row)
    except Exception as error:
        log.warning("AI 사용량 기록 실패(신탁은 그대로 돌려줍니다): %s", error)
