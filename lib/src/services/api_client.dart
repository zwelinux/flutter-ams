import 'dart:convert';
import 'dart:io';

import '../models/attendance_models.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({required this.baseUrl});

  final String baseUrl;
  final HttpClient _httpClient = HttpClient();

  Future<DebugTimeSnapshot> fetchDebugTime() async {
    final response = await _get('/attendance/debug-time/');
    return DebugTimeSnapshot.fromJson(response as Map<String, dynamic>);
  }

  Future<AttendanceCalendar> fetchTodayCalendar() async {
    final response = await _get('/calendar/today/');
    return AttendanceCalendar.fromJson(response as Map<String, dynamic>);
  }

  Future<AttendanceQr> fetchTodayQr() async {
    final response = await _get('/attendance/qr/');
    return AttendanceQr.fromJson(response as Map<String, dynamic>);
  }

  Future<AttendanceValidation> validateQr(String qrValue) async {
    final response = await _post(
      '/attendance/validate/',
      {'qr_value': qrValue},
    );
    return AttendanceValidation.fromJson(response as Map<String, dynamic>);
  }

  Future<List<AttendanceRecord>> fetchAttendanceHistory({String? staffCode}) async {
    final suffix = staffCode == null || staffCode.isEmpty
        ? '/attendance/history/'
        : '/attendance/history/?staff_code=$staffCode';
    final response = await _get(suffix);
    final items = response as List<dynamic>;
    return items
        .map((item) => AttendanceRecord.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<StaffMember>> fetchStaffList() async {
    final response = await _get('/staff/');
    final items = response as List<dynamic>;
    return items
        .map((item) => StaffMember.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<AttendanceRecord> submitAttendance({
    required String qrValue,
    required String staffCode,
    required String fullName,
    required String email,
    required double latitude,
    required double longitude,
    String note = '',
  }) async {
    final response = await _post(
      '/attendance/submit/',
      {
        'qr_value': qrValue,
        'staff': {
          'staff_code': staffCode,
          'full_name': fullName,
          'email': email,
        },
        'latitude': latitude,
        'longitude': longitude,
        'note': note,
      },
    );
    return AttendanceRecord.fromJson(response as Map<String, dynamic>);
  }

  Future<dynamic> _get(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = await _httpClient.getUrl(uri);
    request.headers.contentType = ContentType.json;
    final response = await request.close();
    return _decode(response);
  }

  Future<dynamic> _post(String path, Map<String, dynamic> payload) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = await _httpClient.postUrl(uri);
    final encodedBody = utf8.encode(jsonEncode(payload));
    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
    request.contentLength = encodedBody.length;
    request.add(encodedBody);
    final response = await request.close();
    return _decode(response);
  }

  Future<dynamic> _decode(HttpClientResponse response) async {
    final body = await response.transform(utf8.decoder).join();
    final decoded = body.isEmpty ? null : jsonDecode(body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    if (decoded is Map<String, dynamic>) {
      throw ApiException(decoded.toString());
    }
    throw ApiException('Request failed with status ${response.statusCode}');
  }
}
