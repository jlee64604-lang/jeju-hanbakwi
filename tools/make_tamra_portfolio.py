"""배포 화면을 캡처해 TAMRA JEJU A4 포트폴리오 PDF를 만듭니다.

사용: python tools/make_tamra_portfolio.py [웹 주소]
필요: pip install playwright, python -m playwright install chromium
결과: portfolio/tamra_portfolio.pdf
"""
import base64
import re
import sys
import tempfile
from pathlib import Path

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent.parent
WEB = (sys.argv[1] if len(sys.argv) > 1 else "https://jeju-hanbakwi-jlee64604-5451.vercel.app/tamra").rstrip("/")
OUT = ROOT / "portfolio" / "tamra_portfolio.pdf"


def capture_screens(folder: Path) -> dict[str, str]:
    shots: dict[str, str] = {}
    with sync_playwright() as p:
        browser = p.chromium.launch(args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"])
        context = browser.new_context(viewport={"width": 1280, "height": 720}, locale="ko-KR")
        page = context.new_page()

        def save(name: str):
            path = folder / f"{name}.png"
            page.screenshot(path=str(path))
            shots[name] = "data:image/png;base64," + base64.b64encode(path.read_bytes()).decode("ascii")

        page.goto(WEB, wait_until="domcontentloaded")
        page.wait_for_timeout(3000)
        save("hero")

        page.goto(WEB + "#brand", wait_until="domcontentloaded")
        page.wait_for_timeout(1500)
        page.locator("#brand").scroll_into_view_if_needed()
        save("brand")

        page.goto(WEB + "#oracle", wait_until="domcontentloaded")
        page.wait_for_timeout(1500)
        oracle = page.locator("#oracle")
        oracle.get_by_role("button").filter(has_text="상큼한 감귤·과실향").click()
        oracle.get_by_role("button").filter(has_text="에메랄드빛 동부 바다와 바람").click()
        oracle.get_by_role("button").filter(has_text="깊이 있는 양조장 & 로컬 미식 중심").click()
        page.wait_for_timeout(400)
        save("preferences")

        page.goto(WEB + "#tour", wait_until="domcontentloaded")
        page.wait_for_timeout(1500)
        page.locator("#tour button").filter(has_text="COURSE 02").first.click()
        page.locator("#tour").evaluate("el=>el.scrollIntoView({block:'start'})")
        page.wait_for_timeout(400)
        save("course")
        page.mouse.wheel(0, 430)
        page.wait_for_timeout(400)
        save("itinerary")

        page.goto(WEB + "#archive", wait_until="domcontentloaded")
        page.wait_for_timeout(1500)
        archive = page.locator("#archive")
        archive.get_by_role("button", name="양조장", exact=True).click()
        page.wait_for_timeout(400)
        save("archive")
        archive.get_by_role("button").filter(has_text="제주샘주").first.click()
        page.wait_for_timeout(500)
        save("brewery")
        page.locator("#brewDialog").evaluate("el=>el.close()")

        archive.get_by_role("button").filter(has_text="맥파이 브루어리").first.click()
        page.wait_for_selector("#brewDialog[open]")
        page.wait_for_timeout(600)
        modal = page.locator("#brewDialog .brew-modal")
        modal.evaluate("el=>{el.scrollTop=380}")
        page.wait_for_timeout(500)
        save("tour")
        modal.evaluate("el=>{el.scrollTop=1250}")
        page.wait_for_timeout(500)
        save("nearby")
        page.locator("#brewDialog").evaluate("el=>el.close()")

        page.goto(WEB + "#decoder", wait_until="domcontentloaded")
        page.wait_for_timeout(1500)
        save("decoder")

        page.goto(WEB + "#archive", wait_until="domcontentloaded")
        page.wait_for_timeout(1500)
        page.locator("#archive").get_by_role("button", name="🗺️ 3D 지도로 보기").click()
        page.wait_for_timeout(6000)
        save("map3d")

        page.goto(WEB + "#dialect", wait_until="domcontentloaded")
        page.wait_for_timeout(1500)
        save("language")

        mobile_context = browser.new_context(viewport={"width": 390, "height": 844}, device_scale_factor=2, locale="ko-KR")
        mobile = mobile_context.new_page()
        mobile.goto(WEB, wait_until="domcontentloaded")
        mobile.wait_for_timeout(2200)
        save_mobile = folder / "mobile.png"
        mobile.screenshot(path=str(save_mobile))
        shots["mobile"] = "data:image/png;base64," + base64.b64encode(save_mobile.read_bytes()).decode("ascii")
        mobile_context.close()
        context.close()
        browser.close()
    return shots


CSS = """
@page { size: A4; margin: 0; }
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; background: #e9e8e4; color: #192335; font-family: -apple-system, BlinkMacSystemFont, "Apple SD Gothic Neo", "Noto Sans KR", sans-serif; }
.page { width: 210mm; height: 297mm; padding: 15mm 16mm 14mm; margin: 0 auto; background: #fff; position: relative; overflow: hidden; page-break-after: always; break-after: page; }
.page:last-child { page-break-after: auto; break-after: auto; }
.cover, .end { background: #0c1525; color: #f4f0e8; }
.top { display:flex; justify-content:space-between; color:#8b95a7; font-size:8pt; letter-spacing:.12em; border-bottom:1px solid #e3e5e8; padding-bottom:4mm; margin-bottom:8mm; }
.cover .top, .end .top { color:#aab4c3; border-color:#29364a; }
.foot { position:absolute; bottom:7mm; left:16mm; right:16mm; color:#9aa3b1; font-size:7.3pt; display:flex; justify-content:space-between; border-top:1px solid #e7e9ec; padding-top:2.5mm; }
.cover .foot, .end .foot { color:#8490a2; border-color:#29364a; }
.kicker { color:#d18b19; font-weight:750; font-size:9pt; letter-spacing:.12em; margin:0 0 3mm; }
h1 { font-size:26pt; line-height:1.24; margin:0 0 5mm; color:#142139; letter-spacing:-.04em; }
h2 { font-size:16pt; margin:0 0 4mm; color:#142139; letter-spacing:-.03em; }
h3 { font-size:10.5pt; margin:0 0 2mm; color:#25334a; }
p { font-size:9.5pt; line-height:1.65; margin:0 0 3mm; }
.lead { font-size:12pt; line-height:1.6; color:#49566b; }
.cover h1, .end h1 { color:#f8f3e9; font-size:31pt; max-width:160mm; }
.cover .lead, .end .lead { color:#ccd2da; }
.hero-shot { position:absolute; left:16mm; right:16mm; bottom:32mm; width:178mm; border:1px solid #38465b; border-radius:4mm; }
.grid2 { display:grid; grid-template-columns:1fr 1fr; gap:4mm; }
.grid3 { display:grid; grid-template-columns:repeat(3,1fr); gap:3mm; }
.metric-grid { display:grid; grid-template-columns:repeat(4,1fr); gap:3mm; margin:5mm 0; }
.metric,.card { background:#f5f4f0; border:1px solid #e8e5de; border-radius:3mm; padding:4mm; }
.metric b { display:block; font-size:22pt; color:#d68117; margin-bottom:1mm; }
.metric span { font-size:8pt; color:#566174; }
.callout { border-left:3px solid #e8a63a; background:#fff7e8; padding:3mm 4mm; margin:3mm 0; font-size:8.8pt; line-height:1.55; }
.warning { border-left-color:#d45b4a; background:#fff0ed; }
.table { width:100%; border-collapse:collapse; font-size:8pt; line-height:1.45; margin:3mm 0; }
.table th { background:#172238; color:white; text-align:left; padding:2.5mm; font-weight:700; }
.table td { border-bottom:1px solid #e5e7e9; padding:2.3mm; vertical-align:top; }
.table tr:nth-child(even) td { background:#f7f7f5; }
.shot { width:100%; border:1px solid #d8dce2; border-radius:2mm; display:block; }
.shot-sm { max-height:76mm; object-fit:contain; background:#111827; }
.shot-half { width:100%; max-height:78mm; object-fit:contain; background:#111827; }
.caption { font-size:7.6pt; color:#687386; margin-top:1.5mm; }
.flow { display:flex; align-items:stretch; gap:2mm; margin:5mm 0; }
.flow .step { flex:1; border:1px solid #e2dfd8; background:#fbfaf8; border-radius:2.5mm; padding:3mm; text-align:center; font-size:8pt; }
.flow .arrow { align-self:center; color:#df981d; font-size:15pt; font-weight:bold; }
.architecture { display:grid; grid-template-columns:1fr 15mm 1.1fr 15mm 1fr; align-items:center; gap:2mm; margin:6mm 0; }
.node { padding:6mm 3mm; border-radius:3mm; text-align:center; background:#f1f4f8; border:1px solid #d9e0ea; font-size:9pt; }
.node.orange { background:#fff3dc; border-color:#f0d79d; }
.node.green { background:#eaf5f2; border-color:#c6e2d8; }
.arr { color:#d88714; text-align:center; font-size:20pt; }
.small { font-size:8pt; color:#606d80; line-height:1.5; }
.pill { display:inline-block; padding:1.5mm 2.5mm; background:#f3eee3; color:#714e10; border-radius:99px; font-size:7.5pt; margin:0 1mm 1mm 0; }
.contents { columns:2; column-gap:10mm; font-size:9pt; line-height:2.1; }
.contents b { color:#d07f10; padding-right:2mm; }
.code { background:#101b2d; color:#d6e0ed; border-radius:2mm; padding:4mm; font:8pt/1.55 ui-monospace, SFMono-Regular, Menlo, monospace; white-space:pre-wrap; }
.cover-meta { position:absolute; top:128mm; left:16mm; width:178mm; display:grid; grid-template-columns:1fr 1fr; gap:3mm; color:#c5ccd5; font-size:9pt; }
.cover-meta div { border-top:1px solid #3a4659; padding-top:2mm; }
.badge { display:inline-block; color:#fff; background:#c77b16; border-radius:99px; padding:1.5mm 3mm; font-size:7.5pt; font-weight:bold; }
.end .qr { position:absolute; right:18mm; bottom:37mm; width:34mm; background:white; padding:2mm; border-radius:2mm; }
a { color:#9d6510; text-decoration:none; }
"""


def make_page(no: int, title: str, body: str, *, cover=False, end=False, kicker="TAMRA JEJU · PROJECT PORTFOLIO") -> str:
    cls = "page cover" if cover else ("page end" if end else "page")
    top = "<div class='top'><span>TAMRA JEJU · 신화와 제주 양조장 미식 여행</span><span>PORTFOLIO</span></div>"
    foot = f"<div class='foot'><span>TAMRA JEJU · 포트폴리오 · 2026.12</span><span>{no:02d}</span></div>"
    return f"<section class='{cls}'>{top}{body}{foot}</section>"


def build_html(shots: dict[str, str]) -> str:
    q = lambda s: shots[s]
    pages: list[str] = []
    pages.append(make_page(1, "", f"""
      <div class='kicker'>PORTFOLIO · INTERACTIVE GASTRONOMY TRAVEL PLATFORM</div>
      <h1>양조장을 따라<br>제주를 맛보다</h1>
      <p class='lead'>유럽 와이너리 투어의 떼루아 경험을 제주에 옮겨,<br>양조장 · 신화 · 향토 음식을 엮는 미식 여행 플랫폼</p>
      <div class='cover-meta'><div>만든 사람<br><b>이정훈</b></div><div>제작 기간<br><b>2026.11.30 ~ 2026.12.08</b></div><div>서비스 구성<br><b>웹 · 앱 · API · 데이터베이스</b></div><div>웹 주소<br><b>jeju-hanbakwi-jlee64604-5451.vercel.app/tamra</b></div><div>GitHub<br><b>github.com/jlee64604-lang/jeju-hanbakwi</b></div><div>제작 기준<br><b>공개 배포 화면 · 문서 · 저장소</b></div></div>
      <img class='hero-shot' src='{q('hero')}' alt='TAMRA JEJU 첫 화면'>
    """, cover=True))

    pages.append(make_page(2, "", f"""
      <div class='kicker'>01 · 한눈에 보기</div><h1>무엇을 만들었나</h1>
      <p class='lead'>제주 술을 파는 목록에서 한 걸음 더 나아가, 어떤 술을 좋아하는지에서 출발해 양조장 방문과 음식, 지역의 이야기를 한 여정으로 잇습니다.</p>
      <div class='metric-grid'><div class='metric'><b>9곳</b><span>출처를 확인한 실제 술 빚는 곳 · 투어 9종</span></div><div class='metric'><b>3개</b><span>신화와 지역을 엮은 테마 코스</span></div><div class='metric'><b>20건</b><span>신화·술·음식·장소 샘플 아카이브</span></div><div class='metric'><b>3개 언어</b><span>한국어 · 번체 중국어 · 영어</span></div></div>
      <table class='table'><tr><th>서비스가 하는 일</th><th>여행자에게 주는 도움</th></tr><tr><td>취향 고르기</td><td>술의 풍미 · 제주의 풍경 · 여행 속도를 선택해 코스 기준을 잡습니다.</td></tr><tr><td>코스 설계</td><td>양조장과 시음 · 향토 음식 · 신화 이야기를 하루 여정으로 엮습니다.</td></tr><tr><td>현장 지원</td><td>양조장별 방문 정보와 메뉴 뜻, 이동 안내를 확인합니다.</td></tr></table>
      <div class='callout'>소개 영상은 양조장 중심 여행 설계 흐름을 담았습니다. 이 포트폴리오는 강사님 샘플의 개요 · 배경 · 구조 · 기능 · 화면 · 데이터 · API · 품질 · 배포 순서를 참고해 TAMRA JEJU 내용으로 다시 구성했습니다.</div>
      <div class='contents'><b>02</b> 배경과 목표　　<b>03</b> 이용자와 설계 원칙<br><b>04</b> 사용자 여정　　<b>05</b> 시스템 구조<br><b>06</b> 도구와 층 나누기　<b>07</b> 사용 사례와 기능 명세<br><b>08</b> 취향 선택　　<b>09</b> 코스 구성<br><b>10</b> 양조장 아카이브　<b>11</b> 메뉴 스토리텔링<br><b>12</b> 지도·언어 지원　<b>13</b> DB·API·보안<br><b>14</b> 품질·배포·한계</div>
    """))

    pages.append(make_page(3, "", """
      <div class='kicker'>02 · 목적과 배경</div><h1>왜 양조장 여행인가</h1>
      <div class='grid2'><div class='card'><h3>방문 정보가 흩어져 있다</h3><p>양조장마다 투어·시음·구매 가능 여부와 예약 방식이 다릅니다. 여행자는 장소를 하나씩 찾아 비교해야 합니다.</p></div><div class='card'><h3>술과 제주의 이야기가 분리돼 있다</h3><p>술의 재료와 풍토, 신화, 음식 페어링이 여러 자료에 흩어져 있어 여행 동선으로 연결하기 어렵습니다.</p></div><div class='card'><h3>외국인에게 메뉴가 낯설다</h3><p>몸국·빙떡 같은 향토 음식은 이름만 옮기면 뜻과 유래, 주문 방법이 전달되지 않을 수 있습니다.</p></div><div class='card'><h3>시음 여행은 이동 안전도 필요하다</h3><p>양조장 사이 이동과 시음 후 귀가 방법을 함께 생각해야 여행 계획이 현실적입니다.</p></div></div>
      <h2 style='margin-top:7mm'>TAMRA JEJU의 방향</h2><p class='lead'>유럽 와이너리 투어의 테이스팅·떼루아 경험을 참고해, 제주 술을 만든 사람과 장소, 음식, 이야기를 직접 찾아가는 여정으로 구성합니다.</p>
      <div class='callout'>프로젝트의 중심은 제주 양조장과 와이너리, 브루어리입니다. 신화와 제주어, 음식 콘텐츠는 여행을 더 깊이 이해하고 현장에서 도움을 받게 하는 연결 기능입니다.</div>
    """))

    pages.append(make_page(4, "", """
      <div class='kicker'>03 · 이용자와 설계 원칙</div><h1>누구를 위한 서비스인가</h1>
      <table class='table'><tr><th>이용자</th><th>필요</th><th>서비스가 돕는 방법</th></tr><tr><td>제주 초행 여행자</td><td>술·지역·음식의 관계를 모르고 방문 계획이 막막함</td><td>취향 선택, 코스별 이야기, 장소 카드를 한 흐름으로 제공</td></tr><tr><td>와인·크래프트 음료 여행자</td><td>테이스팅과 지역 풍토를 함께 경험하고 싶음</td><td>풍미 노트, 양조장 정보, 음식 페어링을 연결</td></tr><tr><td>외국인 여행자</td><td>음식 이름과 주문 방법이 낯설고 길 찾기가 어려움</td><td>3개 언어 전환, 메뉴 설명, 큰 글씨 주문 카드, 지도 연결</td></tr><tr><td>제주 이야기 탐방자</td><td>장소를 둘러싼 역사와 신화를 알고 싶음</td><td>설문대할망·영등할망·자청비 서사와 지역 코스를 연결</td></tr></table>
      <h2 style='margin-top:8mm'>디자인 원칙</h2><div class='grid3'><div class='card'><h3>맛에서 출발</h3><p>감귤·곡물·증류주의 풍미 선택을 첫 계획 입력으로 둡니다.</p></div><div class='card'><h3>장소를 확인</h3><p>운영과 방문 가능 여부를 ✓ · ✕ · ⏳로 나눠 표시합니다.</p></div><div class='card'><h3>이야기를 연결</h3><p>신화·음식·지역을 한 코스로 엮고 출처와 확인 상태를 밝힙니다.</p></div></div>
    """))

    pages.append(make_page(5, "", """
      <div class='kicker'>04 · 사용 흐름</div><h1>취향에서 현장까지</h1>
      <div class='flow'><div class='step'><b>01</b><br>풍미 선택<br>감귤 · 곡물 · 증류</div><div class='arrow'>→</div><div class='step'><b>02</b><br>풍경 선택<br>동부 · 중산간 · 서부</div><div class='arrow'>→</div><div class='step'><b>03</b><br>여행 속도<br>양조장 중심 · 균형 코스</div><div class='arrow'>→</div><div class='step'><b>04</b><br>코스 확인<br>신화 · 음식 · 장소</div></div>
      <div class='flow'><div class='step'><b>05</b><br>양조장 찾기<br>투어 · 시음 · 구매 상태</div><div class='arrow'>→</div><div class='step'><b>06</b><br>현장 정보<br>운영 · 예약 · 지도</div><div class='arrow'>→</div><div class='step'><b>07</b><br>음식 이해<br>뜻 · 유래 · 술 페어링</div><div class='arrow'>→</div><div class='step'><b>08</b><br>안전하게 이동<br>대중교통 · 택시 · 걷기</div></div>
      <img class='shot' src='"""+q('hero')+"""' style='max-height:91mm;object-fit:cover;object-position:top'>
      <div class='callout'>AI 코스 기능은 취향과 자유 문장을 받아 여행안을 제안합니다. 이 PDF의 화면 캡처는 로그인 없이 확인할 수 있는 공개 UI만 사용했습니다.</div>
    """))

    pages.append(make_page(6, "", """
      <div class='kicker'>05 · 시스템 구조</div><h1>웹과 앱이 같은 서버를 씁니다</h1>
      <p>화면은 API에서 데이터를 받고, 서버가 데이터베이스와 AI·날씨 서비스에 연결합니다. Supabase는 구글 로그인 인증에도 사용합니다.</p>
      <div class='architecture'><div class='node orange'><b>웹</b><br>Next.js<br>/tamra 인터랙션</div><div class='arr'>→</div><div class='node'><b>FastAPI</b><br>주소 · 권한 확인<br>서비스 · 데이터 가공</div><div class='arr'>→</div><div class='node green'><b>Supabase</b><br>PostgreSQL<br>TAMRA 데이터</div></div>
      <div class='architecture'><div class='node orange'><b>Flutter 앱</b><br>TAMRA 화면<br>웹과 같은 기능군</div><div class='arr'>→</div><div class='node'><b>FastAPI</b><br>AI · 지도 자료<br>방문 기록</div><div class='arr'>→</div><div class='node green'><b>외부 서비스</b><br>Gemini · Open-Meteo<br>Google Auth</div></div>
      <div class='code'>화면 → API 주소 → service → repo.py → Supabase
                         ↘ Gemini / 날씨 API</div>
      <div class='callout'>화면 코드에서 DB 테이블을 직접 읽거나 쓰지 않습니다. 외부 AI 호출과 비밀키 사용은 서버에서 처리합니다.</div>
    """))

    pages.append(make_page(7, "", """
      <div class='kicker'>06 · 도구와 층 나누기</div><h1>역할을 나눠 바꾸기 쉽게</h1>
      <table class='table'><tr><th>부분</th><th>주요 도구</th><th>맡은 일</th></tr><tr><td>웹</td><td>Next.js · React · Tailwind CSS</td><td>/tamra 화면과 인터랙션, 배포 웹 제공</td></tr><tr><td>앱</td><td>Flutter · Dart</td><td>같은 API를 쓰는 모바일 화면과 웹뷰 연결</td></tr><tr><td>서버</td><td>FastAPI · Python</td><td>요청 검사, 데이터 가공, AI 호출, 권한과 이용 제한</td></tr><tr><td>데이터베이스</td><td>Supabase · PostgreSQL</td><td>샘플 아카이브와 사용자별 방문 기록</td></tr><tr><td>AI</td><td>Gemini</td><td>자유 문장 코스 생성, 메뉴판 사진 해석</td></tr><tr><td>배포</td><td>Vercel · GitHub</td><td>웹/API 배포와 소스 관리</td></tr></table>
      <h2 style='margin-top:8mm'>서버 코드 층</h2><div class='flow'><div class='step'><b>routers</b><br>주소와 입출력<br>받아 넘기기</div><div class='arrow'>→</div><div class='step'><b>services</b><br>업무 규칙<br>AI·외부 호출</div><div class='arrow'>→</div><div class='step'><b>repo.py</b><br>데이터베이스<br>접근 모음</div></div>
      <h2 style='margin-top:7mm'>화면 코드 층</h2><div class='flow'><div class='step'><b>화면</b><br>조립과 표현</div><div class='arrow'>→</div><div class='step'><b>hooks / controllers</b><br>상태·불러오기</div><div class='arrow'>→</div><div class='step'><b>API client</b><br>서버 호출</div></div>
      <p class='small'>층별 책임을 나눠 테스트 때 바깥 의존성을 바꿔 끼울 수 있게 했습니다.</p>
    """))

    pages.append(make_page(8, "", """
      <div class='kicker'>07 · 사용 사례</div><h1>사용자·운영자·외부 서비스</h1>
      <div class='grid3'><div class='card'><h3>방문자</h3><p>브랜드 이야기, 테마 코스, 양조장, 메뉴 디코더, 제주어 자료, 3D 지도를 탐색합니다.</p></div><div class='card'><h3>로그인 사용자</h3><p>AI 코스와 메뉴판 기능을 사용하고, 다녀온 장소를 계정에 저장합니다.</p></div><div class='card'><h3>운영자</h3><p>출처가 있는 술 빚는 곳과 아카이브 자료를 관리하고 상태를 확인합니다.</p></div></div>
      <h2 style='margin-top:8mm'>주요 사용 사례</h2>
      <table class='table'><tr><th>사용 사례</th><th>행위자</th><th>결과</th></tr><tr><td>풍미와 지역을 골라 여행 방향 세우기</td><td>방문자</td><td>취향에 맞는 코스 후보를 비교</td></tr><tr><td>신화·양조장·음식 일정 살펴보기</td><td>방문자</td><td>코스 서사와 시간대별 계획을 확인</td></tr><tr><td>술 빚는 곳 방문 조건 확인</td><td>방문자</td><td>투어·시음·구매·운영 상태와 출처 조회</td></tr><tr><td>메뉴 설명과 주문 카드 보기</td><td>방문자</td><td>음식 유래와 어울리는 술을 확인</td></tr><tr><td>AI 자유 문장으로 코스·메뉴 해석 요청</td><td>로그인 사용자</td><td>서버가 권한과 이용 한도를 확인한 뒤 응답</td></tr></table>
      <div class='callout'>세부 개인 기능은 로그인이 필요할 수 있습니다. 공개 화면과 로그인 후 화면의 경계를 메뉴와 안내 문구에서 드러냅니다.</div>
    """))

    pages.append(make_page(9, "", """
      <div class='kicker'>08 · 기능 명세</div><h1>여행 준비를 돕는 기능들</h1>
      <table class='table'><tr><th>ID</th><th>기능</th><th>입력·처리</th><th>출력·결과</th></tr><tr><td>F-01</td><td>취향 선택</td><td>술 풍미 · 지역 · 여행 페이스 선택</td><td>원하는 여행 방향을 구성</td></tr><tr><td>F-02</td><td>AI 신탁 플래너</td><td>선택 값 · 자유 문장</td><td>신화·술·음식·장소 코스 제안</td></tr><tr><td>F-03</td><td>신화×핫플 코스</td><td>세 가지 지역 테마 중 선택</td><td>신화 이야기와 시간대별 일정</td></tr><tr><td>F-04</td><td>양조장 아카이브</td><td>술 종류 · 코스 필터</td><td>7곳 방문 정보와 확인 출처</td></tr><tr><td>F-05</td><td>메뉴 디코더</td><td>향토 음식 선택 또는 메뉴판 사진</td><td>뜻·유래·페어링·주문 카드</td></tr><tr><td>F-06</td><td>3D 지도</td><td>장소 유형·핀 선택</td><td>대략 위치와 장소 정보</td></tr><tr><td>F-07</td><td>다국어·제주어</td><td>한국어·繁體中文·English</td><td>메뉴·사전·여행 표현 이해</td></tr><tr><td>F-08</td><td>다녀온 곳</td><td>로그인 후 장소 표시</td><td>계정별 방문 기록</td></tr></table>
      <p class='small'>AI 추천은 데이터에 없는 장소를 새로 만들어 내지 않도록 서버에서 후보를 제한하고, 서비스 실패 시 규칙 결과를 돌려줍니다.</p>
    """))

    pages.append(make_page(10, "", f"""
      <div class='kicker'>09 · 기능 ① 취향 선택</div><h1>여행의 방향을 먼저 고릅니다</h1>
      <img class='shot shot-sm' src='{q('preferences')}'>
      <p class='caption'>실제 배포 화면 · 감귤 풍미, 동부 해안, 양조장·미식 중심을 선택한 상태</p>
      <div class='grid2' style='margin-top:5mm'><div class='card'><h3>풍미</h3><p>감귤·과실의 산뜻함, 곡물·청주의 구수함, 증류주의 드라이한 맛을 선택합니다.</p></div><div class='card'><h3>풍경</h3><p>동부 바다, 한라산 자락과 중산간, 서부 해안과 오름 중 여행 지역을 고릅니다.</p></div><div class='card'><h3>여행 페이스</h3><p>양조장·로컬 미식 중심 또는 신화·핫플이 균형을 이루는 방식을 선택합니다.</p></div><div class='card'><h3>조건</h3><p>운전·음주량·날씨·동행·여행 기간 등 필요한 조건을 자유 문장으로 적을 수 있습니다.</p></div></div>
      <div class='callout warning'>AI 결과 요청은 인증이 필요한 기능입니다. 이 문서의 화면 확인에서는 로그인 정보가 나오지 않도록 결과 요청을 실행하지 않았습니다.</div>
    """))

    pages.append(make_page(11, "", f"""
      <div class='kicker'>10 · 기능 ② 세 가지 테마 코스</div><h1>신화와 풍토가 코스의 뼈대</h1>
      <table class='table'><tr><th>코스</th><th>지역</th><th>신화</th><th>술과 음식 페어링</th></tr><tr><td>01 · 창조와 풍요</td><td>서귀포 · 중산간</td><td>설문대할망</td><td>오메기술·고소리술 × 몸국·돔베고기</td></tr><tr><td>02 · 바람과 바다</td><td>구좌 · 김녕 · 성산</td><td>영등할망</td><td>감귤 와인·한라봉 증류주 × 옥돔·성게미역국</td></tr><tr><td>03 · 농경과 개척</td><td>애월 · 한림</td><td>자청비</td><td>메밀 소주·보리 막걸리 × 흑돼지·빙떡</td></tr></table>
      <img class='shot shot-sm' src='{q('course')}'>
      <p class='caption'>코스는 술 종류만 나열하지 않고 지역·신화·음식으로 기억에 남는 맥락을 만듭니다.</p>
      <div class='callout'>Core: 신화·양조장·지역 음식. Light: 카페·디저트·휴식. 두 리듬을 조합해 하루 일정에 이동과 회복 시간을 둡니다.</div>
    """))

    pages.append(make_page(12, "", f"""
      <div class='kicker'>11 · 코스 상세</div><h1>영등할망과 동부 해안</h1>
      <img class='shot shot-sm' src='{q('course')}'>
      <p class='caption'>COURSE 02 선택 후 표시되는 신화 서사, 풍미 정보, 지도 안내</p>
      <div class='grid2' style='margin-top:4mm'><div class='card'><h3>서사</h3><p>바람과 바다의 풍요를 안겨 주는 영등할망 이야기를 구좌·김녕·성산 지역으로 연결합니다.</p></div><div class='card'><h3>떼루아와 테이스팅</h3><p>감귤 와인과 한라봉 증류주의 산미·향·바디감을 풍경의 설명과 함께 보여 줍니다.</p></div><div class='card'><h3>페어링</h3><p>옥돔구이와 성게미역국을 바다의 감칠맛과 산뜻한 과실주에 연결합니다.</p></div><div class='card'><h3>이동</h3><p>지도 핀과 마지막 구간 안내를 제공하고, 시음이 있으면 운전을 피하도록 안내합니다.</p></div></div>
    """))

    pages.append(make_page(13, "", f"""
      <div class='kicker'>12 · 시간대별 여정</div><h1>양조장·식사·휴식을 잇다</h1>
      <img class='shot shot-sm' src='{q('itinerary')}'>
      <p class='caption'>선택 코스 상세 안의 추천 하루 일정과 이동 안전 안내</p>
      <table class='table' style='margin-top:4mm'><tr><th>시간</th><th>구분</th><th>여정 예시</th></tr><tr><td>11:00</td><td>Core · 양조장</td><td>술 빚는 곳 투어와 테이스팅</td></tr><tr><td>12:30</td><td>Core · 미식</td><td>지역 재료와 신화 이야기가 담긴 향토 음식</td></tr><tr><td>14:30</td><td>Light · 리프레시</td><td>꽃밭 산책 또는 로컬 카페·디저트</td></tr></table>
      <div class='callout warning'>술을 마신 뒤에는 운전하지 않습니다. 차를 두고 버스·택시·대리운전 또는 걷기로 이동하도록 코스 안내에 반복 표시합니다.</div>
    """))

    pages.append(make_page(14, "", f"""
      <div class='kicker'>13 · 기능 ③ 양조장 아카이브</div><h1>방문 전에 확인할 정보</h1>
      <img class='shot shot-sm' src='{q('archive')}'>
      <p class='caption'>‘양조장’ 필터를 고른 실제 배포 화면</p>
      <div class='grid2' style='margin-top:4mm'><div><h3>분류와 검색</h3><p>전통주·소주 양조장, 와이너리, 브루어리를 구분해 찾습니다. 신화 코스와 연결해 술과 지역을 함께 봅니다.</p><h3>상태 표현</h3><p>운영 확인, 방문 전 확인, 상시 개방 여부를 구분합니다.</p></div><div><h3>방문 가능 항목</h3><p>투어·시음·구매 정보를 각각 ✓ · ✕ · ⏳로 표시합니다. 확인되지 않은 내용은 미확인 상태로 남깁니다.</p><h3>출처</h3><p>업체 공식 자료·지자체 관광 정보·기사 등 확인한 링크와 확인 날짜를 제공합니다.</p></div></div>
      <div class='metric-grid'><div class='metric'><b>9</b><span>기록한 실제 장소</span></div><div class='metric'><b>5종</b><span>술 종류</span></div><div class='metric'><b>3</b><span>신화 테마 코스</span></div><div class='metric'><b>출처</b><span>방문 조건마다 연결</span></div></div>
    """))

    pages.append(make_page(15, "", f"""
      <div class='kicker'>14 · 양조장 상세</div><h1>카드에서 현장 정보까지</h1>
      <img class='shot shot-sm' src='{q('brewery')}'>
      <p class='caption'>제주샘주 상세 예시 · 방문 가능 조건과 출처를 펼쳐 확인</p>
      <table class='table'><tr><th>보여 주는 정보</th><th>예시</th></tr><tr><td>장소와 대표 상품</td><td>제주샘주 · 고소리술 · 제주 좁쌀 전통 증류주</td></tr><tr><td>투어와 시음</td><td>체험 형태 · 예약 조건 · 시음 여부</td></tr><tr><td>운영</td><td>시간 · 휴무 · 전화</td></tr><tr><td>주변</td><td>관광지와 식당, 거리 확인 여부</td></tr><tr><td>출처</td><td>확인한 날과 근거 링크</td></tr></table>
      <div class='callout warning'>가격·시간·예약 조건은 바뀔 수 있습니다. 자료가 확인되지 않은 칸을 사실처럼 채우지 않고 방문 전에 직접 확인하도록 알립니다.</div>
    """))

    pages.append(make_page(0, "", f"""
      <div class='kicker'>14-2 · 투어와 예약 연결</div><h1>요금·시간·예약을 한 카드에</h1>
      <img class='shot shot-sm' src='{q('tour')}'>
      <p class='caption'>맥파이 브루어리 상세의 투어 카드 · 실제 배포 화면</p>
      <table class='table'><tr><th>양조장</th><th>투어 · 체험</th><th>예약 연결</th></tr><tr><td>맥파이 브루어리</td><td>양조장 투어 1인 20,000원(평일 18:00 · 주말 13·14·16·18시) · 테이스팅 클래스 40,000원(최대 6명)</td><td>네이버 예약</td></tr><tr><td>제주맥주 양조장</td><td>도슨트 · 오디오 · 전용잔 · 단체 4종 (요금 · 시간표는 공식 페이지에 없어 예약 페이지에서 확인)</td><td>네이버 예약 업체 페이지</td></tr><tr><td>제주곶밭</td><td>진 증류 클래스 · 감귤 막걸리 빚기 2종</td><td>대행 사이트(WAUG)</td></tr></table>
      <div class='callout'>카드에는 요금 · 시간 · 소요 · 정원 · 연령 · 언어 · 예약 버튼 · 영어 투어 문의 메일 초안이 있습니다. 투어마다 근거 주소(https)와 확인한 날(2026-12-07)을 적고, 모르는 값은 비워 두어 &quot;예약 페이지에서 확인&quot;으로 보여 줍니다.</div>
      <div class='callout warning'>예약 · 결제는 대신 하지 않고 업체의 예약 페이지로 보냅니다. 맥파이 예약 버튼을 지도 장소 화면이 아니라 네이버 예약 항목으로 바로 연결하는 수정은 다음 배포에 반영합니다 ⏳.</div>
    """))

    pages.append(make_page(0, "", f"""
      <div class='kicker'>14-3 · 투어 앞뒤 일정 잇기</div><h1>근처 관광지와 음식점</h1>
      <img class='shot shot-sm' src='{q('nearby')}'>
      <p class='caption'>맥파이 상세의 근처 목록 · 거리 · 요금 · 시간을 한 줄에</p>
      <table class='table'><tr><th>양조장</th><th>근처 관광지 (투어 전)</th><th>근처 음식점</th></tr><tr><td>맥파이 브루어리</td><td>절물자연휴양림 · 불탑사 · 삼양동 유적 · 도련 감귤나무 숲</td><td>금뽕똘(점심) · 고우니가든(점심 · 저녁)</td></tr><tr><td>제주맥주 양조장</td><td>금능 · 협재 해변 · 한림공원 · 금능석물원 · 월령선인장군락지</td><td>협재온다정 · 비양놀(카페)</td></tr></table>
      <div class='callout'>맥파이 평일 투어는 18:00 시작이라 관광지는 투어 전 낮에, 식사는 투어 뒤 저녁(고우니가든 22:00까지)으로 나눴습니다. 비양도는 막배(15:45)가 투어보다 빨라 뺐습니다.</div>
      <div class='callout warning'>손으로 조사한 목록입니다(2026-12-07). 거리는 한국관광공사 목록의 반올림 직선 값이고 이동 시간은 공식 값을 못 찾았습니다. 영업 여부는 자료 갱신일 기준이라 방문 전 전화로 확인해야 합니다 ⏳. 이후 단계에서 DB의 관광지를 거리순으로 자동 추천할 계획입니다.</div>
    """))

    pages.append(make_page(16, "", f"""
      <div class='kicker'>15 · 기능 ④ 메뉴 디코더</div><h1>번역을 넘어 음식 이야기를</h1>
      <img class='shot shot-sm' src='{q('decoder')}'>
      <p class='caption'>몸국·돔베고기·성게미역국·빙떡의 이름, 유래, 페어링, 주문 카드</p>
      <div class='grid2' style='margin-top:4mm'><div class='card'><h3>뜻과 유래</h3><p>문자 그대로 옮기면 오해할 수 있는 메뉴를 재료와 조리, 제주에서 먹는 맥락으로 풀어 씁니다.</p></div><div class='card'><h3>술 페어링</h3><p>맑은 청주·증류주·감귤 발효주 등 메뉴에 어울리는 제주 술을 설명합니다.</p></div><div class='card'><h3>현장 주문</h3><p>직원에게 보여 주는 큰 글씨 주문 카드를 한국어·번체·영어로 제공합니다.</p></div><div class='card'><h3>사진 해석</h3><p>로그인 후 메뉴판을 읽는 기능은 읽은 사진을 저장하지 않는 방식으로 설계했습니다.</p></div></div>
    """))

    pages.append(make_page(17, "", f"""
      <div class='kicker'>16 · 기능 ⑤ 3D 지도</div><h1>제주 공간과 장소를 한눈에</h1>
      <img class='shot shot-sm' src='{q('map3d')}'>
      <p class='caption'>아카이브 안에서 여는 TAMRA 3D 지도 · 장소 유형별 핀과 지형</p>
      <p>양조장·술 박물관·식당·신화·역사·감귤밭을 서로 다른 핀으로 보여 줍니다. 핀을 누르면 장소 안내를 읽고, 로그인한 이용자는 다녀온 곳을 표시할 수 있습니다.</p>
      <div class='callout'>지도에는 실제 위치가 아닌 대략 위치가 포함될 수 있습니다. 지도의 높이 자료와 장소 데이터 출처를 화면에 표시하고, 위치 정확도를 과장하지 않습니다.</div>
    """))

    pages.append(make_page(18, "", f"""
      <div class='kicker'>17 · 다국어와 제주어 지원</div><h1>여행 현장에서 이해를 돕다</h1>
      <div class='grid2'><div><img class='shot shot-half' src='{q('language')}'><p class='caption'>제주어 사전과 여행 제주어 · 별도 보조 기능</p></div><div><img class='shot shot-half' src='{q('mobile')}'><p class='caption'>390px 화면에서 확인한 모바일 레이아웃</p></div></div>
      <table class='table' style='margin-top:5mm'><tr><th>기능</th><th>여행 중 역할</th></tr><tr><td>한국어 · 繁體中文 · English</td><td>메뉴와 코스 설명을 익숙한 언어로 탐색</td></tr><tr><td>제주어 사전</td><td>제주 고유 표현의 뜻과 확인한 출처를 제공</td></tr><tr><td>여행 제주어</td><td>식당·길·관광지에서 쓸 표현을 상황별로 확인</td></tr></table>
      <div class='callout'>이 기능들은 양조장 중심의 핵심 여정을 보완합니다. 외국인과 제주 초행자가 장소와 음식, 지역 표현을 이해하도록 돕습니다.</div>
    """))

    pages.append(make_page(0, "", """
      <div class='kicker'>17-2 · 운영자가 고치는 화면</div><h1>관리자 화면과 제주어 사전 DB</h1>
      <p class='lead'>코드를 고치지 않고도 운영자가 자료를 바꾸도록, 관리자 화면(/tamra/admin)에서 탭별로 관리합니다. 관리자 계정으로 로그인해야 열려 이 PDF에는 화면 캡처를 넣지 않았습니다.</p>
      <table class='table'><tr><th>탭</th><th>하는 일</th></tr><tr><td>현황 요약</td><td>첫 화면 카드로 항목 수와 확인 필요 항목을 한눈에</td></tr><tr><td>여행지</td><td>숨김 · 복구, 사진 없음 · 좌표 없음 걸러 보기</td></tr><tr><td>탐라 가이드</td><td>아카이브 항목 추가 · 수정 · 숨김 · 복구, 항목 고유 주소 · 링크 복사</td></tr><tr><td>제주어 사전</td><td>낱말 추가 · 수정 · 숨김 · 복구 (출처 필수)</td></tr><tr><td>AI 명령 · 번역 제안</td><td>AI가 낸 수정안을 사람이 승인한 줄만 저장, 여행지 이름 · 한 줄 요약의 영어 · 번체 번역 제안</td></tr></table>
      <div class='grid2'><div class='card'><h3>사전을 DB로 옮긴 이유</h3><p>서버는 DB(tamra_dialect)를 먼저 읽고 표가 없거나 비면 파일로 대신합니다. 번역기(AI)에 주는 근거 낱말도 같은 DB 사전에서 읽어, 사전을 고치면 번역기 근거도 함께 바뀝니다.</p></div><div class='card'><h3>안전 장치</h3><p>관리자 주소는 로그인 없이 열면 401입니다. 공개 목록에는 출처가 있고 숨기지 않은 낱말만 나갑니다. 삭제 주소는 만들지 않았습니다.</p></div></div>
      <div class='callout warning'>관리자 화면의 저장 동작은 운영 DB를 바꾸므로 배포에서 눌러 확인하지 않았습니다 ⏳. 번역 제안은 012 마이그레이션 실행 뒤에 동작합니다.</div>
    """))

    pages.append(make_page(19, "", """
      <div class='kicker'>18 · 데이터베이스 구조</div><h1>샘플 정보와 사용자 기록</h1>
      <div class='architecture' style='grid-template-columns:1fr 15mm 1.2fr 15mm 1fr'><div class='node orange'><b>tamra_items</b><br>신화 · 술 · 음식 · 장소<br>샘플 20건</div><div class='arr'>→</div><div class='node'><b>API / repository</b><br>조회 · 필터 · 권한 확인<br>외부 호출</div><div class='arr'>→</div><div class='node green'><b>Supabase</b><br>PostgreSQL<br>영속 저장</div></div>
      <table class='table'><tr><th>데이터</th><th>역할</th><th>주의</th></tr><tr><td>tamra_items</td><td>신화·전통주·음식·장소 코스용 샘플 20건</td><td>설명과 장소는 학습용 예시임을 표시</td></tr><tr><td>tamra_breweries</td><td>출처를 확인한 실제 술 빚는 곳 9곳 · 투어 9종 · 근처 목록</td><td>영업 정보는 변할 수 있어 방문 전 재확인</td></tr><tr><td>tamra_dialect</td><td>제주어 사전 22개 (DB 우선, 비면 파일)</td><td>출처 필수 · 숨김/복구 · 관리자만 수정</td></tr><tr><td>spot_translations</td><td>여행지 영어·번체 번역 (012 마이그레이션)</td><td>서버만 읽고 씀 · 비면 한국어</td></tr><tr><td>tamra_board</td><td>3D 지도 보드 장소와 설명</td><td>대략 위치와 샘플 항목을 구분</td></tr><tr><td>tamra_visits</td><td>로그인 사용자의 방문 장소</td><td>모든 질의에 사용자 ID 조건</td></tr><tr><td>AI 이용 기록</td><td>하루 횟수·짧은 요청 제한</td><td>사진과 질문 원문은 저장하지 않음</td></tr></table>
      <div class='callout'>DB 접근은 `api/repo.py`로 모읍니다. 화면은 서버 API를 이용하며, 개인 데이터는 인증된 사용자 범위에서 다룹니다.</div>
    """))

    pages.append(make_page(20, "", """
      <div class='kicker'>19 · API 명세</div><h1>웹과 앱이 함께 쓰는 약속</h1>
      <table class='table'><tr><th>메서드</th><th>주소</th><th>로그인</th><th>기능</th></tr><tr><td>GET</td><td>/tamra/items</td><td>없음</td><td>신화·술·음식·장소 아카이브와 필터</td></tr><tr><td>GET</td><td>/tamra/breweries</td><td>없음</td><td>출처가 있는 양조장·와이너리·브루어리 9곳 (투어 · 근처 목록 포함)</td></tr><tr><td>GET</td><td>/tamra/board</td><td>없음</td><td>3D 지도와 보드 장소</td></tr><tr><td>POST</td><td>/tamra/oracle</td><td>AI 정책에 따름</td><td>취향·조건을 바탕으로 코스 후보 반환</td></tr><tr><td>POST</td><td>/tamra/menu-decode</td><td>AI 정책에 따름</td><td>메뉴판을 읽어 사전과 비교</td></tr><tr><td>GET / PUT / DELETE</td><td>/me/tamra/visits</td><td>필요</td><td>내가 다녀온 곳을 조회·표시·삭제</td></tr><tr><td>GET</td><td>/tamra/dialect · /travel</td><td>없음</td><td>제주어 사전과 여행 표현</td></tr><tr><td>GET / POST / PATCH</td><td>/admin/dialect</td><td>관리자</td><td>사전 추가·수정·숨김·복구</td></tr></table>
      <div class='code'>웹·앱 → lib/api.ts / api_client.dart → FastAPI router
                                  → service → repo.py → DB</div>
      <p>요청 주소와 응답 모양은 `docs/api.md`를 기준으로 관리합니다. 화면과 API 계약을 함께 바꾸도록 프로젝트 규칙에 기록했습니다.</p>
    """))

    pages.append(make_page(21, "", """
      <div class='kicker'>20 · AI와 개인정보</div><h1>필요한 만큼만 묻고 보관</h1>
      <table class='table'><tr><th>항목</th><th>설계</th></tr><tr><td>API 키</td><td>Gemini·Supabase 서비스 키는 서버 환경에 두고 화면·저장소에 넣지 않습니다.</td></tr><tr><td>AI 장소 후보</td><td>코스 후보는 DB 항목으로 제한하고, AI가 낸 알 수 없는 장소는 제외합니다.</td></tr><tr><td>사진과 질문</td><td>메뉴판 사진과 질문 원문은 저장하지 않는다고 안내합니다.</td></tr><tr><td>이용량</td><td>사용자별 하루 무료 횟수와 분당 제한을 서버에서 확인합니다.</td></tr><tr><td>로그인</td><td>구글 인증 토큰을 서버에서 검증하고, 개인 기록은 인증된 사용자 ID로만 조회합니다.</td></tr><tr><td>음주 안전</td><td>시음이 포함된 코스에는 음주운전 금지와 대체 이동 안내를 표시합니다.</td></tr></table>
      <div class='callout warning'>사이트가 공개하는 학습용 샘플, 실제 장소, 미확인 방문 조건을 구분합니다. 업체 운영 정보는 방문 전에 다시 확인하도록 안내합니다.</div>
      <p class='small'>이 포트폴리오의 화면 캡처는 새 브라우저 세션에서 수행했습니다. 로그인을 하지 않았고 AI 요청도 실행하지 않았습니다.</p>
    """))

    pages.append(make_page(22, "", """
      <div class='kicker'>21 · 테스트와 확인</div><h1>검증 기록과 화면 확인</h1>
      <div class='metric-grid'><div class='metric'><b>517</b><span>서버 pytest</span></div><div class='metric'><b>302</b><span>웹 Vitest</span></div><div class='metric'><b>348</b><span>앱 Flutter test</span></div><div class='metric'><b>3</b><span>서버·웹·앱</span></div></div>
      <table class='table'><tr><th>대상</th><th>문서에 기록된 확인</th><th>기록 날짜</th></tr><tr><td>양조장 데이터 API</td><td>실제 장소 9곳 · 투어 9종 · 근처 목록 · 출처 · 사용자별 방문 기록</td><td>2026-12-04 · 12-07</td></tr><tr><td>배포 서버 · 웹 · 앱</td><td>/status 정상 · 9곳 · 투어 9종 · 사전 22개 응답, 웹과 아이폰 앱에서 투어 카드 · 예약 버튼 직접 확인</td><td>2026-12-08</td></tr><tr><td>웹</td><td>아카이브 분류 · 지도 · 여행 제주어 · 반응형 화면</td><td>2026-12-04</td></tr><tr><td>앱</td><td>아카이브 필터 · TAMRA 화면 · API 흐름</td><td>2026-12-04</td></tr><tr><td>제출 PDF</td><td>실제 배포 화면 캡처 · PDF 페이지 수·텍스트·렌더 확인</td><td>이번 생성</td></tr></table>
      <div class='callout'>자동 테스트 숫자는 `docs/CHECKLIST.md`의 마지막 기록을 옮겼습니다. 이번 PDF 생성에서 전체 테스트를 다시 실행하지 않았습니다.</div>
    """))

    pages.append(make_page(23, "", """
      <div class='kicker'>22 · 배포와 운영</div><h1>DB에서 웹까지 순서대로</h1>
      <div class='flow'><div class='step'><b>1</b><br>Supabase<br>DB · 로그인 설정</div><div class='arrow'>→</div><div class='step'><b>2</b><br>FastAPI<br>서버 배포</div><div class='arrow'>→</div><div class='step'><b>3</b><br>Next.js<br>웹 배포</div><div class='arrow'>→</div><div class='step'><b>4</b><br>실제 화면<br>API · 모바일 확인</div></div>
      <table class='table'><tr><th>항목</th><th>주소·위치</th><th>설명</th></tr><tr><td>웹</td><td>jeju-hanbakwi-jlee64604-5451.vercel.app/tamra</td><td>여행자용 TAMRA JEJU</td></tr><tr><td>API</td><td>jeju-hanbakwi-api-jlee.vercel.app/docs</td><td>FastAPI 자동 문서</td></tr><tr><td>소스</td><td>github.com/jlee64604-lang/jeju-hanbakwi</td><td>웹 · 앱 · API · 문서</td></tr></table>
      <h2 style='margin-top:8mm'>운영 자료</h2><p>`docs/api.md`는 주소와 응답, `docs/architecture.md`는 코드 층, `docs/live-test.md`는 실제 배포 확인, `docs/CHECKLIST.md`는 확인 결과와 남은 일을 기록합니다.</p>
      <div class='callout'>새 환경 변수는 이름만 `*.example`에 기록하고, 실제 비밀값은 서버 환경에만 둡니다. 확인하지 않은 항목은 체크리스트에 미완료로 남깁니다.</div>
    """))

    pages.append(make_page(24, "", """
      <div class='kicker'>23 · 한계와 다음 단계</div><h1>확인된 범위와 남은 일</h1>
      <div class='grid2'><div><h3>확인된 범위</h3><ul><li>현재 배포 웹의 브랜드·코스·아카이브 화면</li><li>양조장 9곳 · 투어 카드 · 예약 연결 · 출처 링크</li><li>코스 상세의 시간표·페어링·이동 안전 안내</li><li>웹·앱·API 테스트 기록</li><li>3D 지도와 모바일 폭 레이아웃</li></ul></div><div><h3>다음 단계</h3><ul><li>실제 이용자와 코스 선택 과정을 관찰</li><li>운영 시간·예약·시음 정보 정기 갱신</li><li>외국어 문구를 원어민과 검수</li><li>실제 휴대폰에서 지도·외부 링크 확인</li><li>대중교통과 양조장 이동 시간을 더 정확히 연결</li></ul></div></div>
      <div class='callout warning'>양조장 방문 정보는 바뀔 수 있습니다. 포트폴리오의 날짜와 출처를 확인하고 실제 방문 전 업체에 문의해야 합니다.</div>
      <p class='small'>PDF에 포함한 데이터 수와 테스트 수는 문서에 남은 확인 기록 기준입니다. 확인 날짜가 없는 내용은 확정 정보로 표시하지 않았습니다.</p>
    """))

    qr_path = ROOT / "portfolio" / "qr_tamra.png"
    qr = "data:image/png;base64," + base64.b64encode(qr_path.read_bytes()).decode("ascii") if qr_path.exists() else ""
    pages.append(make_page(25, "", f"""
      <div class='kicker'>24 · TAMRA JEJU</div><h1>양조장을 따라 제주를 맛보다</h1>
      <p class='lead'>제주 술의 떼루아를 발견하고, 신화와 음식의 이야기를 따라가는 여행</p>
      <div class='grid2' style='margin-top:9mm'><div class='card'><h3>웹사이트</h3><p><a href='{WEB}'>{WEB}</a></p><h3>API 문서</h3><p><a href='https://jeju-hanbakwi-api-jlee.vercel.app/docs'>jeju-hanbakwi-api-jlee.vercel.app/docs</a></p><h3>GitHub</h3><p><a href='https://github.com/jlee64604-lang/jeju-hanbakwi'>github.com/jlee64604-lang/jeju-hanbakwi</a></p></div><div class='card'><h3>기획의 핵심</h3><p>좋아하는 술의 풍미에서 시작해 양조장, 지역 음식, 신화 이야기를 한 여정으로 연결합니다.</p><p>운영 정보는 출처와 확인 상태를 표시하고, 시음이 있으면 안전한 이동을 함께 안내합니다.</p></div></div>
      {f"<img class='qr' src='{qr}' alt='TAMRA 웹 QR'>" if qr else ""}
      <p style='position:absolute;bottom:26mm;left:16mm;color:#cbd2dc'>감사합니다</p>
    """, end=True))

    # 쪽을 끼워 넣어도 번호가 어긋나지 않게, 맨 아래 번호를 순서대로 다시 적는다
    pages = [re.sub(r"<span>\d\d</span></div></section>$", f"<span>{i:02d}</span></div></section>", pg) for i, pg in enumerate(pages, start=1)]
    return "<!doctype html><html lang='ko'><meta charset='utf-8'><title>TAMRA JEJU 포트폴리오</title><style>" + CSS + "</style><body>" + "".join(pages) + "</body></html>"


def main():
    with tempfile.TemporaryDirectory(prefix="tamra-portfolio-") as tmp:
        shots = capture_screens(Path(tmp))
        html = build_html(shots)
        with sync_playwright() as p:
            browser = p.chromium.launch()
            page = browser.new_page()
            page.set_content(html, wait_until="load")
            page.pdf(path=str(OUT), format="A4", print_background=True, prefer_css_page_size=True)
            browser.close()
    print(f"완성: {OUT}")


if __name__ == "__main__":
    main()
