class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://api.banca.co.mz/api/v1';

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String refreshToken = '/auth/refresh';

  // Products
  static const String products = '/products';
  static String product(String id) => '/products/$id';
  static String productsBySeller(String sellerId) =>
      '/sellers/$sellerId/products';
  static const String productsSearch = '/products/search';

  // Orders
  static const String orders = '/orders';
  static String order(String id) => '/orders/$id';
  static String orderStatus(String id) => '/orders/$id/status';
  static String buyerOrders(String buyerId) => '/buyers/$buyerId/orders';
  static String sellerOrders(String sellerId) => '/sellers/$sellerId/orders';

  // Reviews
  static String productReviews(String productId) =>
      '/products/$productId/reviews';
  static String reviewSummary(String productId) =>
      '/products/$productId/reviews/summary';
  static String reviewHelpful(String reviewId) => '/reviews/$reviewId/helpful';
  static String reviewReply(String reviewId) => '/reviews/$reviewId/reply';

  // Addresses
  static const String addresses = '/addresses';
  static String address(String id) => '/addresses/$id';
  static String addressDefault(String id) => '/addresses/$id/default';

  // Notifications
  static const String notifications = '/notifications';
  static String notificationRead(String id) => '/notifications/$id/read';
  static const String notificationsReadAll = '/notifications/read-all';

  // Chat
  static const String conversations = '/conversations';
  static String conversation(String id) => '/conversations/$id';
  static String conversationMessages(String id) =>
      '/conversations/$id/messages';

  // Coupons
  static const String coupons = '/coupons';
  static const String couponValidate = '/coupons/validate';

  // Tracking
  static String tracking(String orderId) => '/orders/$orderId/tracking';

  // Sellers
  static const String sellers = '/sellers';
  static String seller(String id) => '/sellers/$id';

  // Loyalty
  static const String loyalty = '/loyalty';
  static const String loyaltyPoints = '/loyalty/points';
  static const String loyaltyRedeem = '/loyalty/redeem';
}
