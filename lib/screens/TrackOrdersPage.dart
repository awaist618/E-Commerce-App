import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TrackOrdersPage extends StatelessWidget {
  const TrackOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    User? user = FirebaseAuth.instance.currentUser;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (user == null) return const Scaffold(body: Center(child: Text("Please Login First")));

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      appBar: AppBar(
        title: const Text("MY ORDERS", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        backgroundColor: Colors.blueAccent,
        centerTitle: true,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), shape: BoxShape.circle),
                    child: Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.blueAccent.withOpacity(0.5)),
                  ),
                  const SizedBox(height: 20),
                  const Text("No orders found", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  Text("You haven't placed any orders yet.", style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            );
          }

          var docs = snapshot.data!.docs.toList();
          docs.sort((a, b) {
            var aData = a.data() as Map<String, dynamic>;
            var bData = b.data() as Map<String, dynamic>;
            Timestamp aTime = aData['createdAt'] ?? Timestamp.now();
            Timestamp bTime = bData['createdAt'] ?? Timestamp.now();
            return bTime.compareTo(aTime);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var order = docs[index];
              var data = order.data() as Map<String, dynamic>;
              String payStatus = data['paymentStatus'] ?? 'Pending Verification';
              String orderStatus = data['orderStatus'] ?? 'Pending';
              String? rejectReason = data['rejectReason'];
              Timestamp timestamp = data['createdAt'] ?? Timestamp.now();
              DateTime date = timestamp.toDate();
              
              return Card(
                margin: const EdgeInsets.only(bottom: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                elevation: 0,
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withOpacity(0.1),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("ORDER #${order.id.substring(0, 8).toUpperCase()}", 
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.blueAccent),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text("${date.day}/${date.month}/${date.year}", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _getStatusColor(orderStatus).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              orderStatus.toUpperCase(), 
                              style: TextStyle(color: _getStatusColor(orderStatus), fontWeight: FontWeight.bold, fontSize: 10),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTrackerRow("Order Placed", true, isDark),
                          _buildTrackerRow("Payment: $payStatus", payStatus == 'Verified', isDark, 
                            isError: payStatus == 'Rejected', 
                            trailing: payStatus == 'Rejected' ? Text(rejectReason ?? "Invalid Screenshot", style: const TextStyle(color: Colors.red, fontSize: 10)) : null
                          ),
                          _buildTrackerRow("Accepted by Admin", data['status'] == 'Accepted', isDark),
                          _buildTrackerRow("Out for Delivery", orderStatus == 'Confirmed', isDark, isLast: true),
                          
                          const Divider(height: 30),
                          
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Total Amount", style: TextStyle(fontWeight: FontWeight.w500)),
                              Text("Rs. ${data['totalAmount']}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.blueAccent)),
                            ],
                          ),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _confirmDelete(context, order.id),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                    side: const BorderSide(color: Colors.red),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text("CANCEL ORDER", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {},
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueAccent,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    elevation: 0,
                                  ),
                                  child: const Text("VIEW DETAILS", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                ),
                              ),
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
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return Colors.green;
      case 'pending': return Colors.orange;
      case 'rejected': return Colors.red;
      default: return Colors.blue;
    }
  }

  Widget _buildTrackerRow(String title, bool isDone, bool isDark, {bool isLast = false, bool isError = false, Widget? trailing}) {
    return Row(
      children: [
        Column(
          children: [
            Icon(
              isError ? Icons.cancel : (isDone ? Icons.check_circle : Icons.radio_button_unchecked), 
              color: isError ? Colors.red : (isDone ? Colors.green : Colors.grey[300]), 
              size: 20
            ),
            if (!isLast)
              Container(width: 2, height: 20, color: isDone ? Colors.green : Colors.grey[200]),
          ],
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title, 
                    style: TextStyle(
                      color: isError ? Colors.red : (isDone ? (isDark ? Colors.white : Colors.black) : Colors.grey), 
                      fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13
                    )
                  ),
                  if (trailing != null) ...[const SizedBox(width: 10), trailing],
                ],
              ),
              if (!isLast) const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, String orderId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Order?"),
        content: const Text("Are you sure you want to remove this order from your list?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("No")),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('orders').doc(orderId).delete();
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }
}
