import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/tutorial_service.dart';
import '../../widgets/tutorial_overlay.dart';

class ViewOrdersPage extends StatefulWidget {
  const ViewOrdersPage({super.key});

  @override
  State<ViewOrdersPage> createState() => _ViewOrdersPageState();
}

class _ViewOrdersPageState extends State<ViewOrdersPage> {
  String? adminId;
  bool isSuperAdmin = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAdminStatus();
  }

  Future<void> _loadAdminStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      adminId = prefs.getString('adminDocId') ?? 'SUPER_ADMIN';
      isSuperAdmin = prefs.getBool('isMainAdmin') ?? false;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    Query query = FirebaseFirestore.instance.collection('orders');
    if (!isSuperAdmin) {
      query = query.where('adminIds', arrayContains: adminId);
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        title: const Text("ORDER PIPELINE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        centerTitle: true,
        elevation: 0,
      ),
      body: Stack(
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: query.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              
              var docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long_rounded, size: 80, color: Colors.grey.withOpacity(0.3)),
                      const SizedBox(height: 16),
                      const Text("No active orders", style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }

              var orders = docs.toList();
              orders.sort((a, b) {
                var aTime = (a.data() as Map<String, dynamic>)['createdAt'] ?? Timestamp.now();
                var bTime = (b.data() as Map<String, dynamic>)['createdAt'] ?? Timestamp.now();
                return bTime.compareTo(aTime);
              });

              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  var order = orders[index];
                  var data = order.data() as Map<String, dynamic>;
                  List allItems = data['items'] ?? [];
                  List itemsToShow = isSuperAdmin ? allItems : allItems.where((item) => item['adminId'] == adminId).toList();
                  if (itemsToShow.isEmpty) return const SizedBox.shrink();

                  String payStatus = data['paymentStatus'] ?? 'N/A';
                  double totalForAdmin = itemsToShow.fold(0.0, (sum, item) => sum + (double.tryParse(item['price'].toString()) ?? 0.0));

                  return Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 8))],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.blueAccent.withOpacity(0.05),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("ORDER #${order.id.substring(0, 8).toUpperCase()}", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.blueAccent, fontSize: 13)),
                                  Text(data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate().toString().substring(0, 10) : "", style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                ],
                              ),
                              _statusChip(payStatus),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(radius: 18, backgroundColor: Colors.blueAccent, child: Icon(Icons.person, color: Colors.white, size: 18)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(data['customerName'] ?? "Unknown", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                        Text(data['phone'] ?? "No phone", style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  IconButton(onPressed: () => _deleteOrder(context, order.id), icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20)),
                                ],
                              ),
                              const Divider(height: 32),
                              const Text("ITEMS ORDERED", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.grey, letterSpacing: 1)),
                              const SizedBox(height: 12),
                              ...itemsToShow.map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  children: [
                                    ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(item['imageUrl'], width: 45, height: 45, fit: BoxFit.cover)),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(item['title'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                                    Text("Rs. ${item['price']}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.blueAccent)),
                                  ],
                                ),
                              )),
                              const Divider(height: 32),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text("TOTAL EARNING", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                                  Text("Rs. ${isSuperAdmin ? data['totalAmount'] : totalForAdmin}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.blueAccent)),
                                ],
                              ),
                              if (isSuperAdmin && data['paymentScreenshot'] != null && data['paymentScreenshot'] != "") ...[
                                const SizedBox(height: 20),
                                OutlinedButton.icon(
                                  onPressed: () => _showImageDialog(context, data['paymentScreenshot']),
                                  icon: const Icon(Icons.receipt_rounded, size: 18),
                                  label: const Text("VIEW PAYMENT PROOF"),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 45), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                ),
                              ],
                              const SizedBox(height: 20),
                              if (isSuperAdmin) 
                              Row(
                                children: [
                                  if (payStatus == 'Pending Verification') ...[
                                    Expanded(child: ElevatedButton(onPressed: () => _verifyPayment(context, order.id), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text("APPROVE"))),
                                    const SizedBox(width: 10),
                                    Expanded(child: ElevatedButton(onPressed: () => _rejectPayment(context, order.id), style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text("REJECT"))),
                                  ],
                                  if (payStatus == 'Verified' && data['orderStatus'] != 'Confirmed')
                                    Expanded(child: ElevatedButton(onPressed: () => _confirmOrder(context, order.id), style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text("CONFIRM SHIPMENT"))),
                                ],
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
          TutorialOverlay(
            step: 13,
            text: "Final check! Manage orders and track payments here.",
            alignment: Alignment.center,
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String status) {
    Color color = Colors.orange;
    if (status == 'Verified' || status == 'Confirmed') color = Colors.green;
    if (status == 'Rejected') color = Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Text(status.toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 0.5)),
    );
  }

  void _showImageDialog(BuildContext context, String? url) {
    if (url == null || url == "") return;
    showDialog(context: context, builder: (context) => Dialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), child: Column(mainAxisSize: MainAxisSize.min, children: [ClipRRect(borderRadius: BorderRadius.circular(20), child: Image.network(url)), TextButton(onPressed: () => Navigator.pop(context), child: const Text("CLOSE"))])));
  }

  Future<void> _verifyPayment(BuildContext context, String orderId) async { await FirebaseFirestore.instance.collection('orders').doc(orderId).update({'paymentStatus': 'Verified', 'status': 'Accepted'}); }
  Future<void> _rejectPayment(BuildContext context, String orderId) async {
    final TextEditingController reasonController = TextEditingController();
    showDialog(context: context, builder: (context) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: const Text("Reject Payment"), content: TextField(controller: reasonController, decoration: const InputDecoration(labelText: "Reason")), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")), ElevatedButton(onPressed: () async { await FirebaseFirestore.instance.collection('orders').doc(orderId).update({'paymentStatus': 'Rejected', 'status': 'Rejected', 'rejectReason': reasonController.text.trim().isEmpty ? "Invalid Payment" : reasonController.text.trim()}); Navigator.pop(context); }, child: const Text("REJECT"))]));
  }
  Future<void> _confirmOrder(BuildContext context, String orderId) async { await FirebaseFirestore.instance.collection('orders').doc(orderId).update({'orderStatus': 'Confirmed'}); }
  Future<void> _deleteOrder(BuildContext context, String orderId) async { showDialog(context: context, builder: (context) => AlertDialog(title: const Text("Delete Order?"), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")), ElevatedButton(onPressed: () { FirebaseFirestore.instance.collection('orders').doc(orderId).delete(); Navigator.pop(context); }, style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: const Text("DELETE"))])); }
}
