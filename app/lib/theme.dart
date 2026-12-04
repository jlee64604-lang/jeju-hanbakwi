import 'package:flutter/material.dart';

/// 디자인 토큰(docs/design.md). 이 값 몇 개만 바꾸면 브랜드 색이 통째로 바뀝니다.
class AppColors {
  static const primary = Color(0xFFF26B1D); // 감귤 오렌지: 주요 버튼, 선택된 칩
  static const primaryDark = Color(0xFFD4560F); // 눌림
  static const secondary = Color(0xFF0F766E); // 바다 틸: 태그, 링크
  static const ink = Color(0xFF1F2430); // 본문 글자
  static const muted = Color(0xFF6B7280); // 보조 글자
  static const line = Color(0xFFE7E2DA); // 테두리
  static const sand = Color(0xFFFAF7F2); // 페이지 바탕
  static const surface = Color(0xFFFFFFFF); // 카드 바탕
}

class AppRadius {
  static const double card = 16;
  static const double pill = 999;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    outline: AppColors.line,
  );
  const pill = StadiumBorder();
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.sand,
    // 글꼴은 앱에 함께 넣은 Pretendard 를 씁니다. (pubspec.yaml 의 fonts)
    fontFamily: 'Pretendard',
    // textTheme 은 따로 주지 않습니다. (기본 글자색은 위 colorScheme 의 onSurface 에서 옵니다)
    // Typography.xxx 를 넣으면 그 안의 Roboto 글꼴이 fontFamily 를 덮어써 한글 너비가 틀어집니다.
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.sand,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(pill),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.pressed) ? AppColors.primaryDark : AppColors.primary,
        ),
        foregroundColor: const WidgetStatePropertyAll(Colors.white),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(pill),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.line)),
        foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(side: BorderSide(color: AppColors.line)),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      // 칩 글자 스타일에는 글꼴과 크기를 꼭 함께 적습니다.
      // 색만 적으면 칩이 기본 글꼴로 너비를 재서, 웹 실행에서 한글이 잘려 보입니다.
      labelStyle: const TextStyle(fontFamily: 'Pretendard', fontSize: 14, color: AppColors.ink),
      secondaryLabelStyle: const TextStyle(fontFamily: 'Pretendard', fontSize: 14, color: Colors.white),
      checkmarkColor: Colors.white,
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primary.withValues(alpha: 0.15),
    ),
  );
}

/// TAMRA JEJU 화면의 색(웹 web/public/tamra/index.html 의 :root 토큰과 같은 값).
/// 밤바다 남색 바탕에 술빛 금색 · 감귤 주황. TAMRA 화면만 [buildTamraTheme] 으로 감싸 씁니다.
class TamraColors {
  static const bg = Color(0xFF0D1219); // 밤바다 남색
  static const bg2 = Color(0xFF111823);
  static const surface = Color(0xFF151D29);
  static const surface2 = Color(0xFF1A2432);
  static const line = Color(0xFF273345);
  static const ink = Color(0xFFEEF1F5);
  static const muted = Color(0xFF9BA7B8);
  static const gold = Color(0xFFE6B762); // 술빛 금색 · 코어(Core)
  static const orange = Color(0xFFE57A43); // 감귤 주황
  static const light = Color(0xFF6FD3B8); // 라이트(Light) · 내 여정 리스트
  static const rain = Color(0xFF6EA8FF); // 날씨: 비
  static const wind = Color(0xFF8FD8E6); // 날씨: 바람
  static const clear = Color(0xFFFFD257); // 날씨: 맑음
  static const wrong = Color(0xFFF08C86);
  static const right = Color(0xFFF0A04B);
  static const paper = Color(0xFFFFFAF0); // 기사님 · 직원에게 보여 줄 카드(밝아야 잘 읽힘)
  static const onGold = Color(0xFF1A130B); // 금색 바탕 위 글자
  static const grad = LinearGradient(colors: [Color(0xFFECBB62), Color(0xFFE2763F)]);

  /// 술 종류 색(웹의 --k-* 와 같은 값): 전통주 금 · 소주 하늘 · 맥주 호박 · 과실주 감귤 · 와인 포도
  static const kindTraditional = Color(0xFFE6B762);
  static const kindSoju = Color(0xFF8FD8E6);
  static const kindBeer = Color(0xFFF0A04B);
  static const kindFruit = Color(0xFFE57A43);
  static const kindWine = Color(0xFFC77DAB);

  static Color kind(String kind) => switch (kind) {
    'soju' => kindSoju,
    'beer' => kindBeer,
    'fruit' => kindFruit,
    'wine' => kindWine,
    _ => kindTraditional,
  };
}

class TamraRadius {
  static const double card = 20;
  static const double small = 14;
}

ThemeData buildTamraTheme() {
  final base = buildTheme();
  final scheme = ColorScheme.fromSeed(seedColor: TamraColors.gold, brightness: Brightness.dark).copyWith(
    primary: TamraColors.gold,
    onPrimary: TamraColors.onGold,
    secondary: TamraColors.light,
    surface: TamraColors.surface,
    onSurface: TamraColors.ink,
    outline: TamraColors.line,
    error: TamraColors.wrong,
  );
  return base.copyWith(
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: TamraColors.bg,
    // 밝은 앱 테마의 글자색(현무암 차콜)을 그대로 두면 색을 따로 주지 않은 글자가 어두운 바탕에 묻힙니다.
    textTheme: base.textTheme.apply(bodyColor: TamraColors.ink, displayColor: TamraColors.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: TamraColors.bg,
      foregroundColor: TamraColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: TamraColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TamraRadius.card),
        side: const BorderSide(color: TamraColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(TamraRadius.small))),
        backgroundColor: const WidgetStatePropertyAll(TamraColors.gold),
        foregroundColor: const WidgetStatePropertyAll(TamraColors.onGold),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Pretendard', fontWeight: FontWeight.w700, fontSize: 15)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18, vertical: 14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(TamraRadius.small))),
        side: const WidgetStatePropertyAll(BorderSide(color: TamraColors.line)),
        backgroundColor: const WidgetStatePropertyAll(TamraColors.surface),
        foregroundColor: const WidgetStatePropertyAll(TamraColors.ink),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Pretendard', fontWeight: FontWeight.w700, fontSize: 14)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(foregroundColor: const WidgetStatePropertyAll(TamraColors.gold)),
    ),
    // 앱 기본 입력칸(흰 바탕 알약)을 그대로 두면 밝은 TAMRA 글자가 흰 바탕에 묻혀 안 보입니다.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TamraColors.surface,
      hintStyle: const TextStyle(color: TamraColors.muted),
      counterStyle: const TextStyle(color: TamraColors.muted, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TamraRadius.small),
        borderSide: const BorderSide(color: TamraColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TamraRadius.small),
        borderSide: const BorderSide(color: TamraColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TamraRadius.small),
        borderSide: const BorderSide(color: TamraColors.gold, width: 2),
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: TamraColors.gold, selectionHandleColor: TamraColors.gold),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(side: BorderSide(color: TamraColors.line)),
      backgroundColor: TamraColors.surface,
      selectedColor: TamraColors.gold,
      labelStyle: const TextStyle(fontFamily: 'Pretendard', fontSize: 13, fontWeight: FontWeight.w700, color: TamraColors.ink),
      secondaryLabelStyle: const TextStyle(fontFamily: 'Pretendard', fontSize: 13, fontWeight: FontWeight.w700, color: TamraColors.onGold),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: TamraColors.gold,
      unselectedLabelColor: Color(0xFFC9D1DC),
      indicatorColor: TamraColors.gold,
      dividerColor: TamraColors.line,
      tabAlignment: TabAlignment.start,
      labelStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 15, fontWeight: FontWeight.w700),
      unselectedLabelStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 15, fontWeight: FontWeight.w400),
    ),
    dividerColor: TamraColors.line,
    dialogTheme: const DialogThemeData(backgroundColor: TamraColors.surface),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: TamraColors.surface),
  );
}
