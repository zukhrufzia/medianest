
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../state/app_state.dart';
import '../theme/terra_theme.dart';

// Screens
import 'dashboard_screen.dart';
import 'downloader_screen.dart';
import 'pdf_screen.dart';
import 'ocr_screen.dart';
import 'caption_screen.dart';
import 'file_manager_screen.dart';
import 'chat_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  int _currentScreenIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const DownloaderScreen(),
    const PDFScreen(),
    const OCRScreen(),
    const CaptionScreen(),
    const FileManagerScreen(),
    const ChatScreen(),
  ];

  void navigateToScreen(int index) {
    setState(() {
      _currentScreenIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final user = appState.currentUser;

    final isDesktop = MediaQuery.of(context).size.width >= 720;

    return Scaffold(
      // =========================
      // MOBILE DRAWER
      // =========================
      drawer: isDesktop
          ? null
          : Drawer(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  DrawerHeader(
                    decoration: const BoxDecoration(
                      color: TerraTheme.primaryGreen,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.white,
                          child: Text(
                            user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                            style: const TextStyle(
                              color: TerraTheme.primaryGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        Text(
                          user.name,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          user.email,
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  _buildDrawerItem(
                    icon: Icons.dashboard,
                    title: "Dashboard",
                    index: 0,
                  ),

                  _buildDrawerItem(
                    icon: Icons.download,
                    title: "Downloader",
                    index: 1,
                  ),

                  _buildDrawerItem(
                    icon: Icons.picture_as_pdf,
                    title: "PDF Tools",
                    index: 2,
                  ),

                  _buildDrawerItem(
                    icon: Icons.document_scanner,
                    title: "OCR Scanner",
                    index: 3,
                  ),

                  _buildDrawerItem(
                    icon: Icons.closed_caption,
                    title: "Caption Generator",
                    index: 4,
                  ),

                  _buildDrawerItem(
                    icon: Icons.folder,
                    title: "File Manager",
                    index: 5,
                  ),

                  _buildDrawerItem(
                    icon: Icons.chat,
                    title: "AI Chat",
                    index: 6,
                  ),
                ],
              ),
            ),

      // =========================
      // APP BAR
      // =========================
      appBar: !isDesktop
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 0,

              leading: Builder(
                builder: (context) => IconButton(
                  icon: const Icon(
                    Icons.menu,
                    color: TerraTheme.primaryGreen,
                  ),
                  onPressed: () {
                    Scaffold.of(context).openDrawer();
                  },
                ),
              ),

              title: Text(
                "MediaNest",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: TerraTheme.primaryGreen,
                ),
              ),
            )
          : null,

      // =========================
      // BODY
      // =========================
      body: Row(
        children: [
          // =========================
          // DESKTOP SIDEBAR
          // =========================
          if (isDesktop)
            Container(
              width: 280,
              decoration: BoxDecoration(
                color: TerraTheme.surfaceVariantCream.withOpacity(0.5),
                border: const Border(
                  right: BorderSide(
                    color: TerraTheme.outlineVariant,
                    width: 1,
                  ),
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: TerraTheme.primaryGreen,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.eco,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Text(
                          "MediaNest",
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: TerraTheme.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _buildSidebarItem(
                          icon: Icons.dashboard,
                          label: "Dashboard",
                          screenIndex: 0,
                        ),

                        _buildSidebarItem(
                          icon: Icons.download,
                          label: "Downloader",
                          screenIndex: 1,
                        ),

                        _buildSidebarItem(
                          icon: Icons.picture_as_pdf,
                          label: "PDF Tools",
                          screenIndex: 2,
                        ),

                        _buildSidebarItem(
                          icon: Icons.document_scanner,
                          label: "OCR Scanner",
                          screenIndex: 3,
                        ),

                        _buildSidebarItem(
                          icon: Icons.closed_caption,
                          label: "Caption Generator",
                          screenIndex: 4,
                        ),

                        _buildSidebarItem(
                          icon: Icons.folder,
                          label: "File Manager",
                          screenIndex: 5,
                        ),

                        _buildSidebarItem(
                          icon: Icons.chat,
                          label: "AI Chat",
                          screenIndex: 6,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // =========================
          // MAIN CONTENT
          // =========================
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              child: _screens[_currentScreenIndex],
            ),
          ),
        ],
      ),

      // =========================
      // FLOATING AI BUTTON
      // =========================
      floatingActionButton: _currentScreenIndex == 6
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                navigateToScreen(6);
              },

              backgroundColor: TerraTheme.primaryGreen,
              foregroundColor: Colors.white,

              icon: const Icon(Icons.smart_toy),

              label: const Text("AI Assistant"),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            )
              .animate(
                onPlay: (controller) =>
                    controller.repeat(reverse: true),
              )
              .scale(
                duration: 2000.ms,
                begin: const Offset(1, 1),
                end: const Offset(1.03, 1.03),
              ),
    );
  }

  // =========================
  // DRAWER ITEM
  // =========================
  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required int index,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: TerraTheme.primaryGreen,
      ),

      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w500,
        ),
      ),

      onTap: () {
        navigateToScreen(index);
        Navigator.pop(context);
      },
    );
  }

  // =========================
  // DESKTOP SIDEBAR ITEM
  // =========================
  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required int screenIndex,
  }) {
    final isSelected = _currentScreenIndex == screenIndex;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => navigateToScreen(screenIndex),

          borderRadius: BorderRadius.circular(12),

          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),

            decoration: BoxDecoration(
              color: isSelected
                  ? TerraTheme.secondaryContainer
                  : Colors.transparent,

              borderRadius: BorderRadius.circular(12),
            ),

            child: Row(
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? TerraTheme.primaryGreen
                      : TerraTheme.onSurfaceVariant,
                ),

                const SizedBox(width: 14),

                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.w500,

                    color: isSelected
                        ? TerraTheme.primaryGreen
                        : TerraTheme.onSurfaceDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}



// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:flutter_animate/flutter_animate.dart';
// import 'package:google_fonts/google_fonts.dart';
// import '../state/app_state.dart';
// import '../theme/terra_theme.dart';

// // Import screens to be implemented next
// import 'dashboard_screen.dart';
// import 'downloader_screen.dart';
// import 'pdf_screen.dart';
// import 'ocr_screen.dart';
// import 'caption_screen.dart';
// import 'vault_screen.dart';
// import 'chat_screen.dart';

// class MainShell extends StatefulWidget {
//   const MainShell({super.key});

//   @override
//   State<MainShell> createState() => MainShellState();
// }

// class MainShellState extends State<MainShell> {
//   int _currentScreenIndex = 0; // Index based on total screens: 0: Dashboard, 1: Downloader, 2: PDF, 3: OCR, 4: Caption, 5: Vault, 6: Chat

//   final List<Widget> _screens = [
//     const DashboardScreen(),
//     const DownloaderScreen(),
//     const PDFScreen(),
//     const OCRScreen(),
//     const CaptionScreen(),
//     const VaultScreen(),
//     const ChatScreen(),
//   ];

//   // Helper mapping for bottom navigation bar on mobile
//   int _mapMobileTabToScreenIndex(int tabIndex) {
//     switch (tabIndex) {
//       case 0: return 0; // Home
//       case 1: return 5; // Vault
//       case 2: return 2; // PDF
//       case 3: return 6; // Chat
//       default: return 0;
//     }
//   }

//   int _mapScreenIndexToMobileTab(int screenIndex) {
//     switch (screenIndex) {
//       case 0: return 0;
//       case 5: return 1;
//       case 2: return 2;
//       case 6: return 3;
//       default: return 0; // Return Home if it's downloader/ocr/caption
//     }
//   }

//   void navigateToScreen(int index) {
//     setState(() {
//       _currentScreenIndex = index;
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final appState = Provider.of<AppState>(context);
//     final user = appState.currentUser;
//     final isDesktop = MediaQuery.of(context).size.width >= 720;

//     return Scaffold(
//       body: Row(
        
//         children: [
//           // 1. Desktop Sidebar Navigation (Only visible on wide screens)
//           if (isDesktop) ...[
//             Container(
//               width: 280,
//               decoration: BoxDecoration(
//                 color: TerraTheme.surfaceVariantCream.withOpacity(0.5),
//                 border: const Border(
//                   right: BorderSide(color: TerraTheme.outlineVariant, width: 1),
//                 ),
//               ),
//               child: Column(
//                 children: [
//                   // App branding
//                   Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
//                     child: Row(
//                       children: [
//                         Container(
//                           width: 44,
//                           height: 44,
//                           decoration: BoxDecoration(
//                             color: TerraTheme.primaryGreen,
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: const Icon(
//                             Icons.eco,
//                             color: Colors.white,
//                             size: 24,
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         Text(
//                           "MediaNest",
//                           style: GoogleFonts.literata(
//                             fontSize: 22,
//                             fontWeight: FontWeight.bold,
//                             color: TerraTheme.primaryGreen,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                   // Navigation Tabs
//                   Expanded(
//                     child: ListView(
//                       padding: const EdgeInsets.symmetric(horizontal: 16),
//                       children: [
//                         _buildSidebarItem(
//                           icon: Icons.dashboard,
//                           label: "Dashboard",
//                           screenIndex: 0,
//                         ),
//                         _buildSidebarItem(
//                           icon: Icons.download_for_offline,
//                           label: "Downloader",
//                           screenIndex: 1,
//                         ),
//                         _buildSidebarItem(
//                           icon: Icons.picture_as_pdf,
//                           label: "PDF Tools",
//                           screenIndex: 2,
//                         ),
//                         _buildSidebarItem(
//                           icon: Icons.document_scanner,
//                           label: "AI Scanner",
//                           screenIndex: 3,
//                         ),
//                         _buildSidebarItem(
//                           icon: Icons.closed_caption,
//                           label: "Caption Gen",
//                           screenIndex: 4,
//                         ),
//                         _buildSidebarItem(
//                           icon: Icons.folder,
//                           label: "Vault Manager",
//                           screenIndex: 5,
//                         ),
//                         _buildSidebarItem(
//                           icon: Icons.smart_toy,
//                           label: "NestBot AI Chat",
//                           screenIndex: 6,
//                         ),
//                       ],
//                     ),
//                   ),

//                   // dynamic Google logged-in Profile panel footer
//                   Padding(
//                     padding: const EdgeInsets.all(16.0),
//                     child: Container(
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         color: Colors.white,
//                         borderRadius: BorderRadius.circular(16),
//                         border: Border.all(color: TerraTheme.outlineVariant),
//                       ),
//                       child: Row(
//                         children: [
//                           CircleAvatar(
//                             radius: 20,
//                             backgroundImage: NetworkImage(user.avatarUrl),
//                             backgroundColor: TerraTheme.primaryGreen.withOpacity(0.1),
//                           ),
//                           const SizedBox(width: 12),
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(
//                                   user.name,
//                                   style: GoogleFonts.nunitoSans(
//                                     fontSize: 14,
//                                     fontWeight: FontWeight.bold,
//                                     color: TerraTheme.onSurfaceDark,
//                                   ),
//                                   overflow: TextOverflow.ellipsis,
//                                 ),
//                                 Text(
//                                   user.email,
//                                   style: GoogleFonts.nunitoSans(
//                                     fontSize: 11,
//                                     color: TerraTheme.onSurfaceVariant,
//                                   ),
//                                   overflow: TextOverflow.ellipsis,
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],

//           // 2. Main Content Canvas
//           Expanded(
//             child: AnimatedSwitcher(
//               duration: const Duration(milliseconds: 300),
//               transitionBuilder: (child, animation) {
//                 return FadeTransition(
//                   opacity: animation,
//                   child: child,
//                 );
//               },
//               child: _screens[_currentScreenIndex],
//             ),
//           ),
//         ],
//       ),

//       // 3. Mobile Navigation Bottom Bar + pulsing Floating AI Assistant Button
//       bottomNavigationBar: isDesktop
//           ? null
//           : BottomNavigationBar(
//               currentIndex: _mapScreenIndexToMobileTab(_currentScreenIndex),
//               onTap: (tabIndex) {
//                 navigateToScreen(_mapMobileTabToScreenIndex(tabIndex));
//               },
//               type: BottomNavigationBarType.fixed,
//               backgroundColor: Colors.white,
//               selectedItemColor: TerraTheme.primaryGreen,
//               unselectedItemColor: TerraTheme.onSurfaceVariant.withOpacity(0.7),
//               selectedLabelStyle: GoogleFonts.nunitoSans(fontWeight: FontWeight.bold, fontSize: 11),
//               unselectedLabelStyle: GoogleFonts.nunitoSans(fontSize: 11),
//               elevation: 8,
//               items: const [
//                 BottomNavigationBarItem(
//                   icon: Icon(Icons.home_outlined),
//                   activeIcon: Icon(Icons.home, color: TerraTheme.primaryGreen),
//                   label: "Home",
//                 ),
//                 BottomNavigationBarItem(
//                   icon: Icon(Icons.folder_outlined),
//                   activeIcon: Icon(Icons.folder, color: TerraTheme.primaryGreen),
//                   label: "Vault",
//                 ),
//                 BottomNavigationBarItem(
//                   icon: Icon(Icons.picture_as_pdf_outlined),
//                   activeIcon: Icon(Icons.picture_as_pdf, color: TerraTheme.primaryGreen),
//                   label: "PDF",
//                 ),
//                 BottomNavigationBarItem(
//                   icon: Icon(Icons.chat_bubble_outline),
//                   activeIcon: Icon(Icons.chat_bubble, color: TerraTheme.primaryGreen),
//                   label: "AI Chat",
//                 ),
//               ],
//             ),

//       floatingActionButton: isDesktop || _currentScreenIndex == 6
//           ? null
//           : FloatingActionButton.extended(
//               onPressed: () {
//                 navigateToScreen(6); // Open NestBot chat
//               },
//               backgroundColor: TerraTheme.primaryGreen,
//               foregroundColor: Colors.white,
//               icon: const Icon(Icons.smart_toy),
//               label: const Text("AI Assistant"),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(16),
//               ),
//             )
//               .animate(onPlay: (controller) => controller.repeat(reverse: true))
//               .scale(
//                 duration: 2000.ms,
//                 begin: const Offset(1.0, 1.0),
//                 end: const Offset(1.03, 1.03),
//                 curve: Curves.easeInOut,
//               ),
//     );
//   }

//   Widget _buildSidebarItem({
//     required IconData icon,
//     required String label,
//     required int screenIndex,
//   }) {
//     final isSelected = _currentScreenIndex == screenIndex;
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 6.0),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: () => navigateToScreen(screenIndex),
//           borderRadius: BorderRadius.circular(12),
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//             decoration: BoxDecoration(
//               color: isSelected ? TerraTheme.secondaryContainer : Colors.transparent,
//               borderRadius: BorderRadius.circular(12),
//               border: isSelected
//                   ? Border.all(color: TerraTheme.outline.withOpacity(0.3))
//                   : null,
//             ),
//             child: Row(
//               children: [
//                 Icon(
//                   icon,
//                   color: isSelected ? TerraTheme.primaryGreen : TerraTheme.onSurfaceVariant,
//                   size: 22,
//                 ),
//                 const SizedBox(width: 14),
//                 Text(
//                   label,
//                   style: GoogleFonts.nunitoSans(
//                     fontSize: 15,
//                     fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
//                     color: isSelected ? TerraTheme.primaryGreen : TerraTheme.onSurfaceDark,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
