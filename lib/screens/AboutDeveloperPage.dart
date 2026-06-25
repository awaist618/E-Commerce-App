import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutDeveloperPage extends StatelessWidget {
  const AboutDeveloperPage({super.key});

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      appBar: AppBar(
        title: const Text("ABOUT DEVELOPER", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(bottom: 40, top: 20),
              decoration: const BoxDecoration(
                color: Colors.blueAccent,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(50),
                  bottomRight: Radius.circular(50),
                ),
              ),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, size: 80, color: Colors.blueAccent),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    "Awais Tariq",
                    style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "Flutter Developer & Cybersecurity Enthusiast",
                    style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(25.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle("About Me"),
                  const SizedBox(height: 10),
                  _buildContentCard(
                    context,
                    "Hi, I'm Awais Tariq, a passionate Flutter developer and cybersecurity enthusiast. I created ShopSphere to provide a simple, fast, and user-friendly online shopping experience. I enjoy building modern mobile applications, learning new technologies, and continuously improving my development skills.",
                  ),
                  const SizedBox(height: 20),
                  _buildContentCard(
                    context,
                    "Thank you for using ShopSphere. Your support motivates me to create better apps and deliver great user experiences.",
                  ),
                  
                  const SizedBox(height: 30),
                  _buildSectionTitle("Quick Info"),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                    ),
                    child: Column(
                      children: [
                        _buildInfoRow(Icons.person_outline, "Developer", "Awais Tariq"),
                        const Divider(height: 30),
                        _buildInfoRow(Icons.code, "Role", "Flutter Developer"),
                        const Divider(height: 30),
                        _buildInfoRow(Icons.apps, "App", "ShopSphere"),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),
                  _buildSectionTitle("Connect With Me"),
                  const SizedBox(height: 15),
                  _buildContentCard(
                    context,
                    "I'm always open to discussing new projects, creative ideas or opportunities to be part of your visions. Feel free to connect with me.",
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueAccent, letterSpacing: 1),
    );
  }

  Widget _buildContentCard(BuildContext context, String text) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15, 
          height: 1.6, 
          color: isDark ? Colors.white.withOpacity(0.8) : Colors.black87
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.blueAccent, size: 22),
        const SizedBox(width: 15),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        const Spacer(),
        Flexible(
          child: Text(
            value, 
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildContactCard(BuildContext context, {required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: isDark ? Colors.white10 : Colors.grey[200]!),
      ),
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: Colors.blueAccent),
        title: Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
        subtitle: Text(subtitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        trailing: const Icon(Icons.open_in_new, size: 16, color: Colors.grey),
      ),
    );
  }
}
