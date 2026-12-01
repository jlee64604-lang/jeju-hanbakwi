"""TAMRA JEJU 샘플 데이터 20건을 만듭니다 → api/data/tamra_samples.json (DB 에 넣는 것은 api/tools/sync_tamra.py)

왜 이 도구가 있나:
- 제주 전통주·양조장·향토음식 공공데이터는 아직 없어서(2026-12 공공데이터포털 검색), 샘플을 손으로 적었습니다.
- 신화 이름은 공공데이터 「제주특별자치도_제주신화전설_삽화_정보」의 신화 목록에서 골랐습니다.
- 사진은 위키미디어 커먼즈의 퍼블릭 도메인 · CC0 파일만 씁니다. 실제 판매 상품의 상표가 보이는 사진은 쓰지 않습니다(다른 술로 오해).
  라이선스는 이 도구가 커먼즈 API 로 다시 읽어서 확인하고, 아니면 멈춥니다(사진 파일은 내려받지 않고 주소만 적습니다).

실행: python3 tools/build_tamra_samples.py
"""

import json
import subprocess
import sys
import urllib.parse
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "api" / "data" / "tamra_samples.json"
FREE = ("public domain", "cc0")
MYTH_SOURCE = {
    "type": "public-data",
    "name": "제주특별자치도_제주신화전설_삽화_정보",
    "url": "https://www.data.go.kr/data/15051457/fileData.do",
    "used": "신화 이름 목록 (설명 글은 샘플)",
}
SAMPLE_SOURCE = {"type": "sample", "name": "학습용 샘플 (공공데이터 없음)"}

# (id, 분류, 코스, 커먼즈 파일, 사진이 보여 주는 것, 이름{ko,en,zh}, 요약{ko,en,zh}, 위치 또는 None)
ITEMS = [
    # ── 신화 6 (이름: 공공데이터) ──
    ("myth-seolmundae", "myth", "seolmundae", "File:Seolmundaehalmang.jpg", "설문대할망 조형물",
     {"ko": "설문대할망", "en": "Seolmundae Halmang", "zh": "Seolmundae Halmang（創世女神）"},
     {"ko": "치마로 흙을 날라 한라산과 오름을 빚었다는 거인 창조 여신.",
      "en": "The giant creator goddess said to have carried soil in her skirt to shape Hallasan and the oreum.",
      "zh": "傳說用裙子搬運泥土，堆出漢拏山與寄生火山的巨人創世女神。"}, None),
    ("myth-yeongdeung", "myth", "yeongdeung", "File:Statue of Haenyeo.jpg", "해녀 동상",
     {"ko": "영등할망", "en": "Yeongdeung Halmang", "zh": "Yeongdeung Halmang（風之女神）"},
     {"ko": "음력 2월 바람을 타고 와 해녀와 어부에게 바다의 풍요를 주고 떠나는 바람의 여신.",
      "en": "The wind goddess who arrives in the second lunar month, blessing haenyeo divers and fishers with the sea’s bounty.",
      "zh": "農曆二月乘風而來，賜給海女與漁夫海洋豐收後離去的風之女神。"}, None),
    ("myth-jacheongbi", "myth", "jacheongbi", "File:Buckwheat fields in Minamiaso.jpg", "메밀밭 (일본 미나미아소, 메밀 이미지용)",
     {"ko": "자청비", "en": "Jacheongbi", "zh": "Jacheongbi（農耕女神）"},
     {"ko": "하늘에서 오곡과 메밀 씨앗을 가져왔다는 농경의 여신.",
      "en": "The goddess of farming who brought the five grains and buckwheat seeds down from heaven.",
      "zh": "從天上帶回五穀與蕎麥種子的農耕女神。"}, None),
    ("myth-samseonghyeol", "myth", "seolmundae", "File:Samseonghyeol 01.JPG", "삼성혈",
     {"ko": "삼성혈 신화", "en": "Samseonghyeol myth", "zh": "三姓穴神話"},
     {"ko": "땅속 세 구멍에서 솟아난 고·양·부 세 신인이 탐라를 열었다는 건국 신화.",
      "en": "The founding myth of Tamna: three demigods, Go, Yang and Bu, rose from three holes in the ground.",
      "zh": "高、梁、夫三位神人從地底三個洞穴湧出、開創耽羅的建國神話。"},
     {"lat": 33.5048, "lng": 126.5296}),
    ("myth-sanbangdeok", "myth", "jacheongbi", "File:Sanbangsan Mountain 01.jpg", "산방산",
     {"ko": "산방덕이", "en": "Sanbangdeogi", "zh": "Sanbangdeogi（山房窟女神）"},
     {"ko": "산방산 굴에서 태어나 인간 세상의 슬픔을 겪고 굴로 돌아갔다는 여신. 굴에서 떨어지는 물이 그 눈물이라고 전해집니다.",
      "en": "A goddess born in the cave of Sanbangsan who returned there after human sorrow; the water dripping in the cave is said to be her tears.",
      "zh": "誕生於山房山洞窟、歷經人間悲傷後回到洞中的女神，據說洞中滴落的水是她的眼淚。"},
     {"lat": 33.2366, "lng": 126.3112}),
    ("myth-baengnokdam", "myth", "seolmundae", "File:Hallasan 2.jpg", "한라산",
     {"ko": "백록담", "en": "Baengnokdam", "zh": "白鹿潭"},
     {"ko": "흰 사슴이 내려와 물을 마셨다는 전설이 깃든 한라산 꼭대기 화구호.",
      "en": "The crater lake atop Hallasan, named for the legend of white deer that came down to drink.",
      "zh": "傳說白鹿下山飲水的漢拏山頂火口湖。"},
     {"lat": 33.3617, "lng": 126.5292}),

    # ── 전통주 4 (샘플) ──
    ("spirit-omegi", "spirit", "seolmundae", "File:Brewing makgeolli.jpg", "양조장에 늘어선 술 항아리 (양조 이미지용)",
     {"ko": "오메기술", "en": "Omegi-sul", "zh": "Omegi 酒"},
     {"ko": "제주 차좁쌀로 빚은 맑은 약주. 구수한 곡물 향과 묵직한 끝맛 (샘플 설명).",
      "en": "A clear rice-wine style yakju brewed from Jeju glutinous millet — nutty grain aroma, weighty finish (sample).",
      "zh": "以濟州糯小米釀造的清澈藥酒，穀物香氣醇厚、尾韻厚實（範例說明）。"}, None),
    ("spirit-gosori", "spirit", "seolmundae", "File:Onggi, Jeonju, South Korea.jpg", "옹기 항아리 (전주, 술 항아리 이미지용)",
     {"ko": "고소리술", "en": "Gosori-sul", "zh": "Gosori 燒酒"},
     {"ko": "오메기술을 소줏고리(고소리)로 내린 제주식 증류주. 깔끔하고 강한 여운 (샘플 설명).",
      "en": "Jeju-style distilled spirit made by running Omegi-sul through a gosori still — clean and bold (sample).",
      "zh": "以蒸餾器（gosori）蒸餾 Omegi 酒而成的濟州式蒸餾酒，清爽而強勁（範例說明）。"}, None),
    ("spirit-tangerine-wine", "spirit", "yeongdeung", "File:Citrus unshiu × C. sinensis's tree.JPG", "감귤 나무",
     {"ko": "제주 감귤 와인", "en": "Jeju tangerine wine", "zh": "濟州柑橘酒"},
     {"ko": "해풍 맞은 감귤로 빚은 과실주. 산뜻한 산미와 시트러스 향 (샘플 설명).",
      "en": "Fruit wine from sea-breeze tangerines — bright acidity and citrus aroma (sample).",
      "zh": "以吹拂海風的柑橘釀成的果酒，酸度清爽、柑橘香明亮（範例說明）。"}, None),
    ("spirit-barley-makgeolli", "spirit", "jacheongbi", "File:Makgeolli 4.jpg", "사발에 담긴 막걸리",
     {"ko": "보리 막걸리", "en": "Barley makgeolli", "zh": "大麥馬格利"},
     {"ko": "제주 보리로 빚은 막걸리. 은은한 단맛과 고소함 (샘플 설명).",
      "en": "Makgeolli brewed with Jeju barley — gentle sweetness and nuttiness (sample).",
      "zh": "以濟州大麥釀造的馬格利，微甜而香醇（範例說明）。"}, None),

    # ── 향토 음식 4 (샘플) ──
    ("food-heukdwaeji", "food", "jacheongbi", "File:Korean BBQ.jpg", "한국식 고기구이",
     {"ko": "흑돼지 구이", "en": "Grilled black pork", "zh": "烤黑豬肉"},
     {"ko": "제주 흑돼지를 숯불에 굽는 대표 향토 음식. 메밀 증류주와 잘 어울립니다 (샘플 설명).",
      "en": "Jeju black pork grilled over charcoal; pairs well with a buckwheat spirit (sample).",
      "zh": "以炭火燒烤濟州黑豬的代表料理，適合搭配蕎麥蒸餾酒（範例說明）。"}, None),
    ("food-seongge-miyeokguk", "food", "yeongdeung", "File:Ama divers(Jeju-do).JPG", "제주 해녀 옛 사진",
     {"ko": "성게미역국", "en": "Sea urchin & seaweed soup", "zh": "海膽海帶湯"},
     {"ko": "해녀가 건진 성게알과 미역으로 끓인 맑은 국. 감귤 발효주와 페어링 (샘플 설명).",
      "en": "Clear soup of sea-urchin roe and seaweed gathered by haenyeo; pair with tangerine wine (sample).",
      "zh": "以海女採集的海膽卵與海帶煮成的清湯，搭配柑橘發酵酒（範例說明）。"}, None),
    ("food-bingtteok", "food", "jacheongbi", "File:Buckwheat-Saddle-Mountains-Washington.JPG", "메밀 (메밀 이미지용)",
     {"ko": "빙떡", "en": "Bing-tteok", "zh": "蕎麥蘿蔔捲餅"},
     {"ko": "얇은 메밀 전병에 무채를 말아 낸 제주 향토 음식 (샘플 설명).",
      "en": "Thin buckwheat crepe rolled around shredded radish (sample).",
      "zh": "薄蕎麥煎餅捲入蘿蔔絲的濟州鄉土料理（範例說明）。"}, None),
    ("food-momguk", "food", "seolmundae", "File:Yongduam in jeju.jpg", "제주 바다 (모자반이 자라는 바다 이미지용)",
     {"ko": "몸국", "en": "Mom-guk", "zh": "馬尾藻豬肉湯"},
     {"ko": "돼지 육수에 바다 해조류 모자반(몸)을 넣어 끓인 잔칫날 음식 (샘플 설명).",
      "en": "Feast-day pork broth simmered with mojaban gulfweed, ‘mom’ in Jeju dialect (sample).",
      "zh": "在豬骨湯中加入海藻馬尾藻燉煮的宴席料理（範例說明）。"}, None),

    # ── 코스 장소 6 (샘플, 위치는 대략) ──
    ("place-seongsan", "place", "yeongdeung", "File:Seongsan Ilchulbong 01.jpg", "성산일출봉",
     {"ko": "성산일출봉", "en": "Seongsan Ilchulbong", "zh": "城山日出峰"},
     {"ko": "바다 위로 솟은 분화구. 동부 바람 코스의 아침 출발점 (샘플 설명).",
      "en": "A crater rising from the sea — morning start of the east-coast wind course (sample).",
      "zh": "從海上隆起的火山口，東部風之路線的清晨起點（範例說明）。"},
     {"lat": 33.4581, "lng": 126.9426}),
    ("place-udo", "place", "yeongdeung", "File:Udo Island 01.JPG", "우도",
     {"ko": "우도", "en": "Udo Island", "zh": "牛島"},
     {"ko": "성산항에서 배로 가는 작은 섬. 땅콩 디저트로 라이트 스톱 (샘플 설명).",
      "en": "A small island by ferry from Seongsan — a Light stop for peanut desserts (sample).",
      "zh": "從城山港搭船可達的小島，以花生甜點作為輕量休息站（範例說明）。"},
     {"lat": 33.5065, "lng": 126.9531}),
    ("place-yongduam", "place", "seolmundae", "File:Yongduam 01.JPG", "용두암",
     {"ko": "용두암", "en": "Yongduam Rock", "zh": "龍頭岩"},
     {"ko": "용의 머리를 닮은 해안 바위. 제주시 쪽 산책 코스 (샘플 설명).",
      "en": "A coastal rock shaped like a dragon’s head — a walk near Jeju City (sample).",
      "zh": "形似龍頭的海岸岩石，濟州市附近的散步路線（範例說明）。"},
     {"lat": 33.5163, "lng": 126.5120}),
    ("place-cheonjiyeon", "place", "seolmundae", "File:Cheonjiyeon Waterfall.JPG", "천지연폭포",
     {"ko": "천지연폭포", "en": "Cheonjiyeon Falls", "zh": "天地淵瀑布"},
     {"ko": "서귀포 도심 가까운 폭포. 저녁 산책 리프레시 (샘플 설명).",
      "en": "A waterfall near downtown Seogwipo — an evening refresh walk (sample).",
      "zh": "靠近西歸浦市區的瀑布，傍晚散步充電（範例說明）。"},
     {"lat": 33.2447, "lng": 126.5594}),
    ("place-jusangjeolli", "place", "jacheongbi", "File:Daepo Jusangjeolli Cliff 01.jpg", "대포 주상절리",
     {"ko": "대포 주상절리", "en": "Daepo Jusangjeolli Cliff", "zh": "大浦柱狀節理"},
     {"ko": "용암이 식으며 만든 육각 돌기둥 해안 (샘플 설명).",
      "en": "Hexagonal basalt columns formed as lava cooled (sample).",
      "zh": "熔岩冷卻形成的六角形石柱海岸（範例說明）。"},
     {"lat": 33.2378, "lng": 126.4253}),
    ("place-stone-park", "place", "seolmundae", "File:Dol Hareubang in Jeju Stone Park 01.jpg", "제주돌문화공원의 돌하르방",
     {"ko": "제주돌문화공원", "en": "Jeju Stone Park", "zh": "濟州石文化公園"},
     {"ko": "설문대할망 이야기를 주제로 한 돌 문화 공원 (샘플 설명).",
      "en": "A stone-culture park themed on the Seolmundae Halmang story (sample).",
      "zh": "以設門臺奶奶故事為主題的石文化公園（範例說明）。"},
     {"lat": 33.4446, "lng": 126.6619}),
]


def commons_info(titles):
    """커먼즈 API 로 파일 정보(주소 · 라이선스 · 작가)를 읽습니다. 이 컴퓨터의 파이썬은 인증서 설정이 없어 curl 로 읽습니다."""
    params = {"action": "query", "format": "json", "titles": "|".join(titles), "prop": "imageinfo",
              "iiprop": "url|extmetadata", "iiurlwidth": "1200"}
    url = "https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(params)
    raw = subprocess.run(["curl", "-s", "-A", "tamra-sample-builder/0.1 (learning project)", url],
                         capture_output=True, text=True, timeout=60).stdout
    data = json.loads(raw)
    norm = {n["from"]: n["to"] for n in data["query"].get("normalized", [])}
    pages = {p["title"]: p for p in data["query"]["pages"].values()}
    return {t: pages.get(norm.get(t, t)) for t in titles}


# 항목마다 (어울리는 날씨, 음주 여행 안내, 함께 보기 id). 모두 샘플 값입니다.
#   날씨: rain(실내 양조장 · 따뜻한 국) · wind(영등할망 · 해안) · clear(오름 · 바다 전망)
#   안내: transit(시음이 핵심이라 운전 대신 대중교통 · 택시) · delivery(운전자는 병으로 사서 택배) · corkage(식당에 가져가거나 매장에서 판매)
TAGS = {
    "myth-seolmundae": (["clear"], [], ["spirit-omegi", "food-momguk", "place-yongduam"]),
    "myth-yeongdeung": (["wind"], [], ["spirit-tangerine-wine", "food-seongge-miyeokguk", "place-seongsan"]),
    "myth-jacheongbi": (["clear"], [], ["spirit-barley-makgeolli", "food-bingtteok", "place-jusangjeolli"]),
    "myth-samseonghyeol": (["clear"], [], ["myth-seolmundae", "place-stone-park"]),
    "myth-sanbangdeok": (["clear"], [], ["place-jusangjeolli", "myth-jacheongbi"]),
    "myth-baengnokdam": (["clear"], [], ["myth-seolmundae", "spirit-omegi"]),
    "spirit-omegi": (["rain"], ["transit", "delivery", "corkage"], ["food-momguk", "spirit-gosori", "myth-seolmundae"]),
    "spirit-gosori": (["rain"], ["transit", "delivery"], ["food-heukdwaeji", "spirit-omegi"]),
    "spirit-tangerine-wine": (["rain", "wind"], ["transit", "delivery", "corkage"], ["food-seongge-miyeokguk", "myth-yeongdeung"]),
    "spirit-barley-makgeolli": (["rain"], ["transit", "corkage"], ["food-bingtteok", "food-heukdwaeji", "myth-jacheongbi"]),
    "food-heukdwaeji": (["rain"], ["corkage"], ["spirit-gosori", "spirit-barley-makgeolli"]),
    "food-seongge-miyeokguk": (["rain", "wind"], ["corkage"], ["spirit-tangerine-wine", "myth-yeongdeung"]),
    "food-bingtteok": (["rain"], ["corkage"], ["spirit-barley-makgeolli", "myth-jacheongbi"]),
    "food-momguk": (["rain", "wind"], ["corkage"], ["spirit-omegi", "myth-seolmundae"]),
    "place-seongsan": (["clear"], [], ["myth-yeongdeung", "food-seongge-miyeokguk"]),
    "place-udo": (["clear"], [], ["myth-yeongdeung", "spirit-tangerine-wine"]),
    "place-yongduam": (["wind"], [], ["myth-seolmundae", "food-momguk"]),
    "place-cheonjiyeon": (["rain"], [], ["myth-seolmundae"]),
    "place-jusangjeolli": (["wind"], [], ["myth-jacheongbi", "myth-sanbangdeok"]),
    "place-stone-park": (["rain"], [], ["myth-seolmundae", "myth-samseonghyeol"]),
}


def tags_of(item_id):
    """TAGS 를 응답과 같은 이름(weather · guide · related)으로. 없는 항목이면 빈 목록."""
    weather, guide, related = TAGS.get(item_id, ([], [], []))
    return {"weather": weather, "guide": guide, "related": related}


def plain(html):
    import re
    return re.sub(r"<[^>]+>", "", html or "").strip()


def main():
    infos = commons_info([it[3] for it in ITEMS])
    out = []
    for item_id, category, course, title, shows, name, summary, location in ITEMS:
        page = infos.get(title)
        if not page or "imageinfo" not in page:
            sys.exit(f"사진을 찾지 못함: {title}")
        info = page["imageinfo"][0]
        meta = info.get("extmetadata", {})
        license_name = meta.get("LicenseShortName", {}).get("value", "")
        if not license_name.lower().startswith(FREE):
            sys.exit(f"자유 이용 사진이 아님({license_name}): {title}")
        out.append({
            "id": item_id,
            "category": category,
            "course": course,
            "name": name,
            "summary": summary,
            "location": location,
            "image": {
                "url": info.get("thumburl") or info["url"],
                "shows": shows,
                "license": license_name,
                "author": plain(meta.get("Artist", {}).get("value"))[:80] or "알 수 없음",
                "source_url": info["descriptionurl"],
            },
            "source": MYTH_SOURCE if category == "myth" else SAMPLE_SOURCE,
            **tags_of(item_id),
        })
    doc = {
        "notice": "학습용 샘플 데이터입니다. 신화 이름만 공공데이터에서 가져왔고, 설명 · 술 · 음식 · 장소 설명은 직접 쓴 예시입니다.",
        "image_policy": "위키미디어 커먼즈의 퍼블릭 도메인 · CC0 사진만 사용 (저작권 표시 의무 없음, 출처는 예의로 적음)",
        "count": len(out),
        "items": out,
    }
    OUT.write_text(json.dumps(doc, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{len(out)}건 → {OUT}")


if __name__ == "__main__":
    main()
