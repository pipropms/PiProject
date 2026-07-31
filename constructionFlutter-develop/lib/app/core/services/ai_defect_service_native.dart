import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class AIDefectResult {
  final String label;
  final String rawLabel;
  final double confidence;

  AIDefectResult({
    required this.label,
    required this.rawLabel,
    required this.confidence,
  });
}

class AIDefectService {
  Interpreter? _interpreter;
  List<String> _labels = [];

  Future<void> loadModel() async {
    _interpreter ??= await Interpreter.fromAsset(
      'assets/ml/building_defect_model.tflite',
    );

    final labelsData = await rootBundle.loadString(
      'assets/ml/labels.txt',
    );

    _labels = labelsData
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (_labels.isEmpty) {
      throw Exception('labels.txt est vide');
    }

    final inputTensor = _interpreter!.getInputTensor(0);
    final outputTensor = _interpreter!.getOutputTensor(0);

    print('AI INPUT SHAPE: ${inputTensor.shape}');
    print('AI INPUT TYPE: ${inputTensor.type}');
    print('AI OUTPUT SHAPE: ${outputTensor.shape}');
    print('AI OUTPUT TYPE: ${outputTensor.type}');
    print('AI LABELS: $_labels');
  }

  Future<AIDefectResult> predict(File imageFile) async {
    if (_interpreter == null || _labels.isEmpty) {
      await loadModel();
    }

    final imageBytes = await imageFile.readAsBytes();
    final originalImage = img.decodeImage(imageBytes);

    if (originalImage == null) {
      throw Exception('Image invalide');
    }

    final resizedImage = img.copyResize(
      originalImage,
      width: 224,
      height: 224,
    );

    final input = List.generate(
      1,
      (_) => List.generate(
        224,
        (y) => List.generate(
          224,
          (x) {
            final pixel = resizedImage.getPixel(x, y);

            return [
              pixel.r.toDouble(),
              pixel.g.toDouble(),
              pixel.b.toDouble(),
            ];
          },
        ),
      ),
    );

    final outputShape = _interpreter!.getOutputTensor(0).shape;
    final outputClassCount = outputShape.last;

    final output = List.generate(
      1,
      (_) => List.filled(outputClassCount, 0.0),
    );

    _interpreter!.run(input, output);

    final scores = output[0].map((e) => e.toDouble()).toList();

    int bestIndex = 0;
    double bestScore = scores[0];

    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > bestScore) {
        bestScore = scores[i];
        bestIndex = i;
      }
    }

    final rawLabel =
        bestIndex < _labels.length ? _labels[bestIndex] : 'unknown';

    final labelsMap = {
      'algae': 'Presence d\'humidite',
      'major_crack': 'Fissure importante',
      'minor_crack': 'Fissure legere',
      'normal': 'Aucun defaut',
      'peeling': 'Degradation de surface',
      'spalling': 'Deterioration du beton',
      'stain': 'Trace ou tache',
    };

    print('AI SCORES: $scores');
    print('AI BEST INDEX: $bestIndex');
    print('AI RAW LABEL: $rawLabel');
    print('AI CONFIDENCE: $bestScore');

    return AIDefectResult(
      rawLabel: rawLabel,
      label: labelsMap[rawLabel] ?? rawLabel,
      confidence: bestScore,
    );
  }

  void close() {
    _interpreter?.close();
    _interpreter = null;
  }
}
