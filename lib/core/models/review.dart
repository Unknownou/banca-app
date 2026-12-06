class Review {
  final String id;
  final String productId;
  final String userId;
  final String userName;
  final String? userAvatarUrl;
  final double rating;
  final String comment;
  final List<String> imageUrls;
  final DateTime createdAt;
  final String? sellerReply;
  final DateTime? replyDate;
  final int helpfulCount;
  final bool isVerifiedPurchase;

  const Review({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    this.userAvatarUrl,
    required this.rating,
    required this.comment,
    this.imageUrls = const [],
    required this.createdAt,
    this.sellerReply,
    this.replyDate,
    this.helpfulCount = 0,
    this.isVerifiedPurchase = false,
  });

  Review copyWith({
    int? helpfulCount,
    String? sellerReply,
    DateTime? replyDate,
  }) {
    return Review(
      id: id,
      productId: productId,
      userId: userId,
      userName: userName,
      rating: rating,
      comment: comment,
      imageUrls: imageUrls,
      createdAt: createdAt,
      sellerReply: sellerReply ?? this.sellerReply,
      replyDate: replyDate ?? this.replyDate,
      helpfulCount: helpfulCount ?? this.helpfulCount,
      isVerifiedPurchase: isVerifiedPurchase,
    );
  }
}

class ReviewSummary {
  final double averageRating;
  final int totalReviews;
  final Map<int, int> distribution;

  const ReviewSummary({
    required this.averageRating,
    required this.totalReviews,
    required this.distribution,
  });
}
