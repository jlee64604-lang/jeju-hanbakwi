import type { Metadata } from "next";
import AdminScreen from "@/components/admin/AdminScreen";
import { TAMRA_ADMIN } from "@/lib/brand";

export const metadata: Metadata = {
  title: { absolute: TAMRA_ADMIN.title },
  description: "TAMRA JEJU 운영자를 위한 통합 관리 화면입니다.",
  robots: { index: false },
};

export default AdminScreen;
