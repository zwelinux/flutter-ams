enum UserRole { staff, admin }

class AppSession {
  const AppSession({
    required this.role,
    required this.code,
    required this.displayName,
    this.email = '',
  });

  final UserRole role;
  final String code;
  final String displayName;
  final String email;
}
