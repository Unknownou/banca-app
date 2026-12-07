import '../../../core/models/review.dart';
import '../../repositories/review_repository.dart';

class MockReviewRepository implements ReviewRepository {
  final List<Review> _reviews = [
    Review(
      id: 'r1',
      userId: 'u2',
      userName: 'Maria Silva',
      productId: '1',
      rating: 5,
      comment: 'Excelente qualidade! Muito confortável para corrida.',
      createdAt: DateTime(2026, 10, 15),
      isVerifiedPurchase: true,
      helpfulCount: 12,
      sellerReply:
          'Obrigado pela avaliação, Maria! Ficamos felizes que gostou.',
      replyDate: DateTime(2026, 10, 16),
    ),
    Review(
      id: 'r2',
      userId: 'u3',
      userName: 'Pedro Nunes',
      productId: '1',
      rating: 4,
      comment: 'Bom produto, mas demorou um pouco na entrega.',
      createdAt: DateTime(2026, 10, 12),
      isVerifiedPurchase: true,
      helpfulCount: 5,
    ),
    Review(
      id: 'r3',
      userId: 'u4',
      userName: 'Ana Costa',
      productId: '1',
      rating: 5,
      comment: 'Adorei! Já é a segunda vez que compro.',
      createdAt: DateTime(2026, 10, 10),
      isVerifiedPurchase: true,
      helpfulCount: 8,
    ),
    Review(
      id: 'r7',
      userId: 'u7',
      userName: 'Fernando Nhaca',
      productId: '1',
      rating: 2,
      comment: 'Não correspondeu às expectativas. O tamanho era diferente do anunciado.',
      createdAt: DateTime(2026, 9, 25),
      isVerifiedPurchase: true,
      helpfulCount: 15,
      sellerReply:
          'Lamentamos o ocorrido. Entre em contacto para trocar o produto.',
      replyDate: DateTime(2026, 9, 26),
    ),
    Review(
      id: 'r4',
      userId: 'u2',
      userName: 'Maria Silva',
      productId: '2',
      rating: 5,
      comment: 'Mala linda, material de qualidade.',
      createdAt: DateTime(2026, 10, 14),
      isVerifiedPurchase: true,
      helpfulCount: 3,
    ),
    Review(
      id: 'r5',
      userId: 'u5',
      userName: 'Carlos Matos',
      productId: '3',
      rating: 4,
      comment: 'Bom smartphone pelo preço. Câmara surpreendente.',
      createdAt: DateTime(2026, 10, 11),
      isVerifiedPurchase: false,
      helpfulCount: 2,
    ),
    Review(
      id: 'r8',
      userId: 'u6',
      userName: 'Lúcia Tembe',
      productId: '3',
      rating: 5,
      comment:
          'Perfeito! Exactamente como na descrição. O vendedor foi atencioso.',
      createdAt: DateTime(2026, 10, 18),
      isVerifiedPurchase: true,
      helpfulCount: 1,
    ),
    Review(
      id: 'r6',
      userId: 'u3',
      userName: 'Pedro Nunes',
      productId: '6',
      rating: 5,
      comment: 'Melhor creme que já usei. Pele muito hidratada.',
      createdAt: DateTime(2026, 10, 13),
      isVerifiedPurchase: true,
      helpfulCount: 6,
    ),
  ];

  @override
  Future<List<Review>> getByProduct(String productId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final reviews = _reviews.where((r) => r.productId == productId).toList();
    reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reviews;
  }

  @override
  Future<ReviewSummary> getSummary(String productId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final reviews = _reviews.where((r) => r.productId == productId).toList();
    if (reviews.isEmpty) {
      return const ReviewSummary(
        averageRating: 0,
        totalReviews: 0,
        distribution: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
      );
    }
    final avg =
        reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;
    final dist = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    for (final r in reviews) {
      dist[r.rating.round()] = (dist[r.rating.round()] ?? 0) + 1;
    }
    return ReviewSummary(
      averageRating: avg,
      totalReviews: reviews.length,
      distribution: dist,
    );
  }

  @override
  Future<Review> add(Review review) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final newReview = Review(
      id: 'r${DateTime.now().millisecondsSinceEpoch}',
      userId: review.userId,
      userName: review.userName,
      userAvatarUrl: review.userAvatarUrl,
      productId: review.productId,
      rating: review.rating,
      comment: review.comment,
      imageUrls: review.imageUrls,
      createdAt: DateTime.now(),
      isVerifiedPurchase: true,
    );
    _reviews.add(newReview);
    return newReview;
  }

  @override
  Future<void> markHelpful(String reviewId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final index = _reviews.indexWhere((r) => r.id == reviewId);
    if (index >= 0) {
      _reviews[index] = _reviews[index].copyWith(
        helpfulCount: _reviews[index].helpfulCount + 1,
      );
    }
  }

  @override
  Future<void> addSellerReply(String reviewId, String reply) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _reviews.indexWhere((r) => r.id == reviewId);
    if (index >= 0) {
      _reviews[index] = _reviews[index].copyWith(
        sellerReply: reply,
        replyDate: DateTime.now(),
      );
    }
  }
}
