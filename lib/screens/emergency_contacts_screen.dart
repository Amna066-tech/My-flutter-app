import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() => _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();

  // 1. DEFAULT PERMANENT HELPLINES
  final List<Map<String, String>> _defaultContacts = const [
    {
      'name': 'ambulance',
      'phone': '1122',
      'role': 'Rescue 1122 Emergency',
    },

  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  // FUNCTION TO OPEN PHONE DIALER KEYPAD
  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        // Direct launch fallback
        await launchUrl(launchUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Could not open dialer for $phoneNumber")),
        );
      }
    }
  }

  // 2. SHOW BOTTOM SHEET OPTIONS
  void _showAddOptionsSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.brown.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.badge_outlined, color: Colors.brown.shade700),
                  ),
                  title: const Text(
                    "Select from Contacts",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _showAddContactDialog();
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.brown.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.edit_outlined, color: Colors.brown.shade700),
                  ),
                  title: const Text(
                    "Add Manually",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _showAddContactDialog();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 3. DIALOG FOR ADDING CUSTOM CONTACT
  void _showAddContactDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Add Custom Contact", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: "Contact Name",
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: "Phone Number",
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _roleController,
              decoration: const InputDecoration(
                labelText: "Role (e.g. Doctor, Family)",
                prefixIcon: Icon(Icons.badge),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F3866),
            ),
            onPressed: () async {
              String name = _nameController.text.trim();
              String phone = _phoneController.text.trim();
              String role = _roleController.text.trim();
              String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

              if (name.isEmpty || phone.isEmpty) return;

              await FirebaseFirestore.instance.collection('emergency_contacts').add({
                'userId': uid,
                'name': name,
                'phone': phone,
                'role': role.isEmpty ? 'Custom Helper' : role,
                'createdAt': FieldValue.serverTimestamp(),
              });

              _nameController.clear();
              _phoneController.clear();
              _roleController.clear();
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Save", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // 4. DELETE CUSTOM CONTACT FROM FIRESTORE
  Future<void> _deleteContact(String docId) async {
    try {
      await FirebaseFirestore.instance.collection('emergency_contacts').doc(docId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Contact deleted")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error deleting: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFF6E7883),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF0F3866),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Emergency Contacts",
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w500),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('emergency_contacts')
            .where('userId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          List<QueryDocumentSnapshot> customDocs = [];
          if (snapshot.hasData) {
            customDocs = snapshot.data!.docs;
          }

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            children: [
              // DEFAULT HELPLINES (PERMANENT)
              ..._defaultContacts.map((contact) => _buildContactTile(
                name: contact['name']!,
                phone: contact['phone']!,
                isDefault: true,
              )),

              // CUSTOM USER CONTACTS FROM FIRESTORE
              ...customDocs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return _buildContactTile(
                  name: data['name'] ?? '',
                  phone: data['phone'] ?? '',
                  isDefault: false,
                  docId: doc.id,
                );
              }),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0F3866),
        onPressed: _showAddOptionsSheet,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // 5. REUSABLE CONTACT LIST ITEM
  Widget _buildContactTile({
    required String name,
    required String phone,
    required bool isDefault,
    String? docId,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          // RED CALL ICON (Triggers native phone dialer)
          IconButton(
            icon: const Icon(Icons.call, color: Color(0xFFB71C1C), size: 28),
            onPressed: () => _makePhoneCall(phone),
          ),
          const SizedBox(width: 12),

          // NAME AND PHONE NUMBER
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  phone,
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),

          // TRASH DELETE BUTTON
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: isDefault ? Colors.grey.shade500 : Colors.grey.shade400,
              size: 26,
            ),
            onPressed: isDefault
                ? () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Default emergency numbers cannot be deleted."),
                ),
              );
            }
                : () => _deleteContact(docId!),
          ),
        ],
      ),
    );
  }
}