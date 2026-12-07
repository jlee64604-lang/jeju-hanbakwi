"""번역기(AI)의 근거 낱말이 DB 사전(관리자가 고친 것)을 따르는지 — 추가는 반영, 숨김·확인 전은 제외, 표가 없으면 파일."""

import json

import pytest

import main
from config import settings
from deps import get_dialect_translator
from services import tamra_dialect_ai
from tests.conftest import ALICE

SRC = [{"name": "시험 출처", "url": "https://example.com/x"}]


def word(id, w, **over):
    return {"id": id, "word": w, "category": "시험", "standard": f"{w}의 풀이", "explain": "설명", "en": f"{w}-en",
            "also": [], "sources": SRC, "verified": True, "note": "", "sort_no": 1, **over}


@pytest.fixture(autouse=True)
def ready(login, monkeypatch):
    login(ALICE)
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    yield
    main.app.dependency_overrides.pop(get_dialect_translator, None)


def use(fake):
    main.app.dependency_overrides[get_dialect_translator] = lambda: fake


def post(client):
    return client.post("/tamra/dialect/translate", json={"text": "시험"})


def reply(matched):
    return json.dumps({"standard": "a", "en": "b", "zh": "c", "jeju": "d", "matched": matched})


def test_관리자가_더한_낱말이_근거_목록과_matched_에_들어간다(client, repo):
    repo.add_dialect(word("d-new", "새낱말"))
    seen = {}
    use(lambda text, api_key=None: (seen.update(g=tamra_dialect_ai._glossary()) or reply(["d-new"])))
    assert post(client).json()["matched"] == ["d-new"]
    assert "d-new: 새낱말 — 새낱말의 풀이" in seen["g"]


def test_숨기거나_확인_전인_낱말은_근거에서_빠진다(client, repo):
    repo.add_dialect(word("d-hide", "숨은말", hidden=True))
    repo.add_dialect(word("d-draft", "초안말", verified=False))
    repo.add_dialect(word("d-ok", "보이는말"))
    seen = {}
    use(lambda text, api_key=None: (seen.update(g=tamra_dialect_ai._glossary()) or reply(["d-hide", "d-draft", "d-ok"])))
    assert post(client).json()["matched"] == ["d-ok"]
    assert "숨은말" not in seen["g"] and "초안말" not in seen["g"]


def test_표가_없으면_파일_사전을_근거로_쓴다(client, repo):
    repo.dialect_down = True
    first = tamra_dialect_ai.tamra_dialect.load()["items"][0]
    use(lambda text, api_key=None: reply([first["id"]]))
    assert post(client).json()["matched"] == [first["id"]]


def test_요청이_끝나면_근거가_원래대로_돌아온다(client, repo):
    repo.add_dialect(word("d-new", "새낱말"))
    use(lambda text, api_key=None: reply([]))
    post(client)
    assert "d-new" not in tamra_dialect_ai._glossary()
