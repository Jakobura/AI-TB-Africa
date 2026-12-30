class ScanResult {
  final String label;
  final double probability;
  final String riskLevel;
  final String message;
  final String? gradcamUri;

  ScanResult({
    required this.label,
    required this.probability,
    required this.riskLevel,
    required this.message,
    this.gradcamUri,
  });

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    return ScanResult(
      label: json['label']?.toString() ?? 'Unknown',
      probability: (json['probability'] as num?)?.toDouble() ?? 0.0,
      riskLevel: json['riskLevel']?.toString() ?? 'Unknown',
      message: json['message']?.toString() ?? 'No message returned.',
      gradcamUri: json['gradcamUri']?.toString(),
    );
  }
}