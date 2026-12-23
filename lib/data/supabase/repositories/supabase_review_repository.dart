import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/review.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/review_repository.dart';

class SupabaseReviewRepository implements ReviewRepository {
  SupabaseClient get _client => ApiClient.client;

  @override
  Future<List<Review>> getByProduct(String productId) async {
    final data = await _client
        .from('reviews')
        .select('*, profile:user_id(full_name, avatar_url)')
        .eq('target_type', 'product')
        .eq('target_id', productId)
        .eq('status', 'active')
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row, productId)).toList();
  }

  @override
  Future<ReviewSummary> getSummary(String productId) async {
    final data = await _client
        .from('reviews')
        .select('rating')
        .eq('target_type', 'product')
        .eq('target_id', productId)
        .eq('status', 'active');

    final reviews = data as List;
    if (reviews.isEmpty) {
      return const ReviewSummary(
        averageRating: 0,
        totalReviews: 0,
        distribution: {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
      );
    }

    final distribution = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    double sum = 0;
    for (final row in reviews) {
      final rating = (row['rating'] as num).toInt();
      distribution[rating] = (distribution[rating] ?? 0) + 1;
      sum += rating;
    }

    return ReviewSummary(
      averageRating: sum / reviews.length,
      totalReviews: reviews.length,
      distribution: distribution,
    );
  }

  @override
  Future<Review> add(Review review) async {
    final userId = ApiClient.auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');

    final data = await _client
        .from('reviews')
        .insert({
          'user_id': userId,
          'target_type': 'product',
          'target_id': review.productId,
          'rating': review.rating.toInt(),
          'comment': review.comment,
          'status': 'active',
        })
        .select('*, profile:user_id(full_name, avatar_url)')
        .single();

    return _mapRow(data, review.productId);
  }

  @override
  Future<void> markHelpful(String reviewId) async {
    // No helpful_count in the reviews table, skip for now
  }

  @override
  Future<void> addSellerReply(String reviewId, String reply) async {
    // Seller replies not in current schema, skip for now
  }

  Review _mapRow(Map<String, dynamic> row, String productId) {
    final profile = row['profile'] as Map<String, dynamic>?;

    return Review(
      id: row['id'] as String,
      productId: productId,
      userId: row['user_id'] as String,
      userName: profile?['full_name'] as String? ?? 'Utilizador',
      userAvatarUrl: profile?['avatar_url'] as String?,
      rating: (row['rating'] as num).toDouble(),
      comment: row['comment'] as String? ?? '',
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}
