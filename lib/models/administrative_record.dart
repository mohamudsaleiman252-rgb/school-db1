import 'package:flutter/material.dart';

enum AdministrativeRecordType { attendance, fee }

extension AdministrativeRecordDetails on AdministrativeRecordType {
  String get title =>
      this == AdministrativeRecordType.attendance ? 'Attendance' : 'Fees';

  String get singular =>
      this == AdministrativeRecordType.attendance ? 'Attendance' : 'Fee';

  String get collection =>
      this == AdministrativeRecordType.attendance ? 'attendance' : 'fees';

  IconData get icon => this == AdministrativeRecordType.attendance
      ? Icons.event_available_outlined
      : Icons.payments_outlined;

  String get dateField => this == AdministrativeRecordType.attendance
      ? 'attendanceDate'
      : 'dueDate';

  List<String> get statuses => this == AdministrativeRecordType.attendance
      ? const ['Present', 'Absent', 'Late']
      : const ['Pending', 'Paid'];
}
