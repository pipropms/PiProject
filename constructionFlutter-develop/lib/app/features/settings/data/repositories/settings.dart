import 'package:dartz/dartz.dart';
import '../../../../core/network/failures.dart';

abstract class SettingsRepository {
  Future<Either<Failure, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
    required int userId,
  });

  Future<Either<Failure, dynamic>> updateImageProfile({
    required int userId,
    required int imageId,
  });

  Future<Either<Failure, dynamic>> updateUserProfile({
    required String firstName,
    required String lastName,
    required String function,
    required int? organizationId,
  });

  Future<Either<Failure, dynamic>> deleteUser({required int userId});

  Future<Either<Failure, dynamic>> updateOrganizationProfile({
    required int organizationId,
    required String name,
    required String organismeType,
  });
}
