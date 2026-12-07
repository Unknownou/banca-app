class PaginatedResponse<T> {
  final List<T> items;
  final int totalItems;
  final int page;
  final int limit;

  const PaginatedResponse({
    required this.items,
    required this.totalItems,
    required this.page,
    required this.limit,
  });

  bool get hasMore => page * limit < totalItems;
  int get totalPages => (totalItems / limit).ceil();

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    return PaginatedResponse(
      items: (json['items'] as List)
          .map((i) => fromJsonT(i as Map<String, dynamic>))
          .toList(),
      totalItems: json['total_items'] as int,
      page: json['page'] as int,
      limit: json['limit'] as int,
    );
  }

  Map<String, dynamic> toJson(Map<String, dynamic> Function(T) toJsonT) {
    return {
      'items': items.map(toJsonT).toList(),
      'total_items': totalItems,
      'page': page,
      'limit': limit,
    };
  }
}
