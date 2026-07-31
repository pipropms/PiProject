import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../config/app_text_styles.dart';
import '../../../../../core/core.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../../core/services/ai_defect_service.dart';
import '../../../../home/home.dart';
import '../../../../login/data/models/user.dart';
import '../../../data/models/reserve_model.dart';
import '../../../data/repositories/reserve_repo.dart';
import '../../../domain/models/marker_model.dart';
import '../../../domain/models/task_reserve_model.dart';

class ReserveController extends GetxController
    with StateMixin<List<ReserveModel>> {
  final RxInt selectedItem = 0.obs;
  final int reserveId = 0;

  int projectId = 0;

  final GlobalKey<FormState> reserveStep1FormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> reserveStep2FormKey = GlobalKey<FormState>();

  TextEditingController nameController = TextEditingController();
  TextEditingController descriptionController = TextEditingController();
  TextEditingController locationController = TextEditingController();
  TextEditingController dateController = TextEditingController();
  TextEditingController startTimeController = TextEditingController();
  TextEditingController endTimeController = TextEditingController();

  RxList<TaskReserveModel> taskOptions = <TaskReserveModel>[].obs;
  RxDouble selectedLatitude = 0.0.obs;
  RxDouble selectedLongitude = 0.0.obs;
  RxBool hasSelectedLocation = false.obs;

  void setMapLocation(double lat, double lng) {
    selectedLatitude.value = lat;
    selectedLongitude.value = lng;
    hasSelectedLocation.value = true;

    locationController.text =
        '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';

    update();
  }

  final List<String> priorityOptions = [
    'Urgent',
    'Élevée',
    'Moyenne',
    'Faible',
  ];

  final RxString selectedPriority = 'Moyenne'.obs;

  final RxList<XFile> images = <XFile>[].obs;
  Rx<String?> pdfPath = Rx<String?>(null);

  final List<int> filesId = [];
  final RxList<MarkerModel> markers = <MarkerModel>[].obs;

  int? selectedFileId;

  RxString duration = ''.obs;
  final List<ReserveModel> reserves = <ReserveModel>[];

  MarkerModel? selectedZone;

  RxBool isLoading = false.obs;

  // IA
  final AIDefectService aiService = AIDefectService();

  RxBool isAnalyzingImage = false.obs;
  RxString aiDefectLabel = ''.obs;
  RxDouble aiConfidence = 0.0.obs;
  int _loadGeneration = 0;

  void setPriority(String priority) {
    selectedPriority.value = priority;
    update();
  }

  Future<void> addImage(XFile? image) async {
    if (image == null) return;

    try {
      // Vérifier que le fichier existe
      final file = File(image.path);
      if (!await file.exists()) {
        Get.snackbar(
          'Fichier invalide',
          'L’image sélectionnée n’existe pas sur l’appareil.',
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
        return;
      }

      isAnalyzingImage.value = true;
      images.add(image);

      if (!isClosed) update();

      // ANALYSE IA
      await _analyzeReserveImageSafely(image);
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Erreur lors de l’ajout image : $e',
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      if (!isClosed) update();
    }
  }

  Future<void> _analyzeReserveImageSafely(XFile image) async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (isClosed) return;
      await analyzeReserveImage(image);
    } catch (e) {
      if (!isClosed) {
        Get.snackbar(
          'Erreur IA',
          'Analyse impossible : $e',
          backgroundColor: Colors.orange.withOpacity(0.9),
          colorText: Colors.white,
        );
      }
    } finally {
      if (!isClosed) {
        isAnalyzingImage.value = false;
        update();
      }
    }
  }

  Future<void> analyzeReserveImage(XFile image) async {
    try {
      if (isClosed) return;
      isAnalyzingImage.value = true;
      aiDefectLabel.value = '';
      aiConfidence.value = 0.0;

      final file = File(image.path);
      if (!await file.exists()) {
        throw Exception('Le fichier image n\'existe pas');
      }

      final result = await aiService.predict(file);

      if (!isClosed) {
        aiDefectLabel.value = result.label;
        aiConfidence.value = result.confidence * 100;
      }
    } catch (e) {
      rethrow;
    }
  }

  void removeImage(int index) {
    if (index >= 0 && index < images.length) {
      images.removeAt(index);
    }

    aiDefectLabel.value = '';
    aiConfidence.value = 0.0;
    isAnalyzingImage.value = false;

    update();
  }

  void setPdfPath(String path) {
    pdfPath.value = path;
  }

  void clearMarkers() {
    markers.clear();
  }

  void setSelectedZone(MarkerModel zone) {
    selectedZone = zone;
    update();
  }

  void clearSelectedZone() {
    selectedZone = null;
    update();
  }

  @override
  void onInit() {
    super.onInit();

    projectId = Get.find<HomeController>().selectedIdProject;
    unawaited(getAllReserves());
    unawaited(getTasks());
  }

  Future<void> getAllReserves() async {
    final int requestGeneration = ++_loadGeneration;
    reserves.clear();
    change(<ReserveModel>[], status: RxStatus.loading());

    if (projectId <= 0) {
      change(
        <ReserveModel>[],
        status: RxStatus.error('Projet introuvable'),
      );
      return;
    }

    try {
      final result =
          await injector<ReserveRepoImpl>().getAllReservesById(projectId);

      if (isClosed || requestGeneration != _loadGeneration) return;

      result.fold(
        (failure) {
          change(
            <ReserveModel>[],
            status: RxStatus.error(failure.message),
          );
        },
        (data) {
          final loadedReserves = data ?? <ReserveModel>[];
          reserves.assignAll(loadedReserves);
          change(
            List<ReserveModel>.from(reserves),
            status: reserves.isEmpty ? RxStatus.empty() : RxStatus.success(),
          );
        },
      );
    } catch (error, stackTrace) {
      debugPrint('[RESERVE] Erreur de chargement: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!isClosed && requestGeneration == _loadGeneration) {
        change(
          <ReserveModel>[],
          status: RxStatus.error('Impossible de charger les réserves.'),
        );
      }
    }
  }

  Future<void> getTasks() async {
    try {
      final result = await injector<ReserveRepoImpl>().getTasks();

      result.fold(
        (failure) {
          print('Failed to fetch tasks: ${failure.message}');
        },
        (data) {
          if (data != null && data.isNotEmpty) {
            taskOptions.assignAll(data);
          }
        },
      );
    } catch (error, stackTrace) {
      debugPrint('[RESERVE] Erreur de chargement des tâches: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> addReserve({required BuildContext context}) async {
    if (isAnalyzingImage.value) {
      Helper.showSnackBar(
        'Veuillez attendre la fin de l’analyse IA',
        context,
        SnackBarType.error,
      );
      return;
    }

    if (images.isEmpty) {
      Helper.showSnackBar(
        'Veuillez ajouter au moins une image',
        context,
        SnackBarType.error,
      );
      return;
    }

    if (markers.isEmpty) {
      Helper.showSnackBar(
        'Veuillez marquer au moins une zone sur le plan',
        context,
        SnackBarType.error,
      );
      return;
    }

    final User? user = injector<HiveHelper>().getUser();

    if (user?.id == null) {
      Helper.showSnackBar(
        'Utilisateur introuvable',
        context,
        SnackBarType.error,
      );
      return;
    }

    isLoading.value = true;

    try {
      final uploadedFileIds = <int>[];

      for (final image in images) {
        final fileId = await uploadFile(image, context);
        if (fileId == null) {
          Helper.showSnackBar(
            'Impossible de téléverser les images de la réserve.',
            context,
            SnackBarType.error,
          );
          return;
        }
        uploadedFileIds.add(fileId);
      }

      filesId
        ..clear()
        ..addAll(uploadedFileIds);

      final reserve = ReserveModel(
        nom: nameController.text.trim(),
        declaration: descriptionController.text.trim(),
        projectId: projectId,
        imagesId: filesId,
        markers: markers,
        priority: selectedPriority.value,
        status: 'En cours',
        localisation: locationController.text.trim(),
        userId: user!.id,
        idFilePlan: selectedFileId,
        aiDefectLabel: aiDefectLabel.value,
        aiConfidence: aiConfidence.value,
      );

      final result = await injector<ReserveRepoImpl>().addReserve(reserve);

      await result.fold(
        (failure) {
          FailureHelper.instance.handleFailures(failure, context);
        },
        (data) async {
          clearData();
          await getAllReserves();

          Helper.showSnackBar(
            'Votre réserve a été créée avec succès',
            context,
            SnackBarType.success,
          );

          Get.back(result: true);
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Erreur lors de la création de la réserve: $e',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void clearData() {
    nameController.clear();
    descriptionController.clear();
    locationController.clear();
    dateController.clear();
    startTimeController.clear();
    endTimeController.clear();
    selectedLatitude.value = 0.0;
    selectedLongitude.value = 0.0;
    hasSelectedLocation.value = false;
    locationController.clear();
    images.clear();
    markers.clear();
    pdfPath.value = null;
    clearSelectedZone();

    filesId.clear();
    selectedFileId = null;

    selectedPriority.value = 'Moyenne';
    duration.value = '';

    aiDefectLabel.value = '';
    aiConfidence.value = 0.0;
    isAnalyzingImage.value = false;

    update();
  }

  Future<void> updateReserveStatus(
    int reserveId,
    String newStatus,
    BuildContext context,
  ) async {
    isLoading.value = true;
    try {
      final result = await injector<ReserveRepoImpl>().updateReserveStatus(
        reserveId,
        newStatus,
      );
      result.fold(
        (failure) {
          Helper.showSnackBar(
            'Erreur: ${failure.message}',
            context,
            SnackBarType.error,
          );
        },
        (data) {
          final index = reserves.indexWhere((r) => r.id == reserveId);
          if (index != -1) {
            reserves[index] = reserves[index].copyWith(status: newStatus);
            change(
              List<ReserveModel>.from(reserves),
              status: RxStatus.success(),
            );
          }
          Helper.showSnackBar(
            'Statut mis à jour : $newStatus',
            context,
            SnackBarType.success,
          );
        },
      );
    } catch (error, stackTrace) {
      debugPrint('[RESERVE] Erreur de mise à jour: $error');
      debugPrintStack(stackTrace: stackTrace);
      Helper.showSnackBar(
        'Impossible de mettre à jour la réserve.',
        context,
        SnackBarType.error,
      );
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  Future<int?> uploadFile(XFile file, BuildContext context) async {
    unawaited(
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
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
                  style: AppTextStyles.uploadText.copyWith(
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    try {
      final result = await Helper.uploadFile(file);

      if (result.containsKey('fileId') && result['fileId'] != 0) {
        final fileId = int.tryParse(result['fileId'].toString());
        if (fileId == null || fileId <= 0) {
          Helper.showSnackBar(
            'Échec du téléchargement du fichier.',
            context,
            SnackBarType.error,
          );
          return null;
        }

        Helper.showSnackBar(
          'Fichier téléchargé avec succès.',
          context,
          SnackBarType.success,
        );
        return fileId;
      } else {
        Helper.showSnackBar(
          'Échec du téléchargement du fichier.',
          context,
          SnackBarType.error,
        );
        return null;
      }
    } catch (e) {
      Helper.showSnackBar(
        'Erreur lors du téléchargement: $e',
        context,
        SnackBarType.error,
      );
      return null;
    } finally {
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  void onClose() {
    _loadGeneration++;
    nameController.dispose();
    descriptionController.dispose();
    locationController.dispose();
    dateController.dispose();
    startTimeController.dispose();
    endTimeController.dispose();
    super.onClose();
  }
}
