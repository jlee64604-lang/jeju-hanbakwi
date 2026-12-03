"""메뉴판에서 읽은 메뉴 한 줄을 메뉴 사전(data/menu-dictionary.json)과 비교해 3가지 결과로 나눕니다.

  matched  (성공)      유사도 ≥ MATCH_HIGH               → 메뉴 카드를 바로 보여 줌
  confirm  (확인 필요) MATCH_LOW ≤ 유사도 < MATCH_HIGH   → "혹시 ○○인가요?" 후보 최대 MAX_CANDIDATES 개
  unknown  (실패)      유사도 < MATCH_LOW                → "아직 타무라 사전에 없는 메뉴예요" + 원문

DB · AI · 네트워크를 부르지 않는 순수한 계산이라 화면 없이 테스트합니다(tests/test_menu_match.py).
"""

import json
import re
from difflib import SequenceMatcher
from functools import lru_cache
from pathlib import Path

# ── 기준값: 여기 세 줄만 바꾸면 결과가 나뉘는 선이 바뀝니다 ──
MATCH_HIGH = 0.85     # 이 이상이면 성공(메뉴 카드 바로 표시)
MATCH_LOW = 0.55      # 이 이상 ~ MATCH_HIGH 미만이면 확인 필요(후보 버튼), 미만이면 실패
MAX_CANDIDATES = 3    # 확인 필요일 때 보여 줄 후보 수

DICT_FILE = Path(__file__).parent.parent / "data" / "menu-dictionary.json"


@lru_cache(maxsize=1)
def load_dictionary() -> tuple[dict, ...]:
    """메뉴 사전(30개). 서버가 켜진 뒤 한 번만 읽습니다."""
    return tuple(json.loads(DICT_FILE.read_text(encoding="utf-8"))["items"])


def normalize(text: str) -> str:
    """비교용 글자: 괄호와 괄호 안 글자("(중)" · "[특]")를 빼고, 한글 · 영문 · 숫자만 남깁니다(띄어쓰기 · 기호 제거)."""
    text = re.sub(r"\([^)]*\)|\[[^\]]*\]|（[^）]*）", "", text or "")
    return re.sub(r"[^0-9A-Za-z가-힣]", "", text).lower()


def similarity(a: str, b: str) -> float:
    """두 글자(normalize 한 것)의 유사도 0 ~ 1.
    같으면 1, 한쪽이 다른 쪽을 품으면 0.6 + 0.4 × 짧은 쪽/긴 쪽(예: 제주흑돼지구이세트 ⊃ 흑돼지구이), 그 밖에는 글자 순서 유사도."""
    if not a or not b:
        return 0.0
    if a == b:
        return 1.0
    short, long = sorted((a, b), key=len)
    if short in long:
        return 0.6 + 0.4 * len(short) / len(long)
    return SequenceMatcher(None, a, b).ratio()


def score_menu(text: str, entry: dict) -> float:
    """읽은 글자와 사전 메뉴 하나의 유사도. 이름과 별칭 중 가장 높은 값."""
    target = normalize(text)
    names = [entry["name"]["ko"], *(alias["text"] for alias in entry["aliases"])]
    return max(similarity(target, normalize(name)) for name in names)


def public_entry(entry: dict) -> dict:
    """사전 메뉴 → 응답에 넣을 모양(별칭은 빼고 카드에 필요한 것만)."""
    return {key: entry[key] for key in ("id", "group", "name", "summary", "tamra_id")}


def match_line(text: str, dictionary=None, as_guess: bool = False) -> dict:
    """메뉴 한 줄 → {status, score, menu, candidates}.
    as_guess=True(음식 사진의 추측)면 확신이 높아도 성공 대신 확인 필요로 보냅니다(추측이라 사용자가 고르게)."""
    entries = dictionary if dictionary is not None else load_dictionary()
    scored = sorted(((score_menu(text, e), e) for e in entries), key=lambda pair: pair[0], reverse=True)
    best_score, best = scored[0] if scored else (0.0, None)
    if best is not None and best_score >= MATCH_HIGH and not as_guess:
        return {"status": "matched", "score": round(best_score, 2), "menu": public_entry(best), "candidates": []}
    candidates = [public_entry(e) for s, e in scored if s >= MATCH_LOW][:MAX_CANDIDATES]
    if candidates:
        return {"status": "confirm", "score": round(best_score, 2), "menu": None, "candidates": candidates}
    return {"status": "unknown", "score": round(best_score, 2), "menu": None, "candidates": []}
