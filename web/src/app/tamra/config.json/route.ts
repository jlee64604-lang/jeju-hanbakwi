// /tamra/config.json — TAMRA 화면(public/tamra/index.html, HTML 한 파일)에 "부를 서버 주소"와 로그인 · 봇 확인 설정을 알려 줍니다.
// 왜: public 폴더의 HTML 에는 .env 값(NEXT_PUBLIC_*)이 들어가지 않아서, 웹 서버가 대신 알려 줍니다.
// 비밀 값은 없습니다(NEXT_PUBLIC_ 값은 원래 화면에 보이는 값 — Supabase anon 키 · Turnstile 사이트 키도 공개용).
import { resolveApiUrl } from "@/lib/apiUrl";

export function GET() {
  return Response.json(
    {
      apiUrl: resolveApiUrl(process.env.NEXT_PUBLIC_API_URL, null),
      supabaseUrl: process.env.NEXT_PUBLIC_SUPABASE_URL || "",
      supabaseAnonKey: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || "",
      turnstileSiteKey: process.env.NEXT_PUBLIC_TURNSTILE_SITE_KEY || "",
      // 개발 모드에서만 신탁 결과 아래에 조건 JSON · 원본 응답을 접어서 보여 줍니다.
      dev: process.env.NODE_ENV === "development",
    },
    { headers: { "Cache-Control": "no-store" } },
  );
}
