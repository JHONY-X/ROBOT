import 'package:flutter/material.dart';

import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';
import 'candidate_api_helpers.dart';

class CandidateOverviewScreen extends StatefulWidget {
  final VoidCallback? onStartOnboarding;
  final VoidCallback? onViewInterviews;
  const CandidateOverviewScreen({
    super.key,
    this.onStartOnboarding,
    this.onViewInterviews,
  });
  @override
  State<CandidateOverviewScreen> createState() =>
      _CandidateOverviewScreenState();
}

class _CandidateOverviewScreenState extends State<CandidateOverviewScreen> {
  final _api = RohobotApiService();
  late Future<_CandidateOverviewData> _data = _load();
  Future<_CandidateOverviewData> _load() async {
    final results = await Future.wait([
      _api.getUserProfile(),
      _api.getMyProfessionalProfile().catchError((Object error) {
        if (isCandidateProfileUnavailable(error)) return <String, dynamic>{};
        throw error;
      }),
      _api.listProfessionalApplications().catchError((Object error) {
        if (isCandidateProfileUnavailable(error)) return const <dynamic>[];
        throw error;
      }),
      _api.listQualifications().catchError((Object error) {
        if (isCandidateProfileUnavailable(error)) return const <dynamic>[];
        throw error;
      }),
    ]);
    final account = _map(results[0]);
    final profile = _map(results[1]);
    final requests = portalMapList(results[2]);
    return _CandidateOverviewData(
      account: account,
      profile: profile,
      requests: requests,
      qualifications: portalMapList(results[3]),
    );
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    try {
      await next;
    } catch (_) {}
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  int _completion(
    Map<String, dynamic> profile,
    List<Map<String, dynamic>> qualifications,
  ) {
    final rawDocuments = profile['documents'];
    final documents = rawDocuments is List
        ? rawDocuments
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList()
        : <Map<String, dynamic>>[];
    bool hasDocument(String name) => documents.any(
      (row) =>
          portalString(row, [
            'name',
            'document_type',
            'document_name',
          ]).toLowerCase() ==
          name.toLowerCase(),
    );
    final skills = profile['skills'];
    final complete = [
      profile['date_of_birth'] != null &&
          profile['date_of_birth'].toString().isNotEmpty,
      profile['gender'] != null && profile['gender'].toString().isNotEmpty,
      portalString(profile, [
        'profile_photo_url',
        'profile_picture',
        'photo',
      ]).isNotEmpty,
      hasDocument('Professional license'),
      hasDocument('ID front'),
      hasDocument('ID back'),
      hasDocument('Crime clearance letter'),
      skills is List && skills.isNotEmpty,
      portalString(profile, ['current_location']).isNotEmpty,
      portalString(profile, ['professional_summary']).isNotEmpty,
      qualifications.isNotEmpty ||
          portalString(profile, ['certifications']).isNotEmpty,
    ];
    var total = 0;
    for (var index = 0; index < complete.length; index++) {
      if (complete[index]) total += index == complete.length - 1 ? 20 : 8;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_CandidateOverviewData>(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return PortalPage(
          title: 'Overview',
          description: 'Your professional workspace.',
          onRefresh: _refresh,
          children: [
            PortalCard(
              child: Column(
                children: [
                  const Text(
                    'Your overview could not be loaded.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.slate600,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _data = _load()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ],
        );
      }
      final data = snapshot.data!;
      final profile = data.profile;
      final hasProfile = profile.isNotEmpty;
      final name = portalString(
        data.account,
        ['full_name', 'name', 'first_name'],
        fallback: portalString(profile, [
          'full_name',
        ], fallback: 'Professional'),
      );
      final suppliedCompletion =
          profile['completion_percentage'] ??
          profile['profile_completion'] ??
          profile['profile_completion_percentage'];
      final completion =
          suppliedCompletion ?? _completion(profile, data.qualifications);
      final pending = data.requests
          .where(
            (r) => (r['status']?.toString().toLowerCase() ?? '') == 'pending',
          )
          .length;
      final now = DateTime.now();
      final interviews = data.requests.where((r) {
        if (r['request_type'] != 'interview' ||
            !const {
              'pending',
              'accepted',
            }.contains(r['status']?.toString().toLowerCase())) {
          return false;
        }
        final date = DateTime.tryParse(portalString(r, ['interview_date']));
        return date != null && !date.isBefore(now);
      }).length;
      final status = portalString(profile, [
        'verification_status',
      ], fallback: 'Not started');
      return PortalPage(
        title: 'Welcome, $name',
        description: 'Review your profile and recruitment activity.',
        onRefresh: _refresh,
        children: [
          _metricGroup([
            _metric(
              'Profile Completion',
              hasProfile ? '$completion%' : 'Not started',
              hasProfile ? 'Complete your details' : '',
              Icons.donut_large_outlined,
              AppColors.warningLight,
              AppColors.warning,
            ),
            _metric(
              'Upcoming Interviews',
              '$interviews',
              interviews == 0 ? 'No upcoming interviews' : 'Interview requests',
              Icons.calendar_month_outlined,
              AppColors.primary50,
              AppColors.primary700,
            ),
            _metric(
              'Verification Status',
              status,
              hasProfile
                  ? 'Profile review'
                  : 'Create a profile to begin verification',
              Icons.verified_user_outlined,
              AppColors.successLight,
              AppColors.success,
            ),
          ]),
          const SizedBox(height: 14),
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      color: AppColors.primary600,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Action Required',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!hasProfile)
                  OutlinedButton(
                    onPressed: widget.onStartOnboarding,
                    child: const Text('Open profile'),
                  )
                else ...[
                  _action(
                    'Profile review',
                    'Current status: $status',
                    status.toLowerCase() == 'verified'
                        ? Icons.check_circle_outline
                        : Icons.hourglass_empty_outlined,
                  ),
                  const Divider(height: 20),
                  _action(
                    'Recruitment requests',
                    '$pending pending requests',
                    Icons.work_history_outlined,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recent Activity',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (data.requests.isEmpty)
                  const Text(
                    'No recent recruitment activity.',
                    style: TextStyle(fontSize: 12, color: AppColors.slate500),
                  )
                else
                  ...data.requests
                      .take(3)
                      .map(
                        (row) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      portalString(row, [
                                        'request_type',
                                      ], fallback: 'Recruitment request'),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      portalString(row, [
                                        'organization_name',
                                      ], fallback: 'Organization'),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.slate500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _status(
                                portalString(row, [
                                  'status',
                                ], fallback: 'Pending'),
                              ),
                            ],
                          ),
                        ),
                      ),
                const SizedBox(height: 7),
                TextButton(
                  onPressed: widget.onViewInterviews,
                  child: const Text('View all activity'),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _metricGroup(List<Widget> metrics) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 700) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < metrics.length; index++) ...[
              if (index > 0) const SizedBox(height: 10),
              metrics[index],
            ],
          ],
        );
      }
      return Row(
        children: [
          for (var index = 0; index < metrics.length; index++) ...[
            if (index > 0) const SizedBox(width: 10),
            Expanded(child: metrics[index]),
          ],
        ],
      );
    },
  );

  Widget _metric(
    String title,
    String value,
    String detail,
    IconData icon,
    Color bg,
    Color fg,
  ) => PortalCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 19, color: fg),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 11, color: AppColors.slate500),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.slate900,
                ),
              ),
              Text(detail, style: TextStyle(fontSize: 10, color: fg)),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _action(String title, String detail, IconData icon) => Row(
    children: [
      Icon(icon, color: AppColors.primary700, size: 18),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Text(
              detail,
              style: const TextStyle(fontSize: 11, color: AppColors.slate500),
            ),
          ],
        ),
      ),
    ],
  );
  Widget _status(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.warningLight,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 10, color: Color(0xFF92400E)),
    ),
  );
}

class _CandidateOverviewData {
  const _CandidateOverviewData({
    required this.account,
    required this.profile,
    required this.requests,
    required this.qualifications,
  });
  final Map<String, dynamic> account;
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> requests;
  final List<Map<String, dynamic>> qualifications;
}
