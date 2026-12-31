import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';
import 'candidate_empty_state.dart';

class CandidateEventsScreen extends StatefulWidget {
  const CandidateEventsScreen({super.key});
  @override
  State<CandidateEventsScreen> createState() => _CandidateEventsScreenState();
}

class _CandidateEventsScreenState extends State<CandidateEventsScreen> {
  final _api = RohobotApiService();
  late Future<List<Map<String, dynamic>>> _events = _load();
  Object? _actionError;
  Object? _busyId;
  Future<List<Map<String, dynamic>>> _load() async =>
      portalMapList(await _api.listEvents());

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _events = next;
      _actionError = null;
    });
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _toggle(Map<String, dynamic> event) async {
    final id = event['id'];
    if (id == null) return;
    setState(() {
      _busyId = id;
      _actionError = null;
    });
    try {
      if (event['is_interested'] == true) {
        await _api.removeEventInterest(id);
      } else {
        await _api.expressEventInterest(id);
      }
      if (mounted) setState(() => _events = _load());
    } on ApiException catch (error) {
      setState(() => _actionError = error.message);
    } catch (_) {
      setState(() => _actionError = 'Could not update event registration.');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Events',
    description: 'Browse published events and register to attend.',
    icon: Icons.event_outlined,
    onRefresh: _refresh,
    children: [
      if (_actionError != null) _notice(_actionError.toString(), error: true),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _events,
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
                  const Text(
                    'Could not load events.',
                    style: TextStyle(color: AppColors.error),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _events = _load()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final events = snapshot.data ?? const [];
          if (events.isEmpty) {
            return const CandidateEmptyState(
              message:
                  'No events are available right now. Please check back later.',
            );
          }
          return Column(
            children: events
                .map(
                  (event) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PortalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  portalString(event, [
                                    'title',
                                  ], fallback: 'Event'),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _Badge(
                                portalString(event, [
                                  'status',
                                ], fallback: 'published'),
                              ),
                            ],
                          ),
                          if (portalString(event, [
                            'description',
                          ]).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              portalString(event, ['description']),
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: AppColors.slate600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          _detail(
                            Icons.location_on_outlined,
                            portalString(event, [
                              'location',
                            ], fallback: 'Location not provided'),
                          ),
                          _detail(
                            Icons.calendar_month_outlined,
                            '${portalString(event, ['start_date'], fallback: 'Date to be announced')}  –  ${portalString(event, ['end_date'], fallback: '')}',
                          ),
                          _detail(
                            Icons.people_outline,
                            '${portalString(event, ['total_interested'], fallback: '0')} interested',
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _busyId == event['id']
                                  ? null
                                  : () => _toggle(event),
                              child: _busyId == event['id']
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      event['is_interested'] == true
                                          ? 'Cancel registration'
                                          : 'Register',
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

  Widget _detail(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.slate500),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: AppColors.slate600),
          ),
        ),
      ],
    ),
  );
  Widget _notice(String text, {bool error = false}) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: error ? AppColors.errorLight : AppColors.primary50,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: error ? AppColors.error : AppColors.primary800,
        fontSize: 12,
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.primary50,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        color: AppColors.primary800,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
