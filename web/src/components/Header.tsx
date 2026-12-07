"use client";

// 넓은 화면: 위쪽 메뉴 / 768px 미만: 아래쪽 탭 5개 (관리자면 "관리자"가 하나 더 붙어 6개)
import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  Building2,
  Compass,
  Heart,
  Home,
  Settings,
  Shield,
  Sparkles,
  type LucideIcon,
} from "lucide-react";
import { ADMIN_NAV_ITEM, BRAND, NAV_ITEMS, TAMRA_ADMIN, TAMRA_SETTINGS } from "@/lib/brand";
import { useAuth } from "./AuthProvider";

type NavItem = (typeof NAV_ITEMS)[number] | typeof ADMIN_NAV_ITEM;

const ICONS: Record<NavItem["icon"], LucideIcon> = {
  home: Home,
  compass: Compass,
  sparkles: Sparkles,
  building: Building2,
  heart: Heart,
  shield: Shield,
};

// 지금 주소가 메뉴의 href 에 해당하는지("/" 는 정확히 같을 때만)
function isActive(pathname: string, href: string) {
  return href === "/"
    ? pathname === "/"
    : pathname === href || pathname.startsWith(href + "/");
}

export function Header() {
  const pathname = usePathname();
  const { me } = useAuth();
  // TAMRA 전용 화면(관리자 · 설정)은 제주 한 바퀴 메뉴 · 하단 탭 없이 TAMRA 머리말만 보여 줍니다.
  const tamraPage = pathname === TAMRA_ADMIN.path ? { href: TAMRA_ADMIN.path, label: "관리자" } : pathname === TAMRA_SETTINGS.path ? { href: TAMRA_SETTINGS.path, label: "설정" } : null;
  if (tamraPage) {
    return (
      <header className="tamra-admin-header">
        <div className="mx-auto flex min-h-16 max-w-6xl items-center justify-between gap-4 px-4">
          <Link href={tamraPage.href} className="text-lg font-extrabold">{TAMRA_ADMIN.name} · {tamraPage.label}</Link>
          <a href="/tamra" className="text-sm underline">TAMRA 홈으로</a>
        </div>
      </header>
    );
  }
  // /me 가 관리자라고 알려 줄 때만 "관리자" 메뉴를 더합니다(로그인 전·확인 전에는 보이지 않음).
  const items: readonly NavItem[] = me?.is_admin
    ? [...NAV_ITEMS, ADMIN_NAV_ITEM]
    : NAV_ITEMS;

  return (
    <>
      <header className="sticky top-0 z-40 border-b border-line bg-surface/90 backdrop-blur">
        <div className="mx-auto flex h-14 max-w-6xl items-center justify-between px-4">
          <Link href="/" className="text-lg font-extrabold text-primary">
            {BRAND.name}
          </Link>
          <div className="flex items-center gap-1">
            {/* 넓은 화면에서만 보이는 상단 메뉴 */}
            <nav aria-label="주요 메뉴" className="hidden gap-1 md:flex">
              {items.map((item) => {
                const active = isActive(pathname, item.href);
                return (
                  <Link
                    key={item.href}
                    href={item.href}
                    aria-current={active ? "page" : undefined}
                    className={`rounded-pill px-4 py-2 text-sm font-semibold transition-colors ${
                      active
                        ? "bg-primary text-white"
                        : "text-ink hover:bg-sand"
                    }`}
                  >
                    {item.label}
                  </Link>
                );
              })}
            </nav>
            {/* 설정은 모든 폭에서 오른쪽 위 톱니바퀴로 엽니다(아래 탭의 칸 수를 늘리지 않으려고). */}
            <Link
              href="/settings"
              aria-label="설정"
              aria-current={
                isActive(pathname, "/settings") ? "page" : undefined
              }
              className={`inline-flex h-10 w-10 items-center justify-center rounded-pill transition-colors ${
                isActive(pathname, "/settings")
                  ? "bg-primary text-white"
                  : "text-ink hover:bg-sand"
              }`}
            >
              <Settings size={20} aria-hidden="true" />
            </Link>
          </div>
        </div>
      </header>

      {/* 좁은 화면에서만 보이는 하단 탭. Tailwind 는 글자 그대로 적힌 클래스만 만들므로 grid-cols-6 / grid-cols-5 를 통째로 고릅니다. */}
      <nav
        aria-label="하단 메뉴"
        className={`fixed inset-x-0 bottom-0 z-40 grid border-t border-line bg-surface md:hidden ${
          items.length === 6 ? "grid-cols-6" : "grid-cols-5"
        }`}
      >
        {items.map((item) => {
          const Icon = ICONS[item.icon];
          const active = isActive(pathname, item.href);
          return (
            <Link
              key={item.href}
              href={item.href}
              aria-current={active ? "page" : undefined}
              className={`flex flex-col items-center gap-0.5 whitespace-nowrap py-2 text-[11px] font-semibold ${
                active ? "text-primary" : "text-muted"
              }`}
            >
              <Icon size={22} aria-hidden="true" />
              {item.label}
            </Link>
          );
        })}
      </nav>
    </>
  );
}
