import 'package:banca_app/core/realtime/live_updates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o aviso só mostra notificações da própria conta', () {
    expect(isOwnNotification({'user_id': 'eu'}, 'eu'), isTrue);
    expect(isOwnNotification({'user_id': 'outra'}, 'eu'), isFalse);
    expect(isOwnNotification({'user_id': 'outra'}, null), isFalse);
    expect(isOwnNotification(const {}, 'eu'), isFalse);
  });
}
