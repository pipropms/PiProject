import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../data/models/subscription_model.dart';
import '../manager/controllers/subscription_controller.dart';

class SubscriptionCardWidget extends StatelessWidget {
  const SubscriptionCardWidget({super.key});

  SubscriptionController get controller => Get.find<SubscriptionController>();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Obx(() {
        final subscription = controller.currentSubscription.value;

        if (subscription == null) {
          return const Center(
            child: Text('Aucun abonnement actuel trouvé'),
          );
        }

        return _buildCurrentSubscriptionCard(
          subscription,
          screenWidth,
        );
      }),
    );
  }

  Widget _buildCurrentSubscriptionCard(
    SubscriptionModel subscription,
    double screenWidth,
  ) {
    final status = (subscription.paymentStatus ?? subscription.status ?? '')
        .toString()
        .toLowerCase();

    final companyName = subscription.company?.name ?? 'Entreprise';
    final plan = subscription.type ??
        subscription.plan ??
        subscription.company?.plan ??
        'Standard';
    final price = subscription.amountPaid ??
        subscription.priceTotal ??
        subscription.price ??
        0;
    final endDateValue = subscription.currentPeriodEnd ??
        DateTime.tryParse(subscription.project?.endDate ?? '');
    final isPaid = status == 'paid' || status == 'active';
    final isActive = isPaid &&
        (endDateValue == null || endDateValue.isAfter(DateTime.now()));
    final startDate = _formatDate(subscription.currentPeriodStart);
    final endDate = _formatDate(endDateValue);
    final includedProjects = subscription.project?.name ??
        (subscription.seats != null
            ? '${subscription.seats} utilisateur(s)'
            : '--');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            AppColors.primaryColor.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isActive
              ? AppColors.primaryColor.withOpacity(0.35)
              : AppColors.danger.withOpacity(0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  color: AppColors.primaryColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.primaryColor,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Abonnement actuel',
                      style: AppTextStyles.activityCardStyle.copyWith(
                        color: AppColors.black,
                        fontSize: screenWidth * 0.045,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      companyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.activityCardStyle.copyWith(
                        color: AppColors.grey,
                        fontSize: screenWidth * 0.034,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.green.withOpacity(0.12)
                      : AppColors.danger.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isActive ? 'Actif' : 'Expiré',
                  style: AppTextStyles.cardStyle.copyWith(
                    color: isActive ? Colors.green : AppColors.danger,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _infoRow(
            icon: Icons.star_rounded,
            label: 'Type',
            value: plan,
          ),
          const SizedBox(height: 12),
          _infoRow(
            icon: Icons.verified_rounded,
            label: 'Statut',
            value: isActive ? 'Actif' : 'Expiré',
          ),
          const SizedBox(height: 12),
          _infoRow(
            icon: Icons.event_available_rounded,
            label: 'Date début',
            value: startDate,
          ),
          const SizedBox(height: 12),
          _infoRow(
            icon: Icons.event_busy_rounded,
            label: 'Date fin',
            value: endDate,
          ),
          const SizedBox(height: 12),
          _infoRow(
            icon: Icons.payments_rounded,
            label: 'Montant',
            value: '$price DT',
            isStrong: true,
          ),
          const SizedBox(height: 12),
          _infoRow(
            icon: Icons.folder_copy_rounded,
            label: 'Projets inclus',
            value: includedProjects,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '--';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    bool isStrong = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.black.withOpacity(0.04),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppColors.primaryColor,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.cardStyle.copyWith(
                color: AppColors.grey,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value.isEmpty ? '--' : value,
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.black,
              fontSize: isStrong ? 15 : 13,
              fontWeight: isStrong ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
