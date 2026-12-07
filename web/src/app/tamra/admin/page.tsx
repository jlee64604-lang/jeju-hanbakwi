import type { Metadata } from "next";
import AdminScreen from "@/components/admin/AdminScreen";
import { TAMRA_ADMIN } from "@/lib/brand";

export const metadata: Metadata = {
  title: { absolute: TAMRA_ADMIN.title },
  description: "TAMRA JEJU 운영자를 위한 통합 관리 화면입니다.",
  robots: { index: false },
  icons: { icon: [{ url: "/tamra/favicon.svg", type: "image/svg+xml", sizes: "any" }] }, // 예전 "제주 한 바퀴" 기본 아이콘 대신 TAMRA 로고. sizes="any" 로 기본 .ico 보다 먼저 고르게 함
};

export default AdminScreen;
