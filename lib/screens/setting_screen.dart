import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

import '../state/app_state.dart';
import '../theme/terra_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Hamesha free local state variables
  bool _loading = true;
  bool _darkMode = false;
  bool _enableNotifications = true;
  String _selectedLanguage = 'English';
  String _downloadQuality = 'High (1080p)';
  String _storageLocation = 'Internal Storage';
  String _localCacheSize = "Calculating...";

  @override
  void initState() {
    super.initState();
    _loadAllLocalSettings();
    _calculateLocalCache();
  }

  // 🧹 100% Free Local Cache Size Calculator
  Future<void> _calculateLocalCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      int totalSize = 0;
      if (await tempDir.exists()) {
        tempDir.listSync(recursive: true).forEach((file) {
          if (file is File) {
            totalSize += file.lengthSync();
          }
        });
      }
      if (mounted) {
        setState(() {
          _localCacheSize = "${(totalSize / (1024 * 1024)).toStringAsFixed(2)} MB";
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _localCacheSize = "0.00 MB";
        });
      }
    }
  }

  // 💾 Load all settings locally (No Server API required!)
  Future<void> _loadAllLocalSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _darkMode = prefs.getBool('darkMode') ?? false;
          _selectedLanguage = prefs.getString('language') ?? 'English';
          _downloadQuality = prefs.getString('downloadQuality') ?? 'High (1080p)';
          _storageLocation = prefs.getString('storageLocation') ?? 'Internal Storage';
          _enableNotifications = prefs.getBool('enableNotifications') ?? true;
          _loading = false;
        });
        context.read<AppState>().changeTheme(_darkMode);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // 💾 Save Helpers (Saves straight to local phone storage - 100% Free)
  Future<void> _saveLocalBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _saveLocalString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  // 🧹 100% On-Device Local Temp Cache Clearer
  Future<void> _clearCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        final dir = Directory(tempDir.path);
        await dir.delete(recursive: true);
        await dir.create(); // system process crash se bachne ke liye recreate karein
      }
      
      await _calculateLocalCache();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('App cache cleared successfully! 🧹'),
            backgroundColor: TerraTheme.primaryGreen,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to clear cache'),
          backgroundColor: TerraTheme.errorRed,
        ),
      );
    }
  }

  void _showQualityDialog() {
    final qualities = ['High (1080p)', 'Medium (720p)', 'Low (480p)'];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Download Quality'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: qualities.map((quality) {
            return RadioListTile<String>(
              title: Text(quality),
              value: quality,
              groupValue: _downloadQuality,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _downloadQuality = value);
                  _saveLocalString('downloadQuality', value);
                  Navigator.pop(context);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showStorageDialog() {
    final locations = ['Internal Storage', 'External SD Card'];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Storage Location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: locations.map((loc) {
            return RadioListTile<String>(
              title: Text(loc),
              value: loc,
              groupValue: _storageLocation,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _storageLocation = value);
                  _saveLocalString('storageLocation', value);
                  Navigator.pop(context);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showLanguageDialog() {
    final languages = ['English', 'Spanish', 'French', 'German', 'Chinese', 'Urdu'];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: languages.length,
            itemBuilder: (context, index) {
              final language = languages[index];
              return RadioListTile<String>(
                title: Text(language),
                value: language,
                groupValue: _selectedLanguage,
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedLanguage = value);
                    _saveLocalString('language', value);
                    Navigator.pop(context);
                  }
                },
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.currentUser;

    return Scaffold(
      backgroundColor: TerraTheme.backgroundCream,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          "Settings",
          style: GoogleFonts.literata(
            fontWeight: FontWeight.bold,
            color: TerraTheme.onSurfaceDark,
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(TerraTheme.primaryGreen),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // =========================
                  // PROFILE HEADER
                  // =========================
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: TerraTheme.primaryGreen,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 48,
                          backgroundColor: Colors.white,
                          child: Text(
                            user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                            style: const TextStyle(
                              color: TerraTheme.primaryGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 36,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          user.name.isEmpty ? "MediaNest User" : user.name,
                          style: GoogleFonts.literata(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          user.email,
                          style: GoogleFonts.nunitoSans(
                            color: Colors.white70,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Edit Profile will be available soon."),
                              ),
                            );
                          },
                          icon: const Icon(Icons.edit),
                          label: const Text("Edit Profile"),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // =========================
                  // ACCOUNT SETTINGS
                  // =========================
                  _buildSectionTitle("Account"),
                  
                  _buildSettingsTile(
                    context,
                    icon: Icons.person_outline,
                    title: "Profile Information",
                    subtitle: "View your account information",
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Profile information coming soon."),
                        ),
                      );
                    },
                  ),

                  _buildSettingsTile(
                    context,
                    icon: Icons.language_outlined,
                    title: "Language",
                    subtitle: _selectedLanguage,
                    onTap: () => _showLanguageDialog(),
                  ),

                  _buildSettingsTile(
                    context,
                    icon: Icons.dark_mode_outlined,
                    title: "Dark Mode",
                    subtitle: _darkMode ? "Enabled" : "Disabled",
                    trailing: Switch(
                      value: _darkMode,
                      onChanged: (value) {
                        setState(() => _darkMode = value);
                        _saveLocalBool('darkMode', value);
                        context.read<AppState>().changeTheme(value);
                      },
                      activeColor: TerraTheme.primaryGreen,
                    ),
                    onTap: () {
                      final newVal = !_darkMode;
                      setState(() => _darkMode = newVal);
                      _saveLocalBool('darkMode', newVal);
                      context.read<AppState>().changeTheme(newVal);
                    },
                  ),

                  const SizedBox(height: 25),

                  // =========================
                  // DOWNLOAD SETTINGS
                  // =========================
                  _buildSectionTitle("Downloads"),

                  _buildSettingsTile(
                    context,
                    icon: Icons.high_quality_outlined,
                    title: "Download Quality",
                    subtitle: _downloadQuality,
                    onTap: () => _showQualityDialog(),
                  ),

                  _buildSettingsTile(
                    context,
                    icon: Icons.sd_storage_outlined,
                    title: "Storage Location",
                    subtitle: _storageLocation,
                    onTap: () => _showStorageDialog(),
                  ),

                  _buildSettingsTile(
                    context,
                    icon: Icons.notifications_active_outlined,
                    title: "Download Notifications",
                    subtitle: _enableNotifications ? "Enabled" : "Disabled",
                    trailing: Switch(
                      value: _enableNotifications,
                      onChanged: (value) {
                        setState(() => _enableNotifications = value);
                        _saveLocalBool('enableNotifications', value);
                      },
                      activeColor: TerraTheme.primaryGreen,
                    ),
                    onTap: () {
                      final newVal = !_enableNotifications;
                      setState(() => _enableNotifications = newVal);
                      _saveLocalBool('enableNotifications', newVal);
                    },
                  ),

                  _buildSettingsTile(
                    context,
                    icon: Icons.cleaning_services_outlined,
                    title: "Clear Cache",
                    subtitle: "Temporary storage size: $_localCacheSize",
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text("Clear Cache?"),
                          content: const Text(
                              "This will free up local storage. Your downloaded files in the gallery will not be deleted."),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                                _clearCache();
                              },
                              child: const Text(
                                "Clear",
                                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 25),

                  // =========================
                  // SUPPORT & LEGAL
                  // =========================
                  _buildSectionTitle("Support"),

                  _buildSettingsTile(
                    context,
                    icon: Icons.help_outline,
                    title: "Help & Support",
                    subtitle: "Get help using MediaNest",
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Redirecting to Support Center...")),
                      );
                    },
                  ),

                  _buildSettingsTile(
                    context,
                    icon: Icons.gavel_outlined,
                    title: "Privacy Policy & Terms",
                    subtitle: "Read application terms",
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Opening Privacy Policy...")),
                      );
                    },
                  ),

                  _buildSettingsTile(
                    context,
                    icon: Icons.info_outline,
                    title: "About App",
                    subtitle: "Version 1.0.0 (Free Edition)",
                    onTap: () {},
                  ),

                  const SizedBox(height: 35),
                  
                  // LOGOUT BUTTON
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 10, bottom: 20),
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.logout),
                      label: const Text(
                        "Logout",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TerraTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        final shouldLogout = await showDialog<bool>(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: const Text("Logout"),
                              content: const Text(
                                "Are you sure you want to logout?",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text("Cancel"),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                  child: const Text("Logout", style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            );
                          },
                        );

                        if (shouldLogout == true) {
                          await FirebaseAuth.instance.signOut();

                          if (context.mounted) {
                            context.read<AppState>().logout();

                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              '/login',
                              (route) => false,
                            );
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          title,
          style: GoogleFonts.literata(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: TerraTheme.onSurfaceDark,
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: TerraTheme.primaryGreen.withOpacity(0.12),
          child: Icon(
            icon,
            color: TerraTheme.primaryGreen,
          ),
        ),
        title: Text(
          title,
          style: GoogleFonts.nunitoSans(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: trailing ??
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
            ),
        onTap: onTap,
      ),
    );
  }
}