import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../state/app_state.dart';
import '../theme/terra_theme.dart';

class PDFScreen extends StatefulWidget {
  const PDFScreen({super.key});

  @override
  State<PDFScreen> createState() => _PDFScreenState();
}

class _PDFScreenState extends State<PDFScreen> {
  final TextEditingController _fileNameController = TextEditingController(text: "MediaNest_Export_2026");
  String? _selectedFileId;

  @override
  void dispose() {
    _fileNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final pdfFiles = appState.selectedPDFFiles;
    final isConverting = appState.pdfConverting;
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "PDF Intelligence",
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
            // Screen Header
            Text(
              "PDF intelligence",
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 4),
            Text(
              "Convert, merge, and organize your documents with high-precision AI processing.",
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: TerraTheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),

            // Two-column layout if desktop, else stack
            LayoutBuilder(
              builder: (context, constraints) {
                final content = [
                  // Left Side: File Upload and File List
                  Expanded(
                    flex: isDesktop ? 7 : 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Dashed Upload Zone
                        _buildUploadZone(context, appState),
                        const SizedBox(height: 28),

                        // Selected Files list title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "SELECTED FILES (${pdfFiles.length})",
                              style: GoogleFonts.nunitoSans(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                                color: TerraTheme.onSurfaceVariant.withOpacity(0.8),
                              ),
                            ),
                            if (pdfFiles.isNotEmpty)
                              TextButton(
                                onPressed: () {
                                  appState.clearPDFFiles();
                                },
                                child: const Text("Clear all", style: TextStyle(fontSize: 12)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // File List cards
                        if (pdfFiles.isEmpty)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 48.0, horizontal: 20.0),
                              child: Center(
                                child: Text(
                                  "No files added yet. Click browse or drop files to begin conversion.",
                                  style: GoogleFonts.nunitoSans(color: TerraTheme.onSurfaceVariant),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: pdfFiles.length,
                            itemBuilder: (context, index) {
                              final file = pdfFiles[index];
                              final isSelected = _selectedFileId == file.id;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: _buildPDFFileTile(context, appState, file, isSelected),
                              );
                            },
                          ),
                      ],
                    ),
                  ),

                  if (isDesktop) const SizedBox(width: 28),

                  // Right Side: Settings Panel & Action details
                  Expanded(
                    flex: isDesktop ? 5 : 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isDesktop) const SizedBox(height: 28),
                        
                        // Settings Card
                        _buildSettingsCard(context, appState, isConverting),
                        const SizedBox(height: 20),

                        // Utility Bento Box
                        Row(
                          children: [
                            Expanded(
                              child: _buildUtilityBento(
                                Icons.lock_outline,
                                "Protect PDF",
                                "Add password",
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildUtilityBento(
                                Icons.compress_outlined,
                                "Compress",
                                "Reduce size",
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Atmospheric Banner
                        _buildAtmosphericBanner(context),
                      ],
                    ),
                  ),
                ];

                return isDesktop
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: content,
                      )
                    : Column(
                        children: content,
                      );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadZone(BuildContext context, AppState appState) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: TerraTheme.surfaceVariantCream.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: TerraTheme.primaryGreen.withOpacity(0.3),
          style: BorderStyle.none,
        ),
      ),
      child: Card(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: TerraTheme.primaryGreen.withOpacity(0.3), width: 2, style: BorderStyle.values[1]),
        ),
        child: InkWell(
          onTap: () => _pickFiles(appState),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 36.0, horizontal: 20.0),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: TerraTheme.primaryGreen.withOpacity(0.1),
                  child: const Icon(Icons.upload_file, color: TerraTheme.primaryGreen, size: 28),
                ),
                const SizedBox(height: 16),
                Text(
                  "Drop files here",
                  style: GoogleFonts.literata(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: TerraTheme.onSurfaceDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Support for JPG, PNG, DOCX, and TXT up to 50MB",
                  style: GoogleFonts.nunitoSans(
                    fontSize: 13,
                    color: TerraTheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                onPressed: () => _pickFiles(appState),
                  child: const Text("Browse Files"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickFiles(AppState appState) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'doc', 'docx', 'txt'],
        allowMultiple: true,
      );

      if (result != null && result.files.isNotEmpty) {
        for (var file in result.files) {
          final fileSize = (file.size / (1024 * 1024)).toStringAsFixed(2) + ' MB';
          final isImage = file.extension?.toLowerCase() == 'jpg' || 
                         file.extension?.toLowerCase() == 'jpeg' || 
                         file.extension?.toLowerCase() == 'png';
          
          appState.addPDFFile(
            PDFFile(
              id: "pdf_f${DateTime.now().millisecondsSinceEpoch}",
              name: file.name,
              size: fileSize,
              isImage: isImage,
              path: file.path,
            ),
          );
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${result.files.length} file(s) added successfully!"),
            backgroundColor: TerraTheme.primaryGreen,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error picking files: $e"),
          backgroundColor: TerraTheme.errorRed,
        ),
      );
    }
  }

  Widget _buildPDFFileTile(BuildContext context, AppState appState, PDFFile file, bool isSelected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected ? TerraTheme.primaryGreen.withOpacity(0.04) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? TerraTheme.primaryGreen : TerraTheme.outlineVariant,
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedFileId = isSelected ? null : file.id;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: file.isImage
                      ? TerraTheme.accentAmber.withOpacity(0.1)
                      : TerraTheme.primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  file.isImage ? Icons.image : Icons.description,
                  color: file.isImage ? TerraTheme.accentAmber : TerraTheme.primaryGreen,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      style: GoogleFonts.nunitoSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: TerraTheme.onSurfaceDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${file.isImage ? 'Image' : 'Document'} • ${file.size}",
                      style: GoogleFonts.nunitoSans(
                        fontSize: 11,
                        color: TerraTheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.drag_indicator, color: TerraTheme.outline, size: 20),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: TerraTheme.errorRed, size: 20),
                    onPressed: () {
                      appState.removePDFFile(file.id);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCard(BuildContext context, AppState appState, bool isConverting) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "CONVERSION SETTINGS",
              style: GoogleFonts.nunitoSans(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                letterSpacing: 1.0,
                color: TerraTheme.onSurfaceVariant.withOpacity(0.8),
              ),
            ),
            const SizedBox(height: 20),
            
            // Filename input
            Text(
              "Output Filename",
              style: GoogleFonts.nunitoSans(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: TerraTheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _fileNameController,
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                suffixText: ".pdf",
                suffixStyle: TextStyle(fontWeight: FontWeight.bold, color: TerraTheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 20),

            // Merge Switch
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TerraTheme.surfaceVariantCream.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: TerraTheme.outlineVariant.withOpacity(0.6)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: TerraTheme.primaryGreen.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.layers, color: TerraTheme.primaryGreen, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Merge into one PDF",
                          style: GoogleFonts.nunitoSans(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: TerraTheme.onSurfaceDark,
                          ),
                        ),
                        Text(
                          "Combine all files in order",
                          style: GoogleFonts.nunitoSans(
                            fontSize: 10,
                            color: TerraTheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: appState.pdfMergeEnabled,
                    onChanged: (val) {
                      appState.setPDFMerge(val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // OCR Switch
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TerraTheme.surfaceVariantCream.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: TerraTheme.outlineVariant.withOpacity(0.6)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: TerraTheme.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_fix_high, color: TerraTheme.accentAmber, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "AI OCR Scanning",
                          style: GoogleFonts.nunitoSans(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: TerraTheme.onSurfaceDark,
                          ),
                        ),
                        Text(
                          "Make images searchable",
                          style: GoogleFonts.nunitoSans(
                            fontSize: 10,
                            color: TerraTheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: appState.pdfOcrEnabled,
                    onChanged: (val) {
                      appState.setPDFOcr(val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Convert Button with progress indicator
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isConverting || appState.selectedPDFFiles.isEmpty
                    ? null
                    : () {
                        appState.runPDFConversion(
                          _fileNameController.text.trim(),
                          () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("PDF '${_fileNameController.text.trim()}.pdf' created and saved to File Manager!"),
                                backgroundColor: TerraTheme.primaryGreen,
                              ),
                            );
                          },
                        );
                      },
                icon: isConverting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.cached, size: 20),
                label: Text(
                  isConverting ? "Converting..." : "Convert to PDF",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUtilityBento(IconData icon, String title, String subtitle) {
    return Card(
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 18.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: TerraTheme.primaryGreen, size: 20),
              const SizedBox(height: 12),
              Text(
                title,
                style: GoogleFonts.literata(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: TerraTheme.onSurfaceDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: GoogleFonts.nunitoSans(
                  fontSize: 11,
                  color: TerraTheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAtmosphericBanner(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 150,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.network(
                "https://lh3.googleusercontent.com/aida-public/AB6AXuByC68PPRJ67V671KckR31wq0-zxmQT5B_Ih5c2HskB3mnIXO1YDfSqLZjkiCvlcPCW7WHGOu_eT2hjP1yfS23IXHo8-TmmlO9D7ConU1OmY9zmSkFSrWO0BqZsBGP3XqYPGB2Dsj120KxLEKgl1BOcjitXLvdF33AQFz8SGbeSBPezBtHalA6Fy8HUXj3HLTm5FldnQ4zniY16Ytwr05Ssg2Ak1AnvasNe79Cjg4j9eD7ykBScD_at4yk3cJvpacw1U4j9CI6kP1TL",
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black54,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: TerraTheme.primaryGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "NEURAL ENGINE ACTIVE",
                        style: GoogleFonts.nunitoSans(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Real-time optimization enabled for multi-file processing.",
                    style: GoogleFonts.nunitoSans(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
