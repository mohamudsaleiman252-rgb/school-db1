import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/administrative_record.dart';
import '../models/school_record.dart';
import '../services/auth_service.dart';
import '../services/school_data_service.dart';
import 'administration_screens.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user});

  final User user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  final _dataService = SchoolDataService();

  static const _pageTitles = [
    'Dashboard',
    'Students',
    'Teachers',
    'Attendance',
    'Fees',
    'Profile',
  ];
  static const _addLabels = [
    '',
    'Add Student',
    'Add Teacher',
    'Add Attendance',
    'Add Fee',
  ];

  String get _pageTitle => _pageTitles[_selectedIndex];

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardOverview(user: widget.user, service: _dataService),
      RecordListScreen(type: RecordType.student, service: _dataService),
      RecordListScreen(type: RecordType.teacher, service: _dataService),
      AdministrativeRecordsScreen(
        type: AdministrativeRecordType.attendance,
        service: _dataService,
      ),
      AdministrativeRecordsScreen(
        type: AdministrativeRecordType.fee,
        service: _dataService,
      ),
      ProfileScreen(user: widget.user),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _pageTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      drawer: _NavigationDrawer(
        user: widget.user,
        selectedIndex: _selectedIndex,
        onSelected: (index) => setState(() => _selectedIndex = index),
      ),
      body: SafeArea(child: pages[_selectedIndex]),
      floatingActionButton: _selectedIndex >= 1 && _selectedIndex <= 4
          ? FloatingActionButton.extended(
              onPressed: _openSelectedForm,
              icon: const Icon(Icons.add),
              label: Text(_addLabels[_selectedIndex]),
            )
          : null,
    );
  }

  void _openSelectedForm() {
    if (_selectedIndex == 1 || _selectedIndex == 2) {
      _openRecordForm(
        context,
        _selectedIndex == 1 ? RecordType.student : RecordType.teacher,
        _dataService,
      );
      return;
    }

    final type = _selectedIndex == 3
        ? AdministrativeRecordType.attendance
        : AdministrativeRecordType.fee;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AdministrativeRecordFormScreen(type: type, service: _dataService),
      ),
    );
  }
}

class _NavigationDrawer extends StatelessWidget {
  const _NavigationDrawer({
    required this.user,
    required this.selectedIndex,
    required this.onSelected,
  });

  final User user;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const destinations = [
      (label: 'Dashboard', icon: Icons.dashboard_outlined),
      (label: 'Students', icon: Icons.school_outlined),
      (label: 'Teachers', icon: Icons.badge_outlined),
      (label: 'Attendance', icon: Icons.event_available_outlined),
      (label: 'Fees', icon: Icons.payments_outlined),
      (label: 'Profile', icon: Icons.person_outline),
    ];
    return NavigationDrawer(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        Navigator.pop(context);
        onSelected(index);
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 22, 16, 20),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(
                  'assets/images/school_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Al-Nawawi School',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
        for (var index = 0; index < destinations.length; index++)
          NavigationDrawerDestination(
            icon: Icon(destinations[index].icon),
            label: Text(destinations[index].label),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(28, 12, 28, 12),
          child: Divider(),
        ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Sign out'),
          onTap: () async {
            Navigator.pop(context);
            try {
              await AuthService().signOut();
            } catch (error) {
              if (context.mounted) {
                _showSnackbar(context, authErrorMessage(error));
              }
            }
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
          child: Text(
            user.email ?? '',
            style: Theme.of(context).textTheme.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class DashboardOverview extends StatelessWidget {
  const DashboardOverview({
    super.key,
    required this.user,
    required this.service,
  });

  final User user;
  final SchoolDataService service;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: AuthService().watchUser(user.uid),
      builder: (context, profileSnapshot) {
        final fullName =
            profileSnapshot.data?.data()?['fullName'] as String? ??
            user.displayName ??
            user.email?.split('@').first ??
            'there';
        return LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 1000
                ? 1100.0
                : constraints.maxWidth;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _WelcomeCard(name: fullName),
                      const SizedBox(height: 26),
                      Text(
                        'School overview',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, cardConstraints) {
                          final columns = cardConstraints.maxWidth >= 760
                              ? 3
                              : 1;
                          final cardWidth = columns == 1
                              ? cardConstraints.maxWidth
                              : (cardConstraints.maxWidth - 28) / columns;
                          return Wrap(
                            spacing: 14,
                            runSpacing: 14,
                            children: [
                              _MetricCard(
                                width: cardWidth,
                                title: 'Total students',
                                icon: Icons.school_outlined,
                                color: const Color(0xFF2878C8),
                                stream: service.watchRecords(
                                  RecordType.student,
                                ),
                              ),
                              _MetricCard(
                                width: cardWidth,
                                title: 'Total teachers',
                                icon: Icons.badge_outlined,
                                color: const Color(0xFF38A58C),
                                stream: service.watchRecords(
                                  RecordType.teacher,
                                ),
                              ),
                              _MetricCard(
                                width: cardWidth,
                                title: 'Total classes',
                                icon: Icons.meeting_room_outlined,
                                color: const Color(0xFFEB9A42),
                                stream: service.watchRecords(
                                  RecordType.student,
                                ),
                                countUniqueClasses: true,
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 26),
                      Text(
                        'Quick access',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 14),
                      const _QuickAccessCard(),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1F5E9E), Color(0xFF3188D0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WELCOME BACK',
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: Colors.white70, letterSpacing: 1.2),
                ),
                const SizedBox(height: 8),
                Text(
                  'Hello, $name',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Here is what is happening at your school today.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.auto_awesome_outlined,
            size: 44,
            color: Colors.white70,
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
    this.countUniqueClasses = false,
  });

  final double width;
  final String title;
  final IconData icon;
  final Color color;
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final bool countUniqueClasses;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              final records = snapshot.data?.docs ?? [];
              final count = snapshot.hasError
                  ? '—'
                  : snapshot.connectionState == ConnectionState.waiting
                  ? '…'
                  : countUniqueClasses
                  ? records
                        .map((record) => record.data()['className'] as String?)
                        .whereType<String>()
                        .map((value) => value.trim())
                        .where((value) => value.isNotEmpty)
                        .toSet()
                        .length
                        .toString()
                  : records.length.toString();
              return Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          count,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  if (snapshot.hasError)
                    const Tooltip(
                      message: 'Unable to load data',
                      child: Icon(Icons.error_outline, color: Colors.red),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(
              Icons.tips_and_updates_outlined,
              color: SchoolManagementApp.blue,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Use the menu to manage students, teachers, attendance, fees, and your profile.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RecordListScreen extends StatelessWidget {
  const RecordListScreen({
    super.key,
    required this.type,
    required this.service,
  });

  final RecordType type;
  final SchoolDataService service;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: service.watchRecords(type),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _MessageState(
            icon: Icons.cloud_off_outlined,
            title: 'Could not load ${type.title.toLowerCase()}',
            message: snapshot.error.toString(),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final records = [...?snapshot.data?.docs];
        records.sort((a, b) {
          final aDate = a.data()['createdAt'];
          final bDate = b.data()['createdAt'];
          if (aDate is Timestamp && bDate is Timestamp) {
            return bDate.compareTo(aDate);
          }
          return 0;
        });
        if (records.isEmpty) {
          return _MessageState(
            icon: type.icon,
            title: 'No ${type.title.toLowerCase()} yet',
            message:
                'Add your first ${type.singular.toLowerCase()} to get started.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
          itemCount: records.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final record = records[index];
            final values = record.data();
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFEAF3FC),
                  foregroundColor: SchoolManagementApp.blue,
                  child: Icon(type.icon),
                ),
                title: Text(
                  values['fullName'] as String? ?? 'Unnamed ${type.singular}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(_recordSubtitle(type, values)),
                ),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Record actions',
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openRecordForm(context, type, service, record: record);
                    } else if (action == 'delete') {
                      _confirmDelete(context, type, service, record);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Edit'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.delete_outline),
                        title: Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

String _recordSubtitle(RecordType type, Map<String, dynamic> values) {
  if (type == RecordType.student) {
    final className = values['className'] as String? ?? 'No class';
    final studentId = values['studentId'] as String? ?? '';
    return studentId.isEmpty ? className : '$studentId  •  $className';
  }
  final subject = values['subject'] as String? ?? 'No subject';
  final teacherId = values['teacherId'] as String? ?? '';
  return teacherId.isEmpty ? subject : '$teacherId  •  $subject';
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 50, color: SchoolManagementApp.blue),
            const SizedBox(height: 14),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _openRecordForm(
  BuildContext context,
  RecordType type,
  SchoolDataService service, {
  QueryDocumentSnapshot<Map<String, dynamic>>? record,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          RecordFormScreen(type: type, service: service, record: record),
    ),
  );
}

Future<void> _confirmDelete(
  BuildContext context,
  RecordType type,
  SchoolDataService service,
  QueryDocumentSnapshot<Map<String, dynamic>> record,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Delete ${type.singular.toLowerCase()}?'),
      content: const Text('This action cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await service.deleteRecord(type, record.id);
    if (context.mounted) _showSnackbar(context, '${type.singular} deleted.');
  } catch (error) {
    if (context.mounted) _showSnackbar(context, error.toString());
  }
}

class RecordFormScreen extends StatefulWidget {
  const RecordFormScreen({
    super.key,
    required this.type,
    required this.service,
    this.record,
  });

  final RecordType type;
  final SchoolDataService service;
  final QueryDocumentSnapshot<Map<String, dynamic>>? record;

  @override
  State<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends State<RecordFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  String? _gender;
  bool _saving = false;

  bool get _isEditing => widget.record != null;

  @override
  void initState() {
    super.initState();
    final values = widget.record?.data() ?? <String, dynamic>{};
    for (final field in widget.type.fields) {
      final value = values[field.key]?.toString() ?? '';
      if (field.isGender) {
        _gender = value.isEmpty ? null : value;
      } else {
        _controllers[field.key] = TextEditingController(text: value);
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final values = <String, dynamic>{};
    for (final field in widget.type.fields) {
      if (field.isGender) {
        values[field.key] = _gender;
      } else if (field.isNumber) {
        values[field.key] = int.parse(_controllers[field.key]!.text.trim());
      } else {
        values[field.key] = _controllers[field.key]!.text.trim();
      }
    }
    try {
      await widget.service.saveRecord(
        widget.type,
        documentId: widget.record?.id,
        values: values,
      );
      if (mounted) {
        _showSnackbar(
          context,
          '${widget.type.singular} ${_isEditing ? 'updated' : 'added'}.',
        );
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) _showSnackbar(context, error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_isEditing ? 'Edit' : 'Add'} ${widget.type.singular}'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          for (
                            var i = 0;
                            i < widget.type.fields.length;
                            i++
                          ) ...[
                            _buildField(widget.type.fields[i]),
                            if (i < widget.type.fields.length - 1)
                              const SizedBox(height: 16),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEditing
                                ? 'Save changes'
                                : 'Add ${widget.type.singular}',
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(RecordField field) {
    if (field.isGender) {
      return DropdownButtonFormField<String>(
        initialValue: _gender,
        decoration: InputDecoration(
          labelText: field.label,
          prefixIcon: const Icon(Icons.wc_outlined),
        ),
        items: const [
          DropdownMenuItem(value: 'Female', child: Text('Female')),
          DropdownMenuItem(value: 'Male', child: Text('Male')),
          DropdownMenuItem(value: 'Other', child: Text('Other')),
        ],
        onChanged: _saving ? null : (value) => setState(() => _gender = value),
        validator: (value) => value == null ? 'Select a gender.' : null,
      );
    }
    return TextFormField(
      controller: _controllers[field.key],
      keyboardType: field.isNumber
          ? TextInputType.number
          : field.isEmail
          ? TextInputType.emailAddress
          : field.isPhone
          ? TextInputType.phone
          : TextInputType.text,
      textCapitalization: field.isEmail
          ? TextCapitalization.none
          : TextCapitalization.words,
      decoration: InputDecoration(
        labelText: field.label,
        prefixIcon: Icon(_fieldIcon(field)),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return '${field.label} is required.';
        if (field.isNumber) {
          final age = int.tryParse(text);
          if (age == null || age < 1 || age > 120) {
            return 'Enter a valid age.';
          }
        }
        if (field.isEmail &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
          return 'Enter a valid email address.';
        }
        return null;
      },
    );
  }
}

IconData _fieldIcon(RecordField field) {
  if (field.isNumber) return Icons.cake_outlined;
  if (field.isEmail) return Icons.mail_outline;
  if (field.isPhone) return Icons.phone_outlined;
  if (field.key.contains('Id')) return Icons.tag;
  if (field.key == 'className') return Icons.class_outlined;
  if (field.key == 'subject') return Icons.menu_book_outlined;
  return Icons.person_outline;
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: AuthService().watchUser(user.uid),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _MessageState(
                icon: Icons.error_outline,
                title: 'Profile could not be loaded',
                message: snapshot.error.toString(),
              );
            }
            final values = snapshot.data?.data() ?? {};
            final name =
                values['fullName'] as String? ??
                user.displayName ??
                'School administrator';
            return ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 36,
                          backgroundColor: Color(0xFFEAF3FC),
                          child: Icon(
                            Icons.person_outline,
                            size: 38,
                            color: SchoolManagementApp.blue,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email ?? '',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.black54),
                        ),
                        const SizedBox(height: 22),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.business_outlined),
                          title: const Text('School'),
                          subtitle: const Text('Imam Al-Nawawi School'),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.verified_user_outlined),
                          title: const Text('Account'),
                          subtitle: const Text('School administrator'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await AuthService().signOut();
                    } catch (error) {
                      if (context.mounted) {
                        _showSnackbar(context, authErrorMessage(error));
                      }
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

void _showSnackbar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
