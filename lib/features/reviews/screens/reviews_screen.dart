import 'dart:typed_data';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:banca_app/core/errors/friendly_error.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/product_provider.dart';
import '../../../core/providers/review_provider.dart';
import '../../../core/models/review.dart';
import '../../../core/extensions/string_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/rating_stars.dart';

class ReviewsScreen extends ConsumerWidget {
  final String productId;
  final String productName;

  const ReviewsScreen({
    super.key,
    required this.productId,
    required this.productName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(productReviewsProvider(productId));
    final summaryAsync = ref.watch(reviewSummaryProvider(productId));

    return Scaffold(
      appBar: AppBar(title: TrText('Avaliações - $productName')),
      body: reviewsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(productReviewsProvider(productId)),
        ),
        data: (reviews) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: summaryAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (summary) => _ReviewSummaryCard(summary: summary),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      TrText(
                        reviews.length == 1
                            ? '1 avaliação'
                            : '${reviews.length} avaliações',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => _showAddReviewDialog(context, ref),
                        icon: const Icon(Icons.rate_review_outlined, size: 18),
                        label: const TrText('Avaliar'),
                      ),
                    ],
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      _ReviewCard(review: reviews[index], productId: productId),
                  childCount: reviews.length,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddReviewDialog(BuildContext context, WidgetRef ref) {
    double rating = 5;
    final commentController = TextEditingController();
    final photos = <Uint8List>[];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TrText(
                'Avaliar Produto',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  return IconButton(
                    // Neutro na língua: "3/5". Sem isto o leitor de ecrã diz
                    // "botão" cinco vezes, sem dizer qual nota é qual.
                    tooltip: '${i + 1}/5',
                    icon: Icon(
                      i < rating ? Icons.star : Icons.star_border,
                      color: AppColors.rating,
                      size: 36,
                    ),
                    onPressed: () =>
                        setState(() => rating = (i + 1).toDouble()),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: InputDecoration(
                  hint: TrText('Escreva a sua avaliação...'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < photos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              photos[i],
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: -6,
                            top: -6,
                            child: IconButton(
                              iconSize: 18,
                              tooltip: tr(context, 'Remover foto'),
                              icon: const Icon(
                                Icons.cancel,
                                color: Colors.black54,
                              ),
                              onPressed: () =>
                                  setState(() => photos.removeAt(i)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (photos.length < 4)
                    OutlinedButton(
                      onPressed: () async {
                        final file = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1200,
                          imageQuality: 80,
                        );
                        if (file == null) return;
                        final bytes = await file.readAsBytes();
                        setState(() => photos.add(bytes));
                      },
                      child: const Icon(Icons.add_a_photo_outlined),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(context);
                    try {
                      await ref
                          .read(reviewActionsProvider)
                          .addReview(
                            productId: productId,
                            rating: rating,
                            comment: commentController.text.trim(),
                            photos: photos,
                          );
                      ref.invalidate(productsProvider);
                      navigator.pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: TrText('Avaliação enviada com sucesso!'),
                        ),
                      );
                    } catch (e) {
                      navigator.pop();
                      messenger.showSnackBar(
                        SnackBar(content: Text(friendlyError(e))),
                      );
                    }
                  },
                  child: const TrText('Enviar Avaliação'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewSummaryCard extends StatelessWidget {
  final ReviewSummary summary;

  const _ReviewSummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Column(
            children: [
              TrText(
                summary.averageRating.toStringAsFixed(1),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              RatingStars(rating: summary.averageRating),
              TrText(
                summary.totalReviews == 1
                    ? '1 avaliação'
                    : '${summary.totalReviews} avaliações',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final count = summary.distribution[star] ?? 0;
                final percent = summary.totalReviews > 0
                    ? count / summary.totalReviews
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      TrText(
                        '$star',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Icon(Icons.star, size: 12, color: AppColors.rating),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: percent,
                          backgroundColor: AppColors.border,
                          color: AppColors.rating,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 24,
                        child: TrText(
                          '$count',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  final Review review;
  final String productId;

  const _ReviewCard({required this.review, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primarySurface,
                child: TrText(
                  review.userName.initials,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TrText(
                          review.userName,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        if (review.isVerifiedPurchase) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const TrText(
                              'Compra verificada',
                              style: TextStyle(
                                fontSize: 9,
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Row(
                      children: [
                        RatingStars(rating: review.rating, size: 14),
                        const SizedBox(width: 8),
                        TrText(
                          _timeAgo(review.createdAt),
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TrText(
            review.comment,
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
          if (review.photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.photos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: Colors.transparent,
                      child: InteractiveViewer(
                        child: CachedNetworkImage(imageUrl: review.photos[i]),
                      ),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: review.photos[i],
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (review.sellerReply != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.store, size: 14, color: AppColors.primary),
                      SizedBox(width: 4),
                      TrText(
                        'Resposta do Vendedor',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  TrText(
                    review.sellerReply!,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              InkWell(
                onTap: () {
                  ref
                      .read(reviewActionsProvider)
                      .markHelpful(review.id, productId);
                },
                child: Row(
                  children: [
                    Icon(
                      Icons.thumb_up_outlined,
                      size: 14,
                      color: AppColors.textHint,
                    ),
                    const SizedBox(width: 4),
                    TrText(
                      'Útil (${review.helpfulCount})',
                      style: TextStyle(fontSize: 11, color: AppColors.textHint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 30) return 'Há ${(diff.inDays / 30).floor()} meses';
    if (diff.inDays > 0) return 'Há ${diff.inDays} dias';
    if (diff.inHours > 0) return 'Há ${diff.inHours}h';
    return 'Agora';
  }
}
