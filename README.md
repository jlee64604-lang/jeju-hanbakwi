# TAMRA JEJU

### 신의 술을 마시고, 전설을 걷다

제주 신화와 전통주, 향토 음식을 한 번에 만나는 여행 큐레이션 프로젝트입니다. 유럽 와이너리의 떼루아와 테이스팅 경험에서 아이디어를 얻어, 제주 신화 코스와 술 빚는 곳, 음식 이야기를 연결합니다.

웹과 Flutter 앱은 같은 FastAPI 서버를 사용합니다. 화면은 서버에서 데이터를 받고, 서버가 데이터베이스와 AI 기능을 다룹니다. Supabase는 구글 로그인에도 사용합니다.

```text
[web · Next.js] ─┐
                  ├──> [api · FastAPI] ──> Supabase (PostgreSQL)
[app · Flutter] ─┘          ├────────────> Gemini (AI 기능)
                             └────────────> Open-Meteo (날씨 기능)
```

## 배포된 서비스

| 항목 | 주소 |
|---|---|
| TAMRA JEJU 웹 | [웹사이트 열기](https://jeju-hanbakwi-jlee64604-5451.vercel.app/tamra) |
| API 문서 | [FastAPI 문서 열기](https://jeju-hanbakwi-api-jlee.vercel.app/docs) |

웹은 `/tamra`에서 이용할 수 있습니다. 화면 상단에서 한국어, 번체 중국어, 영어를 선택할 수 있습니다.

## 제출물

최종 프로젝트 제출 자료를 [`portfolio/`](portfolio/README.md)에 모았습니다. 같은 폴더의 `jeju_*` 파일과 `qr_web.png`는 바탕이 된 수업 샘플 「제주 한 바퀴」의 제출물 예시입니다.

| 번호 | 무엇 | 어디 |
|---|---|---|
| 1 | 기능 구현·소개 영상 (2분 8초, 술 빚는 곳 9곳 · 투어 예약 · 근처 목록 · 메뉴 디코더 · 제주어 사전, 음성 해설·자막) | [portfolio/tamra_intro.mp4](portfolio/tamra_intro.mp4) |
| 2 | 포트폴리오 (A4 PDF, 28쪽) | [portfolio/tamra_portfolio.pdf](portfolio/tamra_portfolio.pdf) |
| 3 | Vercel 배포 주소와 QR 코드 | 웹(TAMRA JEJU): <https://jeju-hanbakwi-jlee64604-5451.vercel.app/tamra><br>서버(API 문서): <https://jeju-hanbakwi-api-jlee.vercel.app/docs><br>[QR 그림](portfolio/qr_tamra.png) |
| 4 | 포트폴리오 PPTX (38장) | [portfolio/tamra_portfolio.pptx](portfolio/tamra_portfolio.pptx) |
| 5 | GitHub 코드 | <https://github.com/jlee64604-lang/jeju-hanbakwi> (이 저장소) |

![TAMRA JEJU 웹사이트 QR 코드](portfolio/qr_tamra.png)

**TAMRA JEJU** — <https://jeju-hanbakwi-jlee64604-5451.vercel.app/tamra>

> 제출물의 테스트 수 등은 `docs/CHECKLIST.md`의 기록을 기준으로 합니다. 확인하지 못한 내용은 문서에 ⏳로 표시했습니다. 영상의 목소리는 합성 음성이며, 앱 에뮬레이터 화면은 포함되어 있지 않습니다.
>
> 소개 영상은 양조장 중심의 취향 선택과 코스, 술 빚는 곳 9곳의 투어 카드·예약 연결·근처 목록, 재미 요소인 메뉴 디코더와 제주어 사전을 보여 줍니다. 포트폴리오 PDF(28쪽)와 PPTX(38장)는 2026-12-08 기준으로 현재 기능, 실제 화면, 데이터·API·테스트(서버 517 · 웹 302 · 앱 348)·운영 내용을 반영했습니다. 영상 · PDF · PPTX를 다시 만드는 방법은 [portfolio/README.md](portfolio/README.md)에 있습니다.

## 주요 기능

| 기능 | 설명 |
|---|---|
| 브랜드 유래 | TAMRA 이름과 제주 신화·떼루아를 담은 브랜드 이야기를 소개합니다. |
| AI 신탁 플래너 | 취향과 여행 조건에 맞춰 신화와 탐라 아카이브 자료를 바탕으로 코스를 제안합니다. 조건을 문장으로 입력하면 AI가 해석합니다. |
| 신화×핫플 투어 | 설문대할망·영등할망·자청비 이야기와 전통주, 향토 음식, 여행지를 연결한 코스를 소개합니다. |
| 메뉴 디코더 | 제주 음식과 제주어 표현을 설명하고, 메뉴판 사진을 읽어 사전 자료와 비교합니다. |
| 아카이브 | 신화·전통주·음식·장소와 양조장·와이너리·브루어리 정보를 살펴보고 조건별로 찾습니다. 목록은 숫자 버튼으로 페이지를 넘기고, 항목마다 고유 주소·링크 복사가 있습니다. |
| 술 빚는 곳 투어·예약 | 맥파이·제주맥주·제주곶밭 등 9곳의 투어 9종을 요금·시간·소요·정원·언어와 함께 카드로 보여 주고, 예약 페이지로 이어 줍니다. 영어 투어 문의 메일 초안도 만들어 줍니다. 예약·결제는 대신 하지 않습니다. |
| 근처 관광지·음식점 | 맥파이·제주맥주 상세에 투어 앞뒤로 들르기 좋은 관광지와 음식점(거리·요금·시간·출처)을 손으로 조사해 실었습니다. |
| 3D 지도 | 아카이브의 "3D 지도로 보기"를 누르면 같은 페이지 안의 팝업으로 열립니다. 장소 20곳을 종류별 핀으로 보고, 핀을 눌러 정보를 확인하며, 로그인하면 "다녀온 곳"을 계정에 저장합니다. |
| 제주어 사전 | 신구간·올레·괸당 같은 제주 고유 표현 22개의 뜻과 풀이를 검색하고, 항목마다 열어 확인한 자료 출처 링크를 봅니다. 서버는 DB 사전을 먼저 읽고(없으면 파일), 번역기도 같은 사전을 근거로 씁니다. |
| 여행 제주어 | 식당·길·관광지에서 써 보기 좋은 제주어 문장과 낱말을 상황별로 보여 주고, 출처를 함께 적습니다. |
| 제주 말 번역기 | 제주 말을 표준 한국어·영어·번체 중국어로, 표준어(한국어·영어·중국어)를 제주어로 옮깁니다. 글로 입력하거나 🎤 말하기로 소리를 입력할 수 있고, 사전에 있는 낱말은 함께 알려 줍니다. AI가 추정한 번역이라 틀릴 수 있다는 안내가 항상 표시됩니다. |
| 주신 패스포트 | 코스 방문 스탬프를 모으는 체험 기능입니다. |
| 로그인·내 정보 | 화면 상단 머리말에서 구글 로그인·로그아웃과 내 정보 메뉴를 한곳에서 씁니다. |
| 관리자 화면 | `/tamra/admin` 에서 관리자가 여행지·탐라 가이드·제주어 사전을 추가·수정·숨김·복구하고, 현황 요약과 AI 수정안·번역 제안(영어·번체)을 승인합니다. 관리자 계정이 필요합니다. |

AI 기능(신탁·메뉴판 읽기·제주 말 번역)은 로그인과 일일 이용 제한(하루 5회 무료, 기능 합산)이 적용됩니다. 메뉴판 사진과 말 소리는 AI 요청에만 쓰이고 서버에 저장하지 않으며, 말 소리는 번역을 위해 Google AI 서버로 보내집니다. 패스포트와 내 탐라 리스트는 사용하는 기기에, "다녀온 곳"은 로그인한 계정에 저장됩니다.

## 데이터 안내

- 아카이브의 신화·술·음식·장소 항목은 기능 시연을 위한 학습용 샘플입니다. 실제 방문 정보로 오해하지 않도록 출처와 한계를 함께 확인해 주세요.
- 양조장·와이너리·브루어리 9곳의 정보는 출처를 확인해 정리한 자료이며(2026-12-04·12-07), 운영 시간·시음·구매 가능 여부는 방문 전에 해당 장소에 확인해야 합니다.
- 투어 요금·시간표·예약 주소는 업체 공식 페이지를 근거로 하며, 공식 페이지에 없는 값은 비워 두고 "예약 페이지에서 확인"으로 보여 줍니다. 근처 관광지·음식점의 거리는 한국관광공사 목록의 반올림 직선 값이고 이동 시간은 공식 값을 찾지 못했습니다. 영업 여부는 방문 전에 전화로 확인해야 합니다.
- 술은 성인만 이용할 수 있습니다. 음주 후에는 운전하지 마세요.
- 번체 중국어와 영어 문구는 원어민 검수를 거치지 않은 번역이 포함될 수 있습니다.
- 제주어 사전·여행 제주어의 풀이는 출처 내용을 우리 말로 풀어 쓴 것이고 영어·중국어 문장은 직접 옮긴 것입니다. 제주특별자치도 자료는 공공누리 "출처표시" 조건에 따라 출처를 밝혔으며, 표시가 없는 출처 페이지의 이용 조건은 사람이 따로 확인해야 합니다.
- 제주 말 번역기의 결과(특히 제주어로 옮긴 글과 소리 인식)는 AI가 만든 추정이며 정확도를 검수하지 않았습니다.

## 저장소 구성

| 경로 | 내용 |
|---|---|
| `web/` | Next.js 웹 화면과 TAMRA 페이지 |
| `app/` | Flutter 앱. 기존 제주 여행 기능과 TAMRA 탭을 포함합니다. |
| `api/` | FastAPI 서버, 서비스 로직, 데이터와 테스트 |
| `supabase/migrations/` | 데이터베이스 테이블 변경 내역 |
| `docs/` | 실행·설계·API·배포·운영 문서 |
| `portfolio/` | TAMRA 소개 영상과 포트폴리오 자료 |

데이터 흐름과 코드 층은 [구조와 설계](docs/architecture.md)에 설명되어 있습니다.

## 로컬에서 실행하기

처음 설정하는 순서와 Docker DB, Supabase 연결, Flutter 기기 실행 방법은 [시작하는 방법](docs/start.md)과 [앱 실행하기](docs/app-run.md)를 참고하세요. 아래는 각 프로그램을 실행하는 기본 명령입니다.

### 필요한 도구

- Node.js 및 npm
- Python 및 pip
- Flutter SDK
- TAMRA 데이터를 DB와 함께 사용하려면 Supabase 프로젝트 또는 저장소의 로컬 DB 설정

### 1. 데이터베이스 준비

Supabase를 사용할 경우 대시보드의 SQL Editor에서 `supabase/migrations/`의 SQL 파일을 번호 순서로 적용합니다. TAMRA 자료를 위한 테이블, AI 이용 제한 테이블(`007_ai_quota.sql`), 다녀온 곳 저장 테이블(`008_tamra_visits.sql`)도 필요합니다. 처음 설정하거나 로컬 DB를 실행하는 자세한 방법은 [시작하는 방법](docs/start.md)을 따르세요.

### 2. API 서버

```bash
cd api
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements-dev.txt
cp .env.example .env             # Windows: copy .env.example .env
```

`api/.env`에 필요한 설정을 채운 다음 서버를 실행합니다.

```bash
uvicorn main:app --reload
```

서버 문서는 `http://localhost:8000/docs`에서 볼 수 있습니다. 로컬 DB를 준비했다면 TAMRA 샘플 자료를 넣을 수 있습니다.

```bash
python -m tools.sync_tamra
```

### 3. 웹

별도 터미널에서 실행합니다.

```bash
cd web
npm install
cp .env.local.example .env.local  # Windows: copy .env.local.example .env.local
npm run dev
```

`web/.env.local`의 `NEXT_PUBLIC_API_URL`이 실행 중인 API 주소를 가리키는지 확인하고 `http://localhost:3000/tamra`를 엽니다. 구글 로그인을 사용하려면 Supabase 공개 설정도 입력해야 합니다.

### 4. 앱

```bash
cd app
flutter pub get
cp env.example.json env.json      # Windows: copy env.example.json env.json
flutter run --dart-define-from-file=env.json
```

Android 에뮬레이터에서 API 주소는 보통 `http://10.0.2.2:8000`입니다. 크롬으로 실행할 때는 다음 명령을 사용합니다.

```bash
flutter run -d chrome --dart-define-from-file=env.json
```

기기별 주소와 로그인 설정은 [앱 실행하기](docs/app-run.md)를 참고하세요.

## 환경 변수와 보안

- 서버 비밀 키는 `api/.env`에만 둡니다. `.env`, `.env.local`, `env.json`은 저장소에 올리지 마세요.
- `SUPABASE_SERVICE_ROLE_KEY`, `GEMINI_API_KEY`, `TOUR_API_KEY`, `TURNSTILE_SECRET_KEY`는 웹·앱 코드나 문서에 적지 않습니다.
- `web/.env.local.example`과 `app/env.example.json`은 설정 변수 이름과 로컬 기본 주소를 보여주는 예시입니다. 로그인 설정에는 화면에 노출해도 되는 Supabase 공개 키만 사용합니다.
- 웹과 앱은 데이터베이스, Gemini, 외부 API를 직접 호출하지 않습니다. API 서버의 주소를 통해 기능을 사용합니다.

## API 기능

TAMRA 기능의 주요 주소입니다. 요청과 응답 형식, 인증 및 오류 동작은 [API 명세](docs/api.md)를 참고하세요.

| 주소 | 용도 |
|---|---|
| `GET /tamra/items` | 신화·전통주·음식·장소 자료 |
| `GET /tamra/breweries` | 술 빚는 곳과 방문 정보 |
| `GET /tamra/board` | 3D 지도에 쓰는 장소 20곳 |
| `GET /tamra/dialect` | 제주어 사전 22개(출처 포함) |
| `GET /tamra/dialect/travel` | 여행 제주어 문장·낱말(출처 포함) |
| `POST /tamra/dialect/translate` | 글 번역 — 제주 말 ↔ 표준어·영어·중국어 (로그인 필요) |
| `POST /tamra/dialect/listen` | 말 소리 번역 — 들은 글 + 번역 (로그인 필요, 소리는 저장하지 않음) |
| `GET·PUT·DELETE /me/tamra/visits` | 지도의 "다녀온 곳" 목록 · 표시 · 지우기 (로그인 필요) |
| `POST /tamra/oracle` | 아카이브 항목을 이용한 코스 제안 |
| `POST /tamra/oracle-rule` | 취향 선택에 따른 규칙 기반 신탁 |
| `POST /tamra/oracle-chat` | 조건 문장을 해석하는 AI 신탁 |
| `POST /tamra/menu-decode` | 메뉴판 사진 판독과 사전 비교 |
| `GET /tamra/ai-quota` | 로그인 사용자의 오늘 남은 AI 이용 횟수 |

AI가 코스를 만들 때는 DB에 등록된 관광·음식 자료를 사용합니다. 장소를 임의로 만들어 일정에 넣지 않도록 서버에서 결과를 검증합니다.

## 개발 명령

웹 검사 명령은 `web/`에서 실행합니다.

```bash
npm run lint
npx tsc --noEmit
npm test
npm run build
```

서버와 앱 검사 명령은 각각 `api/`, `app/`에서 실행합니다.

```bash
pytest                  # api/
flutter analyze         # app/
flutter test            # app/
```

## 문서

| 문서 | 설명 |
|---|---|
| [시작하는 방법](docs/start.md) | 배포판 사용, 로컬 DB·서버·웹·앱 실행 |
| [앱 실행하기](docs/app-run.md) | Flutter 앱을 크롬·에뮬레이터·실제 기기에서 실행 |
| [구조와 설계](docs/architecture.md) | 웹·앱·서버의 역할과 데이터 흐름 |
| [API 명세](docs/api.md) | 서버 주소, 요청·응답, 인증 규칙 |
| [화면·디자인 기준](docs/design.md) | 디자인 토큰과 화면 구성 |
| [배포 안내](docs/deploy.md) | Supabase와 Vercel 배포 설정 |
| [운영과 수정](docs/operations.md) | 배포 후 점검과 데이터·화면 수정 위치 |
| [체크리스트](docs/CHECKLIST.md) | 확인한 항목과 남은 작업 |
| [실측 테스트 기록](docs/live-test.md) | 배포 서버·웹·앱 확인 기록 |
| [TAMRA 데이터 출처](docs/photo-credits.md) | 저장소 사진의 출처와 라이선스 |
| [포트폴리오 자료](portfolio/README.md) | TAMRA 소개 영상과 제출 자료 |

## 프로젝트 배경

이 프로젝트는 강사님의 수업용 샘플 [제주 한 바퀴](https://github.com/lsy3709/jeju-hanbakwi)를 바탕으로, 제주 여행 정보 서비스의 웹·앱·API 구조를 이어받아 TAMRA JEJU 주제에 맞게 확장했습니다.

## 라이선스와 이용 안내

수업·시연을 위한 프로젝트입니다. 장소 정보, 운영 여부, 가격, 시음 가능 여부는 변경될 수 있으므로 방문 전에 공식 채널에서 확인하세요. 사진과 자료의 개별 이용 조건은 각 출처 및 저장소의 출처 문서를 따릅니다.
