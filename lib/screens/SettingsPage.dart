import 'package:flutter/material.dart';
import '../main.dart';
import '../services/update_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _version = "1.0.0";
  String _buildNumber = "1";

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _version = packageInfo.version;
      _buildNumber = packageInfo.buildNumber;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      appBar: AppBar(
        title: const Text("SETTINGS"),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 25, 20, 10),
            child: Text("APPEARANCE", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent, fontSize: 12, letterSpacing: 1)),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: themeNotifier,
              builder: (context, currentMode, _) {
                return SwitchListTile(
                  secondary: Icon(Icons.dark_mode_rounded, color: isDark ? Colors.amber : Colors.blueGrey),
                  title: const Text("Dark Mode", style: TextStyle(fontWeight: FontWeight.w500)),
                  value: currentMode == ThemeMode.dark,
                  onChanged: (val) {
                    themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                  },
                );
              },
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(20, 25, 20, 10),
            child: Text("LEGAL & INFO", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent, fontSize: 12, letterSpacing: 1)),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Column(
              children: [
                _buildSettingsTile(Icons.privacy_tip_outlined, "Privacy Policy", () => Navigator.pushNamed(context, '/PrivacyPolicy')),
                const Divider(height: 1, indent: 50),
                _buildSettingsTile(Icons.description_outlined, "Terms of Service", () => Navigator.pushNamed(context, '/TermsOfService')),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(20, 25, 20, 10),
            child: Text("APP UPDATES", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent, fontSize: 12, letterSpacing: 1)),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded, color: Colors.blueAccent),
                  title: const Text("Current Version", style: TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text("v$_version (Build $_buildNumber)", style: const TextStyle(fontSize: 12)),
                ),
                const Divider(height: 1, indent: 50),
                ListTile(
                  leading: const Icon(Icons.system_update_rounded, color: Colors.green),
                  title: const Text("Check for Updates", style: TextStyle(fontWeight: FontWeight.w500)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Checking for updates...")));
                    updateService.checkForUpdate(context);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.blueGrey, size: 22),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      onTap: onTap,
    );
  }
}
