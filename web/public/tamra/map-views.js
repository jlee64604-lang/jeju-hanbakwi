// TAMRA 3D 지도의 "시점 바꾸기" 단추 묶음 + 명소 이름표 — 웹 지도 팝업(index.html)과 앱 지도(map-embed.html)가 함께 씁니다.
// 카메라 · 색 값은 map.js(TamraMapCalc)에 있고, 여기서는 단추를 그리고 지도를 움직이기만 합니다.
(function (root) {
  const ICONS = { tilt: "🛩️", low: "🌄", halla: "⛰️", sunrise: "🌅", orbit: "🔄" };

  /** MapLibre 컨트롤. labels = { group, tilt, low, halla, sunrise, orbit } (단추 설명 글), lang = 명소 이름 언어. */
  function TamraViewControl(labels, lang = "ko") {
    const M = root.TamraMapCalc;
    let map, box, raf = 0, last = 0;
    let current = "";   // 지금 고른 시점("" = 사용자가 직접 움직임)
    let normal = null;  // 노을 · 일출을 켜기 전의 하늘 · 땅 그림자(끌 때 되돌리려고)
    let marks = [];     // 명소 이름표
    // 움직임을 줄이라는 기기 설정이면 돌기 단추를 빼고, 시점도 바로 바꿉니다.
    const still = root.matchMedia && root.matchMedia("(prefers-reduced-motion: reduce)").matches;

    function button(id) {
      const b = document.createElement("button");
      b.type = "button"; b.dataset.view = id; b.textContent = ICONS[id];
      b.title = labels[id]; b.setAttribute("aria-label", labels[id]); b.setAttribute("aria-pressed", "false");
      return b;
    }
    function mark(id) {
      current = id;
      box.querySelectorAll("[data-view]").forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.view === id)));
    }

    // 분위기(노을 · 일출): 낮게 보기 · 일출에서만 켭니다. 평소 값을 기억해 두었다가 다른 시점으로 가면 되돌립니다.
    function mood(id) {
      const next = M.MOODS[id];
      const hills = map.getLayer("hills") ? Object.keys(M.SUNSET.hills) : [];
      if (next) {
        if (!normal) normal = { sky: map.getSky ? map.getSky() : undefined, hills: Object.fromEntries(hills.map((k) => [k, map.getPaintProperty("hills", k)])) };
        if (map.setSky) map.setSky(next.sky);
        hills.forEach((k) => map.setPaintProperty("hills", k, next.hills[k]));
      } else if (normal) {
        if (map.setSky) map.setSky(normal.sky);
        hills.forEach((k) => map.setPaintProperty("hills", k, normal.hills[k]));
        normal = null;
      }
    }

    // 높이 강조: 한라산 바라보기에서만 땅 높이를 키우고, 다른 시점으로 가면 평소로(분위기처럼 시점을 따라감).
    function height(id) {
      const terrain = map.getTerrain && map.getTerrain();
      const want = M.heightFor(id);
      if (terrain && terrain.exaggeration !== want) map.setTerrain({ ...terrain, exaggeration: want });
    }

    // 명소 이름표: 누르지 않는 작은 표지. 장소 핀보다 아래에 깔리게 CSS 로 흐리게 둡니다.
    function addLandmarks() {
      marks = M.LANDMARKS.map((lm) => {
        const el = document.createElement("div");
        el.className = "map-landmark"; el.setAttribute("aria-hidden", "true");
        el.textContent = `${lm.icon} ${M.landmarkName(lm, lang)}`;
        return new root.maplibregl.Marker({ element: el, anchor: "bottom" }).setLngLat(lm.at).addTo(map);
      });
    }

    function stopOrbit() {
      if (!raf) return;
      cancelAnimationFrame(raf); raf = 0;
    }
    function startOrbit() {
      // 너무 납작하면 도는 맛이 없어서 비스듬히 세운 뒤 돕니다.
      if (map.getPitch() < 45) map.easeTo({ pitch: 60, duration: 600 });
      last = performance.now();
      const step = (now) => {
        map.setBearing(M.orbitBearing(map.getBearing(), now - last)); last = now;
        raf = requestAnimationFrame(step);
      };
      raf = requestAnimationFrame(step);
    }
    function fly(cam) { if (still) map.jumpTo(cam); else map.easeTo({ ...cam, duration: 1600 }); }

    function go(clicked) {
      const id = M.pickView(current, clicked);   // 같은 단추 한 번 더 = 처음 시점
      stopOrbit();
      mood(id); height(id);
      if (id === "home") { fly(M.HOME); mark(""); return; }
      if (id === "orbit") { startOrbit(); mark("orbit"); return; }
      const cam = M.viewCamera(id, { zoom: map.getZoom(), bearing: map.getBearing() });
      if (!cam) return;
      fly(cam); mark(id);
    }
    // 사용자가 지도를 직접 만지면 돌기를 멈추고, 고른 시점 표시도 지웁니다(분위기는 그대로 — 둘러보는 중일 수 있어서).
    function touched() { stopOrbit(); mark(""); }

    this.onAdd = function (m) {
      map = m;
      box = document.createElement("div");
      box.className = "maplibregl-ctrl maplibregl-ctrl-group map-views";
      box.setAttribute("role", "group"); box.setAttribute("aria-label", labels.group || "");
      M.VIEWS.forEach((id) => box.append(button(id)));
      if (!still) box.append(button("orbit"));
      box.addEventListener("click", (e) => {
        const b = e.target.closest("button"); if (!b) return;
        e.stopPropagation();
        go(b.dataset.view);
      });
      ["mousedown", "touchstart", "wheel"].forEach((ev) => map.on(ev, touched));
      addLandmarks();
      return box;
    };
    this.onRemove = function () {
      stopOrbit();
      ["mousedown", "touchstart", "wheel"].forEach((ev) => map.off(ev, touched));
      marks.forEach((mk) => mk.remove()); marks = [];
      box.remove(); map = null;
    };
  }

  root.TamraViewControl = TamraViewControl;
})(window);
