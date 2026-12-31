import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../core/network/api_client.dart';
import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';
import '../../shared/widgets/profile_avatar.dart';
import 'saved_talent_store.dart';

class EmployerSavedTalentScreen extends StatefulWidget {
  const EmployerSavedTalentScreen({super.key});
  @override
  State<EmployerSavedTalentScreen> createState() =>
      _EmployerSavedTalentScreenState();
}

class _EmployerSavedTalentScreenState extends State<EmployerSavedTalentScreen> {
  final _api = RohobotApiService();
  final _store = SavedTalentStore();
  late Future<List<Map<String, dynamic>>> _candidates = _load();
  Future<List<Map<String, dynamic>>> _load() async {
    final ids = await _store.getIds();
    final rows = portalMapList(await _api.listCandidates());
    return rows.where((row) => ids.contains(row['id']?.toString())).toList();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _candidates = next);
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _remove(Map<String, dynamic> candidate) async {
    final id = candidate['id']?.toString();
    if (id == null) return;
    await _store.toggle(id);
    if (mounted) setState(() => _candidates = _load());
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Saved Candidates',
    description: 'Your shortlisted professionals.',
    icon: Icons.bookmark_outline,
    onRefresh: _refresh,
    children: [
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _candidates,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return PortalCard(
              child: Column(
                children: [
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _candidates = _load()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) {
            return const PortalDashedEmptyState(
              message: 'No saved candidates yet',
              subtitle:
                  'Click the bookmark icon on a candidate to save them here.',
              icon: Icons.bookmark_border,
              minHeight: 220,
            );
          }
          return Column(
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: PortalCard(
                      child: Row(
                        children: [
                          ProfileAvatar(
                            sources: [row],
                            name: portalString(row, [
                              'full_name',
                              'name',
                            ], fallback: 'Professional'),
                            radius: 21,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  portalString(row, [
                                    'full_name',
                                    'name',
                                  ], fallback: 'Professional'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${portalString(row, ['professional_category'], fallback: 'Healthcare professional')} · ${portalString(row, ['current_location'], fallback: 'Location not provided')}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.slate500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove from saved candidates',
                            onPressed: () => _remove(row),
                            icon: const Icon(
                              Icons.bookmark,
                              color: AppColors.accent600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    ],
  );
}

class EmployerOrganizationScreen extends StatefulWidget {
  const EmployerOrganizationScreen({super.key});
  @override
  State<EmployerOrganizationScreen> createState() =>
      _EmployerOrganizationScreenState();
}

class _EmployerOrganizationScreenState
    extends State<EmployerOrganizationScreen> {
  final _api = RohobotApiService();
  late Future<dynamic> _organization = _load();
  final _fields = <String, TextEditingController>{};
  bool _editing = false;
  bool _organizationValueIsEmpty = false;
  bool _saving = false;
  String? _error;
  String? _success;
  Future<dynamic> _load() async {
    try {
      return await _api.getMyOrganization();
    } on ApiException catch (error) {
      if (error.statusCode == 404) return <String, dynamic>{};
      rethrow;
    }
  }

  Future<void> _refresh() async {
    if (_editing) return;
    for (final controller in _fields.values) {
      controller.dispose();
    }
    _fields.clear();
    final next = _load();
    setState(() {
      _organization = next;
      _error = null;
      _success = null;
    });
    try {
      await next;
    } catch (_) {}
  }

  static const _keys = <String, String>{
    'organization_name': 'Organization name',
    'organization_type': 'Organization type',
    'tin_number': 'TIN number',
    'website': 'Website',
    'country': 'Country',
    'region': 'Region',
    'city': 'City',
    'address': 'Address',
    'hr_email': 'HR email',
    'hr_phone': 'HR phone',
  };

  void _prepare(dynamic value) {
    final data = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    for (final key in _keys.keys) {
      _fields.putIfAbsent(
        key,
        () => TextEditingController(
          text:
              data[key]?.toString() ??
              (key == 'country'
                  ? 'Ethiopia'
                  : key == 'organization_type'
                  ? 'Hospital'
                  : ''),
        ),
      );
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
      _success = null;
    });
    try {
      final body = <String, dynamic>{
        for (final entry in _fields.entries) entry.key: entry.value.text.trim(),
      };
      if (body['organization_name']?.isEmpty ?? true) {
        setState(() => _error = 'Enter your organization name.');
        return;
      }
      if (body['city']?.isEmpty ?? true) {
        setState(() => _error = 'Enter your organization city.');
        return;
      }
      if (body['hr_phone']?.isEmpty ?? true) {
        setState(() => _error = 'Enter an HR phone number.');
        return;
      }
      if (body['hr_email']?.isEmpty ?? true) {
        setState(() => _error = 'Enter an HR email address.');
        return;
      }
      if (_organizationValueIsEmpty) {
        await _api.createOrganization(body);
      } else {
        await _api.updateOrganization(body);
      }
      if (mounted) {
        setState(() {
          _editing = false;
          _success = _organizationValueIsEmpty
              ? 'Organization profile created.'
              : 'Organization profile updated.';
          _organization = _load();
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        if (error is OfflineQueuedException) {
          setState(() {
            _editing = false;
            _error = null;
            _success = error.message;
            _organization = _load();
          });
        } else {
          setState(() => _error = error.message);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save organization profile.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Organization profile',
    description: 'Manage your organization details and contact information.',
    icon: Icons.domain_outlined,
    onRefresh: _refresh,
    children: [
      FutureBuilder<dynamic>(
        future: _organization,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return _organizationError(snapshot.error.toString());
          }
          final data = snapshot.data is Map
              ? Map<String, dynamic>.from(snapshot.data as Map)
              : <String, dynamic>{};
          _organizationValueIsEmpty = data.isEmpty;
          if (_organizationValueIsEmpty) _editing = true;
          _prepare(data);
          return PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _organizationValueIsEmpty
                            ? 'Create organization profile'
                            : 'Organization details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!_organizationValueIsEmpty)
                      TextButton.icon(
                        onPressed: () => setState(() => _editing = !_editing),
                        icon: Icon(
                          _editing ? Icons.close : Icons.edit_outlined,
                          size: 16,
                        ),
                        label: Text(_editing ? 'Cancel' : 'Edit profile'),
                      ),
                  ],
                ),
                const Divider(height: 20),
                if (_editing) ...[
                  for (final entry in _keys.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: entry.key == 'organization_type'
                          ? DropdownButtonFormField<String>(
                              initialValue:
                                  const [
                                    'Hospital',
                                    'Clinic',
                                    'Health Center',
                                    'NGO',
                                    'Other',
                                  ].contains(_fields[entry.key]!.text)
                                  ? _fields[entry.key]!.text
                                  : 'Hospital',
                              decoration: InputDecoration(
                                labelText: entry.value,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Hospital',
                                  child: Text('Hospital'),
                                ),
                                DropdownMenuItem(
                                  value: 'Clinic',
                                  child: Text('Clinic'),
                                ),
                                DropdownMenuItem(
                                  value: 'Health Center',
                                  child: Text('Health Center'),
                                ),
                                DropdownMenuItem(
                                  value: 'NGO',
                                  child: Text('NGO'),
                                ),
                                DropdownMenuItem(
                                  value: 'Other',
                                  child: Text('Other'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  _fields[entry.key]!.text = value;
                                }
                              },
                            )
                          : TextField(
                              controller: _fields[entry.key],
                              decoration: InputDecoration(
                                labelText: entry.value,
                              ),
                            ),
                    ),
                  if (_error != null) _notice(_error!, isError: true),
                  if (_success != null) _notice(_success!),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save organization profile'),
                  ),
                ] else ...[
                  for (final entry in _keys.entries)
                    _infoRow(
                      entry.value,
                      portalString(data, [entry.key], fallback: 'Not provided'),
                    ),
                  const SizedBox(height: 10),
                  _status(
                    data['verification_status']?.toString() ?? 'Not submitted',
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ],
  );

  Widget _infoRow(String key, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          key,
          style: const TextStyle(fontSize: 11, color: AppColors.slate500),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.slate800,
          ),
        ),
      ],
    ),
  );
  Widget _status(String value) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: AppColors.primary50,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      'Verification status: $value',
      style: const TextStyle(
        fontSize: 12,
        color: AppColors.primary800,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
  Widget _notice(String text, {bool isError = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: TextStyle(
        color: isError ? AppColors.error : AppColors.primary700,
        fontSize: 12,
      ),
    ),
  );
  Widget _organizationError(String text) => PortalCard(
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.error),
        ),
        TextButton(
          onPressed: () => setState(() => _organization = _load()),
          child: const Text('Try again'),
        ),
      ],
    ),
  );
}

class EmployerOrganizationDocumentsScreen extends StatefulWidget {
  const EmployerOrganizationDocumentsScreen({
    super.key,
    this.onBackToOrganization,
  });
  final VoidCallback? onBackToOrganization;
  @override
  State<EmployerOrganizationDocumentsScreen> createState() =>
      _EmployerOrganizationDocumentsScreenState();
}

class _EmployerOrganizationDocumentsScreenState
    extends State<EmployerOrganizationDocumentsScreen> {
  final _api = RohobotApiService();
  late Future<List<Map<String, dynamic>>> _documents = _load();
  String _type = 'business_license';
  PlatformFile? _selectedFile;
  bool _uploading = false;
  Object? _busyDocumentId;
  String? _error;
  String? _success;

  Future<List<Map<String, dynamic>>> _load() async =>
      portalMapList(await _api.listOrganizationDocuments());

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _documents = next);
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _pickFile() async {
    setState(() {
      _error = null;
      _success = null;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (file != null && mounted) setState(() => _selectedFile = file);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not open the device file picker.');
      }
    }
  }

  Future<void> _upload() async {
    final file = _selectedFile;
    if (file == null) {
      setState(() => _error = 'Choose a document file first.');
      return;
    }
    setState(() {
      _uploading = true;
      _error = null;
      _success = null;
    });
    try {
      if ((await file.length() ?? 0) > 10 * 1024 * 1024) {
        throw const ApiException(413, 'Documents must be 10 MB or smaller.');
      }
      final bytes = await file.readAsBytes();
      await _api.uploadOrganizationDocument(
        fields: {'document_type': _type},
        file: http.MultipartFile.fromBytes(
          'document_file',
          bytes,
          filename: file.name,
        ),
      );
      if (mounted) {
        setState(() {
          _selectedFile = null;
          _success = 'Document uploaded for verification.';
          _documents = _load();
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not upload the document. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> document) async {
    final id = document['id'];
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete document?'),
        content: const Text(
          'This removes the organization document from your verification file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep document'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() {
      _busyDocumentId = id;
      _error = null;
    });
    try {
      await _api.deleteOrganizationDocument(id);
      if (mounted) {
        setState(() {
          _success = 'Document deleted.';
          _documents = _load();
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not delete the document.');
    } finally {
      if (mounted) setState(() => _busyDocumentId = null);
    }
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Organization documents',
    description:
        'Upload and manage documents required for organization verification.',
    icon: Icons.description_outlined,
    onRefresh: _refresh,
    children: [
      if (widget.onBackToOrganization != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.onBackToOrganization,
            icon: const Icon(Icons.arrow_back, size: 16),
            label: const Text('Back to organization profile'),
          ),
        ),
      PortalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Upload a verification document',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 13),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Document type'),
              items: const [
                DropdownMenuItem(
                  value: 'business_license',
                  child: Text('Business license'),
                ),
                DropdownMenuItem(
                  value: 'registration_certificate',
                  child: Text('Registration certificate'),
                ),
                DropdownMenuItem(
                  value: 'tax_certificate',
                  child: Text('Tax certificate'),
                ),
                DropdownMenuItem(
                  value: 'healthcare_license',
                  child: Text('Healthcare license'),
                ),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (value) => setState(() => _type = value ?? _type),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _uploading ? null : _pickFile,
              icon: const Icon(Icons.attach_file),
              label: Text(
                _selectedFile?.name ?? 'Choose document file',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Select a document to upload for verification. PDF, JPG, and PNG are accepted (up to 10 MB).',
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: AppColors.slate500,
              ),
            ),
            const SizedBox(height: 12),
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            if (_success != null)
              Text(
                _success!,
                style: const TextStyle(
                  color: AppColors.primary700,
                  fontSize: 12,
                ),
              ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _uploading ? null : _upload,
              child: _uploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Upload document'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      const Text(
        'Uploaded documents',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      const SizedBox(height: 8),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _documents,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) return _retry(snapshot.error.toString());
          final docs = snapshot.data ?? const [];
          if (docs.isEmpty) {
            return const PortalEmptyState(
              message: 'No documents uploaded yet.',
              icon: Icons.folder_open_outlined,
            );
          }
          return Column(
            children: docs
                .map(
                  (doc) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PortalCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.insert_drive_file_outlined,
                            color: AppColors.primary700,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  portalString(
                                    doc,
                                    ['document_type'],
                                    fallback: 'Verification document',
                                  ).replaceAll('_', ' '),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  portalString(doc, [
                                    'verification_status',
                                    'status',
                                  ], fallback: 'Pending review'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.slate500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete document',
                            onPressed: _busyDocumentId == doc['id']
                                ? null
                                : () => _delete(doc),
                            icon: _busyDocumentId == doc['id']
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.error,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    ],
  );
  Widget _retry(String message) => PortalCard(
    child: Column(
      children: [
        Text(message, style: const TextStyle(color: AppColors.error)),
        TextButton(
          onPressed: () => setState(() => _documents = _load()),
          child: const Text('Try again'),
        ),
      ],
    ),
  );
}

class EmployerPlacementsScreen extends StatefulWidget {
  const EmployerPlacementsScreen({super.key});
  @override
  State<EmployerPlacementsScreen> createState() =>
      _EmployerPlacementsScreenState();
}

class _EmployerPlacementsScreenState extends State<EmployerPlacementsScreen> {
  final _api = RohobotApiService();
  late Future<List<Map<String, dynamic>>> _rows = _load();
  String? _error;
  Object? _busyId;

  Future<List<Map<String, dynamic>>> _load() async {
    final results = await Future.wait([
      _api.listOrganizationApplications(),
      _api.getAllProfessionalHistory(),
    ]);
    final history = portalMapList(results[1]);
    final historyByApplication = <String, Map<String, dynamic>>{};
    for (final entry in history) {
      final application = entry['application'];
      final id = application is Map
          ? application['id']?.toString()
          : application?.toString();
      if (id != null) historyByApplication[id] = entry;
    }
    return portalMapList(results[0])
        .where(
          (row) =>
              row['request_type'] == 'interview' &&
              !const {
                'declined',
                'expired',
              }.contains(row['status']?.toString().toLowerCase()),
        )
        .map((application) {
          final historyRow =
              historyByApplication[application['id']?.toString()];
          final historyStatus = historyRow == null
              ? ''
              : portalString(historyRow, [
                  'history_type_display',
                  'history_type',
                  'event_type',
                  'status',
                ]);
          final stage = historyStatus.isNotEmpty
              ? historyStatus.replaceAll('_', ' ')
              : portalString(application, [
                  'status',
                ], fallback: 'Pending').replaceAll('_', ' ');
          return <String, dynamic>{
            ...application,
            'stage': stage,
            'history_id': historyRow?['id'],
            'start_date': historyRow == null
                ? ''
                : portalString(historyRow, [
                    'employment_start_date',
                    'start_date',
                    'hired_at',
                  ]),
            'end_date': historyRow == null
                ? ''
                : portalString(historyRow, ['end_date', 'employment_end_date']),
            'follow_up_date': historyRow == null
                ? ''
                : portalString(historyRow, [
                    'follow_up_date',
                    'followup_date',
                    'follow_up_at',
                  ]),
          };
        })
        .toList();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _rows = next;
      _error = null;
    });
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _markHired(Map<String, dynamic> row) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm hiring decision'),
        content: Text(
          'Mark ${portalString(row, ['professional_name'], fallback: 'this professional')} as hired?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm hire'),
          ),
        ],
      ),
    );
    if (accepted != true) return;
    final id = row['id'];
    setState(() {
      _busyId = id;
      _error = null;
    });
    try {
      await _api.markApplicationHired(id);
      if (mounted) setState(() => _rows = _load());
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _endEmployment(Map<String, dynamic> row) async {
    final historyId = row['history_id'];
    if (historyId == null) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm employment ended'),
        content: const Text('Mark this employment as ended?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (accepted != true) return;
    setState(() {
      _busyId = row['id'];
      _error = null;
    });
    try {
      await _api.endEmployment(historyId);
      if (mounted) setState(() => _rows = _load());
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Placements',
    description: 'Track candidate interviews and employment status.',
    icon: Icons.work_outline,
    onRefresh: _refresh,
    children: [
      if (_error != null)
        Text(_error!, style: const TextStyle(color: AppColors.error)),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return PortalCard(
              child: Column(
                children: [
                  Text(snapshot.error.toString()),
                  TextButton(
                    onPressed: () => setState(() => _rows = _load()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) {
            return const PortalEmptyState(
              message: 'No interview or placement records found.',
              icon: Icons.work_history_outlined,
            );
          }
          return Column(
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: PortalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            portalString(row, [
                              'professional_name',
                            ], fallback: 'Professional'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${portalString(row, ['description'], fallback: 'Interview request')} · ${portalString(row, ['organization_name'], fallback: 'Organization')}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.slate600,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Stage: ${portalString(row, ['stage'])} · Start: ${portalString(row, ['start_date'], fallback: 'Not provided')}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.slate500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final item in [
                            (
                              'Interview date',
                              portalString(row, [
                                'proposed_interview_date',
                                'interview_date',
                              ], fallback: 'Not provided'),
                            ),
                            (
                              'Location',
                              portalString(row, [
                                'address',
                                'meeting_link',
                              ], fallback: 'Not provided'),
                            ),
                            (
                              'End date',
                              portalString(row, [
                                'end_date',
                              ], fallback: 'Not provided'),
                            ),
                            (
                              'Follow-up',
                              portalString(row, [
                                'follow_up_date',
                              ], fallback: 'Not provided'),
                            ),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '${item.$1}: ${item.$2}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.slate500,
                                ),
                              ),
                            ),
                          if (row['stage'].toString().toLowerCase() ==
                              'interviewed')
                            Padding(
                              padding: const EdgeInsets.only(top: 9),
                              child: FilledButton(
                                onPressed: _busyId == row['id']
                                    ? null
                                    : () => _markHired(row),
                                child: const Text('Confirm selection'),
                              ),
                            ),
                          if (row['stage'].toString().toLowerCase().contains(
                                'hired',
                              ) &&
                              row['stage'].toString().toLowerCase() !=
                                  'unhired')
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Candidate hired.',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (row['history_id'] != null)
                                    TextButton(
                                      onPressed: _busyId == row['id']
                                          ? null
                                          : () => _endEmployment(row),
                                      child: const Text('Employment ended'),
                                    ),
                                ],
                              ),
                            ),
                          if (row['stage'].toString().toLowerCase().contains(
                            'employment ended',
                          ))
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Employment ended.',
                                style: TextStyle(
                                  color: AppColors.slate600,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    ],
  );
}

class EmployerInterviewsScreen extends StatefulWidget {
  const EmployerInterviewsScreen({super.key});
  @override
  State<EmployerInterviewsScreen> createState() =>
      _EmployerInterviewsScreenState();
}

class _EmployerInterviewsScreenState extends State<EmployerInterviewsScreen> {
  final _api = RohobotApiService();
  late Future<List<Map<String, dynamic>>> _rows = _load();
  Future<List<Map<String, dynamic>>> _load() async =>
      portalMapList(await _api.listOrganizationApplications())
          .where((row) => row['request_type'] == 'interview')
          .toList();

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _rows = next);
    try {
      await next;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Interview Management',
    description: 'Track interview requests and candidate responses.',
    icon: Icons.calendar_month_outlined,
    onRefresh: _refresh,
    children: [
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) return _error(snapshot.error.toString());
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) {
            return const PortalEmptyState(
              message: 'No interview requests found.',
              icon: Icons.event_available_outlined,
            );
          }
          return Column(
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: PortalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  portalString(row, [
                                    'professional_name',
                                  ], fallback: 'Professional'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              _badge(
                                portalString(row, [
                                  'status',
                                ], fallback: 'Pending'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            portalString(row, [
                              'description',
                            ], fallback: 'Interview request'),
                            style: const TextStyle(color: AppColors.slate600),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Deadline: ${portalString(row, ['deadline'], fallback: 'Not set')}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.slate500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    ],
  );
  Widget _error(String value) => PortalCard(
    child: Column(
      children: [
        Text(value),
        TextButton(
          onPressed: () => setState(() => _rows = _load()),
          child: const Text('Try again'),
        ),
      ],
    ),
  );
  Widget _badge(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.primary50,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      value,
      style: const TextStyle(fontSize: 10, color: AppColors.primary800),
    ),
  );
}

class EmployerRecruitmentRequestsScreen extends StatefulWidget {
  const EmployerRecruitmentRequestsScreen({super.key});
  @override
  State<EmployerRecruitmentRequestsScreen> createState() =>
      _EmployerRecruitmentRequestsScreenState();
}

class _EmployerRecruitmentRequestsScreenState
    extends State<EmployerRecruitmentRequestsScreen> {
  final _api = RohobotApiService();
  late Future<List<Map<String, dynamic>>> _rows = _load();
  late Future<List<Map<String, dynamic>>> _professionals = _api
      .listCandidates()
      .then(portalMapList);
  final _details = TextEditingController();
  final _address = TextEditingController();
  final _meetingLink = TextEditingController();
  Object? _professionalId;
  DateTime _deadline = DateTime.now().add(const Duration(days: 7));
  bool _sending = false;
  String? _error;

  Future<List<Map<String, dynamic>>> _load() async =>
      portalMapList(await _api.listOrganizationApplications());

  Future<void> _refresh() async {
    final rows = _load();
    final professionals = _api.listCandidates().then(portalMapList);
    setState(() {
      _rows = rows;
      _professionals = professionals;
      _error = null;
    });
    try {
      await Future.wait([rows, professionals]);
    } catch (_) {}
  }

  @override
  void dispose() {
    _details.dispose();
    _address.dispose();
    _meetingLink.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_professionalId == null || _details.text.trim().isEmpty) {
      setState(
        () => _error = 'Choose a professional and enter request details.',
      );
      return;
    }
    if (_address.text.trim().isEmpty && _meetingLink.text.trim().isEmpty) {
      setState(() => _error = 'Provide an address or a meeting link.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _api.createApplication({
        'professional_id': _professionalId,
        'request_type': 'interview',
        'description': _details.text.trim(),
        'deadline': _deadline.toIso8601String(),
        if (_address.text.trim().isNotEmpty) 'address': _address.text.trim(),
        if (_meetingLink.text.trim().isNotEmpty)
          'meeting_link': _meetingLink.text.trim(),
      });
      if (mounted) {
        _details.clear();
        _address.clear();
        _meetingLink.clear();
        setState(() => _rows = _load());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Interview request sent.')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not create the interview request.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Recruitment requests',
    description: 'Send and manage interview requests.',
    icon: Icons.work_outline,
    onRefresh: _refresh,
    children: [
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return PortalCard(
              child: Text(
                snapshot.error.toString(),
                style: const TextStyle(color: AppColors.error),
              ),
            );
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) {
            return const PortalEmptyState(
              message: 'No recruitment requests yet.',
              icon: Icons.outbox_outlined,
            );
          }
          return Column(
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: PortalCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${portalString(row, ['request_type'], fallback: 'Request')} · ${portalString(row, ['professional_name'], fallback: 'Professional')}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  portalString(row, ['description']),
                                  style: const TextStyle(
                                    color: AppColors.slate600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Status: ${portalString(row, ['status'], fallback: 'Pending')}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.slate500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (row['status']?.toString().toLowerCase() ==
                                  'pending' &&
                              row['id'] != null)
                            IconButton(
                              tooltip: 'Cancel request',
                              onPressed: () async {
                                try {
                                  await _api.cancelApplication(row['id']);
                                  if (mounted) setState(() => _rows = _load());
                                } catch (error) {
                                  if (mounted) {
                                    setState(() => _error = error.toString());
                                  }
                                }
                              },
                              icon: const Icon(
                                Icons.cancel_outlined,
                                color: AppColors.error,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
      const SizedBox(height: 14),
      PortalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'New request',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 10),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _professionals,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return Text(
                    snapshot.error.toString(),
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  );
                }
                final people = snapshot.data ?? const [];
                if (people.isEmpty) {
                  return const Text(
                    'No professionals are currently available.',
                    style: TextStyle(fontSize: 12, color: AppColors.slate600),
                  );
                }
                return DropdownButtonFormField<Object?>(
                  isExpanded: true,
                  initialValue: _professionalId,
                  decoration: const InputDecoration(
                    labelText: 'Professional name',
                  ),
                  items: people
                      .where((row) => row['id'] != null)
                      .map(
                        (row) => DropdownMenuItem<Object?>(
                          value: row['id'],
                          child: Text(
                            portalProfessionalName(row),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _professionalId = value),
                );
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _details,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Details'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _deadline,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null && mounted) {
                  setState(
                    () => _deadline = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      _deadline.hour,
                      _deadline.minute,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                'Deadline: ${_deadline.toLocal().toString().substring(0, 16)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _address,
              decoration: const InputDecoration(
                labelText: 'Address (optional)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _meetingLink,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Meeting link (optional)',
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Provide an address or a meeting link. Only interview requests are available.',
              style: TextStyle(fontSize: 11, color: AppColors.slate500),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: _sending ? null : _send,
                child: _sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Send request'),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class EmployerSubscriptionScreen extends StatefulWidget {
  const EmployerSubscriptionScreen({super.key});
  @override
  State<EmployerSubscriptionScreen> createState() =>
      _EmployerSubscriptionScreenState();
}

class _EmployerSubscriptionScreenState
    extends State<EmployerSubscriptionScreen> {
  final _api = RohobotApiService();
  late Future<List<Map<String, dynamic>>> _subscriptions = _loadSubscriptions();
  late Future<List<Map<String, dynamic>>> _payments = _loadPayments();
  Future<List<Map<String, dynamic>>> _loadSubscriptions() async =>
      portalMapList(await _api.getCurrentSubscription());
  Future<List<Map<String, dynamic>>> _loadPayments() async =>
      portalMapList(await _api.listPayments());

  Future<void> _refresh() async {
    final subscriptions = _loadSubscriptions();
    final payments = _loadPayments();
    setState(() {
      _subscriptions = subscriptions;
      _payments = payments;
    });
    try {
      await Future.wait([subscriptions, payments]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Subscription & billing',
    description: 'Manage organization plans and payment history.',
    icon: Icons.credit_card_outlined,
    onRefresh: _refresh,
    children: [
      const PortalCard(
        child: Text(
          'Subscription plans and payment status are provided by Rohobot. A subscription becomes active after payment approval.',
          style: TextStyle(
            fontSize: 12,
            height: 1.45,
            color: AppColors.slate600,
          ),
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Current subscription',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      const SizedBox(height: 8),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _subscriptions,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) return _retry(snapshot.error.toString(), true);
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) {
            return const PortalEmptyState(
              message: 'No subscription yet. Choose a plan to get started.',
              icon: Icons.credit_card_off_outlined,
            );
          }
          return Column(
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PortalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            portalString(row, [
                              'plan_name',
                            ], fallback: 'Subscription plan'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Status: ${portalString(row, ['status'], fallback: 'Unknown')}',
                            style: const TextStyle(color: AppColors.primary700),
                          ),
                          Text(
                            'Price: ${portalString(row, ['price_snapshot'], fallback: '—')} ETB',
                            style: const TextStyle(color: AppColors.slate600),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
      const SizedBox(height: 12),
      const Text(
        'Payment history',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      const SizedBox(height: 8),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _payments,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return _retry(snapshot.error.toString(), false);
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) {
            return const PortalEmptyState(
              message: 'No payment history.',
              icon: Icons.receipt_long_outlined,
            );
          }
          return Column(
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PortalCard(
                      child: Text(
                        '${portalString(row, ['payment_method', 'provider'], fallback: 'Payment')} · ${portalString(row, ['amount'], fallback: '—')} ETB · ${portalString(row, ['status'], fallback: 'Pending')}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.slate700,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    ],
  );
  Widget _retry(String text, bool subscriptions) => PortalCard(
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.error, fontSize: 12),
        ),
        TextButton(
          onPressed: () => setState(() {
            if (subscriptions) {
              _subscriptions = _loadSubscriptions();
            } else {
              _payments = _loadPayments();
            }
          }),
          child: const Text('Try again'),
        ),
      ],
    ),
  );
}

class EmployerSubscriptionUsageScreen extends StatefulWidget {
  const EmployerSubscriptionUsageScreen({super.key});
  @override
  State<EmployerSubscriptionUsageScreen> createState() =>
      _EmployerSubscriptionUsageScreenState();
}

class _EmployerSubscriptionUsageScreenState
    extends State<EmployerSubscriptionUsageScreen> {
  final _api = RohobotApiService();
  late Future<dynamic> _usage = _api.getRecruitmentUsage();
  late Future<List<Map<String, dynamic>>> _history = _api
      .getRecruitmentUsageHistory()
      .then(portalMapList);

  Future<void> _refresh() async {
    final usage = _api.getRecruitmentUsage();
    final history = _api.getRecruitmentUsageHistory().then(portalMapList);
    setState(() {
      _usage = usage;
      _history = history;
    });
    try {
      await Future.wait([usage, history]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Subscription usage',
    description:
        'Review hiring and interview request limits and usage history.',
    icon: Icons.query_stats_outlined,
    onRefresh: _refresh,
    children: [
      FutureBuilder<dynamic>(
        future: _usage,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return PortalCard(
              child: Column(
                children: [
                  Text(
                    snapshot.error.toString(),
                    style: const TextStyle(color: AppColors.error),
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _usage = _api.getRecruitmentUsage()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final data = snapshot.data is Map
              ? Map<String, dynamic>.from(snapshot.data as Map)
              : <String, dynamic>{};
          if (data['hiring'] is! Map && data['interview'] is! Map) {
            return const PortalCard(
              child: Text(
                'No active subscription usage is available for this organization.',
                style: TextStyle(fontSize: 12, color: AppColors.warning),
              ),
            );
          }
          return Column(
            children: ['hiring', 'interview'].map((key) {
              final row = data[key] is Map
                  ? Map<String, dynamic>.from(data[key] as Map)
                  : <String, dynamic>{};
              final used = num.tryParse(row['used']?.toString() ?? '') ?? 0;
              final limit = num.tryParse(row['limit']?.toString() ?? '') ?? 0;
              final remaining = row['remaining'] ?? (limit - used);
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: PortalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        key == 'hiring'
                            ? 'Hiring requests'
                            : 'Interview requests',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: limit > 0
                            ? (used / limit).clamp(0, 1).toDouble()
                            : 0,
                        color: AppColors.primary600,
                        backgroundColor: AppColors.primary50,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '$used used · $remaining remaining',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.slate600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
      const SizedBox(height: 10),
      const Text(
        'Usage history',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _history,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return const PortalEmptyState(
              message: 'Usage history is not available right now.',
            );
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) {
            return const PortalEmptyState(
              message: 'No subscription usage records yet.',
            );
          }
          return Column(
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PortalCard(
                      child: Text(
                        '${portalString(row, ['professional_name'], fallback: 'Professional')} · ${portalString(row, ['hiring_count'], fallback: '0')} hires · ${portalString(row, ['interview_count'], fallback: '0')} interviews',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    ],
  );
}

class EmployerSubscribeScreen extends StatefulWidget {
  const EmployerSubscribeScreen({super.key, this.onContinue});
  final ValueChanged<int>? onContinue;
  @override
  State<EmployerSubscribeScreen> createState() =>
      _EmployerSubscribeScreenState();
}

class _EmployerSubscribeScreenState extends State<EmployerSubscribeScreen> {
  final _api = RohobotApiService();
  late Future<_EmployerPlansData> _plans = _load();
  Object? _selected;
  Future<_EmployerPlansData> _load() async {
    try {
      final organization = await _api.getMyOrganization();
      final status = organization is Map
          ? organization['verification_status']?.toString() ?? 'not submitted'
          : 'not submitted';
      if (status.toLowerCase() != 'verified') {
        return _EmployerPlansData(status, const []);
      }
      final subscriptions = portalMapList(await _api.getCurrentSubscription());
      final hasActiveSubscription = subscriptions.any(
        (subscription) =>
            portalString(subscription, ['status']).toLowerCase() == 'active',
      );
      if (hasActiveSubscription) {
        return _EmployerPlansData(
          status,
          const [],
          hasActiveSubscription: true,
        );
      }
      final plans = portalMapList(await _api.listSubscriptionPlans())
          .where((row) => row['is_active'] != false)
          .toList();
      return _EmployerPlansData(status, plans);
    } catch (_) {
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _plans = next;
      _selected = null;
    });
    try {
      await next;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Choose a plan',
    description: 'Choose a subscription plan for your organization.',
    icon: Icons.credit_card_outlined,
    onRefresh: _refresh,
    children: [
      FutureBuilder<_EmployerPlansData>(
        future: _plans,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return PortalCard(
              child: Column(
                children: [
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _plans = _load()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final data = snapshot.data!;
          if (data.status.toLowerCase() != 'verified') {
            return PortalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Organization approval required',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Your organization status is ${data.status}. Subscription plans will appear after verification.',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: AppColors.slate600,
                    ),
                  ),
                ],
              ),
            );
          }
          if (data.hasActiveSubscription) {
            return const PortalCard(
              child: Text(
                'You Have Active Plan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primary700,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          }
          final plans = data.plans;
          if (plans.isEmpty) {
            return const PortalEmptyState(
              message:
                  'There are no active subscription plans available right now.',
              icon: Icons.credit_card_off_outlined,
            );
          }
          return Column(
            children: [
              for (final plan in plans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => setState(() => _selected = plan['id']),
                    borderRadius: BorderRadius.circular(13),
                    child: PortalCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Radio<Object?>(
                            value: plan['id'],
                            groupValue: _selected,
                            onChanged: (value) =>
                                setState(() => _selected = value),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  portalString(plan, [
                                    'name',
                                  ], fallback: 'Plan').toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary700,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${portalString(plan, ['price'], fallback: '—')} ETB',
                                  style: const TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary900,
                                  ),
                                ),
                                Text(
                                  '${portalString(plan, ['duration_days'], fallback: '—')} days',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.slate500,
                                  ),
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  portalString(plan, ['description']),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.slate600,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${portalString(plan, ['hiring_limit'], fallback: '—')} hiring slots · ${portalString(plan, ['interview_request_limit'], fallback: '—')} interview requests',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.slate600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'Your subscription remains pending until an administrator reviews the payment.',
                style: TextStyle(fontSize: 11, color: AppColors.slate500),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 10),
      FilledButton(
        onPressed: _selected == null || widget.onContinue == null
            ? null
            : () {
                final id = int.tryParse(_selected.toString());
                if (id != null) widget.onContinue!(id);
              },
        child: const Text('Continue to payment'),
      ),
    ],
  );
}

class _EmployerPlansData {
  const _EmployerPlansData(
    this.status,
    this.plans, {
    this.hasActiveSubscription = false,
  });
  final String status;
  final List<Map<String, dynamic>> plans;
  final bool hasActiveSubscription;
}

class EmployerPaymentScreen extends StatefulWidget {
  const EmployerPaymentScreen({
    super.key,
    required this.planId,
    required this.onComplete,
    required this.onBack,
  });
  final int? planId;
  final VoidCallback onComplete;
  final VoidCallback onBack;
  @override
  State<EmployerPaymentScreen> createState() => _EmployerPaymentScreenState();
}

class _EmployerPaymentScreenState extends State<EmployerPaymentScreen> {
  final _api = RohobotApiService();
  final _reference = TextEditingController();
  final _receipt = TextEditingController();
  late Future<_PaymentData> _data = _load();
  int? _planId;
  int? _accountId;
  bool _submitting = false;
  String? _error;

  Future<_PaymentData> _load() async {
    final organization = await _api.getMyOrganization();
    final status = organization is Map
        ? organization['verification_status']?.toString() ?? 'not submitted'
        : 'not submitted';
    if (status.toLowerCase() != 'verified') {
      return _PaymentData(status, const [], const []);
    }
    final values = await Future.wait([
      _api.listSubscriptionPlans(),
      _api.listPaymentAccounts(),
    ]);
    final plans = portalMapList(values[0]);
    final accounts = portalMapList(values[1]);
    _planId ??=
        int.tryParse(widget.planId?.toString() ?? '') ??
        (plans.isEmpty ? null : int.tryParse(plans.first['id'].toString()));
    _accountId ??= accounts.isEmpty
        ? null
        : int.tryParse(accounts.first['id'].toString());
    return _PaymentData(status, plans, accounts);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _data = next;
      _error = null;
    });
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (_planId == null ||
        _accountId == null ||
        _reference.text.trim().isEmpty ||
        _receipt.text.trim().isEmpty) {
      setState(
        () => _error = 'Choose a plan and payment account, then enter the transaction reference and receipt URL.',
      );
      return;
    }
    final uri = Uri.tryParse(_receipt.text.trim());
    if (uri == null ||
        !uri.hasScheme ||
        !['http', 'https'].contains(uri.scheme)) {
      setState(
        () => _error = 'Enter a valid public receipt URL starting with http:// or https://.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final hasActiveSubscription =
          portalMapList(await _api.getCurrentSubscription()).any(
            (subscription) =>
                portalString(subscription, ['status']).toLowerCase() ==
                'active',
          );
      if (hasActiveSubscription) {
        throw const ApiException(409, 'You Have Active Plan');
      }
      final accounts = (await _data).accounts;
      final account = accounts.firstWhere(
        (row) => row['id'].toString() == _accountId.toString(),
      );
      final method = account['account_type']?.toString() == 'telebirr'
          ? 'telebirr'
          : 'bank_transfer';
      await _api.submitPayment({
        'plan_id': _planId,
        'payment_account': _accountId,
        'payment_method': method,
        'transaction_reference': _reference.text.trim(),
        'receipt_url': _receipt.text.trim(),
      });
      if (mounted) _showSubmitted();
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _submitting = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Payment submission failed. Please retry.';
          _submitting = false;
        });
      }
    }
  }

  Future<void> _showSubmitted() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Payment submitted'),
        content: const Text('Your payment is pending administrator review.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (mounted) widget.onComplete();
  }

  @override
  void dispose() {
    _reference.dispose();
    _receipt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.primary800,
      leading: IconButton(
        tooltip: 'Back to plans',
        onPressed: _submitting ? null : widget.onBack,
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text(
        'Subscription payment',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ),
    body: SafeArea(
      top: false,
      child: PortalPage(
        title: 'Submit payment',
        description: 'Enter your payment details for administrator review.',
        icon: Icons.credit_card_outlined,
        onRefresh: _refresh,
        children: [
          FutureBuilder<_PaymentData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const PortalCard(
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return PortalCard(
                  child: Column(
                    children: [
                      Text(snapshot.error.toString()),
                      TextButton(
                        onPressed: () => setState(() => _data = _load()),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                );
              }
              final data = snapshot.data!;
              final selectedAccount = data.accounts.firstWhere(
                (row) =>
                    int.tryParse(row['id']?.toString() ?? '') == _accountId,
                orElse: () => const <String, dynamic>{},
              );
              if (data.status.toLowerCase() != 'verified') {
                return PortalCard(
                  child: Text(
                    'Organization approval required. Current status: ${data.status}.',
                  ),
                );
              }
              if (data.plans.isEmpty || data.accounts.isEmpty) {
                return const PortalCard(
                  child: Text(
                    'Payment is unavailable because no active plan or payment account is configured.',
                  ),
                );
              }
              return PortalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _planId,
                      decoration: const InputDecoration(
                        labelText: 'Subscription plan',
                      ),
                      items: data.plans
                          .map(
                            (row) => DropdownMenuItem(
                              value: int.tryParse(row['id'].toString()),
                              child: Text(
                                '${portalString(row, ['name'], fallback: 'Plan')} · ${portalString(row, ['price'])} ETB',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .where((item) => item.value != null)
                          .toList(),
                      onChanged: (value) => setState(() => _planId = value),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _accountId,
                      decoration: const InputDecoration(
                        labelText: 'Send payment to',
                      ),
                      items: data.accounts
                          .map(
                            (row) => DropdownMenuItem(
                              value: int.tryParse(row['id'].toString()),
                              child: Text(
                                '${portalString(row, ['provider_name'], fallback: 'Provider')} · ${portalString(row, ['account_type'])} · ${portalString(row, ['account_identifier'])}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .where((item) => item.value != null)
                          .toList(),
                      onChanged: (value) => setState(() => _accountId = value),
                    ),
                    if (selectedAccount.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.primary100),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              portalString(selectedAccount, [
                                'provider_name',
                              ], fallback: 'Payment provider'),
                              style: const TextStyle(
                                color: AppColors.primary800,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              portalString(selectedAccount, [
                                'account_type',
                              ]).replaceAll('_', ' '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.slate600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SelectableText(
                              portalString(selectedAccount, [
                                'account_identifier',
                              ]),
                              style: const TextStyle(
                                color: AppColors.slate900,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: _reference,
                      maxLength: 255,
                      decoration: const InputDecoration(
                        labelText: 'Transaction reference',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    TextField(
                      controller: _receipt,
                      maxLength: 1000,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Public receipt URL',
                        helperText:
                            'Use a public URL to the receipt image or PDF.',
                        helperMaxLines: 2,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'The receipt must be accessible to the review team.',
                      style: TextStyle(fontSize: 12, color: AppColors.slate500),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.errorLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Submit payment for review'),
                    ),
                    TextButton(
                      onPressed: _submitting ? null : widget.onBack,
                      child: const Text('Back to plans'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _PaymentData {
  const _PaymentData(this.status, this.plans, this.accounts);
  final String status;
  final List<Map<String, dynamic>> plans;
  final List<Map<String, dynamic>> accounts;
}
