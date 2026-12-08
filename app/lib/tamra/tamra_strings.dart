// 탐라 화면 문구(세 언어). 웹 index.html 의 UI 표를 옮겨 둔 것으로, 키 이름도 그대로 씁니다.
// 언어마다 클래스를 나눈 이유: 키가 빠진 언어는 컴파일 단계에서 바로 잡히기 때문입니다.
import 'tamra_content.dart';

class OracleOption {
  const OracleOption(this.value, this.name, this.sub);

  final String value, name, sub;
}

class OracleStep {
  const OracleStep(this.title, this.options);

  final String title;
  final List<OracleOption> options;
}

/// 알레르기 안내는 직원이 읽으므로 언어와 상관없이 한국어.
const String ingStaffKo = '※ 알레르기 · 식이 제한이 있어요. 재료를 확인해 주세요.';

abstract class TamraStrings {
  const TamraStrings();

  static TamraStrings of(TamraLang lang) => switch (lang) {
    TamraLang.ko => const _Ko(),
    TamraLang.zhTw => const _ZhTw(),
    TamraLang.en => const _En(),
  };

  String get notice;
  String get navBrand;
  String get navOracle;
  String get navTour;
  String get navDecoder;
  String get navArchive;
  String get navPassport;
  String get heroBadge;
  String get heroTitle1;
  String get heroTitle2;
  String get ctaOracle;
  String get ctaTour;
  String get philoTitle;
  String get oracleTitle;
  String get oracleLead;
  String get oracleBtn;
  String get need;
  String get resultDeity;
  String get resultSpirit;
  String get paceDeep;
  String get paceBalance;
  String get seeCourse;
  String get retry;
  String get retryLoad;
  // 쪽 넘기기 번호 줄의 읽기 라벨(화면에는 숫자와 < > >> 만 보임)
  String get filterLabel; // 코스 · 날씨 필터를 접고 펴는 단추 이름
  String get prevPage;
  String get nextPage;
  String get lastPage;
  String pageLabel(int n);
  String get resultNote;
  String get tourTitle;
  String get tourLead;
  String get legendCore;
  String get legendLight;
  String get mythNarr;
  String get spiritTerroir;
  String get sweetness;
  String get acidity;
  String get body;
  String get lmBtn;
  String get itinTitle;

  /// 음주운전 금지 안내(술이 중심인 서비스라 일정 바로 위에 둡니다).
  String get noDrive;
  String get coreKind;
  String get lightKind;
  String get placesTitle; // 신탁 결과의 '이 코스의 장소' 상자 제목
  String get itin1;
  String get itin2;
  String get itin3;
  String get lmTitle;
  String get walk;
  String get photoSoon;
  String get taxiTitle;
  String get taxiBtn;
  String get mapBtn;
  String get taxiFor;
  String get meaningLabel;
  String get close;
  String get decTitle;
  String get decLead;
  Map<String, String> get scanText; // 메뉴판 찍기 문구(이름은 웹 index.html 의 scan* 와 같음)
  String scanSummary(int matched, int confirm, int unknown);
  String scanMaybe(String name);
  String get wrongTag;
  String get storyLabel;
  String get pairLabel;
  String get orderBtn;
  String get orderFor;
  String get passTitle;
  String get passLead;
  String get collected;
  String get stampDone;
  String get stampTodo;
  String get prize;
  String get reset;
  String get footerTag;
  String get footer1;
  String get footer2;
  String get archiveTitle;
  String get archiveLead;
  String get catAll;
  String get courseAll;
  String get loading;
  String get loadError;
  String get empty;
  String get photo;
  String get map;
  String get sourcePublic;
  String get sourceSample;
  String get weatherAll;
  String get weatherHint;
  String get guideNote;
  String get save;
  String get saved;
  String get more;
  String get pairWith;
  String get myBtn;
  String get myTitle;
  String get myLead;
  String get myEmpty;
  String get myMapsNote;
  String get myClear;
  String get myRemove;
  String get myTaxi;
  String get myOrder;
  String get myCourse;
  String get ingNote;
  String get souvenirBtn;
  String get souvenirTitle;
  String get souvenirLead;
  String get souvenirStamps;
  String get souvenirList;
  String get souvenirNone;
  String get coupon;
  String get souvenirSaveHint;
  List<(String, bool)> get heroLeadParts;
  List<(String, String)> get philo;
  List<OracleStep> get steps;
  String alsoTry(String spirit);
  String orderMeaning(String korean);
  List<String> get stampKinds;
  Map<String, String> get cats;
  Map<String, String> get kinds; // 술 종류: traditional · soju · beer · fruit · wine
  Map<String, String> get placeTypes; // 장소 이름 갈래: maker · winery · brewery
  Map<String, String> get brewStatus; // open · check · private
  Map<String, String> get brewFacts; // tour · tasting · buy
  String get catMaker;
  Map<String, String> get subCats; // '' · spirit · winery · brewery
  TamraLang get lang; // 이 글 묶음의 언어(로그인 동의 창 같은 곳이 같은 언어로 열리게)
  Map<String, String> get consentText; // 로그인 동의 창 글: title · k1 v1 k2 v2 k3 v3 · full · agree · adult · note · no · yes · logout
  Map<String, String> get translateText; // 제주어 번역 상자 글: title · hint · place · btn · loading · std · jeju · en · zh · estimate · matched · mock · bad · notReady · down · offline · mic · micStop · sec · listening · voiceNote · heard · micDenied · noVoice · voiceLong
  Map<String, String> get mapText; // TAMRA 3D 지도 글: link · title · all · k_(종류) · count({n}/{total}) · hint · mark · unmark · needLogin · login · noLogin · addr · approx · hours · tel · visit · best · openMap · src · empty · libFail · saveFail · loading · loadFail · close · webNote · webOpen
  Map<String, String> get dialectText; // 제주어 사전 탭 글: nav · title · lead · search · all · empty · std · src · also · license · travelBtn · travelTitle · travelLead · travelAll · travelWhen
  Map<String, String> get brewSheet; // 상세 시트 글: address · tel · hours · spots · food · corkage · sources · koOnly · map · close
  String get brewHead;
  String get sampleHead;
  String brewChecked(String date);
  String count(int n);
  Map<String, String> get weathers;
  Map<String, (String, String)> get guides;
  String saveLabel(String name);
  String courseOf(String deity);
  String myMaps(int n);
  String myMapsSkipped(int n);

  // ---- AI 신탁 플래너 ----
  String get noteLabel;
  String get notePlaceholder;
  List<String> get noteChips;
  String get planLoading;
  String get planRetry;

  // AI 이용 규칙(로그인 · 하루 무료 횟수 · 내 키) — 웹 index.html 의 ai* 문구와 같습니다.
  String get aiNeedLogin;
  String get aiLoginBtn;
  String get aiLoginOff;
  String aiFree(int remaining, int limit);
  String get aiOwnKey;
  String get aiFreeOut;
  String get aiUseOwnKey;
  String get acctLogin; // 머리말 계정 메뉴
  String get acctSignedIn;
  String get acctKeySettings;
  String get aiLogin;
  String get aiQuotaOut;
  String aiSlowDown(int seconds);
  String get aiBotCheck;
  String get aiBlocked;
  String get planAgain;
  String get oracleVoice;
  String get ruleBadge;
  String dayLabel(int n);
  String get tastingDay;
  String get transitMaps;
  String get soberTitle;
  String skippedNote(int n);
  String get seeOracleCourse;
  // STEP 4 자유 문장(POST /tamra/oracle-chat)
  String get notePrivacy;
  String get appliedLabel;
  String get assumeLabel;
  String get oraclePairing;
  String get buyOnly;
  String dayTab(int n);
  String get mockBadge;
  String get devTitle;
  String get myPlanBtn;
  String get myPlanNote;
  String ingLabel(String key);
  String ingAlcohol(int abv);
  String ingAbv(int n);
}

class _Ko extends TamraStrings {
  const _Ko();

  @override
  TamraLang get lang => TamraLang.ko;

  @override
  String get notice =>
      '학습용 결과물입니다. 공식 안내가 아닙니다. 길 안내·가게 정보는 예시이니 방문 전 꼭 확인하세요.';

  @override
  String get navBrand => '브랜드 유래';

  @override
  String get navOracle => 'AI 신탁 플래너';

  @override
  String get navTour => '신화×핫플 투어';

  @override
  String get navDecoder => '메뉴 디코더';

  @override
  String get navArchive => '탐라 가이드';

  @override
  String get navPassport => '주신 패스포트';

  @override
  String get heroBadge => '유럽 와이너리 떼루아 감성 × 제주 1만 8천 신화 미식 큐레이션';

  @override
  String get heroTitle1 => '신의 술을 마시고,';

  @override
  String get heroTitle2 => '전설을 걷다';

  @override
  String get ctaOracle => '나만의 수호신 & 전통주 찾기';

  @override
  String get ctaTour => '신화×핫플 투어 둘러보기';

  @override
  String get philoTitle => '왜 ‘타무라(TAMRA)’와 떼루아인가?';

  @override
  String get oracleTitle => '오늘의 신탁 : 나만의 수호신 & 인생 전통주';

  @override
  String get oracleLead => '3가지 취향과 바라는 조건을 알려 주면, 제주 수호신의 신탁과 함께 탐라 가이드 안에서 코스를 짜 드려요.';

  @override
  String get oracleBtn => 'AI 신탁으로 코스 받기';

  @override
  String get need => '세 가지를 모두 골라 주세요.';

  @override
  String get resultDeity => '당신의 수호신';

  @override
  String get resultSpirit => '인생 전통주';

  @override
  String get paceDeep => '추천 페이스: 양조장 해설과 향토 페어링에 시간을 넉넉히 두세요.';

  @override
  String get paceBalance => '추천 페이스: 코어 두 곳 사이에 라이트 스톱 하나로 쉬어 가세요.';

  @override
  String get seeCourse => '이 코스 자세히 보기';

  @override
  String get retry => '다시 고르기';

  @override
  String get retryLoad => '다시 시도';
  @override
  String get filterLabel => '필터';
  @override
  String get prevPage => '이전 쪽';
  @override
  String get nextPage => '다음 쪽';
  @override
  String get lastPage => '마지막 쪽';
  @override
  String pageLabel(int n) => '$n쪽';

  @override
  String get resultNote =>
      '고른 풍경으로 코스를, 고른 풍미로 술을 짝지은 결과예요. (AI 호출 없이 규칙으로 고름)';

  @override
  String get tourTitle => '신화·양조장(Core) × 요즘 핫플(Light) 투어';

  @override
  String get tourLead =>
      '깊이 있는 양조장 테이스팅과 향토 미식 사이에 감성 카페·디저트를 배치해 피로 없는 여정을 설계했습니다.';

  @override
  String get legendCore => 'Core (신화·양조·페어링)';

  @override
  String get legendLight => 'Light (감성 카페·리프레시)';

  @override
  String get mythNarr => '신화 서사 (Myth Narrative)';

  @override
  String get spiritTerroir => '대표 전통주 & 떼루아';

  @override
  String get sweetness => '당도';

  @override
  String get acidity => '산미';

  @override
  String get body => '바디감';

  @override
  String get lmBtn => '구글 지도 핀 & 라스트 마일 길찾기 카드';

  @override
  String get itinTitle => 'RECOMMENDED DAY ITINERARY (CORE × LIGHT)';

  @override
  String get noDrive => '음주운전은 절대 안 됩니다. 시음이 있는 날은 차를 두고 버스 · 택시로 이동하세요. 한 잔이라도 마셨다면 운전대를 잡지 마세요.';

  @override
  String get coreKind => 'CORE · 신화 & 미식';

  @override
  String get lightKind => 'LIGHT · 핫플 리프레시';

  @override
  String get placesTitle => '이 코스의 장소';

  @override
  String get itin1 => '양조장 투어 & 테이스팅';

  @override
  String get itin2 => '향토 페어링 식사';

  @override
  String get itin3 => '리프레시';

  @override
  String get lmTitle => '라스트 마일 길찾기 카드';

  @override
  String get walk => '버스 하차 후 걷는 길';

  @override
  String get photoSoon => '사진 준비 중';

  @override
  String get taxiTitle => '택시 기사님께 보여 주세요';

  @override
  String get taxiBtn => '기사님용 카드 크게 보기';

  @override
  String get mapBtn => '구글 지도에서 보기';

  @override
  String get taxiFor => '기사님께 이 화면을 보여 주세요';

  @override
  String get meaningLabel => '뜻';

  @override
  String get close => '닫기';

  @override
  String get decTitle => '스토리텔링 메뉴 디코더 (Menu Decoder)';

  @override
  Map<String, String> get scanText => {
        'hint': '식당 메뉴판을 찍으면 AI 가 메뉴 이름과 가격을 읽어 드려요. (사진은 저장하지 않아요)',
        'camera': '📷 메뉴판 찍기', 'gallery': '🖼️ 사진 고르기', 'loading': '신탁을 해독하는 중…', 'again': '다시 찍기',
        'food': '음식 사진이라 무엇인지 추측했어요. 맞는 메뉴를 골라 주세요.', 'notThis': '아니에요',
        'unknown': '아직 타무라 사전에 없는 메뉴예요', 'original': '인식된 원문', 'onMenu': '메뉴판 표기',
        'order': '🗨️ 주문 카드', 'mock': '가상 결과 · AI 를 부르지 않은 샘플 메뉴예요', 'noPrice': '가격 없음',
        'retake': '메뉴판을 다시 찍어 주세요', 'tooLarge': '사진이 너무 커요. 다시 찍어 주세요.',
        'notReady': '메뉴판 해독이 아직 준비되지 않았어요.', 'aiDown': 'AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.',
        'offline': '서버에 연결할 수 없어요.', 'badPhoto': '이 사진을 열 수 없어요. 다른 사진으로 해 주세요.',
      };

  @override
  String scanSummary(int matched, int confirm, int unknown) => '✅ 성공 $matched · 🤔 확인 필요 $confirm · ❌ 사전에 없음 $unknown';

  @override
  String scanMaybe(String name) => '혹시 $name인가요?';

  @override
  String get decLead =>
      '‘몸국’을 ‘Body Soup’으로 오역해 당황하는 외국인 여행자를 위해, 음식의 유래와 전통주 페어링 이유를 설명하고 식당에서 바로 보여 줄 수 있는 주문 카드를 제공합니다.';

  @override
  String get wrongTag => '기계 번역 오역';

  @override
  String get storyLabel => '유래 스토리';

  @override
  String get pairLabel => '마리아주 페어링';

  @override
  String get orderBtn => '직원에게 보여주기 (Point & Order)';

  @override
  String get orderFor => '직원분께 이 화면을 보여 주세요';

  @override
  String get passTitle => '탐라 주신(酒神) 디지털 패스포트';

  @override
  String get passLead =>
      '방문한 곳을 눌러 스탬프를 찍어 보세요. 3개를 모두 모으면 ‘제주의 명예 주신’ 배지가 열립니다. (학습용 시뮬레이션 — 실제 혜택은 없습니다)';

  @override
  String get collected => '수집 현황';

  @override
  String get stampDone => '방문 인증 완료';

  @override
  String get stampTodo => '눌러서 방문 인증 (시뮬레이션)';

  @override
  String get prize => '🏅 ‘제주의 명예 주신’ 배지를 받았어요! (학습용 시뮬레이션)';

  @override
  String get reset => '스탬프 처음부터';

  @override
  String get footerTag => '고대 탐라 왕국의 신화와 떼루아를 한 잔에 담아 빚는 제주 미식·전통주 투어 큐레이션';

  @override
  String get footer1 => '지나친 음주는 건강을 해칩니다. 술을 마신 뒤에는 절대 운전하지 마세요.';

  @override
  String get footer2 =>
      '중국어(번체)·영어 번역은 원어민 검수 전입니다. 가게 이름은 예시이며 운영 여부를 확인하지 않았습니다.';

  @override
  String get archiveTitle => '탐라 가이드 : 신화 · 술 · 음식 · 장소';

  @override
  String get archiveLead =>
      '서버(/tamra/items)에서 받아 온 샘플 20건이에요. 분류와 코스로 골라 보세요.';

  @override
  String get catAll => '전체';

  @override
  String get courseAll => '모든 코스';

  @override
  String get loading => '서버에서 불러오는 중…';

  @override
  String get loadError => '서버에 연결할 수 없어요.';

  @override
  String get empty => '조건에 맞는 항목이 없어요.';

  @override
  String get photo => '사진';

  @override
  String get map => '지도에서 보기';

  @override
  String get sourcePublic => '공공데이터';

  @override
  String get sourceSample => '샘플';

  @override
  String get weatherAll => '날씨 상관없이';

  @override
  String get weatherHint => '오늘 날씨로 바로 고르기';

  @override
  String get guideNote => '뱃지는 샘플 값이에요. 방문 전 가게에 꼭 확인하세요.';

  @override
  String get save => '☆ 담기';

  @override
  String get saved => '★ 담음';

  @override
  String get more => '함께 보기';

  @override
  String get pairWith => '함께 즐기기';

  @override
  String get myBtn => '내 여정 리스트';

  @override
  String get myTitle => '★ 내 탐라 리스트';

  @override
  String get myLead => '탐라 가이드에서 ‘☆ 담기’를 누른 곳이 모여요. 이 기기에만 저장됩니다.';

  @override
  String get myEmpty => '아직 담은 곳이 없어요. 탐라 가이드 카드의 ‘☆ 담기’를 눌러 보세요.';

  @override
  String get myMapsNote =>
      '좌표가 없는 술 · 음식은 이름으로 찾아요. 실제 가게 위치는 지도에서 확인하세요. 신화는 지도 대신 코스 카드로 이어져요.';

  @override
  String get myClear => '리스트 비우기';

  @override
  String get myRemove => '빼기';

  @override
  String get myTaxi => '🚕 기사님 카드';

  @override
  String get myOrder => '🗨️ 주문 카드';

  @override
  String get myCourse => '📍 코스 · 길찾기 카드';

  @override
  String get ingNote => '재료 · 도수는 예시예요. 알레르기나 식이 제한이 있으면 직원에게 꼭 물어보세요.';

  @override
  String get souvenirBtn => '📜 나의 탐라 주신 기록서 만들기';

  @override
  String get souvenirTitle => '나의 탐라 주신 기록서';

  @override
  String get souvenirLead => '방문한 신화 · 전통주 기록을 세로 카드 한 장으로 저장해 두세요.';

  @override
  String get souvenirStamps => '찍은 스탬프';

  @override
  String get souvenirList => '내 탐라 리스트';

  @override
  String get souvenirNone => '(없음)';

  @override
  String get coupon => '쿠폰 TAMRA-SPIRIT · 제휴 양조장 시음 10% (학습용 시뮬레이션 · 실제 할인 없음)';

  @override
  String get souvenirSaveHint => '화면을 캡처해 두면 여행 뒤에도 다시 볼 수 있어요.';

  @override
  List<(String, bool)> get heroLeadParts => [
    ('우리는 술에 무언가를 섞어 ‘타서’ 마시는 것이 아니라, 고대 해상왕국 ', false),
    ('탐라(TAMRA)', true),
    ('의 신화와 화산섬의 바람, 사람들의 이야기를 한 잔의 전통주에 오롯이 ', false),
    ('‘담아’', true),
    (' 빚습니다.', false),
  ];

  @override
  List<(String, String)> get philo => [
    (
      '혼합(Mix)이 아닌 침윤·담금(Infuse)의 서사',
      '술에 무언가를 타서 마시는 가벼운 이미지가 아니라, 화산암반수·좁쌀·감귤과 제주의 신화를 잔 속에 켜켜이 담아낸다는 울림을 지닙니다.',
    ),
    (
      '유럽 와이너리의 Terroir & Tasting 재해석',
      '취하기 위해 마시는 술이 아니라, 현무암 토양과 해풍의 풍미 노트를 음미하고 로컬 음식과 마리아주하는 미식 투어 경험을 제안합니다.',
    ),
    (
      '여행자 3대 병목 해결 (스토리 · 길찾기 · 메뉴)',
      '구글 지도가 끊기는 곳을 잇는 라스트 마일 길 안내와, ‘Body Soup’ 같은 오역을 바로잡는 스토리 메뉴 디코더를 제공합니다.',
    ),
  ];

  @override
  List<OracleStep> get steps => [
    OracleStep('STEP 1. 어떤 풍미의 술에 마음이 끌리나요?', [
      OracleOption('citrus', '상큼한 감귤·과실향', '화사한 산미와 부드러운 목넘김'),
      OracleOption('grain', '구수하고 깔끔한 곡물·청주', '좁쌀과 누룩의 깊은 감칠맛'),
      OracleOption('nutty', '고소하고 드라이한 증류주', '메밀·보리의 고소함과 긴 여운'),
    ]),
    OracleStep('STEP 2. 지금 걷고 싶은 제주의 풍경은 어디인가요?', [
      OracleOption('east', '에메랄드빛 동부 바다와 바람', '구좌 · 김녕 · 성산 해안'),
      OracleOption('halla', '웅장한 한라산 자락과 중산간', '서귀포 · 표선 · 성읍'),
      OracleOption('west', '감각적인 서부 해안과 오름', '애월 · 한림 · 새별오름'),
    ]),
    OracleStep('STEP 3. 선호하는 여행 페이스를 골라 주세요.', [
      OracleOption(
        'deep',
        '깊이 있는 양조장 & 로컬 미식 중심 (Core)',
        '양조장 해설 투어와 향토 음식 마리아주에 집중',
      ),
      OracleOption(
        'balance',
        '신화 투어 + 요즘 핫플 카페 균형 (Core × Light)',
        '깊은 이야기와 트렌디한 디저트·포토스폿의 조화',
      ),
    ]),
  ];

  @override
  String alsoTry(String spirit) => '오늘 고른 풍미라면 $spirit도 꼭 맛보세요.';

  @override
  String orderMeaning(String korean) => '‘$korean’ 주문 카드입니다.';

  @override
  List<String> get stampKinds => [
    'STAMP 01 · 양조장',
    'STAMP 02 · 페어링 식당',
    'STAMP 03 · 리프레시 핫플',
  ];

  @override
  Map<String, String> get cats => {
    'myth': '신화',
    'spirit': '전통주',
    'food': '향토음식',
    'place': '장소',
  };

  @override
  Map<String, String> get kinds => {'traditional': '전통주', 'soju': '소주', 'beer': '맥주', 'fruit': '과실주', 'wine': '와인'};

  @override
  Map<String, String> get placeTypes => {'maker': '양조장', 'winery': '와이너리', 'brewery': '브루어리'};

  @override
  Map<String, String> get brewStatus => {'open': '운영 확인', 'check': '방문 전 확인', 'private': '상시 개방 안 함'};

  @override
  Map<String, String> get brewFacts => {'tour': '투어', 'tasting': '시음', 'buy': '구매'};

  @override
  String get catMaker => '양조장';

  @override
  Map<String, String> get subCats => {'': '전체', 'spirit': '전통주 · 소주', 'winery': '와인 · 과실주', 'brewery': '맥주'};

  @override
  Map<String, String> get consentText => {
    'title': '가입 전에 확인해 주세요',
    'k1': '수집 항목',
    'v1': '구글 계정의 이메일 · 계정 id (이름 · 프로필 사진 주소는 로그인 서비스에 있을 수 있음)',
    'k2': '쓰는 곳',
    'v2': '로그인 · 찜과 일정 저장 · AI 하루 무료 횟수 관리와 남용 막기',
    'k3': '보관 기간',
    'v3': '계정 삭제를 요청할 때까지 (삭제하면 찜 · 일정 · 이용 기록도 함께 지워져요)',
    'full': '개인정보 처리방침 전체 보기',
    'agree': '(필수) 개인정보 수집 · 이용에 동의합니다.',
    'adult': '(필수) 만 14세 이상입니다.',
    'note': '동의하지 않아도 로그인이 필요 없는 기능은 쓸 수 있어요.',
    'no': '동의하지 않음',
    'yes': '동의하고 구글로 계속',
    'logout': '로그아웃',
  };

  @override
  Map<String, String> get translateText => {
    'title': '제주 말 번역기',
    'hint': '제주 말을 적으면 표준어 · 영어 · 중국어로, 표준어(한국어 · 영어 · 중국어)를 적으면 제주어로 옮겨 줘요. 아래 사전의 낱말이 나오면 함께 알려 드려요.',
    'place': '예: 혼저 옵서예. 삼춘 어디 감수광? / 어서 오세요, 어디 가세요?',
    'btn': '번역하기',
    'loading': '번역하는 중…',
    'std': '표준 한국어',
    'jeju': '제주어',
    'en': 'English',
    'zh': '中文（繁體）',
    'estimate': 'AI 가 추정한 번역이라 틀릴 수 있어요. 정확한 뜻은 아래 사전의 출처로 확인하세요.',
    'matched': '사전에 있는 낱말',
    'mock': '가상 모드: 실제 AI 가 아니라 사전 낱말로 대강 풀어 줬어요.',
    'bad': '글을 적어 주세요(500자까지).',
    'notReady': '번역 기능이 아직 준비되지 않았어요.',
    'down': 'AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.',
    'offline': '서버에 연결할 수 없어요.',
    'mic': '🎤 말하기',
    'micStop': '⏹ 끝내기',
    'sec': '초',
    'listening': '소리를 듣고 번역하는 중…',
    'voiceNote': '🎤 말 소리는 번역을 위해 Google AI 서버로 보내져요. 서버에 저장하지 않아요. 30초까지 · 하루 무료 횟수에 글자 번역과 함께 세요.',
    'heard': '들은 대로 위 칸에 적었어요. 틀렸다면 고친 뒤 \'번역하기\'를 눌러 주세요.',
    'micDenied': '마이크를 쓸 수 없어요. 설정에서 마이크 사용을 허용해 주세요.',
    'noVoice': '말소리를 알아듣지 못했어요. 조용한 곳에서 다시 말해 주세요.',
    'voiceLong': '소리가 너무 길어요. 30초 이하로 말해 주세요.',
  };

  @override
  Map<String, String> get mapText => {
    'link': '🗺️ 3D 지도로 보기', 'title': '탐라 3D 지도', 'all': '전체',
    'k_brewery': '술 빚는 곳', 'k_museum': '술 박물관', 'k_food': '식당', 'k_myth': '신화', 'k_history': '역사', 'k_citrus': '감귤밭',
    'count': '다녀온 곳 {n} / {total}', 'hint': '핀을 누르면 정보가 나와요 · ✓ = 다녀온 곳 · 점선 = 대략 위치',
    'mark': '✓ 다녀왔어요', 'unmark': '다녀온 곳 (취소)', 'needLogin': '구글 로그인하면 다녀온 곳을 계정에 저장해요.', 'login': '구글로 로그인', 'noLogin': '로그인 설정이 없어 표시를 저장할 수 없어요.',
    'addr': '주소', 'approx': '대략 위치', 'hours': '시간', 'tel': '전화', 'visit': '방문', 'best': '대표', 'openMap': '지도 앱', 'src': '출처',
    'empty': '이 종류의 장소가 아직 없어요.', 'libFail': '지도 도구를 불러오지 못했어요.', 'saveFail': '저장하지 못했어요. 잠시 뒤 다시 눌러 주세요.',
    'loading': '지도를 불러오는 중…', 'loadFail': '장소를 불러오지 못했어요.', 'close': '닫기',
    'webNote': '3D 지도는 휴대폰 앱에서 볼 수 있어요. 웹 화면에서는 아래 단추로 웹 지도를 열어 주세요.', 'webOpen': '웹에서 3D 지도 열기',
  };

  @override
  Map<String, String> get dialectText => {
    'nav': '제주어 사전',
    'title': '제주어 사전 : 제주에만 있는 말',
    'lead': '신구간 · 올레 · 숨비소리처럼 제주에서만 쓰는 말을 공식 자료로 확인해 풀이했어요. 카드마다 출처 링크가 있어요.',
    'search': '제주어 · 뜻으로 찾기 (예: 올레, 고구마, 수고)',
    'all': '전체',
    'empty': '찾는 말이 아직 없어요.',
    'std': '뜻',
    'src': '출처',
    'also': '다른 표기',
    'travelBtn': '🧳 여행 제주어',
    'travelTitle': '여행 제주어',
    'travelLead': '관광지 · 식당 · 길에서 써 보기 좋은 말이에요. 카드마다 출처 링크가 있어요.',
    'travelAll': '전체',
    'travelWhen': '쓰는 때',
    'license': "설명은 출처 내용을 우리 말로 풀어 쓴 것이고, 영어 문장은 우리가 옮겼어요. 제주특별자치도 자료는 공공누리 '출처표시' 조건을 따라요.",
  };

  @override
  Map<String, String> get brewSheet => {
        'address': '주소', 'tel': '전화', 'hours': '운영 시간', 'spots': '가까운 볼거리', 'food': '가까운 식당',
        'autoNear': '근처 더 보기', 'approx': '약 ', 'kmUnit': 'km', 'autoNote': 'DB 관광지를 직선 거리로 찾은 것이라 걷거나 차로 가는 시간과 다를 수 있어요.',
        'corkage': '식당에 가져가 마시는 것(콜키지)은 확인하지 못했어요. 식당에 먼저 물어보세요.',
        'sources': '출처', 'koOnly': '양조장 자료는 한국어로만 제공돼요.', 'map': '지도에서 보기', 'close': '닫기',
        'unknown': '확인 못 함',
        'tourHead': '🎟 투어 · 체험', 'price': '요금', 'schedule': '시간', 'duration': '소요', 'group': '인원', 'age': '나이', 'language': '언어',
        'ask': '예약 페이지에서 확인', 'mail': '✉️ 영어 투어 문의 메일', 'source': '근거',
        'tourNote': '예약 · 결제는 각 예약 사이트에서 진행돼요. 요금 · 시간은 바뀔 수 있으니 예약 전에 다시 확인하세요. 마신 뒤에는 운전하지 말고 택시 · 대리운전을 이용하세요.',
        'minor': '미성년자는 보호자의 관리가 필요해요. 시음과 구매는 만 19세 이상만 할 수 있어요. 시음 여부는 양조장 안내를 따르세요.', 'drink': '지나친 음주는 건강을 해칩니다. 마신 뒤에는 절대 운전하지 마세요.',
        'courseHead': '🗓 하루 코스 짜기', 'courseLead': '요일과 투어를 고르면 투어 시각에 맞춰 앞뒤 관광지 · 식당을 붙여 드려요.',
        'courseTour': '투어', 'courseNoTour': '투어 없이 들르기', 'courseAt': '시작 시각', 'courseGo': '코스 보기', 'courseLoading': '코스를 짜는 중…',
        'courseEmpty': '이 요일에는 코스를 만들 수 없어요.', 'courseOmit': '코스에 넣지 못한 곳', 'courseErr': '코스를 불러오지 못했어요.',
        'courseTravel': '이동 약 {n}분', 'courseEstimate': 'ⓘ 시각은 모두 추정이에요(이동은 직선 거리 기준). 가기 전에 운영 시간을 다시 확인하세요.',
        'ck_spot': '관광', 'ck_meal': '식사', 'ck_tour': '투어', 'ck_taproom': '탭룸',
        'd_mon': '월', 'd_tue': '화', 'd_wed': '수', 'd_thu': '목', 'd_fri': '금', 'd_sat': '토', 'd_sun': '일',
      };

  @override
  String get brewHead => '🍶 술 빚는 곳 — 직접 확인한 실제 장소';

  @override
  String get sampleHead => '📜 신화 · 술 · 음식 · 장소 샘플';

  @override
  String brewChecked(String date) => '확인한 날 $date';

  @override
  String count(int n) => '$n건';

  @override
  Map<String, String> get weathers => {
    'rain': '☔ 비 오는 날 (실내 양조장 · 몸국)',
    'wind': '🌬️ 바람 부는 날 (영등할망 · 해안)',
    'clear': '☀️ 맑은 날 (오름 · 바다 전망)',
  };

  @override
  Map<String, (String, String)> get guides => {
    'transit': ('🚌 대중교통/택시 추천', '시음이 핵심인 곳이라 운전 대신 버스 · 택시로 가세요.'),
    'delivery': ('📦 현장 구매·택배 가능', '운전하는 분은 시음 대신 병으로 사서 택배로 받아 보세요.'),
    'corkage': ('🍶 콜키지 가능 / 매장 판매', '식당에 가져가 곁들이거나 매장에서 사 마실 수 있어요.'),
  };

  @override
  String saveLabel(String name) => '$name 내 여행 리스트에 담기';

  @override
  String courseOf(String deity) => '이 항목이 들어 있는 여정: $deity 코스 보기 →';

  @override
  String myMaps(int n) => '🗺️ 구글 지도에서 $n곳 한 번에 보기';

  @override
  String myMapsSkipped(int n) => '지도 주소에는 10곳까지만 들어가서 $n곳은 빠졌어요.';

  @override
  String get noteLabel => 'STEP 4. 바라는 조건이 있나요? (선택)';

  @override
  String get notePlaceholder => '예) 운전 못 해요 · 술은 한두 잔만 · 부모님과 · 비 오는 날 · 2박 3일';

  @override
  List<String> get noteChips => const ['운전 못 해요', '술은 한두 잔만', '부모님과', '비 오는 날', '2박 3일'];

  @override
  String get planLoading => '신탁을 받는 중… 수호신이 탐라 가이드를 살피고 있어요.';

  @override
  String get planRetry => '다시 시도';

  @override
  String get aiNeedLogin => 'AI 기능은 구글 로그인 후 하루 5회 무료로 쓸 수 있어요.';

  @override
  String get aiLoginBtn => '구글로 로그인';

  @override
  String get aiLoginOff => '로그인 설정이 아직 없어 AI 기능을 쓸 수 없어요.';

  @override
  String aiFree(int remaining, int limit) => '무료 이용 $remaining/$limit회 남음';

  @override
  String get aiOwnKey => '내 API 키로 이용 중';

  @override
  String get aiFreeOut => '오늘 무료 이용을 모두 썼어요.';

  @override
  String get aiUseOwnKey => '내 Gemini API 키로 계속 이용하기';

  @override
  String get acctLogin => '로그인';

  @override
  String get acctSignedIn => '로그인한 계정';

  @override
  String get acctKeySettings => '내 AI 키 설정';

  @override
  String get aiLogin => 'AI 기능은 로그인이 필요해요.';

  @override
  String get aiQuotaOut => '오늘 무료 이용을 모두 썼어요. 내 키로 계속 쓰거나 내일 다시 와 주세요.';

  @override
  String aiSlowDown(int seconds) => '요청이 너무 잦아요. $seconds초 뒤에 다시 시도해 주세요.';

  @override
  String get aiBotCheck => '사람인지 확인하지 못했어요. 다시 시도해 주세요.';

  @override
  String get aiBlocked => '이 주소에서는 AI 기능을 쓸 수 없어요.';

  @override
  String get planAgain => '다시 고르기';

  @override
  String get oracleVoice => '오늘의 신탁';

  @override
  String get ruleBadge => '간단 신탁 · AI 없이 규칙으로 짠 코스예요';

  @override
  String dayLabel(int n) => 'DAY $n · 시간표 (CORE × LIGHT)';

  @override
  String get tastingDay => '시음이 있는 날 — 차는 두고 버스 · 택시로 이동해요.';

  @override
  String get transitMaps => '🚌 이날 대중교통 길찾기';

  @override
  String get soberTitle => '🧃 운전자를 위한 논알코올 대안';

  @override
  String skippedNote(int n) => '담은 곳 중 $n곳은 일정에 넣지 못했어요(신화 · 칸 부족).';

  @override
  String get seeOracleCourse => '수호신 코스 · 패스포트 보기';

  @override
  String get notePrivacy => 'STEP 4 에 문장을 쓰면 AI 가 읽고 코스를 짜요(무료 1회). 이름·연락처 같은 개인정보는 입력하지 마세요.';

  @override
  String get appliedLabel => '이렇게 반영했어요';

  @override
  String get assumeLabel => '이렇게 가정했어요';

  @override
  String get oraclePairing => '어울리는 술';

  @override
  String get buyOnly => '운전하는 날이라 시음 대신 구매 · 택배로 즐겨요';

  @override
  String dayTab(int n) => 'Day $n';

  @override
  String get mockBadge => '가상 모드 · AI 대신 낱말로 알아들은 결과예요';

  @override
  String get devTitle => '개발용 · 조건 JSON 과 원본 응답';

  @override
  String get myPlanBtn => '✨ 내 탐라 리스트로 코스 짜기';

  @override
  String get myPlanNote => '☆ 로 담은 곳만으로 동선을 짜요. AI 신탁 플래너 탭 STEP 4 의 조건도 함께 반영해요.';

  @override
  String ingLabel(String key) => switch (key) {
    'pork' => '🐖 돼지고기',
    'seafood' => '🦐 해산물 · 해조류',
    'buckwheat' => '🌾 메밀',
    _ => key,
  };

  @override
  String ingAlcohol(int abv) => '🍶 곁들이는 술 약 $abv도';

  @override
  String ingAbv(int n) => '🍶 도수 약 $n도';
}

class _ZhTw extends TamraStrings {
  const _ZhTw();

  @override
  TamraLang get lang => TamraLang.zhTw;

  @override
  String get notice => '本頁為學習用作品，並非官方資訊。路線與店家資訊僅為範例，出發前請再次確認。';

  @override
  String get navBrand => '品牌由來';

  @override
  String get navOracle => 'AI 神諭規劃';

  @override
  String get navTour => '神話×熱點之旅';

  @override
  String get navDecoder => '菜單解碼';

  @override
  String get navArchive => '耽羅指南';

  @override
  String get navPassport => '酒神護照';

  @override
  String get heroBadge => '歐洲酒莊風土感性 × 濟州一萬八千神話美食策展';

  @override
  String get heroTitle1 => '飲眾神之酒，';

  @override
  String get heroTitle2 => '行傳說之路';

  @override
  String get ctaOracle => '找出我的守護神與傳統酒';

  @override
  String get ctaTour => '瀏覽 神話×熱點 之旅';

  @override
  String get philoTitle => '為什麼是「TAMRA」與風土？';

  @override
  String get oracleTitle => '今日神諭：我的守護神與命定之酒';

  @override
  String get oracleLead => '選擇三項喜好並寫下你的條件，濟州守護神將降下神諭，並從耽羅指南中為你排出行程。';

  @override
  String get oracleBtn => '領取 AI 神諭行程';

  @override
  String get need => '請完成三個選擇。';

  @override
  String get resultDeity => '你的守護神';

  @override
  String get resultSpirit => '命定之酒';

  @override
  String get paceDeep => '建議節奏：多留些時間給釀酒廠導覽與鄉土搭配。';

  @override
  String get paceBalance => '建議節奏：在兩個核心行程之間，安排一個輕量休息站。';

  @override
  String get seeCourse => '查看這條路線';

  @override
  String get retry => '重新選擇';

  @override
  String get retryLoad => '重試';
  @override
  String get filterLabel => '篩選';
  @override
  String get prevPage => '上一頁';
  @override
  String get nextPage => '下一頁';
  @override
  String get lastPage => '最後一頁';
  @override
  String pageLabel(int n) => '第 $n 頁';

  @override
  String get resultNote => '以你選的風景決定路線、選的風味決定酒款。（依規則配對，未呼叫 AI）';

  @override
  String get tourTitle => '神話・釀酒廠（Core）× 熱門景點（Light）之旅';

  @override
  String get tourLead => '在深度釀酒廠品飲與鄉土美食之間，安排時尚咖啡廳與甜點，設計不疲累的旅程。';

  @override
  String get legendCore => 'Core（神話・釀造・搭配）';

  @override
  String get legendLight => 'Light（咖啡廳・充電）';

  @override
  String get mythNarr => '神話敘事（Myth Narrative）';

  @override
  String get spiritTerroir => '代表傳統酒與風土';

  @override
  String get sweetness => '甜度';

  @override
  String get acidity => '酸度';

  @override
  String get body => '酒體';

  @override
  String get lmBtn => 'Google 地圖定位與最後一哩指引卡';

  @override
  String get itinTitle => 'RECOMMENDED DAY ITINERARY (CORE × LIGHT)';

  @override
  String get noDrive => '酒後絕對不可開車。有品飲行程的日子，請把車留下，改搭公車或計程車。即使只喝一杯，也請不要開車。';

  @override
  String get coreKind => 'CORE · 神話與美食';

  @override
  String get lightKind => 'LIGHT · 熱門充電';

  @override
  String get placesTitle => '這條路線的地點';

  @override
  String get itin1 => '釀酒廠導覽與品飲';

  @override
  String get itin2 => '鄉土餐酒搭配';

  @override
  String get itin3 => '充電站';

  @override
  String get lmTitle => '最後一哩指引卡';

  @override
  String get walk => '公車下車後的步行路線';

  @override
  String get photoSoon => '照片準備中';

  @override
  String get taxiTitle => '請出示給計程車司機';

  @override
  String get taxiBtn => '放大司機用韓文卡';

  @override
  String get mapBtn => '在 Google 地圖查看';

  @override
  String get taxiFor => '請將此畫面出示給司機';

  @override
  String get meaningLabel => '意思';

  @override
  String get close => '關閉';

  @override
  String get decTitle => '故事菜單解碼（Menu Decoder）';

  @override
  Map<String, String> get scanText => {
        'hint': '拍下餐廳菜單，AI 會幫你讀出菜名與價格。（照片不會被儲存）',
        'camera': '📷 拍攝菜單', 'gallery': '🖼️ 選擇照片', 'loading': '正在解讀神諭…', 'again': '重新拍攝',
        'food': '這是料理照片，我們推測了菜名，請選出正確的菜。', 'notThis': '都不是',
        'unknown': '這道菜還不在 TAMRA 辭典中', 'original': '辨識出的原文', 'onMenu': '菜單上的寫法',
        'order': '🗨️ 點餐卡', 'mock': '模擬結果・未使用 AI 的範例菜單', 'noPrice': '未標價',
        'retake': '請重新拍攝菜單', 'tooLarge': '照片太大，請重新拍攝。',
        'notReady': '菜單解讀尚未準備好。', 'aiDown': '無法連線到 AI 伺服器，請稍後再試。',
        'offline': '無法連線到伺服器。', 'badPhoto': '無法開啟這張照片，請換一張試試。',
      };

  @override
  String scanSummary(int matched, int confirm, int unknown) => '✅ 成功 $matched · 🤔 需確認 $confirm · ❌ 辭典中沒有 $unknown';

  @override
  String scanMaybe(String name) => '是「$name」嗎？';

  @override
  String get decLead =>
      '為了被「Body Soup」這種誤譯嚇到的旅人，我們說明料理的由來與傳統酒搭配的理由，並提供可在餐廳直接出示的點餐卡。';

  @override
  String get wrongTag => '機器翻譯誤譯';

  @override
  String get storyLabel => '由來故事';

  @override
  String get pairLabel => '餐酒搭配';

  @override
  String get orderBtn => '出示給店員（Point & Order）';

  @override
  String get orderFor => '請將此畫面出示給店員';

  @override
  String get passTitle => '耽羅酒神 數位護照';

  @override
  String get passLead => '點選造訪過的地點蓋上印章，集滿三個即可解鎖「濟州榮譽酒神」徽章。（學習用模擬——無實際優惠）';

  @override
  String get collected => '收集進度';

  @override
  String get stampDone => '已完成造訪認證';

  @override
  String get stampTodo => '點選進行造訪認證（模擬）';

  @override
  String get prize => '🏅 你獲得了「濟州榮譽酒神」徽章！（學習用模擬）';

  @override
  String get reset => '重設印章';

  @override
  String get footerTag => '將古代耽羅王國的神話與風土釀進一杯的濟州美食・傳統酒之旅策展';

  @override
  String get footer1 => '飲酒過量有害健康。飲酒後請勿開車。';

  @override
  String get footer2 => '繁體中文與英文翻譯尚未經母語人士審閱。店名僅為範例，未確認營業狀況。';

  @override
  String get archiveTitle => '耽羅指南：神話・酒・料理・景點';

  @override
  String get archiveLead => '從伺服器（/tamra/items）取得的 20 筆範例資料，可依類別與路線篩選。';

  @override
  String get catAll => '全部';

  @override
  String get courseAll => '所有路線';

  @override
  String get loading => '正在從伺服器載入…';

  @override
  String get loadError => '無法連線到伺服器。';

  @override
  String get empty => '沒有符合條件的項目。';

  @override
  String get photo => '照片';

  @override
  String get map => '在地圖上查看';

  @override
  String get sourcePublic => '公共資料';

  @override
  String get sourceSample => '範例';

  @override
  String get weatherAll => '不限天氣';

  @override
  String get weatherHint => '依今天的天氣快速挑選';

  @override
  String get guideNote => '標籤為範例資料，出發前請向店家確認。';

  @override
  String get save => '☆ 加入';

  @override
  String get saved => '★ 已加入';

  @override
  String get more => '延伸探索';

  @override
  String get pairWith => '一起享用';

  @override
  String get myBtn => '我的旅程清單';

  @override
  String get myTitle => '★ 我的耽羅清單';

  @override
  String get myLead => '在耽羅指南按下「☆ 加入」的地點會集中在這裡，只儲存在這個裝置。';

  @override
  String get myEmpty => '還沒有加入任何地點。請按耽羅指南卡片的「☆ 加入」。';

  @override
  String get myMapsNote => '沒有座標的酒與料理會以名稱搜尋，實際店家位置請在地圖上確認。神話不放進地圖，改以路線卡連結。';

  @override
  String get myClear => '清空清單';

  @override
  String get myRemove => '移除';

  @override
  String get myTaxi => '🚕 司機卡';

  @override
  String get myOrder => '🗨️ 點餐卡';

  @override
  String get myCourse => '📍 路線・指引卡';

  @override
  String get ingNote => '食材與酒精度僅為範例。若有過敏或飲食限制，請務必詢問店員。';

  @override
  String get souvenirBtn => '📜 製作我的耽羅酒神紀錄';

  @override
  String get souvenirTitle => '我的耽羅酒神紀錄';

  @override
  String get souvenirLead => '把造訪過的神話・傳統酒紀錄存成一張直式卡片。';

  @override
  String get souvenirStamps => '已蓋印章';

  @override
  String get souvenirList => '我的耽羅清單';

  @override
  String get souvenirNone => '（無）';

  @override
  String get coupon => '優惠券 TAMRA-SPIRIT・合作釀酒廠品飲 9 折（學習用模擬・無實際折扣）';

  @override
  String get souvenirSaveHint => '截圖保存，旅行結束後也能再次回味。';

  @override
  List<(String, bool)> get heroLeadParts => [
    ('我們不是把東西「摻」進酒裡，而是將古代海上王國', false),
    ('耽羅（TAMRA）', true),
    ('的神話、火山島的風與人們的故事，完整', false),
    ('「釀」', true),
    ('進一杯傳統酒。', false),
  ];

  @override
  List<(String, String)> get philo => [
    ('不是「混合」，而是「浸潤・釀入」的故事', '不是隨意往酒裡加料的輕鬆印象，而是將火山岩盤水、小米、柑橘與濟州神話，一層層釀進杯中。'),
    ('重新詮釋歐洲酒莊的 Terroir & Tasting', '不為買醉而飲，而是品味玄武岩土壤與海風的風味筆記，並與在地料理搭配的美食之旅。'),
    (
      '解決旅人的三大難題（故事・找路・菜單）',
      '以最後一哩步行指引補足 Google 地圖的中斷，並用故事菜單解碼修正「Body Soup」之類的誤譯。',
    ),
  ];

  @override
  List<OracleStep> get steps => [
    OracleStep('STEP 1. 你被哪種風味的酒吸引？', [
      OracleOption('citrus', '清爽柑橘・果香', '明亮酸度與滑順口感'),
      OracleOption('grain', '香醇俐落的穀物・清酒', '小米與酒麴的深厚鮮味'),
      OracleOption('nutty', '香濃而乾爽的蒸餾酒', '蕎麥・大麥的香氣與悠長餘韻'),
    ]),
    OracleStep('STEP 2. 現在最想漫步的濟州風景？', [
      OracleOption('east', '翡翠色的東部海與風', '舊左・金寧・城山海岸'),
      OracleOption('halla', '雄偉的漢拏山麓與中山間', '西歸浦・表善・城邑'),
      OracleOption('west', '時尚的西部海岸與寄生火山', '涯月・翰林・曉星岳'),
    ]),
    OracleStep('STEP 3. 選擇你喜歡的旅行節奏。', [
      OracleOption('deep', '深度釀酒廠與在地美食（Core）', '專注釀酒廠導覽與鄉土料理搭配'),
      OracleOption('balance', '神話之旅＋時下熱門咖啡廳（Core × Light）', '深度故事與時尚甜點・拍照點的平衡'),
    ]),
  ];

  @override
  String alsoTry(String spirit) => '依你選的風味，也別錯過 $spirit。';

  @override
  String orderMeaning(String korean) => '這是點「$korean」的卡片。';

  @override
  List<String> get stampKinds => [
    'STAMP 01 · 釀酒廠',
    'STAMP 02 · 搭配餐廳',
    'STAMP 03 · 充電熱點',
  ];

  @override
  Map<String, String> get cats => {
    'myth': '神話',
    'spirit': '傳統酒',
    'food': '鄉土料理',
    'place': '景點',
  };

  @override
  Map<String, String> get kinds => {'traditional': '傳統酒', 'soju': '燒酒', 'beer': '啤酒', 'fruit': '水果酒', 'wine': '葡萄酒'};

  @override
  Map<String, String> get placeTypes => {'maker': '酒廠', 'winery': '酒莊', 'brewery': '啤酒廠'};

  @override
  Map<String, String> get brewStatus => {'open': '確認營業', 'check': '出發前請確認', 'private': '不對外開放'};

  @override
  Map<String, String> get brewFacts => {'tour': '導覽', 'tasting': '試飲', 'buy': '購買'};

  @override
  String get catMaker => '酒廠';

  @override
  Map<String, String> get subCats => {'': '全部', 'spirit': '傳統酒・燒酒', 'winery': '葡萄酒・水果酒', 'brewery': '啤酒'};

  @override
  Map<String, String> get consentText => {
    'title': '註冊前請先確認',
    'k1': '蒐集項目',
    'v1': 'Google 帳號的電子郵件與帳號 id（姓名與大頭貼網址可能保存在登入服務中）',
    'k2': '用途',
    'v2': '登入・儲存收藏與行程・管理 AI 每日免費次數並防止濫用',
    'k3': '保存期間',
    'v3': '直到您要求刪除帳號為止（刪除後收藏、行程與使用紀錄也會一併刪除）',
    'full': '查看完整個人資料處理方針（韓文）',
    'agree': '（必填）我同意蒐集與使用個人資料。',
    'adult': '（必填）我已年滿 14 歲。',
    'note': '即使不同意，不需登入的功能仍可使用。',
    'no': '不同意',
    'yes': '同意並繼續使用 Google 登入',
    'logout': '登出',
  };

  @override
  Map<String, String> get translateText => {
    'title': '濟州話翻譯',
    'hint': '輸入濟州話可譯成標準韓語、英語、中文；輸入標準韓語、英語或中文則譯成濟州話。若出現下方詞典中的詞，也會一併告知。',
    'place': '例：혼저 옵서예. 삼춘 어디 감수광? / 歡迎光臨，您要去哪裡？',
    'btn': '翻譯',
    'loading': '翻譯中…',
    'std': '標準韓語',
    'jeju': '濟州話',
    'en': 'English',
    'zh': '中文（繁體）',
    'estimate': '此為 AI 推測的翻譯，可能有誤。正確詞義請以下方詞典的出處為準。',
    'matched': '詞典中的詞',
    'mock': '模擬模式：並非真正的 AI，僅依詞典大致解釋。',
    'bad': '請輸入文字（最多 500 字）。',
    'notReady': '翻譯功能尚未準備好。',
    'down': '無法連線到 AI 伺服器，請稍後再試。',
    'offline': '無法連線到伺服器。',
    'mic': '🎤 說話',
    'micStop': '⏹ 結束',
    'sec': ' 秒',
    'listening': '正在聽取並翻譯…',
    'voiceNote': '🎤 語音會傳送到 Google AI 伺服器進行翻譯，不會儲存在我們的伺服器。最長 30 秒，與文字翻譯共用每日免費次數。',
    'heard': '已依聽到的內容填入上方欄位。若有誤，請修改後按「翻譯」。',
    'micDenied': '無法使用麥克風。請在設定中允許使用麥克風。',
    'noVoice': '沒有聽清楚。請在安靜的地方再說一次。',
    'voiceLong': '錄音太長，請控制在 30 秒內。',
  };

  @override
  Map<String, String> get mapText => {
    'link': '🗺️ 3D 地圖檢視', 'title': '耽羅 3D 地圖', 'all': '全部',
    'k_brewery': '釀酒處', 'k_museum': '酒類博物館', 'k_food': '餐廳', 'k_myth': '神話', 'k_history': '歷史', 'k_citrus': '橘子園',
    'count': '去過 {n} / {total}', 'hint': '點選圖釘看資訊・✓ = 去過・虛線 = 大略位置',
    'mark': '✓ 我去過了', 'unmark': '去過（取消）', 'needLogin': '使用 Google 登入後，可將去過的地方存到帳號。', 'login': '使用 Google 登入', 'noLogin': '尚未設定登入，無法儲存標記。',
    'addr': '地址', 'approx': '大略位置', 'hours': '時間', 'tel': '電話', 'visit': '參訪', 'best': '代表', 'openMap': '地圖 App', 'src': '出處',
    'empty': '此類別目前沒有地點。', 'libFail': '無法載入地圖工具。', 'saveFail': '儲存失敗，請稍後再試。',
    'loading': '正在載入地圖…', 'loadFail': '無法載入地點。', 'close': '關閉',
    'webNote': '3D 地圖請在手機 App 中查看。網頁版請按下方按鈕開啟網頁地圖。', 'webOpen': '在網頁開啟 3D 地圖',
  };

  @override
  Map<String, String> get dialectText => {
    'nav': '濟州語辭典',
    'title': '濟州語辭典：只有濟州才有的話',
    'lead': '新舊間・올레・숨비소리等濟州獨有的詞，依官方資料確認後解說。每張卡片附出處連結。',
    'search': '以濟州語・詞義搜尋（例：올레、고구마）',
    'all': '全部',
    'empty': '目前還沒有這個詞。',
    'std': '詞義',
    'src': '出處',
    'also': '其他寫法',
    'travelBtn': '🧳 旅遊濟州語',
    'travelTitle': '旅遊濟州語',
    'travelLead': '在景點、餐廳、問路時很適合試著說的話。每張卡片附出處連結。',
    'travelAll': '全部',
    'travelWhen': '使用時機',
    'license': '解說為依出處內容以我們的話重新撰寫，英文為我們自行翻譯。濟州特別自治道資料依公共 Nuri「標示出處」條件使用。',
  };

  @override
  Map<String, String> get brewSheet => {
        'address': '地址', 'tel': '電話', 'hours': '營業時間', 'spots': '附近景點', 'food': '附近餐廳',
        'autoNear': '更多附近景點', 'approx': '約 ', 'kmUnit': ' 公里', 'autoNote': '這是依直線距離從資料庫找出的景點，實際步行或車程可能不同。',
        'corkage': '尚未確認能否自帶酒水到餐廳，請先詢問餐廳。',
        'sources': '出處', 'koOnly': '酒廠資料僅提供韓文。', 'map': '在地圖上查看', 'close': '關閉',
        'unknown': '尚未確認',
        'tourHead': '🎟 導覽・體驗', 'price': '費用', 'schedule': '時間', 'duration': '時長', 'group': '人數', 'age': '年齡', 'language': '語言',
        'ask': '請至預約頁面確認', 'mail': '✉️ 英語導覽詢問信', 'source': '依據',
        'tourNote': '預約與付款在各預約網站進行。費用與時間可能變動，預約前請再確認。飲酒後請勿開車，請搭計程車或找代駕。',
        'minor': '未成年人需由監護人陪同管理。試飲與購買僅限滿19歲者，是否可試飲請依酒廠公告。', 'drink': '飲酒過量有害健康。飲酒後請勿開車。',
        'courseHead': '🗓 安排一日行程', 'courseLead': '選擇星期與導覽，就會依導覽時間前後排入景點與餐廳。',
        'courseTour': '導覽', 'courseNoTour': '不參加導覽，直接去', 'courseAt': '開始時間', 'courseGo': '查看行程', 'courseLoading': '排行程中…',
        'courseEmpty': '這一天無法排出行程。', 'courseOmit': '未能排入的地方', 'courseErr': '無法載入行程。',
        'courseTravel': '移動約 {n} 分', 'courseEstimate': 'ⓘ 時間皆為推估（移動以直線距離計算）。出發前請再確認營業時間。',
        'ck_spot': '景點', 'ck_meal': '用餐', 'ck_tour': '導覽', 'ck_taproom': '酒吧',
        'd_mon': '一', 'd_tue': '二', 'd_wed': '三', 'd_thu': '四', 'd_fri': '五', 'd_sat': '六', 'd_sun': '日',
      };

  @override
  String get brewHead => '🍶 釀酒的地方 — 實際確認過的地點';

  @override
  String get sampleHead => '📜 神話・酒・料理・景點範例';

  @override
  String brewChecked(String date) => '確認日期 $date';

  @override
  String count(int n) => '$n 筆';

  @override
  Map<String, String> get weathers => {
    'rain': '☔ 下雨天（室內釀酒廠・馬尾藻豬肉湯）',
    'wind': '🌬️ 颳風天（Yeongdeung Halmang・海岸）',
    'clear': '☀️ 晴天（寄生火山・海景）',
  };

  @override
  Map<String, (String, String)> get guides => {
    'transit': ('🚌 建議搭大眾運輸／計程車', '以品飲為主的地點，請改搭公車或計程車，不要開車。'),
    'delivery': ('📦 可現場購買・宅配', '開車的人可改買整瓶並宅配，不必現場品飲。'),
    'corkage': ('🍶 可自帶酒水／店內販售', '可帶到餐廳搭配，或在店內購買飲用。'),
  };

  @override
  String saveLabel(String name) => '將 $name 加入我的旅行清單';

  @override
  String courseOf(String deity) => '包含此項目的旅程：查看 $deity 路線 →';

  @override
  String myMaps(int n) => '🗺️ 在 Google 地圖一次查看 $n 個地點';

  @override
  String myMapsSkipped(int n) => '地圖網址最多放 10 個地點，已略過 $n 個。';

  @override
  String get noteLabel => 'STEP 4. 有什麼條件嗎？（選填）';

  @override
  String get notePlaceholder => '例）不能開車・只喝一兩杯・和父母同行・下雨天・3 天 2 夜';

  @override
  List<String> get noteChips => const ['不能開車', '只喝一兩杯', '和父母同行', '下雨天', '3 天 2 夜'];

  @override
  String get planLoading => '正在領取神諭… 守護神正在翻閱耽羅指南。';

  @override
  String get planRetry => '重試';

  @override
  String get aiNeedLogin => 'AI 功能需以 Google 登入，每天可免費使用 5 次。';

  @override
  String get aiLoginBtn => '以 Google 登入';

  @override
  String get aiLoginOff => '尚未設定登入，暫時無法使用 AI 功能。';

  @override
  String aiFree(int remaining, int limit) => '免費次數剩 $remaining/$limit 次';

  @override
  String get aiOwnKey => '正在使用我的 API 金鑰';

  @override
  String get aiFreeOut => '今天的免費次數已用完。';

  @override
  String get aiUseOwnKey => '用我的 Gemini API 金鑰繼續使用';

  @override
  String get acctLogin => '登入';

  @override
  String get acctSignedIn => '已登入帳號';

  @override
  String get acctKeySettings => '我的 AI 金鑰設定';

  @override
  String get aiLogin => 'AI 功能需要登入。';

  @override
  String get aiQuotaOut => '今天的免費次數已用完。可改用自己的金鑰，或明天再來。';

  @override
  String aiSlowDown(int seconds) => '請求太頻繁了，請在 $seconds 秒後再試。';

  @override
  String get aiBotCheck => '無法確認你是真人，請再試一次。';

  @override
  String get aiBlocked => '此網址無法使用 AI 功能。';

  @override
  String get planAgain => '重新選擇';

  @override
  String get oracleVoice => '今日神諭';

  @override
  String get ruleBadge => '簡易神諭・未使用 AI，以規則排出的行程';

  @override
  String dayLabel(int n) => 'DAY $n・時間表（CORE × LIGHT）';

  @override
  String get tastingDay => '有品飲的日子 — 請把車留下，改搭公車或計程車。';

  @override
  String get transitMaps => '🚌 查看當天大眾運輸路線';

  @override
  String get soberTitle => '🧃 給駕駛人的無酒精選擇';

  @override
  String skippedNote(int n) => '收藏中有 $n 個地點未排入行程（神話或時段不足）。';

  @override
  String get seeOracleCourse => '查看守護神路線與護照';

  @override
  String get notePrivacy => '在 STEP 4 寫下句子，AI 會讀懂並排出行程（使用 1 次免費額度）。請勿輸入姓名、聯絡方式等個人資料。';

  @override
  String get appliedLabel => '已這樣反映';

  @override
  String get assumeLabel => '我們這樣假設';

  @override
  String get oraclePairing => '適合搭配的酒';

  @override
  String get buyOnly => '開車的日子，改為購買・宅配，不試飲';

  @override
  String dayTab(int n) => 'Day $n';

  @override
  String get mockBadge => '模擬模式・未使用 AI，以關鍵字理解的結果';

  @override
  String get devTitle => '開發用・條件 JSON 與原始回應';

  @override
  String get myPlanBtn => '✨ 用我的耽羅清單排行程';

  @override
  String get myPlanNote => '只用你 ☆ 收藏的地點排路線，也會參考 AI 神諭規劃分頁 STEP 4 的條件。';

  @override
  String ingLabel(String key) => switch (key) {
    'pork' => '🐖 豬肉',
    'seafood' => '🦐 海鮮・海藻',
    'buckwheat' => '🌾 蕎麥',
    _ => key,
  };

  @override
  String ingAlcohol(int abv) => '🍶 搭配酒款 約 $abv 度';

  @override
  String ingAbv(int n) => '🍶 酒精度 約 $n 度';
}

class _En extends TamraStrings {
  const _En();

  @override
  TamraLang get lang => TamraLang.en;

  @override
  String get notice =>
      'A learning project — not an official guide. Directions and shop details are examples; please check before you go.';

  @override
  String get navBrand => 'Our Story';

  @override
  String get navOracle => 'AI Oracle Planner';

  @override
  String get navTour => 'Myth × Hot-spot Tours';

  @override
  String get navDecoder => 'Menu Decoder';

  @override
  String get navArchive => 'TAMRA Guide';

  @override
  String get navPassport => 'Spirit Passport';

  @override
  String get heroBadge =>
      'European winery terroir × Jeju’s 18,000 myths — a gastronomy curation';

  @override
  String get heroTitle1 => 'Drink the Spirits of Gods,';

  @override
  String get heroTitle2 => 'Walk the Legends';

  @override
  String get ctaOracle => 'Find my guardian deity & spirit';

  @override
  String get ctaTour => 'Browse Myth × Hot-spot tours';

  @override
  String get philoTitle => 'Why ‘TAMRA’ — and why terroir?';

  @override
  String get oracleTitle => 'Today’s Oracle: your guardian deity & spirit';

  @override
  String get oracleLead =>
      'Pick three preferences and tell us what you need — a Jeju deity speaks an oracle and plans a course from the TAMRA Guide.';

  @override
  String get oracleBtn => 'Get my AI oracle course';

  @override
  String get need => 'Please choose all three.';

  @override
  String get resultDeity => 'Your guardian deity';

  @override
  String get resultSpirit => 'Your spirit';

  @override
  String get paceDeep =>
      'Suggested pace: give the brewery tour and local pairing plenty of time.';

  @override
  String get paceBalance =>
      'Suggested pace: slot one Light stop between the two Core stops.';

  @override
  String get seeCourse => 'See this course';

  @override
  String get retry => 'Choose again';

  @override
  String get retryLoad => 'Try again';
  @override
  String get filterLabel => 'Filters';
  @override
  String get prevPage => 'Previous page';
  @override
  String get nextPage => 'Next page';
  @override
  String get lastPage => 'Last page';
  @override
  String pageLabel(int n) => 'Page $n';

  @override
  String get resultNote =>
      'Your landscape picks the course and your flavor picks the spirit. (Simple rules — no AI call)';

  @override
  String get tourTitle => 'Myth & Brewery (Core) × Hot spots (Light) tours';

  @override
  String get tourLead =>
      'Between deep brewery tastings and local food, we placed trendy cafés and desserts for a journey without fatigue.';

  @override
  String get legendCore => 'Core (myth · brewing · pairing)';

  @override
  String get legendLight => 'Light (cafés · refresh)';

  @override
  String get mythNarr => 'Myth Narrative';

  @override
  String get spiritTerroir => 'Signature spirit & terroir';

  @override
  String get sweetness => 'Sweet';

  @override
  String get acidity => 'Acidity';

  @override
  String get body => 'Body';

  @override
  String get lmBtn => 'Google Maps pin & last-mile guide card';

  @override
  String get itinTitle => 'RECOMMENDED DAY ITINERARY (CORE × LIGHT)';

  @override
  String get noDrive => 'Never drink and drive. On tasting days, leave the car behind and take a bus or taxi. Even after one glass, don’t get behind the wheel.';

  @override
  String get coreKind => 'CORE · Myth & Food';

  @override
  String get lightKind => 'LIGHT · Hot-spot refresh';

  @override
  String get placesTitle => 'Places on this course';

  @override
  String get itin1 => 'Brewery tour & tasting';

  @override
  String get itin2 => 'Local pairing meal';

  @override
  String get itin3 => 'Refresh';

  @override
  String get lmTitle => 'Last-mile guide card';

  @override
  String get walk => 'Walking from the bus stop';

  @override
  String get photoSoon => 'Photo coming';

  @override
  String get taxiTitle => 'Show this to your taxi driver';

  @override
  String get taxiBtn => 'Open the driver card';

  @override
  String get mapBtn => 'Open in Google Maps';

  @override
  String get taxiFor => 'Please show this screen to the driver';

  @override
  String get meaningLabel => 'Meaning';

  @override
  String get close => 'Close';

  @override
  String get decTitle => 'Storytelling Menu Decoder';

  @override
  Map<String, String> get scanText => {
        'hint': 'Snap a restaurant menu and AI reads the dish names and prices for you. (Photos are not stored)',
        'camera': '📷 Snap a menu', 'gallery': '🖼️ Choose a photo', 'loading': 'Decoding the oracle…', 'again': 'Retake',
        'food': 'This looks like a food photo, so we guessed the dish. Please pick the right one.', 'notThis': 'None of these',
        'unknown': 'This dish isn’t in the TAMRA dictionary yet', 'original': 'Recognized text', 'onMenu': 'As written on the menu',
        'order': '🗨️ Order card', 'mock': 'Mock result · sample menu, no AI used', 'noPrice': 'no price',
        'retake': 'Please retake the menu photo', 'tooLarge': 'The photo is too large. Please retake it.',
        'notReady': 'Menu decoding isn’t ready yet.', 'aiDown': 'Couldn’t reach the AI server. Please try again shortly.',
        'offline': 'Can’t reach the server.', 'badPhoto': 'Can’t open this photo. Please try another one.',
      };

  @override
  String scanSummary(int matched, int confirm, int unknown) => '✅ Matched $matched · 🤔 Check $confirm · ❌ Not in dictionary $unknown';

  @override
  String scanMaybe(String name) => 'Is it $name?';

  @override
  String get decLead =>
      'For travelers baffled when ‘Mom-guk’ becomes ‘Body Soup’, we explain each dish’s origin and spirit pairing — with an order card you can show at the restaurant.';

  @override
  String get wrongTag => 'machine mistranslation';

  @override
  String get storyLabel => 'Origin story';

  @override
  String get pairLabel => 'Pairing';

  @override
  String get orderBtn => 'Show to staff (Point & Order)';

  @override
  String get orderFor => 'Please show this screen to the staff';

  @override
  String get passTitle => 'TAMRA Spirit-God Digital Passport';

  @override
  String get passLead =>
      'Tap each place you visit to stamp it. Collect all three to unlock the ‘Honorary Spirit-God of Jeju’ badge. (Learning simulation — no real rewards)';

  @override
  String get collected => 'Collected';

  @override
  String get stampDone => 'Visit verified';

  @override
  String get stampTodo => 'Tap to verify visit (simulation)';

  @override
  String get prize =>
      '🏅 You earned the ‘Honorary Spirit-God of Jeju’ badge! (learning simulation)';

  @override
  String get reset => 'Reset stamps';

  @override
  String get footerTag =>
      'A Jeju gastronomy & traditional-spirit tour curation that infuses the myths and terroir of the ancient Tamra kingdom into a glass';

  @override
  String get footer1 =>
      'Drinking too much harms your health. Never drive after drinking.';

  @override
  String get footer2 =>
      'Traditional Chinese and English translations have not been reviewed by native speakers. Shop names are examples; opening status not verified.';

  @override
  String get archiveTitle => 'TAMRA Guide: myths · spirits · food · places';

  @override
  String get archiveLead =>
      '20 sample items loaded from the server (/tamra/items). Filter by category and course.';

  @override
  String get catAll => 'All';

  @override
  String get courseAll => 'All courses';

  @override
  String get loading => 'Loading from the server…';

  @override
  String get loadError => 'Can’t reach the server.';

  @override
  String get empty => 'No items match.';

  @override
  String get photo => 'Photo';

  @override
  String get map => 'View on map';

  @override
  String get sourcePublic => 'Public data';

  @override
  String get sourceSample => 'Sample';

  @override
  String get weatherAll => 'Any weather';

  @override
  String get weatherHint => 'Pick by today’s weather';

  @override
  String get guideNote =>
      'Badges are sample values — please check with the shop before you go.';

  @override
  String get save => '☆ Save';

  @override
  String get saved => '★ Saved';

  @override
  String get more => 'See also';

  @override
  String get pairWith => 'Goes well with';

  @override
  String get myBtn => 'My Trip List';

  @override
  String get myTitle => '★ My Tamra List';

  @override
  String get myLead =>
      'Places you ‘☆ Save’ in the guide gather here. Stored only on this device.';

  @override
  String get myEmpty => 'Nothing saved yet. Tap ‘☆ Save’ on a guide card.';

  @override
  String get myMapsNote =>
      'Spirits and dishes without coordinates are searched by name — confirm the actual shop on the map. Myths link to their course card instead of the map.';

  @override
  String get myClear => 'Clear list';

  @override
  String get myRemove => 'Remove';

  @override
  String get myTaxi => '🚕 Driver card';

  @override
  String get myOrder => '🗨️ Order card';

  @override
  String get myCourse => '📍 Course & guide card';

  @override
  String get ingNote =>
      'Ingredients and ABV are examples. If you have allergies or dietary limits, please ask the staff.';

  @override
  String get souvenirBtn => '📜 Make my Tamra Spirit Record';

  @override
  String get souvenirTitle => 'My Tamra Spirit Record';

  @override
  String get souvenirLead =>
      'Keep the myths and spirits you visited as one vertical card.';

  @override
  String get souvenirStamps => 'Stamps collected';

  @override
  String get souvenirList => 'My Tamra List';

  @override
  String get souvenirNone => '(none)';

  @override
  String get coupon =>
      'Coupon TAMRA-SPIRIT · 10% off tastings at partner breweries (learning simulation — no real discount)';

  @override
  String get souvenirSaveHint =>
      'Take a screenshot to keep it after your trip.';

  @override
  List<(String, bool)> get heroLeadParts => [
    ('We don’t just mix something into a drink. We ', false),
    ('infuse', true),
    (' the myths of ', false),
    ('TAMRA', true),
    (
      ', the ancient sea kingdom, the winds of a volcanic island and its people’s stories into a single glass of traditional spirit.',
      false,
    ),
  ];

  @override
  List<(String, String)> get philo => [
    (
      'Not a mix — an infusion of stories',
      'Not the casual image of adding something to a drink, but layering volcanic bedrock water, millet, tangerines and Jeju’s myths into the glass.',
    ),
    (
      'European Terroir & Tasting, reimagined',
      'Not drinking to get drunk — savoring the flavor notes of basalt soil and sea wind, paired with local food on a gastronomy tour.',
    ),
    (
      'Fixing travelers’ three bottlenecks (story · wayfinding · menu)',
      'Last-mile directions where Google Maps breaks off, and a story-driven Menu Decoder that corrects mistranslations like ‘Body Soup’.',
    ),
  ];

  @override
  List<OracleStep> get steps => [
    OracleStep('STEP 1. Which flavor draws you in?', [
      OracleOption(
        'citrus',
        'Bright citrus & fruit',
        'Lively acidity, smooth finish',
      ),
      OracleOption(
        'grain',
        'Nutty, clean grain & cheongju',
        'Deep savoriness of millet and nuruk',
      ),
      OracleOption(
        'nutty',
        'Nutty, dry distilled spirit',
        'Buckwheat & barley with a long finish',
      ),
    ]),
    OracleStep('STEP 2. Which Jeju landscape calls you now?', [
      OracleOption(
        'east',
        'Emerald east coast & wind',
        'Gujwa · Gimnyeong · Seongsan',
      ),
      OracleOption(
        'halla',
        'Hallasan foothills & mid-mountains',
        'Seogwipo · Pyoseon · Seongeup',
      ),
      OracleOption(
        'west',
        'Stylish west coast & oreum',
        'Aewol · Hallim · Saebyeol Oreum',
      ),
    ]),
    OracleStep('STEP 3. Choose your travel pace.', [
      OracleOption(
        'deep',
        'Deep brewery & local food (Core)',
        'Focus on brewery tours and food pairing',
      ),
      OracleOption(
        'balance',
        'Myth tour + trendy cafés (Core × Light)',
        'Deep stories balanced with desserts and photo spots',
      ),
    ]),
  ];

  @override
  String alsoTry(String spirit) =>
      'For the flavor you picked, don’t miss $spirit too.';

  @override
  String orderMeaning(String korean) => 'This card orders “$korean”.';

  @override
  List<String> get stampKinds => [
    'STAMP 01 · Brewery',
    'STAMP 02 · Pairing restaurant',
    'STAMP 03 · Refresh spot',
  ];

  @override
  Map<String, String> get cats => {
    'myth': 'Myths',
    'spirit': 'Spirits',
    'food': 'Local food',
    'place': 'Places',
  };

  @override
  Map<String, String> get kinds => {'traditional': 'Traditional', 'soju': 'Soju', 'beer': 'Beer', 'fruit': 'Fruit wine', 'wine': 'Wine'};

  @override
  Map<String, String> get placeTypes => {'maker': 'Distillery', 'winery': 'Winery', 'brewery': 'Brewery'};

  @override
  Map<String, String> get brewStatus => {'open': 'Open (checked)', 'check': 'Check before visiting', 'private': 'Not open to walk-ins'};

  @override
  Map<String, String> get brewFacts => {'tour': 'Tour', 'tasting': 'Tasting', 'buy': 'Buy'};

  @override
  String get catMaker => 'Makers';

  @override
  Map<String, String> get subCats => {'': 'All', 'spirit': 'Traditional · Soju', 'winery': 'Wine · Fruit wine', 'brewery': 'Beer'};

  @override
  Map<String, String> get consentText => {
    'title': 'Please check before signing up',
    'k1': 'What we collect',
    'v1': 'Your Google account email and account id (name and profile-photo URL may be kept by the sign-in service)',
    'k2': 'Why',
    'v2': 'Sign-in · saving favorites and plans · managing the daily free AI uses and preventing abuse',
    'k3': 'How long',
    'v3': 'Until you ask us to delete your account (favorites, plans and usage records are deleted with it)',
    'full': 'Read the full privacy policy (Korean)',
    'agree': '(Required) I agree to the collection and use of my personal data.',
    'adult': '(Required) I am 14 or older.',
    'note': 'Features that don’t need sign-in still work if you decline.',
    'no': 'Decline',
    'yes': 'Agree and continue with Google',
    'logout': 'Sign out',
  };

  @override
  Map<String, String> get translateText => {
    'title': 'Jeju dialect translator',
    'hint': 'Type Jeju dialect to get standard Korean, English and Chinese — or type standard Korean, English or Chinese to get the Jeju version. Dictionary words that appear are pointed out too.',
    'place': 'e.g. 혼저 옵서예. 삼춘 어디 감수광? / Welcome, where are you going?',
    'btn': 'Translate',
    'loading': 'Translating…',
    'std': 'Standard Korean',
    'jeju': 'Jeju dialect',
    'en': 'English',
    'zh': '中文 (Traditional)',
    'estimate': 'This is an AI estimate and may be wrong. Check the dictionary sources below for exact meanings.',
    'matched': 'Dictionary words',
    'mock': 'Mock mode: not a real AI — a rough gloss from dictionary words.',
    'bad': 'Please enter some text (up to 500 characters).',
    'notReady': 'Translation isn’t ready yet.',
    'down': 'Couldn’t reach the AI server. Please try again in a moment.',
    'offline': 'Can’t reach the server.',
    'mic': '🎤 Speak',
    'micStop': '⏹ Stop',
    'sec': 's',
    'listening': 'Listening and translating…',
    'voiceNote': '🎤 Your voice is sent to Google’s AI servers for translation and is not stored on our server. Up to 30 s; counts toward the same daily free uses as text.',
    'heard': 'Filled in above as heard. If it’s wrong, fix it and press Translate.',
    'micDenied': 'Can’t use the microphone. Please allow microphone access in Settings.',
    'noVoice': 'Couldn’t make out any speech. Please try again somewhere quiet.',
    'voiceLong': 'That recording is too long. Keep it under 30 seconds.',
  };

  @override
  Map<String, String> get mapText => {
    'link': '🗺️ View on 3D map', 'title': 'TAMRA 3D Map', 'all': 'All',
    'k_brewery': 'Breweries', 'k_museum': 'Liquor museums', 'k_food': 'Restaurants', 'k_myth': 'Myth', 'k_history': 'History', 'k_citrus': 'Tangerine farms',
    'count': 'Visited {n} / {total}', 'hint': 'Tap a pin for details · ✓ = visited · dashed = approximate spot',
    'mark': '✓ I’ve been here', 'unmark': 'Visited (undo)', 'needLogin': 'Sign in with Google to save visited places to your account.', 'login': 'Sign in with Google', 'noLogin': 'Sign-in isn’t set up, so marks can’t be saved.',
    'addr': 'Address', 'approx': 'approximate', 'hours': 'Hours', 'tel': 'Tel', 'visit': 'Visit', 'best': 'Signature', 'openMap': 'Map app', 'src': 'Source',
    'empty': 'No places of this kind yet.', 'libFail': 'Couldn’t load the map library.', 'saveFail': 'Couldn’t save. Please try again shortly.',
    'loading': 'Loading the map…', 'loadFail': 'Couldn’t load the places.', 'close': 'Close',
    'webNote': 'The 3D map is available in the phone app. On the web version, use the button below to open the web map.', 'webOpen': 'Open the 3D map on the web',
  };

  @override
  Map<String, String> get dialectText => {
    'nav': 'Jeju Dictionary',
    'title': 'Jeju Dictionary: words only Jeju has',
    'lead': 'Words like singugan, olle and sumbi-sori, checked against official sources and explained. Every card links its source.',
    'search': 'Search by Jeju word or meaning (e.g. olle, sweet potato)',
    'all': 'All',
    'empty': 'No matching word yet.',
    'std': 'Meaning',
    'src': 'Source',
    'also': 'Also written',
    'travelBtn': '🧳 Jeju for travelers',
    'travelTitle': 'Jeju for travelers',
    'travelLead': 'Handy words and phrases for sights, meals and asking the way. Every card links its source.',
    'travelAll': 'All',
    'travelWhen': 'When to use',
    'license': 'Explanations are our own wording of the sources, and the English lines are our translations. Jeju Province materials follow the KOGL ‘attribution’ condition.',
  };

  @override
  Map<String, String> get brewSheet => {
        'address': 'Address', 'tel': 'Phone', 'hours': 'Hours', 'spots': 'Nearby sights', 'food': 'Nearby food',
        'autoNear': 'More nearby', 'approx': '~', 'kmUnit': ' km', 'autoNote': 'Found by straight-line distance, so walking or driving time may differ.',
        'corkage': 'BYOB (corkage) not checked — ask the restaurant first.',
        'sources': 'Sources', 'koOnly': 'Brewery details are in Korean only.', 'map': 'Open in map', 'close': 'Close',
        'unknown': 'Not checked',
        'tourHead': '🎟 Tours & experiences', 'price': 'Price', 'schedule': 'Times', 'duration': 'Length', 'group': 'Group', 'age': 'Age', 'language': 'Language',
        'ask': 'Check on the booking page', 'mail': '✉️ Email to ask for an English tour', 'source': 'Source',
        'tourNote': 'Booking and payment happen on each booking site. Prices and times can change, so check again before you book. If you drink, don’t drive — take a taxi or a designated driver.',
        'minor': 'Minors need a guardian’s supervision. Tasting and buying are for ages 19 and over only; follow each brewery’s tasting rules.', 'drink': 'Drinking too much harms your health. Never drive after drinking.',
        'courseHead': '🗓 Plan a day', 'courseLead': 'Pick a day and a tour — we’ll fit sights and meals around the tour time.',
        'courseTour': 'Tour', 'courseNoTour': 'Just drop in (no tour)', 'courseAt': 'Start time', 'courseGo': 'Show plan', 'courseLoading': 'Planning…',
        'courseEmpty': 'No plan can be made for this day.', 'courseOmit': 'Left out', 'courseErr': 'Couldn’t load the plan.',
        'courseTravel': '~{n} min travel', 'courseEstimate': 'ⓘ All times are estimates (travel is based on straight-line distance). Check opening hours before you go.',
        'ck_spot': 'Sight', 'ck_meal': 'Meal', 'ck_tour': 'Tour', 'ck_taproom': 'Taproom',
        'd_mon': 'Mon', 'd_tue': 'Tue', 'd_wed': 'Wed', 'd_thu': 'Thu', 'd_fri': 'Fri', 'd_sat': 'Sat', 'd_sun': 'Sun',
      };

  @override
  String get brewHead => '🍶 Where it’s made — real places we checked';

  @override
  String get sampleHead => '📜 Myth · spirit · food · place samples';

  @override
  String brewChecked(String date) => 'Checked $date';

  @override
  String count(int n) => '$n items';

  @override
  Map<String, String> get weathers => {
    'rain': '☔ Rainy day (indoor breweries · Mom-guk)',
    'wind': '🌬️ Windy day (Yeongdeung · coast)',
    'clear': '☀️ Clear day (oreum · sea views)',
  };

  @override
  Map<String, (String, String)> get guides => {
    'transit': (
      '🚌 Take a bus/taxi',
      'Tasting is the point here — leave the car and take a bus or taxi.',
    ),
    'delivery': (
      '📦 Buy on site · delivery',
      'Driving? Buy a bottle instead of tasting and have it shipped.',
    ),
    'corkage': (
      '🍶 Corkage OK / sold in-store',
      'Bring it to a restaurant for pairing, or buy and drink it in-store.',
    ),
  };

  @override
  String saveLabel(String name) => 'Save $name to my trip list';

  @override
  String courseOf(String deity) => 'On this journey: see the $deity course →';

  @override
  String myMaps(int n) => '🗺️ Open all $n in Google Maps';

  @override
  String myMapsSkipped(int n) =>
      'Map links hold up to 10 places, so $n were left out.';

  @override
  String get noteLabel => 'STEP 4. Anything we should know? (optional)';

  @override
  String get notePlaceholder => 'e.g. I can’t drive · only a glass or two · with my parents · rainy day · 3 days';

  @override
  List<String> get noteChips => const ['I can’t drive', 'only a glass or two', 'with my parents', 'rainy day', '3 days'];

  @override
  String get planLoading => 'Receiving the oracle… the deity is searching the guide.';

  @override
  String get planRetry => 'Try again';

  @override
  String get aiNeedLogin => 'AI features need a Google sign-in — 5 free uses a day.';

  @override
  String get aiLoginBtn => 'Sign in with Google';

  @override
  String get aiLoginOff => 'Sign-in isn’t set up yet, so AI features are unavailable.';

  @override
  String aiFree(int remaining, int limit) => '$remaining/$limit free uses left';

  @override
  String get aiOwnKey => 'Using my own API key';

  @override
  String get aiFreeOut => 'You’ve used all of today’s free uses.';

  @override
  String get aiUseOwnKey => 'Keep going with my Gemini API key';

  @override
  String get acctLogin => 'Sign in';

  @override
  String get acctSignedIn => 'Signed in as';

  @override
  String get acctKeySettings => 'My AI key settings';

  @override
  String get aiLogin => 'AI features need a sign-in.';

  @override
  String get aiQuotaOut => 'You’ve used all of today’s free uses. Continue with your own key, or come back tomorrow.';

  @override
  String aiSlowDown(int seconds) => 'Too many requests. Please try again in $seconds seconds.';

  @override
  String get aiBotCheck => 'We couldn’t confirm you’re human. Please try again.';

  @override
  String get aiBlocked => 'AI features aren’t available from this address.';

  @override
  String get planAgain => 'Choose again';

  @override
  String get oracleVoice => 'Today’s oracle';

  @override
  String get ruleBadge => 'Simple oracle · planned by rules, without AI';

  @override
  String dayLabel(int n) => 'DAY $n · TIMETABLE (CORE × LIGHT)';

  @override
  String get tastingDay => 'Tasting day — leave the car and take a bus or taxi.';

  @override
  String get transitMaps => '🚌 Public transit route for this day';

  @override
  String get soberTitle => '🧃 Alcohol-free options for drivers';

  @override
  String skippedNote(int n) => '$n saved place(s) couldn’t fit into the plan (myths or no free slot).';

  @override
  String get seeOracleCourse => 'See the deity’s course & passport';

  @override
  String get notePrivacy => 'If you write in STEP 4, AI reads it and plans your course (uses 1 free use). Please don’t enter personal details like names or phone numbers.';

  @override
  String get appliedLabel => 'Reflected';

  @override
  String get assumeLabel => 'Assumed';

  @override
  String get oraclePairing => 'Pairs with';

  @override
  String get buyOnly => 'You’re driving — buy or ship it home instead of tasting';

  @override
  String dayTab(int n) => 'Day $n';

  @override
  String get mockBadge => 'Mock mode · understood by keywords, no AI used';

  @override
  String get devTitle => 'Dev only · conditions JSON and raw responses';

  @override
  String get myPlanBtn => '✨ Plan a course from My Tamra List';

  @override
  String get myPlanNote => 'Uses only the places you ☆ saved, plus the STEP 4 notes in the AI Oracle Planner tab.';

  @override
  String ingLabel(String key) => switch (key) {
    'pork' => '🐖 Pork',
    'seafood' => '🦐 Seafood · seaweed',
    'buckwheat' => '🌾 Buckwheat',
    _ => key,
  };

  @override
  String ingAlcohol(int abv) => '🍶 Paired drink ~$abv% ABV';

  @override
  String ingAbv(int n) => '🍶 ~$n% ABV';
}
