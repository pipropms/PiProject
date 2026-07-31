import 'package:dartz/dartz.dart';

import '../../../../core/helpers/failure_helper.dart';
import '../../../../core/network/failures.dart';
import '../../../../core/network/network_info.dart';
import '../data_sources/zone_client_impl.dart';
import '../models/zone_model.dart';
import 'zone.dart';

class ZoneRepoImpl implements ZoneRepository {
  ZoneRepoImpl({
    required this.networkInfo,
    required this.zoneDataSource,
  });

  final NetworkInfo networkInfo;
  final ZoneDataSourceImpl zoneDataSource;

  @override
  Future<Either<Failure, Map<String, dynamic>>> addZone(
    ZoneModel zoneModel,
  ) {
    return FailureHelper.instance(
      method: () async => zoneDataSource.addZone(zoneModel),
      networkInfo: networkInfo,
    );
  }

  @override
  Future<Either<Failure, List<ZoneModel>?>> getAllZoneByProjectId(
    int idProject,
  ) {
    return FailureHelper.instance(
      method: () async => zoneDataSource.getAllZoneByProjectId(idProject),
      networkInfo: networkInfo,
    );
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> deleteZone(int id) {
    return FailureHelper.instance(
      method: () async => zoneDataSource.deleteZone(id),
      networkInfo: networkInfo,
    );
  }
}