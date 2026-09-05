import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/measurement_model.dart';
import '../services/database_service.dart';

class AddMeasurementScreen extends StatefulWidget {
  final String? patientId;

  const AddMeasurementScreen({super.key, this.patientId});

  @override
  State<AddMeasurementScreen> createState() => _AddMeasurementScreenState();
}

class _AddMeasurementScreenState extends State<AddMeasurementScreen> {
  final TextEditingController _typeController = TextEditingController();
  final TextEditingController _valueController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();

  TimeOfDay? _selectedTime;
  bool _isLoading = false;

  // Navy Theme Palette
  static const Color primaryNavy = Color(0xFF0F3866);
  static const Color accentBlue = Color(0xFF1E56A0);

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void saveMeasurement() async {
    final String type = _typeController.text.trim();
    final String value = _valueController.text.trim();
    final String unit = _unitController.text.trim();

    // STRICT VALIDATION: Require Type, Value, Unit, AND Time selection
    if (type.isEmpty || value.isEmpty || unit.isEmpty || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You must fill all fields and select a reminder time before continuing!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String targetUid =
          widget.patientId ?? FirebaseAuth.instance.currentUser?.uid ?? '';
      final String currentDate = DateTime.now().toString().substring(0, 10);
      final String formattedTime = _selectedTime!.format(context);

      final subColQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(targetUid)
          .collection('measurements')
          .get();

      final topColQuery = await FirebaseFirestore.instance
          .collection('measurements')
          .where('userId', isEqualTo: targetUid)
          .get();

      List<QueryDocumentSnapshot> allDocs = [
        ...subColQuery.docs,
        ...topColQuery.docs,
      ];

      bool isDuplicate = false;

      for (var doc in allDocs) {
        final data = doc.data() as Map<String, dynamic>;
        final String existingType = (data['type'] ?? '').toString().trim();
        final String existingDate = (data['date'] ?? '').toString().trim();
        final String existingTime = (data['time'] ?? '').toString().trim();

        if (existingType.toLowerCase() == type.toLowerCase() &&
            existingDate == currentDate &&
            existingTime == formattedTime) {
          isDuplicate = true;
          break;
        }
      }

      if (isDuplicate) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "This measurement is already entered at this time",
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

      MeasurementModel newMeasurement = MeasurementModel(
        id: '',
        userId: targetUid,
        type: type,
        value: value,
        unit: unit,
        date: currentDate,
        time: formattedTime,
      );

      String res = await DatabaseService().addMeasurement(newMeasurement);

      if (res == "success") {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Measurement saved successfully!"),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res)),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _typeController.dispose();
    _valueController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text(
          "Log Vitals",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryNavy,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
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
                    "Track Your Health",
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Log daily vitals to keep a history of progress.",
                    style: TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Card(
                elevation: 8,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "New Measurement",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryNavy),
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        controller: _typeController,
                        label: "Measurement Type *",
                        hint: "e.g., Blood Pressure, Weight, Sugar",
                        icon: Icons.monitor_heart_outlined,
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        controller: _valueController,
                        label: "Value *",
                        hint: "e.g., 120/80, 70.5, 95",
                        icon: Icons.calculate_outlined,
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        controller: _unitController,
                        label: "Unit *",
                        hint: "e.g., mmHg, kg, mg/dL",
                        icon: Icons.straighten,
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: _pickTime,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _selectedTime != null ? accentBlue : Colors.grey.shade400,
                              width: _selectedTime != null ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time, color: accentBlue),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _selectedTime == null
                                      ? "Select Reminder Time *"
                                      : "Reminder Time: ${_selectedTime!.format(context)}",
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: _selectedTime == null ? Colors.grey[700] : primaryNavy,
                                    fontWeight: _selectedTime == null ? FontWeight.normal : FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (_selectedTime != null)
                                IconButton(
                                  icon: const Icon(Icons.clear, size: 20, color: Colors.grey),
                                  onPressed: () {
                                    setState(() {
                                      _selectedTime = null;
                                    });
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : saveMeasurement,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 2,
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text(
                            'SAVE MEASUREMENT',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2),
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
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: primaryNavy),
        hintText: hint,
        prefixIcon: Icon(icon, color: accentBlue),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentBlue, width: 2),
        ),
      ),
    );
  }
}