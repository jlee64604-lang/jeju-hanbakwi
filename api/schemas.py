"""주고받는 자료의 모양. docs/api.md 와 같아야 합니다."""

import datetime as dt  # 필드 이름 date 와 겹치지 않게 dt 로 부릅니다
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator


class Spot(BaseModel):
    id: int
    title: str
    category: str
    area: str
    address: str = ""
    lat: float | None = None
    lng: float | None = None
    image_url: str | None = None
    image_credit: str | None = None       # 사진 출처 표시 (저작자 · 라이선스)
    image_source_url: str | None = None   # 사진 원본 설명 쪽 주소
    overview: str = ""
    one_liner: str = ""
    theme_tags: list[str] = []
    indoor: bool = False


class NearbySpot(Spot):
    """가까운 곳 한 건. 기준이 된 곳에서의 직선 거리가 붙습니다."""
    distance_km: float


class SpotList(BaseModel):
    """관광지 한 묶음. next_cursor 를 다음 요청의 cursor 로 보내면 이어지는 묶음을 받습니다."""
    items: list[Spot]
    next_cursor: int | None = None   # None 이면 끝
    total: int | None = None         # 조건에 맞는 전체 개수. 첫 묶음에서만 셉니다
    size: int


class Meta(BaseModel):
    themes: list[str]
    areas: list[str]
    categories: list[str]
    place_categories: list[str] = []  # 편의 시설 분류(숙소 · 병원 · 약국 …). 골랐을 때만 목록에 나옵니다
    food_categories: list[str] = []   # 추천 식당 분류(한식 · 해산물 …). 골랐을 때만 목록에 나옵니다


class WeatherDay(BaseModel):
    date: dt.date
    label: str
    icon: Literal["sun", "cloud", "rain", "snow", "fog"]
    temp_min: float | None = None
    temp_max: float | None = None
    rain_prob: int | None = None


class WeatherArea(BaseModel):
    area: str
    days: list[WeatherDay]


class Weather(BaseModel):
    rainy_today: bool
    message: str
    areas: list[WeatherArea]


class PlanRequest(BaseModel):
    message: str = Field(min_length=1, max_length=500)
    days: int = Field(default=2, ge=1, le=3)
    companions: str | None = Field(default=None, max_length=20)
    start_date: dt.date | None = None


class PlanItem(BaseModel):
    time: Literal["오전", "점심", "오후", "저녁"]
    spot_id: int
    title: str
    reason: str = ""


class PlanDay(BaseModel):
    day: int
    date: dt.date | None = None
    weather: str | None = None
    items: list[PlanItem]


class SavedTrip(BaseModel):
    """자동 저장된 일정을 가리키는 값."""

    id: int
    title: str


class PlanResponse(BaseModel):
    mode: Literal["ai", "rule"]
    answer: str
    itinerary: list[PlanDay]
    sources: list[Spot]
    # 사용자가 보낸 자기 AI 키로 일정을 받지 못해 다른 방식으로 대신했을 때만 안내 글이 옵니다.
    notice: str | None = None
    # 로그인한 채로 불렀으면 "내 여행"에 자동 저장하고 그 일정의 번호와 제목을 돌려줍니다. 아니면 None.
    saved_trip: SavedTrip | None = None


class KeyCheck(BaseModel):
    """POST /agent/key-check 응답. 키 값은 담지 않습니다."""

    ok: bool
    message: str


class User(BaseModel):
    id: str
    email: str | None = None


class Me(User):
    """GET /me 응답. 화면이 관리자 메뉴와 이용 정지 안내를 보여 줄지 정하는 데 씁니다."""
    is_admin: bool = False
    suspended: bool = False


class FavoriteIn(BaseModel):
    spot_id: int


class TripIn(BaseModel):
    title: str = Field(min_length=1, max_length=60)
    itinerary: list[PlanDay] = Field(min_length=1, max_length=3)


class Trip(BaseModel):
    id: int
    title: str
    itinerary: list[PlanDay]
    created_at: str


class FavoritePage(BaseModel):
    items: list[Spot]
    next_cursor: int | None = None


class TripPage(BaseModel):
    items: list[Trip]
    next_cursor: int | None = None


# ---------------------------------------------------------------- 관리자

class AdminUser(BaseModel):
    id: str
    email: str | None = None
    suspended: bool
    created_at: str
    favorite_count: int
    trip_count: int


class AdminUserPage(BaseModel):
    items: list[AdminUser]
    next_cursor: int | None = None


class AdminUserPatch(BaseModel):
    suspended: bool


class AdminSpot(Spot):
    hidden: bool = False
    source: str = ""


class AdminSpotPage(BaseModel):
    items: list[AdminSpot]
    next_cursor: int | None = None
    total: int | None = None


# 사진 주소: 바깥 사진(https://...) 이거나, 이 서버의 사진 폴더 안 파일(/photos/S001.jpg)만 받습니다.
# 폴더 이름 칸에 점(.)을 못 쓰게 해서 /photos/../ 처럼 폴더 밖으로 나가는 주소를 막습니다.
PHOTO_URL = r"^(https://\S+|/photos/[\w-]+(/[\w-]+)*\.(jpg|jpeg|png|webp))$"


class SpotCreate(BaseModel):
    title: str = Field(min_length=1, max_length=60)
    category: str
    area: str
    address: str = Field(default="", max_length=120)
    one_liner: str = Field(default="", max_length=120)
    overview: str = Field(default="", max_length=2000)
    theme_tags: list[str] = Field(default=[], max_length=5)
    indoor: bool = False
    lat: float | None = Field(default=None, ge=32.5, le=34.5)    # 제주 근처만
    lng: float | None = Field(default=None, ge=125.5, le=127.5)
    image_url: str | None = Field(default=None, max_length=300, pattern=PHOTO_URL)
    image_credit: str | None = Field(default=None, max_length=200)     # 저작자 · 라이선스
    image_source_url: str | None = Field(default=None, max_length=300, pattern=r"^https://")


class SpotPatch(BaseModel):
    """보낸 칸만 고칩니다. 숨김(hidden)도 여기로 바꿉니다."""
    title: str | None = Field(default=None, min_length=1, max_length=60)
    category: str | None = None
    area: str | None = None
    address: str | None = Field(default=None, max_length=120)
    one_liner: str | None = Field(default=None, max_length=120)
    overview: str | None = Field(default=None, max_length=2000)
    theme_tags: list[str] | None = Field(default=None, max_length=5)
    indoor: bool | None = None
    hidden: bool | None = None
    # 사진도 바꿀 수 있습니다. 여러 곳이 같은 사진을 쓰고 있을 때 한 곳씩 다른 사진으로 고치는 용도입니다.
    image_url: str | None = Field(default=None, max_length=300, pattern=PHOTO_URL)
    # 출처 두 칸은 빈 글자("")로 보내면 지워집니다. 사진을 바꿀 때 옛 사진의 출처가 남지 않게 하려는 것입니다.
    image_credit: str | None = Field(default=None, max_length=200)
    image_source_url: str | None = Field(default=None, max_length=300, pattern=r"^(https://\S+)?$")


# ---------- 관리자 AI 명령 (POST /admin/ai/*) ----------
# AI 가 바꿀 수 있는 칸. 이름 · 주소 · 사진 · 숨김 · 소개는 일부러 뺐습니다(사실을 지어낼 위험 · 되돌리기 어려움).
AiField = Literal["one_liner", "category", "area", "theme_tags", "indoor", "title.en", "title.zh", "one_liner.en", "one_liner.zh"]
AiValue = str | bool | list[str]


class AiCommand(BaseModel):
    command: str = Field(min_length=2, max_length=300)
    category: str | None = None   # 주면 그 분류만 대상


class AiTranslateCommand(BaseModel):
    """POST /admin/ai/translate/propose — 번역이 아직 없는 여행지의 이름 · 한 줄 요약을 이 언어로."""
    lang: Literal["en", "zh"]


class AiChange(BaseModel):
    """여행지 한 곳의 한 칸을 before → after 로 바꾸는 줄."""
    spot_id: int
    field: AiField
    before: AiValue
    after: AiValue


class AiProposal(AiChange):
    title: str = ""
    reason: str = ""


class AiProposalPage(BaseModel):
    summary: str
    checked: int            # AI 에게 보여 준 여행지 수
    proposals: list[AiProposal]
    dropped: int = 0        # AI 가 냈지만 서버가 버린 줄(규칙 위반 · 지금 값과 같음)


class AiApplyRequest(BaseModel):
    command: str = Field(default="", max_length=300)
    changes: list[AiChange] = Field(min_length=1, max_length=200)


class AiEditLine(AiChange):
    title: str = ""


class AiApplyResult(BaseModel):
    edit_id: int | None
    applied: list[AiEditLine]
    conflicts: list[AiEditLine]


class AiUndoResult(BaseModel):
    edit_id: int
    restored: list[AiEditLine]
    conflicts: list[AiEditLine]


class AiEdit(BaseModel):
    id: int
    admin_email: str = ""
    command: str = ""
    changes: list[AiEditLine]
    created_at: str
    undone_at: str | None = None


class AiEditPage(BaseModel):
    items: list[AiEdit]


class UsageSummary(BaseModel):
    """AI 사용량을 더한 값. server_tokens_total 은 서버 키로 쓴 토큰(서비스가 내는 몫)입니다."""

    requests: int
    ai_requests: int
    rule_requests: int
    user_key_requests: int
    server_key_requests: int
    tokens_in: int
    tokens_out: int
    tokens_total: int
    server_tokens_total: int


class UsageDay(UsageSummary):
    date: str


class UsageUser(UsageSummary):
    user_id: str | None = None   # 로그인하지 않은 요청은 None 한 줄로 묶임
    email: str | None = None


class UsageReport(BaseModel):
    days: int
    total: UsageSummary
    today: UsageSummary
    by_day: list[UsageDay]
    by_user: list[UsageUser] | None = None   # 관리자 주소에만 있음
    truncated: bool = False


class Status(BaseModel):
    """운영 확인용 응답. 키 값은 담지 않고 "있다/없다"만 담습니다."""

    database: Literal["ok", "error"]
    spots: int | None = None
    ai: Literal["ai", "rule"]
    login: Literal["on", "off"]
    bot_check: Literal["on", "off"] = "off"   # AI 기능의 Turnstile 봇 확인을 하는지
    photos: int


# ---------- 기업 주제 (routers/topics.py) ----------
class TopicBrief(BaseModel):
    """기업이 과제 소개에서 내건 조건. 화면은 주제 화면 맨 위에 접어 두고 보여 줍니다."""
    scope: str            # 범위
    target: str           # 대상
    format: str           # 형식
    story: str            # 이 샘플이 담은 제주 이야기
    rules: list[str]      # 만들 때 지킬 것
    present: list[str]    # 발표에서 보여 줄 것(심사에서 보는 것)
    notice: str           # "학습용 결과물" 표시


class Topic(BaseModel):
    """기업이 낸 주제 하나와, 그것을 푼 샘플 기능의 이름."""
    id: Literal["coast", "global", "local"]
    company: str
    field: str
    question: str
    title: str
    summary: str
    brief: TopicBrief


class CoastSpot(Spot):
    kind: Literal["포구 · 항", "해변", "해안 명소"]
    section: Literal["north", "east", "south", "west"]


class CoastSection(BaseModel):
    id: Literal["north", "east", "south", "west"]
    label: str
    count: int


class CoastWord(BaseModel):
    word: str
    meaning: str


class CoastStory(BaseModel):
    """해안 화면이 담은 제주 이야기 — 해녀의 바다 낱말."""
    title: str
    intro: str
    words: list[CoastWord]


class OfficialLink(BaseModel):
    label: str
    what: str     # 그 사이트에서 확인할 것
    url: str


class CoastOfficial(BaseModel):
    """운항 시간 · 요금 · 개방 여부는 적지 않고 공식 안내로 보냅니다."""
    note: str
    links: list[OfficialLink]


class CoastTour(BaseModel):
    """해안 한 바퀴. items 는 북쪽에서 시작해 시계 방향 순서입니다."""
    sections: list[CoastSection]
    kinds: list[str]
    items: list[CoastSpot]
    story: CoastStory
    manners: list[str]        # 보기만 할 곳 안내
    official: CoastOfficial


class GuideText(BaseModel):
    title: str
    body: str


class GuideLang(BaseModel):
    code: str
    label: str


class GuidePick(BaseModel):
    theme: str
    name: str
    blurb: str
    korean: str                # 우리말 이름 — 택시 · 식당에서 보여 줄 수 있게
    seogwipo: bool             # 서귀포시에 있는 곳인지
    maps_url: str | None = None   # 구글 지도에서 여는 주소. 위치를 모르면 None
    spot: Spot | None = None   # DB 에서 같은 이름을 못 찾았으면 None (글만 보여 줍니다)


class MenuCard(BaseModel):
    """번역 앱이 틀리는 제주 음식 한 가지."""
    korean: str
    roman: str
    wrong: str | None = None   # 번역 앱이 내놓는 틀린 이름. 없으면 None
    name: str                  # 그 말로 된 알맞은 이름
    what: str                  # 무엇인지 한두 문장


class GuideLink(BaseModel):
    label: str
    url: str


class QuizOption(BaseModel):
    theme: str
    label: str


class QuizQuestion(BaseModel):
    id: str
    text: str
    options: list[QuizOption]


class GlobalGuide(BaseModel):
    """외국인용 소개 한 벌. 모든 글이 lang 으로 되어 있습니다."""
    lang: str
    langs: list[GuideLang]
    labels: dict[str, str]    # 화면의 제목 · 단추 글자
    hero: GuideText
    reasons: list[GuideText]
    tips: list[GuideText]
    themes: dict[str, str]    # 우리말 테마 → 그 말로 된 이름
    picks: list[GuidePick]
    menu: list[MenuCard]
    links: list[GuideLink]    # 공식 사이트 — 바뀌는 정보는 여기서 확인
    quiz: list[QuizQuestion]


class LocalDrink(BaseModel):
    id: str
    name: str
    kind: str
    strength: str
    story: str
    taste: str
    pairing: list[str]


class LocalProduct(BaseModel):
    id: str
    name: str
    kind: str
    area: str
    months: list[int]
    note: str
    in_season: bool


class Brewery(BaseModel):
    id: str
    name: str
    area: str
    town: str
    lat: float
    lng: float
    drinks: list[str]
    note: str


class LocalLineup(BaseModel):
    group: str
    items: list[str]


class LocalCompany(BaseModel):
    """주제를 낸 양조장 소개. 과제 소개 영상에 나온 것만 담습니다."""
    name: str
    where: str
    name_story: str
    history: list[str]
    lineup: list[LocalLineup]
    source: str
    confirm: str    # 여기 적지 않은 것(도수 · 원료 · 판매처)은 회사에 확인하라는 안내


class LocalFlower(BaseModel):
    id: str
    name: str
    months: list[int]
    story: str
    in_bloom: bool


class LocalGuide(BaseModel):
    month: int
    notice: str
    company: LocalCompany
    flowers: list[LocalFlower]
    drinks: list[LocalDrink]
    products: list[LocalProduct]   # 제철인 것이 앞에 옵니다
    breweries: list[Brewery]


# ---------- TAMRA JEJU 샘플 (GET /tamra/items) ----------
class TamraText(BaseModel):
    """세 언어로 된 글. 화면이 고른 언어만 꺼내 씁니다."""
    ko: str
    en: str
    zh: str


class TamraLocation(BaseModel):
    lat: float
    lng: float


class TamraImage(BaseModel):
    url: str
    shows: str           # 사진이 실제로 보여 주는 것 (예: 빙떡 자리에 메밀 사진)
    license: str         # CC0 · Public domain
    author: str
    source_url: str


class TamraSource(BaseModel):
    type: Literal["public-data", "sample"]
    name: str
    url: str | None = None
    used: str | None = None


class TamraItem(BaseModel):
    id: str
    category: Literal["myth", "spirit", "food", "place"]
    course: Literal["seolmundae", "yeongdeung", "jacheongbi"]
    name: TamraText
    summary: TamraText
    location: TamraLocation | None = None
    image: TamraImage | None = None
    source: TamraSource
    weather: list[Literal["rain", "wind", "clear"]] = []          # 어울리는 날씨
    guide: list[Literal["transit", "delivery", "corkage"]] = []    # 음주 여행 안내 (전통주 · 음식만)
    related: list[str] = []                                         # 함께 보기 항목 id


class AdminArchiveItem(TamraItem):
    hidden: bool = False


class AdminArchivePage(BaseModel):
    items: list[AdminArchiveItem]
    total: int


class TamraList(BaseModel):
    notice: str
    total: int
    items: list[TamraItem]


# ---------- 관리자: TAMRA 아카이브 항목 (/admin/archive) ----------
TamraCategory = Literal["myth", "spirit", "food", "place"]
TamraCourse = Literal["seolmundae", "yeongdeung", "jacheongbi"]


class ArchiveName(BaseModel):
    """한국어는 꼭, 영어 · 중국어는 비워도 됩니다(비우면 서버가 한국어로 채움)."""
    ko: str = Field(min_length=1, max_length=60)
    en: str = Field(default="", max_length=120)
    zh: str = Field(default="", max_length=120)


class ArchiveSummary(BaseModel):
    ko: str = Field(min_length=1, max_length=300)
    en: str = Field(default="", max_length=600)
    zh: str = Field(default="", max_length=600)


class ArchiveLocation(BaseModel):
    lat: float = Field(ge=32.5, le=34.5)    # 제주 근처만
    lng: float = Field(ge=125.5, le=127.5)


class ArchiveImage(BaseModel):
    url: str = Field(max_length=300, pattern=r"^https://\S+$")
    shows: str = Field(default="", max_length=200)      # 사진이 실제로 보여 주는 것
    license: str = Field(default="", max_length=200)
    author: str = Field(default="", max_length=200)
    source_url: str = Field(default="", max_length=300, pattern=r"^(https://\S+)?$")


class ArchiveCreate(BaseModel):
    category: TamraCategory
    course: TamraCourse
    name: ArchiveName
    summary: ArchiveSummary
    weather: list[Literal["rain", "wind", "clear"]] = Field(default=[], max_length=3)
    guide: list[Literal["transit", "delivery", "corkage"]] = Field(default=[], max_length=3)
    location: ArchiveLocation | None = None
    image: ArchiveImage | None = None


class ArchivePatch(BaseModel):
    """보낸 칸만 고칩니다. 숨김(hidden)도 여기로. location · image 는 null 로 지웁니다."""
    category: TamraCategory | None = None
    course: TamraCourse | None = None
    name: ArchiveName | None = None
    summary: ArchiveSummary | None = None
    weather: list[Literal["rain", "wind", "clear"]] | None = Field(default=None, max_length=3)
    guide: list[Literal["transit", "delivery", "corkage"]] | None = Field(default=None, max_length=3)
    location: ArchiveLocation | None = None
    image: ArchiveImage | None = None
    hidden: bool | None = None


# ---------- TAMRA 술길 양조장 (GET /tamra/breweries) ----------
class BreweryFact(BaseModel):
    """투어 · 시음 · 구매 한 칸. ok 가 None 이면 '확인 못 함'(⏳) — 추측해 채우지 않습니다."""
    ok: bool | None
    text: str
    source: str | None = None


class BreweryHighlight(BaseModel):
    name: str    # 썸네일에 크게 보이는 대표 상품
    note: str


class BreweryNear(BaseModel):
    name: str
    note: str = ""
    # 아래는 하루 코스 계산용 숫자 칸입니다(모르면 비워 둠 → 코스에서 빠지고 이유가 나옴). note 의 글은 화면에 그대로 보입니다.
    km: float | None = None             # 양조장에서 직선 거리(km)
    open: str | None = None             # 여는 시간 "HH:MM-HH:MM"
    closed_days: list[str] = []         # 쉬는 요일: mon tue wed thu fri sat sun
    slot: Literal["before", "after", "both"] | None = None   # 투어 전 · 후 · 둘 다 어울림 (관광지)
    meal: Literal["lunch", "dinner", "both"] | None = None   # 점심 · 저녁 · 둘 다 (음식점)


class BreweryAutoNear(BaseModel):
    """DB 관광지에서 거리순으로 찾은 근처 한 곳. distance_km 는 직선 거리, approx 가 True 면 양조장 좌표가 대략이라 거리도 대략입니다."""
    spot_id: int
    name: str
    category: str
    address: str = ""
    distance_km: float
    approx: bool = False


class BreweryLink(BaseModel):
    label: str
    url: str


class BreweryTour(BaseModel):
    """투어 · 체험 한 가지. 값이 None 이면 공식 자료에서 확인하지 못한 것 — 화면은 '예약 페이지에서 확인'으로 보여 줍니다(추측 금지)."""
    id: str
    name: str
    kind: Literal["guided", "self_guided", "class", "diy", "group"]   # 안내 투어 · 스스로 둘러보기 · 클래스 · 만들기 체험 · 단체
    price: str | None = None
    schedule: str | None = None
    duration: str | None = None
    group: str | None = None            # 인원 조건
    age: str | None = None
    language: str | None = None
    booking_label: str | None = None    # 예: 네이버 예약
    booking_url: str | None = None      # 공식 예약(또는 예약 대행) 주소. 우리는 예약 · 결제를 하지 않고 연결만 합니다.
    inquiry_email: str | None = None    # 예: 영어 투어 문의
    note: str = ""
    days: list[str] = []                 # 하루 코스 계산용: 이 투어가 있는 요일(mon … sun)
    starts: list[str] = []               # 시작 시각 "HH:MM" 목록(정해지지 않았으면 빈 목록)
    minutes: int | None = None           # 안내 시간(분)
    source: str                          # 근거 주소
    checked: str                         # 이 투어를 확인한 날


class CourseStep(BaseModel):
    """하루 코스의 한 칸. 시각은 계산한 값이라 '추정'입니다."""
    kind: Literal["spot", "meal", "tour", "taproom"]
    start: str                           # "HH:MM"
    end: str                             # "HH:MM"
    name: str
    note: str = ""
    travel_min: int | None = None        # 앞 장소에서 오는 이동 시간 추정(분)


class CourseOmitted(BaseModel):
    name: str
    reason: str


class BreweryCourse(BaseModel):
    brewery_id: str
    day: str
    mode: Literal["tour", "visit"]       # tour: 투어 시작 시각에 맞춤 · visit: 방문 시각에 맞춤
    tour_id: str | None = None
    steps: list[CourseStep]
    omitted: list[CourseOmitted] = []
    notes: list[str] = []                # 계산에 쓴 가정(이동 속도 · 머무는 시간)


DayKey = Literal["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
_HHMM = r"([01]\d|2[0-3]):[0-5]\d"


def _check_open(v: str | None) -> str | None:
    """"HH:MM-HH:MM" 이고 여는 시각이 닫는 시각보다 앞이어야 합니다(24:00 까지 허용)."""
    if v is None:
        return v
    import re
    if not re.fullmatch(f"{_HHMM}-({_HHMM}|24:00)", v) or v.split("-")[0] >= v.split("-")[1]:
        raise ValueError('운영 시간은 "09:00-18:00" 모양이고 여는 시각이 닫는 시각보다 앞이어야 합니다.')
    return v


class CourseTourEdit(BaseModel):
    """관리자가 덮어쓰는 투어 코스 숫자 칸."""
    days: list[DayKey] = []
    starts: list[Annotated[str, Field(pattern="^" + _HHMM + "$")]] = []
    minutes: int | None = Field(default=None, ge=1, le=600)


class CourseNearEdit(BaseModel):
    """관리자가 덮어쓰는 근처 장소 코스 숫자 칸."""
    km: float | None = Field(default=None, ge=0, le=100)
    open: str | None = None
    closed_days: list[DayKey] = []
    slot: Literal["before", "after", "both"] | None = None
    meal: Literal["lunch", "dinner", "both"] | None = None

    _v_open = field_validator("open")(_check_open)


class BreweryCourseEdit(BaseModel):
    """양조장 하나의 덮어쓴 코스 숫자 칸 전체. 보낸 값으로 통째로 바뀝니다(보내지 않은 칸은 JSON 원본 값)."""
    open_days: list[DayKey] | None = None
    open: str | None = None
    tours: dict[str, CourseTourEdit] = {}       # 키 = 투어 id
    nearby: dict[str, CourseNearEdit] = {}      # 키 = 근처 장소 이름

    _v_open = field_validator("open")(_check_open)


class AdminBreweryCourse(BaseModel):
    brewery_id: str
    name: str
    edited: bool                                # 관리자가 덮어쓴 값이 있는지
    course: BreweryCourseEdit                   # 지금 적용 중인 값(JSON + 덮어쓴 값)


class AdminBreweryCourseList(BaseModel):
    items: list[AdminBreweryCourse]
    total: int


class TamraBrewery(BaseModel):
    id: str
    name: str
    kind: Literal["traditional", "soju", "beer", "fruit", "wine"]
    area: str
    address: str
    tel: str
    status: Literal["open", "check", "private"]   # 운영 확인 · 방문 전 확인 필요 · 상시 개방 안 함
    course: Literal["seolmundae", "yeongdeung", "jacheongbi"]   # 지역을 보고 임의로 배치한 신화 코스
    highlight: BreweryHighlight
    summary: str
    tour: BreweryFact
    tasting: BreweryFact
    buy: BreweryFact
    hours: str
    open_days: list[str] = []            # 하루 코스 계산용: 여는 요일(mon … sun)
    open: str | None = None              # 하루 코스 계산용: 여는 시간 "HH:MM-HH:MM"
    nearby_spots: list[BreweryNear]
    nearby_food: list[BreweryNear]
    sources: list[BreweryLink]
    tours: list[BreweryTour] = []   # 투어 · 체험 상세(없으면 빈 목록)
    nearby_auto: list[BreweryAutoNear] = []   # DB 관광지를 거리순으로 붙인 근처 목록(좌표가 없거나 DB 가 안 되면 빈 목록)


class TamraBreweryList(BaseModel):
    checked: str    # 자료를 확인한 날
    course_note: str
    notice: str
    total: int
    breweries: list[TamraBrewery]


# ---------- TAMRA 제주어 사전 (GET /tamra/dialect) ----------
class DialectSource(BaseModel):
    name: str
    url: str


class DialectItem(BaseModel):
    id: str
    word: str
    category: str
    standard: str
    explain: str
    en: str
    also: list[str] = []
    sources: list[DialectSource]   # 열어 확인한 출처(1개 이상)


class TamraDialect(BaseModel):
    notice: str
    checked: str
    total: int
    items: list[DialectItem]


# ---------- 관리자: 제주어 사전 (/admin/dialect) ----------
class DialectSourceIn(BaseModel):
    """열어 확인한 출처 한 줄. 주소는 http(s) 만(자바스크립트 주소 같은 것은 막음)."""
    model_config = ConfigDict(str_strip_whitespace=True)
    name: str = Field(min_length=1, max_length=200)
    url: str = Field(pattern=r"^https?://\S+$", max_length=500)


class DialectCreate(BaseModel):
    """낱말 추가. 출처가 1개 이상 있어야 저장되고, verified 를 true 로 해야 공개 사전에 나옵니다."""
    model_config = ConfigDict(str_strip_whitespace=True)
    word: str = Field(min_length=1, max_length=40)
    category: str = Field(min_length=1, max_length=30)
    standard: str = Field(min_length=1, max_length=200)
    explain: str = Field(min_length=1, max_length=1200)
    en: str = Field(default="", max_length=300)
    also: list[Annotated[str, Field(min_length=1, max_length=40)]] = Field(default=[], max_length=10)
    sources: list[DialectSourceIn] = Field(min_length=1, max_length=5)
    verified: bool = False
    note: str = Field(default="", max_length=500)


class DialectPatch(BaseModel):
    """보낸 칸만 고칩니다. 숨김(hidden) · 확인(verified)도 여기로. sources 를 보내면 1개 이상."""
    model_config = ConfigDict(str_strip_whitespace=True)
    word: str | None = Field(default=None, min_length=1, max_length=40)
    category: str | None = Field(default=None, min_length=1, max_length=30)
    standard: str | None = Field(default=None, min_length=1, max_length=200)
    explain: str | None = Field(default=None, min_length=1, max_length=1200)
    en: str | None = Field(default=None, max_length=300)
    also: list[Annotated[str, Field(min_length=1, max_length=40)]] | None = Field(default=None, max_length=10)
    sources: list[DialectSourceIn] | None = Field(default=None, min_length=1, max_length=5)
    verified: bool | None = None
    note: str | None = Field(default=None, max_length=500)
    hidden: bool | None = None


class AdminDialectItem(DialectItem):
    """공개 낱말 + 확인 여부 · 숨김 여부 · 내부 메모(관리자 화면에만)."""
    verified: bool = False
    hidden: bool = False
    note: str = ""


class AdminDialectPage(BaseModel):
    items: list[AdminDialectItem]
    total: int

class TravelPhrase(BaseModel):
    id: str
    kind: Literal["sentence", "word"]
    category: str
    jeju: str
    standard: str
    situation: str
    en: str
    zh: str
    sources: list[DialectSource]


class TamraDialectTravel(BaseModel):
    notice: str
    checked: str
    total: int
    items: list[TravelPhrase]


class DialectTranslateRequest(BaseModel):
    """제주 말 글 한 덩어리. 앞뒤 공백을 뺀 뒤 1~500자."""
    text: str = Field(min_length=1, max_length=500)

    @field_validator("text")
    @classmethod
    def _strip(cls, v: str) -> str:
        v = v.strip()
        if not v:
            raise ValueError("번역할 글을 적어 주세요.")
        return v


class DialectListenRequest(BaseModel):
    """브라우저가 16kHz 모노 WAV 로 바꿔 보낸 말 소리. base64 글자 수 상한은 2MB 소리 기준(약 4/3)."""
    audio: str = Field(min_length=1, max_length=2_800_000)
    media_type: Literal["audio/wav", "audio/mpeg", "audio/ogg"] = "audio/wav"


class DialectTranslation(BaseModel):
    mode: Literal["ai", "mock"]
    ai_estimate: bool = True   # AI 가 추정한 번역 — 화면이 늘 밝힘
    original: str
    standard: str
    en: str
    zh: str
    jeju: str = ""
    matched: list[str] = []


class DialectListened(DialectTranslation):
    """소리 번역 결과 — 글자 번역 결과 + 들은 글."""
    heard: str



# ---------- TAMRA 술길 보드 (GET /tamra/board) ----------
class BoardRegion(BaseModel):
    id: Literal["west", "east", "south"]
    label: str


class BoardLocation(BaseModel):
    lat: float
    lng: float
    precision: Literal["precise", "approx"]   # approx = 도로 수준 대략 좌표


class BoardImage(BaseModel):
    url: str
    credit: str = ""


class BoardPairing(BaseModel):
    """식당 ↔ 술 장소 짝. 문장은 편집 제안(확인된 사실이 아님)."""
    with_: str = Field(alias="with")
    with_name: str
    note: str

    model_config = {"populate_by_name": True}


class BoardSource(BaseModel):
    label: str
    url: str | None = None   # TourAPI 처럼 열 수 있는 주소가 없는 출처는 None


class BoardSpot(BaseModel):
    id: str
    kind: Literal["brewery", "museum", "food", "myth", "history", "citrus"]
    region: Literal["west", "east", "south"]
    name: str
    address: str
    tel: str | None = None
    location: BoardLocation
    summary: str
    hours: str | None = None
    closed: str | None = None
    status: Literal["open", "check", "private"] | None = None
    image: BoardImage | None = None
    sources: list[BoardSource]
    drink: Literal["traditional", "soju", "beer", "fruit", "wine"] | None = None
    highlight: BreweryHighlight | None = None
    experience: str | None = None
    menu: list[str]
    pairing: BoardPairing | None = None


class TamraBoard(BaseModel):
    notice: str
    safety: str
    built: str
    total: int
    regions: list[BoardRegion]
    items: list[BoardSpot]


class TamraOracleRequest(BaseModel):
    """AI 신탁 플래너 요청. 세 가지 선택(퀴즈) 또는 담은 항목(item_ids) 중 하나는 꼭 있어야 합니다."""
    flavor: Literal["citrus", "grain", "nutty"] | None = None
    scene: Literal["east", "halla", "west"] | None = None
    pace: Literal["deep", "balance"] | None = None
    note: str = Field(default="", max_length=500)   # services/ai_guard.MAX_CHAT_CHARS 와 같게
    item_ids: list[str] | None = Field(default=None, min_length=1, max_length=30)
    lang: Literal["ko", "en", "zh"] = "ko"

    @model_validator(mode="after")
    def need_answers_or_items(self):
        if not self.item_ids and not (self.flavor and self.scene and self.pace):
            raise ValueError("flavor · scene · pace 를 모두 고르거나 item_ids 를 보내 주세요.")
        return self


class TamraOracleSlot(BaseModel):
    time: str                              # "11:00"
    kind: Literal["core", "light"]         # 전통주 · 음식 = core, 장소 = light
    item_id: str
    title: str
    reason: str = ""
    pairing: str | None = None             # 음식 칸: 메뉴 사전이 짝지은 전통주 id (STEP 4 결과에만)
    buy_only: bool = False                 # 전통주 칸: 운전자라 시음 대신 구매 · 택배 (STEP 4 결과에만)


class TamraOracleDay(BaseModel):
    day: int
    tasting: bool                          # 전통주 시음이 있는 날 → 대중교통 · 택시 동선
    slots: list[TamraOracleSlot]


class TamraSober(BaseModel):
    item_id: str                           # 어떤 전통주를 대신하는지
    text: str                              # 운전자를 위한 논알코올 대안


class TamraOracle(BaseModel):
    mode: Literal["ai", "rule"]
    course: Literal["seolmundae", "yeongdeung", "jacheongbi"]
    oracle: str
    days: list[TamraOracleDay]
    sober: list[TamraSober]
    items: list[TamraItem]
    skipped: list[str] = []


# ---------- 메뉴판 사진 읽기 (POST /tamra/menu-decode) ----------
class MenuDecodeRequest(BaseModel):
    """화면이 줄여 보낸 사진. base64 글자 수 상한은 4MB 사진 기준(base64 는 원본의 약 4/3)."""
    image: str = Field(min_length=1, max_length=5_600_000)
    media_type: Literal["image/jpeg", "image/png", "image/webp"] = "image/jpeg"


class MenuEntry(BaseModel):
    """메뉴 사전(data/menu-dictionary.json)의 메뉴 하나 — 화면의 메뉴 카드 · 후보 버튼에 씀."""
    id: str
    group: str
    name: TamraText
    summary: TamraText
    tamra_id: str | None = None   # TAMRA 아카이브 항목과 같은 음식이면 그 id


class MenuLine(BaseModel):
    """메뉴판의 한 줄(또는 음식 사진의 추측)과 사전 비교 결과."""
    original: str                 # 메뉴판에 적힌 이름 그대로(번역하지 않음)
    price: str | None = None      # 적힌 가격 그대로, 없으면 null
    status: Literal["matched", "confirm", "unknown"]   # 성공 · 확인 필요 · 실패
    score: float                  # 사전과의 유사도 0 ~ 1
    menu: MenuEntry | None = None  # matched 일 때만
    candidates: list[MenuEntry] = []   # confirm 일 때 후보(최대 3개)


class MenuDecodeResult(BaseModel):
    mode: Literal["ai", "mock"] = "ai"   # mock = 가상 모드(AI 를 부르지 않은 샘플 결과)
    kind: Literal["menu", "food"]        # 메뉴판 · 음식 사진
    items: list[MenuLine]


class AiQuota(BaseModel):
    """오늘 무료 AI 이용 현황(GET /tamra/ai-quota)."""
    limit: int
    used: int
    remaining: int
    resets_at: str    # 다시 채워지는 때(한국 자정, ISO 시각)


# ---------- AI 신탁 플래너 STEP 4 자유 문장 (POST /tamra/oracle-chat) ----------
class OracleChatRequest(BaseModel):
    """STEP 1~3 선택값 + STEP 4 문장. 서버는 대화를 저장하지 않으므로 몇 번 되물었는지(asked)를 화면이 함께 보냅니다."""
    flavor: Literal["citrus", "grain", "nutty"]
    scene: Literal["east", "halla", "west"]
    pace: Literal["deep", "balance"]
    note: str = Field(min_length=1, max_length=500)   # services/ai_guard.MAX_CHAT_CHARS 와 같게
    asked: int = Field(default=0, ge=0, le=3)
    lang: Literal["ko", "en", "zh"] = "ko"


class OracleChatReply(TamraOracle):
    """기존 신탁 결과(TamraOracle)에 STEP 4 결과를 더한 모양. plan 이 아니면 일정은 STEP 1~3 규칙 결과입니다."""
    mode: Literal["ai", "rule", "mock"]
    type: Literal["plan", "question", "redirect", "not_found"]
    message: str = ""                     # 신탁의 말(plan) · 되묻는 질문 · 주제 밖 · 못 찾음 안내
    quick_replies: list[str] = []         # type=question 일 때 빠른 답 버튼(누르면 입력창에 덧붙임)
    assumptions: list[str] = []           # "이렇게 가정했어요"
    overrides: list[str] = []             # STEP 1~3 와 달라 문장을 따른 곳
    applied: list[str] = []               # "이렇게 반영했어요" 요약 조각
    conditions: dict                      # 1단계 조건 JSON
    charged: bool = False                 # 이번 요청으로 무료 횟수를 썼는가(코스가 나왔을 때만)
    debug: dict | None = None             # ORACLE_CHAT_DEBUG=1 일 때만(개발용 확인 칸)
