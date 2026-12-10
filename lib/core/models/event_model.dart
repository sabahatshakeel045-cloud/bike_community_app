import 'package:cloud_firestore/cloud_firestore.dart';

class EventModel {
  final String id;
  final String title;
  final String organizerName;
  final String organizerId;
  final String location;
  final DateTime dateTime;
  final String imageUrl;
  final String description;
  final int attendeeCount;
  final List<String> attendees;
  final bool isUserAttending;

  EventModel({
    required this.id,
    required this.title,
    required this.organizerName,
    this.organizerId = '',
    required this.location,
    required this.dateTime,
    required this.imageUrl,
    required this.description,
    this.attendeeCount = 0,
    this.attendees = const [],
    this.isUserAttending = false,
  });

  EventModel copyWith({
    String? id,
    String? title,
    String? organizerName,
    String? organizerId,
    String? location,
    DateTime? dateTime,
    String? imageUrl,
    String? description,
    int? attendeeCount,
    List<String>? attendees,
    bool? isUserAttending,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      organizerName: organizerName ?? this.organizerName,
      organizerId: organizerId ?? this.organizerId,
      location: location ?? this.location,
      dateTime: dateTime ?? this.dateTime,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
      attendeeCount: attendeeCount ?? this.attendeeCount,
      attendees: attendees ?? this.attendees,
      isUserAttending: isUserAttending ?? this.isUserAttending,
    );
  }

  factory EventModel.fromFirestore(DocumentSnapshot doc, {String? currentUserId}) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return EventModel.fromMap(data, doc.id, currentUserId: currentUserId);
  }

  factory EventModel.fromMap(Map<String, dynamic> data, String id, {String? currentUserId}) {
    DateTime parsedDate;
    final rawDate = data['dateTime'];
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    final List<String> attendeeList = (data['attendees'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    final bool userAttending = (currentUserId != null && currentUserId.isNotEmpty)
        ? attendeeList.contains(currentUserId)
        : (data['isUserAttending'] == true);

    return EventModel(
      id: id,
      title: data['title'] ?? '',
      organizerName: data['organizerName'] ?? 'Biker',
      organizerId: data['organizerId'] ?? '',
      location: data['location'] ?? 'Location TBD',
      dateTime: parsedDate,
      imageUrl: data['imageUrl'] ?? '',
      description: data['description'] ?? '',
      attendeeCount: (data['attendeeCount'] as num?)?.toInt() ?? attendeeList.length,
      attendees: attendeeList,
      isUserAttending: userAttending,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'organizerName': organizerName,
      'organizerId': organizerId,
      'location': location,
      'dateTime': Timestamp.fromDate(dateTime),
      'imageUrl': imageUrl,
      'description': description,
      'attendeeCount': attendeeCount,
      'attendees': attendees,
    };
  }
}

typedef RideModel = EventModel;
