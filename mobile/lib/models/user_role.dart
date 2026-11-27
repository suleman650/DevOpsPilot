enum UserRole { admin, viewer }

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
        UserRole.admin => 'Admin',
        UserRole.viewer => 'Viewer',
      };
}
