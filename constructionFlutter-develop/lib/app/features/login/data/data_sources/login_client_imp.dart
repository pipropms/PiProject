import 'dart:convert';

import 'package:constructionflutter/app/core/enums/enums.dart';
import 'package:constructionflutter/app/features/login/data/data_sources/login_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../config/app_services.dart';
import '../../../../core/network/exceptions.dart';
import '../../../../core/network/network_call.dart';
import '../../../../core/services/injector.dart';
import '../models/user.dart';

class LoginDataSourceImpl implements LoginDataSource {
  @override
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    dynamic decodeBody(dynamic body) {
      if (body is String && body.trim().isNotEmpty) {
        try {
          return jsonDecode(body);
        } catch (_) {
          return body;
        }
      }
      return body;
    }

    String errorMessageFrom(dynamic body) {
      if (body is Map && body['message'] is List) {
        return (body['message'] as List).join('\n');
      }
      if (body is Map && body['message'] != null) {
        return body['message'].toString();
      }
      return body?.toString() ?? 'Login failed';
    }

    final params = {
      'email': email,
      'password': password,
    };
    final networkCall = injector<NetworkCall>();
    final dio = networkCall.dioHelper.dio;
    final baseUrl = dio.options.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final loginUrl = '$baseUrl${AppServiceApi.login}';

    try {
      debugPrint(
        '[AUTH DEBUG] Final baseUrl: $baseUrl',
      );
      debugPrint(
        '[AUTH DEBUG] Login URL: $loginUrl',
      );
      debugPrint(
        '[AUTH DEBUG] Login request body keys=${params.keys.toList()} email=$email passwordLength=${password.length}',
      );

      final response = await dio.request(
        AppServiceApi.login,
        data: params,
        options: Options(
          method: Method.post.name,
          validateStatus: (_) => true,
        ),
      );

      debugPrint('[AUTH DEBUG] Login response URL: ${response.realUri}');
      debugPrint(
        '[AUTH DEBUG] Login response statusCode: ${response.statusCode}',
      );
      debugPrint('[AUTH DEBUG] Login response.data: ${response.data}');

      final decodedBody = decodeBody(response.data);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return UserModel.fromJson(decodedBody['data']);
      }

      throw BadRequestException(message: errorMessageFrom(decodedBody));
    } on DioException catch (e) {
      debugPrint('[AUTH DEBUG] Login DioException type: ${e.type}');
      debugPrint(
        '[AUTH DEBUG] Login DioException URL: ${e.response?.realUri ?? loginUrl}',
      );
      debugPrint(
        '[AUTH DEBUG] Login DioException statusCode: ${e.response?.statusCode}',
      );
      debugPrint(
        '[AUTH DEBUG] Login DioException response.data: ${e.response?.data}',
      );
      rethrow;
    } catch (error) {
      debugPrint('[AUTH DEBUG] Login error: $error');
      rethrow;
    }
  }

  @override
  Future<dynamic?> forgetPassword({
    required String email,
  }) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.forgotPassword,
        params: {
          'email': email,
        },
        options: Options(method: Method.post.name),
      );
      print(response);
      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<dynamic?> verificationResetPasswordCode({
    required String email,
    required int resetCode,
  }) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.validateResetCode,
        params: {'email': email, 'resetCode': resetCode},
        options: Options(method: Method.post.name),
      );

      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<dynamic?> changePassword({
    required String email,
    required String resetCode,
    required String newPassword,
  }) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.resetPassword,
        params: {
          'email': email,
          'resetCode': resetCode,
          'newPassword': newPassword
        },
        options: Options(method: Method.post.name),
      );

      return response;
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<UserModel?> googleLogin({
    required String firebaseToken,
    required String email,
    String? name,
    String? photo,
  }) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.googleLogin,
        params: {
          'firebaseToken': firebaseToken,
          'email': email,
          'name': name,
          'photo': photo,
        },
        options: Options(method: Method.post.name),
      );

      return UserModel.fromJson(response['data'] ?? response);
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<UserModel?> googleRegister({required String firebaseToken}) async {
    try {
      print('Sending Google token to backend for registration: $firebaseToken');
      final response = await injector<NetworkCall>().request(
        AppServiceApi.googleRegister,
        params: {'firebaseToken': firebaseToken},
        options: Options(method: Method.post.name),
      );
      print('Backend response for Google registration: $response');

      if (response == null) {
        throw Exception('Null response from server');
      }

      if (response['data'] == null) {
        throw Exception('No data in response: $response');
      }

      return UserModel.fromJson(response['data'] ?? response);
    } catch (error) {
      print('Error during Google registration: $error');
      rethrow;
    }
  }

  @override
  Future<UserModel?> microsoftLogin({required String token}) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.microsoftLogin,
        params: {'token': token},
        options: Options(method: Method.post.name),
      );
      return UserModel.fromJson(response['data']);
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<UserModel?> microsoftRegister({required String token}) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.microsoftRegister,
        params: {'token': token},
        options: Options(method: Method.post.name),
      );
      return UserModel.fromJson(response['data']);
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<UserModel?> appleLogin({required String token}) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.appleLogin,
        params: {'token': token},
        options: Options(method: Method.post.name),
      );
      return UserModel.fromJson(response['data']);
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<UserModel?> appleRegister({required String token}) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.appleRegister,
        params: {'token': token},
        options: Options(method: Method.post.name),
      );
      return UserModel.fromJson(response['data']);
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<bool> updateDeviceToken(
      {required int userId, required String deviceToken}) async {
    try {
      final Map<String, dynamic> response =
          await injector<NetworkCall>().request(
        AppServiceApi.updateToken,
        params: {
          'deviceToken': deviceToken,
          'idUser': userId,
        },
        options: Options(method: Method.patch.name),
      );

      return response['success'] ?? false;
    } catch (error) {
      return false;
    }
  }
}
