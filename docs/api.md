# API 명세 — 제주 한 바퀴 · TAMRA JEJU

웹(Next.js)과 앱(Flutter)이 함께 쓰는 약속입니다. 서버(FastAPI)는 이 문서대로 응답합니다.

- 로컬 주소: `http://localhost:8000` (안드로이드 에뮬레이터에서는 `http://10.0.2.2:8000`)
- 직접 눌러 보기: `http://localhost:8000/docs`
- 모든 응답은 JSON, 오류는 `{ "detail": "설명" }`
- 로그인이 필요한 주소는 `Authorization: Bearer <Supabase 액세스 토큰>` 헤더가 있어야 하고, 없거나 틀리면 `401`
- 목록을 주는 주소는 모두 **커서 방식**으로 나눠 줍니다 → 아래 "목록을 나눠 받기"

## 편의 시설 분류 (2026-11-26 추가)

- `GET /meta` 응답에 `place_categories`(숙소 · 게스트하우스 · 병원 · 약국 · 편의점 · 교통)가 더해졌습니다. `categories`(여행지 분류)는 그대로입니다.
- `GET /spots` 는 `category` 를 주지 않으면 편의 시설을 **빼고** 돌려줍니다. `category=약국` 처럼 편의 시설 분류를 주면 그 분류만 돌려줍니다. 응답 모양은 여행지와 같습니다.
- `/status` 의 `spots` 는 여행지 수입니다(편의 시설은 세지 않음). 자세한 것은 [places.md](places.md).

## 추천 식당 분류와 근처 추천 식당 (2026-11-26 추가)

- `GET /meta` 응답에 `food_categories`(한식 · 해산물 · 고기구이 · 국수 · 카페)가 더해졌습니다. 편의 시설처럼 `GET /spots?category=국수` 로 골랐을 때만 목록에 나옵니다.
- `GET /spots/{id}/restaurants?size=4` — 그 장소에서 직선 거리가 가까운 추천 식당을 가까운 순으로 돌려줍니다. `size` 는 1 ~ 10(기본 5). 응답은 Spot 모양에 `distance_km`(km, 소수 한 자리)가 붙은 목록입니다. 장소가 없으면 404, 식당 데이터가 없거나 장소에 위치가 없으면 빈 목록입니다. 자세한 것은 [restaurants.md](restaurants.md).

## 자료 모양

### Spot (관광지)

```json
{
  "id": 1,
  "title": "성산일출봉",
  "category": "관광지",
  "area": "동부",
  "address": "제주특별자치도 서귀포시 성산읍 일출로 284-12",
  "lat": 33.4581,
  "lng": 126.9426,
  "image_url": null,
  "image_credit": null,
  "image_source_url": null,
  "overview": "긴 소개 글",
  "one_liner": "한 줄 소개",
  "theme_tags": ["오름", "바다", "사진"],
  "indoor": false
}
```

- `image_url` 은 `null` 일 수 있습니다(화면은 대체 그림을 보여 줍니다). 값이 있으면 항상 `http` 로 시작하는 완성된 주소입니다. 우리 서버에 있는 사진은 요청이 들어온 서버 주소가 앞에 붙어 옵니다(예: `http://localhost:8000/photos/S001.jpg`, 에뮬레이터에서는 `http://10.0.2.2:8000/photos/S001.jpg`).
- `image_credit` 은 사진의 저작자와 라이선스입니다(예: `"홍길동 · CC BY-SA 4.0"`). 값이 있으면 **상세 화면의 사진 아래에 반드시 보여 줍니다.** `image_source_url` 이 있으면 그 글자를 원본 쪽으로 가는 링크로 만듭니다. 둘 다 `null` 일 수 있습니다.
- `category`: 관광지 · 문화시설 · 축제 · 레포츠 · 쇼핑 · 음식점
- `area`: 제주시 · 서귀포시 · 동부 · 서부

### Itinerary (일정)

```json
[
  {
    "day": 1,
    "date": "2026-12-01",
    "weather": "비",
    "items": [
      { "time": "오전", "spot_id": 12, "title": "아쿠아플라넷 제주", "reason": "비가 와도 즐길 수 있는 실내 코스" }
    ]
  }
]
```

- `time`: 오전 · 점심 · 오후 · 저녁
- `date`, `weather` 는 `null` 일 수 있습니다.

## 목록을 나눠 받기 — 커서 페이징

목록 주소(`/spots`, `/me/favorites`, `/me/trips`, `/admin/users`, `/admin/spots`)는 같은 약속을 씁니다.

| 쿼리 | 뜻 |
|---|---|
| `size` | 한 번에 받을 개수(1~50, 기본 20) |
| `cursor` | 앞 응답의 `next_cursor`. 처음에는 보내지 않습니다 |

응답에는 `items` 와 `next_cursor` 가 있습니다. `next_cursor` 가 `null` 이면 끝입니다. 숫자면 그 값을 `cursor` 에 넣어 다시 부르면 이어지는 묶음이 옵니다.

```
GET /spots?size=20              → { "items": [1번 ~ 20번], "next_cursor": 20, "total": 68, ... }
GET /spots?size=20&cursor=20    → { "items": [21번 ~ 40번], "next_cursor": 40, "total": null, ... }
...
GET /spots?size=20&cursor=60    → { "items": [61번 ~ 68번], "next_cursor": null, "total": null, ... }
```

- 커서는 "마지막으로 받은 줄의 번호"입니다. 화면은 뜻을 풀지 말고 받은 값을 그대로 돌려보냅니다.
- 필터(`q`, `theme` 등)는 이어지는 요청에도 똑같이 붙입니다. 필터가 바뀌면 커서를 버리고 처음부터 받습니다.
- `total`(전체 개수)은 첫 묶음에서만 옵니다. 이어지는 묶음에서는 `null` 이므로, 화면은 첫 응답의 값을 기억해 둡니다.
- 쪽 번호(`page=3`) 방식을 쓰지 않는 이유: 쪽 번호는 "앞의 40개를 건너뛰고"로 찾기 때문에 뒤로 갈수록 느려지고, 보는 사이에 줄이 더해지거나 빠지면 같은 줄이 두 번 나오거나 한 줄을 건너뜁니다. 커서는 "20번 다음부터"로 찾으므로 그런 일이 없습니다.

## 주소 목록

| 방법 | 주소 | 로그인 | 설명 |
|---|---|---|---|
| GET | `/health` | - | `{ "status": "ok" }` |
| GET | `/status` | - | 무엇이 연결됐는지 (운영 확인용) |
| GET | `/meta` | - | 화면에서 쓰는 선택지 |
| GET | `/spots` | - | 관광지 목록 |
| GET | `/spots/{id}` | - | 관광지 한 곳 (없으면 404) |
| GET | `/weather` | - | 제주시·서귀포시 오늘부터 4일 날씨 |
| POST | `/agent/plan` | 선택 | AI 일정 짜기 (`X-Gemini-Key` 헤더로 내 AI 키를 쓸 수 있음). 로그인한 채로 부르면 "내 여행"에 자동 저장 |
| POST | `/agent/key-check` | - | 내 AI 키가 쓸 수 있는 키인지 확인 |
| GET | `/me` | 필요 | 로그인한 사용자 |
| GET | `/me/favorites` | 필요 | 찜한 관광지 목록 |
| GET | `/me/favorites/{spot_id}` | 필요 | 이 한 곳을 찜했는지 |
| POST | `/me/favorites` | 필요 | 찜 추가 |
| DELETE | `/me/favorites/{spot_id}` | 필요 | 찜 삭제 |
| GET | `/me/tamra/visits` | 필요 | TAMRA 지도에서 "다녀온 곳"으로 표시한 장소 id 목록 |
| PUT | `/me/tamra/visits/{place_id}` | 필요 | 다녀온 곳으로 표시 |
| DELETE | `/me/tamra/visits/{place_id}` | 필요 | 다녀온 곳 표시 지우기 |
| GET | `/me/ai-usage` | 필요 | 내 AI 사용량(횟수 · 토큰 수) |
| GET | `/me/trips` | 필요 | 저장한 일정 목록 |
| POST | `/me/trips` | 필요 | 일정 저장 |
| DELETE | `/me/trips/{id}` | 필요 | 일정 삭제 |
| GET | `/admin/users` | 관리자 | 사용자 목록(찜 수 · 일정 수) |
| PATCH | `/admin/users/{id}` | 관리자 | 이용 정지 / 해제 |
| GET | `/admin/spots` | 관리자 | 여행지 목록(숨긴 곳 포함) |
| POST | `/admin/spots` | 관리자 | 여행지 추가 |
| PATCH | `/admin/spots/{id}` | 관리자 | 여행지 수정 · 숨김 |
| GET | `/admin/ai-usage` | 관리자 | 전체 AI 사용량(날짜별 · 사용자별) |
| POST | `/admin/ai/propose` | 관리자 | AI 명령 → 여행지 수정안(미리보기, 저장 안 함) |
| POST | `/admin/ai/translate/propose` | 관리자 | 번역이 없는 여행지의 이름 · 한 줄 요약 영어 / 번체 번역 제안(저장 안 함) |
| POST | `/admin/ai/apply` | 관리자 | 관리자가 고른 수정안만 저장 |
| GET | `/admin/ai/edits` | 관리자 | AI 수정 저장 기록(최근 순) |
| POST | `/admin/ai/edits/{id}/undo` | 관리자 | 저장한 묶음을 원래 값으로 되돌리기 |
| GET | `/admin/archive` | 관리자 | TAMRA 아카이브 항목(신화 · 전통주 · 향토음식 · 장소) — 숨긴 것 포함 |
| POST | `/admin/archive` | 관리자 | 아카이브 항목 추가 |
| PATCH | `/admin/archive/{id}` | 관리자 | 아카이브 항목 수정 · 숨김 · 복구 |
| GET | `/admin/breweries/course` | 관리자 | 양조장별 하루 코스 숫자 칸(지금 적용 중인 값 + 덮어썼는지) |
| PUT | `/admin/breweries/{id}/course` | 관리자 | 코스 숫자 칸 덮어쓰기(양조장 하나, 통째로) |
| DELETE | `/admin/breweries/{id}/course` | 관리자 | 덮어쓴 값을 지워 JSON 원본 값으로 되돌리기 |
| GET | `/admin/dialect` | 관리자 | 제주어 사전 낱말 — 숨긴 것 · 확인 안 한 것 포함 |
| POST | `/admin/dialect` | 관리자 | 낱말 추가(출처 1개 이상 필수) |
| PATCH | `/admin/dialect/{id}` | 관리자 | 낱말 수정 · 숨김 · 복구 · 확인 표시 |
| GET | `/topics` | - | 기업 주제 세 가지와 샘플 기능 이름 |
| GET | `/topics/coast` | - | 해안 명소 · 포구를 섬을 한 바퀴 도는 순서로 (트윈쉽스 · 관광) |
| GET | `/topics/global` | - | 외국인용 제주 · 서귀포 소개 — `lang` = `en` · `zh-TW` · `zh` · `ja` (함께공 · 외국인) |
| GET | `/topics/local` | - | 전통주 · 제철 특산품 · 양조장 — `month` = 1~12 (탐라아라길 · 로컬상품) |
| GET | `/tamra/items` | - | TAMRA 아카이브 — 샘플(신화 · 전통주 · 향토음식 · 장소) + 여행지(관광지 · 음식점, `spot-번호`) (`category` · `course` · `weather` 로 거르기) |
| GET | `/tamra/items/{id}` | - | TAMRA 아카이브 한 건 — 샘플 id 또는 `spot-번호` (없으면 404) |
| GET | `/tamra/breweries` | - | TAMRA 술길 양조장 · 와이너리 · 브루어리 9곳 — 투어(요금 · 시간표 · 예약 주소) · 시음 · 구매 · 주변 (출처 포함) |
| GET | `/tamra/breweries` | - | TAMRA 술길 양조장 · 와이너리 · 브루어리 7곳 — 투어 · 시음 · 구매 · 주변 (출처 포함) |
| GET | `/tamra/dialect` | 없음 | 제주어 사전 — 제주 고유 표현 22개, 항목마다 출처 포함 (본문: GET /tamra/dialect) |
| GET | `/tamra/board` | 없음 | 술길 보드 장소 20곳 (본문: GET /tamra/board) |
| POST | `/tamra/oracle` | 로그인 | AI 신탁 플래너 — 퀴즈 + 자유 입력으로 코스 짜기 (AI 공통 규칙) |
| POST | `/tamra/oracle-rule` | 없음 | STEP 4 가 빈 신탁 — 규칙으로만 코스 짜기 (AI 안 씀 · 무료) |
| POST | `/tamra/oracle-chat` | 로그인 | STEP 4 자유 문장 신탁 (AI 공통 규칙) |
| GET | `/tamra/dialect/travel` | 없음 | 여행 중 쓰기 좋은 제주어 문장 · 낱말(분류 · 상황 · 영어 · 중국어 뜻 · 출처) |
| POST | `/tamra/dialect/translate` | 로그인 | 제주 말 글 → AI 가 표준어 · 영어 · 중국어로 번역(추정, 사전 낱말 근거) |
| POST | `/tamra/dialect/listen` | 로그인 | 짧은 말 소리 → AI 가 들은 글 + 표준어 · 영어 · 중국어 · 제주어 번역(추정, 소리는 저장하지 않음) |
| POST | `/tamra/menu-decode` | 로그인 | 메뉴판 사진 → AI(Gemini)가 읽고 메뉴 사전과 비교해 성공 · 확인 필요 · 실패 (사진은 저장하지 않음) |
| GET | `/tamra/ai-quota` | 로그인 | 오늘 남은 무료 AI 이용 횟수(AI 신탁 · 메뉴판 읽기 합산) |

### GET /status

배포한 뒤 문제가 생기면 가장 먼저 여는 주소입니다. 키 값은 나오지 않고 "있다/없다"만 나옵니다.

```json
{ "database": "ok", "spots": 68, "ai": "ai", "login": "on", "bot_check": "on", "photos": 55 }
```

- `database`: `ok` 또는 `error`(DB 주소·키가 틀렸거나 테이블이 없음). `error` 면 `spots` 는 `null`.
- `spots`: 관광지 수. `0` 이면 데이터를 아직 넣지 않은 것.
- `ai`: `ai`(AI 키가 있어 AI 로 일정을 짬) 또는 `rule`(키가 없어 규칙으로만 짬).
- `bot_check`: AI 기능(AI 신탁 · 메뉴판 읽기)의 Turnstile 봇 확인을 하는지. `off` 면 `TURNSTILE_SECRET_KEY` 가 없는 것(배포 서버에서는 `on` 이어야 함).
- `login`: `on` 또는 `off`(Supabase 설정이 비어 있음).
- `photos`: 서버에 들어 있는 사진 수.

### GET /meta

```json
{
  "themes": ["바다", "오름", "숲", "폭포", "박물관", "체험", "카페", "시장", "역사", "아이와", "사진", "드라이브"],
  "areas": ["제주시", "서귀포시", "동부", "서부"],
  "categories": ["관광지", "문화시설", "축제", "레포츠", "쇼핑", "음식점"]
}
```

### GET /spots

쿼리(모두 선택):

| 이름 | 예 | 뜻 |
|---|---|---|
| `q` | `폭포` | 이름·한 줄 소개에서 찾기 |
| `theme` | `바다` | 테마 태그 하나 |
| `area` | `동부` | 지역 |
| `category` | `관광지` | 분류 |
| `indoor` | `true` / `false` | 실내 / 실외 |
| `cursor` | `20` | 앞 응답의 `next_cursor`(처음에는 보내지 않음) |
| `size` | `20` | 한 번에 받을 개수(1~50, 기본 20) |

응답:

```json
{ "items": [ Spot, ... ], "next_cursor": 20, "total": 42, "size": 20 }
```

- 번호(`id`)가 작은 순으로 옵니다. 관리자가 숨긴 곳은 목록에도 상세(`/spots/{id}` → 404)에도 나오지 않습니다.

### GET /weather

```json
{
  "rainy_today": true,
  "message": "오늘 제주는 비 소식이 있어요. 실내 코스를 추천해요.",
  "areas": [
    {
      "area": "제주시",
      "days": [
        { "date": "2026-12-01", "label": "비", "icon": "rain", "temp_min": 8.1, "temp_max": 12.4, "rain_prob": 80 }
      ]
    },
    { "area": "서귀포시", "days": [ ... ] }
  ]
}
```

- `icon`: `sun` · `cloud` · `rain` · `snow` · `fog`
- `days` 는 오늘부터 4일. 날씨 서비스가 응답하지 않으면 `503`.

### POST /agent/plan

요청:

```json
{ "message": "부모님과 2박 3일, 많이 걷지 않는 코스", "days": 2, "companions": "부모님", "start_date": "2026-12-01" }
```

- `message` 필수(1~500자). `days` 1~3(기본 2). `companions`, `start_date` 는 선택.
- 헤더 `X-Gemini-Key`(선택): 사용자가 설정 화면에 넣은 자기 Gemini 키. 있으면 이 요청은 그 키로 AI 를 부릅니다. 영문 · 숫자 · `_` · `-` · `.` 20~200자가 아니면 `422`.
  - 서버는 이 키를 **그 요청에만 쓰고 저장하지도, 로그에 남기지도 않습니다.** 키는 사용자의 기기(웹: 브라우저 저장소, 앱: 기기 보안 저장소)에만 있습니다.
  - 헤더가 없으면 지금까지처럼 서버의 키(없으면 규칙)로 짭니다.

응답:

```json
{
  "mode": "ai",
  "answer": "짧은 설명 글",
  "itinerary": [ ... Itinerary ... ],
  "sources": [ Spot, ... ],
  "notice": null,
  "saved_trip": { "id": 12, "title": "부모님과 2박 3일, 많이 걷지 않는 코스" }
}
```

- `saved_trip`: 로그인 토큰(`Authorization: Bearer …`)을 함께 보냈으면 서버가 만든 일정을 그 사람의 "내 여행"에 바로 저장하고, 저장한 일정의 번호와 제목을 돌려줍니다. 로그인하지 않았으면 `null`.
  - 제목은 `message` 의 앞 30자입니다. 지우려면 `DELETE /me/trips/{id}`.
  - 토큰이 틀렸거나 만료됐으면 `401` 을 내지 않고 로그인하지 않은 것으로 봅니다(일정은 그대로 짜 줍니다). 이용 정지된 계정과 저장에 실패한 경우에도 `null` 이고 일정은 그대로 옵니다.
  - 화면은 `saved_trip` 이 있으면 "자동으로 저장했어요"를 보여 주고, `null` 이면 지금까지처럼 "내 여행에 저장" 단추를 보여 줍니다.

- `notice`: 보통 `null`. 보낸 내 키로 일정을 받지 못해 다른 방식(서버 키 또는 규칙)으로 대신했을 때만 안내 글이 옵니다. 화면은 이 글을 결과 위에 보여 줍니다.
- `mode`: `ai`(AI 가 짠 일정) 또는 `rule`(AI 를 쓸 수 없을 때 규칙으로 짠 일정). 화면은 `rule` 일 때 "간단 추천" 표시를 붙입니다.
- `sources` 는 일정에 나온 관광지입니다. 일정의 `spot_id` 는 항상 `sources` 안에 있습니다.
- 하루 안의 항목은 오전 → 점심 → 오후 → 저녁 순으로 옵니다.
- 글에서 말한 관광지는 먼저 넣습니다(규칙 방식은 하루 3곳까지). 다 넣지 못하면 `answer` 에 넣지 못한 곳을 적어 줍니다.

### AI 사용량 — GET /me/ai-usage · GET /admin/ai-usage

`POST /agent/plan` 이 한 번 불릴 때마다 서버가 사용량 한 줄을 적습니다(로그인하지 않은 요청도 적고, 그때는 사용자 없음).
적는 것: 방식(`ai` · `rule`), 쓴 키(`user` 내 키 · `server` 서버 키 · `none` AI 를 쓰지 않음), 며칠 일정인지, 걸린 시간, AI 를 부른 횟수, 토큰 수. **요청 글 · 일정 내용 · 키는 적지 않습니다.**
토큰 수는 AI 가 도구를 부르며 오간 모든 왕복의 합입니다. 적는 데 실패해도 일정은 그대로 돌려줍니다.

두 주소 모두 `days`(1 ~ 90, 기본 30)를 받습니다. 날짜는 한국 시간 기준입니다.

```json
{
  "days": 30,
  "total": { "requests": 12, "ai_requests": 10, "rule_requests": 2, "user_key_requests": 3, "server_key_requests": 7,
             "tokens_in": 41200, "tokens_out": 5300, "tokens_total": 46500, "server_tokens_total": 31000 },
  "today": { ... 같은 모양 ... },
  "by_day": [ { "date": "2026-12-01", ... 같은 모양 ... } ],
  "by_user": [ { "user_id": "…", "email": "a@example.com", ... 같은 모양 ... } ],
  "truncated": false
}
```

- `server_tokens_total`: 서버 키로 쓴 토큰만 더한 값(서비스가 내는 몫). 내 키로 쓴 것은 그 사람의 몫입니다.
- `by_day`: 사용이 있던 날만, 최근 날짜가 먼저.
- `by_user`: `/admin/ai-usage` 에만 있습니다. 토큰을 많이 쓴 순으로 50명까지. 로그인하지 않은 요청은 `user_id` · `email` 이 `null` 인 한 줄로 묶입니다.
- `/me/ai-usage` 는 로그인한 본인의 것만 셉니다(이용 정지된 계정도 자기 사용량은 볼 수 있음).
- `truncated`: 기간 안의 기록이 1000줄 이상이라 최근 1000줄만 센 경우 `true`.
- 사용량 표가 아직 없으면(SQL `004_ai_usage.sql` 을 실행하지 않음) `503`.

### POST /agent/key-check

설정 화면의 "확인" 단추가 부릅니다. 본문은 없고 헤더 `X-Gemini-Key`(필수, 형식은 위와 같음)만 보냅니다.

```json
{ "ok": true, "message": "쓸 수 있는 키예요." }
```

- `ok` 가 `false` 면 `message` 에 까닭이 옵니다(키가 틀렸거나, AI 서비스에 닿지 못함).
- 헤더가 없거나 형식이 틀리면 `422`. 키는 저장하지 않습니다.

### GET /me

```json
{ "id": "사용자 UUID", "email": "user@example.com", "is_admin": false, "suspended": false }
```

- `is_admin`: 관리자면 `true`. 화면은 이 값으로 관리자 메뉴를 보일지 정합니다(막는 일은 서버가 합니다).
- `suspended`: 이용 정지된 계정이면 `true`. 정지된 계정은 찜 · 일정 주소가 모두 `403` 입니다. `/me` 와 누구나 보는 주소는 그대로 됩니다.

### 찜

- `GET /me/favorites?size=20&cursor=` → `{ "items": [ Spot, ... ], "next_cursor": 31 }` (최근에 찜한 순. 숨긴 곳은 빠짐)
- `GET /me/favorites/12` → `{ "spot_id": 12, "favorite": true }` (이 한 곳을 찜했는지. 상세 화면의 하트가 씁니다 — 목록이 나뉘어 오므로 목록에서 찾지 않습니다)
- `POST /me/favorites` 요청 `{ "spot_id": 12 }` → `201` `{ "spot_id": 12 }` (이미 찜했어도 201, 없는 관광지면 404)
- `DELETE /me/favorites/12` → `204` (본문 없음)

### TAMRA 다녀온 곳 (2026-12-04 추가)

TAMRA 3D 지도에서 장소를 "다녀왔어요"로 표시합니다. 장소 id 는 `GET /tamra/board` 의 `items[].id` 입니다. 표는 `supabase/migrations/008_tamra_visits.sql`.

- `GET /me/tamra/visits` → `{ "place_ids": ["saemju", "…"] }` (표시한 순서)
- `PUT /me/tamra/visits/saemju` → `200` `{ "place_id": "saemju" }` (이미 표시했어도 200, 없는 장소 id 면 404)
- `DELETE /me/tamra/visits/saemju` → `204` (표시가 없어도 204)

### 저장한 일정

- `GET /me/trips?size=20&cursor=` → `{ "items": [ { "id": 3, "title": "부모님과 제주", "itinerary": [ ... ], "created_at": "2026-12-01T03:00:00+00:00" } ], "next_cursor": null }` (최근에 저장한 순)
- `POST /me/trips` 요청 `{ "title": "부모님과 제주", "itinerary": [ ... ] }` → `201` 저장된 일정
- `DELETE /me/trips/3` → `204` (내 일정이 아니면 404)

## 관리자 주소

서버 환경변수 `ADMIN_EMAILS` 에 적힌 이메일로 로그인한 사람만 쓸 수 있습니다. 토큰이 없으면 `401`, 로그인은 했지만 관리자가 아니면 `403` 입니다. 지우는 주소는 없습니다 — 사용자는 정지하고 여행지는 숨깁니다(둘 다 되돌릴 수 있음).

### 사용자

- `GET /admin/users?q=&size=20&cursor=` → 최근에 가입한 순. `q` 는 이메일 일부.

```json
{
  "items": [
    { "id": "사용자 UUID", "email": "user@example.com", "suspended": false, "created_at": "2026-12-01T03:00:00+00:00", "favorite_count": 4, "trip_count": 1 }
  ],
  "next_cursor": null
}
```

- `PATCH /admin/users/{id}` 요청 `{ "suspended": true }` → 고친 뒤의 사용자. 없는 사용자면 `404`, 자기 자신을 정지하려 하면 `400`.

### 여행지

- `GET /admin/spots?q=&hidden=&size=20&cursor=` → `{ "items": [ AdminSpot, ... ], "next_cursor": 20, "total": 68 }`. 숨긴 곳도 함께 옵니다. `hidden=true` 면 숨긴 곳만, `hidden=false` 면 보이는 곳만.
- AdminSpot 은 Spot 에 `hidden`(숨김 여부)과 `source`(`sample` · `tourapi` · `admin`)가 더해진 모양입니다.
- `POST /admin/spots` → `201` AdminSpot. 필수는 `title`(1~60자), `category`, `area`. 선택은 `address`, `one_liner`, `overview`, `theme_tags`(5개까지), `indoor`, `lat`, `lng`, `image_url`(`https://` 로 시작하거나 서버 사진 폴더의 `/photos/파일.jpg`), `image_credit`(200자까지, 저작자 · 라이선스), `image_source_url`(`https://`).
- `PATCH /admin/spots/{id}` → 고친 뒤의 AdminSpot. 보낸 칸만 고칩니다. 숨기려면 `{ "hidden": true }`, 다시 보이려면 `{ "hidden": false }`. 사진도 `image_url` · `image_credit` · `image_source_url` 로 바꿉니다(받는 모양은 추가와 같음, 엉뚱한 주소는 `422`). 출처 두 칸(`image_credit` · `image_source_url`)은 빈 글자 `""` 로 보내면 지워집니다 — 사진을 바꿀 때 옛 사진의 출처가 남지 않게 하려는 것입니다. 없는 번호면 `404`, 보낸 칸이 없으면 `400`.
- `category` · `area` · `theme_tags` 는 `/meta` 의 선택지 안에서만 받습니다. 밖의 값이면 `422`.

### AI 명령으로 여행지 고치기 (2026-12-07 추가)

관리자가 글로 명령하면 Gemini 가 수정안을 내고, 관리자가 고른 줄만 저장합니다. **미리보기(propose)는 DB 를 바꾸지 않습니다.**

- AI 명령이 바꿀 수 있는 칸은 `one_liner`(1~120자) · `category` · `area` · `theme_tags`(5개까지) · `indoor` 다섯 개뿐입니다(번역 칸은 아래 번역 제안이 따로 냅니다).
  이름 · 주소 · 좌표 · 사진 · 출처 · 숨김 · 소개(`overview`)는 바꾸지 못하고, 여행지를 새로 만들거나 지우지도 못합니다.
- `category` 는 `/meta` 의 `categories` · `place_categories` · `food_categories`, `area` · `theme_tags` 는 `areas` · `themes` 안의 값만 받습니다.
- 규칙을 어긴 수정안(없는 번호 · 허용하지 않은 칸 · 선택지 밖 · 길이 초과 · 지금 값과 같음)은 서버가 버립니다.

`POST /admin/ai/propose` 요청 `{ "command": "요약이 비어 있는 관광지에 한 줄 요약 채워 줘", "category": "관광지" }`
- `command` 2~300자. `category` 는 선택 — 주면 그 분류만 대상으로 합니다. 숨기지 않은 곳 중 번호 순으로 최대 150곳을 AI 에게 보냅니다.
- 응답:
```json
{
  "summary": "요약이 빈 3곳에 한 줄 요약을 채웠습니다.",
  "checked": 83,
  "dropped": 0,
  "proposals": [
    { "spot_id": 12, "title": "성산일출봉", "field": "one_liner", "before": "", "after": "해 뜨는 바다 위 분화구", "reason": "요약이 비어 있음" }
  ]
}
```
- `dropped` 는 AI 가 냈지만 서버가 버린 줄 수입니다(규칙 위반 · 지금 값과 같음). AI 의 `summary` 와 실제 수정안 수가 다를 수 있어 화면이 함께 보여 줍니다.
- `before` 는 서버가 DB 에서 읽은 지금 값입니다(AI 가 정하지 않음). `theme_tags` 는 글자 목록, `indoor` 는 `true`/`false` 입니다.
- 서버에 AI 키가 없으면 `503`, AI 가 답하지 못하면 `502`. 사용량은 `ai_usage` 표에 서버 키로 한 줄 적습니다.

`POST /admin/ai/translate/propose` 요청 `{ "lang": "en" }` (`en` 영어 · `zh` 중국어 번체) — 여행지 이름 · 한 줄 요약 번역 제안 (2026-12-07 추가)
- 아카이브에 나오는 분류의 숨기지 않은 여행지 중, 그 언어 번역이 아직 비어 있는 곳을 번호 순으로 **한 번에 30곳**까지 AI 에게 보냅니다. 다 되면 다시 눌러 이어서 합니다. 모두 번역돼 있으면 AI 를 부르지 않고 `checked: 0`.
- 응답은 `POST /admin/ai/propose` 와 같은 모양(`summary` · `checked` · `dropped` · `proposals`)이고, `field` 는 `title.en` · `one_liner.en` · `title.zh` · `one_liner.zh`("칸.언어") 입니다. `before` 는 지금 저장된 번역(없으면 빈 글자).
- 서버가 버리는 줄: 번역에 한글이 남음 · 비어 있음 · 길이 초과(이름 80자 · 요약 120자) · 없는 번호 · 지금 값과 같음. 이름은 공식 / 통용 표기를 쓰도록 AI 에게 지시합니다.
- **저장 · 되돌리기는 아래 apply · undo 를 그대로 씁니다**(번역 칸은 `spot_translations` 표에 저장 — 011 마이그레이션 필요). 되돌리면 그 칸은 빈 글자가 되어 한국어로 보입니다.
- 서버에 AI 키가 없으면 `503`, AI 가 답하지 못하면 `502`, 지원하지 않는 언어는 `422`. 사용량은 `ai_usage` 표에 서버 키로 한 줄 적습니다.

`POST /admin/ai/apply` 요청 `{ "command": "…", "changes": [ { "spot_id": 12, "field": "one_liner", "before": "", "after": "해 뜨는 바다 위 분화구" } ] }`
- 관리자가 체크한 줄만 보냅니다(1~200줄). 서버가 칸 · 값을 다시 검사하고, 틀리면 `422`.
- 지금 DB 값이 `before` 와 다르면(그사이 누가 고침) 그 줄은 저장하지 않고 `conflicts` 로 돌려줍니다.
- 응답 `{ "edit_id": 5, "applied": [ 변경 줄, ... ], "conflicts": [ 변경 줄, ... ] }`. 저장된 줄이 없으면 `edit_id` 는 `null` 이고 기록도 남기지 않습니다.

`GET /admin/ai/edits?size=20` → `{ "items": [ { "id": 5, "admin_email": "admin@example.com", "command": "…", "changes": [ 변경 줄(title 포함), ... ], "created_at": "…", "undone_at": null } ] }` 최근 순.

`POST /admin/ai/edits/{id}/undo` → `{ "edit_id": 5, "restored": [ 변경 줄, ... ], "conflicts": [ 변경 줄, ... ] }`
- 지금 값이 그때 저장한 `after` 와 같은 칸만 `before` 로 돌립니다. 그 뒤에 또 고친 칸은 건드리지 않고 `conflicts` 로 알립니다.
- 없는 기록이면 `404`, 이미 되돌린 기록이면 `409`.

### TAMRA 아카이브 항목 관리 (2026-12-07 추가)

`tamra_items` 표의 항목(신화 · 전통주 · 향토음식 · 장소)을 관리자가 추가 · 수정 · 숨김 · 복구합니다. 지우는 주소는 없습니다(숨겼다가 복구).
아카이브에 함께 나오는 여행지(`spot-번호`)는 "여행지" 주소(`/admin/spots`)로, 양조장은 파일(`api/data/tamra_breweries.json`)로 관리합니다.
DB 에 `supabase/migrations/010_tamra_hidden.sql`(숨김 칸)을 먼저 실행해야 합니다.

- `GET /admin/archive?hidden=` → `{ "items": [ AdminArchiveItem, ... ], "total": 20 }`. 화면 순서(`sort_no`)대로. `hidden=true` 면 숨긴 것만, `false` 면 보이는 것만.
  AdminArchiveItem 은 TamraItem 에 `hidden`(숨김 여부)이 더해진 모양입니다.
- `POST /admin/archive` → `201` AdminArchiveItem.
  - 필수: `category`(`myth` · `spirit` · `food` · `place`), `course`(`seolmundae` · `yeongdeung` · `jacheongbi`), `name.ko`(1~60자), `summary.ko`(1~300자).
  - 선택: `name.en` · `name.zh` · `summary.en` · `summary.zh`(비우면 한국어를 그대로 씀), `weather`, `guide`, `location`(`{lat, lng}`, 제주 근처만), `image`(`url` 은 `https://`, `shows` · `license` · `author` · `source_url`).
  - `id` 는 서버가 `분류-짧은번호`(예: `food-a1b2c3`)로 정하고, `source` 는 `{ "type": "sample", "name": "TAMRA 아카이브(관리자 등록)" }`, 순서는 같은 분류의 맨 뒤입니다.
- `PATCH /admin/archive/{id}` → 고친 뒤의 AdminArchiveItem. 보낸 칸만 고칩니다(`name` · `summary` 는 세 언어를 함께 보냄). 숨기려면 `{ "hidden": true }`, 복구는 `{ "hidden": false }`. 위치 · 사진을 지우려면 `null`. 없는 id 면 `404`, 보낸 칸이 없으면 `400`.
- 숨긴 항목은 `GET /tamra/items` 목록에서 빠지고, `GET /tamra/items/{id}` 는 `404` 입니다(웹 · 앱 모두).
- 주의: `python -m tools.sync_tamra` 로 샘플 파일을 다시 넣으면 샘플 20건의 내용은 파일 값으로 돌아갑니다(숨김 상태와 관리자가 추가한 항목은 남음).

### 제주어 사전 관리 (2026-12-07 추가)

제주어 사전(`GET /tamra/dialect`)의 낱말을 관리자가 추가 · 수정 · 숨김 · 복구합니다. 지우는 주소는 없습니다(숨겼다가 복구).
DB 에 `supabase/migrations/011_tamra_dialect.sql`(표 + 처음 22개)을 먼저 실행합니다. 실행 전에는 서버가 JSON 파일을 읽어 공개 사전은 그대로 나오지만, 관리자 주소의 저장은 실패합니다.
**출처 규칙**: 사전은 "열어 확인한 출처만 적는다"는 약속으로 만들어졌습니다. 그래서 출처(`sources`)가 1개 이상(이름 + `http(s)` 주소) 있어야 저장되고, `verified`(출처를 열어 확인함)를 `true` 로 해야 공개 사전에 나옵니다. AI 가 지어낸 뜻을 넣는 길은 없습니다.
사전 낱말만 다룹니다. 여행 제주어(`/tamra/dialect/travel`)와 번역기(AI)의 어미 · 예문 보조 자료는 아직 파일을 읽습니다.

- `GET /admin/dialect?hidden=` → `{ "items": [ AdminDialectItem, ... ], "total": 22 }`. 화면 순서(`sort_no`)대로. `hidden=true` 면 숨긴 것만, `false` 면 보이는 것만.
  AdminDialectItem 은 공개 낱말(`id` · `word` · `category` · `standard` · `explain` · `en` · `also` · `sources`)에 `verified` · `hidden` · `note`(내부 메모, 공개 안 함)가 더해진 모양입니다.
- `POST /admin/dialect` → `201` AdminDialectItem.
  - 필수: `word`(1~40자), `category`(1~30자, 자유 글), `standard`(1~200자), `explain`(1~1200자), `sources`(1~5개, 각 `name` 1~200자 + `url` `http://` 또는 `https://`).
  - 선택: `en`(~300자), `also`(다른 표기, 10개까지), `note`(~500자), `verified`(기본 `false` = 임시 저장, 공개 안 됨).
  - `id` 는 서버가 `d-짧은번호`(예: `d-a1b2c3`)로 정하고, 순서는 맨 뒤입니다.
- `PATCH /admin/dialect/{id}` → 고친 뒤의 AdminDialectItem. 보낸 칸만 고칩니다. 숨기려면 `{ "hidden": true }`, 복구는 `{ "hidden": false }`, 공개하려면 `{ "verified": true }`. `sources` 를 보내면 1개 이상이어야 합니다. 없는 id 면 `404`, 보낸 칸이 없으면 `400`, 칸에 `null` 을 보내면 `422`.
- 번역기(`POST /tamra/dialect/translate` · `/listen`)의 근거 낱말도 같은 DB 사전을 읽습니다. 추가 · 수정은 바로 반영되고, 숨기거나 확인(`verified`) 전인 낱말은 근거에서 빠집니다. 표가 없거나 비어 있으면 JSON 파일을 읽습니다.

## 기업 주제 (2026-11-28 추가, 11-29 기업의 과제 조건 반영)

기업이 낸 질문 세 가지를 지금 있는 데이터로 푼 샘플 기능입니다. 로그인 없이 볼 수 있습니다. 계산은 `api/services/topics.py`, 글과 샘플 자료는 `api/data/topic_coast.json` · `topic_global.json` · `topic_local.json` 에 있습니다.

### GET /topics

```json
[ { "id": "coast", "company": "트윈쉽스", "field": "관광",
    "question": "여행자가 제주 해안의 관광지 · 명소 · 포구를 미리 보고 즐길 수 있게 하려면?",
    "title": "미리 보는 제주 해안", "summary": "...",
    "brief": { "scope": "제주 해안의 관광지 · 명소 · 포구", "target": "여행자", "format": "자유 — ...",
               "story": "해녀와 제주어 — 해안에서 만나는 바다 낱말",
               "rules": ["운항 시간 · 요금 · 개방 여부는 지어내지 않고 공식 링크로 안내합니다.", "..."],
               "present": ["누구를 위한 것인지 한 문장으로 말하기", "..."],
               "notice": "학습용 결과물입니다. 공식 안내가 아닙니다." } } ]
```

- `id` 는 `coast` · `global` · `local` 세 가지이고, 이 순서로 옵니다.
- `brief` 는 기업이 과제 소개 영상에서 내건 조건입니다 — 범위(`scope`) · 대상(`target`) · 형식(`format`), 만들 때 지킬 것(`rules`), 발표에서 보여 줄 것(`present`). `story` 는 이 샘플이 고른 제주 이야기입니다.
- 화면은 `brief.notice`(학습용 표시)를 주제 화면 맨 위에 늘 보여 줍니다.

### GET /topics/coast

바다 테마의 실외 여행지(위치가 있는 곳)를, 섬 가운데에서 본 방향으로 줄 세워 돌려줍니다. 북쪽(제주공항 쪽)에서 시작해 시계 방향으로 한 바퀴입니다.

```json
{
  "sections": [ { "id": "north", "label": "북쪽 해안", "count": 3 } ],
  "kinds": ["포구 · 항", "해변", "해안 명소"],
  "items": [ { "...Spot 의 모든 값": "", "kind": "해변", "section": "north" } ],
  "story": { "title": "해녀의 바다 낱말", "intro": "...", "words": [ { "word": "바당", "meaning": "바다" } ] },
  "manners": ["해녀 작업장(불턱 · 탈의장)과 마을어장은 일터입니다. ... 보기만 합니다."],
  "official": { "note": "운항 시간 · 요금 · 개방 여부는 이 화면에 적지 않았습니다. ...",
                "links": [ { "label": "비짓제주 (제주관광공사)", "what": "관광지 개방 · 요금 · 섬 여객선 안내", "url": "https://www.visitjeju.net" } ] }
}
```

- `sections` 는 늘 `north` · `east` · `south` · `west` 네 개입니다. `count` 는 그 구간의 곳 수.
- `items[].kind` 는 이름으로 가립니다 — "포구 · 등대 · ○○항"이면 `포구 · 항`, "해수욕장 · 해변"이면 `해변`, 나머지는 `해안 명소`.
- 한 번에 모두 옵니다(나눠 받지 않음). 구간 · 종류로 거르는 일은 화면이 합니다.
- `story`(제주 이야기) · `manners`(보기만 할 곳) · `official`(공식 링크)는 기업의 조건이라 늘 함께 옵니다. 운항 시간 · 요금 · 개방 여부는 응답 어디에도 넣지 않습니다.

### GET /topics/global

| 쿼리 | 뜻 |
|---|---|
| `lang` | `en`(기본) · `zh-TW`(번체) · `zh`(간체) · `ja`. 모르는 값이면 영어로 돌려줍니다 |

```json
{
  "lang": "en",
  "langs": [ { "code": "en", "label": "English" } ],
  "labels": { "why": "Why Jeju", "quiz": "Find your Jeju", "quiz_hint": "...", "result": "Your Jeju is",
              "retry": "Start over", "picks": "Places to start with", "tips": "Good to know",
              "detail": "See details", "more": "See more places like this", "korean_note": "...",
              "menu": "Read the menu", "menu_hint": "...", "wrong": "Apps say", "map": "Open in Google Maps",
              "korean": "Korean name", "seogwipo": "Seogwipo", "links": "Official sites", "learning": "Student project. ..." },
  "hero": { "title": "...", "body": "..." },
  "reasons": [ { "title": "...", "body": "..." } ],
  "tips": [ { "title": "...", "body": "..." } ],
  "themes": { "바다": "Sea" },
  "picks": [ { "theme": "바다", "name": "Udo Island", "blurb": "...", "korean": "우도", "seogwipo": false,
               "maps_url": "https://www.google.com/maps/search/?api=1&query=33.5,126.95", "spot": { "...Spot": "" } } ],
  "menu": [ { "korean": "몸국", "roman": "Momguk", "wrong": "Body Soup", "name": "Gulfweed and pork soup", "what": "..." } ],
  "links": [ { "label": "Visit Jeju (official tourism site)", "url": "https://www.visitjeju.net/en" } ],
  "quiz": [ { "id": "q1", "text": "...", "options": [ { "theme": "바다", "label": "..." } ] } ]
}
```

- `picks[].spot` 은 DB 에서 같은 이름으로 찾은 여행지입니다. 못 찾았거나 숨긴 곳이면 `null` 이고, 화면은 글만 보여 줍니다.
- `picks[].korean` 은 우리말 이름(택시 · 식당에서 보여 주는 용도), `seogwipo` 는 서귀포시에 있는 곳인지, `maps_url` 은 좌표로 여는 구글 지도 주소입니다. 위치를 모르면 `maps_url` 은 `null` 이고 화면은 링크를 그리지 않습니다.
- `menu` 는 번역 앱이 틀리는 제주 음식입니다. `wrong` 은 앱이 내놓는 틀린 이름(없으면 `null`), `name` · `what` 은 고른 말로 된 알맞은 이름과 설명입니다.
- `links` 는 공식 사이트입니다(말에 따라 주소가 다릅니다). 입국 규정 · 버스 노선처럼 바뀌는 정보는 본문에 적지 않고 여기로 보냅니다.
- `picks[].theme` 과 `quiz[].options[].theme` 은 우리말 테마 이름입니다. 화면은 가장 많이 고른 테마(같으면 먼저 고른 것)를 결과로 삼고, 그 테마의 `picks` 를 보여 줍니다. 보여 줄 이름은 `themes` 에서 찾습니다.

### GET /topics/local

| 쿼리 | 뜻 |
|---|---|
| `month` | 1~12. 없으면 한국 시각의 이번 달. 범위를 벗어나면 422 |

```json
{
  "month": 11,
  "notice": "학습용 결과물입니다(공식 안내가 아닙니다). ...",
  "company": { "name": "탐라아라길 양조장", "where": "제주시 구좌읍", "name_story": "...", "history": ["..."],
               "lineup": [ { "group": "꽃술 3종", "items": ["동백꽃", "유채꽃", "메밀꽃"] } ],
               "source": "탐라아라길 양조장의 과제 소개 영상 (2026년 11월)", "confirm": "도수 · 원료 · ... 회사에 확인한 정보만 쓰세요." },
  "flowers": [ { "id": "camellia", "name": "동백", "months": [12, 1, 2, 3], "story": "...", "in_bloom": false } ],
  "drinks": [ { "id": "omegi", "name": "오메기술", "kind": "맑은 술(약주)", "strength": "13~16도 안팎 (만드는 곳마다 다름)",
                "story": "...", "taste": "...", "pairing": ["옥돔구이", "빙떡"] } ],
  "products": [ { "id": "bangeo", "name": "방어", "kind": "수산물", "area": "모슬포", "months": [11, 12, 1, 2],
                  "note": "...", "in_season": true } ],
  "breweries": [ { "id": "jeju-saemju", "name": "제주샘주", "area": "제주시", "town": "애월읍",
                   "lat": 33.433, "lng": 126.357, "drinks": ["오메기술", "고소리술"], "note": "..." } ]
}
```

- `company` 는 주제를 낸 양조장의 소개입니다. 과제 소개 영상에 나온 것만 담았고, 도수 · 원료 · 판매처는 넣지 않았습니다(`confirm` 이 그 안내).
- `flowers` 는 꽃술의 꽃 세 가지입니다. `in_bloom` 은 `month` 에 피는지. 순서는 바뀌지 않습니다.
- `products` 는 `month` 에 제철인 것(`in_season` = true)이 앞에 옵니다.
- `breweries` 의 위치는 마을 수준의 대략 값입니다. 화면은 `notice` 를 반드시 함께 보여 줍니다.

## TAMRA JEJU 샘플 (2026-12-01 추가)

TAMRA JEJU(신화 · 전통주 · 미식 페어링) 화면에 쓸 샘플 20건입니다. DB 표는 `tamra_items`(supabase/migrations/005_tamra.sql), 넣는 도구는 `python -m tools.sync_tamra`.
신화 이름만 공공데이터(제주특별자치도_제주신화전설_삽화_정보)에서 가져왔고, 나머지 설명은 샘플입니다. 사진은 위키미디어 커먼즈의 CC0 · 퍼블릭 도메인만 씁니다.

### GET /tamra/items

| 쿼리 | 뜻 |
|---|---|
| `category` | `myth` · `spirit` · `food` · `place` 중 하나. 없으면 전부. 다른 값이면 422 |
| `course` | `seolmundae` · `yeongdeung` · `jacheongbi` 중 하나. 없으면 전부. 다른 값이면 422 |
| `weather` | `rain`(비 오는 날) · `wind`(바람 부는 날) · `clear`(맑은 날) 중 하나. 그 날씨에 어울리는 것만. 다른 값이면 422 (2026-12-01 추가) |

```json
{
  "notice": "학습용 샘플 데이터입니다. ...",
  "total": 20,
  "items": [
    {
      "id": "myth-seolmundae", "category": "myth", "course": "seolmundae",
      "name": { "ko": "설문대할망", "en": "Seolmundae Halmang", "zh": "Seolmundae Halmang（創世女神）" },
      "summary": { "ko": "...", "en": "...", "zh": "..." },
      "location": null,
      "image": { "url": "https://upload.wikimedia.org/...", "shows": "설문대할망 조형물", "license": "CC0",
                 "author": "Bernard Gagnon", "source_url": "https://commons.wikimedia.org/wiki/File:..." },
      "source": { "type": "public-data", "name": "제주특별자치도_제주신화전설_삽화_정보", "url": "https://www.data.go.kr/data/15051457/fileData.do" },
      "weather": ["clear"],
      "guide": [],
      "related": ["spirit-omegi", "food-momguk", "place-yongduam"]
    }
  ]
}
```

- `weather` 는 어울리는 날씨(`rain` · `wind` · `clear`)의 목록입니다. 화면의 날씨 퀵 필터가 씁니다.
- `guide` 는 술 마시는 여행자를 위한 표시로, 전통주 · 향토음식에만 있습니다(다른 분류는 빈 목록). `transit`(대중교통 · 택시 추천, 시음이 핵심) · `delivery`(현장 구매 · 택배 가능) · `corkage`(콜키지 가능 / 매장 판매). 샘플 값입니다.
- `related` 는 함께 보면 좋은 다른 항목의 `id` 목록입니다(예: 몸국 → 오메기술). 화면의 "함께 보기" 링크가 씁니다. 목록에 없는 id 는 넣지 않습니다.

- 순서는 샘플(신화 → 전통주 → 향토음식 → 장소, 그 안에서는 넣은 순서) 다음에 여행지(번호 순)입니다. 나눠 받지 않고 한 번에 줍니다.

#### 여행지도 아카이브 모양으로 (2026-12-07 추가)

관리자 탭의 여행지(`spots` 표, 숨긴 곳 제외)를 같은 모양으로 바꿔 샘플 뒤에 붙입니다. 데이터는 `spots` 한 곳에만 있어 관리자가 고치면 바로 반영됩니다. 숙소 · 병원 같은 편의 시설은 넣지 않고, 샘플과 이름이 같은 곳(성산일출봉 · 우도 …, 띄어쓰기 무시)도 샘플 한 건만 남깁니다.

| 칸 | 여행지에서 정하는 법 |
|---|---|
| `id` | `spot-` + 여행지 번호 (예: `spot-1`) |
| `category` | 음식점 · 추천 식당(한식 · 해산물 · 고기구이 · 국수 · 카페) → `food`, 관광지 · 문화시설 · 축제 · 레포츠 · 쇼핑 → `place` |
| `course` | 음식 · 시장 · 체험 · 카페 → `jacheongbi`(자청비, 농사 · 먹거리), 바다 · 폭포 · 드라이브 → `yeongdeung`(영등할망, 바람 · 바다), 나머지(오름 · 숲 · 역사 …) → `seolmundae`(설문대할망) |
| `weather` | 실내 → `rain`, 바다 · 드라이브 → `wind`, 실외 → `clear` (여럿일 수 있음) |
| `name` · `summary` | 여행지의 `ko` 는 한국어. `en` · `zh` 는 `spot_translations` 표(`supabase/migrations/012_spot_translations.sql`)에 번역이 있는 칸만 그 값이고, 없거나 표가 없으면 한국어(칸마다 따로 되돌아감). 요약은 한 줄 소개(없으면 소개 글 앞부분) |
| `image` | 사진 주소 · 출처(`image_credit` 을 ` · ` 로 나눠 저작자 · 라이선스) · 원본 주소. 사진이 없으면 null |
| `source` | TourAPI 에서 받은 곳은 `public-data`(한국관광공사 TourAPI), 샘플 · 관리자가 넣은 곳은 `sample` |
| `guide` · `related` | 빈 목록 |
- `location` 은 장소에만 있는 대략 값(`{ "lat", "lng" }`)이고 없으면 null 입니다.
- `image.shows` 는 사진이 실제로 보여 주는 것입니다(예: 빙떡 자리에 메밀 사진). 화면은 사진 아래에 함께 적어 줍니다.
- `source.type` 이 `sample` 이면 직접 쓴 예시라는 뜻입니다.

### GET /tamra/items/{id}

위 `items` 의 한 건. `spot-번호` 면 그 여행지(숨긴 곳 · 편의 시설은 404). 없는 id 면 404 `{ "detail": "TAMRA 항목을 찾을 수 없습니다." }`.

### GET /tamra/breweries — 술길 양조장 (2026-12-04 추가)

자료는 `api/data/tamra_breweries.json` 한 파일입니다(손으로 출처를 확인한 곳만). 로그인 없이 누구나 받습니다.

```json
{ "checked": "2026-12-07", "course_note": "…", "notice": "…예약 전에 공식 예약 페이지나 전화로 확인…19세…운전…", "total": 9,
  "breweries": [ { "id": "saemju", "name": "제주샘주", "kind": "traditional", "area": "제주시 애월읍",
    "address": "…", "tel": "064-799-4225", "status": "open", "course": "jacheongbi",
    "highlight": { "name": "고소리술", "note": "…" }, "summary": "…",
    "tour":    { "ok": true, "text": "…", "source": "https://…" },
    "tasting": { "ok": true, "text": "…", "source": "https://…" },
    "buy":     { "ok": null, "text": "…", "source": "https://…" },
    "hours": "…", "nearby_spots": [ { "name": "…", "note": "…" } ], "nearby_food": [ … ],
    "sources": [ { "label": "…", "url": "https://…" } ],
    "tours": [ { "id": "magpie-weekend", "name": "양조장 투어 (주말)", "kind": "guided",
      "price": "1인 20,000원", "schedule": "토 · 일 13:00 · 14:00 · 16:00 · 18:00", "duration": "…", "group": null,
      "age": "…", "language": "한국어 (영어 투어는 이메일로 문의)", "booking_label": "네이버 예약",
      "booking_url": "https://naver.me/…", "inquiry_email": "info@magpiebrewing.com", "note": "…",
      "source": "https://…", "checked": "2026-12-07" } ] } ] }
```

- `tours`(2026-12-07 추가): 투어 · 체험 상세. 투어가 없거나 아직 정리하지 않은 곳은 빈 목록입니다. 맥파이 · 제주맥주 · 제주곶밭에 먼저 넣었습니다.
  - `kind`: `guided`(안내 투어) · `self_guided`(스스로 둘러보기) · `class`(클래스) · `diy`(만들기 체험) · `group`(단체).
  - `price` · `schedule` · `duration` · `group` · `age` · `language` · `booking_*` · `inquiry_email` 이 `null` 이면 공식 자료에서 **확인하지 못한 것**입니다(예: 제주맥주는 요금 · 시간표를 공개하지 않음). 화면은 "예약 페이지에서 확인"으로 보여 주고, 값을 지어내지 않습니다.
  - `booking_url` 은 공식 예약(또는 `booking_label` 에 "대행 사이트"로 밝힌 예약 대행) 주소입니다. 우리는 예약 · 결제를 하지 않고 연결만 합니다. `inquiry_email` 은 영어 투어 같은 문의 메일 주소입니다.
  - 투어마다 근거 `source` 와 확인한 날 `checked` 가 있습니다.
- `nearby_auto`(2026-12-08 추가): 양조장 가까이 있는 **DB 관광지**를 거리순으로 최대 4곳 붙인 보조 목록입니다. 손으로 조사한 `nearby_spots` · `nearby_food` 가 먼저이고 이것은 그 뒤에 덧붙입니다.
  - 각 칸: `spot_id` · `name` · `category` · `address` · `distance_km`(직선 거리, 소수 한 자리) · `approx`.
  - `approx` 가 `true` 면 양조장 좌표가 대략이라 거리도 대략입니다.
  - 관광지 · 문화시설 · 레포츠만 붙이고(음식점은 손 조사 목록만 씁니다), 8km 보다 먼 곳과 손 조사 목록에 이미 있는 곳은 뺍니다.
  - 양조장 좌표가 없는 곳(벨라페트라 · 제주맥주 · 제주곶밭)이나 DB 를 읽지 못할 때는 빈 목록 또는 칸 없음입니다. 이동 시간은 주지 않습니다(직선 거리만).
- `kind`: `traditional`(전통주) · `soju` · `beer` · `fruit`(과실주) · `wine`.
- `course`: 지역을 보고 어울리는 신화 코스에 임의로 배치한 값(`seolmundae` · `yeongdeung` · `jacheongbi`). 날씨 칸은 없습니다 — 양조장은 어느 날씨에도 방문할 수 있어, 화면은 날씨 거르기와 관계없이 보여 줍니다.
- `status`: `open`(운영 확인) · `check`(방문 전 확인 필요) · `private`(상시 개방 안 함).
- `tour` · `tasting` · `buy` 의 `ok`: `true` 가능 · `false` 안 함 · `null` 확인 못 함(⏳). 확정한 칸(`true`/`false`)에는 늘 `source` 가 있습니다.
- `highlight` 는 카드 썸네일에 크게 보이는 대표 상품입니다. 사진은 없습니다(상품 사진은 업체 허락이 필요).
- 주변 음식점의 콜키지(술 반입)는 확인하지 못해 넣지 않았습니다.


### GET /tamra/breweries/{id}/course — 양조장 하루 코스 (2026-12-08 추가)

투어(또는 방문) 시각에서 거꾸로 짜서 앞뒤 관광지 · 음식점을 붙입니다. 로그인 없이 누구나 받습니다. 숫자 칸이 비어 있는 곳은 코스에서 빠지고 `omitted` 에 이유가 나옵니다.

| 쿼리 | 뜻 |
|---|---|
| `day` (필수) | `mon` … `sun` |
| `tour` | 투어 id (예: `magpie-weekday`). 없거나 그 요일에 없으면 방문 코스 |
| `at` | `HH:MM`. 투어 시작 시각 고르기, 또는 방문 코스의 도착 시각(기본 13:00) |

```json
{ "brewery_id": "magpie", "day": "wed", "mode": "tour", "tour_id": "magpie-weekday",
  "steps": [ { "kind": "spot", "start": "16:33", "end": "17:33", "name": "불탑사 · 원당사지", "note": "…", "travel_min": 15 },
             { "kind": "tour", "start": "18:00", "end": "18:40", "name": "양조장 투어 (평일)", "note": "", "travel_min": null },
             { "kind": "taproom", "start": "18:40", "end": "19:10", "name": "탭룸 자유 시간", "note": "자료에 없어 30분으로 가정", "travel_min": null },
             { "kind": "meal", "start": "19:27", "end": "20:27", "name": "고우니가든", "note": "…", "travel_min": 17 } ],
  "omitted": [ { "name": "도련 감귤나무 숲", "reason": "운영 시간(10:30-17:00)에 맞지 않음" } ],
  "notes": [ "이동은 직선 거리를 시속 30km 로 어림하고 10분을 더한 추정입니다. …" ] }
```

- `mode`: `tour`(투어 시각에 맞춤) · `visit`(시작 시각이 없는 곳 · 요일에 투어가 없을 때). 시각은 모두 **추정**입니다(이동 = 직선 거리 ÷ 30km/h + 10분, 관광지 · 식사 60분, 탭룸 30분 가정).
- 점심은 11~15시, 저녁은 17시 이후에 시작할 때만 넣습니다.
- 방문 코스(`mode: visit`)도 도착 시각 앞에 점심과 관광지를 붙이고(관광지 → 식사 → 방문), 방문 뒤 저녁은 붙이지 않습니다.
- 휴무 요일이면 `steps` 가 비고 `omitted` 에 이유가 나옵니다. 잘못된 `day` · `at` 은 422, 없는 양조장은 404.
- 계산용 숫자 칸(모두 선택): 양조장 `open_days` · `open`, 투어 `days` · `starts` · `minutes`, 근처 항목 `km` · `open` · `closed_days` · `slot`(관광지) · `meal`(음식점). `/tamra/breweries` 응답에도 그대로 실립니다.

### 관리자: 양조장 하루 코스 숫자 칸 (2026-12-08 추가)

양조장 자료는 저장소의 JSON 파일이라 운영 서버가 고쳐 쓸 수 없습니다. 그래서 **코스 숫자 칸만** DB 표(`tamra_brewery_course`, 013 SQL)에 덮어쓴 값으로 저장하고, 서버가 읽을 때 JSON 위에 얹습니다. 소개 · 투어 설명 · 출처 같은 글은 계속 파일에서 옵니다. 표가 없거나 비어 있으면 JSON 값을 그대로 씁니다. 공개 주소(`/tamra/breweries`, `/tamra/breweries/{id}/course`)에도 덮어쓴 값이 반영됩니다.

- `GET /admin/breweries/course` → `{ "items": [ { "brewery_id", "name", "edited", "course": {...} } ], "total": 9 }`. `course` 는 지금 적용 중인 값(원본 + 덮어쓴 값).
- `PUT /admin/breweries/{id}/course` 본문(모두 선택, 보낸 칸만 덮어씀):

```json
{ "open_days": ["wed","thu","fri","sat","sun"], "open": "12:00-20:00",
  "tours": { "magpie-weekday": { "days": ["mon","tue","wed","thu","fri"], "starts": ["18:00"], "minutes": 40 } },
  "nearby": { "금뽕똘": { "km": 2.5, "open": "11:00-16:00", "closed_days": ["sun"], "slot": null, "meal": "lunch" } } }
```

  `tours` 의 키는 투어 id, `nearby` 의 키는 근처 장소 이름(그 양조장의 `nearby_spots` · `nearby_food` 에 있는 것). 이 양조장에 없는 키 · 잘못된 요일(`mon`…`sun` 밖) · `"HH:MM"` 이 아닌 시각 · 여는 시각이 닫는 시각보다 늦은 `open` · 음수 `km` 는 `422`, 없는 양조장은 `404`. 고친 뒤의 항목(`edited: true`)을 돌려줍니다.
- `DELETE /admin/breweries/{id}/course` → 덮어쓴 값을 지우고 원본 값의 항목(`edited: false`)을 돌려줍니다. 원본 글은 지워지지 않습니다.

### GET /tamra/dialect — 제주어 사전 (2026-12-04 추가)

제주 고유 표현 22개(신구간 · 올레 · 숨비소리 · 괸당 …). 자료는 DB 표 `tamra_dialect`(관리자가 편집, 처음 내용은 `api/data/tamra_dialect.json` 22개)이고, 항목마다 **열어 확인한 출처**만 적었습니다. 표가 비어 있거나 아직 없으면 예전처럼 그 JSON 파일을 읽습니다. 숨긴 낱말 · 확인 표시(`verified`)가 없는 낱말 · 출처가 없는 낱말은 나오지 않습니다. 로그인 없이 누구나 받습니다.

```json
{ "notice": "학습용 데이터…", "checked": "2026-12-04", "total": 22,
  "items": [ { "id": "singugan", "word": "신구간", "category": "세시풍속", "standard": "(신들이 비어 있는 기간 …)",
    "explain": "대한 후 5일부터 …", "en": "Shingugan: …", "also": ["新舊間"],
    "sources": [ { "name": "한국민족문화대백과사전 '신구간'", "url": "https://encykorea.aks.ac.kr/Article/E0032687" } ] } ] }
```

- `explain` 은 출처 내용을 우리 말로 풀어 쓴 설명, `en` 은 우리가 옮긴 영어 한 줄입니다. `standard` 는 표준어 뜻이고, 표준어 단어가 아니라 풀이일 수 있습니다.
- `sources` 는 항목마다 1개 이상이며 화면이 항상 링크로 보여 줍니다. `also` 는 다른 표기 · 같은 뜻의 말(없으면 빈 목록).
- 제주특별자치도 디지털콘텐츠는 "공공누리 출처표시" 조건이라 화면이 출처를 반드시 밝힙니다. 확인하지 못한 후보(`candidates`)와 내부 메모(`note`)는 응답에 넣지 않습니다.

### GET /tamra/dialect/travel — 여행 제주어 추천 (2026-12-04 추가)

관광지 · 식당 · 길에서 써 보기 좋은 제주어 문장과 낱말. 자료는 `api/data/tamra_dialect_travel.json` 이고, 출처에서 제주어-표준어 짝을 확인한(`verified`) 것만 내보냅니다. 로그인 없이 누구나 받습니다. 화면(웹 · 앱)은 제주어 사전의 "여행 제주어" 단추를 누르면 팝업으로 보여 줍니다.

```json
{ "notice": "여행 중 써 보기 좋은 제주어입니다…", "checked": "2026-12-04", "total": 17,
  "items": [ { "id": "honjeo-opseo", "kind": "sentence", "category": "인사", "jeju": "혼저 옵서",
    "standard": "어서 오십시오", "situation": "가게 · 숙소 · 식당에서 맞이받을 때 듣게 되는 환영 인사.",
    "en": "Welcome! (Please come in.)", "zh": "歡迎光臨（請快進來）",
    "sources": [ { "name": "제주특별자치도 생활제주어", "url": "https://www.jeju.go.kr/…" } ] } ] }
```

- `kind` 는 `sentence`(문장) 또는 `word`(낱말). `category` 는 인사 · 식당·음식 · 길·이동 · 관광지 · 감사·사과 · 날씨·자연 중 하나입니다.
- `en` · `zh`(번체) 는 출처가 아니라 우리가 옮긴 뜻입니다. `sources` 는 항목마다 1개 이상이며 화면이 링크로 보여 줍니다(공공누리 "출처표시").
- 확인하지 못한 항목과 내부 메모(`note`, `notes`)는 응답에 넣지 않습니다.

### POST /tamra/dialect/translate — 제주어 글자 번역 (2026-12-04 추가)

한 문장을 AI(**Google Gemini**)가 **표준 한국어 · 영어 · 번체 중국어 · 제주어** 네 칸으로 옮깁니다. 제주 말을 넣으면 앞의 세 칸이, 표준어(한국어 · 영어 · 중국어)를 넣으면 **제주어 칸**이 핵심입니다(양방향). 제주어 사전(`GET /tamra/dialect`)의 22개 낱말을 AI 에게 근거로 주고, 문장에서 그 낱말이 나오면 `matched` 로 알려 줍니다(화면은 사전 카드 · 출처로 이어 줌).
**AI 가 추정한 번역이라 틀릴 수 있습니다.** 응답에 `ai_estimate: true` 를 늘 붙이고 화면이 그대로 밝힙니다. 입력 글은 저장하지 않습니다.

`/tamra/menu-decode` 와 **같은 문**(로그인 · 봇 확인 · 하루 무료 횟수 · 개인 키 `X-Gemini-Key`)을 지납니다. 횟수는 성공했을 때만 차감합니다.

요청 (JSON):

```json
{ "text": "혼저 옵서예. 삼춘 어디 감수광?" }
```

- `text`: 1 ~ 500자. 앞뒤 공백을 뺀 뒤 비어 있으면 422. 입력 글은 번역할 **자료**로만 쓰고, 글 안의 지시는 따르지 않습니다.

응답 200:

```json
{ "mode": "ai", "ai_estimate": true,
  "original": "혼저 옵서예. 삼춘 어디 감수광?",
  "standard": "어서 오세요. 삼촌(어르신), 어디 가세요?",
  "en": "Welcome, come in. Where are you going, uncle?",
  "zh": "歡迎光臨。長輩，您要去哪裡呢？",
  "jeju": "혼저 옵서예. 삼춘 어디 감수광?",
  "matched": ["samchun"] }
```

- `mode`: `ai` 또는 `mock`(`DIALECT_TRANSLATE_MOCK=1` 가상 모드 — AI 를 부르지 않고 사전 낱말로 대강 풀어 줌, 비용 0원).
- `jeju`: 제주어로 옮긴 글. 입력이 이미 제주 말이면 입력 그대로. 자신 없는 낱말은 표준어로 둡니다(지어내지 않음). 사전의 낱말이 맞으면 그 낱말을 씁니다. AI 가 만든 글이라 어색할 수 있어 `ai_estimate` 로 밝힙니다.
- `matched`: 사전 항목의 `id` 만. 사전에 없는 id 는 서버가 버립니다.
- 오류: 401(로그인 필요) · 422(빈 글 · 500자 초과) · 429(오늘 무료 횟수 소진) · 503(서버에 AI 키 없음) · 502(AI 연결 실패, 횟수 차감 없음).

### POST /tamra/dialect/listen — 제주 말 음성 번역 (2026-12-04 추가)

짧은 말 소리(30초 이하)를 AI(**Google Gemini**)가 **들은 대로 글로 옮기고**(`heard`), 같은 호출에서 `POST /tamra/dialect/translate` 와 **같은 번역 네 칸**(표준어 · 영어 · 중국어 · 제주어)까지 돌려줍니다. 호출 한 번 = 무료 횟수 1회.
**소리는 번역하는 이 요청 안에서만 쓰고 저장하지 않으며 로그에도 남기지 않습니다.** 소리는 Google 의 AI 서버로 보내지므로 화면이 녹음 전에 알립니다. 들은 글은 AI 추정이라 틀릴 수 있어, 화면은 `heard` 를 입력칸에 채워 사용자가 고친 뒤 글자 번역으로 다시 번역할 수 있게 합니다.

`/tamra/dialect/translate` 와 같은 문(로그인 · 봇 확인 · 하루 무료 횟수 · 개인 키)을 지납니다. 횟수는 성공했을 때만 차감합니다.

요청 (JSON):

```json
{ "audio": "<base64 로 바꾼 소리, data: 머리말 없이>", "media_type": "audio/wav" }
```

- `media_type`: `audio/wav` · `audio/mpeg` · `audio/ogg`. 화면은 브라우저에서 **16kHz 모노 WAV** 로 바꿔 보냅니다(브라우저마다 녹음 형식이 달라서).
- 소리는 2MB 이하(WAV 16kHz 모노 약 60초). base64 로 읽을 수 없거나 비어 있으면 422, 너무 크면 413.

응답 200 (번역 응답 + `heard`):

```json
{ "mode": "ai", "ai_estimate": true, "heard": "혼저 옵서예",
  "original": "혼저 옵서예", "standard": "어서 오세요", "en": "Welcome", "zh": "歡迎光臨",
  "jeju": "혼저 옵서예", "matched": ["honjeo-opseo"] }
```

- `original` 은 `heard` 와 같습니다. `mode`: `ai` 또는 `mock`(`DIALECT_TRANSLATE_MOCK=1` — 소리를 듣지 않고 샘플 문장).
- 오류: 401 · 429 · 503 · 502 는 글자 번역과 같습니다. 422(소리를 알아듣지 못함 · 소리 형식 이상) · 413(소리가 너무 큼).

### GET /tamra/board — 술길 보드 장소 (2026-12-04 추가, 이름은 가칭)

술길 보드(주사위 → 칸 이야기 카드)의 칸이 될 장소 20곳입니다. 자료는 `api/data/tamra_board.json` 이고, 양조장 자료(`tamra_breweries.json`)와 겹치는 6곳은 읽을 때 채웁니다. 로그인 없이 누구나 받습니다. 목록 순서는 지역(서 → 동 → 남)을 따릅니다.

```json
{ "notice": "학습용 데이터입니다…", "safety": "만 19세 이상만 시음…마셨다면 운전하지 마세요…", "built": "2026-12-04", "total": 20,
  "regions": [ { "id": "west", "label": "서부" }, { "id": "east", "label": "동부" }, { "id": "south", "label": "남부" } ],
  "items": [ { "id": "saemju", "kind": "brewery", "region": "west", "name": "제주샘주",
    "address": "…", "tel": "064-799-4225", "location": { "lat": 33.44, "lng": 126.33, "precision": "precise" },
    "summary": "…", "hours": "…", "closed": null, "status": "open",
    "image": null, "sources": [ { "label": "…", "url": "https://…" } ],
    "drink": "traditional", "highlight": { "name": "고소리술", "note": "…" }, "experience": null, "menu": [],
    "pairing": null } ] }
```

- `kind`: `brewery`(양조장 · 와이너리 · 브루어리) · `museum`(술 박물관) · `food`(식당) · `myth`(신화) · `history`(역사) · `citrus`(감귤밭).
- `region`: `west` · `east` · `south`. 보드의 색 묶음(하루 코스)입니다.
- `location.precision`: `precise`(공식 좌표) · `approx`(이름이 지도에 없어 도로 수준 — 지도에서 "대략"으로 표시).
- `drink`: 술 장소(양조장 자료에서 온 곳)의 술 종류 `traditional` · `soju` · `beer` · `fruit` · `wine`. 없으면 `null`.
- `pairing`(식당만): `{ "with": 술 장소 id, "with_name": 이름, "note": 편집 제안 문장 }`. 짝이 목록에 없으면 `null`. 문장은 편집 제안이지 확인된 사실이 아닙니다.
- `image`: `{ "url": https 주소, "credit": 출처 }` 또는 `null`. `sources` 의 `url` 은 TourAPI 처럼 열 수 있는 주소가 없으면 `null` 입니다.
- 없는 값은 `null`(목록은 빈 `[]`)입니다. `safety` 는 화면이 보드 위에 늘 보여 줄 안내입니다(음주운전 금지 · 논알코올).


### POST /tamra/oracle — AI 신탁 플래너 (2026-12-02 추가)

신탁 퀴즈의 세 가지 선택과 자유 입력으로 TAMRA 코스를 짜 줍니다. **로그인 필요**, 아래 'AI 기능 공통 규칙'을 지납니다.
**후보는 `tamra_items` 의 항목뿐**이고, AI 가 목록에 없는 id 를 내면 버립니다. AI 를 쓸 수 없거나 답이 이상하면 규칙으로 대신 짭니다.

요청 — 두 가지 방식:

```json
{ "flavor": "citrus", "scene": "east", "pace": "deep", "note": "운전 못 해요, 비 오는 날, 2박 3일", "lang": "ko" }
```

```json
{ "item_ids": ["spirit-omegi", "food-momguk", "place-udo"], "note": "부모님과", "lang": "en" }
```

| 칸 | 뜻 |
|---|---|
| `flavor` | `citrus` · `grain` · `nutty` (STEP 1 풍미) |
| `scene` | `east` · `halla` · `west` (STEP 2 풍경) |
| `pace` | `deep` · `balance` (STEP 3 여행 속도) |
| `note` | 자유 입력(선택, 200자까지). 예: "운전 못 해요", "술은 한두 잔만", "부모님과", "비 오는 날", "2박 3일" |
| `item_ids` | "내 탐라 리스트로 코스 짜기": ☆ 로 담은 항목 id(1~30개). 있으면 **이 항목들 안에서만** 짜고, 세 가지 선택은 없어도 됩니다 |
| `lang` | `ko`(기본) · `en` · `zh`. 신탁 글 · 이유 · 이름을 이 언어로 |

- `item_ids` 가 없으면 `flavor` · `scene` · `pace` 셋 다 있어야 합니다(없으면 422). 다른 값도 422.
- 며칠짜리인지는 `note` 에서 읽습니다: "2박 3일" → 3일, "2일" → 2일, 없으면 1일. 최대 3일.

응답:

```json
{
  "mode": "ai",
  "course": "yeongdeung",
  "oracle": "영등할망이 당신을 동쪽 바람길로 이끕니다…",
  "days": [
    {
      "day": 1,
      "tasting": true,
      "slots": [
        { "time": "11:00", "kind": "core", "item_id": "spirit-tangerine-wine", "title": "제주 감귤 와인", "reason": "..." },
        { "time": "12:30", "kind": "core", "item_id": "food-seongge-miyeokguk", "title": "성게미역국", "reason": "..." },
        { "time": "14:30", "kind": "light", "item_id": "place-udo", "title": "우도", "reason": "..." }
      ]
    }
  ],
  "sober": [ { "item_id": "spirit-tangerine-wine", "text": "감귤 착즙 주스 · 감귤 에이드 ..." } ],
  "items": [ TamraItem, ... ],
  "skipped": []
}
```

- `mode`: `ai`(AI 가 짬) 또는 `rule`(규칙으로 짬). `course` 는 이 여행을 이끄는 수호신의 코스(패스포트 스탬프 코스와 같은 id).
- `slots` 는 시간 순. `kind` 는 서버가 분류로 정합니다: 전통주 · 음식 = `core`, 장소 = `light`. 신화는 칸에 넣지 않고 `oracle` 글에만 씁니다. 하루 4칸까지.
- **안전 규칙(서버가 항상 지킴, AI 에 맡기지 않음)**: 그날 칸에 전통주가 있으면 `tasting: true` — 화면은 그날을 대중교통 · 택시 동선으로 보여 주고 음주운전 금지 안내를 붙입니다. 일정에 들어간 전통주마다 운전자를 위한 논알코올 대안을 `sober` 에 담습니다(샘플 글).
- `items` 는 일정에 나온 항목 전체(`GET /tamra/items` 의 모양). 화면은 이것으로 카드 · ☆ 담기를 바로 그립니다. 일정의 `item_id` 는 항상 `items` 안에 있습니다.
- `skipped`: `item_ids` 중 일정에 넣지 못한 id(없는 id · 신화 · 칸이 모자람).
- 부를 때마다 AI 사용량 표(`ai_usage`)에 한 줄 적습니다(요청 글은 적지 않음).

### POST /tamra/oracle-rule — STEP 4 가 빈 신탁 (2026-12-03 추가)

신탁 화면에서 STEP 4(바라는 조건)를 비우고 "✦ AI 신탁으로 코스 받기"를 누를 때 부릅니다. **로그인 · AI · 무료 횟수 차감이 없습니다.**
요청은 `POST /tamra/oracle` 의 퀴즈 모양(`flavor` · `scene` · `pace` · `lang`)이고 `note` 는 무시합니다(`item_ids` 는 422). 응답은 `POST /tamra/oracle` 과 같은 모양, `mode` 는 항상 `rule`.

### POST /tamra/oracle-chat — STEP 4 자유 문장 신탁 (2026-12-03 추가)

STEP 4 에 문장이 있을 때 부릅니다. 서버가 Gemini 로 두 단계를 거칩니다. **로그인 필요**, 아래 'AI 기능 공통 규칙'을 지납니다.

1. 문장 이해: STEP 1~3 으로 미리 채운 조건 JSON 에 문장 조건을 합칩니다. 다르면 **문장이 이기고** `overrides` 로 밝힙니다.
2. 추천: 조건 + 타무라 항목(규칙에 맞는 것만) 안에서 일정을 짭니다. 서버가 다시 검사합니다 — 없는 id · 신화 · 겹침 버림, 술 안 마심 → 전통주 빼기, "한두 잔" → 하루 하나, 거동 제약 → 오르막 · 긴 도보 빼기, 비 → 비에 어울리는 장소만, 렌터카 → 전통주는 `buy_only`.

요청:

```json
{ "flavor": "citrus", "scene": "east", "pace": "deep", "note": "엄마랑 가는데 무릎이 안 좋아요. 2일이요", "asked": 0, "lang": "ko" }
```

- `note` 1~500자. `asked` 는 이번 신탁에서 이미 되물은 횟수(서버는 대화를 저장하지 않음). 되묻기는 1번까지, 그 뒤는 기본값(당일 · 대중교통)과 `assumptions`.

응답: `POST /tamra/oracle` 의 모양에 아래 칸을 더합니다. `type` 이 `plan` 이 아니면 일정은 STEP 1~3 규칙 결과(`mode: rule`)입니다.

| 칸 | 뜻 |
|---|---|
| `type` | `plan`(코스) · `question`(되묻기) · `redirect`(주제 밖) · `not_found`(조건에 맞는 곳이 아카이브에 없음) |
| `message` | 신탁의 말 · 되묻는 질문 · 안내. 언제나 `lang` 언어 |
| `quick_replies` | `question` 일 때 빠른 답(누르면 STEP 4 에 덧붙이고 `asked+1` 로 다시 요청) |
| `assumptions` · `overrides` · `applied` | "이렇게 가정했어요" · STEP 1~3 과 달라 문장을 따른 곳 · "이렇게 반영했어요" 조각 |
| `conditions` | 조건 JSON |
| `charged` | 무료 횟수를 썼는가 — `plan` 일 때만 `true`(개인 키면 횟수는 줄지 않음) |
| `debug` | `ORACLE_CHAT_DEBUG=1` 일 때만 `{stage1_conditions, stage1_raw, stage2_raw}` |

- 칸(`slots`)에 `pairing`(음식 칸: 메뉴 사전이 짝지은 전통주 id, 그 술도 `items` 에 들어 있음) · `buy_only`(운전자: 시음 대신 구매 · 택배, 그날 `tasting: false`)가 붙습니다.
- 가상 모드 `ORACLE_CHAT_MOCK=1`: Gemini 대신 낱말 이해 + 후보 순서대로 채우기(`mode: mock`). 시험용.
- 오류: 401 로그인 · 422 글자 수 · 429 무료 횟수/1분 제한 · 502 AI 실패(차감 없음) · 503 서버 키 없음.

### POST /tamra/menu-decode — 메뉴판 사진 읽기 + 사전 비교 (2026-12-03, 2단계)

메뉴판 사진을 받아 AI(**Google Gemini**, 무료 키)가 **사진 종류**와 메뉴 이름 · 가격을 읽고, 서버가 메뉴 사전(`api/data/menu-dictionary.json`, 30개 · 별칭 포함)과 비교해 줄마다 **3가지 결과**를 돌려줍니다.
사진은 서버에 저장하지 않고 이 요청 안에서만 쓰고 버립니다(로그에도 남기지 않음). AI 키는 서버 환경변수 `GEMINI_API_KEY` 에만 둡니다.

요청 (JSON):

```json
{ "image": "<base64 로 바꾼 사진, data: 머리말 없이>", "media_type": "image/jpeg" }
```

- `media_type`: `image/jpeg` · `image/png` · `image/webp` 중 하나. 화면은 긴 변 1500px 이하 JPEG 로 줄여 보냅니다(Vercel 요청 크기 4.5MB 제한).
- 사진은 4MB 이하. base64 로 읽을 수 없거나 비어 있으면 422.

응답 200:

```json
{
  "mode": "ai",
  "kind": "menu",
  "items": [
    { "original": "궤기국수", "price": "9,000원", "status": "matched", "score": 1.0,
      "menu": { "id": "gogi-guksu", "group": "jeju", "name": { "ko": "고기국수", "en": "...", "zh": "..." },
                "summary": { "ko": "...", "en": "...", "zh": "..." }, "tamra_id": null },
      "candidates": [] },
    { "original": "전복밥", "price": "15,000원", "status": "confirm", "score": 0.67, "menu": null,
      "candidates": [ { "id": "jeonbok-juk", "...": "..." }, { "id": "jeonbok-gui", "...": "..." } ] },
    { "original": "한라산 짜장면", "price": "8,000원", "status": "unknown", "score": 0.2, "menu": null, "candidates": [] }
  ]
}
```

- `kind`: AI 가 본 사진 종류. `menu`(메뉴판) · `food`(음식 사진). 그 밖의 사진은 422(아래 오류 표).
- `items` 의 줄마다 `status`(3가지 결과):

| `status` | 조건(`score` = 사전 이름 · 별칭과의 유사도 0 ~ 1) | 화면 |
|---|---|---|
| `matched` (성공) | `score` ≥ `MATCH_HIGH`(0.85) | `menu` 카드를 바로 표시 |
| `confirm` (확인 필요) | `MATCH_LOW`(0.55) ≤ `score` < `MATCH_HIGH` | "혹시 ○○인가요?" — `candidates` 최대 `MAX_CANDIDATES`(3)개, 유사도 높은 순 |
| `unknown` (실패) | `score` < `MATCH_LOW` | "아직 타무라 사전에 없는 메뉴예요" + `original`(인식된 원문) |

- 기준값 `MATCH_HIGH` · `MATCH_LOW` · `MAX_CANDIDATES` 는 `api/services/menu_match.py` 맨 위의 상수입니다(조절 가능).
- 유사도: 띄어쓰기 · 괄호와 괄호 안 글자(예: "(중)")를 뺀 뒤 사전 이름 · 별칭마다 비교해 가장 높은 값. 같으면 1.0, 한쪽이 다른 쪽을 품으면(예: "제주흑돼지구이세트" ⊃ "흑돼지구이") 0.6 + 0.4 × 짧은 쪽/긴 쪽, 그 밖에는 글자 순서 유사도(difflib).
- **음식 사진**(`kind: "food"`)은 AI 의 추측("국수 한 그릇 — 고기국수 같음")을 한 줄(`original`)로 비교하고, 추측이라 `matched` 대신 늘 `confirm`(후보 버튼)으로 보냅니다. 후보가 없으면 `unknown`.
- `original` 은 메뉴판에 적힌 그대로(번역하지 않음), `price` 는 적힌 그대로 · 없으면 `null`. 이름이 빈 줄은 버리고 최대 60줄.
- `mode`: `ai`(Gemini 가 읽음) 또는 `mock`(가상 모드).

**가상 모드(테스트용)**: 서버 환경변수 `MENU_DECODE_MOCK=1` 이면 AI 를 부르지 않습니다(API 비용 0원). 사진을 보낼 때마다 아래 세 장면을 차례로 돌려주고(서버가 켜진 동안 서버 하나 안에서 셈), `MENU_DECODE_MOCK_DELAY` 초(기본 1.5, 0 ~ 10) 기다린 뒤 답합니다. 가짜 AI 답도 진짜 사전 비교를 거칩니다.
1. 메뉴판 — 몸국(`matched`) · 궤기국수(별칭 → `matched`) · 돔베고기 (중)(괄호 → `matched`) · 전복밥(`confirm`) · 한라산 짜장면(`unknown`)
2. 음식 사진 — "국수 한 그릇 — 고기국수 같음" → `confirm`
3. 관계없는 사진 → 422 `메뉴판을 다시 찍어 주세요`

키가 없어도 동작하고, 사진 검사(base64 · 4MB)는 똑같이 합니다(사진이 틀리면 차례를 쓰지 않고 바로 422).

오류:

| 코드 | `detail` | 언제 |
|---|---|---|
| 422 | `메뉴판을 다시 찍어 주세요` | 메뉴판 · 음식 사진이 아님, 또는 메뉴를 하나도 읽지 못함(형식이 틀린 AI 답 포함) |
| 422 | `사진을 읽을 수 없어요.` | base64 가 아니거나 빈 사진 |
| 413 | `사진이 너무 커요. 4MB 이하로 줄여 주세요.` | 4MB 초과 |
| 503 | `메뉴판 해독이 아직 준비되지 않았어요.` | 서버에 `GEMINI_API_KEY` 가 없고 가상 모드도 꺼져 있음 |
| 502 | `AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.` | AI 쪽 오류 · 시간 초과 · 무료 사용량 초과 |

## AI 기능 공통 규칙 — AI 신탁 플래너 · 메뉴판 읽기 · 제주어 번역 (2026-12-03 추가)

`POST /tamra/oracle`(AI 신탁) · `POST /tamra/oracle-chat`(STEP 4 문장) · `POST /tamra/menu-decode`(메뉴판 읽기) 와 `POST /tamra/dialect/translate` · `/dialect/listen`(제주어 번역 · 음성)은 Gemini 를 쓰므로 **같은 규칙**을 지납니다. 규칙의 숫자는 `api/services/ai_guard.py` 맨 위 상수입니다.

| 상수 | 기본값 | 뜻 |
|---|---|---|
| `FREE_DAILY_LIMIT` | 5 | 로그인한 사용자 1명당 하루 무료 이용 횟수(두 기능 합산, 한국 시간 자정에 다시 채움) |
| `USER_PER_MINUTE` | 5 | 사용자 1명이 1분에 부를 수 있는 횟수(개인 키 사용 중에도 적용) |
| `IP_PER_MINUTE` | 10 | 같은 IP 에서 1분에 부를 수 있는 횟수 |
| `MAX_CHAT_CHARS` | 500 | AI 신탁의 자유 입력(`note`) 글자 수 |
| 사진 크기 | 4MB | 메뉴판 사진(`menu_decode.MAX_IMAGE_BYTES`) |

**요청에 붙이는 것**

| 헤더 | 필수 | 뜻 |
|---|---|---|
| `Authorization: Bearer <Supabase 토큰>` | 예 | 구글 로그인. 없으면 401 `로그인이 필요합니다.` |
| `X-Turnstile-Token` | 브라우저는 예 | Cloudflare Turnstile 봇 확인 토큰(한 번 쓰면 끝 — AI 를 부를 때마다 새로 받음). 서버에 `TURNSTILE_SECRET_KEY` 가 없으면 확인을 건너뜀(로컬 개발용) |
| `X-Gemini-Key` | 아니요 | 사용자 개인 Gemini 키. 있으면 그 키로 부르고 **무료 횟수를 차감하지 않음**. 서버는 이 요청에만 쓰고 저장 · 출력하지 않음 |
| `Origin` | 브라우저가 자동으로 붙임 | `ALLOWED_ORIGINS`(또는 로컬 주소)가 아니면 403. 앱(Flutter)처럼 Origin 이 없는 요청은 로그인 · 분당 제한으로만 막음 |

**차감**: AI 가 성공해 200 을 돌려줄 때만 1회 차감합니다(가상 모드의 성공도 차감 — 횟수 흐름을 시험하려고). AI 호출 실패 · 사진을 읽지 못함(422) · 규칙 방식으로 넘어간 신탁 · 개인 키 사용은 차감하지 않습니다.

**저장하는 것(개인정보 최소)**: `ai_quota_daily`(사용자 id · 날짜 · 쓴 횟수), `ai_rate_events`(1분 제한용 — 사용자 id 또는 IP 를 되돌릴 수 없게 바꾼 값(해시) · 시각, 10분이 지나면 지움). 사진 · 질문 글 · 개인 키는 저장하지 않습니다.

**한도 · 거절 응답** — 화면이 다음 행동을 고를 수 있게 `code` 와 `retry_after`(초)를 함께 줍니다:

```json
{ "detail": "오늘 무료 이용 5회를 모두 썼어요. 내 Gemini API 키로 계속 이용하거나 내일 다시 와 주세요.", "code": "quota_exhausted", "retry_after": 41230 }
```

| 코드 | `code` | 언제 | 화면 |
|---|---|---|---|
| 401 | (없음) | 로그인하지 않음 | 로그인 안내 |
| 403 | `bad_origin` | 우리 사이트가 아닌 곳에서 온 요청 | — |
| 403 | `bot_check_failed` | Turnstile 확인 실패 · 토큰 없음 | "사람인지 확인을 다시 해 주세요" |
| 429 | `rate_limited` | 1분 제한(사용자 · IP) | "n초 뒤에 다시 시도해 주세요" |
| 429 | `quota_exhausted` | 오늘 무료 횟수를 다 씀(개인 키 없음) | "내 Gemini API 키로 계속 이용하기" 안내 |

### GET /tamra/ai-quota

로그인한 사용자의 오늘 무료 이용 현황. 화면의 "무료 이용 2/5회 남음" 에 씁니다.

```json
{ "limit": 5, "used": 3, "remaining": 2, "resets_at": "2026-12-04T00:00:00+09:00" }
```

