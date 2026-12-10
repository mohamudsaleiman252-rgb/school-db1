import 'package:flutter/material.dart';

enum RecordType { student, teacher }

extension RecordTypeDetails on RecordType {
  String get title => this == RecordType.student ? 'Students' : 'Teachers';
  String get singular => this == RecordType.student ? 'Student' : 'Teacher';
  String get collection => this == RecordType.student ? 'students' : 'teachers';
  IconData get icon =>
      this == RecordType.student ? Icons.school_outlined : Icons.badge_outlined;

  List<RecordField> get fields => this == RecordType.student
      ? const [
          RecordField('studentId', 'Student ID'),
          RecordField('fullName', 'Full Name'),
          RecordField('gender', 'Gender', isGender: true),
          RecordField('age', 'Age', isNumber: true),
          RecordField('className', 'Class'),
          RecordField('phoneNumber', 'Phone Number', isPhone: true),
        ]
      : const [
          RecordField('teacherId', 'Teacher ID'),
          RecordField('fullName', 'Full Name'),
          RecordField('email', 'Email Address', isEmail: true),
          RecordField('phoneNumber', 'Phone Number', isPhone: true),
          RecordField('subject', 'Subject'),
        ];
}

class RecordField {
  const RecordField(
    this.key,
    this.label, {
    this.isGender = false,
    this.isNumber = false,
    this.isEmail = false,
    this.isPhone = false,
  });

  final String key;
  final String label;
  final bool isGender;
  final bool isNumber;
  final bool isEmail;
  final bool isPhone;
}
