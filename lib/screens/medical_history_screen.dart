import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rxdart/rxdart.dart';

class MedicalHistoryScreen extends StatefulWidget {
  final String? patientId;

  const MedicalHistoryScreen({super.key, this.patientId});

  @override
  State<MedicalHistoryScreen> createState() => _MedicalHistoryScreenState();
}

class _MedicalHistoryScreenState extends State<MedicalHistoryScreen> {
  int _selectedTabIndex = 0; // 0: Active Routine, 1: All Records

  static const Color primaryNavy = Color(0xFF0F3866);
  static const Color accentBlue = Color(0xFF1E56A0);

  String get currentUid =>
      widget.patientId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  Stream<List<Map<String, dynamic>>> _getCollectionStream(
      String collectionName, String recordType) {
    final uid = currentUid;
    if (uid.isEmpty) return Stream.value([]);

    // Query 1: User Subcollection -> users/{uid}/{collectionName}
    Stream<List<Map<String, dynamic>>> subCollectionStream = FirebaseFirestore
        .instance
        .collection('users')
        .doc(uid)
        .collection(collectionName)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
      var data = doc.data();
      data['recordType'] = recordType;
      data['id'] = doc.id;
      return data;
    }).toList());

    // Query 2: Root Collection -> {collectionName} where userId == uid
    Stream<List<Map<String, dynamic>>> rootCollectionStream = FirebaseFirestore
        .instance
        .collection(collectionName)
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
      var data = doc.data();
      data['recordType'] = recordType;
      data['id'] = doc.id;
      return data;
    }).toList());

    // Combine both queries for this collection type
    return Rx.combineLatest2<List<Map<String, dynamic>>,
        List<Map<String, dynamic>>, List<Map<String, dynamic>>>(
      subCollectionStream,
      rootCollectionStream,
          (subData, rootData) {
        final Map<String, Map<String, dynamic>> uniqueDocs = {};
        for (var doc in [...subData, ...rootData]) {
          uniqueDocs[doc['id']] = doc;
        }
        return uniqueDocs.values.toList();
      },
    );
  }

  Stream<List<Map<String, dynamic>>> _getAllHistoryStream() {
    return Rx.combineLatest4<
        List<Map<String, dynamic>>,
        List<Map<String, dynamic>>,
        List<Map<String, dynamic>>,
        List<Map<String, dynamic>>,
        List<Map<String, dynamic>>>(
      _getCollectionStream('medications', 'medication'),
      _getCollectionStream('measurements', 'measurement'),
      _getCollectionStream('activities', 'activity'),
      _getCollectionStream('appointments', 'appointment'),
          (meds, measurements, activities, appointments) {
        List<Map<String, dynamic>> combined = [
          ...meds,
          ...measurements,
          ...activities,
          ...appointments,
        ];

        // Sort records descending
        combined.sort((a, b) {
          String dateA = a['date'] ??
              a['startDate'] ??
              a['createdAt']?.toString() ??
              '';
          String dateB = b['date'] ??
              b['startDate'] ??
              b['createdAt']?.toString() ??
              '';
          return dateB.compareTo(dateA);
        });

        return combined;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text(
          "Medical History",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryNavy,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // HEADER & TAB BAR
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(
                bottom: 20, left: 20, right: 20, top: 10),
            decoration: const BoxDecoration(
              color: primaryNavy,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Past Prescriptions & Records",
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 45,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedTabIndex = 0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _selectedTabIndex == 0
                                  ? accentBlue
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              "Active Routine",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedTabIndex = 1),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _selectedTabIndex == 1
                                  ? accentBlue
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              "All Records",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // RECORD LIST DISPLAY
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _getAllHistoryStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(color: primaryNavy));
                }

                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                List<Map<String, dynamic>> records = snapshot.data ?? [];

                // Filter for "Active Routine" tab if selected
                if (_selectedTabIndex == 0) {
                  records = records.where((item) {
                    final status =
                    (item['status'] ?? 'active').toString().toLowerCase();
                    return status == 'active' || status == 'pending';
                  }).toList();
                }

                if (records.isEmpty) {
                  return const Center(
                    child: Text(
                      "No records or reminders found.",
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: records.length,
                  itemBuilder: (context, index) =>
                      _buildHistoryCard(records[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> item) {
    final String type = item['recordType'] ?? 'medication';
    switch (type) {
      case 'medication':
        return _buildMedicationCard(item);
      case 'measurement':
        return _buildMeasurementCard(item);
      case 'activity':
        return _buildActivityCard(item);
      case 'appointment':
        return _buildAppointmentCard(item);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildMedicationCard(Map<String, dynamic> item) {
    final times = (item['reminderTimes'] as List<dynamic>?)?.join(', ') ??
        item['time'] ??
        'N/A';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: primaryNavy.withValues(alpha: 0.1),
                  child:
                  const Icon(Icons.medical_services, color: primaryNavy),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['name'] ?? item['medicineName'] ?? 'Medication',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primaryNavy),
                      ),
                      Text("Condition: ${item['diseaseName'] ?? 'General'}",
                          style:
                          const TextStyle(color: accentBlue, fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Text("Active",
                      style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoColumn("Dosage", item['dosage'] ?? '1'),
                _buildInfoColumn("Frequency", item['frequency'] ?? 'Daily'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoColumn("Reminder Times", times),
                _buildInfoColumn("Started", item['startDate'] ?? 'N/A'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeasurementCard(Map<String, dynamic> item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.orange.withValues(alpha: 0.1),
              child: const Icon(Icons.monitor_heart, color: Colors.orange),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['type'] ?? item['name'] ?? 'Measurement',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryNavy),
                  ),
                  const SizedBox(height: 4),
                  Text(
                      "Value: ${item['value'] ?? item['measurement']} ${item['unit'] ?? ''}",
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(
                      "Logged: ${item['date'] ?? item['startDate'] ?? ''} ${item['time'] ?? ''}",
                      style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12)),
              child: const Text("Measurement",
                  style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.purple.withValues(alpha: 0.1),
              child: const Icon(Icons.directions_run, color: Colors.purple),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['type'] ?? item['name'] ?? 'Activity',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryNavy),
                  ),
                  const SizedBox(height: 4),
                  Text(
                      "Details: ${item['value'] ?? item['duration'] ?? 'Scheduled'}",
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  Text("Scheduled: ${item['date'] ?? item['startDate'] ?? ''}",
                      style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12)),
              child: const Text("Activity",
                  style: TextStyle(
                      color: Colors.purple,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(Map<String, dynamic> item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.teal.withValues(alpha: 0.1),
              child: const Icon(Icons.calendar_month, color: Colors.teal),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['doctorName'] ?? item['title'] ?? 'Appointment',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryNavy),
                  ),
                  const SizedBox(height: 4),
                  Text("Location: ${item['location'] ?? 'Clinic'}",
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                  Text("Date: ${item['date'] ?? ''} at ${item['time'] ?? ''}",
                      style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12)),
              child: const Text("Appointment",
                  style: TextStyle(
                      color: Colors.teal,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoColumn(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: primaryNavy)),
      ],
    );
  }
}