class Review {
  final String id;
  final String userId;
  final String userName;
  final String? userAvatarUrl;
  final String productId;
  final double rating;
  final String comment;
  final List<String> imageUrls;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.userId,
    required this.userName,
    this.userAvatarUrl,
    required this.productId,
    required this.rating,
    required this.comment,
    this.imageUrls = const [],
    required this.createdAt,
  });
}
