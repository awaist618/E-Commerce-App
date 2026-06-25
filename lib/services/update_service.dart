import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';

class UpdateService {
  static final UpdateService _instance = UpdateService._internal();
  factory UpdateService() => _instance;
  UpdateService._internal();

  Future<void> checkForUpdate(BuildContext context) async {
    try {
      // 1. Get current app version
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      int currentBuildNumber = int.parse(packageInfo.buildNumber);

      // 2. Fetch latest version from Firestore
      DocumentSnapshot updateDoc = await FirebaseFirestore.instance
          .collection('settings')
          .doc('app_update')
          .get();

      if (updateDoc.exists) {
        var data = updateDoc.data() as Map<String, dynamic>;
        int latestBuildNumber = data['latestBuildNumber'] ?? 0;
        String updateUrl = data['updateUrl'] ?? '';
        bool isCritical = data['isCritical'] ?? false;
        String updateNotes = data['updateNotes'] ?? 'A new version is available with new features and improvements.';

        if (latestBuildNumber > currentBuildNumber && updateUrl.isNotEmpty) {
          _showUpdateDialog(context, updateUrl, isCritical, updateNotes);
        }
      }
    } catch (e) {
      debugPrint("Update check failed: $e");
    }
  }

  void _showUpdateDialog(BuildContext context, String url, bool isCritical, String notes) {
    showDialog(
      context: context,
      barrierDismissible: !isCritical, // If critical, user must update
      builder: (context) => WillPopScope(
        onWillPop: () async => !isCritical,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.system_update_rounded, color: Colors.blueAccent),
              const SizedBox(width: 10),
              const Text("Update Available", style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("A newer version of ShopSphere is ready for you!", 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              Text(notes, style: const TextStyle(fontSize: 14, color: Colors.grey)),
              if (isCritical) ...[
                const SizedBox(height: 15),
                const Text("This is a critical update. Please update to continue using the app.",
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ],
          ),
          actions: [
            if (!isCritical)
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("LATER", style: TextStyle(color: Colors.grey)),
              ),
            ElevatedButton(
              onPressed: () => _launchURL(url),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text("UPDATE NOW"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }
}

final updateService = UpdateService();
