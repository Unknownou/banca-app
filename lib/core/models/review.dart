class Review {
  final String id;
  final String productId;
  final String userId;
  final String userName;
  final String? userAvatarUrl;
  final double rating;
  final String comment;
  final List<String> imageUrls;
  final List<String> photos;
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
    this.photos = const [],
    required this.createdAt,
    this.sellerReply,
    this.replyDate,
    this.helpfulCount = 0,
    this.isVerifiedPurchase = false,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      userId: json['user_id'] as String,
      userName: json['user_name'] as String,
      userAvatarUrl: json['user_avatar_url'] as String?,
      rating: (json['rating'] as num).toDouble(),
      comment: json['comment'] as String,
      photos: json['photos'] != null
          ? List<String>.from(json['photos'] as List)
          : const [],
      imageUrls: json['image_urls'] != null
          ? List<String>.from(json['image_urls'] as List)
          : const [],
      createdAt: DateTime.parse(json['created_at'] as String),
      sellerReply: json['seller_reply'] as String?,
      replyDate: json['reply_date'] != null
          ? DateTime.parse(json['reply_date'] as String)
          : null,
      helpfulCount: json['helpful_count'] as int? ?? 0,
      isVerifiedPurchase: json['is_verified_purchase'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product_id': productId,
      'user_id': userId,
      'user_name': userName,
      'user_avatar_url': userAvatarUrl,
      'rating': rating,
      'comment': comment,
      'image_urls': imageUrls,
      'created_at': createdAt.toIso8601String(),
      'seller_reply': sellerReply,
      'reply_date': replyDate?.toIso8601String(),
      'helpful_count': helpfulCount,
      'is_verified_purchase': isVerifiedPurchase,
    };
  }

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
      photos: photos,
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

  factory ReviewSummary.fromJson(Map<String, dynamic> json) {
    return ReviewSummary(
      averageRating: (json['average_rating'] as num).toDouble(),
      totalReviews: json['total_reviews'] as int,
      distribution: (json['distribution'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(int.parse(k), v as int),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'average_rating': averageRating,
      'total_reviews': totalReviews,
      'distribution': distribution.map((k, v) => MapEntry(k.toString(), v)),
    };
  }
}
