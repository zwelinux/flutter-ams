class DebugTimeSnapshot {
  const DebugTimeSnapshot({
    required this.timezone,
    required this.currentBangkokTime,
    required this.currentUtcTime,
    required this.attendanceDate,
    required this.opensAt,
    required this.expiresAt,
    required this.isOpen,
  });

  factory DebugTimeSnapshot.fromJson(Map<String, dynamic> json) {
    return DebugTimeSnapshot(
      timezone: json['timezone'] as String? ?? '',
      currentBangkokTime: json['current_bangkok_time'] as String? ?? '',
      currentUtcTime: json['current_utc_time'] as String? ?? '',
      attendanceDate: json['attendance_date'] as String? ?? '',
      opensAt: json['opens_at'] as String? ?? '',
      expiresAt: json['expires_at'] as String? ?? '',
      isOpen: json['is_open'] as bool? ?? false,
    );
  }

  final String timezone;
  final String currentBangkokTime;
  final String currentUtcTime;
  final String attendanceDate;
  final String opensAt;
  final String expiresAt;
  final bool isOpen;
}

class CalendarDay {
  const CalendarDay({
    required this.date,
    required this.label,
    required this.isToday,
    required this.scanEnabled,
    required this.status,
    required this.opensAt,
    required this.expiresAt,
  });

  factory CalendarDay.fromJson(Map<String, dynamic> json) {
    return CalendarDay(
      date: json['date'] as String? ?? '',
      label: json['label'] as String? ?? '',
      isToday: json['is_today'] as bool? ?? false,
      scanEnabled: json['scan_enabled'] as bool? ?? false,
      status: json['status'] as String? ?? '',
      opensAt: json['opens_at'] as String? ?? '',
      expiresAt: json['expires_at'] as String? ?? '',
    );
  }

  final String date;
  final String label;
  final bool isToday;
  final bool scanEnabled;
  final String status;
  final String opensAt;
  final String expiresAt;
}

class AttendanceCalendar {
  const AttendanceCalendar({required this.days});

  factory AttendanceCalendar.fromJson(Map<String, dynamic> json) {
    final items = json['days'] as List<dynamic>? ?? const [];
    return AttendanceCalendar(
      days: items
          .map((item) => CalendarDay.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  final List<CalendarDay> days;
}

class AttendanceQr {
  const AttendanceQr({
    required this.attendanceDate,
    required this.qrValue,
    required this.opensAt,
    required this.expiresAt,
    required this.isOpen,
    required this.qrNote,
  });

  factory AttendanceQr.fromJson(Map<String, dynamic> json) {
    return AttendanceQr(
      attendanceDate: json['attendance_date'] as String? ?? '',
      qrValue: json['qr_value'] as String? ?? '',
      opensAt: json['opens_at'] as String? ?? '',
      expiresAt: json['expires_at'] as String? ?? '',
      isOpen: json['is_open'] as bool? ?? false,
      qrNote: json['qr_note'] as String? ?? '',
    );
  }

  final String attendanceDate;
  final String qrValue;
  final String opensAt;
  final String expiresAt;
  final bool isOpen;
  final String qrNote;
}

class AttendanceValidation {
  const AttendanceValidation({
    required this.valid,
    required this.attendanceDate,
    required this.expiresAt,
    required this.message,
  });

  factory AttendanceValidation.fromJson(Map<String, dynamic> json) {
    return AttendanceValidation(
      valid: json['valid'] as bool? ?? false,
      attendanceDate: json['attendance_date'] as String? ?? '',
      expiresAt: json['expires_at'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }

  final bool valid;
  final String attendanceDate;
  final String expiresAt;
  final String message;
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.staffCode,
    required this.fullName,
    required this.email,
    required this.attendanceDate,
    required this.scannedAt,
    required this.submittedAt,
    required this.note,
    required this.qrValue,
    required this.latitude,
    required this.longitude,
    required this.ipAddress,
    required this.googleMapsUrl,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] as int? ?? 0,
      staffCode: json['staff_code'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      attendanceDate: json['attendance_date'] as String? ?? '',
      scannedAt: json['scanned_at'] as String? ?? '',
      submittedAt: json['submitted_at'] as String? ?? '',
      note: json['note'] as String? ?? '',
      qrValue: json['qr_value'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      ipAddress: json['ip_address'] as String? ?? '',
      googleMapsUrl: json['google_maps_url'] as String? ?? '',
    );
  }

  final int id;
  final String staffCode;
  final String fullName;
  final String email;
  final String attendanceDate;
  final String scannedAt;
  final String submittedAt;
  final String note;
  final String qrValue;
  final double? latitude;
  final double? longitude;
  final String ipAddress;
  final String googleMapsUrl;
}

class AttendanceLocation {
  const AttendanceLocation({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;

  String get googleMapsUrl => 'https://maps.google.com/?q=$latitude,$longitude';
}

class StaffMember {
  const StaffMember({
    required this.id,
    required this.staffCode,
    required this.fullName,
    required this.email,
    required this.isActive,
  });

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    return StaffMember(
      id: json['id'] as int? ?? 0,
      staffCode: json['staff_code'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? false,
    );
  }

  final int id;
  final String staffCode;
  final String fullName;
  final String email;
  final bool isActive;
}
