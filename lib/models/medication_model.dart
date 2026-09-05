class MedicationModel {
  String id;
  String userId;
  String name;
  String dosage;
  String diseaseName;
  String frequency;
  String startDate;
  String endDate;
  List<dynamic> reminderTimes;
  int? stock; // Added optional stock field

  MedicationModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.diseaseName,
    required this.frequency,
    required this.startDate,
    required this.endDate,
    required this.reminderTimes,
    this.stock, // Optional stock parameter
  });

  // Converts Firestore data into our Model
  factory MedicationModel.fromMap(Map<String, dynamic> map, String documentId) {
    return MedicationModel(
      id: documentId,
      userId: map['userId'] ?? '',
      name: map['name'] ?? map['medicineName'] ?? '',
      dosage: map['dosage'] ?? '',
      diseaseName: map['diseaseName'] ?? 'General Care',
      frequency: map['frequency'] ?? 'Once a day',
      startDate: map['startDate'] ?? '',
      endDate: map['endDate'] ?? '',
      reminderTimes: map['reminderTimes'] ?? [],
      stock: map['stock'] != null ? int.tryParse(map['stock'].toString()) : null,
    );
  }

  // Converts our Model into Firestore data
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'dosage': dosage,
      'diseaseName': diseaseName,
      'frequency': frequency,
      'startDate': startDate,
      'endDate': endDate,
      'reminderTimes': reminderTimes,
      'stock': stock,
    };
  }
}