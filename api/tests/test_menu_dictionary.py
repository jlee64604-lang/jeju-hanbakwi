"""메뉴 사전(api/data/menu-dictionary.json) 검사 — 메뉴판 읽기의 3가지 결과(성공 · 확인 필요 · 실패)를 가르는 기준 데이터."""

import json
import re
from pathlib import Path

DICT_FILE = Path(__file__).parent.parent / "data" / "menu-dictionary.json"
TAMRA_FILE = Path(__file__).parent.parent / "data" / "tamra_samples.json"
DECODER_DISHES = {"몸국", "돔베고기", "성게미역국", "빙떡"}  # 화면 메뉴 디코더 카드 4종


def load():
    return json.loads(DICT_FILE.read_text(encoding="utf-8"))


def key(text: str) -> str:
    """비교용 글자: 띄어쓰기 · 괄호를 뺌. (같은 메뉴가 두 번 들어가지 않았는지 볼 때 씀)"""
    return re.sub(r"[\s()\[\]{}]", "", text)


def test_메뉴는_30개이고_id가_겹치지_않는다():
    doc = load()
    assert doc["count"] == len(doc["items"]) == 30
    ids = [i["id"] for i in doc["items"]]
    assert len(set(ids)) == 30


def test_모든_메뉴에_세_언어_이름과_설명_별칭이_있다():
    doc = load()
    for item in doc["items"]:
        for field in ("name", "summary"):
            assert all(item[field][lang].strip() for lang in ("ko", "en", "zh")), (item["id"], field)
        assert item["aliases"], item["id"]  # 별칭은 꼭 하나 이상
        assert item["group"] in doc["groups"], item["id"]
        for alias in item["aliases"]:
            assert alias["text"].strip() and alias["source"] in doc["alias_sources"], item["id"]


def test_이름과_별칭이_다른_메뉴와_겹치지_않는다():
    seen: dict[str, str] = {}
    for item in load()["items"]:
        for text in [item["name"]["ko"], *(a["text"] for a in item["aliases"])]:
            k = key(text)
            assert k not in seen or seen[k] == item["id"], f"{text} 이(가) {seen.get(k)} 와 {item['id']} 에 함께 있음"
            seen[k] = item["id"]


def test_디코더_카드_4종이_들어_있다():
    decoder = {i["name"]["ko"] for i in load()["items"] if i["group"] == "decoder"}
    assert decoder == DECODER_DISHES


def test_사용자가_정한_별칭():
    by_name = {i["name"]["ko"]: i for i in load()["items"]}
    def aliases(name):
        return {a["text"]: a["source"] for a in by_name[name]["aliases"]}
    assert aliases("고기국수")["궤기국수"] == "user"
    assert aliases("성게미역국")["구살국"] == "user"
    assert aliases("성게미역국")["성게국"] == "user"


def test_tamra_항목_연결은_있는_id만():
    tamra_ids = {i["id"] for i in json.loads(TAMRA_FILE.read_text(encoding="utf-8"))["items"]}
    for item in load()["items"]:
        if item["tamra_id"]:
            assert item["tamra_id"] in tamra_ids, item["id"]
