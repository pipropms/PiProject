import '../models/subscription_model.dart';

abstract class SubscriptionDataSource {
  Future<List<SubscriptionModel?>?> getSubscriptionsByProjectId(
    int idProject,
    int companyId,
  );

  Future<List<SubscriptionModel?>?> getSubscriptionsByUserId(
    int userId,
    int companyId,
  );

  Future<List<SubscriptionModel?>?> getSubscriptionsByUserOnly(int userId);

  Future<List<SubscriptionModel?>?> getCurrentSubscriptionByUser(int userId);

  Future<Map<String, dynamic>> paidSubscription(
    int idSubscription,
    String konnectIdPaiment,
    List<int> userIds,
  );

  Future<Map<String, dynamic>> downloadInvoice(
    int idSubscription,
  );
}
