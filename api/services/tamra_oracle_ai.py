"""AI 신탁 플래너의 AI 방식. → mode "ai"

/agent/plan 의 AI 와 달리 도구를 쥐여 주지 않습니다. 후보가 TAMRA 항목 20건뿐이라
목록을 통째로 주고 "이 안에서만 조합하라"고 한 번 묻는 편이 빠르고 쌉니다.
AI 의 답은 그대로 믿지 않습니다. 목록에 없는 id · 겹치는 id · 신화(칸에 넣지 않음)는 버리고,
칸 종류(Core/Light) · 시음 날 · 논알코올 대안은 services/tamra_oracle.finish() 가 다시 정합니다.
"""

import json

from config import settings
from constants import TAMRA_COURSES
from schemas import TamraOracleRequest
from services.plan_ai import AI_TIMEOUT_MS, add_tokens, extract_json
from services.tamra_oracle import (
    FLAVOR_COURSE,
    MAX_SLOTS,
    SLOT_CATEGORIES,
    MAX_DAYS,
    answer_course,
    candidates,
    days_in_note,
    finish,
    rainy_note,
    trip_days,
)

LANG_NAME = {"ko": "한국어 존댓말", "en": "English", "zh": "繁體中文"}

# 퀴즈 답을 AI 가 알아듣게 풀어 쓴 말
ANSWER_TEXT = {
    "citrus": "상큼한 감귤 · 과실향 술", "grain": "구수하고 깔끔한 곡물 · 청주", "nutty": "고소하고 드라이한 증류주",
    "east": "동부 바다와 바람(구좌 · 김녕 · 성산)", "halla": "한라산 자락과 중산간(서귀포 · 표선 · 성읍)",
    "west": "서부 해안과 오름(애월 · 한림)",
    "deep": "양조장 · 로컬 미식 위주(Core)", "balance": "신화 투어 + 카페 · 사진(Core × Light 균형)",
}

SYSTEM_PROMPT = f"""너는 제주의 신(설문대할망 · 영등할망 · 자청비)의 목소리로 여행을 점지하는 'TAMRA 신탁 플래너'다.
규칙:
- 반드시 아래 '후보' 목록의 id 만 쓴다. 목록에 없는 가게 · 장소 · 술을 지어내지 않는다.
- 하루 칸은 {MAX_SLOTS}개 이하. 전통주(spirit) · 음식(food) · 장소(place)만 칸에 넣고, 신화(myth)는 신탁 글에만 녹인다.
- 같은 id 를 두 번 넣지 않는다. 같은 날은 같은 코스(course)끼리 묶으면 좋다.
- 자유 입력의 조건(동행 · 날씨 · 술 양 · 기간 등)을 반영한다. 비 오는 날이면 weather 에 rain 이 있는 항목을 먼저 고른다.
  "술은 한두 잔만"이면 전통주를 하루 하나 이하로. 술을 과하게 권하지 않는다.
- 술 시음이 있는 날은 운전하지 않고 버스 · 택시로 이동하는 것을 전제로 쓴다. 운전을 권하는 말은 쓰지 않는다.
- course 는 {", ".join(TAMRA_COURSES)} 중 이 여행을 이끌 신의 코스 하나.
- oracle 은 신탁 말투로 2~3문장. 예: "영등할망이 당신을 동쪽 바람길로 이끕니다…"
- time 은 "HH:MM". reason 은 한 문장.
- 마지막 답은 설명 없이 아래 JSON 하나만 출력한다.
{{"course": "yeongdeung", "oracle": "신탁 글", "days": [{{"day": 1, "slots": [{{"time": "11:00", "item_id": "후보 id", "reason": "고른 이유"}}]}}]}}"""


def brief(item: dict, lang: str) -> dict:
    """AI 에게는 항목의 핵심만 줍니다. (글자 수 = 비용)"""
    return {
        "id": item["id"],
        "category": item["category"],
        "course": item["course"],
        "name": item["name"]["ko"] if lang == "ko" else f'{item["name"]["ko"]} / {item["name"].get(lang) or ""}',
        "summary": item["summary"]["ko"],
        "weather": item["weather"],
        "guide": item["guide"],
    }


def build_prompt(request: TamraOracleRequest, pool: dict[str, dict]) -> str:
    lines = []
    if request.item_ids:
        lines.append("요청: 여행자가 ☆ 로 담은 항목만으로 동선을 짜 주세요. 후보는 모두 담은 항목이니 가능한 한 다 쓰세요.")
    else:
        lines.append(f"풍미: {ANSWER_TEXT[request.flavor]} / 풍경: {ANSWER_TEXT[request.scene]} / 속도: {ANSWER_TEXT[request.pace]}")
        lines.append(f"(풍경이 가리키는 코스: {answer_course(request, pool)}, 풍미가 가리키는 코스: {FLAVOR_COURSE[request.flavor]})")
    lines.append(f"자유 입력: {request.note or '없음'}")
    if request.item_ids and days_in_note(request.note) is None:
        period = f"말하지 않음 — 담은 수에 맞춰 1~{MAX_DAYS}일"
    else:
        period = f"{trip_days(request.note)}일"
    lines.append(f"기간: {period}" + (" (비 오는 날)" if rainy_note(request.note) else ""))
    lines.append(f"글을 쓸 언어: {LANG_NAME[request.lang]} (oracle · reason 모두)")
    lines.append("후보:")
    lines.append(json.dumps([brief(item, request.lang) for item in pool.values()], ensure_ascii=False))
    return "\n".join(lines)


def ask_gemini_oracle(prompt: str) -> tuple[str, dict]:
    """Gemini 에게 한 번 묻고 (글, 사용량)을 돌려줍니다. 서버 설정의 키를 씁니다."""
    from google import genai
    from google.genai import types

    client = genai.Client(api_key=settings.gemini_api_key, http_options=types.HttpOptions(timeout=AI_TIMEOUT_MS))
    config = types.GenerateContentConfig(
        system_instruction=SYSTEM_PROMPT,
        response_mime_type="application/json",
        temperature=0.7,   # 신탁 글이 매번 똑같지 않게 조금 높입니다
        thinking_config=types.ThinkingConfig(thinking_level="low"),
    )
    used = {"ai_calls": 0, "tokens_in": 0, "tokens_out": 0, "tokens_total": 0}
    try:
        response = client.models.generate_content(model=settings.gemini_model, contents=prompt, config=config)
        add_tokens(used, response.usage_metadata)
        return response.text or "", used
    except Exception as error:
        error.usage = used
        raise


def pick_from_ai(data: dict, pool: dict[str, dict], n_days: int) -> list[list[dict]]:
    """AI 가 준 days → 검사를 통과한 칸만. 목록 밖 · 겹침 · 신화 · 하루 칸 초과는 버립니다."""
    seen, days = set(), []
    for raw_day in (data.get("days") or [])[:n_days]:
        today = []
        for raw in raw_day.get("slots") or []:
            item = pool.get(str(raw.get("item_id")))
            if not item or item["id"] in seen or item["category"] not in SLOT_CATEGORIES or len(today) >= MAX_SLOTS:
                continue
            seen.add(item["id"])
            today.append({"item_id": item["id"], "time": raw.get("time"), "reason": raw.get("reason")})
        days.append(today)
    return days


class AiOracle:
    """AI 로 짜는 방식. ask 는 "AI 에게 묻는 함수"(기본 ask_gemini_oracle, 테스트에서는 가짜)."""

    name = "ai"

    def __init__(self, repo, ask=ask_gemini_oracle):
        self.repo = repo
        self.ask = ask
        self.last_usage: dict | None = None

    def plan(self, request: TamraOracleRequest) -> dict:
        pool = candidates(request, self.repo)
        self.last_usage = None
        try:
            answer = self.ask(build_prompt(request, pool))
        except Exception as error:
            self.last_usage = getattr(error, "usage", None)
            raise
        text, self.last_usage = answer if isinstance(answer, tuple) else (answer, None)
        data = extract_json(text)
        n_days = (days_in_note(request.note) or MAX_DAYS) if request.item_ids else trip_days(request.note)
        course = data.get("course") if data.get("course") in TAMRA_COURSES else answer_course(request, pool)
        oracle = str(data.get("oracle") or "").strip()
        if not oracle:
            raise ValueError("AI 답에 신탁 글이 없습니다.")
        return finish("ai", course, oracle, pick_from_ai(data, pool, n_days), pool, request)
