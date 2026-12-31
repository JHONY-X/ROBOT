import 'package:flutter/material.dart';

import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';
import 'candidate_api_helpers.dart';
import 'candidate_empty_state.dart';

class CandidateRequestsScreen extends StatefulWidget {
  const CandidateRequestsScreen({super.key});

  @override
  State<CandidateRequestsScreen> createState() =>
      _CandidateRequestsScreenState();
}

class _CandidateRequestsScreenState extends State<CandidateRequestsScreen> {
  final _api = RohobotApiService();
  late Future<void> _loading = _loadFirstPage();
  final List<Map<String, dynamic>> _rejections = [];
  int _page = 1;
  bool _hasMore = false;
  bool _expanded = false;
  bool _loadingMore = false;
  String? _error;

  Future<void> _loadFirstPage() async {
    dynamic payload;
    try {
      payload = await _api.listProfessionalRejectionHistory();
    } catch (error) {
      if (isCandidateProfileUnavailable(error)) {
        if (mounted) {
          setState(() {
            _rejections.clear();
            _hasMore = false;
          });
        }
        return;
      }
      rethrow;
    }
    final rows = portalMapList(payload);
    final data = payload is Map ? Map<String, dynamic>.from(payload) : {};
    if (!mounted) return;
    setState(() {
      _rejections
        ..clear()
        ..addAll(rows);
      _hasMore = data['has_next'] == true || data['next'] != null;
    });
  }

  Future<void> _refresh() async {
    if (_loadingMore) return;
    setState(() {
      _page = 1;
      _error = null;
      _loading = _loadFirstPage();
    });
    try {
      await _loading;
    } catch (_) {}
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() {
      _loadingMore = true;
      _error = null;
    });
    try {
      final payload = await _api.listProfessionalRejectionHistory(
        page: _page + 1,
      );
      final data = payload is Map ? Map<String, dynamic>.from(payload) : {};
      final incoming = portalMapList(payload);
      final ids = _rejections.map((row) => row['id']?.toString()).toSet();
      setState(() {
        _rejections.addAll(
          incoming.where((row) => !ids.contains(row['id']?.toString())),
        );
        _page++;
        _hasMore = data['has_next'] == true || data['next'] != null;
      });
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Past rejections',
    description:
        'Review the full history of declined and expired recruitment requests.',
    icon: Icons.warning_amber_rounded,
    onRefresh: _refresh,
    children: [
      FutureBuilder<void>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PortalCard(child: LinearProgressIndicator());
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
                    onPressed: () => setState(() {
                      _loading = _loadFirstPage();
                    }),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          if (_rejections.isEmpty) {
            return const CandidateEmptyState(
              message: 'You have no past rejections.',
            );
          }
          final organizationName = portalString(_rejections.first, [
            'organization_name',
          ], fallback: 'Organization');
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFECACA)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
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
                          organizationName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => _expanded = !_expanded),
                        icon: Icon(_expanded ? Icons.remove : Icons.add),
                        label: Text(
                          _expanded ? 'Hide history' : 'Full history',
                        ),
                      ),
                    ],
                  ),
                ),
                if (_expanded) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        ..._rejections.map(
                          (row) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: AppColors.slate50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.slate200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${portalString(row, ['organization_name'], fallback: 'Organization')} · ${portalString(row, ['request_type'], fallback: 'Request')}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  portalString(row, [
                                    'reason',
                                  ], fallback: 'No reason provided.'),
                                  style: const TextStyle(
                                    color: AppColors.slate600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  portalString(row, [
                                    'reject_type',
                                    'status',
                                  ], fallback: 'Rejected'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.slate500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_error != null)
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 12,
                            ),
                          ),
                        if (_hasMore)
                          OutlinedButton(
                            onPressed: _loadingMore ? null : _loadMore,
                            child: _loadingMore
                                ? const SizedBox(
                                    width: 17,
                                    height: 17,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Show 4 more'),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ],
  );
}
