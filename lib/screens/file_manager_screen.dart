import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:medianest/config/app-config.dart';

import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:open_file/open_file.dart';

import '../state/app_state.dart';
import '../theme/terra_theme.dart';


class FileManagerScreen extends StatefulWidget {
  const FileManagerScreen({super.key});

  @override
  State<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends State<FileManagerScreen> {
  String _searchQuery = "";
  String _selectedFilter = "All"; // "All", "Videos", "PDFs", "Images"

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final vaultFiles = appState.vaultFiles;
    final selectedIds = appState.selectedVaultFileIds;
    final user = appState.currentUser;

    // Filter logic
    final filteredFiles = vaultFiles.where((file) {
      // Filter by category
      if (_selectedFilter == "Videos" && file.type != "video") return false;
      if (_selectedFilter == "PDFs" && file.type != "pdf") return false;
      if (_selectedFilter == "Images" && file.type != "image") return false;
      
      // Filter by search query
      if (_searchQuery.isNotEmpty && !file.name.toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "File Manager",
          style: GoogleFonts.literata(
            fontWeight: FontWeight.bold,
            color: TerraTheme.primaryGreen,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: TerraTheme.onSurfaceDark),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: TerraTheme.primaryGreen,
              child: Text(
                user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Main Body Content
          Column(
            children: [
              // Search & Tabs Filters Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                child: Column(
                  children: [
                    // Search box
                    TextField(
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search, color: TerraTheme.outline),
                        hintText: "Search your vault...",
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 14),
                    
                    // Filter tabs row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterTab("All"),
                          const SizedBox(width: 8),
                          _buildFilterTab("Videos"),
                          const SizedBox(width: 8),
                          _buildFilterTab("PDFs"),
                          const SizedBox(width: 8),
                          _buildFilterTab("Images"),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              // Vault File list
              Expanded(
                child: filteredFiles.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 12.0, bottom: 80.0),
                        itemCount: filteredFiles.length,
                        itemBuilder: (context, index) {
                          final file = filteredFiles[index];
                          final isSelected = selectedIds.contains(file.id);
                          return _buildDismissibleFileTile(context, appState, file, isSelected);
                        },
                      ),
              ),
            ],
          ),

          // Contextual Multi-select Action Header Overlay (Pops down from top)
          if (selectedIds.isNotEmpty)
            Positioned(
              top: 0,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: TerraTheme.primaryGreen.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: TerraTheme.organicGreenGlow,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "${selectedIds.length} items selected",
                      style: GoogleFonts.nunitoSans(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.share, color: Colors.white, size: 20),
                          onPressed: () async {
                            // Share selected files
                            for (final fileId in selectedIds) {
                              final file = vaultFiles.firstWhere((f) => f.id == fileId);
                              await _shareFile(file);
                            }
                            appState.clearVaultSelection();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.white, size: 20),
                          onPressed: () {
                            appState.deleteSelectedVaultFiles();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Selected files deleted from vault."),
                                backgroundColor: TerraTheme.errorRed,
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () {
                            appState.clearVaultSelection();
                          },
                          child: Text(
                            "Cancel",
                            style: GoogleFonts.nunitoSans(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fade(duration: 200.ms).slideY(begin: -0.1, end: 0.0),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label) {
    final isSelected = _selectedFilter == label;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedFilter = label;
          });
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? TerraTheme.primaryGreen : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? TerraTheme.primaryGreen : TerraTheme.outlineVariant,
            ),
            boxShadow: isSelected ? TerraTheme.organicGreenGlow : null,
          ),
          child: Text(
            label,
            style: GoogleFonts.nunitoSans(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : TerraTheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDismissibleFileTile(BuildContext context, AppState appState, VaultFile file, bool isSelected) {
    return Dismissible(
      key: Key(file.id),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: TerraTheme.primaryGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.share, color: TerraTheme.primaryGreen),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: TerraTheme.errorRed.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: TerraTheme.errorRed),
      ),
      onDismissed: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Share on left swipe
          await _shareFile(file);
        } else {
          // Delete on right swipe
          appState.deleteVaultFile(file.id);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Deleted ${file.name} from Vault"),
              backgroundColor: TerraTheme.errorRed,
            ),
          );
        }
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? TerraTheme.primaryGreen.withOpacity(0.04) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? TerraTheme.primaryGreen : TerraTheme.outlineVariant.withOpacity(0.8),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: InkWell(
            onTap: () async {
              // Open file when tapped
              await _openFile(file);
            },
            onLongPress: () {
              // Select on long press
              appState.toggleVaultFileSelection(file.id);
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  // File Thumbnail or Icon
                  _buildFileLeadingWidget(file),
                  const SizedBox(width: 14),
                  
                  // Text details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          style: GoogleFonts.nunitoSans(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: TerraTheme.onSurfaceDark,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${file.size} • ${file.date}",
                          style: GoogleFonts.nunitoSans(
                            fontSize: 12,
                            color: TerraTheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Custom Selection Indicator Circle
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isSelected ? TerraTheme.primaryGreen : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? TerraTheme.primaryGreen : TerraTheme.outline,
                        width: 2.0,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 14)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFileLeadingWidget(VaultFile file) {
    if (file.type == 'image' && file.avatarUrl != null) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          image: DecorationImage(
            fit: BoxFit.cover,
            image: NetworkImage(file.avatarUrl!),
          ),
        ),
      );
    }
    
    IconData icon;
    Color color;
    Color bg;
    
    if (file.type == 'pdf') {
      icon = Icons.picture_as_pdf;
      color = TerraTheme.accentAmber;
      bg = TerraTheme.accentAmber.withOpacity(0.1);
    } else if (file.type == 'video') {
      icon = Icons.movie;
      color = TerraTheme.primaryGreen;
      bg = TerraTheme.primaryGreen.withOpacity(0.1);
    } else {
      icon = Icons.image;
      color = TerraTheme.onSurfaceVariant;
      bg = TerraTheme.surfaceVariantCream;
    }
    
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          // Live pulse dot for videos
          if (file.type == 'video')
            Positioned(
              bottom: 4,
              right: 4,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: TerraTheme.primaryGreen,
                  shape: BoxShape.circle,
                ),
              ).animate(onPlay: (controller) => controller.repeat(reverse: true))
               .scale(duration: 800.ms, begin: const Offset(0.7, 0.7), end: const Offset(1.3, 1.3)),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 48,
            backgroundColor: TerraTheme.surfaceVariantCream,
            child: Icon(Icons.cloud_off, size: 48, color: TerraTheme.outline.withOpacity(0.7)),
          ),
          const SizedBox(height: 20),
          Text(
            "No files found",
            style: GoogleFonts.literata(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: TerraTheme.onSurfaceDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "We couldn't find anything matching your filters.",
            style: GoogleFonts.nunitoSans(color: TerraTheme.onSurfaceVariant, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () {
              setState(() {
                _searchQuery = "";
                _selectedFilter = "All";
              });
            },
            child: const Text("Clear Filters"),
          ),
        ],
      ),
    );
  }

  // 📂 OPEN FILE
Future<void> _openFile(VaultFile file) async {
  if (file.filePath == null || file.filePath!.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("File path not found"),
      ),
    );
    return;
  }

  final result = await OpenFile.open(file.filePath!);

  if (result.type != ResultType.done) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
      ),
    );
  }
}
  // 📤 SHARE FILE
  Future<void> _shareFile(VaultFile file) async {
    try {
      // For videos, share the download URL
      if (file.type == 'video') {
      final shareUrl = '${AppConfig.baseUrl}/downloads/${file.name}';
        // Copy to clipboard (simplified share)
        await Clipboard.setData(ClipboardData(text: shareUrl));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Download link copied to clipboard'),
            backgroundColor: TerraTheme.primaryGreen,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Share feature coming soon for this file type')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing file: $e'),
          backgroundColor: TerraTheme.errorRed,
        ),
      );
    }
  }
}
