"""현재 배포한 TAMRA JEJU 사이트를 녹화해 소개 영상을 만듭니다.

사용: tools/make_tamra_intro.py [웹 주소]
필요: pip install playwright edge-tts mutagen imageio-ffmpeg
      python -m playwright install chromium
결과: portfolio/tamra_intro.mp4

로그인 없이 볼 수 있는 공개 화면만 녹화합니다. 양조장 중심 여행 설계와
신화·미식 코스, 술 빚는 곳 9곳과 투어 카드(예약 · 근처 목록), 메뉴 디코더,
제주어 사전을 보여 줍니다. 로그인, AI 호출, 예약 버튼 클릭은 하지 않습니다.
"""
import asyncio
import shutil
import subprocess
import sys
import time
from pathlib import Path

import edge_tts
import imageio_ffmpeg
from mutagen.mp3 import MP3
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent.parent
WEB = (sys.argv[1] if len(sys.argv) > 1 else "https://jeju-hanbakwi-jlee64604-5451.vercel.app/tamra").rstrip("/")
WORK = ROOT / "tmp_video" / "tamra_work"
OUT = ROOT / "portfolio" / "tamra_intro.mp4"
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
VOICE = "ko-KR-SunHiNeural"
W, H = 1280, 720

SCENES = [
    ("intro", "타무라 제주는 유럽의 와이너리 투어처럼, 제주 양조장을 여행의 중심에 놓은 웹 서비스입니다. 취향에 맞는 술 빚는 곳을 찾고, 투어를 예약하고, 근처 관광지와 식당까지 이어서 하루 코스로 즐길 수 있습니다."),
    ("preferences", "먼저 좋아하는 술의 풍미와 가고 싶은 지역, 여행 속도를 고르면 취향에 맞는 코스를 제안합니다."),
    ("route", "신화와 양조장, 음식 페어링을 한 코스로 엮었습니다. 영등할망의 바람을 따라 동부 해안에서 감귤 와인을 만나고, 옥돔과 성게미역국을 곁들이는 일정입니다."),
    ("makers", "탐라 가이드의 술 빚는 곳에는 전통주와 맥주, 와인, 증류주까지 아홉 곳이 있습니다. 투어와 시음, 구매 가능 여부를 한눈에 확인합니다."),
    ("tour", "맥파이 브루어리를 열어 보면 투어 카드가 나옵니다. 요금과 시간표, 예약 버튼이 있고, 예약은 네이버 예약 페이지로 이어집니다. 가까운 관광지와 음식점도 함께 보여 줘서 투어 앞뒤 일정을 짜기 쉽습니다."),
    ("story", "여행 중 만나는 제주 음식은 메뉴 디코더가 도와줍니다. 이름의 유래와 어울리는 술을 알려 주고, 메뉴판 사진을 올리면 AI가 읽어 줍니다."),
    ("dialect", "제주어 사전에는 출처를 열어 확인한 스물두 개의 말이 있습니다. 삼춘처럼 여행 중에 듣는 말을 검색해 뜻과 영어 풀이를 볼 수 있고, 표준어를 제주어로 바꾸는 번역기도 있습니다."),
    ("closing", "양조장을 따라 제주를 맛보는 여행. 타무라 제주와 함께 취향에 맞는 코스를 짜 보세요. 시음을 하신다면 대중교통이나 택시를 이용해 주세요."),
]

CAPTION_JS = """(() => { const show=()=>{let t=''; try{t=sessionStorage.getItem('tamra_cap')||''}catch(e){}
let el=document.getElementById('__tamra_cap'); if(!el){el=document.createElement('div');el.id='__tamra_cap';el.style.cssText='position:fixed;left:50%;bottom:22px;transform:translateX(-50%);z-index:2147483647;max-width:1100px;padding:11px 22px;border-radius:12px;background:rgba(8,14,24,.88);color:#fff;font:500 21px/1.5 -apple-system,BlinkMacSystemFont,sans-serif;text-align:center;pointer-events:none;word-break:keep-all;box-shadow:0 4px 18px #0008';(document.body||document.documentElement).appendChild(el)}el.textContent=t;el.style.display=t?'block':'none'};window.__showTamraCaption=show;document.addEventListener('DOMContentLoaded',show);})();"""


async def make_voice():
    durations = {}
    for name, text in SCENES:
        path = WORK / f"{name}.mp3"
        await edge_tts.Communicate(text, VOICE, rate="+2%", volume="+0%").save(str(path))
        durations[name] = MP3(path).info.length
    return durations


def record(durations):
    marks = []
    with sync_playwright() as p:
        browser = p.chromium.launch()
        ctx = browser.new_context(
            viewport={"width": W, "height": H},
            screen={"width": W, "height": H},
            device_scale_factor=1,
            locale="ko-KR",
            record_video_dir=str(WORK),
            record_video_size={"width": W, "height": H},
        )
        ctx.add_init_script(CAPTION_JS)
        page = ctx.new_page()
        record_start = time.monotonic()
        page.goto(WEB, wait_until="domcontentloaded")
        page.wait_for_timeout(4500)
        # 화면에 로그인된 계정이나 브라우저 저장 정보가 없도록 새 컨텍스트를 사용합니다.
        page.evaluate("document.documentElement.lang='ko'")

        def caption(text):
            page.evaluate("t=>{sessionStorage.setItem('tamra_cap',t);window.__showTamraCaption?.()}", text)

        def begin(name):
            caption(dict(SCENES)[name])
            marks.append((name, time.monotonic()))
            return time.monotonic() + durations[name] + 0.8

        def hold(until):
            page.wait_for_timeout(max(0, int((until-time.monotonic())*1000)))

        end = begin("intro")
        page.wait_for_timeout(1000)
        page.locator("h1").first.scroll_into_view_if_needed()
        page.wait_for_timeout(800)
        hold(end)

        page.goto(WEB + "#oracle", wait_until="domcontentloaded")
        page.wait_for_timeout(1800)
        oracle = page.locator("#oracle")
        oracle.scroll_into_view_if_needed()
        oracle.get_by_role("button").filter(has_text="상큼한 감귤·과실향").click()
        oracle.get_by_role("button").filter(has_text="에메랄드빛 동부 바다와 바람").click()
        oracle.get_by_role("button").filter(has_text="깊이 있는 양조장 & 로컬 미식 중심").click()
        page.wait_for_timeout(400)
        end = begin("preferences")
        page.mouse.wheel(0, 250)
        hold(end)

        page.goto(WEB + "#tour", wait_until="domcontentloaded")
        page.wait_for_timeout(2000)
        page.locator("#tour button").filter(has_text="COURSE 02").first.click()
        page.locator("#tour").evaluate("el=>el.scrollIntoView({block:'start'})")
        end = begin("route")
        page.wait_for_timeout(3500)
        page.mouse.wheel(0, 450)
        hold(end)

        page.goto(WEB + "#archive", wait_until="domcontentloaded")
        page.wait_for_timeout(1800)
        archive = page.locator("#archive")
        archive.scroll_into_view_if_needed()
        archive.get_by_role("button", name="양조장", exact=True).click()
        page.wait_for_timeout(500)
        page.locator("#brewBlock").evaluate("el=>el.scrollIntoView({block:'start'})")
        end = begin("makers")
        page.mouse.wheel(0, 200)
        hold(end)

        # 맥파이 상세: 투어 카드 · 예약 버튼 · 근처 목록 (예약 버튼은 누르지 않습니다)
        page.locator('#brewGrid [data-brew="magpie"]').click()
        page.wait_for_selector("#brewDialog[open]")
        page.wait_for_timeout(600)
        end = begin("tour")
        modal = page.locator("#brewDialog .brew-modal")
        page.wait_for_timeout(1500)
        for y in (420, 840, 1260, 1680):
            modal.evaluate("(el,y)=>el.scrollTo({top:y,behavior:'smooth'})", y)
            page.wait_for_timeout(1700)
        hold(end)
        page.keyboard.press("Escape")
        page.wait_for_timeout(400)

        page.goto(WEB + "#decoder", wait_until="domcontentloaded")
        page.wait_for_timeout(1800)
        page.locator("#decoder").scroll_into_view_if_needed()
        end = begin("story")
        page.wait_for_timeout(1500)
        page.locator("#dishes button").first.click()
        page.wait_for_timeout(2800)      # 식당에서 보여 줄 주문 카드가 뜬 모습
        page.keyboard.press("Escape")    # 다음 장면을 가리지 않게 닫습니다
        page.wait_for_timeout(500)
        page.mouse.wheel(0, 300)
        hold(end)

        page.goto(WEB + "#dialect", wait_until="domcontentloaded")
        page.wait_for_timeout(1800)
        page.locator("#dialect").scroll_into_view_if_needed()
        end = begin("dialect")
        page.wait_for_timeout(1500)
        page.locator("#dialectQ").fill("삼춘")
        page.wait_for_timeout(1500)
        page.mouse.wheel(0, 350)
        hold(end)

        page.goto(WEB + "#tour", wait_until="domcontentloaded")
        page.wait_for_timeout(1800)
        page.locator("#tour").scroll_into_view_if_needed()
        page.mouse.wheel(0, 520)
        page.wait_for_timeout(700)
        end = begin("closing")
        hold(end)
        caption("")
        page.wait_for_timeout(400)
        video = page.video
        ctx.close()
        raw = Path(video.path())
        browser.close()
    return raw, [(n, t-record_start) for n, t in marks]


def mux(raw, marks):
    cmd = [FFMPEG, "-y", "-v", "error", "-i", str(raw)]
    graph = []
    for i, (name, at) in enumerate(marks, start=1):
        cmd += ["-i", str(WORK / f"{name}.mp3")]
        ms = int(at * 1000)
        graph.append(f"[{i}:a]adelay={ms}|{ms}[a{i}]")
    inputs = "".join(f"[a{i}]" for i in range(1, len(marks)+1))
    graph.append(f"{inputs}amix=inputs={len(marks)}:normalize=0[aout]")
    cmd += ["-filter_complex", ";".join(graph), "-map", "0:v", "-map", "[aout]",
            "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "23", "-preset", "medium",
            "-r", "25", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", str(OUT)]
    subprocess.run(cmd, check=True)


def main():
    if WORK.exists():
        shutil.rmtree(WORK)
    WORK.mkdir(parents=True)
    durations = asyncio.run(make_voice())
    print("장면별 해설 길이:", {k: round(v, 1) for k, v in durations.items()})
    raw, marks = record(durations)
    mux(raw, marks)
    print(f"영상 완성: {OUT} ({OUT.stat().st_size/1e6:.1f} MB)")


if __name__ == "__main__":
    main()
