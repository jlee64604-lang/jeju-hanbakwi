"""메뉴 한 줄 → 3가지 결과(성공 · 확인 필요 · 실패). 진짜 메뉴 사전으로 확인합니다."""

import pytest

from services import menu_match as m


def ids(result):
    return [c["id"] for c in result["candidates"]]


# ---------- 성공 ----------
@pytest.mark.parametrize("text, menu_id", [
    ("몸국", "momguk"),                 # 사전 이름 그대로
    ("궤기국수", "gogi-guksu"),          # 사용자가 정한 별칭
    ("구살국", "seongge-miyeokguk"),     # 사용자가 정한 별칭
    ("돔베고기 (중)", "dombe-gogi"),     # 괄호 안 글자는 뺌
    ("은 갈치 조림", "galchi-jorim"),    # 띄어쓰기 · 별칭
    ("제주 고기국수", "gogi-guksu"),     # 별칭(제주고기국수)과 같음
])
def test_성공은_메뉴_카드를_준다(text, menu_id):
    result = m.match_line(text)
    assert result["status"] == "matched" and result["menu"]["id"] == menu_id
    assert result["score"] >= m.MATCH_HIGH and result["candidates"] == []
    assert set(result["menu"]) == {"id", "group", "name", "summary", "tamra_id"}  # 별칭은 응답에 넣지 않음


# ---------- 확인 필요 ----------
def test_중간_유사도는_후보를_높은_순으로():
    result = m.match_line("전복밥")
    assert result["status"] == "confirm" and result["menu"] is None
    assert ids(result) == ["jeonbok-juk", "jeonbok-gui"]  # 0.67 · 0.57 (전복뚝배기 0.5 는 빠짐)
    assert m.MATCH_LOW <= result["score"] < m.MATCH_HIGH


def test_사전_이름을_품은_긴_이름은_확인_필요():
    """세트 · 정식처럼 다른 말이 붙으면 0.6 + 0.4 × 5/9 ≈ 0.82 → 바로 단정하지 않고 사용자에게 묻습니다."""
    result = m.match_line("제주흑돼지구이세트")
    assert result["status"] == "confirm" and ids(result)[0] == "heukdwaeji-gui"


def test_후보는_최대_세_개(monkeypatch):
    monkeypatch.setattr(m, "MATCH_LOW", 0.1)  # 기준을 낮추면 후보가 많아지지만 3개까지만
    result = m.match_line("갈치정식")
    assert result["status"] == "confirm" and len(result["candidates"]) == m.MAX_CANDIDATES == 3


def test_음식_사진의_추측은_확신이_높아도_확인_필요():
    result = m.match_line("고기국수", as_guess=True)
    assert result["status"] == "confirm" and ids(result)[0] == "gogi-guksu"


# ---------- 실패 ----------
@pytest.mark.parametrize("text", ["한라산 짜장면", "아메리카노", "", "   ", "(세트)"])
def test_사전에_없으면_실패(text):
    result = m.match_line(text)
    assert result["status"] == "unknown" and result["menu"] is None and result["candidates"] == []


# ---------- 기준값은 상수로 조절 ----------
def test_기준값을_바꾸면_결과가_바뀐다(monkeypatch):
    assert m.match_line("전복밥")["status"] == "confirm"
    monkeypatch.setattr(m, "MATCH_HIGH", 0.6)
    assert m.match_line("전복밥")["status"] == "matched"
    monkeypatch.setattr(m, "MATCH_HIGH", 0.95)
    monkeypatch.setattr(m, "MATCH_LOW", 0.9)
    assert m.match_line("전복밥")["status"] == "unknown"


# ---------- 계산 ----------
def test_글자_다듬기와_유사도():
    assert m.normalize("돔베고기 (중) / 25,000") == "돔베고기25000"
    assert m.normalize("[특] 전복 죽") == "전복죽"
    assert m.similarity("고기국수", "고기국수") == 1.0
    assert m.similarity("흑돼지구이", "제주흑돼지구이세트") == pytest.approx(0.6 + 0.4 * 5 / 9)
    assert m.similarity("", "몸국") == 0.0


def test_빈_사전이면_실패():
    assert m.match_line("몸국", dictionary=[])["status"] == "unknown"
