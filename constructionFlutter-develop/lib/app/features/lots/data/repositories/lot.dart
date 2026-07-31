import 'package:dartz/dartz.dart';

import '../../../../core/network/failures.dart';
import '../models/lot_model.dart';
import '../models/predefined_lot_model.dart';

abstract class LotRepository {

  Future<Either<Failure, Map<String, dynamic>>> addLot(LotModel lotModel);
  Future<Either<Failure, Map<String, dynamic>>> updateLot(LotModel lotModel);
  Future<Either<Failure, List<LotModel>?>> getAllLotsById(int idProject);
  Future<Either<Failure, List<PredefinedLotModel>?>> getPredefinedLots();
  Future<Either<Failure, List<PredefinedLotModel>?>> getLotsByProjectId(int projectId);

}
