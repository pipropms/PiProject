import 'dart:io';

import 'package:constructionflutter/app/core/helpers/helpers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../../config/base_url_config.dart';
import '../../../../../config/konnect_config.dart';
import '../../../../../core/enums/enums.dart';
import '../../../../../core/enums/payment_method_enum.dart';
import '../../../../../core/helpers/dio_helper.dart';
import '../../../../../core/helpers/failure_helper.dart';
import '../../../../../core/helpers/hive_helper.dart';
import '../../../../../core/services/injector.dart';
import '../../../../../core/services/subscription_access_service.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../../konnetpayment/presentation/manager/konnect_payment_controller.dart';
import '../../../../konnetpayment/presentation/pages/konnect_payment_webview.dart';
import '../../../data/models/subscription_model.dart';
import '../../../data/repositories/subscription_code_repo.dart';
import '../../../data/repositories/subscription_repo.dart';

class SubscriptionController extends GetxController
    with StateMixin<List<SubscriptionModel>> {
  final RxList<SubscriptionModel> subscriptionList = <SubscriptionModel>[].obs;
  final RxList<SubscriptionModel> filteredSubscriptionList =
      <SubscriptionModel>[].obs;
  final Rx<SubscriptionModel?> currentSubscription =
      Rx<SubscriptionModel?>(null);

  final RxInt nbrNotPaid = 0.obs;
  final RxBool isLoading = false.obs;

  final Rx<PaymentMethod> selectedPaymentMethod = PaymentMethod.none.obs;

  final RxString voucherCode = ''.obs;
  final RxBool isVoucherVerified = false.obs;
  final RxBool isVerifyingVoucher = false.obs;
  final RxString voucherMessage = ''.obs;
  final RxMap<String, dynamic> voucherData = <String, dynamic>{}.obs;
  final TextEditingController voucherCodeController = TextEditingController();

  final RxInt selectedItemSubscription = 0.obs;
  final RxString searchText = ''.obs;

  int? get currentUserId => injector<HiveHelper>().getUser()?.id;

  int? get currentCompanyId {
    final user = injector<HiveHelper>().getUser();

    if (user?.userCompanies?.isNotEmpty != true) {
      return null;
    }

    return user?.userCompanies?.first.company?.id;
  }

  @override
  Future<void> onInit() async {
    super.onInit();

    searchText.listen((_) => _filterSubscriptions());

    await reloadCompanySubscriptions();
  }

  @override
  void onClose() {
    voucherCodeController.dispose();
    super.onClose();
  }

  Future<void> reloadCompanySubscriptions() async {
    final userId = currentUserId;

    if (userId == null) {
      subscriptionList.clear();
      filteredSubscriptionList.clear();
      currentSubscription.value = null;
      change([], status: RxStatus.empty());
      return;
    }

    try {
      final loadedCurrentSubscription =
          await getCurrentSubscriptionByUser(userId);
      if (loadedCurrentSubscription) return;

      final companyId = currentCompanyId;
      if (companyId != null) {
        await getSubscriptionsByUserId(userId, companyId);
      } else {
        await getSubscriptionsByCurrentUser(userId);
      }
    } catch (e) {
      debugPrint('Subscription initial load failed: $e');
      currentSubscription.value = null;
      change([], status: RxStatus.empty());
    }
  }

  Future<bool> getCurrentSubscriptionByUser(int userId) async {
    subscriptionList.clear();
    filteredSubscriptionList.clear();
    currentSubscription.value = null;

    change([], status: RxStatus.loading());

    final result =
        await injector<SubscriptionRepoImpl>().getCurrentSubscriptionByUser(
      userId,
    );

    return await result.fold(
      (failure) async {
        debugPrint('Current subscription load failed: ${failure.message}');
        return false;
      },
      (subscriptions) async {
        final data = subscriptions ?? [];

        if (data.isEmpty) return false;

        subscriptionList.assignAll(data);
        currentSubscription.value = data.first;

        nbrNotPaid.value = subscriptionList
            .where((element) =>
                element.status == 'unpaid' ||
                element.status == 'pending' ||
                element.paymentStatus != 'paid')
            .length;

        _filterSubscriptions();

        change(subscriptionList, status: RxStatus.success());
        await injector<SubscriptionAccessService>().updateFromSubscription(
          currentSubscription.value,
        );
        return true;
      },
    );
  }

  Future<void> getSubscriptionsByCurrentUser(int userId) async {
    subscriptionList.clear();
    filteredSubscriptionList.clear();
    currentSubscription.value = null;

    change([], status: RxStatus.loading());

    final result =
        await injector<SubscriptionRepoImpl>().getSubscriptionsByUserOnly(
      userId,
    );

    await result.fold<Future<void>>(
      (failure) {
        change([], status: RxStatus.error(failure.message));
        return Future<void>.value();
      },
      (subscriptions) async {
        final data = subscriptions ?? [];

        if (data.isEmpty) {
          change([], status: RxStatus.empty());
          await injector<SubscriptionAccessService>().updateFromSubscription(
            null,
          );
          return;
        }

        subscriptionList.assignAll(data);
        currentSubscription.value = findCurrentSubscriptionForUser(userId);

        nbrNotPaid.value = subscriptionList
            .where((element) =>
                element.status == 'unpaid' ||
                element.status == 'pending' ||
                element.paymentStatus != 'paid')
            .length;

        _filterSubscriptions();

        change(subscriptionList, status: RxStatus.success());
        await injector<SubscriptionAccessService>().updateFromSubscription(
          currentSubscription.value,
        );
      },
    );
  }

  Future<void> getSubscriptionsByUserId(
    int userId,
    int companyId,
  ) async {
    subscriptionList.clear();
    filteredSubscriptionList.clear();

    change([], status: RxStatus.loading());

    final result =
        await injector<SubscriptionRepoImpl>().getSubscriptionsByUserId(
      userId,
      companyId,
    );

    await result.fold<Future<void>>(
      (failure) {
        change([], status: RxStatus.error(failure.message));
        return Future<void>.value();
      },
      (subscriptions) async {
        if (subscriptions?.isEmpty ?? true) {
          change([], status: RxStatus.empty());
          await injector<SubscriptionAccessService>().updateFromSubscription(
            null,
          );
          return;
        }

        subscriptionList.assignAll(subscriptions ?? []);
        currentSubscription.value = findCurrentSubscriptionForUser(userId);

        nbrNotPaid.value = subscriptionList
            .where((element) =>
                element.status == 'unpaid' ||
                element.status == 'pending' ||
                element.paymentStatus != 'paid')
            .length;

        _filterSubscriptions();

        change(subscriptionList, status: RxStatus.success());
        await injector<SubscriptionAccessService>().updateFromSubscription(
          currentSubscription.value,
        );
      },
    );
  }

  SubscriptionModel? findCurrentSubscriptionForUser(int? userId) {
    if (userId == null) return null;

    final now = DateTime.now();
    final matches = subscriptionList.where((sub) {
      final companyId = currentCompanyId;
      final belongsToUser = sub.userIds.contains(userId) ||
          (sub.subscriptionUsers?.any((su) => su.userId == userId) ?? false) ||
          (companyId != null &&
              (sub.companyId == companyId || sub.company?.id == companyId)) ||
          (sub.company?.userCompanies?.any((uc) => uc.userId == userId) ??
              false) ||
          (sub.project?.userProjects?.any((up) => up.userId == userId) ??
              false);

      return belongsToUser;
    }).toList();

    if (matches.isEmpty) return null;

    int score(SubscriptionModel subscription) {
      int value = 0;
      final paymentStatus = (subscription.paymentStatus ?? '').toLowerCase();
      final status = (subscription.status ?? '').toLowerCase();
      final endDate = subscription.currentPeriodEnd ??
          DateTime.tryParse(subscription.project?.endDate ?? '');
      final plan = (subscription.plan ?? subscription.company?.plan ?? 'free')
          .trim()
          .toLowerCase();

      if (paymentStatus == 'paid') value += 100;
      if (status == 'active') value += 60;
      if (status == 'trialing') value += 40;
      if (endDate != null && endDate.isAfter(now)) value += 20;
      if (plan == 'pro') value += 10;

      return value;
    }

    matches.sort((a, b) {
      final scoreCompare = score(b).compareTo(score(a));
      if (scoreCompare != 0) return scoreCompare;

      final aEnd =
          a.currentPeriodEnd ?? DateTime.tryParse(a.project?.endDate ?? '');
      final bEnd =
          b.currentPeriodEnd ?? DateTime.tryParse(b.project?.endDate ?? '');

      if (aEnd == null && bEnd == null) return 0;
      if (aEnd == null) return 1;
      if (bEnd == null) return -1;

      return bEnd.compareTo(aEnd);
    });

    return matches.first;
  }

  Future<void> paidSubscription(
    BuildContext context,
    int idSubscription,
    String konnectIdPaiment,
    List<int> userIds,
  ) async {
    try {
      isLoading.value = true;

      final result = await injector<SubscriptionRepoImpl>().paidSubscription(
        idSubscription,
        konnectIdPaiment,
        userIds,
      );

      await result.fold(
        (failure) async {
          FailureHelper.instance.handleFailures(failure, context);
        },
        (response) async {
          if (response != null) {
            await reloadCompanySubscriptions();
            await Get.find<HomeController>().getUserProjectPaymentStatus();

            Helper.showSnackBar(
              'Votre abonnement a été mis à jour avec succès.',
              context,
              SnackBarType.success,
            );
          }
        },
      );
    } catch (e) {
      Get.snackbar(
        'Erreur',
        "Erreur lors de la mise à jour de l'abonnement : $e",
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> downloadInvoice(int subId) async {
    try {
      final dio = injector<DioHelper>().dio;
      final String endpoint = BaseUrlConfig.endpoint(
        '/subscriptions/$subId/invoice',
      );

      Directory? downloadsDir;

      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');

        if (!await downloadsDir.exists()) {
          downloadsDir = await getExternalStorageDirectory();
        }
      } else {
        downloadsDir = await getApplicationDocumentsDirectory();
      }

      if (downloadsDir == null) {
        Get.snackbar(
          'Erreur',
          'Impossible de trouver le répertoire de téléchargement',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final String timestamp =
          DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final String fileName = 'invoice_${subId}_$timestamp.pdf';
      final String filePath = '${downloadsDir.path}/$fileName';

      final Options options = Options(
        headers: {
          HttpHeaders.authorizationHeader:
              'Bearer ${injector<HiveHelper>().getToken()}',
        },
        responseType: ResponseType.bytes,
      );

      final response = await dio.get(endpoint, options: options);

      if (response.statusCode == 200) {
        final file = File(filePath);
        await file.writeAsBytes(response.data);

        Get.snackbar(
          'Succès',
          'Facture téléchargée avec succès: $fileName',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );
      } else {
        Get.snackbar(
          'Erreur',
          'Échec du téléchargement. Code: ${response.statusCode}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Erreur lors du téléchargement du PDF: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> paidInvoice(
    BuildContext context,
    SubscriptionModel subscriptionModel,
  ) async {
    if (selectedPaymentMethod.value == PaymentMethod.none) {
      Get.snackbar(
        'Erreur',
        'Veuillez sélectionner une méthode de paiement',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    if (selectedPaymentMethod.value == PaymentMethod.voucher) {
      return;
    }

    final KonnectPaymentController paymentController =
        Get.find<KonnectPaymentController>();

    final result = await paymentController.initiatePayment(
      subscriptionId: subscriptionModel.id,
      userIds: subscriptionModel.subscriptionUsers
              ?.map((e) => e.userId)
              .whereType<int>()
              .toList() ??
          [],
      receiverWalletId: KonnectConfig.walletId,
      amount: subscriptionModel.priceTotal?.toDouble() ??
          subscriptionModel.price?.toDouble() ??
          0.0,
      orderId: 'Subscription-${subscriptionModel.id}',
      firstName: injector<HiveHelper>().getUser()?.firstname ?? '',
      lastName: injector<HiveHelper>().getUser()?.lastname ?? '',
      email: injector<HiveHelper>().getUser()?.email ?? '',
      phoneNumber: injector<HiveHelper>().getUser()?.phone ?? '',
      description:
          'Paiement abonnement société - Mois: ${subscriptionModel.monthName} - ${subscriptionModel.year}',
      acceptedPaymentMethods: ['wallet', 'bank_card', 'e-DINAR'],
    );

    if (result && paymentController.paymentUrl.value != null) {
      await Get.to(
        () => KonnectPaymentWebView(
          userIds: subscriptionModel.subscriptionUsers
                  ?.map((e) => e.userId)
                  .whereType<int>()
                  .toList() ??
              [],
          paymentUrl: paymentController.paymentUrl.value ?? '',
          paymentRef: paymentController.paymentRef.value ?? '',
          onPaymentComplete: (didSucceed) async {
            Get.snackbar(
              'Succès',
              'Paiement effectué avec succès',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green,
              colorText: Colors.white,
            );

            await refreshData();
          },
          subscriptionId: subscriptionModel.id,
        ),
      );
    } else {
      Get.snackbar(
        'Erreur',
        paymentController.error.value ??
            'Échec de l\'initialisation du paiement',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> paidUsersInvoice(
    double priceSubscription,
    BuildContext context,
    UserSubscriptionModel subscriptionModel,
  ) async {
    final KonnectPaymentController paymentController =
        Get.find<KonnectPaymentController>();

    final userId = subscriptionModel.userId;

    if (userId == null) {
      Helper.showSnackBar(
        'Utilisateur introuvable.',
        context,
        SnackBarType.error,
      );
      return;
    }

    final result = await paymentController.initiatePayment(
      userIds: [userId],
      receiverWalletId: KonnectConfig.walletId,
      amount: priceSubscription.toDouble() *
          (subscriptionModel.nbStakeholderPaid ?? 0.0),
      orderId: 'Subscription-users',
      firstName: injector<HiveHelper>().getUser()?.firstname ?? '',
      lastName: injector<HiveHelper>().getUser()?.lastname ?? '',
      email: injector<HiveHelper>().getUser()?.email ?? '',
      phoneNumber: injector<HiveHelper>().getUser()?.phone ?? '',
      description:
          'Paiement pour ${subscriptionModel.nbStakeholderPaid} utilisateurs - Mois: ${subscriptionModel.month} - ${subscriptionModel.year}',
      acceptedPaymentMethods: ['wallet', 'bank_card', 'e-DINAR'],
    );

    if (result && paymentController.paymentUrl.value != null) {
      await Get.to(
        () => KonnectPaymentWebView(
          userIds: [userId],
          paymentUrl: paymentController.paymentUrl.value ?? '',
          paymentRef: paymentController.paymentRef.value ?? '',
          onPaymentComplete: (didSucceed) async {
            Get.snackbar(
              'Success',
              'Payment successful',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green,
              colorText: Colors.white,
            );

            await refreshData();
          },
        ),
      );
    } else {
      Get.snackbar(
        'Error',
        paymentController.error.value ?? 'Failed to initiate payment',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<bool> verifyVoucherCode(BuildContext context) async {
    if (voucherCodeController.text.isEmpty) {
      Helper.showSnackBar(
        'Veuillez saisir un code de bon',
        context,
        SnackBarType.error,
      );
      return false;
    }

    try {
      isVerifyingVoucher.value = true;
      voucherMessage.value = '';
      isVoucherVerified.value = false;

      final result = await injector<SubscriptionCodeRepo>()
          .verifySubscriptionCode(voucherCodeController.text);

      return result.fold(
        (failure) {
          voucherMessage.value = failure.message;
          Helper.showSnackBar(
            failure.message,
            context,
            SnackBarType.error,
          );
          return false;
        },
        (data) {
          voucherData.assignAll(data);
          voucherMessage.value =
              'Code valide: ${data['message'] ?? "Bon valide"}';
          isVoucherVerified.value = true;

          Helper.showSnackBar(
            'Code vérifié avec succès',
            context,
            SnackBarType.success,
          );

          return true;
        },
      );
    } catch (e) {
      voucherMessage.value = 'Erreur lors de la vérification du code: $e';

      Helper.showSnackBar(
        'Erreur lors de la vérification du code: $e',
        context,
        SnackBarType.error,
      );

      return false;
    } finally {
      isVerifyingVoucher.value = false;
    }
  }

  Future<bool> useVoucherCode(
    BuildContext context,
    int subscriptionId,
  ) async {
    if (!isVoucherVerified.value || voucherCodeController.text.isEmpty) {
      Helper.showSnackBar(
        'Veuillez d\'abord vérifier le code',
        context,
        SnackBarType.error,
      );
      return false;
    }

    try {
      isLoading.value = true;

      final result = await injector<SubscriptionCodeRepo>().useSubscriptionCode(
        voucherCodeController.text,
      );

      return result.fold(
        (failure) {
          Helper.showSnackBar(
            failure.message,
            context,
            SnackBarType.error,
          );
          return false;
        },
        (data) {
          voucherCodeController.clear();
          voucherData.clear();
          isVoucherVerified.value = false;
          voucherMessage.value = '';

          refreshData();
          Get.find<HomeController>().getUserProjectPaymentStatus();

          Helper.showSnackBar(
            'Paiement par bon effectué avec succès',
            context,
            SnackBarType.success,
          );

          return true;
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Erreur lors de l\'utilisation du code: $e',
        context,
        SnackBarType.error,
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshData() async {
    try {
      isLoading.value = true;

      await reloadCompanySubscriptions();

      nbrNotPaid.value = subscriptionList
          .where((element) =>
              element.status == 'unpaid' ||
              element.status == 'pending' ||
              element.paymentStatus != 'paid')
          .length;

      update();
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Erreur lors du rafraîchissement des données: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _filterSubscriptions() {
    if (searchText.value.isEmpty) {
      filteredSubscriptionList.assignAll(subscriptionList);
      return;
    }

    final query = searchText.value.toLowerCase();

    final filtered = subscriptionList.where((subscription) {
      final projectName = subscription.project?.name?.toLowerCase() ?? '';

      final companyName = subscription.company?.name?.toLowerCase() ?? '';

      final status = subscription.status?.toLowerCase() ?? '';

      return projectName.contains(query) ||
          companyName.contains(query) ||
          status.contains(query);
    }).toList();

    filteredSubscriptionList.assignAll(filtered);
  }

  void updateSearchText(String text) {
    searchText.value = text;
  }

  List<SubscriptionModel> getFilteredSubscriptionsByStatus(String status) {
    final normalizedStatus = status.toLowerCase();
    return filteredSubscriptionList.where((element) {
      final subscriptionStatus = (element.status ?? '').toLowerCase();
      final paymentStatus = (element.paymentStatus ?? '').toLowerCase();

      if (normalizedStatus == 'paid') {
        return paymentStatus == 'paid' || subscriptionStatus == 'paid';
      }

      if (normalizedStatus == 'unpaid') {
        return paymentStatus != 'paid' ||
            subscriptionStatus == 'unpaid' ||
            subscriptionStatus == 'pending';
      }

      return subscriptionStatus == normalizedStatus;
    }).toList();
  }
}
