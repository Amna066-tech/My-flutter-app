import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MedicalProfessionalScreen extends StatefulWidget {
  const MedicalProfessionalScreen({super.key});

  @override
  State<MedicalProfessionalScreen> createState() => _MedicalProfessionalScreenState();
}

class _MedicalProfessionalScreenState extends State<MedicalProfessionalScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _activeTabIndex = 0;

  // Controllers for the doctor request form
  final TextEditingController _doctorEmailController = TextEditingController();
  final TextEditingController _doctorNameController = TextEditingController();
  final TextEditingController _specialtyController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();

  // Controllers for the caregiver request form
  final TextEditingController _caregiverEmailController = TextEditingController();
  final TextEditingController _caregiverNameController = TextEditingController();

  // Caregiver relationship options
  String _selectedRelationship = 'Family Member';
  final List<String> _relationshipOptions = ['Family Member', 'Friend', 'Other'];

  bool _isSubmitting = false;

  // Navy Theme Palette
  static const Color primaryNavy = Color(0xFF0F3866);
  static const Color accentBlue = Color(0xFF1E56A0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _activeTabIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _doctorEmailController.dispose();
    _doctorNameController.dispose();
    _specialtyController.dispose();
    _reasonController.dispose();
    _caregiverEmailController.dispose();
    _caregiverNameController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<String> _getPatientName(String uid) async {
    DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (userDoc.exists) {
      return (userDoc.data() as Map<String, dynamic>)['name'] ?? 'Patient User';
    }
    return "Patient User";
  }

  void _submitDoctorRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    final docEmail = _doctorEmailController.text.trim().toLowerCase();
    final docName = _doctorNameController.text.trim();
    final specialty = _specialtyController.text.trim();
    final reason = _reasonController.text.trim();

    if (user == null || docEmail.isEmpty || docName.isEmpty || specialty.isEmpty || reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      String actualName = await _getPatientName(user.uid);
      await FirebaseFirestore.instance.collection('connection_requests').add({
        'patientId': user.uid,
        'patientName': actualName,
        'patientEmail': user.email?.toLowerCase(),
        'doctorEmail': docEmail,
        'doctorName': docName,
        'specialty': specialty,
        'reason': reason,
        'status': 'pending',
        'recommendations': '',
        'suggestCaregiver': false,
        'timestamp': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Request sent to Dr. $docName")));
        _doctorEmailController.clear();
        _doctorNameController.clear();
        _specialtyController.clear();
        _reasonController.clear();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _submitCaregiverRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    final cgEmail = _caregiverEmailController.text.trim().toLowerCase();
    final cgName = _caregiverNameController.text.trim();

    if (user == null || cgEmail.isEmpty || cgName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      String actualName = await _getPatientName(user.uid);
      await FirebaseFirestore.instance.collection('caregiver_requests').add({
        'patientId': user.uid,
        'patientName': actualName,
        'patientEmail': user.email?.toLowerCase(),
        'caregiverEmail': cgEmail,
        'caregiverName': cgName,
        'relationship': _selectedRelationship,
        'status': 'pending',
        'timestamp': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Request sent to Caregiver $cgName")));
        _caregiverEmailController.clear();
        _caregiverNameController.clear();
        setState(() {
          _selectedRelationship = 'Family Member';
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showAddAppointmentDialog() {
    final nameCtrl = TextEditingController();
    final specialtyCtrl = TextEditingController();
    final dateCtrl = TextEditingController();
    final timeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text("Schedule Appointment", style: TextStyle(fontWeight: FontWeight.bold, color: primaryNavy)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTextField(nameCtrl, "Doctor's Name", Icons.person),
                const SizedBox(height: 10),
                _buildTextField(specialtyCtrl, "Specialty / Reason", Icons.medical_services),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: "Select Date",
                    labelStyle: const TextStyle(color: primaryNavy),
                    prefixIcon: const Icon(Icons.calendar_today, color: accentBlue),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: accentBlue, width: 2),
                    ),
                  ),
                  onTap: () async {
                    DateTime? pickedDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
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
                    if (pickedDate != null) {
                      dateCtrl.text = "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: timeCtrl,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: "Select Time",
                    labelStyle: const TextStyle(color: primaryNavy),
                    prefixIcon: const Icon(Icons.access_time, color: accentBlue),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: accentBlue, width: 2),
                    ),
                  ),
                  onTap: () async {
                    TimeOfDay? pickedTime = await showTimePicker(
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
                    if (pickedTime != null) {
                      timeCtrl.text = pickedTime.format(context);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: accentBlue),
              onPressed: () async {
                final user = FirebaseAuth.instance.currentUser;
                if (user == null || nameCtrl.text.isEmpty || dateCtrl.text.isEmpty || timeCtrl.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all required fields")));
                  return;
                }

                await FirebaseFirestore.instance.collection('appointments').add({
                  'patientId': user.uid,
                  'doctorName': nameCtrl.text.trim(),
                  'specialty': specialtyCtrl.text.trim(),
                  'date': dateCtrl.text.trim(),
                  'time': timeCtrl.text.trim(),
                  'createdAt': FieldValue.serverTimestamp(),
                });

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Appointment added successfully!")));
                }
              },
              child: const Text("Save", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userEmail = user?.email?.toLowerCase() ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: primaryNavy,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Medical Directory", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: false,
          tabs: const [
            Tab(icon: Icon(Icons.medical_services), text: "Doctor"),
            Tab(icon: Icon(Icons.person_add), text: "Caregiver"),
            Tab(icon: Icon(Icons.calendar_month), text: "Appointments"),
          ],
        ),
      ),
      floatingActionButton: _activeTabIndex == 2
          ? FloatingActionButton(
        backgroundColor: accentBlue,
        onPressed: _showAddAppointmentDialog,
        child: const Icon(Icons.add, color: Colors.white),
      )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: Doctor Request & Responses List
          SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Request Doctor Connection", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryNavy)),
                const SizedBox(height: 16),
                _buildTextField(_doctorNameController, "Doctor's Name", Icons.person),
                const SizedBox(height: 12),
                _buildTextField(_doctorEmailController, "Doctor's Email", Icons.email, keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 12),
                _buildTextField(_specialtyController, "Specialty", Icons.badge),
                const SizedBox(height: 12),
                _buildTextField(_reasonController, "Reason/Symptoms", Icons.description, maxLines: 3),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isSubmitting ? null : _submitDoctorRequest,
                    child: _isSubmitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Send Request", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 32),
                const Divider(thickness: 1.2),
                const SizedBox(height: 16),
                const Text(
                  "Sent Requests & Responses",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryNavy),
                ),
                const SizedBox(height: 12),

                // STREAM BUILDER FOR DOCTOR RESPONSES
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('connection_requests')
                      .where('patientEmail', isEqualTo: userEmail)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: accentBlue));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text("No connection requests submitted yet.", style: TextStyle(color: Colors.grey)),
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        final data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                        final docName = data['doctorName'] ?? 'Doctor';
                        final status = data['status'] ?? 'pending';
                        final recommendations = data['recommendations'] ?? '';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            title: Text("Dr. $docName", style: const TextStyle(fontWeight: FontWeight.bold, color: primaryNavy)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Status: ${status.toUpperCase()}", style: TextStyle(fontWeight: FontWeight.bold, color: status == 'accepted' ? Colors.green : Colors.orange)),
                                if (recommendations.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text("Notes: $recommendations", style: const TextStyle(color: Colors.black87)),
                                ]
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),

          // TAB 2: Caregiver Request List
          SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Add Caregiver Connection", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryNavy)),
                const SizedBox(height: 16),
                _buildTextField(_caregiverNameController, "Caregiver's Name", Icons.person),
                const SizedBox(height: 12),
                _buildTextField(_caregiverEmailController, "Caregiver's Email", Icons.email, keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedRelationship,
                  decoration: InputDecoration(
                    labelText: "Relationship",
                    labelStyle: const TextStyle(color: primaryNavy),
                    prefixIcon: const Icon(Icons.family_restroom, color: accentBlue),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _relationshipOptions.map((String rel) {
                    return DropdownMenuItem<String>(value: rel, child: Text(rel));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRelationship = val);
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isSubmitting ? null : _submitCaregiverRequest,
                    child: _isSubmitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Send Caregiver Request", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 32),
                const Divider(thickness: 1.2),
                const SizedBox(height: 16),
                const Text("Caregiver Requests", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryNavy)),
                const SizedBox(height: 12),

                // STREAM BUILDER FOR CAREGIVER REQUESTS
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('caregiver_requests')
                      .where('patientEmail', isEqualTo: userEmail)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: accentBlue));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                        child: const Center(child: Text("No caregiver requests added yet.", style: TextStyle(color: Colors.grey))),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        final data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                        final name = data['caregiverName'] ?? 'Caregiver';
                        final relation = data['relationship'] ?? 'Family';
                        final status = data['status'] ?? 'pending';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: primaryNavy)),
                            subtitle: Text("Relationship: $relation\nStatus: ${status.toUpperCase()}"),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),

          // TAB 3: Scheduled Appointments Stream
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('appointments')
                .where('patientId', isEqualTo: user?.uid ?? '')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: accentBlue));
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text("No appointments scheduled yet.\nTap '+' to add one.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 16)),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final doc = snapshot.data!.docs[index];
                  final data = doc.data() as Map<String, dynamic>;

                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: primaryNavy,
                        child: Icon(Icons.calendar_month, color: Colors.white),
                      ),
                      title: Text(data['doctorName'] ?? 'Doctor', style: const TextStyle(fontWeight: FontWeight.bold, color: primaryNavy)),
                      subtitle: Text("${data['specialty'] ?? ''}\nDate: ${data['date']} at ${data['time']}"),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () async {
                          await FirebaseFirestore.instance.collection('appointments').doc(doc.id).delete();
                        },
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: primaryNavy),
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