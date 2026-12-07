// 서비스 이름과 문구를 한 곳에 모았습니다. 브랜드를 바꾸려면 여기만 고치세요.
export const BRAND = {
  name: "제주 한 바퀴",
  tagline: "AI와 함께 짜는 나만의 제주 여행",
  description:
    "날씨와 취향에 맞는 제주 관광지를 찾고, AI가 일자별 여행 일정을 짜 드려요.",
  greeting: "어디로 한 바퀴 돌까요?",
  heroSub: "오늘 날씨에 맞는 제주를 골라 드려요.",
};

// 기업 주제 화면 맨 위에 늘 보이는 표시. 서버(brief.notice)가 같은 글을 주지만, 서버를 못 불러와도 보여야 해서 여기에도 둡니다.
export const LEARNING_NOTICE = "학습용 결과물입니다. 공식 안내가 아닙니다.";

/** 바닥글 개인정보 안내. 서버가 실제로 저장하는 것과 같아야 합니다(docs/api.md "AI 공통 규칙"). */
export const PRIVACY_NOTICE =
  "개인정보: 로그인은 구글 계정으로 하며, AI 기능은 로그인이 필요해요. 서버에는 하루 AI 이용 횟수(사용자 id · 날짜 · 횟수)와 1분 제한용 기록(되돌릴 수 없게 바꾼 값, 10분 뒤 삭제)만 남고, 사진 · 질문 글 · 개인 API 키는 저장하지 않아요.";

/** 바닥글의 방침 링크 문구 */
export const PRIVACY_LINK_TEXT = "개인정보 처리방침";

// 상단 메뉴·하단 탭에서 함께 쓰는 메뉴 목록
export const NAV_ITEMS = [
  { href: "/", label: "홈", icon: "home" },
  { href: "/explore", label: "탐색", icon: "compass" },
  { href: "/planner", label: "AI 플래너", icon: "sparkles" },
  { href: "/topics", label: "기업 주제", icon: "building" },
  { href: "/my", label: "내 여행", icon: "heart" },
] as const;

// 관리자(/me 의 is_admin)에게만 메뉴 끝에 더해 보이는 항목. 숨기는 것은 편의일 뿐, 막는 일은 서버가 합니다.
export const ADMIN_NAV_ITEM = { href: "/tamra/admin", label: "관리자", icon: "shield" } as const; // 관리자 화면은 TAMRA 주소로 통일

export const TAMRA_SETTINGS = { title: "TAMRA 설정", path: "/tamra/settings" } as const; // TAMRA 에서 AI 키를 넣는 설정 화면

export const TAMRA_ADMIN = { name: "TAMRA JEJU", title: "TAMRA 관리자", path: "/tamra/admin" } as const;
