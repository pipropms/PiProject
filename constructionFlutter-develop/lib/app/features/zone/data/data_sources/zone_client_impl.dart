import 'package:constructionflutter/app/core/enums/enums.dart';
import 'package:dio/dio.dart';

import '../../../../config/app_services.dart';
import '../../../../core/network/network_call.dart';
import '../../../../core/services/injector.dart';
import '../models/zone_model.dart';
import 'zone_client.dart';

class ZoneDataSourceImpl implements ZoneDataSource {
  @override
  Future<Map<String, dynamic>> addZone(ZoneModel zoneModel) async {
    final body = zoneModel.toJson();

    print('CREATE ZONE BODY: $body');

    final response = await injector<NetworkCall>().request(
      AppServiceApi.createZone,
      params: body,
      options: Options(
        method: Method.post.name,
      ),
    );

    return response;
  }

  @override
  Future<List<ZoneModel>?> getAllZoneByProjectId(int idProject) async {
    final response = await injector<NetworkCall>().request(
      AppServiceApi.getZonesByProjectId(id: idProject),
      options: Options(
        method: Method.get.name,
      ),
    );

    return ZoneModelMapper.transformToModel(response['data']);
  }

  @override
  Future<Map<String, dynamic>> deleteZone(int id) async {
    final response = await injector<NetworkCall>().request(
      AppServiceApi.deleteZone(id: id),
      options: Options(
        method: Method.delete.name,
      ),
    );

    return response;
  }
}