import type { NextConfig } from "next";

// 교재용으로 설정을 최소로 유지합니다.
const nextConfig: NextConfig = {
  // 개발 서버(npm run dev)를 안드로이드 에뮬레이터의 웹뷰(주소 10.0.2.2)에서도 열 수 있게 허용합니다.
  // 앱이 3D 지도 화면(/embed/map3d)을 웹뷰로 띄울 때 필요합니다. 배포한 웹에는 영향이 없습니다.
  allowedDevOrigins: ["10.0.2.2"],
  // TAMRA JEJU 시안(public/tamra/index.html, HTML 한 파일)을 /tamra 주소로 엽니다.
  // public 폴더는 폴더 주소만으로 index.html 을 열어 주지 않아서 이어 줍니다.
  rewrites: async () => [{ source: "/tamra", destination: "/tamra/index.html" }],
  // 관리자 화면은 TAMRA 주소(/tamra/admin)로 통일합니다. 예전 주소 /admin 으로 와도 그쪽으로 보냅니다(?tab= 은 그대로 이어짐).
  // permanent: false(307) — 브라우저가 오래 기억하지 않아, 나중에 되돌리기 쉽습니다.
  // 사이트 첫 주소 / 도 TAMRA 로 보냅니다(예전 "제주 한 바퀴" 홈은 파일만 남고 열리지 않음). 이 줄을 지우면 원래대로 돌아갑니다.
  redirects: async () => [
    { source: "/", destination: "/tamra", permanent: false },
    { source: "/admin", destination: "/tamra/admin", permanent: false },
  ],
  // Tailwind CSS v4 를 Turbopack 에서 처리하는 설정 (create-next-app 이 만들어 준 그대로)
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
