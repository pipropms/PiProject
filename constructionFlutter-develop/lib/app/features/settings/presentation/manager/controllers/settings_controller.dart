import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/core.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../login/data/models/user.dart';
import '../../../data/repositories/settings_repo.dart';

class SettingsController extends GetxController {
  final GlobalKey<FormState> formKeySettings = GlobalKey<FormState>();
  final GlobalKey<FormState> formChangePasswordKey = GlobalKey<FormState>();

  final TextEditingController currentPasswordController =
      TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController organizationNameController =
      TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController roleController = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxBool isLoadingForm = false.obs;
  final RxString imagePath = ''.obs;
  final RxString organismeType = ''.obs;

User? get user => injector<HiveHelper>().getUser();
@override
void onInit() {
  super.onInit();
  loadUserData();
}

void loadUserData() {
  final currentUser = user;

  nameController.text = currentUser?.lastname ?? '';
  firstNameController.text = currentUser?.firstname ?? '';
  emailController.text = currentUser?.email ?? '';
  roleController.text = currentUser?.function ?? '';
  imagePath.value = currentUser?.image?.path ?? '';

  final company = currentUser?.userCompanies?.isNotEmpty == true
      ? currentUser?.userCompanies?.first.company
      : null;

  organizationNameController.text =
      currentUser?.organization?.name ?? company?.name ?? '';

  organismeType.value = normalizeOrganismeType(
    currentUser?.organization?.organismeType ?? company?.organismeType,
  );
}

@override
void onClose() {
  super.onClose();
}

static const List<String> organismTypes = [
  "Entreprise d'Exécution",
  "Bureau de Contrôle",
  "Bureau d'Étude",
];

String normalizeOrganismeType(String? value) {
  final v = (value ?? '').trim().toLowerCase();

  if (v.contains('entreprise') ||
      v.contains('execution') ||
      v.contains('exécution')) {
    return "Entreprise d'Exécution";
  }

  if (v.contains('controle') || v.contains('contrôle')) {
    return "Bureau de Contrôle";
  }

  if (v.contains('etude') || v.contains('étude')) {
    return "Bureau d'Étude";
  }

  return "Entreprise d'Exécution";
}

void changeOrganismeType(String? value) {
  organismeType.value = normalizeOrganismeType(value);
}


  Future<void> updateUser({required BuildContext context}) async {
    if (!(formKeySettings.currentState?.validate() ?? false)) return;

    final orgId = user?.organizationId;
final selectedType = normalizeOrganismeType(organismeType.value);

    isLoadingForm.value = true;

    try {
      final profileResult = await injector<SettingsRepoImpl>()
          .updateUserProfile(
            firstName: firstNameController.text.trim(),
            lastName: nameController.text.trim(),
            function: roleController.text.trim(),
            organizationId: orgId,
          );

      var profileUpdated = false;

      await profileResult.fold<Future<void>>(
        (failure) async {
          await FailureHelper.instance.handleFailures(failure, context);
        },
        (response) async {
          final updatedUser = _userFromResponse(response);
          if (updatedUser != null) {
            _mergeCachedUserData(updatedUser);
            await injector<HiveHelper>().setUser(updatedUser);
            _syncControllersWithUser(updatedUser);
            profileUpdated = true;
          }
        },
      );

      if (!profileUpdated) return;

      if (orgId != null) {
        final organizationResult = await injector<SettingsRepoImpl>()
            .updateOrganizationProfile(
              organizationId: orgId,
              name: organizationNameController.text.trim(),
              organismeType: selectedType,
            );

        await organizationResult.fold<Future<void>>(
          (failure) async {
            profileUpdated = false;
            await FailureHelper.instance.handleFailures(failure, context);
          },
          (response) async {
            final oldUser = injector<HiveHelper>().getUser();
            final organizationJson = response is Map ? response['data'] : null;

            if (oldUser != null && organizationJson is Map) {
              oldUser.organization = Organization.fromJson(
                Map<String, dynamic>.from(organizationJson),
              );
              oldUser.organizationId = orgId;
              await injector<HiveHelper>().setUser(oldUser);
              _syncControllersWithUser(oldUser);
            }
          },
        );
      }

      if (profileUpdated) {
        Helper.showSnackBar(
          'Profil mis a jour avec succes',
          context,
          SnackBarType.success,
        );
      }
    } catch (e) {
      Helper.showSnackBar(
        'Une erreur est survenue: ${e.toString()}',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoadingForm.value = false;
    }
  }

  User? _userFromResponse(dynamic response) {
    if (response is! Map) return null;

    final data = response['data'];
    final userJson = data is Map && data['user'] is Map ? data['user'] : data;
    if (userJson is Map) {
      return User.fromJson(Map<String, dynamic>.from(userJson));
    }
    return null;
  }

  void _syncControllersWithUser(User updatedUser) {
  nameController.text = updatedUser.lastname ?? nameController.text;
  firstNameController.text =
      updatedUser.firstname ?? firstNameController.text;
  roleController.text = updatedUser.function ?? roleController.text;
  emailController.text = updatedUser.email ?? emailController.text;
  imagePath.value = updatedUser.image?.path ?? imagePath.value;

  final company = updatedUser.userCompanies?.isNotEmpty == true
      ? updatedUser.userCompanies?.first.company
      : null;

  organizationNameController.text =
      updatedUser.organization?.name ??
      company?.name ??
      organizationNameController.text;

  organismeType.value = normalizeOrganismeType(
    updatedUser.organization?.organismeType ?? company?.organismeType,
  );
}

  void _mergeCachedUserData(User updatedUser) {
    final cachedUser = injector<HiveHelper>().getUser() ?? user;
    updatedUser.organization ??= cachedUser?.organization;
    updatedUser.organizationId ??= cachedUser?.organizationId;
    updatedUser.userCompanies ??= cachedUser?.userCompanies;
    updatedUser.userProjectPermissions ??= cachedUser?.userProjectPermissions;
  }

  Future<void> selectAndUploadProfileImage(BuildContext context) async {
    if (isLoading.value) return;

    final XFile? selectedImage = await Helper.getImageFromGallery();
    if (selectedImage == null) return;

    isLoading.value = true;

    try {
      final userId = user?.id;

      if (userId == null) {
        Helper.showSnackBar(
          'Utilisateur introuvable.',
          context,
          SnackBarType.error,
        );
        return;
      }

      final resultImage = await Helper.uploadFile(selectedImage);
      final int imageId = int.tryParse('${resultImage['fileId'] ?? 0}') ?? 0;

      if (imageId == 0) {
        Helper.showSnackBar(
          "Echec de l'upload de l'image. Veuillez reessayer.",
          context,
          SnackBarType.error,
        );
        return;
      }

      final result = await injector<SettingsRepoImpl>().updateImageProfile(
        userId: userId,
        imageId: imageId,
      );

      await result.fold<Future<void>>(
        (failure) async {
          Helper.showSnackBar(failure.message, context, SnackBarType.error);
        },
        (jsonResponse) async {
          if (jsonResponse == null) return;

          final updatedUser = _userFromResponse(jsonResponse);
          if (updatedUser != null) {
            _mergeCachedUserData(updatedUser);
            await injector<HiveHelper>().setUser(updatedUser);
            _syncControllersWithUser(updatedUser);
          }

          final responsePath = jsonResponse is Map
              ? (jsonResponse['data']?['user']?['image']?['path']?.toString() ??
                    jsonResponse['data']?['image']?['path']?.toString())
              : null;
          final uploadPath =
              resultImage['filePath']?.toString() ??
              resultImage['path']?.toString();
          imagePath.value =
              responsePath ?? updatedUser?.image?.path ?? uploadPath ?? '';

          Helper.showSnackBar(
            'Image de profil mise a jour avec succes.',
            context,
            SnackBarType.success,
          );
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        "Erreur lors de l'upload de l'image: ${e.toString()}",
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
