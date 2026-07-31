import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../core/core.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../../core/services/firebase_messaging_service.dart';
import '../../../../../core/services/google_auth_service.dart';
import '../../../../../core/services/microsoft_auth_service.dart';
import '../../../../notification/presentation/manager/controller/notification_controller.dart';
import '../../../data/models/user.dart';
import '../../../data/repositories/login_repo.dart';
import '../../pages/complete_profile_screen.dart';
import '../bindings/complete_profile_binding.dart';

class LoginController extends GetxController with StateMixin<LoginController> {
  LoginController();

  // Login form controllers
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  GlobalKey<FormState> formKey = GlobalKey<FormState>(debugLabel: 'login_form');
  RxBool isLoading = false.obs;

  Future<void> login({required BuildContext context}) async {
    if (formKey.currentState?.validate() ?? false) {
      isLoading.value = true;

      try {
        final email = emailController.text.trim();
        final password = passwordController.text;

        debugPrint(
          '[AUTH DEBUG] Login submit email=$email passwordLength=${password.length}',
        );

        final result = await injector<LoginRepoImpl>().login(
          password: password,
          email: email,
        );
        await result.fold(
          (l) {
            debugPrint('[AUTH DEBUG] Login failed: ${l.message}');
            final message = l.message.trim().isNotEmpty
                ? l.message
                : 'Mot de passe ou login incorrect';
            Helper.showSnackBar(
              message,
              context,
              SnackBarType.error,
            );
          },
          (r) async {
            await _handleSuccessfulAuth(
              r!,
              context,
              'Connexion réussie avec succès',
            );
          },
        );
      } catch (e) {
        Get.snackbar('Error', 'Error during logging in: $e');
      } finally {
        isLoading.value = false;
      }
    }
  }

  Future<void> showGoogleCustomPopup({
    required BuildContext context,
    bool isLogin = true,
  }) async {
    debugPrint('[GOOGLE FLOW] Custom popup opened');

    final confirmed = await Get.dialog<bool>(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 38,
                backgroundColor: Color(0xFFFFF3E8),
                child: Icon(
                  Icons.construction_rounded,
                  size: 42,
                  color: AppColors.primaryColor,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Continuer avec Google',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              const Text(
                'Connectez-vous à PI Project avec votre compte Google.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF6B7280),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Get.back(result: true),
                  child: const Text('Continuer'),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Annuler'),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );

    if (confirmed == true) {
      debugPrint('[GOOGLE FLOW] User confirmed popup');
      await handleGoogleSignIn(context: context, isLogin: isLogin);
    }
  }

  Future<void> _handleSuccessfulAuth(
    UserModel response,
    BuildContext context,
    String message,
  ) async {
    final user = response.user;
    final token = response.token;

    if (user == null || token == null || token.isEmpty) {
      Helper.showSnackBar(
        'Données utilisateur invalides.',
        context,
        SnackBarType.error,
      );
      return;
    }

    await injector<HiveHelper>().setToken(token);
    await injector<HiveHelper>().setUser(user);

    clearData();

    if (user.isActive == false) {
      await Get.offAll(
        () => CompleteProfileScreen(),
        binding: CompleteProfileBinding(),
      );
      return;
    }

    final subscriptionAccessService = injector<SubscriptionAccessService>();
    final isSubscriptionExpired =
        await subscriptionAccessService.refresh(redirect: false);

    if (isSubscriptionExpired) {
      await Get.offAllNamed(AppRoutes.SUBSCRIPTION);
      if (!context.mounted) return;
      Helper.showSnackBar(
        SubscriptionAccessService.expiredMessage,
        context,
        SnackBarType.error,
      );
      return;
    }

    try {
      final messagingService = FirebaseMessagingService();
      await messagingService.initialize();

      final fcmToken = await messagingService.getToken();
      final userId = user.id;

      if (fcmToken != null && userId != null) {
        await messagingService.updateUserToken(fcmToken, userId);
      }
    } catch (e) {
      debugPrint('Error updating FCM token: $e');
    }

    try {
      final notificationController = Get.put(NotificationController());
      await notificationController.getCountNotificationByUserId();
      await notificationController.getAllNotificationByUserId();
    } catch (e) {
      debugPrint('Error loading initial notifications: $e');
    }

    await Future.delayed(const Duration(milliseconds: 300));
    await Get.offAllNamed(AppRoutes.HOME);
    if (!context.mounted) return;
    Helper.showSnackBar(message, context, SnackBarType.success);

    isLoading.value = false;
  }

  // Google Sign In
  Future<void> completeProfile({
    required String firstName,
    required String lastName,
    required String phone,
    required String function,
  }) async {
    try {
      isLoading.value = true;
      final user = injector<HiveHelper>().getUser();

      if (user != null) {
        // Update local user data
        user.firstname = firstName;
        user.lastname = lastName;
        user.phone = phone;
        user.function = function;
        user.isActive = true; // Mark as active after completing profile

        // Save updated user data
        await injector<HiveHelper>().setUser(user);

        // Here you would typically make an API call to update the user's profile on the server
        // For example:
        // final result = await injector<LoginRepoImpl>().updateProfile(
        //   userId: user.id!,
        //   firstName: firstName,
        //   lastName: lastName,
        //   phone: phone,
        //   function: function,
        // );

        // After successful update, proceed to home
        final notificationController = Get.put(NotificationController());
        await notificationController.getCountNotificationByUserId();
        await notificationController.getAllNotificationByUserId();

        await Get.offAllNamed(AppRoutes.HOME);
        Get.snackbar(
          'Success',
          'Profile updated successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to update profile. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      rethrow;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> handleGoogleSignIn({
    required BuildContext context,
    bool isLogin = true,
  }) async {
    try {
      isLoading.value = true;
      final googleAuth = await GoogleAuthService.signIn();
      if (!context.mounted) return;

      final result = isLogin
          ? await injector<LoginRepoImpl>().googleLogin(
              firebaseToken: googleAuth.firebaseToken,
              email: googleAuth.email,
              name: googleAuth.displayName,
              photo: googleAuth.photoUrl,
            )
          : await injector<LoginRepoImpl>().googleRegister(
              firebaseToken: googleAuth.firebaseToken,
            );
      if (!context.mounted) return;

      await result.fold(
        (l) {
          final message = l.message.isNotEmpty
              ? l.message
              : isLogin
              ? 'Erreur lors de la connexion avec Google'
              : 'Erreur lors de l\'inscription avec Google';

          if (Helper.shouldHideUnverifiedExceptionMessage(message)) return;

          Get.snackbar(
            'Erreur',
            message,
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
        },
        (r) async {
          // Refresh notifications for Google login
          await _handleSuccessfulAuth(
            r!,
            context,
            isLogin
                ? 'Connexion avec Google reussie'
                : 'Inscription avec Google reussie',
          );
          // Ensure notification controller is refreshed
          final notificationController =
              Get.isRegistered<NotificationController>()
              ? Get.find<NotificationController>()
              : Get.put(NotificationController());
          await notificationController.getCountNotificationByUserId();
          await notificationController.getAllNotificationByUserId();
        },
      );
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Erreur lors de la connexion avec Google: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Microsoft Sign In
  Future<void> handleMicrosoftSignIn({
    required BuildContext context,
    bool isLogin = true,
  }) async {
    try {
      isLoading.value = true;
      final token = await MicrosoftAuthService.signIn();

      if (token == null) {
        Helper.showSnackBar(
          'Microsoft authentication was cancelled or failed',
          context,
          SnackBarType.error,
        );
        return;
      }

      final result = isLogin
          ? await injector<LoginRepoImpl>().microsoftLogin(token: token)
          : await injector<LoginRepoImpl>().microsoftRegister(token: token);

      await result.fold(
        (l) {
          Helper.showSnackBar(
            l.message ??
                (isLogin
                    ? 'Error during Microsoft login'
                    : 'Error during Microsoft registration'),
            context,
            SnackBarType.error,
          );
        },
        (r) async {
          // Refresh notifications for Microsoft login
          await _handleSuccessfulAuth(
            r!,
            context,
            isLogin
                ? 'Microsoft login successful'
                : 'Microsoft registration successful',
          );
          // Ensure notification controller is refreshed
          final notificationController = Get.find<NotificationController>();
          await notificationController.getCountNotificationByUserId();
          await notificationController.getAllNotificationByUserId();
        },
      );
    } catch (e) {
      print('Microsoft Sign In Error: $e');
      Helper.showSnackBar(
        'Error during Microsoft authentication: ${e.toString()}',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Apple Sign In
  Future<void> handleAppleSignIn({
    required BuildContext context,
    bool isLogin = true,
  }) async {
    try {
      isLoading.value = true;
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final token = credential.identityToken;
      if (token != null) {
        final result = isLogin
            ? await injector<LoginRepoImpl>().appleLogin(token: token)
            : await injector<LoginRepoImpl>().appleRegister(token: token);

        await result.fold(
          (l) {
            Helper.showSnackBar(
              isLogin
                  ? 'Erreur lors de la connexion avec Apple'
                  : 'Erreur lors de l\'inscription avec Apple',
              context,
              SnackBarType.error,
            );
          },
          (r) async {
            // Refresh notifications for Apple login
            await _handleSuccessfulAuth(
              r!,
              context,
              isLogin
                  ? 'Connexion avec Apple réussie'
                  : 'Inscription avec Apple réussie',
            );
            // Ensure notification controller is refreshed
            final notificationController = Get.find<NotificationController>();
            await notificationController.getCountNotificationByUserId();
            await notificationController.getAllNotificationByUserId();
          },
        );
      }
    } catch (e) {
      Helper.showSnackBar(
        isLogin
            ? 'Erreur lors de la connexion avec Apple'
            : 'Erreur lors de l\'inscription avec Apple',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  final forgotPasswordEmailController = TextEditingController();
  final forgotPasswordFormKey = GlobalKey<FormState>(
    debugLabel: 'forgot_password_form',
  );

  Future<void> sendForgotPasswordEmail({required BuildContext context}) async {
    if (!(forgotPasswordFormKey.currentState?.validate() ?? false)) {
      return;
    }

    try {
      isLoading.value = true;

      final result = await injector<LoginRepoImpl>().forgetPassword(
        email: forgotPasswordEmailController.text.trim(),
      );

      result.fold(
        (l) {
          Helper.showSnackBar(l.message, context, SnackBarType.error);
        },
        (r) {
          Helper.showSnackBar(
            r?['message'] ?? 'Email de réinitialisation envoyé',
            context,
            SnackBarType.success,
          );

Get.offAllNamed(AppRoutes.LOGIN);
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Erreur lors de l’envoi de l’email',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void clearData() {
    // Clear login form
    emailController.clear();
    passwordController.clear();
    forgotPasswordEmailController.clear();
  }

  void resetAuthState() {
    clearData();
    isLoading.value = false;
    change(this, status: RxStatus.empty());
  }
/*
@override
void onClose() {
  emailController.dispose();
  passwordController.dispose();
  forgotPasswordEmailController.dispose();
  super.onClose();
}
*/
  /// Logout the user and clear all stored data
  Future<void> logout() async {
    try {
      isLoading.value = true;

      // Delete FCM token from Firebase
      final messagingService = FirebaseMessagingService();
      await messagingService.deleteToken();

      resetAuthState();
      await GoogleAuthService.signOut();
      await injector<HiveHelper>().logout();

      // Navigate to login screen
      await Get.offAllNamed(AppRoutes.LOGIN);
    } catch (e) {
      debugPrint('Error during logout: $e');
    } finally {
      isLoading.value = false;
    }
  }
}
