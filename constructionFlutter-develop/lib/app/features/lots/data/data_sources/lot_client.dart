import '../models/lot_model.dart';
import '../models/predefined_lot_model.dart';

abstract class LotDataSource {

  Future<Map<String, dynamic>> addLot(LotModel lotModel);
  Future<Map<String, dynamic>> updateLot(LotModel lotModel);
  Future<List<LotModel?>?> getAllLotsById(int idProject);
  Future<List<PredefinedLotModel>?> getPredefinedLots();
  Future<List<PredefinedLotModel>?> getLotsByProjectId(int projectId);

}
