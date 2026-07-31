import 'dart:io';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/ai_defect_service.dart';

class AIDetectionController extends GetxController {
  final ImagePicker _picker = ImagePicker();
  final AIDefectService _aiService = AIDefectService();

  Rx<File?> selectedImage = Rx<File?>(null);

  RxBool isLoading = false.obs;
  RxString resultLabel = ''.obs;
  RxString rawLabel = ''.obs;
  RxDouble confidence = 0.0.obs;

  Future<void> pickFromGallery() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );

    if (pickedFile == null) return;

    selectedImage.value = File(pickedFile.path);
    await analyzeImage();
  }

  Future<void> pickFromCamera() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 100,
    );

    if (pickedFile == null) return;

    selectedImage.value = File(pickedFile.path);
    await analyzeImage();
  }

  Future<void> analyzeImage() async {
    final image = selectedImage.value;

    if (image == null) return;

    try {
      isLoading.value = true;
      resultLabel.value = '';
      rawLabel.value = '';
      confidence.value = 0.0;

      final result = await _aiService.predict(image);

      resultLabel.value = result.label;
      rawLabel.value = result.rawLabel;

      // Same as FastAPI: confidence * 100
      confidence.value = result.confidence * 100;
    } catch (e) {
      Get.snackbar(
        'Erreur IA',
        e.toString(),
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _aiService.close();
    super.onClose();
  }
}