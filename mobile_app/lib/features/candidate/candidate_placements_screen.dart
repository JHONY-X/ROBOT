import 'package:flutter/material.dart';

import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';
import 'candidate_api_helpers.dart';
import 'candidate_empty_state.dart';

class CandidatePlacementsScreen extends StatefulWidget {
  const CandidatePlacementsScreen({super.key});

  @override
  State<CandidatePlacementsScreen> createState() =>
      _CandidatePlacementsScreenState();
}

class _CandidatePlacementsScreenState extends State<CandidatePlacementsScreen> {
  final _api = RohobotApiService();
  final List<Map<String, dynamic>> _placements = [];
  late Future<void> _loading = _loadPage(1, replace: true);
  int _page = 1;
  bool _hasMore = false;
  bool _loadingMore = false;
  String? _loadMoreError;

  Future<void> _loadPage(int page, {bool replace = false}) async {
    dynamic payload;
    try {
      payload = await _api.getProfessionalHistory(page: page, pageSize: 2);
    } catch (error) {
      if (isCandidateProfileUnavailable(error)) {
        payload = const [];
      } else {
        rethrow;
      }
    }
    final data = payload is Map
        ? Map<String, dynamic>.from(payload)
        : <String, dynamic>{};
    final rows = portalMapList(payload);
    if (!mounted) return;
    setState(() {
      if (replace) _placements.clear();
      final known = _placements.map((row) => row['id']?.toString()).toSet();
      _placements.addAll(
        rows.where((row) => !known.contains(row['id']?.toString())),
      );
      _page = page;
      final count = int.tryParse(data['count']?.toString() ?? '');
      _hasMore =
          data['next'] != null ||
          data['has_next'] == true ||
          (count != null && count > page * 2) ||
          (count == null && rows.length == 2);
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() {
      _loadingMore = true;
      _loadMoreError = null;
    });
    try {
      await _loadPage(_page + 1);
    } catch (error) {
      if (mounted) setState(() => _loadMoreError = error.toString());
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _refresh() async {
    if (_loadingMore) return;
    setState(() => _loadMoreError = null);
    final next = _loadPage(1, replace: true);
    setState(() => _loading = next);
    try {
      await next;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'My Placements',
    description:
        'Your hiring and interview history, reported by organizations.',
    icon: Icons.work_outline,
    onRefresh: _refresh,
    children: [
      FutureBuilder<void>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Text(
              'Loading placements...',
              style: TextStyle(fontSize: 12, color: AppColors.slate500),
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
                    onPressed: () =>
                        setState(() => _loading = _loadPage(1, replace: true)),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          if (_placements.isEmpty) {
            return const CandidateEmptyState(
              message: 'No placement history found.',
            );
          }
          return Column(
            children: [
              ..._placements.map((row) {
                final status = portalString(row, [
                  'history_type_display',
                  'history_type',
                  'event_type',
                  'status',
                  'employment_status',
                  'stage',
                  'action',
                ], fallback: 'Employment history').replaceAll('_', ' ');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PortalCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: AppColors.primary50,
                              child: Icon(
                                Icons.business_outlined,
                                color: AppColors.primary700,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                portalString(row, [
                                  'organization_name',
                                  'company_name',
                                  'hospital_name',
                                  'facility_name',
                                  'employer_name',
                                ], fallback: 'Organization name'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            _status(status),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          portalString(row, [
                            'position_title',
                            'job_title',
                            'position',
                            'role',
                            'title',
                          ], fallback: 'Professional placement'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (portalString(row, [
                          'location',
                          'address',
                          'work_location',
                          'city',
                        ]).isNotEmpty)
                          _detail(
                            Icons.location_on_outlined,
                            portalString(row, [
                              'location',
                              'address',
                              'work_location',
                              'city',
                            ]),
                          ),
                        _detail(
                          Icons.calendar_today_outlined,
                          portalString(row, [
                            'event_date',
                            'employment_start_date',
                            'start_date',
                            'hired_at',
                            'created_at',
                          ], fallback: 'Date not provided'),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (_loadMoreError != null)
                Text(
                  _loadMoreError!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              if (_hasMore)
                OutlinedButton(
                  onPressed: _loadingMore ? null : _loadMore,
                  child: _loadingMore
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Show 2 more'),
                ),
            ],
          );
        },
      ),
    ],
  );

  Widget _detail(IconData icon, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        Icon(icon, size: 14, color: AppColors.slate400),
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

  Widget _status(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.primary50,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Text(
      value,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: AppColors.primary800,
      ),
    ),
  );
}
