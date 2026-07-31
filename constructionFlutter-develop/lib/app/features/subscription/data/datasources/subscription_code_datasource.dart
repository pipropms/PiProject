import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/helpers/dio_helper.dart';
import '../../../../core/helpers/hive_helper.dart';
import '../../../../core/network/failures.dart';
import '../../../../core/services/injector.dart';

abstract class SubscriptionCodeDataSource {
  Future<Either<Failure, Map<String, dynamic>>> verifySubscriptionCode(
    String code,
  );

  Future<Either<Failure, Map<String, dynamic>>> useSubscriptionCode(
    String code,
  );
}

class SubscriptionCodeDataSourceImpl implements SubscriptionCodeDataSource {
  final Dio _dio = injector<DioHelper>().dio;

  @override
  Future<Either<Failure, Map<String, dynamic>>> verifySubscriptionCode(
    String code,
  ) async {
    try {
      final response = await _dio.get(
        '/subscription-codes/verify/$code',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${injector<HiveHelper>().getToken()}',
          },
          responseType: ResponseType.json,
        ),
      );

      if (response.statusCode == 200) {
        return Right(response.data);
      } else {
        return Left(ServerFailure(
          message:
              response.data['message'] ?? 'Failed to verify subscription code',
        ));
      }
    } on DioException catch (e) {
      return Left(ServerFailure(
        message:
            e.response?.data['message'] ?? 'Failed to verify subscription code',
      ));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> useSubscriptionCode(
    String code,
  ) async {
    try {
      final response = await _dio.post(
        '/subscription-codes/use/$code',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${injector<HiveHelper>().getToken()}',
          },
          responseType: ResponseType.json,
        ),
      );

      if (response.statusCode == 200) {
        return Right(response.data);
      } else {
        return Left(ServerFailure(
          message: response.data['message'] ?? 'Failed to use subscription code',
        ));
      }
    } on DioException catch (e) {
      return Left(ServerFailure(
        message:
            e.response?.data['message'] ?? 'Failed to use subscription code',
      ));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
