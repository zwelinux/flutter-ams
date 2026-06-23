import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/app_session.dart';
import '../models/attendance_models.dart';
import '../services/api_client.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({
    super.key,
    required this.session,
    required this.apiClient,
    required this.onLogout,
  });

  final AppSession session;
  final ApiClient apiClient;
  final VoidCallback onLogout;

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late Future<_AdminDashboardData> _future;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _future = _loadDashboard();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted) {
        return;
      }
      _refresh();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<_AdminDashboardData> _loadDashboard() async {
    final results = await Future.wait([
      widget.apiClient.fetchDebugTime(),
      widget.apiClient.fetchTodayQr(),
      widget.apiClient.fetchStaffList(),
      widget.apiClient.fetchAttendanceHistory(),
    ]);
    return _AdminDashboardData(
      debugTime: results[0] as DebugTimeSnapshot,
      qr: results[1] as AttendanceQr,
      staff: results[2] as List<StaffMember>,
      attendance: results[3] as List<AttendanceRecord>,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          TextButton(
            onPressed: widget.onLogout,
            child: const Text('Logout'),
          ),
        ],
      ),
      body: FutureBuilder<_AdminDashboardData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          final data = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF62340B), Color(0xFFC47D2D)],
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Admin: ${widget.session.displayName}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Live backend data for staff directory and today attendance records.',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _AdminCard(
                  title: 'Backend Time',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bangkok: ${data.debugTime.currentBangkokTime}'),
                      Text('Attendance date: ${data.debugTime.attendanceDate}'),
                      Text('Window: ${data.debugTime.opensAt} -> ${data.debugTime.expiresAt}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _AdminCard(
                  title: 'Today Attendance QR',
                  child: Column(
                    children: [
                      if (data.qr.qrValue.isNotEmpty)
                        QrImageView(
                          data: data.qr.qrValue,
                          version: QrVersions.auto,
                          size: 220,
                          backgroundColor: Colors.white,
                        )
                      else
                        const Text('QR is not available yet.'),
                      const SizedBox(height: 12),
                      SelectableText(
                        data.qr.qrValue,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        data.qr.qrNote,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _AdminCard(
                  title: 'Staff Directory',
                  child: Column(
                    children: data.staff
                        .map(
                          (staff) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFFFE2C5),
                              child: Text(staff.staffCode.substring(staff.staffCode.length - 1)),
                            ),
                            title: Text(staff.fullName),
                            subtitle: Text(
                              '${staff.staffCode} • ${staff.email.isEmpty ? 'No email' : staff.email}',
                            ),
                            trailing: Text(
                              staff.isActive ? 'Active' : 'Inactive',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                _AdminCard(
                  title: 'Attendance History',
                  child: data.attendance.isEmpty
                      ? const Text('No attendance records yet.')
                      : Column(
                          children: data.attendance
                              .map(
                                (record) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${record.staffCode} • ${record.fullName}'),
                                  subtitle: Text(
                                    'Submitted: ${record.submittedAt}\n'
                                    'Scanned: ${record.scannedAt}\n'
                                    '${record.latitude != null && record.longitude != null ? 'Lat/Lng: ${record.latitude!.toStringAsFixed(6)}, ${record.longitude!.toStringAsFixed(6)}' : 'Lat/Lng: Not captured'}\n'
                                    '${record.ipAddress.isEmpty ? 'IP stamp: Not captured' : 'IP stamp: ${record.ipAddress}'}'
                                    '${record.googleMapsUrl.isEmpty ? '' : '\nMap: ${record.googleMapsUrl}'}',
                                  ),
                                  trailing: Text(record.attendanceDate),
                                  isThreeLine: true,
                                ),
                              )
                              .toList(),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AdminDashboardData {
  const _AdminDashboardData({
    required this.debugTime,
    required this.qr,
    required this.staff,
    required this.attendance,
  });

  final DebugTimeSnapshot debugTime;
  final AttendanceQr qr;
  final List<StaffMember> staff;
  final List<AttendanceRecord> attendance;
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}
