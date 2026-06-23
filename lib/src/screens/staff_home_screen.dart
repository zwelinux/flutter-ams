import 'package:flutter/material.dart';

import '../models/app_session.dart';
import '../models/attendance_models.dart';
import '../services/api_client.dart';
import '../services/location_service.dart';
import 'qr_scanner_screen.dart';

class StaffHomeScreen extends StatefulWidget {
  const StaffHomeScreen({
    super.key,
    required this.session,
    required this.apiClient,
    required this.onLogout,
  });

  final AppSession session;
  final ApiClient apiClient;
  final VoidCallback onLogout;

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
  late Future<_StaffDashboardData> _future;
  PageController? _calendarController;
  final LocationService _locationService = const LocationService();
  bool _validatingScan = false;
  AttendanceRecord? _lastSubmission;
  AttendanceLocation? _lastCapturedLocation;
  AttendanceValidation? _validatedQr;
  String? _scannedQrValue;
  String? _actionMessage;

  String _qrPageUrl() {
    final base = widget.apiClient.baseUrl;
    if (base.endsWith('/api')) {
      return '$base/qr/';
    }
    return '$base/qr/';
  }

  @override
  void initState() {
    super.initState();
    _future = _loadDashboard();
  }

  @override
  void dispose() {
    _calendarController?.dispose();
    super.dispose();
  }

  Future<_StaffDashboardData> _loadDashboard() async {
    final results = await Future.wait([
      widget.apiClient.fetchTodayCalendar(),
      widget.apiClient.fetchTodayQr(),
      widget.apiClient.fetchAttendanceHistory(staffCode: widget.session.code),
    ]);

    final qr = results[1] as AttendanceQr;

    return _StaffDashboardData(
      calendar: results[0] as AttendanceCalendar,
      qr: qr,
      history: results[2] as List<AttendanceRecord>,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadDashboard();
      _calendarController?.dispose();
      _calendarController = null;
      _actionMessage = null;
      _validatedQr = null;
      _scannedQrValue = null;
    });
    await _future;
  }

  Future<void> _scanQr() async {
    final data = await _future;
    if (!mounted) {
      return;
    }
    CalendarDay? today;
    for (final day in data.calendar.days) {
      if (day.isToday) {
        today = day;
        break;
      }
    }
    if (today == null || !today.scanEnabled || !data.qr.isOpen) {
      setState(() {
        _actionMessage = 'Today attendance QR is not open yet.';
      });
      return;
    }

    final navigator = Navigator.of(context);
    final scanned = await navigator.push<String>(
      MaterialPageRoute(
        builder: (_) => const QrScannerScreen(),
      ),
    );
    if (!mounted || scanned == null || scanned.isEmpty) {
      return;
    }

    setState(() {
      _validatingScan = true;
      _actionMessage = null;
      _validatedQr = null;
      _scannedQrValue = scanned;
    });

    try {
      final validation = await widget.apiClient.validateQr(scanned);
      if (!mounted) {
        return;
      }
      setState(() {
        _validatedQr = validation;
        _actionMessage = 'QR validated. Capturing current location...';
      });
      final location = await _locationService.captureCurrentLocation();
      if (!mounted) {
        return;
      }
      setState(() {
        _lastCapturedLocation = location;
        _actionMessage = validation.message;
      });
      await _submitAttendance(scanned, location);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _validatedQr = null;
        _actionMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _validatingScan = false;
        });
      }
    }
  }

  Future<void> _submitAttendance(String qrValue, AttendanceLocation location) async {
    if (qrValue.isEmpty) {
      setState(() {
        _actionMessage = 'Scan a valid QR code first.';
      });
      return;
    }
    setState(() {
      _actionMessage = null;
    });

    try {
      final record = await widget.apiClient.submitAttendance(
        qrValue: qrValue,
        staffCode: widget.session.code,
        fullName: widget.session.displayName,
        email: widget.session.email,
        latitude: location.latitude,
        longitude: location.longitude,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _lastSubmission = record;
        _validatedQr = null;
        _scannedQrValue = null;
        _actionMessage = 'Attendance submitted for ${record.attendanceDate}.';
        _future = _loadDashboard();
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _actionMessage = error.toString();
      });
    }
  }

  void _ensureCalendarController(List<CalendarDay> days) {
    if (_calendarController != null) {
      return;
    }
    final todayIndex = days.indexWhere((day) => day.isToday);
    _calendarController = PageController(
      viewportFraction: 0.88,
      initialPage: todayIndex >= 0 ? todayIndex : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Dashboard'),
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
      body: FutureBuilder<_StaffDashboardData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(snapshot.error.toString()),
              ),
            );
          }

          final data = snapshot.data!;
          _ensureCalendarController(data.calendar.days);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0E6B56), Color(0xFF39A47E)],
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Staff Mobile Attendance',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${widget.session.displayName} • ${widget.session.code}${widget.session.email.isEmpty ? '' : ' • ${widget.session.email}'}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _StaffCard(
                  title: 'Step 1: Staff Details',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DetailRow(label: 'Staff ID', value: widget.session.code),
                      _DetailRow(label: 'Full Name', value: widget.session.displayName),
                      _DetailRow(
                        label: 'Email',
                        value: widget.session.email.isEmpty ? 'Not provided' : widget.session.email,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'These details, your live location stamp, and backend IP stamp will be stored with attendance.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _StaffCard(
                  title: 'Step 2: Today Attendance QR',
                  child: SizedBox(
                    height: 326,
                    child: PageView.builder(
                      controller: _calendarController,
                      padEnds: false,
                      physics: const BouncingScrollPhysics(),
                      itemCount: data.calendar.days.length,
                      itemBuilder: (context, index) {
                        final day = data.calendar.days[index];
                        return Padding(
                          padding: EdgeInsets.only(
                            right: index == data.calendar.days.length - 1 ? 0 : 14,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: day.isToday
                                  ? const Color(0xFFE5F4EE)
                                  : const Color(0xFFF7F3EB),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: day.isToday
                                    ? const Color(0xFF9CCEBE)
                                    : const Color(0xFFE2DACD),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      // Container(
                                      //   width: 44,
                                      //   height: 44,
                                      //   decoration: BoxDecoration(
                                      //     color: day.isToday
                                      //         ? const Color(0xFF0E6B56)
                                      //         : const Color(0xFFE7DED1),
                                      //     borderRadius: BorderRadius.circular(14),
                                      //   ),
                                      //   child: Icon(
                                      //     day.isToday
                                      //         ? Icons.today_outlined
                                      //         : Icons.history_outlined,
                                      //     color: day.isToday
                                      //         ? Colors.white
                                      //         : const Color(0xFF7A6C5A),
                                      //   ),
                                      // ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              day.label,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(fontWeight: FontWeight.w800),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              day.isToday ? 'Today' : 'Past record',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(color: Colors.black54),
                                            ),
                                          ],
                                        ),
                                      ),
                                      _StatusChip(day: day),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  _MiniCalendarDate(date: day.date, isToday: day.isToday),
                                  const SizedBox(height: 14),
                                  // Text(
                                  //   'Window',
                                  //   style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  //         fontWeight: FontWeight.w700,
                                  //         color: Colors.black54,
                                  //       ),
                                  // ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_compactDateTime(day.opensAt)} -> ${_compactDateTime(day.expiresAt)}',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                  if (day.isToday) ...[
                                    const SizedBox(height: 14),
                                    Text(
                                      data.qr.isOpen
                                          ? 'Today QR is ready to scan.'
                                          : 'Today QR is not open yet.',
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton.icon(
                                        onPressed: _validatingScan ? null : _scanQr,
                                        icon: const Icon(Icons.qr_code_scanner),
                                        label: Text(
                                          _validatingScan
                                              ? 'Validating QR...'
                                              : 'Scan QR For Today',
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _StaffCard(
                  title: 'Step 3: Scan And Submit Attendance',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Attendance date: ${data.qr.attendanceDate}'),
                      Text('QR open: ${data.qr.isOpen ? 'Yes' : 'No'}'),
                      if (data.qr.qrNote.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(data.qr.qrNote),
                      ],
                      const SizedBox(height: 12),
                      SelectableText(
                        _qrPageUrl(),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF0E6B56),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Open this page on another device, show the QR, then scan it with this phone. After validation, the app submits attendance automatically.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (_lastCapturedLocation != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Captured location: '
                          '${_formatCoordinate(_lastCapturedLocation!.latitude)}, '
                          '${_formatCoordinate(_lastCapturedLocation!.longitude)}',
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          _lastCapturedLocation!.googleMapsUrl,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF0E6B56),
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      if (_scannedQrValue != null)
                        Text(
                          _validatedQr?.valid == true
                              ? 'QR validated.'
                              : 'Entered QR: ${_scannedQrValue!}',
                        ),
                      if (_validatedQr != null) ...[
                        const SizedBox(height: 8),
                        Text('Valid for: ${_validatedQr!.attendanceDate}'),
                      ],
                      if (_actionMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(_actionMessage!),
                      ],
                      if (_lastSubmission != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Last submitted at ${_formatDateTime(_lastSubmission!.submittedAt)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        _LocationStamp(record: _lastSubmission!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _StaffCard(
                  title: 'Step 4: My Attendance History',
                  child: data.history.isEmpty
                      ? const Text('No attendance records yet.')
                      : Column(
                          children: data.history
                              .map(
                                (record) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(record.attendanceDate),
                                  subtitle: Text(
                                    '${_formatDateTime(record.submittedAt)}\n'
                                    '${record.ipAddress.isEmpty ? 'No IP stamp' : 'IP: ${record.ipAddress}'}',
                                  ),
                                  trailing: Text(record.note.isEmpty ? 'No note' : record.note),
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

class _StaffDashboardData {
  const _StaffDashboardData({
    required this.calendar,
    required this.qr,
    required this.history,
  });

  final AttendanceCalendar calendar;
  final AttendanceQr qr;
  final List<AttendanceRecord> history;
}

String _formatDateTime(String raw) {
  if (raw.isEmpty) {
    return '-';
  }
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    return raw;
  }
  final local = parsed.toLocal();
  final month = _monthName(local.month);
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} $month ${local.year}, ${local.hour}:$minute';
}

String _formatCoordinate(double value) => value.toStringAsFixed(6);

String _compactDateTime(String raw) {
  if (raw.isEmpty) {
    return '-';
  }
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    return raw;
  }
  final local = parsed.toLocal();
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${_monthName(local.month)} ${local.hour}:$minute';
}

String _monthName(int month) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[month - 1];
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _LocationStamp extends StatelessWidget {
  const _LocationStamp({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final latitude = record.latitude;
    final longitude = record.longitude;
    final hasLocation = latitude != null && longitude != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hasLocation
              ? 'Lat/Lng: ${_formatCoordinate(latitude)}, ${_formatCoordinate(longitude)}'
              : 'Lat/Lng: Not captured',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        Text(
          record.ipAddress.isEmpty ? 'IP stamp: Not captured' : 'IP stamp: ${record.ipAddress}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (record.googleMapsUrl.isNotEmpty) ...[
          const SizedBox(height: 4),
          SelectableText(
            record.googleMapsUrl,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF0E6B56),
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.day});

  final CalendarDay day;

  @override
  Widget build(BuildContext context) {
    final background = day.isToday ? const Color(0xFF0E6B56) : const Color(0xFFE8DED0);
    final foreground = day.isToday ? Colors.white : const Color(0xFF6F6253);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        day.status,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _MiniCalendarDate extends StatelessWidget {
  const _MiniCalendarDate({
    required this.date,
    required this.isToday,
  });

  final String date;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final parsed = DateTime.tryParse(date);
    final dayNumber = parsed?.day.toString() ?? '--';
    final month = parsed == null ? '' : _monthName(parsed.month).toUpperCase();

    return Container(
      width: 86,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: isToday ? const Color(0xFF0E6B56) : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            month,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: isToday ? Colors.white70 : Colors.black54,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            dayNumber,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: isToday ? Colors.white : const Color(0xFF112A23),
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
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
