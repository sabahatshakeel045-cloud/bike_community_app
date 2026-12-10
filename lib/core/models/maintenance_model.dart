import 'package:cloud_firestore/cloud_firestore.dart';

class MaintenanceModel {
  final String id;
  final String userId;
  final String title;
  final String bikeName;
  final String category;
  final DateTime dueDate;
  final double? targetOdometerKm;
  final bool isCompleted;

  MaintenanceModel({
    required this.id,
    this.userId = '',
    required this.title,
    required this.bikeName,
    required this.category,
    required this.dueDate,
    this.targetOdometerKm,
    this.isCompleted = false,
  });

  MaintenanceModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? bikeName,
    String? category,
    DateTime? dueDate,
    double? targetOdometerKm,
    bool? isCompleted,
  }) {
    return MaintenanceModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      bikeName: bikeName ?? this.bikeName,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      targetOdometerKm: targetOdometerKm ?? this.targetOdometerKm,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  factory MaintenanceModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return MaintenanceModel.fromMap(data, doc.id);
  }

  factory MaintenanceModel.fromMap(Map<String, dynamic> data, String id) {
    DateTime parsedDate;
    final rawDate = data['dueDate'];
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return MaintenanceModel(
      id: id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      bikeName: data['bikeName'] ?? 'My Bike',
      category: data['category'] ?? 'General',
      dueDate: parsedDate,
      targetOdometerKm: (data['targetOdometerKm'] as num?)?.toDouble(),
      isCompleted: data['isCompleted'] == true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'bikeName': bikeName,
      'category': category,
      'dueDate': Timestamp.fromDate(dueDate),
      'targetOdometerKm': targetOdometerKm,
      'isCompleted': isCompleted,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
