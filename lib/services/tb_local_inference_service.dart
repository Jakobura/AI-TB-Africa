import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';
import 'package:image/image.dart' as img;

import '../models/scan_result.dart';

class TbLocalInferenceService {
  static const String _modelPath = 'assets/models/tbai_africa_model.tflite';
  static const String _camModelPath = 'assets/models/tbai_africa_cam_model.tflite';
  static const String _labelsPath = 'assets/models/labels.txt';
  static const String _camMetaPath = 'assets/models/cam_meta.json';

  Interpreter? _classifier;
  Interpreter? _camExtractor;
  List<String> _labels = [];
  Map<String, dynamic>? _camMeta;

  Future<void> load() async {
    if (_classifier != null && _camExtractor != null) return;

    _classifier = await Interpreter.fromAsset(_modelPath);
    _camExtractor = await Interpreter.fromAsset(_camModelPath);

    final rawLabels = await rootBundle.loadString(_labelsPath);
    _labels = rawLabels
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final rawMeta = await rootBundle.loadString(_camMetaPath);
    _camMeta = jsonDecode(rawMeta) as Map<String, dynamic>;

    print('Classifier input shape: ${_classifier!.getInputTensor(0).shape}');
    print('Classifier output shape: ${_classifier!.getOutputTensor(0).shape}');
    print('CAM input shape: ${_camExtractor!.getInputTensor(0).shape}');
    print('CAM output shape: ${_camExtractor!.getOutputTensor(0).shape}');
    print('CAM meta: $_camMeta');
  }

  Future<ScanResult> predictFromFile(File imageFile) async {
    await load();

    final bytes = await imageFile.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw Exception('Unable to decode image.');
    }

    final inputSize = _classifier!.getInputTensor(0).shape[1];
    final resized = img.copyResize(decoded, width: inputSize, height: inputSize);
    final input = _imageToInput(resized, inputSize);

    final classifierOutputShape = _classifier!.getOutputTensor(0).shape;
    Object classifierOutput;

    if (classifierOutputShape.length == 2 &&
        classifierOutputShape[0] == 1 &&
        classifierOutputShape[1] == 1) {
      classifierOutput = List.generate(1, (_) => List.filled(1, 0.0));
    } else if (classifierOutputShape.length == 2 &&
        classifierOutputShape[0] == 1) {
      classifierOutput =
          List.generate(1, (_) => List.filled(classifierOutputShape[1], 0.0));
    } else {
      throw Exception('Unsupported classifier output shape: $classifierOutputShape');
    }

    _classifier!.run(input, classifierOutput);

    final scores = List<double>.from((classifierOutput as List).first);

    double probability;
    String label;

    if (scores.length == 1) {
      probability = scores.first;
      label = probability >= 0.5
          ? (_labels.length > 1 ? _labels[1] : 'Tuberculosis')
          : (_labels.isNotEmpty ? _labels[0] : 'Normal');
    } else {
      final maxScore = scores.reduce((a, b) => a > b ? a : b);
      final maxIndex = scores.indexOf(maxScore);
      probability = maxScore;
      label = maxIndex < _labels.length ? _labels[maxIndex] : 'Unknown';
    }

    final riskLevel = label.toLowerCase().contains('tb') ||
            label.toLowerCase().contains('tuberculosis')
        ? 'High'
        : 'Low';

    final message = label.toLowerCase().contains('tb') ||
            label.toLowerCase().contains('tuberculosis')
        ? 'Model output above the threshold. Research result only; clinical evaluation is required.'
        : 'Model output below the threshold. This does not exclude tuberculosis.';

    String? gradcamUri;
    try {
      final camBytes = await _buildGradcamOverlay(decoded, input, probability);
      if (camBytes != null && camBytes.isNotEmpty) {
        gradcamUri = 'data:image/png;base64,${base64Encode(camBytes)}';
        print('Activation heatmap generated successfully.');
      } else {
        print('Activation heatmap bytes were null or empty.');
      }
    } catch (e) {
      print('Activation heatmap generation failed: $e');
    }

    return ScanResult(
      label: label,
      probability: probability,
      riskLevel: riskLevel,
      message: message,
      gradcamUri: gradcamUri,
    );
  }

  Future<Uint8List?> _buildGradcamOverlay(
    img.Image original,
    List<List<List<List<double>>>> input,
    double probability,
  ) async {
    final camShape = _camExtractor!.getOutputTensor(0).shape;
    print('Using CAM output shape: $camShape');

    if (camShape.length != 4 || camShape[0] != 1) {
      throw Exception('Unexpected CAM output shape: $camShape');
    }

    final h = camShape[1];
    final w = camShape[2];
    final c = camShape[3];

    final output = List.generate(
      1,
      (_) => List.generate(
        h,
        (_) => List.generate(
          w,
          (_) => List.filled(c, 0.0),
        ),
      ),
    );

    _camExtractor!.run(input, output);

    final featureMap =
        (output[0] as List).map<List<List<double>>>((row) {
      return (row as List).map<List<double>>((cell) {
        return List<double>.from(cell as List);
      }).toList();
    }).toList();

    final heatmap = _reduceFeatureMapToHeatmap(featureMap, probability);
    if (heatmap == null) return null;

    final overlay = _overlayHeatmapOnImage(original, heatmap);
    return Uint8List.fromList(img.encodePng(overlay));
  }

  List<List<double>>? _reduceFeatureMapToHeatmap(
    List<List<List<double>>> featureMap,
    double probability,
  ) {
    if (featureMap.isEmpty ||
        featureMap.first.isEmpty ||
        featureMap.first.first.isEmpty) {
      return null;
    }

    final h = featureMap.length;
    final w = featureMap.first.length;
    final c = featureMap.first.first.length;

    final heatmap = List.generate(h, (_) => List.filled(w, 0.0));
    double maxVal = double.negativeInfinity;
    double minVal = double.infinity;

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        double sum = 0.0;
        for (int ch = 0; ch < c; ch++) {
          sum += featureMap[y][x][ch];
        }
        double v = sum / c;
        v *= (0.5 + probability.clamp(0.0, 1.0));

        if (v < 0) v = 0;
        heatmap[y][x] = v;
        if (v > maxVal) maxVal = v;
        if (v < minVal) minVal = v;
      }
    }

    final range = (maxVal - minVal).abs() < 1e-12 ? 1.0 : (maxVal - minVal);

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        heatmap[y][x] = ((heatmap[y][x] - minVal) / range).clamp(0.0, 1.0);
      }
    }

    return heatmap;
  }

  img.Image _overlayHeatmapOnImage(
    img.Image original,
    List<List<double>> heatmap,
  ) {
    final heatH = heatmap.length;
    final heatW = heatmap.first.length;

    final heat = img.Image(width: heatW, height: heatH);

    for (int y = 0; y < heatH; y++) {
      for (int x = 0; x < heatW; x++) {
        final color = _jetColor(heatmap[y][x]);
        heat.setPixelRgb(x, y, color.$1, color.$2, color.$3);
      }
    }

    final resizedHeat = img.copyResize(
      heat,
      width: original.width,
      height: original.height,
      interpolation: img.Interpolation.linear,
    );

    final base = img.copyResize(
      original,
      width: original.width,
      height: original.height,
    );

    const alpha = 0.35;
    final blended = img.Image(width: base.width, height: base.height);

    for (int y = 0; y < base.height; y++) {
      for (int x = 0; x < base.width; x++) {
        final p1 = base.getPixel(x, y);
        final p2 = resizedHeat.getPixel(x, y);

        final r = ((1 - alpha) * p1.r + alpha * p2.r).round().clamp(0, 255);
        final g = ((1 - alpha) * p1.g + alpha * p2.g).round().clamp(0, 255);
        final b = ((1 - alpha) * p1.b + alpha * p2.b).round().clamp(0, 255);

        blended.setPixelRgb(x, y, r, g, b);
      }
    }

    return blended;
  }

  (int, int, int) _jetColor(double v) {
    final x = v.clamp(0.0, 1.0);
    final r = (255 * (1.5 - (4 * x - 3).abs()).clamp(0.0, 1.0)).round();
    final g = (255 * (1.5 - (4 * x - 2).abs()).clamp(0.0, 1.0)).round();
    final b = (255 * (1.5 - (4 * x - 1).abs()).clamp(0.0, 1.0)).round();
    return (r, g, b);
  }

  List<List<List<List<double>>>> _imageToInput(img.Image image, int inputSize) {
    final resized = img.copyResize(image, width: inputSize, height: inputSize);

    return [
      List.generate(inputSize, (y) {
        return List.generate(inputSize, (x) {
          final pixel = resized.getPixel(x, y);
          return [
            pixel.r / 255.0,
            pixel.g / 255.0,
            pixel.b / 255.0,
          ];
        });
      }),
    ];
  }

  void dispose() {
    _classifier?.close();
    _camExtractor?.close();
    _classifier = null;
    _camExtractor = null;
  }
}