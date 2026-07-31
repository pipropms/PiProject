import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/core.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../register/data/repositories/register_repo.dart';
import '../../../data/models/organisme_type.dart';
import '../../../data/models/user.dart';

class CompleteProfileController extends GetxController {
  final HiveHelper _hiveHelper = injector<HiveHelper>();
  User? get user => _hiveHelper.getUser();

  final formKeyStep2 = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final nameController = TextEditingController();
  final lastNameController = TextEditingController();
  final companyController = TextEditingController();
  final functionController = TextEditingController();

  final selectedOrganisme = Rxn<OrganismeType>();
  final RxBool isLoading = false.obs;

  String? inviteEmail;
  String? inviteToken;

  @override
  void onInit() {
    super.onInit();

    inviteEmail = Get.parameters['email'];
    inviteToken = Get.parameters['inviteToken'];

    // First priority: deep link email
    if ((inviteEmail ?? '').isNotEmpty) {
      emailController.text = inviteEmail!;
    }

    // Fallback: local user data if it exists
    if (user != null) {
      if (emailController.text.isEmpty && (user?.email ?? '').isNotEmpty) {
        emailController.text = user!.email!;
      }

      if ((user?.firstname ?? '').isNotEmpty) {
        nameController.text = user!.firstname!;
      }

      if ((user?.lastname ?? '').isNotEmpty) {
        lastNameController.text = user!.lastname!;
      }

      if ((user?.function ?? '').isNotEmpty) {
        functionController.text = user!.function!;
      }

      final company = user?.userCompanies
          ?.firstWhereOrNull(
            (userCompany) =>
                (userCompany.company?.name ?? '').trim().isNotEmpty,
          )
          ?.company;
      companyController.text = company?.name ?? '';
    }
  }

  @override
  void onClose() {
    emailController.dispose();
    nameController.dispose();
    lastNameController.dispose();
    companyController.dispose();
    functionController.dispose();
    super.onClose();
  }

  Future<void> updateUser({required BuildContext context}) async {
    if (!(formKeyStep2.currentState?.validate() ?? false)) return;

    final org = selectedOrganisme.value;
    if (org == null) {
      Helper.showSnackBar(
        'Veuillez choisir un organisme',
        context,
        SnackBarType.error,
      );
      return;
    }

    isLoading.value = true;

    try {
      final result = await injector<RegisterRepoImpl>().updateUser(
        lastName: lastNameController.text.trim(),
        firstName: nameController.text.trim(),
        function: functionController.text.trim(),
        organizationId: int.tryParse(org.apiValue) ?? 1,
        isActive: true,
      );

      await result.fold(
        (failure) {
          FailureHelper.instance.handleFailures(failure, context);
        },
        (response) async {
          if (response?.user != null) {
            await _hiveHelper.setUser(response!.user!);
          }

          Helper.showSnackBar(
            'Votre profil a été mis à jour avec succès',
            context,
            SnackBarType.success,
          );

          await Get.offAllNamed(AppRoutes.HOME);
        },
      );
    } catch (e) {
      debugPrint('Error updating user: $e');
      Helper.showSnackBar(
        'Une erreur est survenue. Veuillez réessayer.',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
