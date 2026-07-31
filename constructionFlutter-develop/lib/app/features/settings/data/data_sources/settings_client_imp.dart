import 'package:constructionflutter/app/core/enums/enums.dart';
import 'package:constructionflutter/app/features/settings/data/data_sources/settings_client.dart';
import 'package:dio/dio.dart';

import '../../../../config/app_services.dart';
import '../../../../core/network/network_call.dart';
import '../../../../core/services/injector.dart';

class SettingsDataSourceImpl implements SettingsDataSource {
  @override
  Future<dynamic> changePassword({
    required String oldPassword,
    required String newPassword,
    required int userId,
  }) async {
    final Map<String, dynamic> response = await injector<NetworkCall>().request(
      AppServiceApi.changePassword,
      params: {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
        'userId': userId,
      },
      options: Options(method: Method.post.name),
    );

    return response;
  }

  @override
  Future<dynamic> updateImageProfile({
    required int userId,
    required int imageId,
  }) async {
    final Map<String, dynamic> response = await injector<NetworkCall>().request(
      AppServiceApi.updateImage,
      params: {'userId': userId, 'imageId': imageId},
      options: Options(method: Method.post.name),
    );

    return response;
  }

  @override
  Future<dynamic> updateUserProfile({
    required String firstName,
    required String lastName,
    required String function,
    required int? organizationId,
  }) async {
    final params = <String, dynamic>{
      'firstname': firstName,
      'lastname': lastName,
      'function': function,
      'isActive': true,
    };

    if (organizationId != null) {
      params['organizationId'] = organizationId;
    }

    final Map<String, dynamic> response = await injector<NetworkCall>().request(
      AppServiceApi.updateUser,
      params: params,
      options: Options(method: Method.patch.name),
    );

    return response;
  }

  @override
  Future<dynamic> deleteUser({required int userId}) async {
    final Map<String, dynamic> response = await injector<NetworkCall>().request(
      AppServiceApi.deactivateAccount(id: userId),
      params: {},
      options: Options(method: Method.post.name),
    );

    return response;
  }

  @override
  Future<dynamic> updateOrganizationProfile({
    required int organizationId,
    required String name,
    required String organismeType,
  }) async {
    final Map<String, dynamic> response = await injector<NetworkCall>().request(
      AppServiceApi.updateOrganization(id: organizationId),
      params: {'name': name, 'organismeType': organismeType},
      options: Options(method: Method.put.name),
    );

    return response;
  }
}
