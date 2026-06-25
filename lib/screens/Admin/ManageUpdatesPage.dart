import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ManageUpdatesPage extends StatefulWidget {
  const ManageUpdatesPage({super.key});

  @override
  State<ManageUpdatesPage> createState() => _ManageUpdatesPageState();
}

class _ManageUpdatesPageState extends State<ManageUpdatesPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _buildController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _isCritical = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchCurrentUpdateInfo();
  }

  Future<void> _fetchCurrentUpdateInfo() async {
    setState(() => _isLoading = true);
    var doc = await FirebaseFirestore.instance.collection('settings').doc('app_update').get();
    if (doc.exists) {
      var data = doc.data()!;
      _buildController.text = (data['latestBuildNumber'] ?? '').toString();
      _urlController.text = data['updateUrl'] ?? '';
      _notesController.text = data['updateNotes'] ?? '';
      _isCritical = data['isCritical'] ?? false;
    }
    setState(() => _isLoading = false);
  }

  Future<void> _saveUpdate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance.collection('settings').doc('app_update').set({
        'latestBuildNumber': int.parse(_buildController.text.trim()),
        'updateUrl': _urlController.text.trim(),
        'updateNotes': _notesController.text.trim(),
        'isCritical': _isCritical,
        'updatedAt': Timestamp.now(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Update Pushed Successfully!"), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("APP UPDATE MANAGER"), centerTitle: true),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Push New Version", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                  const SizedBox(height: 10),
                  const Text("When you update these values, all users with a lower build number will see an update prompt.", 
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
                  
                  const SizedBox(height: 30),
                  TextFormField(
                    controller: _buildController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Latest Build Number", 
                      hintText: "e.g. 2 (Look at pubspec version code)",
                      prefixIcon: Icon(Icons.numbers),
                    ),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      labelText: "Download URL (Google Drive APK Link)", 
                      prefixIcon: Icon(Icons.link),
                    ),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: "Update Notes", 
                      hintText: "What's new in this version?",
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.note_add_outlined),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SwitchListTile(
                    title: const Text("Critical Update?", style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text("If enabled, users cannot skip the update.", style: TextStyle(fontSize: 12)),
                    value: _isCritical,
                    activeColor: Colors.red,
                    onChanged: (v) => setState(() => _isCritical = v),
                  ),
                  
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _saveUpdate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      child: const Text("PUSH UPDATE TO USERS", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
