import 'dart:async';
import 'dart:io';

import 'package:constructionflutter/app/core/helpers/helpers.dart';
import 'package:constructionflutter/app/core/widgets/pdf_view_widget.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../config/app_text_styles.dart';
import '../../../../../config/base_url_config.dart';
import '../../../../../core/enums/enums.dart';
import '../../../../../core/helpers/dio_helper.dart';
import '../../../../../core/helpers/hive_helper.dart';
import '../../../../../core/services/injector.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../data/models/zone_model.dart';
import '../../../data/repositories/zone_repo.dart';

class ZoneController extends GetxController with StateMixin<List<ZoneModel>> {
  final RxList<ZoneModel> zoneList = <ZoneModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxList<XFile> files = <XFile>[].obs;
  final RxBool isFileUploaded = false.obs;

  String path = '';
  String size = '';
  int fileId = -1;

  final GlobalKey<FormState> step1FormKey = GlobalKey<FormState>();

  final TextEditingController zoneNameController = TextEditingController();
  final TextEditingController zoneDescriptionController =
      TextEditingController();
  int _loadGeneration = 0;

  @override
  void onInit() {
    super.onInit();
    resetFileState();
    unawaited(getAllZones());
  }

  @override
  void onClose() {
    _loadGeneration++;
    zoneNameController.dispose();
    zoneDescriptionController.dispose();
    super.onClose();
  }

  void resetFileState() {
    files.clear();
    isFileUploaded.value = false;
    path = '';
    size = '';
    fileId = -1;
  }

  void clearData() {
    zoneNameController.clear();
    zoneDescriptionController.clear();
    resetFileState();
  }

  Future<void> addZone({required BuildContext context}) async {
    if (!(step1FormKey.currentState?.validate() ?? false)) {
      return;
    }

    final int projectId =
        Get.find<HomeController>().projectModel.value.id ?? -1;

    if (projectId == -1) {
      Helper.showSnackBar(
        'Projet introuvable',
        context,
        SnackBarType.error,
      );
      return;
    }

    isLoading.value = true;

    try {
      final zone = ZoneModel(
        name: zoneNameController.text.trim(),
        description: zoneDescriptionController.text.trim(),
        projectId: projectId,
        fileId: isFileUploaded.value && fileId != -1 ? fileId : null,
      );

      print('FLUTTER CREATE ZONE: ${zone.toJson()}');

      final result = await injector<ZoneRepoImpl>().addZone(zone);

      await result.fold(
        (failure) {
          Helper.showSnackBar(
            failure.message,
            context,
            SnackBarType.error,
          );
        },
        (response) async {
          Helper.showSnackBar(
            'Zone créée avec succès',
            context,
            SnackBarType.success,
          );

          final createdZone = ZoneModel(
            id: response['data'] is Map ? response['data']['id'] : null,
            name: zone.name,
            description: zone.description,
            projectId: zone.projectId,
            fileId: zone.fileId,
            fileZone: zone.fileId == null
                ? null
                : ZoneFile(
                    id: zone.fileId,
                    path: path,
                    name: files.isNotEmpty ? files.first.name : null,
                    size: size,
                  ),
          );

          clearData();
          Get.back(result: createdZone);

          await getAllZones();
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Erreur lors de la création de la zone: $e',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> getAllZones() async {
    final int requestGeneration = ++_loadGeneration;
    isLoading.value = true;
    if (!isClosed) {
      change(<ZoneModel>[], status: RxStatus.loading());
    }

    try {
      final int projectId =
          Get.find<HomeController>().projectModel.value.id ?? -1;

      if (projectId <= 0) {
        if (isClosed || requestGeneration != _loadGeneration) return;
        change(
          <ZoneModel>[],
          status: RxStatus.error('Projet introuvable'),
        );
        return;
      }

      final result = await injector<ZoneRepoImpl>().getAllZoneByProjectId(
        projectId,
      );

      if (isClosed || requestGeneration != _loadGeneration) return;

      result.fold(
        (failure) {
          change(
            <ZoneModel>[],
            status: RxStatus.error(failure.message),
          );
        },
        (zones) {
          zoneList.assignAll(zones ?? []);

          if (zoneList.isEmpty) {
            change([], status: RxStatus.empty());
          } else {
            change(zoneList, status: RxStatus.success());
          }
        },
      );
    } catch (error, stackTrace) {
      debugPrint('[PLAN] Erreur de chargement: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!isClosed && requestGeneration == _loadGeneration) {
        change(
          <ZoneModel>[],
          status: RxStatus.error('Impossible de charger les plans.'),
        );
      }
    } finally {
      if (!isClosed && requestGeneration == _loadGeneration) {
        isLoading.value = false;
      }
    }
  }

  ZoneModel? getZoneById(int id) {
    return zoneList.firstWhereOrNull((zone) => zone.id == id);
  }

  Future<void> uploadFile(XFile file, BuildContext context) async {
    if (isFileUploaded.value) {
      Helper.showSnackBar(
        'Un plan est déjà téléchargé. Veuillez supprimer le plan existant avant d’en ajouter un nouveau.',
        context,
        SnackBarType.warning,
      );
      return;
    }

    unawaited(
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SpinKitCircle(
                  color: AppColors.primaryColor,
                ),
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

      print('FLUTTER UPLOAD RESULT: $result');

      final uploadedFileId = result['fileId'];
      final uploadedPath = result['path'] ?? result['filePath'];

      if (uploadedFileId != null && uploadedFileId != 0) {
        path = uploadedPath ?? '';
        size = await Helper.getFileSizeFromXFile(file, 2);
        fileId = uploadedFileId;

        files.clear();
        files.add(file);

        isFileUploaded.value = true;

        Helper.showSnackBar(
          'Plan téléchargé avec succès.',
          context,
          SnackBarType.success,
        );
      } else {
        Helper.showSnackBar(
          'Échec du téléchargement du fichier.',
          context,
          SnackBarType.error,
        );
      }
    } catch (e) {
      Helper.showSnackBar(
        'Erreur lors du téléchargement: $e',
        context,
        SnackBarType.error,
      );
    } finally {
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> downloadZoneFile(String path) async {
    try {
      final dio = injector<DioHelper>().dio;

      final String endpoint = BaseUrlConfig.endpoint(path);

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

      final String timestamp = DateFormat('yyyyMMdd_HHmmss').format(
        DateTime.now(),
      );

      final String fileName = 'plan_$timestamp.pdf';
      final String filePath = '${downloadsDir.path}/$fileName';

      final Options options = Options(
        headers: {
          HttpHeaders.authorizationHeader:
              'Bearer ${injector<HiveHelper>().getToken()}',
        },
        responseType: ResponseType.bytes,
      );

      final response = await dio.get(
        endpoint,
        options: options,
      );

      if (response.statusCode == 200) {
        final file = File(filePath);

        await file.writeAsBytes(response.data);

        Get.snackbar(
          'Succès',
          'Plan téléchargé avec succès: $fileName',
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
        'Erreur lors du téléchargement du plan: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );

      print('Erreur lors du téléchargement du plan: $e');
    }
  }

  void viewZoneFile(String path) {
    if (path.isEmpty) {
      Get.snackbar(
        'Fichier introuvable',
        'Aucun fichier n’est associé à cette zone',
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    final String url = BaseUrlConfig.resolve(path);

    print('ZONE FILE URL: $url');

    Get.to(
      PDFViewer(
        pdfUrl: url,
      ),
    );
  }

  void deleteZone(BuildContext context, int id) {
    Helper.showDeleteConfirmationDialog(
      context,
      () async {
        final result = await injector<ZoneRepoImpl>().deleteZone(id);

        result.fold(
          (failure) {
            Helper.showSnackBar(
              failure.message,
              context,
              SnackBarType.error,
            );
          },
          (data) async {
            Helper.showSnackBar(
              'Zone supprimée avec succès',
              context,
              SnackBarType.success,
            );

            await getAllZones();
          },
        );
      },
    );
  }

  void removeUploadedFile() {
    resetFileState();
  }
}
