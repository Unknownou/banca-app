class AdminStats {
  final int totalUsers;
  final int totalSellers;
  final int totalProducts;
  final int totalOrders;
  final double totalRevenue;
  final double totalCommissions;
  final int pendingApprovals;

  const AdminStats({
    required this.totalUsers,
    required this.totalSellers,
    required this.totalProducts,
    required this.totalOrders,
    required this.totalRevenue,
    required this.totalCommissions,
    required this.pendingApprovals,
  });
}

const mockAdminStats = AdminStats(
  totalUsers: 12450,
  totalSellers: 342,
  totalProducts: 8920,
  totalOrders: 45230,
  totalRevenue: 15800000,
  totalCommissions: 2370000,
  pendingApprovals: 8,
);

final mockAdminUsers = [
  {
    'name': 'Maria Silva',
    'email': 'maria@email.com',
    'type': 'buyer',
    'status': 'active',
    'date': '2026-01-15',
  },
  {
    'name': 'Pedro Nunes',
    'email': 'pedro@email.com',
    'type': 'seller',
    'status': 'active',
    'date': '2026-02-20',
  },
  {
    'name': 'Ana Costa',
    'email': 'ana@email.com',
    'type': 'buyer',
    'status': 'active',
    'date': '2026-03-10',
  },
  {
    'name': 'Carlos Matos',
    'email': 'carlos@email.com',
    'type': 'seller',
    'status': 'pending',
    'date': '2026-04-05',
  },
  {
    'name': 'Luísa Tembe',
    'email': 'luisa@email.com',
    'type': 'buyer',
    'status': 'suspended',
    'date': '2026-05-18',
  },
  {
    'name': 'João Macamo',
    'email': 'joao@email.com',
    'type': 'seller',
    'status': 'active',
    'date': '2026-06-01',
  },
];

final mockAdminSellers = [
  {
    'name': 'Loja Oficial Banca',
    'owner': 'Pedro Nunes',
    'products': '156',
    'revenue': '2.5M MT',
    'status': 'verified',
  },
  {
    'name': 'TechMoz',
    'owner': 'Carlos Matos',
    'products': '234',
    'revenue': '4.1M MT',
    'status': 'verified',
  },
  {
    'name': 'Moda Maputo',
    'owner': 'Ana Costa',
    'products': '89',
    'revenue': '1.2M MT',
    'status': 'verified',
  },
  {
    'name': 'Casa & Lar',
    'owner': 'João Macamo',
    'products': '67',
    'revenue': '890K MT',
    'status': 'pending',
  },
  {
    'name': 'Beleza Natural',
    'owner': 'Luísa Tembe',
    'products': '112',
    'revenue': '1.8M MT',
    'status': 'verified',
  },
];
