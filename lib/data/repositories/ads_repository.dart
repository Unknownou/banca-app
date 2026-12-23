import '../../core/models/ad.dart';

abstract class AdsRepository {
  /// Opens a support request asking the administration to promote something.
  /// The seller never activates a paid ad directly.
  Future<AdRequest> requestPromotion({
    required AdType adType,
    String? productId,
    required String goal,
    String? notes,
  });

  /// The seller's own requests, so they can follow where each one stands.
  Future<List<AdRequest>> myRequests();

  /// Live campaigns for a placement. Only paid, in-window campaigns of
  /// active sellers come back.
  Future<List<SponsoredAd>> sponsoredFor(String placement, {int limit = 10});

  /// Records that an ad was seen or tapped. Failures are swallowed: a
  /// statistic is never worth breaking a screen over.
  Future<void> recordEvent(String campaignId, {required bool clicked});
}
