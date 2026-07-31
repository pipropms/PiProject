import 'package:constructionflutter/app/core/enums/enums.dart';
import 'package:dio/dio.dart';

import '../../../../config/app_services.dart';
import '../../../../config/base_url_config.dart';
import '../../../../core/network/network_call.dart';
import '../../../../core/services/injector.dart';
import '../models/activity.dart';
import '../models/task.dart';
import 'activity_client.dart';

class ActivityDataSourceImpl implements ActivityDataSource {
  @override
  Future<Map<String, dynamic>> addActivity(ActivityModel activityModel) async {
    try {
      print(activityModel.toJson());
      final response = await injector<NetworkCall>().request(
        AppServiceApi.createActivity,
        params: activityModel.toJson(),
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
  Future<Map<String, dynamic>> updateActivity(
      int activityId, ActivityModel activityModel) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.updateActivity(id: activityId),
        params: activityModel.toJson(),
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
  Future<List<TaskModel>?> getAllTasks() async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getTasks,
        options: Options(
          method: Method.get.name,
        ),
      );
      final List<TaskModel>? projectModels =
          TaskModelMapper.transformToModel(response['data']);
      return projectModels;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<List<ActivityModel>?> getAllActivityByProjectId(int idProject) async {
    try {
      final url = AppServiceApi.getActivityByProjectId(id: idProject);
      print(
          '[ACTIVITY] getAllActivityByProjectId - projectId used: $idProject');
      print(
          '[ACTIVITY] getAllActivityByProjectId - URL called: ${BaseUrlConfig.getBaseUrl}$url');
      final response = await injector<NetworkCall>().request(
        url,
        options: Options(
          method: Method.get.name,
        ),
      );
      print(
          '[ACTIVITY] getAllActivityByProjectId - API response received: $response');
      final data = _responseData(response);
      print('[ACTIVITY] getAllActivityByProjectId - response data: $data');
      final List<ActivityModel>? activityModels =
          ActivityModelMapper.transformToModel(data);
      print(
          '[ACTIVITY] getAllActivityByProjectId - activities loaded count: ${activityModels?.length ?? 0}');
      if (activityModels != null) {
        for (final a in activityModels) {
          print(
              '[ACTIVITY]   - id=${a.id}, name=${a.name}, lotId=${a.lotId}, lotName=${a.lotName}');
        }
      }
      return activityModels;
    } catch (error) {
      print('[ACTIVITY] getAllActivityByProjectId ERROR: $error');
      rethrow;
    }
  }

  @override
  Future<List<ActivityModel>?> getActivitiesByProjectLots(int projectId) async {
    try {
      final url =
          AppServiceApi.getActivitiesByProjectLots(projectId: projectId);
      print(
          '[ACTIVITY] getActivitiesByProjectLots - projectId used: $projectId');
      print(
          '[ACTIVITY] getActivitiesByProjectLots - URL called: ${BaseUrlConfig.getBaseUrl}$url');
      final response = await injector<NetworkCall>().request(
        url,
        options: Options(
          method: Method.get.name,
        ),
      );
      print(
          '[ACTIVITY] getActivitiesByProjectLots - API response received: $response');
      final data = _responseData(response);
      print('[ACTIVITY] getActivitiesByProjectLots - response data: $data');
      final List<ActivityModel>? activityModels =
          ActivityModelMapper.transformToModel(data);
      print(
          '[ACTIVITY] getActivitiesByProjectLots - activities loaded count: ${activityModels?.length ?? 0}');
      if (activityModels != null) {
        for (final a in activityModels) {
          print(
              '[ACTIVITY]   - id=${a.id}, name=${a.name}, lotId=${a.lotId}, lotName=${a.lotName}, isPredefined=${a.isPredefined}');
        }
      }
      return activityModels;
    } catch (error) {
      print('[ACTIVITY] getActivitiesByProjectLots ERROR: $error');
      rethrow;
    }
  }

  dynamic _responseData(dynamic response) {
    if (response is List) {
      return response;
    }
    if (response is Map && response.containsKey('data')) {
      return response['data'];
    }
    return response;
  }
}
