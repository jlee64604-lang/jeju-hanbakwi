"""관리자가 덮어쓴 양조장 하루 코스 숫자 칸을 JSON 원본 위에 얹는다.

덮어쓰는 것은 코스 숫자 칸뿐이다(운영 요일 · 시간, 투어 요일 · 시각, 근처 장소의 거리 · 시간 · 휴무).
소개 · 투어 설명 · 출처 같은 글은 파일 그대로다. 표가 없거나 읽기가 실패하면 원본 값을 쓴다(서버가 죽지 않게).
"""

NEAR_KEYS = ("km", "open", "closed_days", "slot", "meal")
TOUR_KEYS = ("days", "starts", "minutes")


def overrides(repo) -> dict[str, dict]:
    """양조장 id → 덮어쓴 값. 표가 아직 없거나 읽기가 실패하면 빈 값."""
    try:
        return {r["brewery_id"]: r["course"] for r in repo.list_brewery_course()}
    except Exception:
        return {}


def apply(brewery: dict, course: dict | None) -> dict:
    """원본 양조장 한 곳에 덮어쓴 값을 얹은 새 사전(원본은 건드리지 않음)."""
    if not course:
        return brewery
    out = {**brewery}
    if course.get("open_days") is not None:
        out["open_days"] = course["open_days"]
    if "open" in course:
        out["open"] = course["open"]
    tours = course.get("tours", {})
    out["tours"] = [{**t, **{k: tours[t["id"]][k] for k in TOUR_KEYS if k in tours[t["id"]]}} if t["id"] in tours else t
                    for t in brewery.get("tours", [])]
    near = course.get("nearby", {})
    for key in ("nearby_spots", "nearby_food"):
        out[key] = [{**n, **{k: near[n["name"]][k] for k in NEAR_KEYS if k in near[n["name"]]}} if n["name"] in near else n
                    for n in brewery.get(key, [])]
    return out


def apply_all(data: dict, repo) -> dict:
    """tamra_breweries.load() 결과 전체에 덮어쓴 값을 얹는다."""
    found = overrides(repo)
    if not found:
        return data
    return {**data, "breweries": [apply(b, found.get(b["id"])) for b in data["breweries"]]}


def view(brewery: dict) -> dict:
    """한 곳의 코스 숫자 칸만 뽑은 것(관리자 화면이 보여 주고 고치는 모양)."""
    near = {n["name"]: {k: n.get(k, [] if k == "closed_days" else None) for k in NEAR_KEYS}
            for key in ("nearby_spots", "nearby_food") for n in brewery.get(key, [])}
    tours = {t["id"]: {"days": t.get("days", []), "starts": t.get("starts", []), "minutes": t.get("minutes")}
             for t in brewery.get("tours", [])}
    return {"open_days": brewery.get("open_days", []), "open": brewery.get("open"), "tours": tours, "nearby": near}


def unknown_keys(brewery: dict, course: dict) -> list[str]:
    """덮어쓰려는 값 중 이 양조장에 없는 투어 id · 장소 이름. 있으면 저장을 거절한다."""
    tour_ids = {t["id"] for t in brewery.get("tours", [])}
    names = {n["name"] for key in ("nearby_spots", "nearby_food") for n in brewery.get(key, [])}
    return [f"투어 {k}" for k in course.get("tours", {}) if k not in tour_ids] + \
           [f"장소 {k}" for k in course.get("nearby", {}) if k not in names]
