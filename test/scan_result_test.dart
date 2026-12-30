import 'package:flutter_test/flutter_test.dart';
import 'package:tbai_africa/models/scan_result.dart';

void main() {
  test('ScanResult parses a synthetic result', () {
    final result = ScanResult.fromJson({
      'label': 'Tuberculosis',
      'probability': 0.75,
      'riskLevel': 'High',
      'message': 'Synthetic test only',
    });
    expect(result.label, 'Tuberculosis');
    expect(result.probability, 0.75);
    expect(result.gradcamUri, isNull);
  });
}
