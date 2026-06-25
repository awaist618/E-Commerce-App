import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ViewMessagesPage extends StatelessWidget {
  const ViewMessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        title: const Text("CUSTOMER MESSAGES", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        centerTitle: true,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('support_messages')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          
          var docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.mark_email_read_rounded, size: 80, color: Colors.grey.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  const Text("Inbox is empty", style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var data = docs[index].data() as Map<String, dynamic>;
              String docId = docs[index].id;
              Timestamp timestamp = data['createdAt'] ?? Timestamp.now();
              DateTime date = timestamp.toDate();
              String status = data['status'] ?? 'Unread';

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                elevation: 0,
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: status == 'Unread' ? Colors.blueAccent : Colors.grey,
                    child: Icon(status == 'Unread' ? Icons.mail : Icons.drafts, color: Colors.white, size: 20),
                  ),
                  title: Text(data['subject'] ?? 'No Subject', style: TextStyle(fontWeight: status == 'Unread' ? FontWeight.bold : FontWeight.normal)),
                  subtitle: Text(data['userEmail'] ?? 'Anonymous', style: const TextStyle(fontSize: 12)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => _confirmDelete(context, docId),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Received: ${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}", style: const TextStyle(color: Colors.grey, fontSize: 11)),
                              if (status == 'Unread')
                                TextButton(
                                  onPressed: () => FirebaseFirestore.instance.collection('support_messages').doc(docId).update({'status': 'Read'}),
                                  child: const Text("Mark as Read", style: TextStyle(fontSize: 12)),
                                ),
                            ],
                          ),
                          const Divider(),
                          const SizedBox(height: 10),
                          const Text("MESSAGE:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueAccent)),
                          const SizedBox(height: 8),
                          Text(data['message'] ?? '', style: const TextStyle(fontSize: 14, height: 1.5)),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _showReplyDialog(context, docId, data['userEmail']),
                              icon: const Icon(Icons.reply, size: 18),
                              label: const Text("SEND REPLY"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueAccent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showReplyDialog(BuildContext context, String docId, String? userEmail) {
    final TextEditingController replyController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Reply to ${userEmail ?? 'User'}"),
        content: TextField(
          controller: replyController,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: "Type your message here...",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          ElevatedButton(
            onPressed: () async {
              if (replyController.text.trim().isEmpty) return;
              await FirebaseFirestore.instance.collection('support_messages').doc(docId).update({
                'adminReply': replyController.text.trim(),
                'status': 'Replied',
                'repliedAt': Timestamp.now(),
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Reply sent!"), backgroundColor: Colors.green));
            },
            child: const Text("SEND"),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Message?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          ElevatedButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('support_messages').doc(docId).delete();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("DELETE"),
          ),
        ],
      ),
    );
  }
}
