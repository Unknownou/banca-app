import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env_config.dart';
import '../repositories/product_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/review_repository.dart';
import '../repositories/notification_repository.dart';
import '../repositories/address_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/chat_repository.dart';
import '../repositories/coupon_repository.dart';
import '../repositories/tracking_repository.dart';
import '../repositories/loyalty_repository.dart';
import '../repositories/wallet_repository.dart';
import '../repositories/ads_repository.dart';

import '../mock/repositories/mock_product_repository.dart';
import '../mock/repositories/mock_order_repository.dart';
import '../mock/repositories/mock_review_repository.dart';
import '../supabase/repositories/supabase_notification_repository.dart';
import '../supabase/repositories/supabase_address_repository.dart';
import '../mock/repositories/mock_auth_repository.dart';
import '../mock/repositories/mock_chat_repository.dart';
import '../mock/repositories/mock_coupon_repository.dart';
import '../mock/repositories/mock_tracking_repository.dart';
import '../mock/repositories/mock_loyalty_repository.dart';

import '../supabase/repositories/supabase_auth_repository.dart';
import '../supabase/repositories/supabase_product_repository.dart';
import '../supabase/repositories/supabase_order_repository.dart';
import '../supabase/repositories/supabase_review_repository.dart';
import '../supabase/repositories/supabase_wallet_repository.dart';
import '../supabase/repositories/supabase_ads_repository.dart';

bool get _useMock => EnvConfig.current.useMockData;

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => _useMock ? MockProductRepository() : SupabaseProductRepository(),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => _useMock ? MockOrderRepository() : SupabaseOrderRepository(),
);

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => _useMock ? MockReviewRepository() : SupabaseReviewRepository(),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => SupabaseNotificationRepository(),
);

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => SupabaseAddressRepository(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => _useMock ? MockAuthRepository() : SupabaseAuthRepository(),
);

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => SupabaseWalletRepository(),
);

final adsRepositoryProvider = Provider<AdsRepository>(
  (ref) => SupabaseAdsRepository(),
);

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => MockChatRepository(),
);

final couponRepositoryProvider = Provider<CouponRepository>(
  (ref) => MockCouponRepository(),
);

final trackingRepositoryProvider = Provider<TrackingRepository>(
  (ref) => MockTrackingRepository(),
);

final loyaltyRepositoryProvider = Provider<LoyaltyRepository>(
  (ref) => MockLoyaltyRepository(),
);
