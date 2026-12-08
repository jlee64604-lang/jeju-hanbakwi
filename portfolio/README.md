# 제출물 — 「제주 한 바퀴」 최종 프로젝트 예시

수업의 최종 프로젝트에서 내는 것과 같은 묶음을 샘플로 만들어 둔 폴더입니다. 내 프로젝트의 제출물을 모을 때 이 모양을 참고하세요.

| 번호 | 제출 항목 | 파일 · 주소 | 설명 |
|---|---|---|---|
| 1 | 기능 구현 · 소개 영상 | [jeju_intro.mp4](jeju_intro.mp4) | 1분 47초. 배포된 웹을 실제 브라우저로 조작하며 녹화하고, 무료 음성 합성으로 해설과 자막을 붙임 |
| 2 | 포트폴리오 | [jeju_portfolio.pdf](jeju_portfolio.pdf) | A4 31쪽. 개요 · 구조 · 기능 · 화면 · DB · 테스트 · 배포 |
| 3 | Vercel 배포 주소와 QR 코드 | 웹 <https://jeju-hanbakwi-jlee64604-5451.vercel.app> · 서버 <https://jeju-hanbakwi-api-jlee.vercel.app/docs> · [qr_web.png](qr_web.png) | QR 을 휴대폰 카메라로 찍으면 웹이 열림 |
| 4 | 포트폴리오 pptx | [jeju_portfolio.pptx](jeju_portfolio.pptx) | 16:9, 38장. 발표할 때 화면에 띄우는 자료 |
| 5 | GitHub 코드 | <https://github.com/lsy3709/jeju-hanbakwi> | 이 저장소 |

![웹으로 가는 QR 코드](qr_web.png)

- 영상은 GitHub 화면에서 파일을 누른 뒤 "View raw" 로 내려받아 봅니다.
- 영상의 목소리는 사람이 아니라 합성 음성이고, 앱(에뮬레이터) 화면은 들어 있지 않습니다.
- 영상을 다시 만드는 방법은 [docs/live-test.md](../docs/live-test.md)의 "기능 구현 영상", 스크립트는 [tools/make_video.py](../tools/make_video.py) 입니다.
- 포트폴리오의 숫자 일부(테스트 198건 등)는 2026-11-20 기준이고, 2026-11-26 에 3D 지도 · 판타지 지도 · 편의 시설 · 실측 테스트를 더했습니다.

## TAMRA JEJU 제출물

| 제출 항목 | 파일 | 설명 |
|---|---|---|
| 기능 소개 영상 | [tamra_intro.mp4](tamra_intro.mp4) | 2분 34초 · 1920×1080 · Typecast 음성. 양조장 중심의 취향 선택 · 신화와 미식 코스 · 술 빚는 곳 9곳과 투어 카드 · 예약 연결 · 근처 목록 · 메뉴 디코더 · 제주어 사전을 한국어 음성·자막으로 소개 |
| 포트폴리오 | [tamra_portfolio.pdf](tamra_portfolio.pdf) | A4 · 28쪽 (목적 · 구조 · 기능 · 투어 예약 · 근처 목록 · 관리자 · 화면 · DB · API · 품질 · 배포) |
| 포트폴리오 | [tamra_portfolio.pptx](tamra_portfolio.pptx) | 16:9 · 41장 (개요 · 설계 · 명세 · 화면 · DB · 기능 · 테스트 · 배포). 2026-12-08 에 술 빚는 곳 9곳 · 투어 예약 · 사전 DB · 하루 코스 · 신탁 장소 상자 · 앱 계정 메뉴 · 테스트 숫자(서버 546 · 웹 314 · 앱 362) · 실측을 최신으로 갱신 |
| 영상 제작 스크립트 | [make_tamra_intro.py](../tools/make_tamra_intro.py) | 새 브라우저 세션에서 로그인 없이 녹화. AI 번역은 실행하지 않음 |
| PDF 제작 스크립트 | [make_tamra_portfolio.py](../tools/make_tamra_portfolio.py) | 배포 화면을 캡처해 A4 PDF에 넣음 |

- 영상에 나오는 화면의 글자(약 2.7만 자)에서 이메일 · 키 · 토큰 패턴을 검사했고 발견되지 않았습니다(2026-12-08). 로그인하지 않은 새 브라우저로 녹화했고 예약 버튼은 누르지 않았습니다.
- 영상을 다시 만들 때는 `playwright`, `edge-tts`, `mutagen`, `imageio-ffmpeg`를 설치하고 Chromium을 설치한 뒤 `python tools/make_tamra_intro.py`를 실행합니다.
- PDF를 다시 만들 때는 `playwright`와 Chromium을 설치한 뒤 `python tools/make_tamra_portfolio.py`를 실행합니다.
- PPTX는 강사님 샘플(38장)의 구성을 따라 만든 `tamra_portfolio.pptx` 를 `python-pptx` 로 고쳤습니다(2026-12-08, 41장). 파일 하나라서 PowerPoint · Keynote 에서 직접 열어 확인합니다.
