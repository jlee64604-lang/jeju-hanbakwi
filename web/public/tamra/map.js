// TAMRA 3D 지도(팝업)가 쓰는 순수 계산 — 화면 · 지도 도구 없이 테스트할 수 있습니다. (그리는 일은 index.html)
(function (root) {
  const KINDS = ["brewery", "museum", "food", "myth", "history", "citrus"];

  // 점 색: 탐라 화면의 술빛 · 감귤 · 밤바다 색에서 가져왔습니다.
  const COLORS = {
    brewery: "#e6b762", museum: "#f0a04b", food: "#e57a43",
    myth: "#c77dab", history: "#8fd8e6", citrus: "#6fd3b8",
  };

  // 핀 안의 그림. 귀엽고 한눈에 구분되도록 종류마다 하나씩.
  const EMOJI = { brewery: "🍶", museum: "🏛️", food: "🍜", myth: "🌙", history: "🏯", citrus: "🍊" };

  /** 목록에 실제로 있는 종류만, KINDS 의 순서대로. */
  function kindsPresent(places) {
    const have = new Set(places.map((p) => p.kind));
    return KINDS.filter((k) => have.has(k));
  }

  /** kind 가 빈 값이면 전체. */
  function filterByKind(places, kind) {
    return kind ? places.filter((p) => p.kind === kind) : places;
  }

  /** 다녀온 곳 개수. 목록에 없는 id 는 세지 않습니다. */
  function visitedCount(places, visited) {
    return places.filter((p) => visited.has(p.id)).length;
  }

  /** 표시했으면 지우고 아니면 더한 새 집합. 원래 집합은 바꾸지 않습니다. */
  function toggled(visited, id) {
    const next = new Set(visited);
    if (next.has(id)) next.delete(id); else next.add(id);
    return next;
  }

  /** 모든 점이 보이는 범위 [[서, 남], [동, 북]]. 점이 없으면 null. */
  function boundsOf(places) {
    if (!places.length) return null;
    const lngs = places.map((p) => p.location.lng), lats = places.map((p) => p.location.lat);
    return [[Math.min(...lngs), Math.min(...lats)], [Math.max(...lngs), Math.max(...lats)]];
  }

  /**
   * 지도 모양: 어두운 바탕 + 땅의 높낮이(3D) + 그림자. 키가 필요 없는 무료 자료만 씁니다.
   * 어두운 남색으로 눌러 둔 바탕이라 탐라 화면과 어울리고, 금빛 점이 도드라집니다.
   */
  function mapStyle() {
    const dem = () => ({
      type: "raster-dem", encoding: "terrarium", tileSize: 256, maxzoom: 13,
      tiles: ["https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"],
      attribution: '높이 <a href="https://registry.opendata.aws/terrain-tiles/">AWS Terrain Tiles</a>',
    });
    return {
      version: 8,
      sources: {
        base: {
          type: "raster", tileSize: 256, maxzoom: 19,
          tiles: ["https://tile.openstreetmap.org/{z}/{x}/{y}.png"],
          attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
        },
        dem: dem(),
        shade: dem(), // 그림자용으로 한 번 더(하나를 같이 쓰면 그림이 거칠어짐)
      },
      layers: [
        // 밝은 바탕 그림을 어둡고 푸르게 눌러 탐라 화면의 밤바다 색에 맞춥니다(키가 필요한 어두운 지도 대신).
        { id: "base", type: "raster", source: "base", paint: { "raster-brightness-max": 0.4, "raster-contrast": 0.25, "raster-saturation": -0.3 } },
        { id: "hills", type: "hillshade", source: "shade", paint: { "hillshade-exaggeration": 0.5, "hillshade-shadow-color": "#05080d", "hillshade-highlight-color": "#3a4a63", "hillshade-accent-color": "#0d1219" } },
      ],
      terrain: { source: "dem", exaggeration: HEIGHT.normal },
    };
  }

  // 탐라 밤바다 팔레트
  const PAL = { land: "#2a3b54", water: "#0a111c", wood: "#28493f", park: "#2a4352", town: "#33455f", river: "#16283f", road: "#34476a", roadEdge: "#162133", text: "#cfd6e2", halo: "#0d1219", sea: "#7a95c4", coast: "#4f7098" };
  // 너무 번잡하거나 어두운 바탕에 어울리지 않는 층은 뺍니다(건물 · 철도 · 공항 · 경계 · 도로 이름 · 얼음).
  const DROP = /^(building|railway|aeroway|road_|tunnel_|boundary|highway-shield|highway-name|road_shield|airport|landcover_ice|landcover_glacier|waterway_line_label|water_name_line_label|highway_path|highway_motorway_bridge)/;

  /**
   * 무료 벡터 지도(OpenFreeMap positron)를 탐라 색으로 다시 칠하고, 땅 높이(3D) · 그림자 · 해안선 빛 · 밤하늘을 더합니다.
   * 받은 스타일은 바꾸지 않고 새 객체를 돌려줍니다. 알 수 없는 층은 그대로 둡니다.
   */
  function themeStyle(base) {
    const dem = () => ({
      type: "raster-dem", encoding: "terrarium", tileSize: 256, maxzoom: 13,
      tiles: ["https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"],
      attribution: '높이 <a href="https://registry.opendata.aws/terrain-tiles/">AWS Terrain Tiles</a>',
    });
    const paintFor = (id, type) => {
      if (id === "background") return { "background-color": PAL.land };
      if (id === "park") return { "fill-color": PAL.park };
      if (id === "landcover_wood") return { "fill-color": PAL.wood };
      if (id === "landuse_residential") return { "fill-color": PAL.town };
      if (id === "water") return { "fill-color": PAL.water };
      if (id === "waterway") return { "line-color": PAL.river };
      if (id.startsWith("highway_")) return { "line-color": id.includes("casing") ? PAL.roadEdge : PAL.road };
      if (type === "symbol") return { "text-color": id.startsWith("water_name") ? PAL.sea : PAL.text, "text-halo-color": PAL.halo, "text-halo-width": 1.4, "text-halo-blur": 0.5 };
      return null;
    };
    const layers = [];
    for (const layer of base.layers) {
      if (DROP.test(layer.id)) continue;
      const paint = paintFor(layer.id, layer.type);
      const next = paint ? { ...layer, paint: { ...layer.paint, ...paint } } : layer;
      // 지명은 한글 이름을 먼저 씁니다(없으면 기본 이름).
      if (next.type === "symbol" && next.layout && next.layout["text-field"]) {
        next.layout = { ...next.layout, "text-field": ["coalesce", ["get", "name:ko"], ["get", "name"]] };
      }
      layers.push(next);
      if (layer.id === "water") layers.push({ id: "coast", type: "line", source: "openmaptiles", "source-layer": "water", paint: { "line-color": PAL.coast, "line-width": 1.6, "line-opacity": 0.75, "line-blur": 1.6 } });
    }
    // 그림자는 숲 · 주거지 위, 길 아래에 둡니다.
    const at = layers.findIndex((l) => l.id === "waterway");
    layers.splice(at < 0 ? layers.length : at, 0, { id: "hills", type: "hillshade", source: "shade", paint: { "hillshade-exaggeration": 0.4, "hillshade-shadow-color": "#0a1018", "hillshade-highlight-color": "#6b86ad", "hillshade-accent-color": "#0d1219" } });
    return {
      ...base,
      sources: { ...base.sources, dem: dem(), shade: dem() },
      layers,
      terrain: { source: "dem", exaggeration: HEIGHT.normal },
      sky: { "sky-color": "#0d1219", "horizon-color": "#22324a", "fog-color": "#0d1219", "sky-horizon-blend": 0.6, "horizon-fog-blend": 0.6, "fog-ground-blend": 0.25 },
    };
  }

  // ───────── 시점 바꾸기 — 나침반(북쪽 · 위에서)만 있으면 3D 땅 모양이 납작해 보여서, 높낮이가 살아나는 시점을 단추로 고릅니다.
  const VIEWS = ["tilt", "low", "halla", "sunrise"];
  const HALLA = [126.5292, 33.3617]; // 한라산 꼭대기(백록담)
  // 처음 시점: 섬 전체를 비스듬히. 지도를 만들 때와 "같은 단추를 한 번 더" 눌렀을 때 함께 씁니다.
  const HOME = { center: [126.55, 33.38], zoom: 9.2, pitch: 60, bearing: -15 };

  const SEONGSAN = [126.9425, 33.4581]; // 성산일출봉
  // 일출 시점의 카메라 자리: 성산일출봉 남서쪽에서 북동쪽(성산 · 우도 · 아침 바다)을 바라봅니다.
  const SUNRISE_AT = [126.925, 33.475];

  // 땅 높이를 몇 배로 그릴지. 평소엔 자연스럽게, 한라산 바라보기에서는 산이 확 솟게(높이 강조).
  const HEIGHT = { normal: 1.6, high: 3 };

  /** 시점마다 땅 높이 배수. 한라산 바라보기만 높이 강조, 나머지(처음 시점 포함)는 평소. */
  function heightFor(view) {
    return view === "halla" ? HEIGHT.high : HEIGHT.normal;
  }

  // 시점마다 하늘 · 땅 그림자 분위기. 없는 시점은 평소(밤바다) 그대로.
  // 낮게 보기의 노을: 서쪽 하늘에서 해가 지는 색. 하늘 · 안개 색과 땅 그림자의 빛(방향 · 색)을 바꿉니다.
  const SUNSET = {
    sky: { "sky-color": "#2b1d3f", "horizon-color": "#f08a4b", "fog-color": "#b8584a", "sky-horizon-blend": 0.75, "horizon-fog-blend": 0.55, "fog-ground-blend": 0.35 },
    hills: { "hillshade-illumination-direction": 270, "hillshade-highlight-color": "#f2a65a", "hillshade-shadow-color": "#1c0f22", "hillshade-exaggeration": 0.7 },
  };
  // 일출: 동쪽 바다 위로 해가 뜨는 새벽빛(분홍 · 복숭아색). 빛은 동쪽(90°)에서.
  const SUNRISE = {
    sky: { "sky-color": "#27365e", "horizon-color": "#ffc58a", "fog-color": "#e3a3a8", "sky-horizon-blend": 0.7, "horizon-fog-blend": 0.5, "fog-ground-blend": 0.3 },
    hills: { "hillshade-illumination-direction": 90, "hillshade-highlight-color": "#ffd6a0", "hillshade-shadow-color": "#18223a", "hillshade-exaggeration": 0.7 },
  };
  const MOODS = { low: SUNSET, sunrise: SUNRISE };

  // 명소 표지: 지도가 밋밋하지 않게, 시점을 바꿨을 때 "무엇이 보이는지" 알려 주는 이름표. 어지럽지 않게 5곳만.
  const LANDMARKS = [
    { id: "seongsan", icon: "🌅", at: SEONGSAN, name: { ko: "성산일출봉", "zh-TW": "城山日出峰", en: "Seongsan Ilchulbong" } },
    { id: "udo", icon: "🏝️", at: [126.951, 33.503], name: { ko: "우도", "zh-TW": "牛島", en: "Udo Island" } },
    { id: "halla", icon: "⛰️", at: HALLA, name: { ko: "한라산", "zh-TW": "漢拏山", en: "Hallasan" } },
    { id: "sanbang", icon: "🪨", at: [126.3115, 33.2366], name: { ko: "산방산", "zh-TW": "山房山", en: "Sanbangsan" } },
    { id: "biyang", icon: "🏝️", at: [126.2272, 33.4067], name: { ko: "비양도", "zh-TW": "飛揚島", en: "Biyangdo Island" } },
  ];

  /** 명소 이름(화면 언어). 없는 언어면 한국어. */
  function landmarkName(mark, lang) {
    return mark.name[lang] || mark.name.ko;
  }

  /** 시점 이름 → 카메라 값. cur 는 지금 카메라 { zoom, bearing }. 모르는 이름이면 null. */
  function viewCamera(id, cur) {
    switch (id) {
      case "tilt": return { pitch: 60, bearing: -15 };                                        // 기본 3D: 비스듬히
      // 지평선 가까이: 오름 · 산이 솟아 보임. 확대는 "적어도 10"까지만 — 누를 때마다 더 다가가지 않게.
      case "low": return { pitch: 78, bearing: cur.bearing, zoom: Math.min(13, Math.max(10, cur.zoom)) };
      case "halla": return { center: HALLA, zoom: 10.6, pitch: 72, bearing: 0 };             // 남쪽에서 한라산을 올려다봄
      case "sunrise": return { center: SUNRISE_AT, zoom: 11.8, pitch: 74, bearing: 50 };       // 성산 · 우도 너머 동쪽 바다의 일출
      default: return null;
    }
  }

  /** 단추를 눌렀을 때 갈 시점. 지금 시점과 같은 단추를 한 번 더 누르면 처음 시점("home")으로. */
  function pickView(current, clicked) {
    return clicked === current ? "home" : clicked;
  }

  /** 한 바퀴 돌기: ms 동안 degPerSec 만큼 돈 방향(-180 ~ 180). */
  function orbitBearing(bearing, ms, degPerSec = 6) {
    const b = (bearing + (ms / 1000) * degPerSec) % 360;
    return ((b + 540) % 360) - 180;
  }

  root.TamraMapCalc = { KINDS, COLORS, EMOJI, themeStyle, kindsPresent, filterByKind, visitedCount, toggled, boundsOf, mapStyle, VIEWS, HALLA, HOME, SUNSET, SUNRISE, MOODS, HEIGHT, heightFor, LANDMARKS, landmarkName, viewCamera, pickView, orbitBearing };
})(typeof globalThis !== "undefined" ? globalThis : window);
