import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/administrative_record.dart';
import '../services/school_data_service.dart';

class AdministrativeRecordsScreen extends StatelessWidget {
  const AdministrativeRecordsScreen({
    super.key,
    required this.type,
    required this.service,
  });

  final AdministrativeRecordType type;
  final SchoolDataService service;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: service.watchAdministrativeRecords(type),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _AdministrationMessage(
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
          final firstDate = _toDate(a.data()[type.dateField]);
          final secondDate = _toDate(b.data()[type.dateField]);
          if (firstDate != null && secondDate != null) {
            return secondDate.compareTo(firstDate);
          }
          return 0;
        });
        if (records.isEmpty) {
          return _AdministrationMessage(
            icon: type.icon,
            title: 'No ${type.title.toLowerCase()} records yet',
            message: 'Add a record to get started.',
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
                  values['studentName'] as String? ?? 'Unnamed student',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(_recordSummary(type, values)),
                ),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Record actions',
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openAdministrationForm(
                        context,
                        type,
                        service,
                        record: record,
                      );
                    } else if (action == 'delete') {
                      _confirmAdministrationDelete(
                        context,
                        type,
                        service,
                        record,
                      );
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

class AdministrativeRecordFormScreen extends StatefulWidget {
  const AdministrativeRecordFormScreen({
    super.key,
    required this.type,
    required this.service,
    this.record,
  });

  final AdministrativeRecordType type;
  final SchoolDataService service;
  final QueryDocumentSnapshot<Map<String, dynamic>>? record;

  @override
  State<AdministrativeRecordFormScreen> createState() =>
      _AdministrativeRecordFormScreenState();
}

class _AdministrativeRecordFormScreenState
    extends State<AdministrativeRecordFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _studentId = TextEditingController();
  final _studentName = TextEditingController();
  final _amount = TextEditingController();
  DateTime _date = DateTime.now();
  String? _status;
  bool _saving = false;

  bool get _isEditing => widget.record != null;
  bool get _isFee => widget.type == AdministrativeRecordType.fee;

  @override
  void initState() {
    super.initState();
    final values = widget.record?.data() ?? <String, dynamic>{};
    _studentId.text = values['studentId'] as String? ?? '';
    _studentName.text = values['studentName'] as String? ?? '';
    _amount.text = values['amount']?.toString() ?? '';
    _date = _toDate(values[widget.type.dateField]) ?? DateTime.now();
    final status = values['status'] as String?;
    _status = widget.type.statuses.contains(status)
        ? status
        : widget.type.statuses.first;
  }

  @override
  void dispose() {
    _studentId.dispose();
    _studentName.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: _isFee ? 'Select due date' : 'Select attendance date',
    );
    if (selected != null && mounted) {
      setState(() => _date = selected);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final recordDate = DateTime(_date.year, _date.month, _date.day);
    final values = <String, dynamic>{
      'studentId': _studentId.text.trim(),
      'studentName': _studentName.text.trim(),
      widget.type.dateField: Timestamp.fromDate(recordDate),
      'status': _status,
      if (_isFee) 'amount': double.parse(_amount.text.trim()),
    };
    try {
      await widget.service.saveAdministrativeRecord(
        widget.type,
        documentId: widget.record?.id,
        values: values,
      );
      if (mounted) {
        _showMessage(
          context,
          '${widget.type.singular} ${_isEditing ? 'updated' : 'added'}.',
        );
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) _showMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${_isEditing ? 'Edit' : 'Add'} ${widget.type.singular.toLowerCase()}',
        ),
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
                          TextFormField(
                            controller: _studentId,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Student ID',
                              prefixIcon: Icon(Icons.tag),
                            ),
                            validator: _requiredValidator('Student ID'),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _studentName,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: _isFee
                                ? TextInputAction.next
                                : TextInputAction.done,
                            decoration: const InputDecoration(
                              labelText: 'Student name',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: _requiredValidator('Student name'),
                          ),
                          if (_isFee) ...[
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _amount,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                labelText: 'Amount',
                                prefixIcon: Icon(Icons.payments_outlined),
                              ),
                              validator: (value) {
                                final amount = double.tryParse(
                                  value?.trim() ?? '',
                                );
                                if (amount == null || amount <= 0) {
                                  return 'Enter an amount greater than zero.';
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 16),
                          InputDecorator(
                            decoration: InputDecoration(
                              labelText: _isFee ? 'Due date' : 'Date',
                              prefixIcon: const Icon(Icons.calendar_today),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(child: Text(_formatDate(_date))),
                                TextButton(
                                  onPressed: _saving ? null : _selectDate,
                                  child: const Text('Choose'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            initialValue: _status,
                            decoration: InputDecoration(
                              labelText: _isFee ? 'Payment status' : 'Status',
                              prefixIcon: Icon(
                                _isFee
                                    ? Icons.receipt_long_outlined
                                    : Icons.fact_check_outlined,
                              ),
                            ),
                            items: widget.type.statuses
                                .map(
                                  (status) => DropdownMenuItem(
                                    value: status,
                                    child: Text(status),
                                  ),
                                )
                                .toList(),
                            onChanged: _saving
                                ? null
                                : (value) => setState(() => _status = value),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEditing
                                ? 'Save changes'
                                : 'Add ${widget.type.singular.toLowerCase()}',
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
}

Future<void> _openAdministrationForm(
  BuildContext context,
  AdministrativeRecordType type,
  SchoolDataService service, {
  QueryDocumentSnapshot<Map<String, dynamic>>? record,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AdministrativeRecordFormScreen(
        type: type,
        service: service,
        record: record,
      ),
    ),
  );
}

Future<void> _confirmAdministrationDelete(
  BuildContext context,
  AdministrativeRecordType type,
  SchoolDataService service,
  QueryDocumentSnapshot<Map<String, dynamic>> record,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Delete ${type.singular.toLowerCase()} record?'),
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
    await service.deleteAdministrativeRecord(type, record.id);
    if (context.mounted) {
      _showMessage(context, '${type.singular} record deleted.');
    }
  } catch (error) {
    if (context.mounted) _showMessage(context, error.toString());
  }
}

String _recordSummary(
  AdministrativeRecordType type,
  Map<String, dynamic> values,
) {
  final date = _toDate(values[type.dateField]);
  final formattedDate = date == null ? 'Date unavailable' : _formatDate(date);
  final studentId = values['studentId'] as String? ?? '';
  final status = values['status'] as String? ?? 'Unknown';
  final prefix = studentId.isEmpty ? '' : '$studentId  •  ';
  if (type == AdministrativeRecordType.fee) {
    final amount = values['amount'];
    final amountText = amount is num ? amount.toStringAsFixed(2) : '—';
    return '$prefix$amountText  •  $status  •  Due $formattedDate';
  }
  return '$prefix$status  •  $formattedDate';
}

DateTime? _toDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

String _formatDate(DateTime date) {
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${date.year}-${twoDigits(date.month)}-${twoDigits(date.day)}';
}

String? Function(String?) _requiredValidator(String label) {
  return (value) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;
}

class _AdministrationMessage extends StatelessWidget {
  const _AdministrationMessage({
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
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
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

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
