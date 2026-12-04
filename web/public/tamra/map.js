// TAMRA 3D 지도(팝업)가 쓰는 순수 계산 — 화면 · 지도 도구 없이 테스트할 수 있습니다. (그리는 일은 index.html)
(function (root) {
  const KINDS = ["brewery", "museum", "food", "myth", "history", "citrus"];

  // 점 색: 탐라 화면의 술빛 · 감귤 · 밤바다 색에서 가져왔습니다.
  const COLORS = {
    brewery: "#e6b762", museum: "#f0a04b", food: "#e57a43",
    myth: "#c77dab", history: "#8fd8e6", citrus: "#6fd3b8",
  };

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
      terrain: { source: "dem", exaggeration: 1.6 },
    };
  }

  root.TamraMapCalc = { KINDS, COLORS, kindsPresent, filterByKind, visitedCount, toggled, boundsOf, mapStyle };
})(typeof globalThis !== "undefined" ? globalThis : window);
