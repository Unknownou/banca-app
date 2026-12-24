import 'package:banca_app/core/models/notification.dart';
import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/providers/auth_provider.dart';
import 'package:banca_app/core/providers/cart_provider.dart';
import 'package:banca_app/core/providers/notification_provider.dart';
import 'package:banca_app/core/providers/recently_viewed_provider.dart';
import 'package:banca_app/core/providers/search_history_provider.dart';
import 'package:banca_app/features/checkout/widgets/checkout_review.dart';
import 'package:banca_app/data/di/repositories_module.dart';
import 'package:banca_app/data/repositories/notification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Quando a conta muda, nada da conta anterior pode ficar à vista.
///
/// Bug real: sair de uma conta e entrar noutra na mesma sessão da app mostrava
/// as notificações (e o carrinho) da conta anterior, porque estes providers
/// guardam o resultado em memória e não olhavam para quem estava autenticado.

/// O repositório devolve as notificações de quem for o utilizador *neste
/// momento*, como faz o verdadeiro (filtra por `auth.currentUser`).
class _RepoPorUtilizador implements NotificationRepository {
  final String? Function() quem;
  _RepoPorUtilizador(this.quem);

  AppNotification _n(String dono) => AppNotification(
    id: 'n-$dono',
    title: 'Aviso de $dono',
    body: 'só para $dono',
    type: NotificationType.system,
    createdAt: DateTime(2026, 1, 1),
  );

  @override
  Future<List<AppNotification>> getAll() async {
    final u = quem();
    return u == null ? [] : [_n(u)];
  }

  @override
  Future<int> getUnreadCount() async => (await getAll()).length;
  @override
  Future<void> markRead(String id) async {}
  @override
  Future<void> markAllRead() async {}
  @override
  void addNotification(AppNotification notification) {}
}

Product _produto(String id) => Product(
  id: id,
  name: 'Produto $id',
  description: 'd',
  price: 100,
  imageUrls: const [],
  categoryId: 'moda',
  sellerId: 's',
  sellerName: 'Loja',
  stock: 5,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  late StateProvider<String?> quem;
  late ProviderContainer c;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    quem = StateProvider<String?>((ref) => 'A');
    c = ProviderContainer(
      overrides: [
        currentUserIdProvider.overrideWith((ref) => ref.watch(quem)),
        notificationRepositoryProvider.overrideWith(
          (ref) => _RepoPorUtilizador(() => c.read(quem)),
        ),
      ],
    );
  });
  tearDown(() => c.dispose());

  group('notificações', () {
    test('cada conta vê as suas, depois de trocar de conta', () async {
      final deA = await c.read(notificationsProvider.future);
      expect(deA.single.title, 'Aviso de A');

      c.read(quem.notifier).state = 'B'; // sai A, entra B

      final deB = await c.read(notificationsProvider.future);
      expect(
        deB.single.title,
        'Aviso de B',
        reason: 'a conta B estava a ver as notificações da conta A',
      );
    });

    test('o contador de não lidas também acompanha a conta', () async {
      expect(await c.read(unreadCountProvider.future), 1);
      c.read(quem.notifier).state = null; // sem sessão
      expect(await c.read(unreadCountProvider.future), 0);
    });

    test('depois de sair, não sobra nada da conta anterior', () async {
      await c.read(notificationsProvider.future);
      c.read(quem.notifier).state = null;
      expect(await c.read(notificationsProvider.future), isEmpty);
    });
  });

  group('carrinho', () {
    test('uma conta nova não herda o carrinho da anterior', () {
      c.read(cartProvider.notifier).addItem(_produto('1'));
      expect(c.read(cartProvider), hasLength(1));

      c.read(quem.notifier).state = 'B'; // A -> B

      expect(
        c.read(cartProvider),
        isEmpty,
        reason: 'a conta B estava a ver o carrinho da conta A',
      );
    });

    test('sair da conta limpa o carrinho', () {
      c.read(cartProvider.notifier).addItem(_produto('1'));
      c.read(quem.notifier).state = null;
      expect(c.read(cartProvider), isEmpty);
    });

    test('um convidado que entra na conta NÃO perde o carrinho', () {
      c.read(quem.notifier).state = null; // convidado
      c.read(cartProvider.notifier).addItem(_produto('1'));
      expect(c.read(cartProvider), hasLength(1));

      c.read(quem.notifier).state = 'A'; // faz login no checkout

      expect(
        c.read(cartProvider),
        hasLength(1),
        reason: 'comprar como convidado e entrar a meio não pode esvaziar o carrinho',
      );
    });
  });

  group('o que a conta anterior fez no dispositivo', () {
    test('o endereço do checkout não passa para a conta seguinte', () {
      // Se passasse, o checkout da conta B procurava o endereço de A na lista
      // de B, não o encontrava e rebentava.
      c.read(checkoutAddressProvider.notifier).state = 'endereco-de-A';
      c.read(quem.notifier).state = 'B';
      expect(c.read(checkoutAddressProvider), isNull);
    });

    test('"vistos recentemente" não passa para a conta seguinte', () {
      c.read(recentlyViewedProvider.notifier).addProduct(_produto('1'));
      expect(c.read(recentlyViewedProvider), hasLength(1));
      c.read(quem.notifier).state = 'B';
      expect(c.read(recentlyViewedProvider), isEmpty);
    });

    test('"pesquisas recentes" não passam para a conta seguinte', () {
      c.read(searchHistoryProvider.notifier).addSearch('sapatos');
      expect(c.read(searchHistoryProvider), ['sapatos']);
      c.read(quem.notifier).state = 'B';
      expect(c.read(searchHistoryProvider), isEmpty);
    });

    test(
      'um convidado que entra na conta conserva o que já vira e pesquisara',
      () {
        c.read(quem.notifier).state = null; // convidado
        c.read(recentlyViewedProvider.notifier).addProduct(_produto('1'));
        c.read(searchHistoryProvider.notifier).addSearch('sapatos');
        c.read(checkoutAddressProvider.notifier).state = null;

        c.read(quem.notifier).state = 'A'; // faz login

        expect(c.read(recentlyViewedProvider), hasLength(1));
        expect(c.read(searchHistoryProvider), ['sapatos']);
      },
    );
  });
}
