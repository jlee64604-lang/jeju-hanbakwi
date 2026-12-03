// TAMRA 미니게임 세 개가 함께 쓰는 연결 파일.
// 게임은 TAMRA 페이지와 같은 주소(origin)에 있어서 브라우저 저장소(localStorage)를 함께 씁니다.
// 그래서 게임에서 찍은 스탬프가 TAMRA "주신 패스포트"에 그대로 보입니다.
(function (root) {
  "use strict";

  const STAMP_KEY = "tamra-stamps"; // TAMRA 페이지와 같은 키 · 같은 모양 { 코스 id: [양조장, 식당, 핫플] }
  const LANG_KEY = "tamra-lang";
  const SLOTS = 3;

  const TEXT = {
    ko: { back: "← TAMRA 로 돌아가기", notice: "학습용 미니게임입니다. 게임 속 장소 · 가게 · 혜택은 예시예요.", stamped: "TAMRA 주신 패스포트에 스탬프를 찍었어요!", full: "이 코스의 패스포트 스탬프는 이미 모두 찍혀 있어요." },
    "zh-TW": { back: "← 返回 TAMRA", notice: "學習用小遊戲。遊戲中的地點、店家與優惠皆為示例。", stamped: "已在 TAMRA 酒神護照蓋上印章！", full: "這條路線的護照印章已全部蓋滿。" },
    en: { back: "← Back to TAMRA", notice: "A learning mini-game. Places, shops and perks in the game are examples.", stamped: "Stamped in your TAMRA Spirit Passport!", full: "All passport stamps for this course are already collected." },
  };

  /** 스탬프 표에 그 코스의 빈 칸 하나를 채운 새 표와 채운 칸 번호. 다 찼으면 index -1(표는 그대로). */
  function addStamp(stamps, courseId) {
    const now = stamps && typeof stamps === "object" && !Array.isArray(stamps) ? stamps : {};
    const row = Array.from({ length: SLOTS }, (_, i) => Boolean((now[courseId] || [])[i]));
    const index = row.indexOf(false);
    if (index === -1) return { stamps: now, index };
    row[index] = true;
    return { stamps: { ...now, [courseId]: row }, index };
  }

  function lang() {
    try {
      const saved = JSON.parse(localStorage.getItem(LANG_KEY));
      return TEXT[saved] ? saved : "ko";
    } catch {
      return "ko";
    }
  }

  function text(key) {
    return TEXT[lang()][key];
  }

  /** 게임에서 스탬프를 얻었을 때. 저장소를 못 써도(시크릿 창 등) 게임은 멈추지 않게 조용히 넘깁니다. */
  function stampCourse(courseId) {
    try {
      const result = addStamp(JSON.parse(localStorage.getItem(STAMP_KEY) || "{}"), courseId);
      if (result.index !== -1) localStorage.setItem(STAMP_KEY, JSON.stringify(result.stamps));
      return result.index;
    } catch {
      return -1;
    }
  }

  /** 게임 맨 위에 "TAMRA 로 돌아가기" 단추와 학습용 안내 한 줄을 붙입니다. 색은 TAMRA 페이지와 같은 값. */
  function mountBar() {
    const bar = document.createElement("div");
    bar.setAttribute("role", "note");
    bar.style.cssText =
      "display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:6px 12px;" +
      "padding:7px 16px;background:#1d1a14;color:#f1d8a8;font-size:12.5px;border-bottom:1px solid #273345;position:relative;z-index:40";
    const back = document.createElement("a");
    back.href = "../index.html#tour";
    back.textContent = text("back");
    back.style.cssText = "color:#e6b762;font-weight:700;text-decoration:none";
    const note = document.createElement("span");
    note.textContent = text("notice");
    bar.append(back, note);
    document.body.prepend(bar);
  }

  root.TamraLink = { STAMP_KEY, addStamp, stampCourse, mountBar, text };
})(typeof globalThis !== "undefined" ? globalThis : window);
