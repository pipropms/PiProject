import 'dart:async';

import 'package:constructionflutter/app/core/helpers/helpers.dart';
import 'package:constructionflutter/app/features/home/data/models/project.dart';
import 'package:constructionflutter/app/features/home/data/models/user-project-payment-model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../../config/config.dart';
import '../../../../../core/core.dart';
import '../../../../../core/services/permission.dart';
import '../../../../login/data/models/user.dart';
import '../../../data/models/permission_model.dart';
import '../../../data/models/planning.dart';
import '../../../data/repositories/home_repo.dart';
import '../../../domain/services/permission_service.dart';

class HomeController extends GetxController
    with StateMixin<List<ProjectModel>> {
  // Project ID
  int selectedIdProject = 0;

  // Form keys
  final GlobalKey<FormState> step1FormKey = GlobalKey<FormState>();

  // Text Controllers
  final TextEditingController projectNameController = TextEditingController();
  final TextEditingController projectDescriptionController =
      TextEditingController();
  final TextEditingController projectLocationController =
      TextEditingController();
  final TextEditingController budgetController = TextEditingController();
  final TextEditingController projectDurationController =
      TextEditingController();
  final TextEditingController projectEndDateController =
      TextEditingController();
  final TextEditingController projectStartDateController =
      TextEditingController();

  // Project Location
  String latitude = '';
  String longitude = '';

  // Project Data
  final RxList<XFile> projectFiles = <XFile>[].obs;
  String selectedDurationUnit = LanguageGlobalVar.DAY.tr;
  final List<int> listIdActivity = [];
  final List<int> listIdPlanning = [];

  // UI State
  final RxBool isLoading = false.obs;
  final RxInt selectedItem = 0.obs;
  final RxInt selectedItemHome = 0.obs;
  final RxInt currentNavIndex = 0.obs;

  // Search
  final TextEditingController searchController = TextEditingController();
  final RxString searchQuery = ''.obs;
  final RxBool showArchivedProjects = false.obs;

  List<ProjectModel> get filteredProjects {
    final visibleProjects = projectList.where((project) {
      final isActive = project.isActive == true;
      return showArchivedProjects.value ? !isActive : isActive;
    }).toList();

    if (searchQuery.value.isEmpty) return visibleProjects;
    final query = searchQuery.value.toLowerCase();
    return visibleProjects.where((p) {
      final nameMatch = (p.name ?? '').toLowerCase().contains(query);
      final locMatch = (p.localisation ?? '').toLowerCase().contains(query);
      final budgetMatch = (p.budget?.toString() ?? '').contains(query);
      return nameMatch || locMatch || budgetMatch;
    }).toList();
  }

  void showArchivedList() {
    showArchivedProjects.value = true;
    searchController.clear();
    searchQuery.value = '';
  }

  void showActiveList() {
    showArchivedProjects.value = false;
    searchController.clear();
    searchQuery.value = '';
  }

  // Data Lists
  final RxList<ProjectModel> projectList = <ProjectModel>[].obs;
  final RxList<Planning> planningList = <Planning>[].obs;
  final RxList<UserProjectPaymentModel> paymentStatusList =
      <UserProjectPaymentModel>[].obs;
  Rx<ProjectModel> projectModel = ProjectModel().obs;

  // Stakeholders

  PermissionProjectModel permissionModel = PermissionProjectModel();

  @override
  Future<void> onInit() async {
    super.onInit();

    try {
      await getUserProjectPaymentStatus();
    } catch (e) {
      debugPrint('Initial payment status load failed: $e');
    }

    try {
      await getAllProjects();
    } catch (e) {
      debugPrint('Initial projects load failed: $e');
      change([], status: RxStatus.empty());
    }
  }

  Future<void> getAllProjects() async {
    try {
      projectList.clear();
      change([], status: RxStatus.loading());

      final result = await injector<HomeRepoImpl>().getAllProjects();
      result.fold(
        (failure) => change([], status: RxStatus.error(failure.message)),
        (projects) {
          if (projects?.isEmpty ?? true) {
            change([], status: RxStatus.empty());
          } else {
            projectList.assignAll(projects ?? []);
            change(projectList, status: RxStatus.success());
          }
        },
      );
    } catch (e) {
      change([], status: RxStatus.error('Une erreur est survenue'));
    }
  }

  Future<void> deleteProject(int idProject) async {
    try {
      isLoading.value = true;
      final result = await injector<HomeRepoImpl>().deleteProject(idProject);

      result.fold((failure) => Helper.showNotification(failure.message), (
        project,
      ) async {
        await getAllProjects();
        Helper.showNotification('Projet supprimé avec succès');
      });
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateRedirection() async {
    final project = projectModel.value;
    projectNameController.text = project.name ?? '';
    projectDescriptionController.text = project.description ?? '';
    projectLocationController.text = project.localisation ?? '';
    budgetController.text = Helper.formatWithPeriods(project.budget.toString());
    projectDurationController.text = project.delai.toString();
    projectStartDateController.text = Helper.formatDate(
      DateTime.parse(project.startDate ?? DateTime.now().toString()),
    );
    projectEndDateController.text = Helper.formatDate(
      DateTime.parse(project.endDate ?? DateTime.now().toString()),
    );
    selectedDurationUnit = project.delaiUnity ?? '';
    latitude = project.latitude ?? '';
    longitude = project.longitude ?? '';

    listIdActivity.clear();
    listIdActivity.addAll(
      project.activityProjects
              ?.map((e) => e.activityId)
              .whereType<int>()
              .toList() ??
          [],
    );

    listIdPlanning.clear();
    listIdPlanning.addAll(
      project.plannings?.map((e) => e.id).whereType<int>().toList() ?? [],
    );

    planningList.value = project.plannings ?? [];
    await Get.toNamed(AppRoutes.ADD_PROJECT, arguments: {'isUpdate': true});
  }

  Future<void> updateProject(BuildContext context) async {
    try {
      isLoading.value = true;
      final project = projectModel.value;
      final result = await injector<HomeRepoImpl>().updateProject(
        ProjectModel(
          id: project.id,
          name: projectNameController.text,
          description: projectDescriptionController.text,
          startDate: Helper.textToIsoFormat(projectStartDateController.text),
          endDate: Helper.textToIsoFormat(projectEndDateController.text),
          budget: Helper.stringToInt(budgetController.text).toDouble(),
          localisation: projectLocationController.text,
          latitude: latitude,
          longitude: longitude,
          delai: int.tryParse(projectDurationController.text),
          delaiUnity: selectedDurationUnit,
          color: 'color',
          listIdPlannings: listIdPlanning,
          isActive: true,
        ),
      );

      await result.fold(
        (failure) => FailureHelper.instance.handleFailures(failure, context),
        (project) async {
          if (project != null) {
            clearData();
            await getAllProjects();
            showArchivedList();
            await Get.offNamed(AppRoutes.HOME);
            Helper.showSnackBar(
              'Votre projet a été mis à jour avec succès',
              context,
              SnackBarType.success,
            );
          }
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Une erreur est survenue lors de la mise à jour',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> archiveProject(BuildContext context, int idProject) async {
    try {
      isLoading.value = true;
      final result = await injector<HomeRepoImpl>().archiveProject(idProject);

      result.fold(
        (failure) =>
            Helper.showSnackBar(failure.message, context, SnackBarType.error),
        (response) async {
          if (response != null) {
            clearData();
            await getAllProjects();
            await Get.offNamed(AppRoutes.HOME);
            Helper.showSnackBar(
              'Projet archivé avec succès',
              context,
              SnackBarType.success,
            );
          }
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Une erreur est survenue lors de l\'archivage',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> addProject({required BuildContext context}) async {
    try {
      isLoading.value = true;
      final User? currentUser = injector<HiveHelper>()
          .getUser(); // Get the current user
      final result = await injector<HomeRepoImpl>().addProject(
        ProjectModel(
          organizationId: currentUser?.organizationId,
          name: projectNameController.text,
          description: projectDescriptionController.text,
          startDate: projectStartDateController.text.trim(),
          endDate: projectEndDateController.text.trim(),
          budget: Helper.stringToInt(budgetController.text).toDouble(),
          localisation: projectLocationController.text,
          latitude: latitude,
          longitude: longitude,
          delai: int.tryParse(projectDurationController.text),
          delaiUnity: selectedDurationUnit,
          activityProjects: listIdActivity
              .map((e) => ActivityProjects(activityId: e))
              .toList(),
          listIdPlannings: listIdPlanning,
          color: 'color',
          isActive: true,
        ),
      );

      await result.fold(
        (failure) => {
          Helper.showSnackBar(failure.message, context, SnackBarType.error),
        },
        (project) async {
          if (project != null) {
            clearData();
            await getAllProjects();
            await Get.offNamed(AppRoutes.HOME);
            isLoading.value = false;
            Helper.showSnackBar(
              'Votre projet a été créé avec succès',
              context,
              SnackBarType.success,
            );
          }
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Une erreur est survenue lors de la création',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> getUserProjectPaymentStatus() async {
    try {
      paymentStatusList.clear();

      final result = await injector<HomeRepoImpl>()
          .getUserProjectPaymentStatus();
      result.fold((failure) => null, (paymentStatus) {
        if (paymentStatus?.isEmpty ?? true) {
        } else {
          paymentStatusList.assignAll(paymentStatus ?? []);

          // Update UI or notify listeners if needed
          update();

          // Log success for debugging
          debugPrint(
            'Payment status loaded successfully: ${paymentStatusList.length} items',
          );
        }
      });
    } catch (e) {
      // Handle any unexpected errors
      debugPrint('Error in getUserProjectPaymentStatus: $e');
      change(null, status: RxStatus.error('Une erreur est survenue'));
    }
  }

  void clearData() {
    projectNameController.clear();
    projectDescriptionController.clear();
    projectLocationController.clear();
    budgetController.clear();
    projectDurationController.clear();
    projectEndDateController.clear();
    projectStartDateController.clear();
    isLoading.isFalse;
    latitude = '';
    longitude = '';
    selectedDurationUnit = LanguageGlobalVar.DAY.tr;

    listIdActivity.clear();
    listIdPlanning.clear();
    planningList.clear();
    projectFiles.clear();

    projectModel.value = ProjectModel();
  }

  void calculateEndDate() {
    final int duration = int.tryParse(projectDurationController.text) ?? 0;
    if (duration <= 0) return;

    final int years = (selectedDurationUnit == LanguageGlobalVar.YEAR.tr)
        ? duration
        : 0;
    final int months = (selectedDurationUnit == LanguageGlobalVar.MONTH.tr)
        ? duration
        : 0;
    final int days = (selectedDurationUnit == LanguageGlobalVar.DAY.tr)
        ? duration
        : 0;

    final DateTime startDate = DateTime.parse(projectStartDateController.text);
    final DateTime endDate = Helper.addDurationToDateTime(
      startDate,
      days,
      months,
      years,
    );
    projectEndDateController.text = Helper.formatDate(endDate);
  }

  void calculateEndDateProject() {
    try {
      final startText = projectStartDateController.text.trim();
      final durationText = projectDurationController.text.trim();

      if (startText.isEmpty || durationText.isEmpty) {
        projectEndDateController.text = '';
        return;
      }

      final startDate = DateFormat('yyyy-MM-dd').parseStrict(startText);
      final duration = int.tryParse(durationText);

      if (duration == null || duration <= 0) {
        projectEndDateController.text = '';
        return;
      }

      DateTime endDate;

      switch (selectedDurationUnit) {
        case 'Month':
        case 'Mois':
        case 'month':
          endDate = DateTime(
            startDate.year,
            startDate.month + duration,
            startDate.day,
          );
          break;

        case 'Year':
        case 'Année':
        case 'year':
          endDate = DateTime(
            startDate.year + duration,
            startDate.month,
            startDate.day,
          );
          break;

        case 'Day':
        case 'Jour':
        case 'day':
        default:
          endDate = startDate.add(Duration(days: duration));
          break;
      }

      projectEndDateController.text = DateFormat('yyyy-MM-dd').format(endDate);
    } catch (e) {
      projectEndDateController.text = '';
    }
  }

  Future<void> uploadFile(XFile file, BuildContext context, {int? id}) async {
    late BuildContext dialogContext;

    unawaited(
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          dialogContext = context;
          return AlertDialog(
            backgroundColor: Colors.white,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SpinKitCircle(color: AppColors.primaryColor),
                const SizedBox(height: 10),
                Text(
                  'Téléchargement du fichier en cours...',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.uploadText.copyWith(color: Colors.black),
                ),
              ],
            ),
          );
        },
      ),
    );

    try {
      final result = await Helper.uploadFile(file);
      final int fileId = result['fileId'];

      if (fileId != 0) {
        final result = await injector<HomeRepoImpl>().addPlanning(
          Planning(
            name: 'Programme de base',
            description: 'Programme de base',
            fileId: fileId,
            parentId: id,
          ),
        );

        Navigator.of(dialogContext).pop();

        result.fold(
          (failure) => FailureHelper.instance.handleFailures(failure, context),
          (response) {
            final newPlanning = Planning(
              name: 'Programme de base',
              description: 'Programme de base',
              fileId: fileId,
              id: response['id'],
              parentId: id,
            );
            planningList.add(newPlanning);
            listIdPlanning.add(response['id']);
            planningList.refresh();
          },
        );
      } else {
        Navigator.of(dialogContext).pop();
        Helper.showSnackBar(
          'Échec du téléchargement du fichier',
          context,
          SnackBarType.error,
        );
      }
    } catch (e) {
      Navigator.of(dialogContext).pop();
      Helper.showSnackBar(
        'Une erreur est survenue lors du téléchargement',
        context,
        SnackBarType.error,
      );
    }
  }

  Future<void> updatePlanning(Planning plan, BuildContext context) async {
    try {
      isLoading.value = true;
      final result = await injector<HomeRepoImpl>().updatePlanning(plan);

      result.fold(
        (failure) => FailureHelper.instance.handleFailures(failure, context),
        (response) {
          if (response != null) {
            Helper.showSnackBar(
              'Programme mis à jour avec succès',
              context,
              SnackBarType.success,
            );
          }
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Une erreur est survenue lors de la mise à jour',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> deletePlanning(int idPlanning) async {
    try {
      isLoading.value = true;
      final result = await injector<HomeRepoImpl>().deletePlanning(idPlanning);

      result.fold((failure) => Helper.showNotification(failure.message), (
        response,
      ) {
        planningList.removeWhere((e) => e.id == idPlanning);
        listIdPlanning.remove(idPlanning);
        Helper.showNotification('Programme supprimé avec succès');
      });
    } catch (e) {
      Helper.showNotification('Une erreur est survenue lors de la suppression');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> getProjectNameAndPermissions() async {
    try {
      isLoading.value = true;
      final User? currentUser = injector<HiveHelper>().getUser();
      final result = await injector<HomeRepoImpl>()
          .getProjectNameAndPermissions(
            selectedIdProject,
            currentUser?.id ?? 0,
          );

      result.fold((failure) => Helper.showNotification(failure.message), (
        data,
      ) {
        permissionModel = data;
      });
    } catch (e) {
      Helper.showNotification(
        'Une erreur est survenue lors de la récupération des permissions',
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    projectNameController.dispose();
    projectDescriptionController.dispose();
    projectLocationController.dispose();
    budgetController.dispose();
    projectDurationController.dispose();
    projectEndDateController.dispose();
    projectStartDateController.dispose();
    searchController.dispose();
    super.onClose();
  }
}
