class MockStore {
  final String id;
  final String name;
  final String logoUrl;
  final String category;
  final double rating;
  final int productCount;

  const MockStore({
    required this.id,
    required this.name,
    required this.logoUrl,
    required this.category,
    required this.rating,
    required this.productCount,
  });
}

final List<MockStore> mockStores = [
  const MockStore(
    id: 's1',
    name: 'Loja Oficial Banca',
    logoUrl: 'https://picsum.photos/seed/store1/100/100',
    category: 'Moda',
    rating: 4.8,
    productCount: 156,
  ),
  const MockStore(
    id: 's2',
    name: 'Moda Maputo',
    logoUrl: 'https://picsum.photos/seed/store2/100/100',
    category: 'Moda',
    rating: 4.7,
    productCount: 89,
  ),
  const MockStore(
    id: 's3',
    name: 'TechMoz',
    logoUrl: 'https://picsum.photos/seed/store3/100/100',
    category: 'Electrónica',
    rating: 4.5,
    productCount: 234,
  ),
  const MockStore(
    id: 's4',
    name: 'Casa & Lar',
    logoUrl: 'https://picsum.photos/seed/store4/100/100',
    category: 'Casa',
    rating: 4.3,
    productCount: 67,
  ),
  const MockStore(
    id: 's5',
    name: 'Beleza Natural',
    logoUrl: 'https://picsum.photos/seed/store5/100/100',
    category: 'Beleza',
    rating: 4.9,
    productCount: 112,
  ),
  const MockStore(
    id: 's6',
    name: 'SportZone MZ',
    logoUrl: 'https://picsum.photos/seed/store6/100/100',
    category: 'Desporto',
    rating: 4.6,
    productCount: 78,
  ),
];
