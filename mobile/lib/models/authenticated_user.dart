import 'user_role.dart';

class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    required this.email,
    required this.role,
  });

  final String id;
  final String email;
  final UserRole role;
}
