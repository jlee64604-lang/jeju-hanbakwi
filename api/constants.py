"""화면과 서버가 함께 쓰는 선택지.

내 주제로 바꿀 때 가장 먼저 고치는 파일입니다.
THEMES 를 바꾸면 transform.py 의 THEME_KEYWORDS 도 함께 맞춰 주세요.
"""

THEMES = ["바다", "오름", "숲", "폭포", "박물관", "체험", "카페", "시장", "역사", "아이와", "사진", "드라이브"]

AREAS = ["제주시", "서귀포시", "동부", "서부"]

CATEGORIES = ["관광지", "문화시설", "축제", "레포츠", "쇼핑", "음식점"]

# 편의 시설 분류. 여행지가 아니라 "여행 중에 찾는 곳"이라 따로 둡니다.
# 분류를 골랐을 때만 목록에 나오고, 홈 추천 · AI 일정의 후보에는 섞이지 않습니다(repo.list_spots).
PLACE_CATEGORIES = ["숙소", "게스트하우스", "병원", "약국", "편의점", "교통"]

# 추천 식당 분류. 편의 시설처럼 분류를 골랐을 때만 목록에 나오고, 상세 화면의 "근처 추천 식당"에 쓰입니다.
FOOD_CATEGORIES = ["한식", "해산물", "고기구이", "국수", "카페"]

# 여행지가 아닌 분류 모두. 분류를 고르지 않은 목록(홈 추천 · AI 일정 후보)에서는 이것들을 뺍니다.
SIDE_CATEGORIES = PLACE_CATEGORIES + FOOD_CATEGORIES

# 일정의 시간대
TIMES = ["오전", "점심", "오후", "저녁"]

# TAMRA JEJU 샘플의 분류와 코스 (GET /tamra/items 의 category · course). 순서는 화면에 보일 순서입니다.
TAMRA_CATEGORIES = ["myth", "spirit", "food", "place"]   # 신화 · 전통주 · 향토음식 · 장소
TAMRA_COURSES = ["seolmundae", "yeongdeung", "jacheongbi"]  # 설문대할망 · 영등할망 · 자청비
TAMRA_WEATHER = ["rain", "wind", "clear"]                  # 비 오는 날 · 바람 부는 날 · 맑은 날
TAMRA_GUIDE = ["transit", "delivery", "corkage"]            # 대중교통·택시 추천 · 현장 구매·택배 · 콜키지/매장 판매
