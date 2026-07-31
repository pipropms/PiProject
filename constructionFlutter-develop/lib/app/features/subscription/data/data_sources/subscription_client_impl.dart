import 'package:dio/dio.dart';

import '../../../../config/app_services.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/network/network_call.dart';
import '../../../../core/services/injector.dart';
import '../models/subscription_model.dart';
import 'subscription_client.dart';

class SubscriptionDataSourceImpl implements SubscriptionDataSource {
  @override
  Future<List<SubscriptionModel>?> getSubscriptionsByProjectId(
    int idProject,
    int companyId,
  ) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.getSubscriptionsByProjectId(
          idProject,
          companyId,
        ),
        options: Options(
          method: Method.get.name,
        ),
      );

      return SubscriptionModelMapper.transformToModel(response);
    } catch (_) {
      rethrow;
    }
  }

  @override
  Future<List<SubscriptionModel>?> getSubscriptionsByUserId(
    int userId,
    int companyId,
  ) async {
    final response = await injector<NetworkCall>().request(
      AppServiceApi.getSubscriptionsByUserId(
        userId,
        companyId,
      ),
      options: Options(
        method: Method.get.name,
      ),
    );

    return SubscriptionModelMapper.transformToModel(response);
  }

  @override
  Future<List<SubscriptionModel>?> getSubscriptionsByUserOnly(
    int userId,
  ) async {
    final response = await injector<NetworkCall>().request(
      AppServiceApi.getSubscriptionsByUserOnly(userId: userId),
      options: Options(
        method: Method.get.name,
      ),
    );

    return SubscriptionModelMapper.transformToModel(response);
  }

  @override
  Future<List<SubscriptionModel>?> getCurrentSubscriptionByUser(
    int userId,
  ) async {
    final response = await injector<NetworkCall>().request(
      AppServiceApi.getCurrentSubscriptionByUser(userId: userId),
      options: Options(
        method: Method.get.name,
      ),
    );

    return SubscriptionModelMapper.transformToModel(response);
  }

  @override
  Future<Map<String, dynamic>> paidSubscription(
    int idSubscription,
    String konnectIdPaiment,
    List<int> userIds,
  ) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.updateSubscription(id: idSubscription),
        params: {
          'status': 'paid',
          'paymentStatus': 'paid',
          'konnectIdPaiment': konnectIdPaiment,
          'userIds': userIds,
        },
        options: Options(
          method: Method.patch.name,
        ),
      );

      return Map<String, dynamic>.from(response);
    } catch (_) {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> downloadInvoice(
    int idSubscription,
  ) async {
    try {
      final response = await injector<NetworkCall>().request(
        AppServiceApi.downloadInvoiceBySub(idSubscription),
        options: Options(
          method: Method.get.name,
          responseType: ResponseType.bytes,
        ),
      );

      return {
        'data': response,
      };
    } catch (_) {
      rethrow;
    }
  }
}
