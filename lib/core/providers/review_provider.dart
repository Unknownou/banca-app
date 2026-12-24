import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../network/api_client.dart';
import '../models/review.dart';
import 'auth_provider.dart';

final productReviewsProvider = FutureProvider.family<List<Review>, String>((
  ref,
  productId,
) {
  final repo = ref.watch(reviewRepositoryProvider);
  return repo.getByProduct(productId);
});

final reviewSummaryProvider = FutureProvider.family<ReviewSummary, String>((
  ref,
  productId,
) {
  final repo = ref.watch(reviewRepositoryProvider);
  return repo.getSummary(productId);
});

class ReviewActions {
  final Ref ref;

  ReviewActions(this.ref);

  Future<Review> addReview({
    required String productId,
    required double rating,
    required String comment,
    List<Uint8List> photos = const [],
  }) async {
    final repo = ref.read(reviewRepositoryProvider);
    final user = ref.read(authProvider).user;
    if (user == null) throw Exception('Utilizador não autenticado');

    // upload up to 4 photos to the user's own folder; keep the storage paths
    final paths = <String>[];
    final storage = ApiClient.client.storage.from('review-photos');
    for (final bytes in photos.take(4)) {
      final path =
          '${user.id}/${DateTime.now().microsecondsSinceEpoch}_${paths.length}.jpg';
      await storage.uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
      );
      paths.add(path);
    }

    final review = Review(
      id: '',
      userId: user.id,
      userName: user.name,
      userAvatarUrl: user.avatarUrl,
      productId: productId,
      rating: rating,
      comment: comment,
      photos: paths,
      createdAt: DateTime.now(),
    );

    final result = await repo.add(review);
    ref.invalidate(productReviewsProvider(productId));
    ref.invalidate(reviewSummaryProvider(productId));
    return result;
  }

  Future<void> markHelpful(String reviewId, String productId) async {
    final repo = ref.read(reviewRepositoryProvider);
    await repo.markHelpful(reviewId);
    ref.invalidate(productReviewsProvider(productId));
  }

  Future<void> addSellerReply(
    String reviewId,
    String productId,
    String reply,
  ) async {
    final repo = ref.read(reviewRepositoryProvider);
    await repo.addSellerReply(reviewId, reply);
    ref.invalidate(productReviewsProvider(productId));
  }
}

final reviewActionsProvider = Provider((ref) => ReviewActions(ref));
