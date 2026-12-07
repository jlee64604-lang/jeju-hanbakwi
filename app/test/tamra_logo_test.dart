// TAMRA 로고 "병 속 한라산" — 크기 비율과 그림이 정해진 칸(웹 SVG 와 같은 좌표) 안에 있는지 확인합니다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/widgets/tamra_logo.dart';

void main() {
  testWidgets('높이를 주면 병 비율(70:132)로 폭이 정해진다', (tester) async {
    await tester.pumpWidget(const Center(child: TamraLogoMark(height: 132)));
    expect(tester.getSize(find.byType(TamraLogoMark)), const Size(70, 132));
  });

  test('술(한라산)은 병 안에, 병은 그림 칸 안에 있다', () {
    final bottle = TamraLogoPainter.bottle().getBounds();
    final liquid = TamraLogoPainter.liquid().getBounds();
    const box = Rect.fromLTWH(105, 40, 70, 132);
    expect(box.contains(bottle.topLeft) && box.contains(bottle.bottomRight - const Offset(.1, .1)), isTrue);
    expect(bottle.contains(liquid.topLeft) && liquid.bottom <= bottle.bottom, isTrue);
    expect(liquid.top, lessThan(120)); // 한라산 꼭대기가 병 몸통 위쪽까지 솟음
  });
}
