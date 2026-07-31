abstract class SettingsDataSource {
  Future<dynamic> changePassword({
    required String oldPassword,
    required String newPassword,
    required int userId,
  });

  Future<dynamic> updateImageProfile({
    required int userId,
    required int imageId,
  });

  Future<dynamic> updateUserProfile({
    required String firstName,
    required String lastName,
    required String function,
    required int? organizationId,
  });

  Future<dynamic> deleteUser({required int userId});

  Future<dynamic> updateOrganizationProfile({
    required int organizationId,
    required String name,
    required String organismeType,
  });
}
