import 'package:banca_app/core/widgets/shimmer_loading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app(Widget child, {double escala = 1}) => MaterialApp(
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(escala)),
      child: c!,
    ),
    home: Scaffold(body: child),
  );

  testWidgets('o esqueleto mostra o número de linhas pedido, sem rodas', (
    t,
  ) async {
    await t.pumpWidget(app(const ListShimmer(count: 4)));

    expect(find.byType(ListItemShimmer), findsNWidgets(4));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('os leitores de ecrã ouvem "A carregar…" uma só vez', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Localizations.override(
            context: context,
            locale: const Locale('pt'),
            child: const Scaffold(body: ListShimmer(count: 5)),
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('A carregar…'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('em inglês o rótulo está traduzido', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(app(const ListShimmer(count: 5)));

    expect(find.bySemanticsLabel('Loading…'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('não rebenta com letra muito grande nem num ecrã estreito', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(app(const ListShimmer(), escala: 2));

    expect(t.takeException(), isNull);
  });
}
