class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.avatar,
  });

  final int id;
  final String email;
  final String firstName;
  final String lastName;
  final String avatar;

  String get fullName => '$firstName $lastName';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      email: (json['email'] as String?) ?? '',
      firstName: (json['first_name'] as String?) ?? '',
      lastName: (json['last_name'] as String?) ?? '',
      avatar: (json['avatar'] as String?) ?? '',
    );
  }
}

class UsersPageResult {
  const UsersPageResult({
    required this.page,
    required this.totalPages,
    required this.users,
  });

  final int page;
  final int totalPages;
  final List<UserModel> users;

  bool get hasMore => page < totalPages;
}