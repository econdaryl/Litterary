class Entry {
  final int? id;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String? note;

  const Entry({
    this.id,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.note,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'latitude': latitude,
        'longitude': longitude,
        'timestamp': timestamp.toIso8601String(),
        'note': note,
      };

  factory Entry.fromMap(Map<String, dynamic> map) => Entry(
        id: map['id'] as int?,
        latitude: (map['latitude'] as num).toDouble(),
        longitude: (map['longitude'] as num).toDouble(),
        timestamp: DateTime.parse(map['timestamp'] as String),
        note: map['note'] as String?,
      );
}
