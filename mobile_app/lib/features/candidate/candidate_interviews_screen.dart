import 'package:flutter/material.dart';

import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';
import 'candidate_api_helpers.dart';
import 'candidate_empty_state.dart';

class CandidateInterviewsScreen extends StatefulWidget {
  const CandidateInterviewsScreen({super.key});
  @override
  State<CandidateInterviewsScreen> createState() =>
      _CandidateInterviewsScreenState();
}

class _CandidateInterviewsScreenState extends State<CandidateInterviewsScreen> {
  final _api = RohobotApiService();
  late Future<List<Map<String, dynamic>>> _interviews = _load();
  Object? _busyId;
  String? _error;
  Future<List<Map<String, dynamic>>> _load() async {
    dynamic payload;
    try {
      payload = await _api.listProfessionalApplications();
    } catch (error) {
      if (isCandidateProfileUnavailable(error)) return const [];
      rethrow;
    }
    return portalMapList(payload)
        .where(
          (row) =>
              row['request_type'] == 'interview' ||
              row['request_type'] == 'reschedule_requested' ||
              const {
                'accepted',
                'interviewed',
                'hired',
                'declined',
                'rejected',
                'expired',
                'reschedule_requested',
              }.contains(row['status']?.toString().toLowerCase()),
        )
        .toList();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _interviews = next;
      _error = null;
    });
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _requestReschedule(Map<String, dynamic> row) async {
    final reason = TextEditingController();
    DateTime? proposed;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Request a new interview time'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: reason,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Reason'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  proposed == null
                      ? 'Choose proposed date and time'
                      : '${proposed!.toLocal()}'.split('.').first,
                ),
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDate: DateTime.now(),
                  );
                  if (date == null || !context.mounted) return;
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (time == null) return;
                  refresh(
                    () => proposed = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time.hour,
                      time.minute,
                    ),
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Send request'),
            ),
          ],
        ),
      ),
    );
    if (result != true) {
      reason.dispose();
      return;
    }
    if (reason.text.trim().isEmpty || proposed == null) {
      reason.dispose();
      setState(() => _error = 'Enter a reason and proposed date and time.');
      return;
    }
    setState(() {
      _busyId = row['id'];
      _error = null;
    });
    try {
      await _api.requestInterviewReschedule(row['id'], {
        'reason': reason.text.trim(),
        'proposed_interview_date': proposed!.toIso8601String(),
      });
      if (mounted) setState(() => _interviews = _load());
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      reason.dispose();
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _respond(Map<String, dynamic> row, String action) async {
    final id = row['id'];
    if (id == null) return;
    setState(() {
      _busyId = id;
      _error = null;
    });
    try {
      await _api.respondToApplication(id, {'action': action});
      if (mounted) setState(() => _interviews = _load());
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'My Interviews',
    description: 'Manage your interview invitations and schedules.',
    icon: Icons.calendar_month_outlined,
    onRefresh: _refresh,
    children: [
      if (_error != null)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.errorLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            _error!,
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _interviews,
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
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _interviews = _load()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) {
            return const CandidateEmptyState(
              message: 'You have no interview requests.',
            );
          }
          return Column(
            children: rows.map((row) {
              final status = portalString(row, ['status'], fallback: 'Pending');
              final pending = status.toLowerCase() == 'pending';
              final reschedulePending =
                  status.toLowerCase() == 'reschedule_requested' ||
                  row['request_type'] == 'reschedule_requested';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PortalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _status(status),
                      const SizedBox(height: 8),
                      Text(
                        portalString(row, [
                          'position_title',
                          'request_type',
                        ], fallback: 'Interview'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        portalString(row, [
                          'organization_name',
                        ], fallback: 'Organization'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _detail(
                        Icons.calendar_month_outlined,
                        portalString(row, [
                          'deadline',
                        ], fallback: 'Schedule to be confirmed'),
                      ),
                      _detail(
                        Icons.location_on_outlined,
                        portalString(row, [
                          'address',
                          'meeting_link',
                        ], fallback: 'Location to be confirmed'),
                      ),
                      if (portalString(row, ['description']).isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 7),
                          child: Text(
                            portalString(row, ['description']),
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: AppColors.slate600,
                            ),
                          ),
                        ),
                      if (pending) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: _busyId == row['id']
                                    ? null
                                    : () => _respond(row, 'accepted'),
                                child: _busyId == row['id']
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Accept'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _busyId == row['id']
                                    ? null
                                    : () => _respond(row, 'declined'),
                                child: const Text('Decline'),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (!reschedulePending &&
                          !{
                            'declined',
                            'rejected',
                            'expired',
                            'hired',
                          }.contains(status.toLowerCase()))
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _busyId == row['id']
                                ? null
                                : () => _requestReschedule(row),
                            icon: const Icon(Icons.event_repeat_outlined),
                            label: const Text('Request reschedule'),
                          ),
                        ),
                      if (reschedulePending)
                        const Text(
                          'Reschedule request pending employer review.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primary700,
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
    ],
  );

  Widget _detail(IconData icon, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        Icon(icon, size: 15, color: AppColors.slate400),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 11, color: AppColors.slate600),
          ),
        ),
      ],
    ),
  );
  Widget _status(String value) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: value.toLowerCase() == 'accepted'
            ? AppColors.successLight
            : AppColors.warningLight,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Text(
        value,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.primary800,
        ),
      ),
    ),
  );
}
