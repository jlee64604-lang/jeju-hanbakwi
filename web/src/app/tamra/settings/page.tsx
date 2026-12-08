import type { Metadata } from "next";
import SettingsPage from "../../settings/page";
import { TAMRA_SETTINGS } from "@/lib/brand";

// TAMRA 화면에서 무료 AI 횟수를 다 쓰면 오는 곳. 예전 /settings 와 같은 내용을 TAMRA 머리말 · 밤바다 색으로 보여 줍니다.
export const metadata: Metadata = {
  title: { absolute: TAMRA_SETTINGS.title },
  description: "TAMRA JEJU 에서 내 Gemini API 키를 넣고 AI 사용량을 확인합니다.",
  robots: { index: false },
  icons: { icon: [{ url: "/tamra/favicon.svg", type: "image/svg+xml", sizes: "any" }] },
};

export default SettingsPage;
