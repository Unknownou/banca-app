import 'package:banca_app/core/realtime/live_updates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const all = ['product', 'wallets', 'wallet_transactions'];

  test('everything is reloaded at most once per interval', () {
    final resume = ResumeReload();
    final start = DateTime(2026, 1, 1, 12);

    expect(resume.tables(all, start), all);
    expect(
      resume.tables(all, start.add(const Duration(seconds: 10))),
      ResumeReload.always,
    );
    expect(resume.tables(all, start.add(ResumeReload.interval)), all);
  });

  test('the wallet is reloaded on every return from the payment page', () {
    final resume = ResumeReload();
    final start = DateTime(2026, 1, 1, 12);
    resume.tables(all, start);

    final back = resume.tables(all, start.add(const Duration(seconds: 5)));

    expect(back, containsAll(['wallets', 'wallet_transactions']));
  });
}
