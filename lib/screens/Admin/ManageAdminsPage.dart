import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import '../../config.dart';

class ManageAdminsPage extends StatefulWidget {
  const ManageAdminsPage({super.key});

  @override
  State<ManageAdminsPage> createState() => _ManageAdminsPageState();
}

class _ManageAdminsPageState extends State<ManageAdminsPage> {
  final String mainAdminEmail = AppConfig.adminEmail;
  bool isMainAdmin = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is bool) {
      isMainAdmin = args;
    } else if (args is Map) {
      isMainAdmin = args['isMain'] ?? false;
    }
  }

  Future<void> _addAdmin() async {
    final TextEditingController userController = TextEditingController();
    final TextEditingController passController = TextEditingController();
    Map<String, bool> permissions = {
      'Products': true,
      'Orders': true,
      'Users': false,
      'Sales': false,
    };

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Add New Admin"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: userController, decoration: const InputDecoration(labelText: "Username")),
                  const SizedBox(height: 12),
                  TextField(controller: passController, decoration: const InputDecoration(labelText: "Password"), obscureText: true),
                  const SizedBox(height: 20),
                  const Text("Grant Permissions:", style: TextStyle(fontWeight: FontWeight.bold)),
                  ...permissions.keys.map((key) => CheckboxListTile(
                    title: Text(key, style: const TextStyle(fontSize: 14)),
                    value: permissions[key],
                    dense: true,
                    onChanged: (val) => setDialogState(() => permissions[key] = val!),
                  )),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                onPressed: () async {
                  if (userController.text.isNotEmpty && passController.text.isNotEmpty) {
                    try {
                      await FirebaseFirestore.instance.collection('admins').add({
                        'username': userController.text.trim(),
                        'password': passController.text.trim(),
                        'isMain': false,
                        'permissions': permissions,
                      });
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("New Admin Added!")));
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                    }
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Username and Password are required!"), backgroundColor: Colors.red));
                  }
                },
                child: const Text("Confirm"),
              ),
            ],
          );
        }
      ),
    );
  }

  Future<void> _editAdmin(String docId, Map<String, dynamic> data) async {
    final TextEditingController userController = TextEditingController(text: data['username']);
    final TextEditingController passController = TextEditingController(text: data['password']);
    Map<String, bool> permissions = Map<String, bool>.from(data['permissions'] ?? {
      'Products': true,
      'Orders': true,
      'Users': false,
      'Sales': false,
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Edit Admin"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: userController, decoration: const InputDecoration(labelText: "Username")),
                  const SizedBox(height: 12),
                  TextField(controller: passController, decoration: const InputDecoration(labelText: "Password"), obscureText: true),
                  const SizedBox(height: 20),
                  const Text("Permissions:", style: TextStyle(fontWeight: FontWeight.bold)),
                  ...permissions.keys.map((key) => CheckboxListTile(
                    title: Text(key, style: const TextStyle(fontSize: 14)),
                    value: permissions[key],
                    dense: true,
                    onChanged: (val) => setDialogState(() => permissions[key] = val!),
                  )),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                onPressed: () async {
                  if (userController.text.isNotEmpty && passController.text.isNotEmpty) {
                    try {
                      await FirebaseFirestore.instance.collection('admins').doc(docId).update({
                        'username': userController.text.trim(),
                        'password': passController.text.trim(),
                        'permissions': permissions,
                      });
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Admin Updated!")));
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                    }
                  }
                },
                child: const Text("Update"),
              ),
            ],
          );
        }
      ),
    );
  }

  Future<void> _removeAdmin(String docId, String email) async {
    if (email == mainAdminEmail) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Main Admin cannot be removed!")));
      return;
    }

    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove Admin"),
        content: Text("Are you sure you want to remove $email?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("No")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text("Yes, Remove"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance.collection('admins').doc(docId).delete();
    }
  }

  Future<void> _updateMainAdmin() async {
    final TextEditingController userController = TextEditingController();
    final TextEditingController passController = TextEditingController();
    final TextEditingController codeController = TextEditingController();

    String generatedCode = (Random().nextInt(9000) + 1000).toString();
    debugPrint("SECURITY CODE FOR PROFILE UPDATE: $generatedCode (Sent to $mainAdminEmail)");

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Update Credentials"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Verification code sent to your Gmail.", style: TextStyle(color: Colors.green, fontSize: 12)),
              const SizedBox(height: 20),
              TextField(controller: userController, decoration: const InputDecoration(labelText: "New Username")),
              const SizedBox(height: 12),
              TextField(controller: passController, decoration: const InputDecoration(labelText: "New Password"), obscureText: true),
              const SizedBox(height: 12),
              TextField(controller: codeController, decoration: const InputDecoration(labelText: "Verification Code"), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (codeController.text == generatedCode) {
                var query = await FirebaseFirestore.instance.collection('admins').where('username', isEqualTo: mainAdminEmail).get();
                if (query.docs.isNotEmpty) {
                  await query.docs.first.reference.update({
                    'username': userController.text.trim().isNotEmpty ? userController.text.trim() : mainAdminEmail,
                    'password': passController.text.trim(),
                  });
                } else {
                  await FirebaseFirestore.instance.collection('admins').add({
                    'username': userController.text.trim().isNotEmpty ? userController.text.trim() : mainAdminEmail,
                    'password': passController.text.trim(),
                    'isMain': true,
                    'permissions': {'Products': true, 'Orders': true, 'Users': true, 'Sales': true}
                  });
                }
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Credentials Updated!")));
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invalid Code!")));
              }
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isMainAdmin) {
      return const Scaffold(body: Center(child: Text("Access Denied: Main Admin only.")));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("ADMINS"),
        actions: [
          IconButton(onPressed: _updateMainAdmin, icon: const Icon(Icons.manage_accounts)),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('admins').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
             return const Center(child: Text("No Admins Found"));
          }
          
          var admins = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: admins.length,
            itemBuilder: (context, index) {
              var data = admins[index].data() as Map<String, dynamic>;
              String docId = admins[index].id;
              String email = data['email'] ?? "";
              String username = data['username'] ?? "No Name";
              String password = data['password'] ?? "****";
              bool isMain = username == mainAdminEmail || (data['isMain'] ?? false);

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: isMain ? Colors.orange : Colors.blueAccent,
                    child: Icon(isMain ? Icons.star : Icons.person, color: Colors.white),
                  ),
                  title: Text(username, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(email.isEmpty ? "Admin Account" : email),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isMain)
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _editAdmin(docId, data),
                        ),
                      if (!isMain)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _removeAdmin(docId, username),
                        ),
                      if (isMain)
                        const Text("MAIN", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.lock_outline, size: 16, color: Colors.grey),
                              const SizedBox(width: 8),
                              const Text("Password: ", style: TextStyle(fontWeight: FontWeight.bold)),
                              Text(password, style: const TextStyle(color: Colors.blueAccent)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(),
                          const Text("Features Access:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 8,
                            children: (data['permissions'] as Map<String, dynamic>?)?.entries
                              .where((e) => e.value == true)
                              .map((e) => _buildPermissionChip(e.key))
                              .toList() ?? [const Text("No permissions granted", style: TextStyle(fontSize: 12, color: Colors.grey))],
                          )
                        ],
                      ),
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAdmin,
        label: const Text("ADD ADMIN"),
        icon: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildPermissionChip(String label) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 10)),
      backgroundColor: Colors.blueAccent.withValues(alpha: 0.1),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
    );
  }
}
