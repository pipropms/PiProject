import 'package:dartz/dartz.dart';

import '../../../../core/helpers/failure_helper.dart';
import '../../../../core/network/failures.dart';
import '../../../../core/network/network_info.dart';
import '../data_sources/settings_client_imp.dart';
import 'settings.dart';

class SettingsRepoImpl implements SettingsRepository {
  final NetworkInfo networkInfo;
  final SettingsDataSourceImpl settingsDataSource;

  SettingsRepoImpl({
    required this.networkInfo,
    required this.settingsDataSource,
  });

  @override
  Future<Either<Failure, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
    required int userId,
  }) => FailureHelper.instance(
    method: () async => await settingsDataSource.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
      userId: userId,
    ),
    networkInfo: networkInfo,
  );

  @override
  Future<Either<Failure, dynamic>> updateImageProfile({
    required int userId,
    required int imageId,
  }) => FailureHelper.instance(
    method: () async => await settingsDataSource.updateImageProfile(
      userId: userId,
      imageId: imageId,
    ),
    networkInfo: networkInfo,
  );

  @override
  Future<Either<Failure, dynamic>> updateUserProfile({
    required String firstName,
    required String lastName,
    required String function,
    required int? organizationId,
  }) => FailureHelper.instance(
    method: () async => await settingsDataSource.updateUserProfile(
      firstName: firstName,
      lastName: lastName,
      function: function,
      organizationId: organizationId,
    ),
    networkInfo: networkInfo,
  );

  @override
  Future<Either<Failure, dynamic>> deleteUser({required int userId}) =>
      FailureHelper.instance(
        method: () async => await settingsDataSource.deleteUser(userId: userId),
        networkInfo: networkInfo,
      );

  @override
  Future<Either<Failure, dynamic>> updateOrganizationProfile({
    required int organizationId,
    required String name,
    required String organismeType,
  }) => FailureHelper.instance(
    method: () async => await settingsDataSource.updateOrganizationProfile(
      organizationId: organizationId,
      name: name,
      organismeType: organismeType,
    ),
    networkInfo: networkInfo,
  );
}
