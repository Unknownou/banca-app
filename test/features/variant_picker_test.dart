import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/features/product/widgets/variant_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the buyer chooses size and colour apart', (tester) async {
    String? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VariantPicker(
            variants: const [
              ProductVariant(name: '40 · Preto', stock: 2),
              ProductVariant(name: '41 · Azul', stock: 1),
              ProductVariant(name: '42 · Preto', stock: 0),
            ],
            onChanged: (v) => chosen = v,
          ),
        ),
      ),
    );
    await tester.tap(find.text('40'));
    await tester.pump();
    expect(chosen, isNull);
    await tester.tap(find.text('Preto'));
    await tester.pump();
    expect(chosen, '40 · Preto');
    // a new size drops a colour it does not come in
    await tester.tap(find.text('41'));
    await tester.pump();
    expect(chosen, isNull);
    await tester.tap(find.text('Azul'));
    await tester.pump();
    expect(chosen, '41 · Azul');
    final soldOut = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, '42'),
    );
    expect(soldOut.onSelected, isNull);
  });
}
