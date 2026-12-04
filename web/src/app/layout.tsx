import type { Metadata, Viewport } from "next";
import "./globals.css";
import { AuthProvider } from "@/components/AuthProvider";
import { Header } from "@/components/Header";
import { BRAND, PRIVACY_LINK_TEXT, PRIVACY_NOTICE } from "@/lib/brand";

export const metadata: Metadata = {
  title: { default: `${BRAND.name} - ${BRAND.tagline}`, template: `%s | ${BRAND.name}` },
  description: BRAND.description,
};

export const viewport: Viewport = { themeColor: "#F26B1D" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ko">
      <head>
        {/* Pretendard 글꼴. 불러오지 못하면 globals.css 의 시스템 글꼴로 대체됩니다. */}
        <link
          rel="stylesheet"
          href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/variable/pretendardvariable-dynamic-subset.min.css"
        />
      </head>
      <body className="min-h-screen antialiased">
        <AuthProvider>
          <Header />
          <main className="mx-auto w-full max-w-6xl px-4 pb-8 pt-6 md:pb-12">{children}</main>
          {/* 개인정보 안내. pb-24 는 좁은 화면의 하단 탭에 가리지 않게 하는 여백 */}
          <footer className="mx-auto w-full max-w-6xl px-4 pb-24 text-xs text-muted md:pb-8">
            <p>{PRIVACY_NOTICE}</p>
            <p className="mt-1">
              <a href="/privacy" className="underline">
                {PRIVACY_LINK_TEXT}
              </a>
            </p>
          </footer>
        </AuthProvider>
      </body>
    </html>
  );
}
