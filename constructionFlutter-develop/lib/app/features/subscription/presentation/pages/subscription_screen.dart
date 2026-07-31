import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../../../core/widgets/custom_appbar.dart';
import '../../../../core/widgets/custom_loading_widget.dart';
import '../../../../core/widgets/empty_data_widget.dart';
import '../../../login/presentation/manager/controllers/login_controller.dart';
import '../manager/controllers/subscription_controller.dart';
import '../widgets/subscription_card_widget.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});
  
  // Use lazy initialization for controller
  SubscriptionController get controller => Get.find<SubscriptionController>();

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    final accessService = injector<SubscriptionAccessService>();

    return Scaffold(
      backgroundColor: AppColors.constructionGrey,
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      appBar: CustomAppBar(
        title: 'Abonnement',
        scaffoldKey: scaffoldKey,
      ),
      body: Obx(
        () => Column(
          children: [
            if (accessService.isExpired.value)
              const _ExpiredSubscriptionBanner(),
            Expanded(
              child: controller.obx(
                (data) => const SubscriptionCardWidget(),
                onLoading: const _LoadingState(),
                onEmpty: const _EmptyState(),
                onError: (error) => _ErrorState(
                  errorMessage: error ?? 'Une erreur est survenue',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpiredSubscriptionBanner extends StatelessWidget {
  const _ExpiredSubscriptionBanner();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E5),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFFC069)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.primaryColor,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    SubscriptionAccessService.expiredMessage,
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => Get.toNamed(AppRoutes.SETTINGS),
                  icon: const Icon(Icons.person_rounded, size: 18),
                  label: const Text('Profil'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    if (Get.isRegistered<LoginController>()) {
                      await Get.find<LoginController>().logout();
                      return;
                    }

                    await injector<HiveHelper>().logout();
                    await Get.offAllNamed(AppRoutes.LOGIN);
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Déconnexion'),
                ),
              ],
            ),
          ],
        ),
      );
}

// Extracted widgets for better reusability and maintainability
class _LoadingState extends StatelessWidget {
  const _LoadingState();
  
  @override
  Widget build(BuildContext context) => const Center(
    child: LoadingWidget(),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  
  @override
  Widget build(BuildContext context) => const Center(
    child: EmptyDataMessage(
      title: 'Aucun abonnement disponible',
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.errorMessage});
  
  final String errorMessage;
  
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Colors.white.withOpacity(0.95)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.danger,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
