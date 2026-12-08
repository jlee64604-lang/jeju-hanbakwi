"""양조장 하루 코스 계산. 투어(또는 방문) 시각에서 거꾸로 짜서 앞뒤 장소를 붙인다.

순수 함수만 둔다(DB 를 부르지 않음). 숫자 칸이 비어 있는 장소는 빼고 그 이유를 돌려준다.
이동 시간은 직선 거리로 어림한 값이라 항상 '추정'이다.
"""

DAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
DAY_KO = {"mon": "월", "tue": "화", "wed": "수", "thu": "목", "fri": "금", "sat": "토", "sun": "일"}

ARRIVE_BUFFER = 10   # 투어 시작 전 도착해 두는 여유(분)
STAY_SPOT = 60       # 관광지에 머무는 시간
STAY_MEAL = 60       # 식사 시간
TAPROOM_FREE = 30    # 투어 뒤 탭룸 자유 시간(자료에 없어 가정)
VISIT_STAY = 90      # 투어 없이 들를 때 머무는 시간
KMH = 30             # 이동 속도 가정
EARLIEST = 9 * 60    # 이보다 이른 일정은 만들지 않음
DINNER_FROM = 17 * 60   # 저녁은 이 시각 이후에 시작할 때만 넣음
LUNCH_FROM, LUNCH_TO = 11 * 60, 15 * 60   # 점심은 이 시간대에 시작할 때만 넣음
DEFAULT_VISIT = "13:00"


def to_min(hhmm: str) -> int:
    h, m = hhmm.split(":")
    return int(h) * 60 + int(m)


def to_hhmm(minutes: int) -> str:
    return f"{minutes // 60:02d}:{minutes % 60:02d}"


def travel_min(km: float) -> int:
    """직선 거리로 어림한 이동 시간(분). 주차 · 길 찾기 10분을 더한다."""
    return round(km / KMH * 60) + 10


def _open_range(text: str | None) -> tuple[int, int] | None:
    if not text:
        return None
    a, b = text.split("-")
    return to_min(a), to_min(b)


def _fits(item: dict, day: str, start: int, end: int) -> str | None:
    """장소를 [start, end] 에 쓸 수 있으면 None, 안 되면 이유."""
    if day in item.get("closed_days", []):
        return f"{DAY_KO[day]}요일 휴무"
    rng = _open_range(item.get("open"))
    if rng is None:
        return "여는 시간 자료 없음"
    if start < rng[0] or end > rng[1]:
        return f"운영 시간({item['open']})에 맞지 않음"
    return None


def _pick(items: list[dict], day: str, start_of, omitted: list, used: set) -> tuple[dict, int] | None:
    """가까운 순으로 보며 시간이 맞는 첫 장소. start_of(travel) 이 시작 시각을 준다."""
    for it in sorted((i for i in items if i.get("km") is not None), key=lambda i: i["km"]):
        if it["name"] in used:
            continue
        t = travel_min(it["km"])
        s, e = start_of(t)
        why = _fits(it, day, s, e)
        if why is None and s < EARLIEST:
            why = "너무 이른 시간이라 시간이 부족함"
        if why:
            omitted.append({"name": it["name"], "reason": why})
            used.add(it["name"])
            continue
        used.add(it["name"])
        return it, t
    return None


def build(brewery: dict, day: str, tour_id: str | None = None, at: str | None = None) -> dict:
    notes = [f"이동은 직선 거리를 시속 {KMH}km 로 어림하고 10분을 더한 추정입니다. 실제 길과 다를 수 있어요."]
    omitted: list[dict] = []
    steps: list[dict] = []

    if day not in brewery.get("open_days", []):
        return _result(brewery, day, "visit", None, [], [{"name": brewery["name"], "reason": f"{DAY_KO[day]}요일 휴무"}], notes)

    tour = next((t for t in brewery.get("tours", []) if t["id"] == tour_id), None) if tour_id else None
    if tour and day not in tour.get("days", []):
        omitted.append({"name": tour["name"], "reason": f"{DAY_KO[day]}요일에는 없음"})
        tour = None
    start = None
    if tour:
        starts = tour.get("starts", [])
        start = to_min(at) if at and at in starts else (to_min(starts[0]) if starts else (to_min(at) if at else None))
    mode = "tour" if tour and start is not None else "visit"
    if tour and start is None:
        notes.append("이 투어는 시작 시각이 정해져 있지 않아 방문 시각(at)을 기준으로 짰습니다.")

    spots = brewery.get("nearby_spots", [])
    foods = brewery.get("nearby_food", [])
    spot_pool = [s for s in spots if s.get("slot") in ("before", "both")]
    lunch_pool = [f for f in foods if f.get("meal") in ("lunch", "both")]
    dinner_pool = [f for f in foods if f.get("meal") in ("dinner", "both")]
    for s in spots:
        if s.get("slot") is None:
            omitted.append({"name": s["name"], "reason": "투어 전후 구분 자료 없음"})
    for it in spot_pool + lunch_pool + dinner_pool:
        if it.get("km") is None:
            omitted.append({"name": it["name"], "reason": "거리 자료 없음"})

    if mode == "tour":
        arrive = start - ARRIVE_BUFFER
        if not tour.get("minutes"):
            notes.append("이 투어는 안내 시간 자료가 없어 40분으로 가정했습니다.")
        end_tour = start + (tour.get("minutes") or 40)
        used: set = set()
        meal = _pick(lunch_pool, day, lambda t: (arrive - t - STAY_MEAL, arrive - t), omitted, used) if LUNCH_FROM <= start <= LUNCH_TO + 120 else None
        if meal and not LUNCH_FROM <= arrive - meal[1] - STAY_MEAL <= LUNCH_TO:
            omitted.append({"name": meal[0]["name"], "reason": "점심 시간대(11~15시)가 아님"})
            meal = None
        lunch_start = arrive - meal[1] - STAY_MEAL if meal else arrive
        spot = _pick(spot_pool, day, lambda t: (lunch_start - t - STAY_SPOT, lunch_start - t), omitted, used)
        if spot:
            s0 = lunch_start - spot[1] - STAY_SPOT
            steps.append(_step("spot", s0, s0 + STAY_SPOT, spot[0], spot[1]))
        if meal:
            steps.append(_step("meal", lunch_start, lunch_start + STAY_MEAL, meal[0], meal[1]))
        steps.append({"kind": "tour", "start": to_hhmm(start), "end": to_hhmm(end_tour), "name": tour["name"], "note": "", "travel_min": None})
        free_end = end_tour + TAPROOM_FREE
        steps.append({"kind": "taproom", "start": to_hhmm(end_tour), "end": to_hhmm(free_end), "name": "탭룸 자유 시간", "note": "자료에 없어 30분으로 가정", "travel_min": None})
        dinner = _pick(dinner_pool, day, lambda t: (free_end + t, free_end + t + STAY_MEAL), omitted, used)
        if dinner and free_end + dinner[1] < DINNER_FROM:
            omitted.append({"name": dinner[0]["name"], "reason": "저녁 시간대(17시 이후)가 아님"})
            dinner = None
        if dinner:
            steps.append(_step("meal", free_end + dinner[1], free_end + dinner[1] + STAY_MEAL, dinner[0], dinner[1]))
    else:
        v = to_min(at or DEFAULT_VISIT)
        rng = _open_range(brewery.get("open"))
        if rng and (v < rng[0] or v + 30 > rng[1]):
            omitted.append({"name": brewery["name"], "reason": f"방문 시각이 운영 시간({brewery['open']})을 벗어남"})
            return _result(brewery, day, mode, tour_id, [], omitted, notes)
        if not at:
            notes.append(f"방문 시각을 정하지 않아 {DEFAULT_VISIT} 로 가정했습니다. at 로 바꿀 수 있어요.")
        used = set()
        meal = _pick(lunch_pool, day, lambda t: (v - t - STAY_MEAL, v - t), omitted, used)
        if meal and not LUNCH_FROM <= v - meal[1] - STAY_MEAL <= LUNCH_TO:
            omitted.append({"name": meal[0]["name"], "reason": "점심 시간대(11~15시)가 아님"})
            meal = None
        first = v - meal[1] - STAY_MEAL if meal else v      # 방문(또는 식사) 시작 시각
        spot = _pick(spot_pool, day, lambda t: (first - t - STAY_SPOT, first - t), omitted, used)
        if spot:
            s0 = first - spot[1] - STAY_SPOT
            steps.append(_step("spot", s0, s0 + STAY_SPOT, spot[0], spot[1]))
        if meal:
            steps.append(_step("meal", first, first + STAY_MEAL, meal[0], meal[1]))
        stay_end = min(v + VISIT_STAY, rng[1]) if rng else v + VISIT_STAY
        steps.append({"kind": "taproom", "start": to_hhmm(v), "end": to_hhmm(stay_end), "name": f"{brewery['name']} 방문", "note": "투어 시각이 정해져 있지 않아 방문 시각에 맞춤", "travel_min": None})
    return _result(brewery, day, mode, tour_id if mode == "tour" else None, steps, omitted, notes)


def _step(kind: str, s: int, e: int, item: dict, travel: int) -> dict:
    return {"kind": kind, "start": to_hhmm(s), "end": to_hhmm(e), "name": item["name"], "note": item.get("note", ""), "travel_min": travel}


def _result(brewery, day, mode, tour_id, steps, omitted, notes) -> dict:
    omitted = [o for i, o in enumerate(omitted) if o not in omitted[:i]]   # 같은 항목 중복 제거
    return {"brewery_id": brewery["id"], "day": day, "mode": mode, "tour_id": tour_id, "steps": steps, "omitted": omitted, "notes": notes}
