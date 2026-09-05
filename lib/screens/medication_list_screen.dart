import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'add_medication_screen.dart';
import 'edit_medication_screen.dart';
import '../models/medication_model.dart';

class MedicationListScreen extends StatelessWidget {
  final String? patientId;

  const MedicationListScreen({super.key, this.patientId});

  // Navy Blue Theme Colors
  static const Color primaryNavy = Color(0xFF0F3866);
  static const Color accentBlue = Color(0xFF1E56A0);

  void updateDoseStatus(BuildContext context, String docId, int doseIndex, String status) async {
    try {
      await FirebaseFirestore.instance.collection('medications').doc(docId).set({
        'doseStatuses': {
          doseIndex.toString(): status
        },
        'lastUpdated': DateTime.now().toString(),
      }, SetOptions(merge: true));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Dose ${doseIndex + 1} marked as $status")),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void deleteMedication(BuildContext context, String docId) async {
    try {
      await FirebaseFirestore.instance.collection('medications').doc(docId).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Medication deleted")));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String targetUid = patientId ?? FirebaseAuth.instance.currentUser?.uid ?? '';
    final bool isCaregiverView = patientId != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text("Medication Reminders", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: primaryNavy,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: isCaregiverView
          ? null
          : FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddMedicationScreen()),
        ),
        backgroundColor: accentBlue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // TOP HEADER BANNER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(bottom: 24, left: 24, right: 24, top: 10),
            decoration: const BoxDecoration(
              color: primaryNavy,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Daily Routine", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                SizedBox(height: 6),
                Text("Manage your prescriptions and track every dose.", style: TextStyle(fontSize: 14, color: Colors.white70)),
              ],
            ),
          ),

          // MEDICATION LIST / EMPTY STATE
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('medications')
                  .where('userId', isEqualTo: targetUid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: primaryNavy));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.medical_information_outlined, size: 70, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          "No medications scheduled yet.",
                          style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    String docId = doc.id;

                    List<dynamic> times = data['reminderTimes'] ?? [];
                    Map<String, dynamic> doseStatuses = data['doseStatuses'] ?? {};
                    String diseaseName = data['diseaseName'] ?? 'General Care';

                    return Card(
                      elevation: 4,
                      shadowColor: Colors.black12,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: primaryNavy.withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.medication_liquid, color: primaryNavy),
                                    ),
                                    const SizedBox(width: 14),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          data['name'] ?? 'Unknown',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: primaryNavy,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          "For: $diseaseName",
                                          style: const TextStyle(
                                            color: accentBlue,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          "${data['dosage']} • ${data['frequency']}",
                                          style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (!isCaregiverView)
                                  PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        MedicationModel currentMed = MedicationModel(
                                          id: docId,
                                          userId: data['userId'] ?? '',
                                          name: data['name'] ?? '',
                                          dosage: data['dosage'] ?? '',
                                          diseaseName: diseaseName,
                                          frequency: data['frequency'] ?? 'Once a day',
                                          startDate: data['startDate'] ?? '',
                                          endDate: data['endDate'] ?? '',
                                          reminderTimes: times,
                                        );
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => EditMedicationScreen(medication: currentMed),
                                          ),
                                        );
                                      } else if (value == 'delete') {
                                        deleteMedication(context, docId);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(value: 'edit', child: Text("Edit")),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text("Delete", style: TextStyle(color: Colors.redAccent)),
                                      ),
                                    ],
                                  )
                              ],
                            ),
                            const Divider(height: 24),

                            ...List.generate(times.length, (doseIndex) {
                              String currentStatus = doseStatuses[doseIndex.toString()] ?? "Pending";
                              bool isLocked = currentStatus != "Pending";

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Dose ${doseIndex + 1} (${times[doseIndex]})",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: primaryNavy,
                                      ),
                                    ),
                                    isLocked
                                        ? Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: currentStatus == "Taken"
                                            ? Colors.green.withOpacity(0.12)
                                            : Colors.red.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        currentStatus,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: currentStatus == "Taken"
                                              ? Colors.green[700]
                                              : Colors.red[700],
                                        ),
                                      ),
                                    )
                                        : Row(
                                      children: [
                                        IconButton(
                                          onPressed: () => updateDoseStatus(context, docId, doseIndex, "Missed"),
                                          icon: const Icon(Icons.close, color: Colors.redAccent),
                                          tooltip: "Mark Missed",
                                          constraints: const BoxConstraints(),
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                        ),
                                        IconButton(
                                          onPressed: () => updateDoseStatus(context, docId, doseIndex, "Taken"),
                                          icon: const Icon(Icons.check, color: Colors.green),
                                          tooltip: "Mark Taken",
                                          constraints: const BoxConstraints(),
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                        ),
                                      ],
                                    )
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}