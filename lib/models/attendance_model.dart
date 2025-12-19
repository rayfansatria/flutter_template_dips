class AttendanceModel {
  final String id;
  final String userId;
  final DateTime date;
  final DateTime? clockInTime;
  final DateTime? clockOutTime;
  final String status; // Hadir, Izin, Alpha, Terlambat
  final double? clockInLatitude;
  final double? clockInLongitude;
  final double? clockOutLatitude;
  final double? clockOutLongitude;
  final String? clockInPhoto;
  final String? clockOutPhoto;
  final bool isWithinRadius;
  final String? notes;

  AttendanceModel({
    required this.id,
    required this.userId,
    required this.date,
    this.clockInTime,
    this.clockOutTime,
    required this.status,
    this.clockInLatitude,
    this.clockInLongitude,
    this.clockOutLatitude,
    this.clockOutLongitude,
    this.clockInPhoto,
    this.clockOutPhoto,
    this.isWithinRadius = true,
    this.notes,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? json['user_id']?.toString() ?? '',
      date: DateTime.parse(json['date']),
      clockInTime: json['clockInTime'] != null || json['clock_in_time'] != null
          ? DateTime.parse(json['clockInTime'] ?? json['clock_in_time'])
          : null,
      clockOutTime: json['clockOutTime'] != null || json['clock_out_time'] != null
          ? DateTime.parse(json['clockOutTime'] ?? json['clock_out_time'])
          : null,
      status: json['status'] as String? ?? 'Alpha',
      clockInLatitude: json['clockInLatitude']?.toDouble() ?? json['clock_in_latitude']?.toDouble(),
      clockInLongitude: json['clockInLongitude']?.toDouble() ?? json['clock_in_longitude']?.toDouble(),
      clockOutLatitude: json['clockOutLatitude']?.toDouble() ?? json['clock_out_latitude']?.toDouble(),
      clockOutLongitude: json['clockOutLongitude']?.toDouble() ?? json['clock_out_longitude']?.toDouble(),
      clockInPhoto: json['clockInPhoto'] as String? ?? json['clock_in_photo'] as String?,
      clockOutPhoto: json['clockOutPhoto'] as String? ?? json['clock_out_photo'] as String?,
      isWithinRadius: json['isWithinRadius'] as bool? ?? json['is_within_radius'] as bool? ?? true,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'date': date.toIso8601String(),
      'clock_in_time': clockInTime?.toIso8601String(),
      'clock_out_time': clockOutTime?.toIso8601String(),
      'status': status,
      'clock_in_latitude': clockInLatitude,
      'clock_in_longitude': clockInLongitude,
      'clock_out_latitude': clockOutLatitude,
      'clock_out_longitude': clockOutLongitude,
      'clock_in_photo': clockInPhoto,
      'clock_out_photo': clockOutPhoto,
      'is_within_radius': isWithinRadius,
      'notes': notes,
    };
  }
}
