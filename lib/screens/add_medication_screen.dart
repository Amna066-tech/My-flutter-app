import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/medication_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class AddMedicationScreen extends StatefulWidget {
  final String? patientId;

  const AddMedicationScreen({super.key, this.patientId});

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _diseaseController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();

  String _selectedFrequency = "Once a day";
  int _doseCount = 1;
  List<TimeOfDay?> _selectedTimes = [null];

  bool _isLoading = false;

  // Navy Theme Palette
  static const Color primaryNavy = Color(0xFF0F3866);
  static const Color accentBlue = Color(0xFF1E56A0);

  @override
  void initState() {
    super.initState();
    NotificationService().requestPermission();
  }

  void _updateFrequency(String? newFrequency) {
    if (newFrequency == null) return;
    setState(() {
      _selectedFrequency = newFrequency;
      if (newFrequency == "Once a day") {
        _doseCount = 1;
      } else if (newFrequency == "Twice a day") {
        _doseCount = 2;
      } else if (newFrequency == "3 times a day") {
        _doseCount = 3;
      }

      List<TimeOfDay?> newTimes = List.generate(_doseCount, (index) => null);
      for (int i = 0; i < _doseCount && i < _selectedTimes.length; i++) {
        newTimes[i] = _selectedTimes[i];
      }
      _selectedTimes = newTimes;
    });
  }

  Future<void> _selectTime(BuildContext context, int index) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: primaryNavy,
              onPrimary: Colors.white,
              onSurface: primaryNavy,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTimes[index] = picked;
      });
    }
  }

  void saveMedication() async {
    final String medName = _nameController.text.trim();
    final String disease = _diseaseController.text.trim();
    final String stockText = _stockController.text.trim();

    if (medName.isEmpty || disease.isEmpty || _selectedTimes.contains(null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Name, Condition/Disease and ALL Reminder Times are required!"),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    List<String> formattedTimes =
    _selectedTimes.map((time) => time!.format(context)).toList();
    final String targetUid =
        widget.patientId ?? FirebaseAuth.instance.currentUser?.uid ?? '';
    final int? stockCount = int.tryParse(stockText);

    try {
      // 1. QUERY BOTH POTENTIAL COLLECTIONS TO ENSURE ALL EXISTING MEDICATIONS ARE CHECKED
      final subColQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(targetUid)
          .collection('medications')
          .get();

      final topColQuery = await FirebaseFirestore.instance
          .collection('medications')
          .where('userId', isEqualTo: targetUid)
          .get();

      List<QueryDocumentSnapshot> allDocs = [
        ...subColQuery.docs,
        ...topColQuery.docs,
      ];

      bool isDuplicate = false;

      for (var doc in allDocs) {
        final data = doc.data() as Map<String, dynamic>;

        final String existingName = (data['name'] ?? data['medicineName'] ?? '')
            .toString()
            .trim();

        if (existingName.toLowerCase() == medName.toLowerCase()) {
          List<dynamic> existingTimes = data['reminderTimes'] ?? [];

          if (data['time'] != null) {
            existingTimes.add(data['time']);
          }

          for (String newTime in formattedTimes) {
            if (existingTimes.contains(newTime)) {
              isDuplicate = true;
              break;
            }
          }
        }
        if (isDuplicate) break;
      }

      // 2. SHOW BOTTOM TOAST MESSAGE IF DUPLICATE MEDICATION IS FOUND
      if (isDuplicate) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "This medicine is already entered at this time",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              backgroundColor: Colors.black87,
              behavior: SnackBarBehavior.fixed,
              duration: Duration(seconds: 3),
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      // 3. PROCEED TO SAVE MEDICATION AND SET NOTIFICATION ALARMS
      MedicationModel newMed = MedicationModel(
        id: '',
        userId: targetUid,
        name: medName,
        dosage: _dosageController.text.trim(),
        diseaseName: disease,
        frequency: _selectedFrequency,
        startDate: DateTime.now().toString().substring(0, 10),
        endDate: "Ongoing",
        reminderTimes: formattedTimes,
        stock: stockCount, // Added stock count
      );

      String res = await DatabaseService().addMedication(newMed);

      if (res == "success") {
        try {
          for (int i = 0; i < _selectedTimes.length; i++) {
            final time = _selectedTimes[i]!;
            final now = DateTime.now();
            DateTime scheduledDate =
            DateTime(now.year, now.month, now.day, time.hour, time.minute);

            if (scheduledDate.isBefore(now)) {
              scheduledDate = scheduledDate.add(const Duration(days: 1));
            }

            int notificationId =
                scheduledDate.millisecondsSinceEpoch.remainder(100000) + i;

            await NotificationService().scheduleNotification(
              id: notificationId,
              title: "Time for Dose ${i + 1} of $medName!",
              body: "Please take ${_dosageController.text}.",
              scheduledTime: scheduledDate,
            );
          }

          if (mounted) {
            // Optional low stock alert notice when stock is 5 or below
            if (stockCount != null && stockCount <= 5) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Medication saved! Low stock alert: $stockCount left."),
                  backgroundColor: Colors.orange,
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Medication & Alarms saved successfully!"),
                  backgroundColor: Colors.green,
                ),
              );
            }
            Navigator.pop(context);
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Saved to DB, but Alarm failed: $e")),
            );
            Navigator.pop(context);
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res)));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error checking duplicates: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _diseaseController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text(
          "Add Medication",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryNavy,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // HEADER BANNER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(bottom: 30, left: 24, right: 24, top: 10),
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
                  Text(
                    "New Prescription",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Set up medication and exact alarms.",
                    style: TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                ],
              ),
            ),

            // INPUT FORM CARD
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Card(
                elevation: 6,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Medicine Name
                      _buildInputField(
                        controller: _nameController,
                        label: "Medicine Name",
                        hint: "e.g., Panadol",
                        icon: Icons.medical_services_outlined,
                      ),
                      const SizedBox(height: 16),

                      // Dosage
                      _buildInputField(
                        controller: _dosageController,
                        label: "Dosage",
                        hint: "e.g., 1 Pill, 50mg",
                        icon: Icons.vaccines_outlined,
                      ),
                      const SizedBox(height: 16),

                      // Frequency Dropdown
                      DropdownButtonFormField<String>(
                        decoration: InputDecoration(
                          labelText: "Frequency",
                          prefixIcon: const Icon(Icons.update, color: primaryNavy),
                          filled: true,
                          fillColor: const Color(0xFFF4F6F8),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: primaryNavy, width: 2),
                          ),
                        ),
                        value: _selectedFrequency,
                        items: ['Once a day', 'Twice a day', '3 times a day']
                            .map((freq) => DropdownMenuItem(value: freq, child: Text(freq)))
                            .toList(),
                        onChanged: _updateFrequency,
                      ),
                      const SizedBox(height: 16),

                      // Disease / Condition
                      _buildInputField(
                        controller: _diseaseController,
                        label: "Health Condition / Disease",
                        hint: "e.g., Blood Pressure, Headache",
                        icon: Icons.health_and_safety_outlined,
                      ),
                      const SizedBox(height: 16),

                      // Stock (Optional Field)
                      _buildInputField(
                        controller: _stockController,
                        label: "Stock (Optional)",
                        hint: "e.g., 20 pills",
                        icon: Icons.inventory_2_outlined,
                        keyboardType: TextInputType.number,
                      ),

                      const SizedBox(height: 28),
                      const Text(
                        "Reminder Times",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: primaryNavy,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Time Selectors
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _doseCount,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: InkWell(
                              onTap: () => _selectTime(context, index),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 16, horizontal: 16),
                                decoration: BoxDecoration(
                                  color: primaryNavy.withOpacity(0.05),
                                  border: Border.all(
                                      color: primaryNavy.withOpacity(0.2)),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.alarm,
                                        color: primaryNavy,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        _selectedTimes[index] == null
                                            ? "Tap to select Time for Dose ${index + 1}"
                                            : "Dose ${index + 1}: ${_selectedTimes[index]!.format(context)}",
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: _selectedTimes[index] == null
                                              ? FontWeight.normal
                                              : FontWeight.bold,
                                          color: _selectedTimes[index] == null
                                              ? Colors.grey[600]
                                              : primaryNavy,
                                        ),
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right,
                                        color: Colors.grey),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 32),

                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : saveMedication,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text(
                            'SAVE MEDICATION',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: primaryNavy),
        filled: true,
        fillColor: const Color(0xFFF4F6F8),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryNavy, width: 2),
        ),
      ),
    );
  }
}