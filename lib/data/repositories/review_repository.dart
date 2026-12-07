import '../../core/models/review.dart';

abstract class ReviewRepository {
  Future<List<Review>> getByProduct(String productId);
  Future<ReviewSummary> getSummary(String productId);
  Future<Review> add(Review review);
  Future<void> markHelpful(String reviewId);
  Future<void> addSellerReply(String reviewId, String reply);
}
