import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/scan_result.dart';
import 'services/app_config.dart';
import 'services/tb_local_inference_service.dart';
import 'widgets/action_button.dart';
import 'widgets/result_chip.dart';

void main() {
  runApp(const TbAiAfricaApp());
}

class TbAiAfricaApp extends StatelessWidget {
  const TbAiAfricaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConfig.appName,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TbLocalInferenceService _inferenceService = TbLocalInferenceService();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  File? _selectedImageFile;
  Uint8List? _selectedImageBytes;
  ScanResult? _scanResult;
  bool _loading = false;
  bool _showResults = false;

  bool get _isDesktopLike => AppConfig.isDesktopLike;

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _inferenceService.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      if (_isDesktopLike) {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['jpg', 'jpeg', 'png'],
          withData: true,
        );

        if (result == null || result.files.isEmpty) return;

        final file = result.files.single;
        if (file.path == null) return;

        setState(() {
          _selectedImageFile = File(file.path!);
          _selectedImageBytes =
              file.bytes ?? File(file.path!).readAsBytesSync();
          _scanResult = null;
          _showResults = false;
        });
        return;
      }

      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      setState(() {
        _selectedImageFile = File(picked.path);
        _selectedImageBytes = bytes;
        _scanResult = null;
        _showResults = false;
      });
    } catch (e) {
      _showMessage('Image selection failed: $e');
    }
  }

  Future<void> _takePhoto() async {
    try {
      if (_isDesktopLike) {
        _showMessage(
          'Camera capture is for mobile builds. Use Upload X-Ray Image on Windows.',
        );
        return;
      }

      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 100,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      setState(() {
        _selectedImageFile = File(picked.path);
        _selectedImageBytes = bytes;
        _scanResult = null;
        _showResults = false;
      });
    } catch (e) {
      _showMessage('Live image capture failed: $e');
    }
  }

  Future<void> _liveScan() async {
    await _takePhoto();
    if (_selectedImageFile != null) {
      await _analyze();
    }
  }

  Future<void> _analyze() async {
    if (_selectedImageFile == null) {
      _showMessage('Upload or capture an X-ray image first.');
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      final result = await _inferenceService.predictFromFile(_selectedImageFile!);
      setState(() {
        _scanResult = result;
        _showResults = true;
      });
    } catch (e) {
      _showMessage('Analyze failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _showResultsPanel() {
    if (_scanResult == null) {
      _showMessage('Run Analyze first.');
      return;
    }

    setState(() {
      _showResults = true;
    });
  }

  String _callToActionForResult(ScanResult? result) {
    if (result == null) {
      return 'Run analysis first.';
    }

    final label = result.label.toLowerCase();
    final highRisk = result.riskLevel.toLowerCase() == 'high';

    if (label.contains('tb') ||
        label.contains('tuberculosis') ||
        highRisk) {
      return 'Research output only. Consult a qualified clinician for appropriate evaluation and confirmatory testing.';
    }

    return 'A negative model output does not rule out tuberculosis. Seek clinical evaluation when indicated.';
  }

  String _buildAlertMessage() {
    final r = _scanResult;
    if (r == null) {
      return 'No analysis result is available yet.';
    }

    return [
      'TBAI Africa research prototype result — not for clinical decisions',
      'Prediction: ${r.label}',
      'Model score (TB for sigmoid output): ${(r.probability * 100).toStringAsFixed(2)}%',
      'Model category: ${r.riskLevel}',
      'Clinical Note: ${r.message}',
      'Advice: ${_callToActionForResult(r)}',
    ].join('\n');
  }

  Future<void> _sendEmail() async {
    if (_scanResult == null) {
      _showMessage('Analyze an image first.');
      return;
    }

    final recipients = _emailController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join(',');

    final uri = Uri(
      scheme: 'mailto',
      path: recipients,
      queryParameters: {
        'subject': 'TBAI Africa research prototype result — not for clinical decisions',
        'body': _buildAlertMessage(),
      },
    );

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _showMessage('Unable to open the default email application.');
    }
  }

  Future<void> _sendSms() async {
    if (_scanResult == null) {
      _showMessage('Analyze an image first.');
      return;
    }

    final phones = _phoneController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join(',');

    final uri = Uri(
      scheme: 'sms',
      path: phones,
      queryParameters: {
        'body': _buildAlertMessage(),
      },
    );

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _showMessage('SMS is not available on this device.');
    }
  }

  Uint8List? _gradcamBytes(String? dataUri) {
    if (dataUri == null || dataUri.isEmpty) return null;

    try {
      final index = dataUri.indexOf(',');
      final b64 = index >= 0 ? dataUri.substring(index + 1) : dataUri;
      return base64Decode(b64);
    } catch (e) {
      debugPrint('Failed to decode activation heatmap image: $e');
      return null;
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradcamBytes = _gradcamBytes(_scanResult?.gradcamUri);
    final wide = MediaQuery.of(context).size.width >= 980;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TBAI Africa'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1160),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _HeroCard(),
                  const SizedBox(height: 16),
                  wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  _buildInputCard(),
                                  const SizedBox(height: 16),
                                  _buildContactsCard(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildResultCard(gradcamBytes),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _buildInputCard(),
                            const SizedBox(height: 16),
                            _buildContactsCard(),
                            const SizedBox(height: 16),
                            _buildResultCard(gradcamBytes),
                          ],
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputCard() {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Chest X-Ray Input',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ActionButton(
                  label: 'Upload X-Ray Image',
                  icon: Icons.upload_file,
                  onPressed: _pickImage,
                ),
                ActionButton(
                  label: 'Take Live Image Photo',
                  icon: Icons.camera_alt,
                  onPressed: _takePhoto,
                ),
                ActionButton(
                  label: 'Live Scan',
                  icon: Icons.camera,
                  onPressed: _loading ? null : _liveScan,
                ),
                ActionButton(
                  label: 'Analyze',
                  icon: Icons.analytics,
                  onPressed: _loading ? null : _analyze,
                  primary: true,
                ),
                ActionButton(
                  label: 'Results',
                  icon: Icons.fact_check,
                  onPressed: _showResultsPanel,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              height: 300,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.black12),
              ),
              alignment: Alignment.center,
              child: _selectedImageBytes == null
                  ? const Text('No X-ray image selected yet.')
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.memory(
                        _selectedImageBytes!,
                        fit: BoxFit.contain,
                      ),
                    ),
            ),
            if (_loading) ...[
              const SizedBox(height: 14),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContactsCard() {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Phone and Email Options',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone number(s)',
                hintText: '+15550001111, +15550002222',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email address(es)',
                hintText: 'person1@example.com, person2@example.com',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ActionButton(
                  label: 'Send SMS',
                  icon: Icons.sms_outlined,
                  onPressed: _sendSms,
                ),
                ActionButton(
                  label: 'Send Email',
                  icon: Icons.email_outlined,
                  onPressed: _sendEmail,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(Uint8List? gradcamBytes) {
    final actionText = _callToActionForResult(_scanResult);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Analysis and Results',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (!_showResults || _scanResult == null)
              const Text(
                'Run Analyze and then tap Results to view the prediction and activation heatmap.',
              )
            else ...[
              ResultChip(label: 'Prediction', value: _scanResult!.label),
              const SizedBox(height: 10),
              ResultChip(
                label: 'TB model score',
                value:
                    '${(_scanResult!.probability * 100).toStringAsFixed(2)}%',
              ),
              const SizedBox(height: 10),
              ResultChip(label: 'Model category', value: _scanResult!.riskLevel),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(_scanResult!.message),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Call to Action: $actionText',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Activation heatmap (not Grad-CAM)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Container(
                height: 300,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.black12),
                ),
                alignment: Alignment.center,
                child: gradcamBytes == null
                    ? const Text('No activation heatmap image available.')
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.memory(
                          gradcamBytes,
                          fit: BoxFit.contain,
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F4F6B), Color(0xFF0F766E)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TBAI Africa',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Research prototype for offline chest X-ray classification and feature activation visualization. Not clinically validated for patient care; do not use to diagnose or rule out tuberculosis.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.white70,
                ),
          ),
        ],
      ),
    );
  }
}