import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/activity_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class AddActivityScreen extends StatefulWidget {
  final String? patientId;

  const AddActivityScreen({super.key, this.patientId});

  @override
  State<AddActivityScreen> createState() => _AddActivityScreenState();
}

class _AddActivityScreenState extends State<AddActivityScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _durationController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  bool _enableAlarm = false;
  bool _isLoading = false;

  // Navy Theme Palette
  static const Color primaryNavy = Color(0xFF0F3866);
  static const Color accentBlue = Color(0xFF1E56A0);

  @override
  void initState() {
    super.initState();
    NotificationService().requestPermission();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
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
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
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
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void saveActivity() async {
    final String activityName = _nameController.text.trim();
    final String duration = _durationController.text.trim();
    final String notes = _notesController.text.trim();

    // STRICT VALIDATION: Name, Duration, Notes, Date, AND Time are required
    if (activityName.isEmpty ||
        duration.isEmpty ||
        notes.isEmpty ||
        _selectedDate == null ||
        _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You must fill all fields and select both Date and Time before continuing!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String formattedDate = _selectedDate!.toString().substring(0, 10);
      final String formattedTime = _selectedTime!.format(context);
      final String targetUid = widget.patientId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

      // 1. QUERY BOTH POTENTIAL FIRESTORE COLLECTIONS FOR DUPLICATE CHECKS
      final subColQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(targetUid)
          .collection('activities')
          .get();

      final topColQuery = await FirebaseFirestore.instance
          .collection('activities')
          .where('userId', isEqualTo: targetUid)
          .get();

      List<QueryDocumentSnapshot> allDocs = [
        ...subColQuery.docs,
        ...topColQuery.docs,
      ];

      bool isDuplicate = false;

      for (var doc in allDocs) {
        final data = doc.data() as Map<String, dynamic>;

        // Handle variations in field names ('type' or 'name')
        final String existingName = (data['type'] ?? data['name'] ?? '').toString().trim();
        final String existingDate = (data['date'] ?? '').toString().trim();
        final String existingTime = (data['time'] ?? '').toString().trim();

        // Check matching activity name, date, and time
        if (existingName.toLowerCase() == activityName.toLowerCase() &&
            existingDate == formattedDate &&
            (existingTime.isEmpty || existingTime == formattedTime)) {
          isDuplicate = true;
          break;
        }
      }

      // 2. SHOW BOTTOM TOAST MESSAGE IF DUPLICATE IS FOUND
      if (isDuplicate) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "This activity is already entered at this time",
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

      // 3. SAVE ACTIVITY IF NO DUPLICATE IS FOUND
      ActivityModel newActivity = ActivityModel(
        id: '',
        userId: targetUid,
        type: activityName,
        value: duration,
        unit: notes,
        date: formattedDate,
      );

      String res = await DatabaseService().addActivity(newActivity);

      if (res == "success") {
        if (_enableAlarm) {
          DateTime scheduledDate = DateTime(
            _selectedDate!.year,
            _selectedDate!.month,
            _selectedDate!.day,
            _selectedTime!.hour,
            _selectedTime!.minute,
          );

          if (scheduledDate.isAfter(DateTime.now())) {
            int notificationId = scheduledDate.millisecondsSinceEpoch.remainder(100000);
            await NotificationService().scheduleNotification(
              id: notificationId,
              title: "Activity Reminder!",
              body: "It's time for your $activityName ($duration).",
              scheduledTime: scheduledDate,
            );
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_enableAlarm ? "Activity & Alarm saved!" : "Activity logged successfully!"),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res)));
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
    _nameController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text(
          "Log Activity",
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
                    "Healthy Habits",
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Plan your exercises and set reminders.",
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
                        "Activity Details",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryNavy),
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        controller: _nameController,
                        label: "Activity Name *",
                        hint: "e.g., Morning Walk, Yoga",
                        icon: Icons.directions_run,
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        controller: _durationController,
                        label: "Duration / Amount *",
                        hint: "e.g., 30 mins, 2 Liters",
                        icon: Icons.timer_outlined,
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        controller: _notesController,
                        label: "Notes *",
                        hint: "e.g., Don't forget water!",
                        icon: Icons.notes,
                      ),
                      const SizedBox(height: 28),
                      const Divider(),
                      const SizedBox(height: 16),
                      const Text(
                        "When is this happening? *",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryNavy),
                      ),
                      const SizedBox(height: 16),
                      _buildPickerButton(
                        context: context,
                        label: _selectedDate == null
                            ? "Tap to select Date *"
                            : _selectedDate!.toString().substring(0, 10),
                        icon: Icons.calendar_today,
                        isPlaceholder: _selectedDate == null,
                        onTap: () => _selectDate(context),
                      ),
                      const SizedBox(height: 12),
                      _buildPickerButton(
                        context: context,
                        label: _selectedTime == null
                            ? "Tap to select Time *"
                            : _selectedTime!.format(context),
                        icon: Icons.access_time,
                        isPlaceholder: _selectedTime == null,
                        onTap: () => _selectTime(context),
                      ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        title: const Text(
                          "Set Reminder Alarm",
                          style: TextStyle(fontWeight: FontWeight.bold, color: primaryNavy),
                        ),
                        subtitle: const Text(
                          "Get a push notification at this time.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        value: _enableAlarm,
                        activeColor: accentBlue,
                        secondary: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: accentBlue.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.notifications_active_outlined, color: accentBlue),
                        ),
                        onChanged: (bool value) {
                          setState(() {
                            _enableAlarm = value;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : saveActivity,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 2,
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text(
                            'SAVE ACTIVITY',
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
        filled: true,
        fillColor: Colors.grey[50],
      ),
    );
  }

  Widget _buildPickerButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool isPlaceholder,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: primaryNavy.withValues(alpha: 0.05),
          border: Border.all(color: primaryNavy.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: accentBlue),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isPlaceholder ? FontWeight.normal : FontWeight.bold,
                color: isPlaceholder ? Colors.grey[600] : primaryNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}