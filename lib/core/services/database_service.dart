import 'package:flutter/foundation.dart';
import '../models/maintenance_model.dart';
import '../models/event_model.dart';

class DatabaseService extends ChangeNotifier {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  final List<MaintenanceModel> _maintenanceList = [
    MaintenanceModel(
      id: 'm1',
      title: 'Chain Lubrication & Clean',
      bikeName: 'Yamaha MT-07',
      category: 'Chain',
      dueDate: DateTime.now().add(const Duration(days: 3)),
      targetOdometerKm: 12500,
    ),
    MaintenanceModel(
      id: 'm2',
      title: 'Full Engine Oil Change',
      bikeName: 'Yamaha MT-07',
      category: 'Oil',
      dueDate: DateTime.now().add(const Duration(days: 14)),
      targetOdometerKm: 13000,
    ),
  ];

  final List<EventModel> _eventsList = [
    EventModel(
      id: 'e1',
      title: 'Canyon Twisties Sunrise Ride',
      organizerName: 'Apex Riders Club',
      location: 'Malibu Canyon Road, CA',
      dateTime: DateTime.now().add(const Duration(days: 5)),
      imageUrl: 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80',
      description: 'Early morning technical canyon run. Intermediate to advanced pace. Coffee stop at the summit.',
      attendeeCount: 18,
      isUserAttending: true,
    ),
    EventModel(
      id: 'e2',
      title: 'Night City Cruisers Meetup',
      organizerName: 'Urban Moto Collective',
      location: 'Downtown Pier Plaza',
      dateTime: DateTime.now().add(const Duration(days: 9)),
      imageUrl: 'https://images.unsplash.com/photo-1568772585407-9361f9bf3a87?auto=format&fit=crop&w=800&q=80',
      description: 'Chill evening cruise through the city core ending with food truck social hour.',
      attendeeCount: 42,
      isUserAttending: false,
    ),
  ];

  List<MaintenanceModel> get maintenanceList => List.unmodifiable(_maintenanceList);
  List<EventModel> get eventsList => List.unmodifiable(_eventsList);

  void toggleMaintenanceComplete(String id) {
    final index = _maintenanceList.indexWhere((item) => item.id == id);
    if (index != -1) {
      final current = _maintenanceList[index];
      _maintenanceList[index] = current.copyWith(isCompleted: !current.isCompleted);
      notifyListeners();
    }
  }

  void addMaintenance(MaintenanceModel item) {
    _maintenanceList.insert(0, item);
    notifyListeners();
  }

  void addEvent(EventModel event) {
    _eventsList.insert(0, event);
    notifyListeners();
  }

  void toggleEventRSVP(String id) {
    final index = _eventsList.indexWhere((event) => event.id == id);
    if (index != -1) {
      final current = _eventsList[index];
      final newAttending = !current.isUserAttending;
      _eventsList[index] = current.copyWith(
        isUserAttending: newAttending,
        attendeeCount: current.attendeeCount + (newAttending ? 1 : -1),
      );
      notifyListeners();
    }
  }
}