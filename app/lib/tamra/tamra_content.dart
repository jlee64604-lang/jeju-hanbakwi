// 탐라 화면의 고정 콘텐츠(코스 · 메뉴 · 주문 카드 재료). 웹 index.html 과 같은 글을 옮겨 둔 데이터입니다.
// 택시 카드와 주문 카드의 큰 글씨는 기사님·직원이 읽으므로 언제나 한국어만 씁니다.

enum TamraLang {
  ko('ko', 'ko', '한국어'),
  zhTw('zh-TW', 'zh', '繁體中文'),
  en('en', 'en', 'EN');

  const TamraLang(this.code, this.serverKey, this.label);

  /// 저장용 값
  final String code;

  /// 서버 글(ko·en·zh)에서 고를 키
  final String serverKey;

  /// 언어 버튼 글자
  final String label;

  /// 저장된 값이 없거나 모르는 값이면 한국어로 돌아갑니다.
  static TamraLang fromCode(String? code) {
    for (final lang in TamraLang.values) {
      if (lang.code == code) return lang;
    }
    return TamraLang.ko;
  }
}

class Tasting {
  const Tasting({
    required this.sweetness,
    required this.acidity,
    required this.body,
  });

  final int sweetness, acidity, body;
}

class CourseText {
  const CourseText({
    required this.deity,
    required this.theme,
    required this.short,
    required this.region,
    required this.myth,
    required this.spirit,
    required this.ingredients,
    required this.flavor,
    required this.food,
    required this.pairing,
    required this.place,
    required this.activity,
    required this.steps,
    this.taxiMeaning,
  });

  final String deity,
      theme,
      short,
      region,
      myth,
      spirit,
      ingredients,
      flavor,
      food,
      pairing,
      place,
      activity;
  final List<String> steps;

  /// 한국어에는 없고(기사님 문장은 TamraCourse.taxi), 다른 언어에만 있는 뜻풀이
  final String? taxiMeaning;
}

class TamraCourse {
  const TamraCourse({
    required this.id,
    required this.emoji,
    required this.glyph,
    required this.flavor,
    required this.scene,
    required this.mapQuery,
    required this.taxi,
    required this.tasting,
    required this.texts,
  });

  final String id, emoji, glyph, flavor, scene, mapQuery;

  /// 기사님께 보여 줄 한국어 문장
  final String taxi;
  final Tasting tasting;
  final Map<TamraLang, CourseText> texts;

  CourseText text(TamraLang lang) => texts[lang] ?? texts[TamraLang.ko]!;

  List<String> get stepsKo => texts[TamraLang.ko]!.steps;
}

const List<TamraCourse> tamraCourses = [
  TamraCourse(
    id: 'seolmundae',
    emoji: '⛰️',
    glyph: '創',
    flavor: 'grain',
    scene: 'halla',
    mapQuery: '성읍민속마을',
    taxi: '기사님, 서귀포 표선면 성읍민속마을 인근 로컬 양조장으로 모셔다 주세요.',
    tasting: Tasting(sweetness: 3, acidity: 2, body: 4),
    texts: {
      TamraLang.ko: CourseText(
        deity: '설문대할망',
        theme: '창조와 풍요',
        short: '서귀포·중산간',
        region: '서귀포 · 중산간 라인',
        myth: '거대한 몸으로 한라산과 360여 개 오름을 빚어낸 제주 창조·풍요의 여신.',
        spirit: '오메기술 & 고소리술',
        ingredients: '제주 차좁쌀, 화산암반수, 누룩',
        flavor: '구수한 곡물의 단맛과 화산암반수의 묵직하고 깔끔한 피니시',
        food: '몸국 & 돔베고기',
        pairing: '잔칫날 돼지 육수에 모자반을 넣어 끓인 의례 음식으로, 맑은 약주·증류주가 육향을 깔끔하게 잡아 줍니다.',
        place: '보롬왓 & 서귀포 로컬 디저트 카페',
        activity: '계절 꽃밭 산책 후 메밀 라떼·메밀 크루아상으로 가벼운 리프레시',
        steps: [
          '버스 정류장 하차 후 돌담길 방향으로 50m 직진',
          '감귤밭 사잇길 붉은 지붕 표지판에서 우회전',
          '현무암 대문 안쪽 양조장 입구 도착',
        ],
      ),
      TamraLang.zhTw: CourseText(
        deity: 'Seolmundae Halmang',
        theme: '創世與豐饒',
        short: '西歸浦・中山間',
        region: '西歸浦・中山間路線',
        myth: '以巨大身軀堆出漢拏山與三百六十多座寄生火山（오름）的濟州創世與豐饒女神。',
        spirit: 'Omegi 酒 與 Gosori 燒酒',
        ingredients: '濟州糯小米、火山岩盤水、麴',
        flavor: '穀物的香甜，搭配火山岩盤水帶來的厚實而俐落的尾韻',
        food: '馬尾藻豬肉湯 與 砧板白切肉',
        pairing: '宴席日以豬骨湯加入馬尾藻熬煮的儀式料理，清澈的藥酒或蒸餾酒能俐落地化解肉香的厚重。',
        place: 'Boromwat 與西歸浦在地甜點咖啡廳',
        activity: '漫步季節花田，再以蕎麥拿鐵、蕎麥可頌輕鬆充電',
        taxiMeaning: '司機您好，請載我到西歸浦表善面城邑民俗村附近的在地釀酒廠。',
        steps: ['公車站下車後，朝石牆小路直走 50 公尺', '在橘子園小路間的紅屋頂指示牌右轉', '穿過玄武岩大門，抵達釀酒廠入口'],
      ),
      TamraLang.en: CourseText(
        deity: 'Seolmundae Halmang',
        theme: 'Creation & Abundance',
        short: 'Seogwipo · Mid-mountain',
        region: 'Seogwipo · Mid-mountain line',
        myth: 'The giant goddess who shaped Hallasan and more than 360 oreum (volcanic cones) with her own body — Jeju’s mother of creation and abundance.',
        spirit: 'Omegi-sul & Gosori-sul',
        ingredients: 'Jeju glutinous millet, volcanic bedrock water, nuruk',
        flavor: 'Nutty grain sweetness with a weighty, clean finish from volcanic bedrock water',
        food: 'Mom-guk & Dombe-gogi',
        pairing: 'A ceremonial feast dish of pork broth simmered with gulfweed; a clear yakju or distilled spirit cleanly lifts the richness of the pork.',
        place: 'Boromwat & Seogwipo local dessert cafés',
        activity: 'Stroll the seasonal flower fields, then recharge with a buckwheat latte and croissant',
        taxiMeaning: 'Driver, please take me to the local brewery near Seongeup Folk Village, Pyoseon-myeon, Seogwipo.',
        steps: [
          'Get off at the bus stop and walk 50 m straight toward the stone-wall lane',
          'Turn right at the red-roof sign between the tangerine orchards',
          'Arrive at the brewery entrance behind the basalt gate',
        ],
      ),
    },
  ),
  TamraCourse(
    id: 'yeongdeung',
    emoji: '🌊',
    glyph: '風',
    flavor: 'citrus',
    scene: 'east',
    mapQuery: '김녕 해안도로',
    taxi: '기사님, 구좌읍 김녕 해안도로 인근 감귤 와이너리로 부탁드립니다.',
    tasting: Tasting(sweetness: 4, acidity: 5, body: 2),
    texts: {
      TamraLang.ko: CourseText(
        deity: '영등할망',
        theme: '바람과 바다',
        short: '구좌·김녕·성산',
        region: '동부 해안 (구좌 · 김녕 · 성산)',
        myth: '음력 2월 바람을 타고 제주에 와서 씨앗과 해산물의 풍요를 안겨 주고 떠나는 바람의 여신.',
        spirit: '제주 감귤 와인 & 한라봉 증류주',
        ingredients: '제주 온주감귤, 한라봉, 해풍 맞은 과실',
        flavor: '비 온 뒤 곶자왈의 상쾌함과 바다 바람을 머금은 시트러스 아로마',
        food: '옥돔구이 & 성게미역국',
        pairing: '바다의 감칠맛과 담백한 흰살생선에 산뜻한 감귤 발효주의 산미가 완벽한 마리아주를 이룹니다.',
        place: '김녕·구좌 바다 뷰 카페',
        activity: '에메랄드빛 바다와 풍력발전기를 배경으로 말차 크루아상·고구마 빵 티타임',
        steps: [
          '해안도로 정류장 하차 후 바다를 등지고 골목 진입',
          '해녀 탈의장 벽화 지나 100m 직진',
          '돌하르방 두 기가 서 있는 감귤 창고 개조 양조장 도착',
        ],
      ),
      TamraLang.zhTw: CourseText(
        deity: 'Yeongdeung Halmang',
        theme: '風與海',
        short: '舊左・金寧・城山',
        region: '東部海岸（舊左・金寧・城山）',
        myth: '農曆二月乘風來到濟州，帶來種子與海產豐收後離去的風之女神。',
        spirit: '濟州柑橘酒 與 漢拏峰蒸餾酒',
        ingredients: '濟州溫州蜜柑、漢拏峰、吹拂海風的果實',
        flavor: '雨後 Gotjawal 森林的清新，與飽含海風的柑橘香氣',
        food: '烤方頭魚 與 海膽海帶湯',
        pairing: '海洋的鮮味與清淡白肉魚，配上柑橘發酵酒的清爽酸度，形成完美的搭配。',
        place: '金寧・舊左海景咖啡廳',
        activity: '以翡翠色大海與風力發電機為背景，享用抹茶可頌與地瓜麵包下午茶',
        taxiMeaning: '司機您好，請載我到舊左邑金寧海岸道路附近的柑橘酒莊。',
        steps: [
          '在海岸道路站下車，背對大海走進巷子',
          '經過海女更衣室壁畫後直走 100 公尺',
          '抵達門口立著兩座石爺爺的柑橘倉庫改建釀酒廠',
        ],
      ),
      TamraLang.en: CourseText(
        deity: 'Yeongdeung Halmang',
        theme: 'Wind & Sea',
        short: 'Gujwa · Gimnyeong · Seongsan',
        region: 'East coast (Gujwa · Gimnyeong · Seongsan)',
        myth: 'The wind goddess who rides the winds to Jeju in the second lunar month, leaves seeds and the bounty of the sea, then departs.',
        spirit: 'Jeju Tangerine Wine & Hallabong Spirit',
        ingredients:
            'Jeju satsuma mandarin, Hallabong, fruit ripened in the sea breeze',
        flavor: 'Citrus aromas carrying the freshness of a gotjawal forest after rain and the sea wind',
        food: 'Grilled Okdom & Sea-urchin Seaweed Soup',
        pairing: 'The bright acidity of fermented tangerine wine meets ocean umami and delicate white fish — a perfect marriage.',
        place: 'Ocean-view cafés in Gimnyeong · Gujwa',
        activity: 'Tea time with matcha croissants and sweet-potato bread against an emerald sea and wind turbines',
        taxiMeaning: 'Driver, please take me to the tangerine winery near Gimnyeong Coastal Road in Gujwa-eup.',
        steps: [
          'Get off at the coastal-road stop and enter the alley with the sea at your back',
          'Pass the haenyeo changing-house mural and walk 100 m straight',
          'Arrive at the converted tangerine-warehouse brewery guarded by two dol hareubang',
        ],
      ),
    },
  ),
  TamraCourse(
    id: 'jacheongbi',
    emoji: '🌾',
    glyph: '穀',
    flavor: 'nutty',
    scene: 'west',
    mapQuery: '애월읍 새별오름',
    taxi: '기사님, 애월읍 중산간 메밀 양조장 체험관 앞으로 가 주세요.',
    tasting: Tasting(sweetness: 2, acidity: 3, body: 3),
    texts: {
      TamraLang.ko: CourseText(
        deity: '자청비',
        theme: '농경과 개척',
        short: '애월·한림',
        region: '서부 · 애월 · 한림 라인',
        myth: '금기와 시련을 스스로 이겨 내고 하늘에서 오곡의 씨앗을 가져온 주체적인 농경의 여신.',
        spirit: '제주 메밀 소주 & 보리 막걸리',
        ingredients: '제주 메밀, 겉보리, 허브',
        flavor: '고소한 메밀의 견과류 향과 허브의 은은한 여운',
        food: '제주 흑돼지 구이 & 빙떡',
        pairing: '메밀전병에 무채를 말아 낸 빙떡과 흑돼지의 풍미를 구수한 메밀 증류주가 깔끔하게 정리합니다.',
        place: '애월·한림 감성 건축 카페',
        activity: '한라봉·우도 땅콩 도넛과 스페셜티 커피로 트렌디한 제주 무드 즐기기',
        steps: [
          '읍면순환버스 정류장 하차 후 오름 방향 80m 이동',
          '삼나무 숲길 입구 안내판에서 좌회전',
          '전통 옹기들이 놓인 양조장 마당 도착',
        ],
      ),
      TamraLang.zhTw: CourseText(
        deity: 'Jacheongbi',
        theme: '農耕與開拓',
        short: '涯月・翰林',
        region: '西部・涯月・翰林路線',
        myth: '憑自己的力量克服禁忌與考驗，從天上帶回五穀種子的自主農耕女神。',
        spirit: '濟州蕎麥燒酒 與 大麥馬格利',
        ingredients: '濟州蕎麥、帶殼大麥、香草',
        flavor: '蕎麥的堅果香氣與香草淡淡的餘韻',
        food: '烤濟州黑豬肉 與 蕎麥蘿蔔捲餅',
        pairing: '以蕎麥煎餅捲入蘿蔔絲的捲餅與黑豬肉的濃郁風味，由香醇的蕎麥蒸餾酒俐落收尾。',
        place: '涯月・翰林建築感咖啡廳',
        activity: '以漢拏峰、牛島花生甜甜圈與精品咖啡，感受時下濟州氛圍',
        taxiMeaning: '司機您好，請載我到涯月邑中山間的蕎麥釀酒體驗館門口。',
        steps: [
          '在邑面循環公車站下車，朝寄生火山方向走 80 公尺',
          '在杉木林步道入口的指示牌左轉',
          '抵達擺滿傳統甕缸的釀酒廠庭院',
        ],
      ),
      TamraLang.en: CourseText(
        deity: 'Jacheongbi',
        theme: 'Farming & Pioneering',
        short: 'Aewol · Hallim',
        region: 'West · Aewol · Hallim line',
        myth: 'The self-determined goddess of farming who overcame taboos and trials on her own and brought the seeds of the five grains down from heaven.',
        spirit: 'Jeju Buckwheat Soju & Barley Makgeolli',
        ingredients: 'Jeju buckwheat, hulled barley, herbs',
        flavor: 'Nutty buckwheat aroma with a gentle herbal finish',
        food: 'Grilled Jeju Black Pork & Bing-tteok',
        pairing: 'A nutty buckwheat spirit neatly rounds off bing-tteok — buckwheat crepes rolled around radish — and rich black pork.',
        place: 'Design-architecture cafés in Aewol · Hallim',
        activity: 'Soak up the trendy Jeju mood with Hallabong and Udo-peanut doughnuts and specialty coffee',
        taxiMeaning: 'Driver, please take me to the buckwheat brewery experience center in the mid-mountain area of Aewol-eup.',
        steps: [
          'Get off at the town circular-bus stop and walk 80 m toward the oreum',
          'Turn left at the sign at the entrance of the cedar forest path',
          'Arrive at the brewery yard lined with traditional onggi jars',
        ],
      ),
    },
  ),
];

TamraCourse? courseById(String? id) {
  for (final course in tamraCourses) {
    if (course.id == id) return course;
  }
  return null;
}

class DishText {
  const DishText({
    required this.proper,
    required this.story,
    required this.pairing,
  });

  final String proper, story, pairing;
}

class TamraDish {
  const TamraDish({
    required this.korean,
    required this.romanized,
    required this.wrong,
    required this.texts,
  });

  final String korean, romanized, wrong;
  final Map<TamraLang, DishText> texts;

  DishText text(TamraLang lang) => texts[lang] ?? texts[TamraLang.ko]!;
}

const List<TamraDish> tamraDishes = [
  TamraDish(
    korean: '몸국',
    romanized: 'Mom-guk',
    wrong: 'Body Soup',
    texts: {
      TamraLang.ko: DishText(
        proper: '제주 모자반 돼지고기 국',
        story: '제주의 큰 잔칫날, 귀한 돼지를 삶은 육수에 바다 해조류인 ‘모자반(제주어로 몸)’을 넣어 끓인 전통 의례 음식입니다.',
        pairing: '15도 내외의 맑은 청주(오메기술)와 함께하면 묵직한 육향과 바다 내음이 조화를 이룹니다.',
      ),
      TamraLang.zhTw: DishText(
        proper: '濟州馬尾藻豬肉湯',
        story: '濟州盛大宴席的傳統儀式料理：以珍貴的豬肉熬成高湯，再加入海藻「馬尾藻」（濟州話稱為「몸」）燉煮而成。',
        pairing: '搭配約 15 度的清酒（Omegi 酒），厚實肉香與海潮氣息相得益彰。',
      ),
      TamraLang.en: DishText(
        proper: 'Jeju Gulfweed & Pork Broth',
        story: 'A ceremonial dish for Jeju’s great feast days: precious pork is boiled into a broth and simmered with mojaban gulfweed — called ‘mom’ in Jeju dialect.',
        pairing: 'Pair with a clear cheongju (Omegi-sul) of around 15% ABV — the rich pork and briny sea notes come together.',
      ),
    },
  ),
  TamraDish(
    korean: '돔베고기',
    romanized: 'Dombe-gogi',
    wrong: 'Cutting Board Meat',
    texts: {
      TamraLang.ko: DishText(
        proper: '나무 도마 수육',
        story: '‘돔베’는 도마의 제주어로, 갓 삶아 낸 흑돼지 수육을 나무 도마 위에서 바로 썰어 내어 따뜻함과 육즙을 지키는 방식입니다.',
        pairing: '고소리술(증류식 소주) 한 잔을 곁들이면 입안이 깔끔해집니다.',
      ),
      TamraLang.zhTw: DishText(
        proper: '木砧板白切黑豬肉',
        story: '「돔베」是濟州話的砧板。剛煮好的黑豬白切肉直接在木砧板上切片端上，保留溫度與肉汁。',
        pairing: '搭配一杯 Gosori 燒酒（蒸餾式燒酒），口中更加清爽。',
      ),
      TamraLang.en: DishText(
        proper: 'Jeju Boiled Pork on a Wooden Board',
        story: '‘Dombe’ means cutting board in Jeju dialect. Freshly boiled black pork is sliced right on the wooden board, keeping it warm and juicy.',
        pairing: 'A glass of gosori-sul (distilled soju) alongside leaves the palate clean.',
      ),
    },
  ),
  TamraDish(
    korean: '성게미역국',
    romanized: 'Seongge-miyeokguk',
    wrong: 'Sea Urchin Seaweed Water',
    texts: {
      TamraLang.ko: DishText(
        proper: '제주 성게 미역 맑은국',
        story: '해녀가 바다에서 갓 건져 올린 성게알과 미역을 넣어 맑게 끓인 국으로, 바람의 여신 영등할망이 안겨 주는 바다의 풍요를 담았습니다.',
        pairing: '산뜻한 감귤 발효주와 함께하면 바다의 감칠맛이 더 또렷해집니다.',
      ),
      TamraLang.zhTw: DishText(
        proper: '濟州海膽海帶湯',
        story: '以海女剛從海裡撈起的海膽卵與海帶熬煮的清湯，盛載風之女神 Yeongdeung Halmang 帶來的海洋豐饒。',
        pairing: '搭配清爽的柑橘發酵酒，海洋的鮮味更加鮮明。',
      ),
      TamraLang.en: DishText(
        proper: 'Jeju Sea Urchin & Seaweed Soup',
        story: 'A clear soup of sea-urchin roe and seaweed freshly gathered by haenyeo divers — the bounty of the sea brought by Yeongdeung Halmang, goddess of wind.',
        pairing: 'A bright fermented tangerine wine makes the ocean umami even clearer.',
      ),
    },
  ),
  TamraDish(
    korean: '빙떡',
    romanized: 'Bing-tteok',
    wrong: 'Ice Rice Cake',
    texts: {
      TamraLang.ko: DishText(
        proper: '제주 메밀 무채 전병',
        story: '메밀 반죽을 얇게 부쳐 삶은 무채를 돌돌 말아 낸 제주 향토 음식으로, 농경의 여신 자청비가 가져온 메밀 문화를 상징합니다.',
        pairing: '은은한 단맛의 보리 막걸리 또는 메밀 증류주와 잘 어울립니다.',
      ),
      TamraLang.zhTw: DishText(
        proper: '濟州蕎麥蘿蔔絲捲餅',
        story: '將蕎麥麵糊煎成薄餅，捲入燙熟蘿蔔絲的濟州鄉土料理，象徵農耕女神 Jacheongbi 帶來的蕎麥文化。',
        pairing: '適合搭配微甜的大麥馬格利或蕎麥蒸餾酒。',
      ),
      TamraLang.en: DishText(
        proper: 'Jeju Buckwheat Crepe with Radish',
        story: 'Thin buckwheat crepes rolled around boiled shredded radish — a Jeju dish that symbolizes the buckwheat culture brought by Jacheongbi, goddess of farming.',
        pairing: 'Goes well with gently sweet barley makgeolli or a buckwheat spirit.',
      ),
    },
  ),
];

/// 주문 카드에 붙일 재료 · 도수. 음식은 곁들이는 술의 도수(pairAbv), 술은 그 술의 도수(abv).
class OrderNote {
  const OrderNote({this.ing = const [], this.pairAbv, this.abv});

  final List<String> ing;
  final int? pairAbv;
  final int? abv;
}

const Map<String, OrderNote> orderNotes = {
  '몸국': OrderNote(ing: ['pork', 'seafood'], pairAbv: 15),
  '돔베고기': OrderNote(ing: ['pork'], pairAbv: 40),
  '성게미역국': OrderNote(ing: ['seafood'], pairAbv: 12),
  '빙떡': OrderNote(ing: ['buckwheat'], pairAbv: 6),
  '흑돼지 구이': OrderNote(ing: ['pork'], pairAbv: 40),
  '오메기술': OrderNote(ing: [], abv: 15),
  '고소리술': OrderNote(ing: [], abv: 40),
  '제주 감귤 와인': OrderNote(ing: [], abv: 12),
  '보리 막걸리': OrderNote(ing: [], abv: 6),
};

/// 주문 카드의 큰 글씨는 직원이 읽으므로 단위도 언제나 한국어입니다.
const Map<String, String> orderUnits = {'food': '인분', 'spirit': '병'};

const List<String> stepKeys = ['flavor', 'scene', 'pace'];

const Map<String, String> stepEmoji = {
  'citrus': '🍊',
  'grain': '🌾',
  'nutty': '🥃',
  'east': '🌊',
  'halla': '⛰️',
  'west': '🌅',
  'deep': '🍷',
  'balance': '☕',
};
