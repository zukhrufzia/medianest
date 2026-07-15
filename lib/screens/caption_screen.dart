import 'package:flutter/material.dart';
import 'package:medianest/config/app-config.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:dio/dio.dart';
import '../state/app_state.dart';
import '../theme/terra_theme.dart';

class CaptionScreen extends StatefulWidget {
  const CaptionScreen({super.key});

  @override
  State<CaptionScreen> createState() => _CaptionScreenState();
}

class _CaptionScreenState extends State<CaptionScreen> {
  final TextEditingController _keywordsController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final Dio _dio = Dio();
  bool _includeHashtags = true;
  String _uploadedFileName = "preview_nature_vibe.jpg";
  List<String> _generatedCaptions = [];
  List<String> _hashtags = [];
  bool _isGenerating = false;

  @override
  void dispose() {
    _keywordsController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _triggerGeneration(AppState appState) async {
    setState(() {
      _isGenerating = true;
      _generatedCaptions = [];
      _hashtags = [];
    });

    try {
      final response = await _dio.post(
       '${AppConfig.baseUrl}/api/captions/generate',
        data: {
          'tone': appState.captionTone.toLowerCase(),
          'keywords': _keywordsController.text,
          'includeHashtags': _includeHashtags,
        },
      );

      if (response.data['success']) {
        setState(() {
          _generatedCaptions = List<String>.from(response.data['captions']);
          _hashtags = List<String>.from(response.data['hashtags']);
          _isGenerating = false;
          appState.generateCaptions(() {});
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("AI Caption presets generated successfully!"),
              backgroundColor: TerraTheme.primaryGreen,
            ),
          );
          _scrollController.animateTo(
            550.0,
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeInOutQuad,
          );
        }
      }
    } catch (e) {
      setState(() => _isGenerating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating captions: $e'),
            backgroundColor: TerraTheme.errorRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final selectedTone = appState.captionTone;
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Caption Generator",
          style: GoogleFonts.literata(
            fontWeight: FontWeight.bold,
            color: TerraTheme.primaryGreen,
            fontSize: 22,
          ),
        ),
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Intro
            Text(
              "AI Caption Generator",
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 4),
            Text(
              "Turn your visuals into engagement magnets. Upload a photo or video and let MediaNest craft the perfect hook.",
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: TerraTheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),

            // Responsive Layout Columns
            LayoutBuilder(
              builder: (context, constraints) {
                final content = [
                  // Left Side: Upload zone and media preview mockup
                  Expanded(
                    flex: isDesktop ? 7 : 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Dashed Upload Zone
                        _buildDropZone(context),
                        const SizedBox(height: 20),

                        // Image Preview Card showing pine forest
                        _buildVisualPreview(),
                      ],
                    ),
                  ),

                  if (isDesktop) const SizedBox(width: 24),

                  // Right Side: Settings & Generation Presets
                  Expanded(
                    flex: isDesktop ? 5 : 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isDesktop) const SizedBox(height: 24),

                        // Tone presets grid
                        _buildToneCard(appState, selectedTone),
                        const SizedBox(height: 20),

                        // Keywords Bento Details
                        _buildDetailsCard(context),
                        const SizedBox(height: 24),

                        // Generate Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: _isGenerating
                                ? null
                                : () => _triggerGeneration(appState),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _generatedCaptions.isNotEmpty ? TerraTheme.accentAmber : TerraTheme.primaryGreen,
                            ),
                            icon: _isGenerating
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : Icon(_generatedCaptions.isNotEmpty ? Icons.check : Icons.bolt, size: 20),
                            label: Text(
                              _isGenerating
                                  ? "Thinking..."
                                  : (_generatedCaptions.isNotEmpty ? "Ready!" : "Generate Magic"),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                          ),
                        ),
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

            // Outputs results (grows or scrolls into view when ready)
            if (_generatedCaptions.isNotEmpty) ...[
              const SizedBox(height: 48),
              const Divider(color: TerraTheme.outlineVariant),
              const SizedBox(height: 24),
              _buildCaptionResults(context),
            ],
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildDropZone(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TerraTheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: InkWell(
          onTap: () {
            setState(() {
              _uploadedFileName = "user_visual_selected.png";
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Mock file '$_uploadedFileName' added!")),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: TerraTheme.backgroundCream,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: TerraTheme.primaryGreen.withOpacity(0.2),
                style: BorderStyle.none, // Make it look premium
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: TerraTheme.secondaryContainer,
                  child: const Icon(Icons.cloud_upload_outlined, color: TerraTheme.primaryGreen),
                ),
                const SizedBox(height: 12),
                Text(
                  "Drop your media here",
                  style: GoogleFonts.literata(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: TerraTheme.onSurfaceDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "MP4, MOV, JPG, or PNG (Max 50MB)",
                  style: GoogleFonts.nunitoSans(fontSize: 12, color: TerraTheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    textStyle: const TextStyle(fontSize: 13),
                  ),
                  child: const Text("Select File"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVisualPreview() {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                color: TerraTheme.backgroundCream,
                child: const Icon(
                  Icons.image_outlined,
                  size: 64,
                  color: TerraTheme.onSurfaceVariant,
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.5),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 16,
              child: Row(
                children: [
                  const Icon(Icons.image, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _uploadedFileName,
                    style: GoogleFonts.nunitoSans(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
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

  Widget _buildToneCard(AppState appState, String selectedTone) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.style_outlined, color: TerraTheme.accentAmber),
                const SizedBox(width: 8),
                Text(
                  "Choose a Tone",
                  style: GoogleFonts.literata(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: TerraTheme.onSurfaceDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.35,
              children: [
                _buildToneButton(appState, "Viral", Icons.auto_awesome, "Hooks designed to stop the scroll."),
                _buildToneButton(appState, "Professional", Icons.work, "Polished and authoritative voice."),
                _buildToneButton(appState, "Funny", Icons.mood, "Witty, relatable, and human."),
                _buildToneButton(appState, "Creative", Icons.palette, "Poetic and storytelling focused."),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToneButton(AppState appState, String tone, IconData icon, String desc) {
    final isSelected = appState.captionTone == tone;
    return InkWell(
      onTap: () => appState.setCaptionTone(tone),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? TerraTheme.primaryGreen.withOpacity(0.04) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? TerraTheme.primaryGreen : TerraTheme.outlineVariant,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? TerraTheme.primaryGreen : TerraTheme.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(height: 6),
            Text(
              tone,
              style: GoogleFonts.nunitoSans(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected ? TerraTheme.primaryGreen : TerraTheme.onSurfaceDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              desc,
              style: GoogleFonts.nunitoSans(
                fontSize: 9,
                color: TerraTheme.onSurfaceVariant.withOpacity(0.8),
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsCard(BuildContext context) {
    return Card(
      color: TerraTheme.secondaryContainer.withOpacity(0.2),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.label_outline, color: TerraTheme.accentAmber),
                const SizedBox(width: 8),
                Text(
                  "Key Details",
                  style: GoogleFonts.literata(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: TerraTheme.onSurfaceDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              "OPTIONAL KEYWORDS",
              style: GoogleFonts.nunitoSans(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: TerraTheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _keywordsController,
              decoration: const InputDecoration(
                hintText: "e.g. travel, minimal, slow living",
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Checkbox(
                  value: _includeHashtags,
                  activeColor: TerraTheme.primaryGreen,
                  onChanged: (val) {
                    setState(() {
                      _includeHashtags = val ?? true;
                    });
                  },
                ),
                Text(
                  "Include 5-10 viral hashtags",
                  style: GoogleFonts.nunitoSans(fontSize: 13, color: TerraTheme.onSurfaceDark),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaptionResults(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Generated for you",
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 22),
            ),
            TextButton.icon(
              onPressed: () {
                final appState = Provider.of<AppState>(context, listen: false);
                _triggerGeneration(appState);
              },
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text("Regenerate"),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 650;
            final content = _generatedCaptions.asMap().entries.map((entry) {
              final index = entry.key;
              final caption = entry.value;
              final title = index == 0 ? "OPTION 1: THE STORYTELLER" : 
                           index == 1 ? "OPTION 2: SHORT & PUNCHY" :
                           "OPTION ${index + 1}: ALTERNATIVE";
              final titleBg = index == 0 ? TerraTheme.secondaryContainer :
                             index == 1 ? TerraTheme.primaryGreen.withOpacity(0.1) :
                             TerraTheme.accentAmber.withOpacity(0.1);
              final titleColor = index == 0 ? TerraTheme.accentAmber :
                                 index == 1 ? TerraTheme.primaryGreen :
                                 TerraTheme.primaryGreen;
              
              return Expanded(
                flex: isWide ? 1 : 0,
                child: Padding(
                  padding: EdgeInsets.only(bottom: isWide ? 0 : 16, right: isWide ? 16 : 0),
                  child: _buildResultCard(
                    title: title,
                    titleBg: titleBg,
                    titleColor: titleColor,
                    caption: caption,
                    hashtags: _hashtags,
                  ),
                ),
              );
            }).toList();
            
            return isWide
                ? Row(children: content)
                : Column(children: content);
          },
        ),
      ],
    );
  }

  Widget _buildResultCard({
    required String title,
    required Color titleBg,
    required Color titleColor,
    required String caption,
    required List<String> hashtags,
    bool isBold = false,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: titleBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    title,
                    style: GoogleFonts.nunitoSans(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: titleColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18, color: TerraTheme.onSurfaceVariant),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Caption copied!")),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.share, size: 18, color: TerraTheme.onSurfaceVariant),
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              "\"$caption\"",
              style: GoogleFonts.nunitoSans(
                fontSize: 15,
                height: 1.6,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                fontStyle: isBold ? FontStyle.normal : FontStyle.italic,
                color: TerraTheme.onSurfaceDark,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: hashtags
                  .map((tag) => Text(
                        tag,
                        style: GoogleFonts.nunitoSans(
                          fontWeight: FontWeight.bold,
                          color: TerraTheme.primaryGreen,
                          fontSize: 13,
                        ),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
