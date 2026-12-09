class BoardMember {
  const BoardMember({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
  });

  final String userId;
  final String name;
  final String email;
  final String role;

  factory BoardMember.fromJson(Map<String, dynamic> json) {
    return BoardMember(
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'editor').toString(),
    );
  }
}
