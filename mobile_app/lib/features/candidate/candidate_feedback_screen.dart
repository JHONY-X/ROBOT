import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';

class CandidateFeedbackScreen extends StatefulWidget {
  const CandidateFeedbackScreen({super.key, this.employer = false});
  final bool employer;
  @override
  State<CandidateFeedbackScreen> createState() =>
      _CandidateFeedbackScreenState();
}

class _CandidateFeedbackScreenState extends State<CandidateFeedbackScreen> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  final _api = RohobotApiService();
  bool _busy = false;
  bool _showResponses = false;
  late Future<List<Map<String, dynamic>>> _responses = _loadResponses();
  String? _error;
  String? _success;

  Future<List<Map<String, dynamic>>> _loadResponses() async =>
      portalMapList(await _api.listFeedbackResponses())
          .where(
            (row) =>
                row['feedback_type'] ==
                    (widget.employer ? 'organization' : 'professional') ||
                row['type'] ==
                    (widget.employer ? 'organization' : 'professional'),
          )
          .toList();

  Future<void> _refresh() async {
    final next = _loadResponses();
    setState(() => _responses = next);
    try {
      await next;
    } catch (_) {}
  }

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_subject.text.trim().isEmpty || _message.text.trim().isEmpty) {
      setState(() => _error = 'Complete both fields before submitting.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });
    try {
      await _api.submitFeedback({
        'feedback_type': widget.employer ? 'organization' : 'professional',
        'subject': _subject.text.trim(),
        'message': _message.text.trim(),
      });
      if (!mounted) return;
      _subject.clear();
      _message.clear();
      setState(() => _success = 'Your feedback was submitted to Rohobot.');
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not submit feedback. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: widget.employer ? 'Organization feedback' : 'Feedback',
    description: widget.employer
        ? 'Send feedback about your experience to the Rohobot admin team.'
        : 'Send feedback about your experience with Rohobot.',
    icon: Icons.chat_bubble_outline,
    onRefresh: _refresh,
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton.icon(
          onPressed: () => setState(() {
            _showResponses = !_showResponses;
            if (_showResponses) _responses = _loadResponses();
          }),
          icon: Icon(
            _showResponses
                ? Icons.edit_outlined
                : Icons.mark_chat_read_outlined,
          ),
          label: Text(_showResponses ? 'Write feedback' : 'Admin responses'),
        ),
      ),
      if (_showResponses)
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _responses,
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
                message: 'No feedback responses yet.',
                icon: Icons.chat_bubble_outline,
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
                                'subject',
                              ], fallback: 'Feedback'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              portalString(row, [
                                'message',
                                'feedback_message',
                              ]),
                              style: const TextStyle(color: AppColors.slate600),
                            ),
                            if (portalString(row, [
                              'admin_response',
                              'response',
                            ]).isNotEmpty) ...[
                              const Divider(height: 20),
                              const Text(
                                'Rohobot admin',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                portalString(row, [
                                  'admin_response',
                                  'response',
                                ]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        )
      else
        PortalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _subject,
                maxLength: 255,
                decoration: const InputDecoration(
                  labelText: 'About',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _message,
                minLines: 5,
                maxLines: 9,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                ),
              if (_success != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _success!,
                    style: const TextStyle(
                      color: AppColors.primary700,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_outlined, size: 16),
                  label: const Text('Submit feedback'),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
