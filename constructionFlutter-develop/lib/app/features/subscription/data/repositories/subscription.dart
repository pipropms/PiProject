import 'package:dartz/dartz.dart';

import '../../../../core/network/failures.dart';
import '../models/subscription_model.dart';

abstract class SubscriptionRepository {
  Future<Either<Failure, List<SubscriptionModel?>?>>
      getSubscriptionsByProjectId(
    int idProject,
    int companyId,
  );

  Future<Either<Failure, List<SubscriptionModel?>?>> getSubscriptionsByUserId(
    int userId,
    int companyId,
  );

  Future<Either<Failure, List<SubscriptionModel?>?>> getSubscriptionsByUserOnly(
      int userId);

  Future<Either<Failure, List<SubscriptionModel?>?>>
      getCurrentSubscriptionByUser(int userId);

  Future<Either<Failure, Map<String, dynamic>>> paidSubscription(
    int idSubscription,
    String konnectIdPaiment,
    List<int> userIds,
  );

  Future<Either<Failure, Map<String, dynamic>>> downloadInvoice(
    int idSubscription,
  );
}
