import 'package:constructionflutter/app/core/enums/enums.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../config/app_services.dart';
import '../../../../core/network/network_call.dart';
import '../../../../core/services/injector.dart';
import '../../../login/data/models/user.dart';
import '../../../subscription/data/models/subscription_model.dart';
import '../models/config_model.dart';
import '../models/organization.dart';
import '../models/permission_model.dart';
import '../models/planning.dart';
import '../models/project.dart';
import '../models/role.dart';
import '../models/user-project-payment-model.dart';
import 'home_client.dart';

class HomeDataSourceImpl implements HomeDataSource {
  @override
  Future<List<ProjectModel>?> getAllProject() async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getProjects,
        options: Options(
          method: Method.get.name,
        ),
      );
      final List<ProjectModel>? projectModels =
          ProjectModelMapper.transformToModel(response['data']);
      return projectModels;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<List<UserProjectPaymentModel>?> getUserProjectPaymentStatus(
      int userId) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getUserProjectPaymentStatus(userId: userId),
        options: Options(
          method: Method.get.name,
        ),
      );
      final List<UserProjectPaymentModel>? projectModels =
          UserProjectPaymentModelMapper.transformToModel(response['data']);
      return projectModels;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> addProject(ProjectModel project) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.createProject,
        params: project.toJson(),
        options: Options(
          method: Method.post.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> updateProject(ProjectModel project) async {
    try {
      print(project.toJson());
      final response = await injector<NetworkCall>().request(
        AppServiceApi.updateProject(id: project.id!),
        params: project.toJson(),
        options: Options(
          method: Method.patch.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> archiveProject(int idProject) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.archiveProject(id: idProject),
        options: Options(
          method: Method.patch.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> deleteProject(int idProject) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.deleteProject(id: idProject),
        options: Options(
          method: Method.delete.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> getProjectById(int idProject) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getProjectById(id: idProject),
        options: Options(
          method: Method.get.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> addPlanning(Planning planning) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.createPlanning,
        params: planning.toJson(),
        options: Options(
          method: Method.post.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> updatePlanning(Planning planning) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.updatePlanning(id: planning.id!),
        params: planning.toJson(),
        options: Options(
          method: Method.patch.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> deletePlanning(int idPlanning) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.deletePlanning(id: idPlanning),
        options: Options(
          method: Method.delete.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<List<User>?> getAllUsers({
    int? projectId,
    int? companyId,
    int? organizationId,
  }) async {
    try {
      final queryParameters = <String, dynamic>{
        if (projectId != null) 'projectId': projectId,
        if (companyId != null) 'companyId': companyId,
        if (organizationId != null) 'organizationId': organizationId,
      };
      debugPrint(
        '[AddUser][API] GET ${AppServiceApi.getAllUsers} '
        'query=$queryParameters',
      );
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getAllUsers,
        queryParameters: queryParameters,
        options: Options(
          method: Method.get.name,
        ),
      );
      debugPrint('[AddUser][API] raw response=$response');
      final rawUsers = response['data'];
      debugPrint(
        '[AddUser][API] raw users count='
        '${rawUsers is List ? rawUsers.length : 0}',
      );
      final List<User>? usersModels =
          UserModelMapper.transformToModel(rawUsers);
      debugPrint(
        '[AddUser][API] parsed users count=${usersModels?.length ?? 0}',
      );

      return usersModels;
    } catch (error) {
      debugPrint('[AddUser][API] failed to load company users: $error');
      rethrow;
    }
  }

  @override
  Future<List<OrganizationModel>?> getAllOrganizations() async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getOrganizations,
        options: Options(
          method: Method.get.name,
        ),
      );
      final List<OrganizationModel>? organizationsModels =
          OrganizationModelMapper.transformToModel(response['data']);
      return organizationsModels;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<List<RoleModel>?> getAllRoles() async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getRoles,
        options: Options(
          method: Method.get.name,
        ),
      );
      final List<RoleModel>? usersModels =
          RoleModelMapper.transformToModel(response['data']);
      return usersModels;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> addUserProjectRole({
    required int projectId,
    required int userId,
    required List<String> listSlugs,
    required String role,
    required String status,
  }) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.createUserProjectRole,
        params: {
          'projectId': projectId,
          'userId': userId,
          'role': role,
          'status': status,
        },
        options: Options(
          method: Method.post.name,
        ),
      );

      final permissionSlugs = listSlugs
          .map((slug) => slug.trim())
          .where((slug) => slug.isNotEmpty)
          .toSet();

      for (final permissionSlug in permissionSlugs) {
        await injector<NetworkCall>().request(
          AppServiceApi.createUserProjectPermission,
          params: {
            'projectId': projectId,
            'userId': userId,
            'permissionSlug': permissionSlug,
          },
          options: Options(
            method: Method.post.name,
          ),
        );
      }

      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> deleteUserProject(int userProjectId) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.deleteUserProject(id: userProjectId),
        options: Options(
          method: Method.delete.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> addRole({
    required String nameRole,
    required String slugRole,
    required List<String> permissionSlugs,
  }) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.createRole,
        params: {
          'name': nameRole,
          'slug': slugRole,
          'permissionSlugs': permissionSlugs,
        },
        options: Options(
          method: Method.post.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<ConfigModel?> getDefaultConfig() async {
    try {
      final response = await injector<NetworkCall>().request(
        '/config/default',
        options: Options(
          method: Method.get.name,
        ),
      );
      final ConfigModel? configModel =
          ConfigModelMapper.transformToModel(response);
      return configModel;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> updatePayment(
      UserSubscriptionModel paymentData) async {
    try {
      final response = await injector<NetworkCall>().request(
        '/subscriptions/update-payment-for-user',
        options: Options(
          method: Method.post.name,
        ),
        params: paymentData.toJson(),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<PermissionProjectModel> getProjectNameAndPermissions(
      int projectId, int userId) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getProjectNameAndPermissions(
            projectId: projectId, userId: userId),
        options: Options(
          method: Method.get.name,
        ),
      );
      final PermissionProjectModel usersModels =
          PermissionProjectModel.fromJson(response['data']);
      return usersModels;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> updateProjectLots(
      int projectId, List<int> lotIds) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.updateProject(id: projectId),
        params: {'lotIds': lotIds},
        options: Options(
          method: Method.patch.name,
        ),
      );
      return response;
    } catch (error) {
      rethrow;
    }
  }
}
