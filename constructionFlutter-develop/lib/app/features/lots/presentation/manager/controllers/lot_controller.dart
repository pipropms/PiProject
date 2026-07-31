import 'dart:async';

import 'package:constructionflutter/app/core/helpers/helpers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/core.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../../home/data/repositories/home_repo.dart';
import '../../../../login/data/models/user.dart';
import '../../../data/models/lot_model.dart';
import '../../../data/models/predefined_lot_model.dart';
import '../../../data/repositories/lot_repo.dart';

class LotController extends GetxController with StateMixin<List<LotModel>> {
  /// lot model
  Rx<LotModel> lot = LotModel().obs;
  final RxList<User?> selectedUsers = <User?>[].obs;
  final RxList<User?> listUsers = <User?>[].obs;

  User? user;

  /// id projet
  int idProject = 0;
  int? _activeLotsProjectId;
  Future<void>? _activeLotsRequest;

  /// Form keys for each step in the project creation process
  final GlobalKey<FormState> step1FormKey = GlobalKey<FormState>();

  /// Predefined lot names with "Autre..." option
  final List<String> predefinedLotNames = [
    'Lot génie civil: gros œuvre',
    'Lot génie civil: second œuvre',
    'Lot structures métalliques',
    'Lot menuiseries métalliques',
    'Lot menuiseries bois',
    'Lot menuiseries aluminium',
    'Lot peinture',
    'Lot électricité',
    'Lot fluide',
    'Lot plomberie et sanitaires',
    'Lot froid et climatisation',
    'Lot voiries et réseaux divers',
    'Autre...', // Special option for custom input
  ];

  /// Flag to track if "Autre..." is selected
  RxBool isCustomNameSelected = false.obs;

  /// Selected predefined lot name
  RxString selectedLotName = ''.obs;

  /// Text editing controllers for project details
  TextEditingController lotNameController = TextEditingController();
  TextEditingController lotDescriptionController = TextEditingController();
  TextEditingController projectLocationController = TextEditingController();
  TextEditingController budgetController = TextEditingController();
  TextEditingController lotDurationController = TextEditingController();
  TextEditingController lotEndDateController = TextEditingController();
  TextEditingController lotStartDateController = TextEditingController();
  LotModel lotModel = LotModel();

  // Project Location
  String latitude = '';
  String longitude = '';

  String selectedDurationUnit = LanguageGlobalVar.DAY.tr;

  final List<LotModel> lotList = <LotModel>[];

  /// Loading
  RxBool isLoading = false.obs;

  RxInt selectedItem = 0.obs;

  /// Predefined lots selection
  final RxList<PredefinedLotModel> predefinedLots = <PredefinedLotModel>[].obs;
  final RxList<int> selectedLotIds = <int>[].obs;

  @override
  Future<void> onInit() async {
    super.onInit();
    final homeController = Get.find<HomeController>();
    idProject = homeController.selectedIdProject;
    projectLocationController.text =
        homeController.projectModel.value.localisation ?? '';
    latitude = homeController.projectModel.value.latitude ?? '';
    longitude = homeController.projectModel.value.longitude ?? '';
    // Initialize with first predefined lot name
    if (predefinedLotNames.isNotEmpty) {
      selectedLotName.value = predefinedLotNames[0];
    }

    // Set up listener for selectedLotName changes
    ever(selectedLotName, (String name) {
      if (name == 'Autre...') {
        isCustomNameSelected.value = true;
      } else {
        isCustomNameSelected.value = false;
      }
    });

    if (idProject > 0) {
      await getAllLot();
    } else {
      change([], status: RxStatus.loading());
    }
  }

  Future<void> getAllLot({int? projectId}) {
    final resolvedProjectId = projectId ?? idProject;
    if (resolvedProjectId <= 0) {
      change([], status: RxStatus.loading());
      return Future.value();
    }

    idProject = resolvedProjectId;

    if (_activeLotsProjectId == resolvedProjectId &&
        _activeLotsRequest != null) {
      return _activeLotsRequest!;
    }

    _activeLotsProjectId = resolvedProjectId;
    _activeLotsRequest = _loadLots(resolvedProjectId).whenComplete(() {
      if (_activeLotsProjectId == resolvedProjectId) {
        _activeLotsProjectId = null;
        _activeLotsRequest = null;
      }
    });

    return _activeLotsRequest!;
  }

  Future<void> _loadLots(int projectId) async {
    lotList.clear();
    change([], status: RxStatus.loading());

    final List<LotModel> combinedLots = [];

    // 1. Lots personnalisés (sous-projets)
    final customResult =
        await injector<LotRepoImpl>().getAllLotsById(projectId);
    if (isClosed || idProject != projectId) return;

    final hasError = customResult.fold(
      (failure) {
        if (!isClosed && idProject == projectId) {
          change([], status: RxStatus.error(failure.message));
        }
        return true;
      },
      (customLots) {
        if (customLots != null) {
          combinedLots.addAll(customLots);
        }
        return false;
      },
    );

    if (hasError) return;

    // 2. Lots prédéfinis liés au projet
    final predefinedResult =
        await injector<LotRepoImpl>().getLotsByProjectId(projectId);
    if (isClosed || idProject != projectId) return;

    predefinedResult.fold(
      (failure) {
        // Ignorer silencieusement
      },
      (predefinedLots) {
        if (predefinedLots != null) {
          combinedLots.addAll(
            predefinedLots
                .map(
                  (p) => LotModel(
                    id: p.id,
                    name: p.name,
                    description: p.description,
                  ),
                )
                .toList(),
          );
        }
      },
    );

    if (isClosed || idProject != projectId) return;

    lotList.assignAll(combinedLots);
    if (lotList.isEmpty) {
      change([], status: RxStatus.empty());
    } else {
      change(lotList, status: RxStatus.success());
    }
  }

  Future<void> addLot({required BuildContext context}) async {
    isLoading.toggle();
    try {
      // Use either custom name or selected predefined name
      final String lotName = isCustomNameSelected.value
          ? lotNameController.text
          : selectedLotName.value;

      final result = await injector<LotRepoImpl>().addLot(
        LotModel(
          name: lotName,
          description: lotDescriptionController.text,
          startDate: Helper.textToIsoFormat(DateTime.now().toString()),
          endDate: Helper.textToIsoFormat(lotEndDateController.text),
          budget: Helper.stringToInt(budgetController.text).toDouble(),
          localisation: projectLocationController.text,
          delai: int.tryParse(lotDurationController.text),
          delaiUnity: selectedDurationUnit,
          activityProjects: [],
          listIdPlannings: [],
          parentId: idProject,
          color: 'color',
        ),
      );
      await result.fold(
        (l) {
          Helper.showSnackBar(l.message, context, SnackBarType.error);
        },
        (r) async {
          clearData();
          await getAllLot();
          Helper.showSnackBar('Votre Lot a été crée avec succés', context,
              SnackBarType.success);
          Get.back();
        },
      );
    } catch (e) {
      Get.snackbar('Error', 'Error during logging in: $e');
    } finally {
      isLoading.toggle(); // This will stop the loading spinner
    }
  }

  Future<void> updateProjectStakeholders(BuildContext context) async {
    isLoading.value = true;

    lot.value.userProjects = selectedUsers
        .map(
          (element) => UserProjects(
            userId: element?.id,
            role: element?.function ?? '-',
            projectId: lot.value.id,
          ),
        )
        .toList();

    try {
      final result = await injector<LotRepoImpl>().updateLot(lot.value);
      await result.fold(
        (failure) {
          FailureHelper.instance.handleFailures(failure, context);
          isLoading.value = false;
        },
        (response) async {
          if (response != null) {
            await getAllLot(); // Refresh the lot list
            lot.value = LotModel.fromJson(response['data']);
            Get.back(result: true); // Return true to trigger refresh in parent
            Helper.showSnackBar(
                'Les parties prenantes ont été mises à jour avec succès',
                context,
                SnackBarType.success);
            isLoading.value = false;
          }
        },
      );
    } catch (e) {
      isLoading.value = false;
      Get.snackbar('Erreur', 'Erreur lors de la mise à jour: $e');
    }
  }

  void clearData() {
    lotNameController.clear();
    lotDescriptionController.clear();
    projectLocationController.clear();
    budgetController.clear();
    lotDurationController.clear();
    lotStartDateController.clear();
    lotEndDateController.clear();
    isCustomNameSelected.value = false;
    selectedLotName.value =
        predefinedLotNames.isNotEmpty ? predefinedLotNames[0] : '';
  }

  void calculateEndDate() {
    final int duration = int.tryParse(lotDurationController.text) ?? 0;
    if (duration <= 0) return;

    final int years =
        (selectedDurationUnit == LanguageGlobalVar.YEAR.tr) ? duration : 0;
    final int months =
        (selectedDurationUnit == LanguageGlobalVar.MONTH.tr) ? duration : 0;
    final int days =
        (selectedDurationUnit == LanguageGlobalVar.DAY.tr) ? duration : 0;

    lotEndDateController.text = Helper.formatDate(Helper.addDurationToDateTime(
        DateTime.parse(lotStartDateController.text), days, months, years));
  }

  Future<void> updateRedirection() async {
    final String currentLotName = lotModel.name ?? '';

    // Check if the lot name is one of the predefined names (excluding "Autre...")
    if (predefinedLotNames.contains(currentLotName) &&
        currentLotName != 'Autre...') {
      selectedLotName.value = currentLotName;
      // isCustomNameSelected will be automatically set by the listener
    } else {
      selectedLotName.value = 'Autre...';
      lotNameController.text = currentLotName;
      // isCustomNameSelected will be automatically set by the listener
    }

    lotDescriptionController.text = lotModel.description ?? '';
    projectLocationController.text = lotModel.localisation ?? '';
    budgetController.text =
        Helper.formatWithPeriods(lotModel.budget.toString());
    lotDurationController.text = lotModel.delai.toString();
    lotStartDateController.text = Helper.formatDate(
        DateTime.parse(lotModel.startDate ?? DateTime.now().toString()));
    lotEndDateController.text = Helper.formatDate(
        DateTime.parse(lotModel.endDate ?? DateTime.now().toString()));
    selectedDurationUnit = lotModel.delaiUnity ?? '';
    latitude = lotModel.latitude ?? '';
    longitude = lotModel.longitude ?? '';

    await Get.toNamed(AppRoutes.ADD_LOT, arguments: {'isUpdate': true});
  }

  Future<void> updateLot(BuildContext context) async {
    try {
      isLoading.value = true;
      // Use either custom name or selected predefined name
      final String lotName = isCustomNameSelected.value
          ? lotNameController.text
          : selectedLotName.value;

      final result = await injector<LotRepoImpl>().updateLot(
        LotModel(
          id: lotModel.id,
          name: lotName,
          description: lotDescriptionController.text,
          startDate: Helper.textToIsoFormat(lotStartDateController.text),
          endDate: Helper.textToIsoFormat(lotEndDateController.text),
          budget: Helper.stringToInt(budgetController.text).toDouble(),
          localisation: projectLocationController.text,
          latitude: latitude,
          longitude: longitude,
          delai: int.tryParse(lotDurationController.text),
          delaiUnity: selectedDurationUnit,
          color: 'color',
          isActive: true,
        ),
      );

      await result.fold(
        (failure) => FailureHelper.instance.handleFailures(failure, context),
        (project) async {
          clearData();
          await getAllLot();
          Get.back();
          Helper.showSnackBar(
            'Votre Lot a été mis à jour avec succès',
            context,
            SnackBarType.success,
          );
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

  Future<void> loadPredefinedLots() async {
    isLoading.value = true;
    final result = await injector<LotRepoImpl>().getPredefinedLots();
    result.fold(
      (failure) {
        Helper.showNotification(failure.message);
      },
      (lots) {
        predefinedLots.assignAll(lots ?? []);
      },
    );
    isLoading.value = false;
  }

  Future<void> loadProjectLots(int projectId) async {
    final result = await injector<LotRepoImpl>().getLotsByProjectId(projectId);
    result.fold(
      (failure) {
        // Silently fail — pre-selection is optional
      },
      (lots) {
        selectedLotIds.assignAll(lots?.map((l) => l.id!).toList() ?? []);
      },
    );
  }

  void toggleLotSelection(int lotId) {
    if (selectedLotIds.contains(lotId)) {
      selectedLotIds.remove(lotId);
    } else {
      selectedLotIds.add(lotId);
    }
  }

  Future<void> saveProjectLots(int projectId) async {
    isLoading.value = true;
    final result = await injector<HomeRepoImpl>()
        .updateProjectLots(projectId, selectedLotIds.toList());
    result.fold(
      (failure) {
        Helper.showNotification(failure.message);
      },
      (response) {
        Helper.showNotification('Lots mis à jour avec succès');
        Get.back(result: true);
      },
    );
    isLoading.value = false;
  }
}
