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
  Future<void> loadModel() async {
    throw UnsupportedError(
        'La detection IA locale n est pas disponible sur Web');
  }

  Future<AIDefectResult> predict(Object imageFile) async {
    throw UnsupportedError(
        'La detection IA locale n est pas disponible sur Web');
  }

  void close() {}
}
