import 'package:flutter/material.dart';
import 'package:medianest/screens/setting_screen.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../state/app_state.dart';
import '../theme/terra_theme.dart';
import 'shell.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController(); // Controller to handle search text input
  bool _isSearchFocused = false;
  String _searchQuery = ""; // Stores the current query string for filtering

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      setState(() {
        _isSearchFocused = _searchFocusNode.hasFocus;
      });
    });

    // Listen for real-time text changes in the search bar
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose(); // Proper resource disposal to prevent memory leaks
    super.dispose();
  }

  // Centralized master list of tools used for the dynamic search index
  List<Map<String, dynamic>> _getAvailableTools() {
    return [
      {
        "title": "Social Downloader",
        "subtitle": "Extract high-quality media from TikTok, Instagram, and YouTube instantly.",
        "icon": Icons.save_alt,
        "tabIndex": 1,
        "color": TerraTheme.primaryGreen,
      },
      {
        "title": "PDF Tools",
        "subtitle": "Merge, split, and compress documents with AI accuracy.",
        "icon": Icons.picture_as_pdf,
        "tabIndex": 2,
        "color": TerraTheme.accentAmber,
      },
      {
        "title": "OCR Scanner",
        "subtitle": "Turn images into editable formatting and neural text.",
        "icon": Icons.document_scanner,
        "tabIndex": 3,
        "color": TerraTheme.onSurfaceVariant,
      },
      {
        "title": "AI Caption Generator",
        "subtitle": "Upload a video or photo and write viral-ready hooks tailored to your brand voice.",
        "icon": Icons.closed_caption,
        "tabIndex": 4,
        "color": TerraTheme.primaryGreen,
      }
    ];
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final user = appState.currentUser;
    final downloads = appState.activeDownloads;
    final vaultFiles = appState.vaultFiles;

    // Dynamically filter matching tools based on user's query matching title or description
    final allTools = _getAvailableTools();
    final filteredTools = allTools.where((tool) {
      final title = tool["title"].toString().toLowerCase();
      final subtitle = tool["subtitle"].toString().toLowerCase();
      return title.contains(_searchQuery) || subtitle.contains(_searchQuery);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: TerraTheme.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.eco,
                color: TerraTheme.primaryGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              "MediaNest",
              style: GoogleFonts.literata(
                fontWeight: FontWeight.bold,
                color: TerraTheme.primaryGreen,
                fontSize: 20,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: TerraTheme.onSurfaceDark),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
              child: CircleAvatar(
                radius: 16,
                backgroundColor: TerraTheme.primaryGreen,
                child: Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Welcome Title Card
            Text(
              "Hello, ${user.name.split(' ')[0]}",
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 4),
            Text(
              "What would you like to automate today?",
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: TerraTheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),

            // 2. Focused Scalable Search Bar (Dynamic Implementation)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              transform: Matrix4.identity()..scale(_isSearchFocused ? 1.01 : 1.0),
              decoration: BoxDecoration(
                boxShadow: _isSearchFocused ? TerraTheme.organicGreenGlow : TerraTheme.softShadows,
              ),
              child: TextField(
                controller: _searchController, // Attached text controller
                focusNode: _searchFocusNode,
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.search,
                    color: _isSearchFocused ? TerraTheme.primaryGreen : TerraTheme.outline,
                  ),
                  hintText: "Search tools, files, or ask NestBot...",
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18, color: TerraTheme.outline),
                          onPressed: () => _searchController.clear(), // Quick button to clear text
                        )
                      : const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: Icon(Icons.keyboard_command_key, size: 16, color: TerraTheme.outline),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Dynamic Conditional Rendering: Changes UI when search state is active
            if (_searchQuery.isNotEmpty) ...[
              // Smart Search Results Layout Panel
              Text(
                "Search Results for '$_searchQuery'",
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 16),
              if (filteredTools.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Center(
                      child: Text(
                        "No matching tools found.",
                        style: GoogleFonts.nunitoSans(color: TerraTheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredTools.length,
                  itemBuilder: (context, index) {
                    final tool = filteredTools[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: tool["color"].withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(tool["icon"], color: tool["color"]),
                        ),
                        title: Text(tool["title"], style: GoogleFonts.literata(fontWeight: FontWeight.bold)),
                        subtitle: Text(tool["subtitle"], maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                        onTap: () {
                          _navigateToTab(context, tool["tabIndex"]);
                        },
                      ),
                    );
                  },
                ),
            ] else ...[
              // 3. Standard Layout Dashboard (Displayed when search field is empty)
              Center(
                child: Text(
                  "Quick Tools",
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 20),
                ),
              ),
              const SizedBox(height: 16),
              
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 600;
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: isWide ? 2 : 1,
                            child: _buildBentoCard(
                              color: Colors.white,
                              icon: Icons.save_alt,
                              iconBg: TerraTheme.primaryGreen.withOpacity(0.1),
                              iconColor: TerraTheme.primaryGreen,
                              title: "Social Downloader",
                              subtitle: "Extract high-quality media from TikTok, Instagram, and YouTube instantly.",
                              actionLabel: "Start Extracting",
                              onTap: () => _navigateToTab(context, 1),
                            ),
                          ),
                          if (isWide) const SizedBox(width: 16),
                          if (isWide)
                            Expanded(
                              child: _buildBentoCard(
                                color: Colors.white,
                                icon: Icons.picture_as_pdf,
                                iconBg: TerraTheme.accentAmber.withOpacity(0.1),
                                iconColor: TerraTheme.accentAmber,
                                title: "PDF Tools",
                                subtitle: "Merge, split, and compress documents with AI accuracy.",
                                onTap: () => _navigateToTab(context, 2),
                              ),
                            ),
                        ],
                      ),
                      if (!isWide) const SizedBox(height: 16),
                      if (!isWide)
                        Row(
                          children: [
                            Expanded(
                              child: _buildBentoCard(
                                color: Colors.white,
                                icon: Icons.picture_as_pdf,
                                iconBg: TerraTheme.accentAmber.withOpacity(0.1),
                                iconColor: TerraTheme.accentAmber,
                                title: "PDF Tools",
                                subtitle: "Merge, split, and compress documents with AI accuracy.",
                                onTap: () => _navigateToTab(context, 2),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildBentoCard(
                                color: Colors.white,
                                icon: Icons.document_scanner,
                                iconBg: TerraTheme.surfaceVariantCream,
                                iconColor: TerraTheme.onSurfaceVariant,
                                title: "OCR Scanner",
                                subtitle: "Turn images into editable formatting and neural text.",
                                onTap: () => _navigateToTab(context, 3),
                              ),
                            ),
                          ],
                        ),
                      if (isWide) const SizedBox(height: 16),
                      if (isWide)
                        Row(
                          children: [
                            Expanded(
                              child: _buildBentoCard(
                                color: Colors.white,
                                icon: Icons.document_scanner,
                                iconBg: TerraTheme.surfaceVariantCream,
                                iconColor: TerraTheme.onSurfaceVariant,
                                title: "OCR Scanner",
                                subtitle: "Turn images into editable formatting and neural text.",
                                onTap: () => _navigateToTab(context, 3),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 16),
                      _buildCaptionBanner(context),
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),

              // 4. Recent Activity Box
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (downloads.isEmpty && vaultFiles.isEmpty)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Center(
                                child: Text(
                                  "No recent activity found. Try running a tool!",
                                  style: GoogleFonts.nunitoSans(color: TerraTheme.onSurfaceVariant),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _navigateToTab(BuildContext context, int index) {
    final shellState = context.findAncestorStateOfType<MainShellState>();
    if (shellState != null) {
      shellState.navigateToScreen(index);
    }
  }

  Widget _buildBentoCard({
    required Color color,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    String? actionLabel,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: color,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: GoogleFonts.literata(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: TerraTheme.onSurfaceDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: GoogleFonts.nunitoSans(
                  fontSize: 13,
                  color: TerraTheme.onSurfaceVariant,
                  height: 1.5,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      actionLabel,
                      style: GoogleFonts.nunitoSans(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: TerraTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward, size: 14, color: TerraTheme.primaryGreen),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCaptionBanner(BuildContext context) {
    return Card(
      color: Colors.white,
      child: InkWell(
        onTap: () => _navigateToTab(context, 4),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: TerraTheme.surfaceVariantCream,
                  borderRadius: BorderRadius.circular(12),
                  image: const DecorationImage(
                    fit: BoxFit.cover,
                    image: NetworkImage("https://lh3.googleusercontent.com/aida-public/AB6AXuCXxdxYeSjKo1bUl39f_T017NgJPnswSP8QwaIGngUwQHtAvoesCbCPkLvf0rOuqr7p5F4a-e_WUtqaisp-bs9GdNYn5VaY7qpbc_YB8IEga18bdhMWSBOn6qKpDcIilvx-FhH6TPS5H8EnkUY_R8giOc-9wS26yo6AhWibPjG5pxgP0-Mp_tBkRg9O75yfCzOg18zIWfCLR07xhL433i_j1IAj3ruieGk4FOZkVSV_8qGRdJPhDJw4bBPebcmrzYs26zjnKTlGaLPV"),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: TerraTheme.primaryGreen.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "NEW",
                            style: GoogleFonts.nunitoSans(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: TerraTheme.primaryGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "AI Caption Generator",
                            style: GoogleFonts.literata(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: TerraTheme.onSurfaceDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Upload a video or photo and write viral-ready hooks tailored to your brand voice.",
                      style: GoogleFonts.nunitoSans(
                        fontSize: 13,
                        color: TerraTheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () => _navigateToTab(context, 4),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  textStyle: const TextStyle(fontSize: 13),
                ),
                child: const Text("Try Beta"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}