import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MeasurementTrackerScreen extends StatefulWidget {
  final String? patientId;

  const MeasurementTrackerScreen({super.key, this.patientId});

  @override
  State<MeasurementTrackerScreen> createState() => _MeasurementTrackerScreenState();
}

class _MeasurementTrackerScreenState extends State<MeasurementTrackerScreen> {
  String _selectedCategory = 'Blood Pressure';
  final List<String> _categories = ['Blood Pressure', 'Body Weight', 'Blood Sugar', 'Heart Rate'];

  final TextEditingController _systolicController = TextEditingController();
  final TextEditingController _diastolicController = TextEditingController();
  final TextEditingController _valueController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();

  bool _isSaving = false;
  static const Color primaryNavy = Color(0xFF0F3866);

  @override
  void dispose() {
    _systolicController.dispose();
    _diastolicController.dispose();
    _valueController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _recordMeasurement() async {
    final uid = widget.patientId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    String displayValue = '';
    String displayUnit = '';

    if (_selectedCategory == 'Blood Pressure') {
      final sys = _systolicController.text.trim();
      final dia = _diastolicController.text.trim();
      if (sys.isEmpty || dia.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter both Systolic and Diastolic values')),
        );
        return;
      }
      displayValue = '$sys/$dia';
      displayUnit = 'mmHg';
    } else {
      final val = _valueController.text.trim();
      if (val.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a measurement value')),
        );
        return;
      }
      displayValue = val;
      displayUnit = _unitController.text.trim().isEmpty ? 'kg' : _unitController.text.trim();
    }

    setState(() => _isSaving = true);

    try {
      final currentDate = DateTime.now().toString().substring(0, 10);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('measurements')
          .add({
        'userId': uid,
        'category': _selectedCategory,
        'type': _selectedCategory,
        'value': displayValue,
        'unit': displayUnit,
        'date': currentDate,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _systolicController.clear();
      _diastolicController.clear();
      _valueController.clear();
      _unitController.clear();

      if (mounted) {
        FocusScope.of(context).unfocus();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Measurement recorded successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving measurement: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.patientId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // DARK NAVY HEADER SECTION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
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
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        const Expanded(
                          child: Text(
                            'Health Tracker',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // CATEGORY FIELD
                    const Text(
                      'Category',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 50,
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCategory,
                          isExpanded: true,
                          dropdownColor: Colors.white,
                          style: const TextStyle(color: Colors.black87, fontSize: 15),
                          icon: const Icon(Icons.arrow_drop_down, color: primaryNavy),
                          items: _categories.map((cat) {
                            return DropdownMenuItem(value: cat, child: Text(cat));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedCategory = val);
                              FocusScope.of(context).unfocus();
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // DYNAMIC INPUT FIELDS
                    if (_selectedCategory == 'Blood Pressure') ...[
                      Row(
                        children: [
                          Expanded(
                            child: _buildInputBox(
                              controller: _systolicController,
                              label: 'Systolic',
                              isNumberOnly: true,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildInputBox(
                              controller: _diastolicController,
                              label: 'Diastolic',
                              isNumberOnly: true,
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: _buildInputBox(
                              controller: _valueController,
                              label: 'Value',
                              isNumberOnly: true,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildInputBox(
                              controller: _unitController,
                              label: 'Unit (e.g., kg, mg/dL)',
                              isNumberOnly: false,
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 24),

                    // RECORD MEASUREMENT BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _recordMeasurement,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: primaryNavy,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          elevation: 2,
                        ),
                        child: _isSaving
                            ? const CircularProgressIndicator(color: primaryNavy)
                            : const Text(
                          'Record Measurement',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // HISTORY TITLE
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  'History',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primaryNavy,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // HISTORY LIST
              _buildHistoryList(uid),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputBox({
    required TextEditingController controller,
    required String label,
    required bool isNumberOnly,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        Container(
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: controller,
            keyboardType: isNumberOnly ? TextInputType.number : TextInputType.text,
            style: const TextStyle(color: Colors.black87, fontSize: 15, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryList(String uid) {
    if (uid.isEmpty) {
      return const Center(child: Text("User not logged in"));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('measurements')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: primaryNavy));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(30.0),
            child: Center(
              child: Text(
                'No recorded measurements yet.',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ),
          );
        }

        final docs = snapshot.data!.docs;

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final String category = data['category'] ?? data['type'] ?? 'Measurement';
            final String value = data['value'] ?? '';
            final String unit = data['unit'] ?? '';
            final String date = data['date'] ?? '';

            final bool isBp = category.toLowerCase().contains('blood pressure');

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isBp ? Colors.red.withOpacity(0.1) : primaryNavy.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.show_chart,
                      color: isBp ? Colors.redAccent : primaryNavy,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '$value ',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isBp ? Colors.redAccent : Colors.black87,
                                ),
                              ),
                              TextSpan(
                                text: unit,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isBp ? Colors.redAccent : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          category,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    date,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}