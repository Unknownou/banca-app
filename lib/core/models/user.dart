class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;
  final String province;
  final bool isSeller;
  final bool isAdmin;
  final DateTime createdAt;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.avatarUrl,
    required this.province,
    this.isSeller = false,
    this.isAdmin = false,
    required this.createdAt,
  });
}
