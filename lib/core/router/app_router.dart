import '../utils/share.dart';
import '../../features/chat/chat_screens.dart';
import '../../features/chat/order_chat.dart';
import '../../features/chat/unread_messages.dart';
import '../../features/auth/screens/privacy_screen.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/logistics/courier_area.dart';
import '../../features/logistics/courier_profile_screen.dart';
import '../../features/logistics/courier_screen.dart';

import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../providers/cart_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/login_required_dialog.dart';
import '../widgets/page_transitions.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_buyer_screen.dart';
import '../../features/auth/screens/register_seller_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/kyc_pending_screen.dart';
import '../../features/auth/screens/terms_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/home/screens/search_screen.dart';
import '../../features/home/screens/category_screen.dart';
import '../../features/product/screens/product_detail_screen.dart';
import '../../features/cart/screens/cart_screen.dart';
import '../../features/checkout/screens/checkout_screen.dart';
import '../../features/checkout/screens/order_confirmation_screen.dart';
import '../../features/orders/screens/my_orders_screen.dart';
import '../../features/orders/screens/order_detail_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/profile/screens/wishlist_screen.dart';
import '../../features/referral/referral_screen.dart';
import '../../features/profile/screens/notifications_screen.dart';
import '../../features/seller/screens/seller_dashboard_screen.dart';
import '../../features/seller/screens/seller_products_screen.dart';
import '../../features/seller/screens/add_edit_product_screen.dart';
import '../../features/seller/screens/seller_orders_screen.dart';
import '../../features/seller/screens/seller_stats_screen.dart';
import '../../features/seller/screens/seller_finance_screen.dart';
import '../../features/seller/screens/seller_promotions_screen.dart';
import '../../features/seller/screens/seller_advertising_screen.dart';
import '../../features/seller/screens/seller_settings_screen.dart';
import '../../features/seller/screens/seller_return_requests_screen.dart';
import '../../features/seller/screens/seller_profile_screen.dart';
import '../../features/seller/screens/seller_public_profile_screen.dart';
import 'seller_shell.dart';
import '../../features/coupons/screens/coupons_screen.dart';
import '../../features/reviews/screens/reviews_screen.dart';
import '../../features/addresses/screens/addresses_screen.dart';
import '../../features/wallet/screens/wallet_screen.dart';
import '../../features/support/screens/support_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();
final _sellerShellNavigatorKey = GlobalKey<NavigatorState>();

class _AuthNotifierBridge extends ChangeNotifier {
  _AuthNotifierBridge(this._ref) {
    _ref.listen(authProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthNotifierBridge(ref);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    // an unknown address gets a plain page, never the technical error
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const TrText('Página não encontrada')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TrText('Este endereço não existe na BANCA.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go('/'),
              child: const TrText('Ir para o início'),
            ),
          ],
        ),
      ),
    ),
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isAuth = authState.isAuthenticated;
      final isGuest = authState.isGuest;
      final canBrowse = authState.canBrowse;
      final isOnboarded = authState.hasCompletedOnboarding;
      final user = authState.user;
      final path = state.matchedLocation;

      const authPages = [
        '/login',
        '/register',
        '/register-seller',
        '/onboarding',
        '/forgot-password',
        '/terms',
        '/privacy',
        '/kyc-pending',
      ];

      const authRequired = [
        '/cart',
        '/checkout',
        '/wallet',
        '/orders',
        '/wishlist',
        '/addresses',
        '/notifications',
        '/coupons',
        '/convidar',
        '/support',
        '/courier',
        '/chat',
      ];

      if (path == '/splash') return null;
      // the splash restores the session before opening a shared link
      if (startLinkPending) return '/splash';
      if (!isOnboarded && path != '/onboarding') return '/onboarding';

      if (!canBrowse && !authPages.contains(path)) {
        return '/login';
      }

      if (isGuest && !isAuth) {
        if (authRequired.any((r) => path.startsWith(r)) ||
            path.startsWith('/seller')) {
          return '/login';
        }
      }

      if (isAuth && user != null) {
        if (user.isSeller) {
          // a stall account only ever sees the seller area
          const shared = [
            '/wallet',
            '/notifications',
            '/support',
            '/terms',
            '/privacy',
            '/edit-profile',
            '/product/',
            '/store/',
            '/reviews/',
            '/chats',
            '/chat/',
            '/orders/',
            '/order/',
            '/order-chat/',
          ];
          final allowed =
              path == '/seller' ||
              path.startsWith('/seller/') ||
              shared.any((s) => path == s || path.startsWith(s));
          return allowed ? null : '/seller';
        }
        if (user.isCourier) {
          // a courier account only ever sees the courier area
          const shared = [
            '/wallet',
            '/notifications',
            '/support',
            '/terms',
            '/privacy',
          ];
          final allowed =
              path == '/courier' ||
              path.startsWith('/courier/') ||
              path.startsWith('/order-chat/') ||
              shared.contains(path);
          return allowed ? null : '/courier';
        }
        final kyc = user.kycStatus;
        if (kyc == KycStatus.pending) {
          return path == '/kyc-pending' ||
                  path == '/terms' ||
                  path == '/privacy'
              ? null
              : '/kyc-pending';
        }
        if (kyc == KycStatus.rejected) {
          return const [
                '/kyc-pending',
                '/register-seller',
                '/terms',
              ].contains(path)
              ? null
              : '/kyc-pending';
        }
        if (path == '/register-seller') return null;
        if (authPages.contains(path) &&
            path != '/terms' &&
            path != '/privacy') {
          // whoever came to be a courier continues to the application
          return state.uri.queryParameters['as'] == 'courier'
              ? '/courier'
              : '/';
        }
        if (path == '/seller' || path.startsWith('/seller/')) return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterBuyerScreen(),
      ),
      GoRoute(
        path: '/register-seller',
        builder: (context, state) => const RegisterSellerScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: '/terms', builder: (context, state) => const TermsScreen()),
      GoRoute(
        path: '/chats',
        builder: (context, state) => const ChatListScreen(),
      ),
      GoRoute(
        path: '/order-chat/:ref',
        builder: (context, state) =>
            OrderChatScreen(orderRef: state.pathParameters['ref']!),
      ),
      GoRoute(
        path: '/chat/:product/:buyer',
        builder: (context, state) => ChatScreen(
          productId: state.pathParameters['product']!,
          buyerId: state.pathParameters['buyer'],
        ),
      ),
      GoRoute(
        path: '/privacy',
        builder: (context, state) => const PrivacyScreen(),
      ),
      GoRoute(
        path: '/kyc-pending',
        builder: (context, state) => const KycPendingScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          GoRoute(
            path: '/categories',
            // `?categoria=<id>` diz com que categoria o ecrã abre. Sem ela, a
            // rota não sabia qual o utilizador tinha tocado.
            builder: (context, state) => CategoryScreen(
              categoriaInicial: state.uri.queryParameters['categoria'],
            ),
          ),
          GoRoute(
            path: '/cart',
            builder: (context, state) => const CartScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/orders',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MyOrdersScreen(),
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => fadeSlideTransitionPage(
          key: state.pageKey,
          child: const SearchScreen(),
        ),
      ),
      GoRoute(
        path: '/product/:id',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final productId = state.pathParameters['id']!;
          return fadeSlideTransitionPage(
            key: state.pageKey,
            child: ProductDetailScreen(productId: productId),
          );
        },
      ),
      GoRoute(
        path: '/checkout',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => slideUpTransitionPage(
          key: state.pageKey,
          child: const CheckoutScreen(),
        ),
      ),
      GoRoute(
        path: '/order-confirmation',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OrderConfirmationScreen(),
      ),
      GoRoute(
        path: '/order/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final orderId = state.pathParameters['id']!;
          return OrderDetailScreen(orderId: orderId);
        },
      ),
      GoRoute(
        path: '/edit-profile',
        parentNavigatorKey: _rootNavigatorKey,
        // sellers edit themselves and their store on a single screen
        builder: (context, state) => Consumer(
          builder: (context, ref, _) =>
              ref.watch(authProvider.select((a) => a.user?.isSeller ?? false))
              ? const SellerSettingsScreen()
              : const EditProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/wishlist',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const WishlistScreen(),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/coupons',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CouponsScreen(),
      ),
      GoRoute(
        path: '/convidar',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ReferralScreen(),
      ),
      GoRoute(
        path: '/reviews/:productId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final productId = state.pathParameters['productId']!;
          final productName = state.uri.queryParameters['name'] ?? 'Produto';
          return ReviewsScreen(productId: productId, productName: productName);
        },
      ),
      GoRoute(
        path: '/addresses',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AddressesScreen(),
      ),
      GoRoute(
        path: '/wallet',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: '/support',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            SupportScreen(initialSubject: state.uri.queryParameters['assunto']),
      ),
      ShellRoute(
        navigatorKey: _sellerShellNavigatorKey,
        builder: (context, state, child) => SellerShell(child: child),
        routes: [
          GoRoute(
            path: '/seller',
            builder: (context, state) => const SellerDashboardScreen(),
          ),
          GoRoute(
            path: '/seller/products',
            builder: (context, state) => const SellerProductsScreen(),
          ),
          GoRoute(
            path: '/seller/orders',
            builder: (context, state) => const SellerOrdersScreen(),
          ),
          GoRoute(
            path: '/seller/profile',
            builder: (context, state) => const SellerProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/seller/products/add',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AddEditProductScreen(),
      ),
      GoRoute(
        path: '/seller/products/edit/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return AddEditProductScreen(productId: productId);
        },
      ),
      GoRoute(
        path: '/seller/stats',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SellerStatsScreen(),
      ),
      GoRoute(
        path: '/seller/finance',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SellerFinanceScreen(),
      ),
      GoRoute(
        path: '/seller/promotions',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SellerPromotionsScreen(),
      ),
      GoRoute(
        path: '/seller/advertising',
        builder: (context, state) => const SellerAdvertisingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => CourierShell(child: child),
        routes: [
          GoRoute(
            path: '/courier',
            builder: (context, state) => const CourierScreen(),
          ),
          GoRoute(
            path: '/courier/deliveries',
            builder: (context, state) => const CourierHistoryScreen(),
          ),
          GoRoute(
            path: '/courier/earnings',
            builder: (context, state) => const CourierEarningsScreen(),
          ),
          GoRoute(
            path: '/courier/reviews',
            builder: (context, state) => const CourierReviewsScreen(),
          ),
          GoRoute(
            path: '/courier/profile',
            builder: (context, state) => const CourierProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/seller/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SellerSettingsScreen(),
      ),
      GoRoute(
        path: '/seller/returns',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SellerReturnRequestsScreen(),
      ),
      GoRoute(
        path: '/store/:id',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final sellerId = state.pathParameters['id']!;
          return fadeSlideTransitionPage(
            key: state.pageKey,
            child: SellerPublicProfileScreen(sellerId: sellerId),
          );
        },
      ),
    ],
  );
});

class MainShell extends ConsumerWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartItemCountProvider);
    final orders = ref.watch(buyerOrdersProvider).valueOrNull;
    final active = activeOrders(orders);
    final news = unreadFor(ref.watch(unreadMessagesProvider), orders);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          indicatorColor: AppColors.primary.withValues(alpha: 0.12),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: AppColors.primary, size: 24);
            }
            return IconThemeData(color: AppColors.textSecondary, size: 24);
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              );
            }
            return TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            );
          }),
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: NavigationBar(
            selectedIndex: _calculateSelectedIndex(context),
            onDestinationSelected: (index) =>
                _onItemTapped(index, context, ref),
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: tr(context, 'Início'),
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: tr(context, 'Categorias'),
              ),
              NavigationDestination(
                icon: Badge(
                  label: cartCount > 0 ? TrText('$cartCount') : null,
                  isLabelVisible: cartCount > 0,
                  backgroundColor: AppColors.primary,
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                selectedIcon: Badge(
                  label: cartCount > 0 ? TrText('$cartCount') : null,
                  isLabelVisible: cartCount > 0,
                  backgroundColor: AppColors.primary,
                  child: const Icon(Icons.shopping_cart_rounded),
                ),
                label: tr(context, 'Carrinho'),
              ),
              NavigationDestination(
                icon: OrderCounterIcon(
                  Icons.person_outline_rounded,
                  active: active,
                  unread: news,
                ),
                selectedIcon: OrderCounterIcon(
                  Icons.person_rounded,
                  active: active,
                  unread: news,
                ),
                label: tr(context, 'Perfil'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location == '/') return 0;
    if (location == '/categories') return 1;
    if (location == '/cart') return 2;
    if (location == '/profile') return 3;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context, WidgetRef ref) {
    final authState = ref.read(authProvider);
    final isGuest = authState.isGuest && !authState.isAuthenticated;

    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/categories');
        break;
      case 2:
        if (isGuest) {
          LoginRequiredDialog.show(
            context,
            message: 'Crie uma conta para aceder ao carrinho.',
          );
          return;
        }
        context.go('/cart');
        break;
      case 3:
        context.go('/profile');
        break;
      default:
        return;
    }
  }
}
