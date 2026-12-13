import 'dart:convert';

class AlarmModel {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusKm;
  bool isActive;
  bool isTriggered;

  AlarmModel({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusKm,
    this.isActive = false,
    this.isTriggered = false,
  });

  AlarmModel copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    double? radiusKm,
    bool? isActive,
    bool? isTriggered,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusKm: radiusKm ?? this.radiusKm,
      isActive: isActive ?? this.isActive,
      isTriggered: isTriggered ?? this.isTriggered,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'radiusKm': radiusKm,
      'isActive': isActive,
      'isTriggered': isTriggered,
    };
  }

  factory AlarmModel.fromMap(Map<String, dynamic> map) {
    return AlarmModel(
      id: map['id'] as String,
      name: map['name'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      radiusKm: (map['radiusKm'] as num).toDouble(),
      isActive: map['isActive'] as bool? ?? false,
      isTriggered: map['isTriggered'] as bool? ?? false,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory AlarmModel.fromJson(String source) =>
      AlarmModel.fromMap(jsonDecode(source) as Map<String, dynamic>);
}