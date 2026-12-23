import '../extensions/meticais.dart';

/// What a seller may ask to have promoted.
enum AdType { product, store, banner }

extension AdTypeX on AdType {
  String get dbValue => name;

  String get label => switch (this) {
        AdType.product => 'Produto em destaque',
        AdType.store => 'Loja em destaque',
        AdType.banner => 'Banner publicitário',
      };

  String get description => switch (this) {
        AdType.product =>
          'O seu produto aparece com maior visibilidade nas pesquisas e categorias.',
        AdType.store =>
          'A sua loja ganha destaque na lista de lojas do marketplace.',
        AdType.banner =>
          'Um banner seu aparece na página inicial da BANCA.',
      };

  static AdType parse(String? value) => switch (value) {
        'store' => AdType.store,
        'banner' => AdType.banner,
        _ => AdType.product,
      };
}

/// Where a request stands. The seller only ever creates one and watches it;
/// pricing, payment and publication are administrative acts.
enum AdRequestStatus {
  pending,
  reviewing,
  quoted,
  awaitingPayment,
  paid,
  published,
  rejected,
  cancelled,
}

extension AdRequestStatusX on AdRequestStatus {
  String get label => switch (this) {
        AdRequestStatus.pending => 'Pedido enviado',
        AdRequestStatus.reviewing => 'Em análise',
        AdRequestStatus.quoted => 'Proposta enviada',
        AdRequestStatus.awaitingPayment => 'Aguarda pagamento',
        AdRequestStatus.paid => 'Pagamento confirmado',
        AdRequestStatus.published => 'Publicado',
        AdRequestStatus.rejected => 'Recusado',
        AdRequestStatus.cancelled => 'Cancelado',
      };

  /// What the seller should do next, in plain words.
  String get hint => switch (this) {
        AdRequestStatus.pending =>
          'A nossa equipa comercial vai analisar o seu pedido.',
        AdRequestStatus.reviewing =>
          'Estamos a analisar o produto e a disponibilidade.',
        AdRequestStatus.quoted =>
          'Veja a proposta no suporte e diga-nos se aceita.',
        AdRequestStatus.awaitingPayment =>
          'Efectue o pagamento e avise-nos pelo suporte.',
        AdRequestStatus.paid =>
          'Pagamento recebido. O anúncio será publicado em breve.',
        AdRequestStatus.published => 'O seu anúncio está no ar.',
        AdRequestStatus.rejected => 'Veja o motivo abaixo.',
        AdRequestStatus.cancelled => 'Este pedido foi cancelado.',
      };

  bool get isOpen => switch (this) {
        AdRequestStatus.rejected ||
        AdRequestStatus.cancelled ||
        AdRequestStatus.published =>
          false,
        _ => true,
      };

  static AdRequestStatus parse(String? value) => switch (value) {
        'reviewing' => AdRequestStatus.reviewing,
        'quoted' => AdRequestStatus.quoted,
        'awaiting_payment' => AdRequestStatus.awaitingPayment,
        'paid' => AdRequestStatus.paid,
        'published' => AdRequestStatus.published,
        'rejected' => AdRequestStatus.rejected,
        'cancelled' => AdRequestStatus.cancelled,
        _ => AdRequestStatus.pending,
      };
}

class AdRequest {
  final String id;
  final String sellerId;
  final String? ticketId;
  final AdType adType;
  final String? productId;
  final String? productName;
  final String? goal;
  final String? notes;
  final AdRequestStatus status;
  final double? quotedPrice;
  final int? quotedDays;
  final String? quoteNote;
  final String? rejectionReason;
  final DateTime createdAt;

  const AdRequest({
    required this.id,
    required this.sellerId,
    this.ticketId,
    required this.adType,
    this.productId,
    this.productName,
    this.goal,
    this.notes,
    required this.status,
    this.quotedPrice,
    this.quotedDays,
    this.quoteNote,
    this.rejectionReason,
    required this.createdAt,
  });

  String? get formattedQuote =>
      quotedPrice == null ? null : Meticais(quotedPrice!).formatted;

  factory AdRequest.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>?;
    return AdRequest(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String,
      ticketId: json['ticket_id'] as String?,
      adType: AdTypeX.parse(json['ad_type'] as String?),
      productId: json['product_id'] as String?,
      productName: product?['name'] as String?,
      goal: json['goal'] as String?,
      notes: json['notes'] as String?,
      status: AdRequestStatusX.parse(json['status'] as String?),
      quotedPrice: (json['quoted_price'] as num?)?.toDouble(),
      quotedDays: json['quoted_days'] as int?,
      quoteNote: json['quote_note'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

/// A campaign the administration has published. Only live ones are ever
/// returned to the app, so there is no status to check here.
class SponsoredAd {
  final String id;
  final AdType adType;
  final String? productId;
  final String sellerId;
  final String? title;
  final String? imageUrl;
  final String? linkUrl;
  final String placement;
  final int priority;

  const SponsoredAd({
    required this.id,
    required this.adType,
    this.productId,
    required this.sellerId,
    this.title,
    this.imageUrl,
    this.linkUrl,
    required this.placement,
    this.priority = 0,
  });

  factory SponsoredAd.fromJson(Map<String, dynamic> json) {
    return SponsoredAd(
      id: json['id'] as String,
      adType: AdTypeX.parse(json['ad_type'] as String?),
      productId: json['product_id'] as String?,
      sellerId: json['seller_id'] as String,
      title: json['title'] as String?,
      imageUrl: json['image_url'] as String?,
      linkUrl: json['link_url'] as String?,
      placement: json['placement'] as String? ?? 'search',
      priority: json['priority'] as int? ?? 0,
    );
  }
}
