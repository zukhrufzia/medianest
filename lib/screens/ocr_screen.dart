import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:medianest/config/app-config.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../state/app_state.dart';
import '../theme/terra_theme.dart';
import 'dart:async';
import 'shell.dart';
import 'dart:io';

class OCRScreen extends StatefulWidget {
  const OCRScreen({super.key});

  @override
  State<OCRScreen> createState() => _OCRScreenState();
}

class _OCRScreenState extends State<OCRScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _scanController;
  late Animation<double> _scanAnimation;
  final Dio _dio = Dio();
  final ImagePicker _imagePicker = ImagePicker();
  String? _selectedImagePath;
  bool _isScanning = false;
  String _extractedText = '';
  double _confidence = 0.0;
  bool _enableTranslation = false;
  String _targetLanguage = 'English';
  bool _enableReconstruction = false;
  String? _translatedText;
  String? _reconstructedText;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _scanAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_scanController);
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
      );
      if (image != null) {
        setState(() {
          _selectedImagePath = image.path;
          _extractedText = ''; // Reset past text on new pick
          _confidence = 0.0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Image selected! Press Scan Now.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error picking image: $e")));
    }
  }

  Future<void> _triggerScan(AppState appState) async {
    if (_selectedImagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an image first")),
      );
      return;
    }

    setState(() {
      _isScanning = true;
      _extractedText = 'Scanning...';
      _confidence = 0.0;
      _translatedText = null;
      _reconstructedText = null;
    });

    _scanController.duration = const Duration(milliseconds: 600);
    _scanController.repeat(reverse: true);

    try {
      // 1. Direct device se file uthayein
      File file = File(_selectedImagePath!);
      if (!await file.exists()) {
        dynamicErrorFallback("Selected file does not exist on device.");
        return;
      }

      String fileName = _selectedImagePath!.split('/').last;

      // 2. Server ke mutabiq FormData banayein (Key ka naam 'file' hona chahiye)
      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(
          _selectedImagePath!,
          filename: fileName,
        ),
        "translate": _enableTranslation,
        "targetLanguage": _targetLanguage,
        "reconstruct": _enableReconstruction,
      });

      // 3. Request bhejein
      final response = await _dio.post(
        '${AppConfig.baseUrl}/api/ocr/scan',
        data: formData,
        options: Options(
          headers: {
            "ngrok-skip-browser-warning": "true", // Ngrok bypass key
          },
        ),
      );

      print("--- BACKEND DEBUG START ---");
      print("Status Code: ${response.statusCode}");
      print("Raw Response Body: ${response.data}");
      print("--- BACKEND DEBUG END ---");

      // 4. Response handle karna 
      if (response.statusCode == 200 && response.data != null) {
        var data = response.data;
        String parsedText = '';
        double parsedConfidence = 0.0;
        String? parsedTranslatedText;
        String? parsedReconstructedText;

        if (data is Map) {
          parsedText =
              data['text'] ??
              data['extracted_text'] ??
              data['result'] ??
              (data['success'] == false ? 'Failed to extract text.' : '');

          parsedConfidence = (data['confidence'] ?? 0.0).toDouble();
          parsedTranslatedText = data['translatedText'];
          parsedReconstructedText = data['reconstructedText'];
        } else if (data is String) {
          parsedText = data;
        }

        if (parsedText.isNotEmpty && parsedText != 'Failed to extract text.') {
          setState(() {
            _extractedText = _cleanOCRText(parsedText);
            _confidence = parsedConfidence;
            _translatedText = parsedTranslatedText;
            _reconstructedText = parsedReconstructedText;
            _isScanning = false;
          });

          appState.triggerOCRScan();

          if (mounted) {
            _scanController.duration = const Duration(seconds: 3);
            _scanController.repeat(reverse: true);
            
            // Show success message
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text("Document text extracted successfully!"),
                backgroundColor: TerraTheme.primaryGreen,
              ),
            );

            // Show AI error if any
            if (data['aiError'] != null) {
              Future.delayed(const Duration(seconds: 2), () {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(data['aiError']),
                      backgroundColor: TerraTheme.accentAmber,
                      duration: const Duration(seconds: 5),
                    ),
                  );
                }
              });
            }
          }
        } else {
          dynamicErrorFallback(
            "Server processing failed or returned empty data.",
          );
        }
      } else {
        dynamicErrorFallback(
          "Server returned status code: ${response.statusCode}",
        );
      }
    } catch (e) {
      dynamicErrorFallback(e.toString());
    }
  }

  String _cleanOCRText(String text) {
    // Remove invisible unicode characters
    text = text.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF\u00A0]'), '');
    
    // Remove common OCR garbage symbols
    text = text.replaceAll(
        RegExp(r'[®©™✓✔◆◇■□●○◉•▪▫★☆¤§¶¢£¥€±÷×≈≠∞∆∑π°²³¹]'), '');
    
    // Remove broken OCR punctuation and special characters
    text = text.replaceAll(RegExp(r'[<>`~^|\\[\]{}©®™]'), '');
    
    // Remove repeated underscores
    text = text.replaceAll(RegExp(r'_{2,}'), '');
    
    // Remove repeated dashes (keep single dash)
    text = text.replaceAll(RegExp(r'-{2,}'), '-');
    
    // Remove repeated punctuation marks
    text = text.replaceAll(RegExp(r'([.,:;!?]){2,}'), r'$1');
    
    // Remove all strange symbols except letters, numbers, spaces and common punctuation
    text = text.replaceAll(
        RegExp(r'[^a-zA-Z0-9\s.,!?():/%@\-]'),
        '');

    // Fix common OCR spacing issues
    text = text.replaceAll(RegExp(r'\s{2,}'), ' ');
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    
    // Fix words stuck together (basic heuristic)
    text = text.replaceAll(RegExp(r'([a-z])([A-Z])'), r'$1 $2');
    
    // Fix common OCR letter substitutions (more conservative)
    // Only replace when context suggests it's an error
    text = text.replaceAll(RegExp(r'(?<![a-zA-Z])5(?![a-zA-Z])'), 'S');
    text = text.replaceAll(RegExp(r'(?<![a-zA-Z])0(?![a-zA-Z0-9])'), 'O');
    text = text.replaceAll(RegExp(r'(?<![a-zA-Z0-9])1(?![a-zA-Z0-9])'), 'I');
    
    return text.trim();
  }

  void dynamicErrorFallback(String errorLog) {
    setState(() {
      _isScanning = false;
      _extractedText = 'Error: Failed to extract text. Please try again.';
    });
    _scanController.duration = const Duration(seconds: 3);
    _scanController.repeat(reverse: true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('ocr_error_snack'),
          content: Text('OCR Error: $errorLog'),
          backgroundColor: TerraTheme.errorRed,
        ),
      );
    }
  }

  void _showOCRSettingsDialog() {
    try {
      showDialog(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('OCR Settings'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    title: const Text('Enable Auto Translation'),
                    subtitle: const Text('Translate extracted text using AI'),
                    value: _enableTranslation,
                    onChanged: (value) {
                      setState(() {
                        _enableTranslation = value;
                      });
                      setDialogState(() {
                        _enableTranslation = value;
                      });
                    },
                  ),
                  if (_enableTranslation) ...[
                    const SizedBox(height: 8),
                    const Text('Target Language:'),
                    const SizedBox(height: 4),
                    DropdownButton<String>(
                      value: _targetLanguage,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'English', child: Text('English')),
                        DropdownMenuItem(value: 'Urdu', child: Text('Urdu')),
                        DropdownMenuItem(value: 'Spanish', child: Text('Spanish')),
                        DropdownMenuItem(value: 'French', child: Text('French')),
                        DropdownMenuItem(value: 'German', child: Text('German')),
                        DropdownMenuItem(value: 'Chinese', child: Text('Chinese')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _targetLanguage = value;
                          });
                          setDialogState(() {
                            _targetLanguage = value;
                          });
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Enable Text Reconstruction'),
                    subtitle: const Text('Clean and format OCR text using AI'),
                    value: _enableReconstruction,
                    onChanged: (value) {
                      setState(() {
                        _enableReconstruction = value;
                      });
                      setDialogState(() {
                        _enableReconstruction = value;
                      });
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      print('Error showing settings dialog: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isScanning = _isScanning;
    final isExtracted =
        _extractedText.isNotEmpty &&
        _extractedText != 'Scanning...' &&
        !_extractedText.startsWith('Error:');
    final ocrText = _extractedText.isNotEmpty
        ? _extractedText
        : (appState.ocrResultText.isNotEmpty
              ? appState.ocrResultText
              : "No text detected yet.");

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "OCR Scanner",
          style: GoogleFonts.literata(
            fontWeight: FontWeight.bold,
            color: TerraTheme.primaryGreen,
            fontSize: 22,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Neural OCR Scanner",
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 4),
            Text(
              "Extract text with organic precision. Our neural engine understands context and formatting naturally.",
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: TerraTheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),

            // 1. Viewfinder Container
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _selectedImagePath != null
                          ? Image.file(
                              File(_selectedImagePath!),
                              fit: BoxFit.cover,
                            )
                          : Container(
                              color: Colors.grey.shade200,
                              child: const Icon(
                                Icons.image,
                                size: 50,
                                color: Colors.grey,
                              ),
                            ),
                    ),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.black.withOpacity(0.3),
                            width: 24,
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(28.0),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: TerraTheme.primaryGreen,
                                      width: 4,
                                    ),
                                    left: BorderSide(
                                      color: TerraTheme.primaryGreen,
                                      width: 4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: TerraTheme.primaryGreen,
                                      width: 4,
                                    ),
                                    right: BorderSide(
                                      color: TerraTheme.primaryGreen,
                                      width: 4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: TerraTheme.primaryGreen,
                                      width: 4,
                                    ),
                                    left: BorderSide(
                                      color: TerraTheme.primaryGreen,
                                      width: 4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: TerraTheme.primaryGreen,
                                      width: 4,
                                    ),
                                    right: BorderSide(
                                      color: TerraTheme.primaryGreen,
                                      width: 4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            AnimatedBuilder(
                              animation: _scanAnimation,
                              builder: (context, child) {
                                return Positioned(
                                  top:
                                      _scanAnimation.value *
                                      (MediaQuery.of(context).size.width >= 720
                                          ? 300.0
                                          : 140.0),
                                  left: 0,
                                  right: 0,
                                  child: child!,
                                );
                              },
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  color: TerraTheme.primaryGreen,
                                  boxShadow: [
                                    BoxShadow(
                                      color: TerraTheme.primaryGreen
                                          .withOpacity(0.8),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: TerraTheme.primaryGreen,
                                    shape: BoxShape.circle,
                                  ),
                                )
                                .animate(
                                  onPlay: (controller) =>
                                      controller.repeat(reverse: true),
                                )
                                .scale(
                                  duration: 1000.ms,
                                  begin: const Offset(0.7, 0.7),
                                  end: const Offset(1.3, 1.3),
                                ),
                            const SizedBox(width: 6),
                            Text(
                              "NEURAL LINK ACTIVE",
                              style: GoogleFonts.nunitoSans(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Controls
            LayoutBuilder(
              builder: (context, constraints) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(
                          Icons.photo_library_outlined,
                          size: 16,
                        ),
                        label: const Text(
                          "Gallery",
                          style: TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 5,
                      child: ElevatedButton.icon(
                        onPressed: isScanning
                            ? null
                            : () => _triggerScan(appState),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: isScanning
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.document_scanner, size: 16),
                        label: Text(
                          isScanning ? "Processing..." : "Scan Now",
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.settings, size: 18),
                      onPressed: () => _showOCRSettingsDialog(),
                      style: IconButton.styleFrom(
                        backgroundColor: TerraTheme.surfaceVariantCream,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(12),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),

            // 2. Extracted Content Panel
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(
                      color: TerraTheme.surfaceVariantCream,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.article,
                          color: TerraTheme.primaryGreen,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Extracted Content",
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.literata(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: TerraTheme.onSurfaceDark,
                            ),
                          ),
                        ),
                        if (isExtracted && _confidence > 0) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: TerraTheme.accentAmber.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 160),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isExtracted
                                ? Colors.white
                                : TerraTheme.surfaceVariantCream.withOpacity(
                                    0.3,
                                  ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: TerraTheme.outlineVariant,
                            ),
                          ),
                          child: SelectableText(
                            ocrText,
                            style: GoogleFonts.nunitoSans(
                              fontSize: 14,
                              height: 1.5,
                              fontStyle: isExtracted
                                  ? FontStyle.normal
                                  : FontStyle.italic,
                              color: isExtracted
                                  ? TerraTheme.onSurfaceDark
                                  : TerraTheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Translated Text Section
                        if (_translatedText != null && _translatedText!.isNotEmpty) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: TerraTheme.primaryGreen.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: TerraTheme.primaryGreen.withOpacity(0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.translate, size: 16, color: TerraTheme.primaryGreen),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Translated Text ($_targetLanguage)',
                                      style: GoogleFonts.nunitoSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: TerraTheme.primaryGreen,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SelectableText(
                                  _translatedText!,
                                  style: GoogleFonts.nunitoSans(
                                    fontSize: 14,
                                    height: 1.5,
                                    color: TerraTheme.onSurfaceDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Reconstructed Text Section
                        if (_reconstructedText != null && _reconstructedText!.isNotEmpty) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: TerraTheme.accentAmber.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: TerraTheme.accentAmber.withOpacity(0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.auto_fix_high, size: 16, color: TerraTheme.accentAmber),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Reconstructed Text',
                                      style: GoogleFonts.nunitoSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: TerraTheme.accentAmber,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SelectableText(
                                  _reconstructedText!,
                                  style: GoogleFonts.nunitoSans(
                                    fontSize: 14,
                                    height: 1.5,
                                    color: TerraTheme.onSurfaceDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Bottom Actions Row fixing the main overflow
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: _extractedText),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        "Text copied successfully!",
                                      ),
                                    ),
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.copy, size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      "Copy",
                                      style: TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: !isExtracted
                                    ? null
                                    : () {
                                        appState.addVaultFile(
                                          VaultFile(
                                            id: "vault_${DateTime.now().millisecondsSinceEpoch}",
                                            name: "Scanned_OCR_Document.pdf",
                                            size: "124 KB",
                                            date: "Today",
                                            type: "pdf",
                                          ),
                                        );
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              "OCR document exported to PDF File Manager!",
                                            ),
                                          ),
                                        );
                                      },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text("PDF", style: TextStyle(fontSize: 11)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: !isExtracted
                                    ? null
                                    : () {
                                        appState.sendUserMessage(
                                          "Rewrite this extracted scanned text to make it professional:\n$ocrText",
                                        );
                                        final shellState = context
                                            .findAncestorStateOfType<
                                              MainShellState
                                            >();
                                        if (shellState != null) {
                                          shellState.navigateToScreen(6);
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: TerraTheme.primaryGreen
                                      .withOpacity(0.15),
                                  foregroundColor: TerraTheme.primaryGreen,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  elevation: 0,
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.auto_fix_high, size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      "AI Fix",
                                      style: TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Bento Features Layout
            if (_translatedText != null) ...[
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Translated Text",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        _translatedText!,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_reconstructedText != null) ...[
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Reconstructed Text",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        _reconstructedText!,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            Row(
              children: [
             Expanded(
  child: GestureDetector(
    onTap: () async {
      if (_selectedImagePath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Please scan an image first"),
          ),
        );
        return;
      }

      setState(() {
        _enableTranslation = true;
        _enableReconstruction = false;
      });

      await _triggerScan(appState);
    },
    child: _buildOCRFeatureCard(
      Icons.translate,
      "Auto Translation",
      "Translate extracted text into any language using Gemini AI.",
    ),
  ),
),
                const SizedBox(width: 12),
                Expanded(
  child: GestureDetector(
    onTap: () async {
      if (_selectedImagePath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Please scan an image first"),
          ),
        );
        return;
      }

      setState(() {
        _enableTranslation = false;
        _enableReconstruction = true;
      });

      await _triggerScan(appState);
    },
    child: _buildOCRFeatureCard(
      Icons.auto_fix_high,
      "Reconstruction",
      "Fix OCR mistakes, grammar and formatting using Gemini AI.",
    ),
  ),
),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOCRFeatureCard(IconData icon, String title, String subtitle) {
    return Card(
      elevation: 0,
      color: TerraTheme.secondaryContainer.withOpacity(0.2),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: Colors.white,
              radius: 16,
              child: Icon(icon, color: TerraTheme.primaryGreen, size: 16),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.literata(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: TerraTheme.onSurfaceDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunitoSans(
                fontSize: 11,
                color: TerraTheme.onSurfaceVariant,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
