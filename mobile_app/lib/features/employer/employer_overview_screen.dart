import 'package:flutter/material.dart';

import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';

class EmployerOverviewScreen extends StatefulWidget {
  final VoidCallback onSearchTalent;
  final VoidCallback onUpgradePackage;
  final VoidCallback? onRegisterOrganization;
  final VoidCallback? onSavedTalent;
  final VoidCallback? onManageInterviews;
  const EmployerOverviewScreen({
    super.key,
    required this.onSearchTalent,
    required this.onUpgradePackage,
    this.onRegisterOrganization,
    this.onSavedTalent,
    this.onManageInterviews,
  });
  @override
  State<EmployerOverviewScreen> createState() => _EmployerOverviewScreenState();
}

class _EmployerOverviewScreenState extends State<EmployerOverviewScreen> {
  final _api = RohobotApiService();
  late Future<_EmployerOverviewData> _data = _load();
  Future<_EmployerOverviewData> _load() async {
    final values = await Future.wait([
      _api.getMyOrganization().then((value) => value, onError: (_) => null),
      _api.listOrganizationApplications().then(
        (value) => value,
        onError: (_) => null,
      ),
      _api.getCurrentSubscription().then(
        (value) => value,
        onError: (_) => null,
      ),
      _api.getRecruitmentUsage().then((value) => value, onError: (_) => null),
    ]);
    final org = values[0] is Map
        ? Map<String, dynamic>.from(values[0] as Map)
        : <String, dynamic>{};
    final requests = portalMapList(values[1]);
    final subscriptions = portalMapList(values[2]);
    final usage = values[3] is Map
        ? Map<String, dynamic>.from(values[3] as Map)
        : <String, dynamic>{};
    return _EmployerOverviewData(org, requests, subscriptions, usage);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    try {
      await next;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_EmployerOverviewData>(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return PortalPage(
          title: 'Employer workspace',
          description: 'Professional workforce and recruitment tools.',
          onRefresh: _refresh,
          children: [
            PortalCard(
              child: Column(
                children: [
                  Text(snapshot.error.toString()),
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
      if (data.organization.isEmpty) return _notRegisteredOverview();
      final orgName = portalString(data.organization, [
        'organization_name',
        'name',
      ], fallback: 'Your organization');
      final verified =
          portalString(data.organization, [
            'verification_status',
          ]).toLowerCase() ==
          'verified';
      final saved =
          data.organization['saved_candidates_count']?.toString() ?? '—';
      final interviews = data.requests
          .where((row) => row['request_type'] == 'interview')
          .length
          .toString();
      final pending = data.requests
          .where((row) => row['status']?.toString().toLowerCase() == 'pending')
          .length
          .toString();
      final plan = data.subscriptions.isEmpty ? null : data.subscriptions.first;
      return PortalPage(
        title: 'Welcome, $orgName',
        description: 'Find qualified healthcare professionals and manage your recruitment activity.',
        onRefresh: _refresh,
        children: [
          Row(
            children: [
              Expanded(
                child: _statusCard(
                  verified ? 'Verified' : 'Verification pending',
                  verified
                      ? Icons.verified_outlined
                      : Icons.hourglass_empty_outlined,
                  verified ? AppColors.successLight : AppColors.warningLight,
                  verified ? AppColors.success : AppColors.warning,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: widget.onSearchTalent,
                icon: const Icon(Icons.search, size: 16),
                label: const Text('Search talent'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _metricGroup([
            _metric(
              'Saved professionals',
              saved,
              Icons.bookmark_border,
              AppColors.accent50,
              AppColors.accent700,
            ),
            _metric(
              'Interview activity',
              interviews,
              Icons.calendar_month_outlined,
              AppColors.primary50,
              AppColors.primary700,
            ),
            _metric(
              'Awaiting response',
              pending,
              Icons.hourglass_empty_outlined,
              AppColors.warningLight,
              AppColors.warning,
            ),
          ]),
          const SizedBox(height: 12),
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Your recruitment workspace',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    _tag(verified ? 'Verified' : 'In progress'),
                  ],
                ),
                const SizedBox(height: 12),
                _shortcut(
                  Icons.search_rounded,
                  'Find professionals',
                  'Search by name, role, and skills',
                  widget.onSearchTalent,
                ),
                const Divider(height: 18),
                _shortcut(
                  Icons.bookmark_outline,
                  'Review saved talent',
                  'Your saved profiles will appear here',
                  () {},
                ),
                const Divider(height: 18),
                _shortcut(
                  Icons.calendar_month_outlined,
                  'Manage interviews',
                  'Review requests and interview activity',
                  () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Verification & access',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Text(
                  verified
                      ? 'Your organization is approved for the recruitment workspace.'
                      : 'Organization verification is required before subscription plans are available.',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: AppColors.slate600,
                  ),
                ),
                const SizedBox(height: 10),
                _statusCard(
                  portalString(data.organization, [
                    'verification_status',
                  ], fallback: 'Profile not connected'),
                  Icons.domain_outlined,
                  AppColors.primary50,
                  AppColors.primary700,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PortalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Subscription',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    _tag(
                      plan == null
                          ? 'No subscription'
                          : portalString(plan, ['status'], fallback: 'Pending'),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  plan == null
                      ? 'Choose a plan to review available terms and limits.'
                      : '${portalString(plan, ['plan_name'], fallback: 'Plan')} · ${portalString(plan, ['price_snapshot'], fallback: '—')} ETB',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.slate600,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: widget.onUpgradePackage,
                  child: const Text('View subscription plans'),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _notRegisteredOverview() => PortalPage(
    title: 'Welcome to your employer workspace',
    description:
        'Register your organization to set up your employer workspace.',
    onRefresh: _refresh,
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.accent600),
          onPressed: widget.onRegisterOrganization,
          icon: const Icon(Icons.apartment_outlined),
          label: const Text('Register your organization'),
        ),
      ),
      const SizedBox(height: 12),
      PortalCard(
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Organization profile not registered',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Register your organization to complete verification and access recruitment features.',
                    style: TextStyle(fontSize: 12, color: AppColors.slate600),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: widget.onRegisterOrganization,
              child: const Text('Register'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _metricGroup([
        _metric(
          'Saved professionals',
          '0',
          Icons.bookmark_border,
          AppColors.accent50,
          AppColors.accent700,
        ),
        _metric(
          'Interview activity',
          '0',
          Icons.calendar_month_outlined,
          AppColors.primary50,
          AppColors.primary700,
        ),
        _metric(
          'Awaiting response',
          '0',
          Icons.hourglass_empty_outlined,
          AppColors.warningLight,
          AppColors.warning,
        ),
      ]),
      const SizedBox(height: 12),
      PortalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Your recruitment workspace',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                _tag('Profile required'),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Continue with a common task.',
              style: TextStyle(fontSize: 12, color: AppColors.slate500),
            ),
            const SizedBox(height: 12),
            _shortcut(
              Icons.search_rounded,
              'Find professionals',
              'Filter by role, skills, location, and availability.',
              widget.onSearchTalent,
            ),
            const Divider(height: 18),
            _shortcut(
              Icons.bookmark_outline,
              'Review saved talent',
              'Return to your shortlisted candidates.',
              widget.onSavedTalent ?? () {},
            ),
            const Divider(height: 18),
            _shortcut(
              Icons.calendar_month_outlined,
              'Manage interviews',
              'Track invitations and candidate responses.',
              widget.onManageInterviews ?? () {},
            ),
            const Divider(height: 18),
            _shortcut(
              Icons.credit_card_outlined,
              'Subscription & billing',
              'Review your current package and transactions.',
              widget.onUpgradePackage,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      PortalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Verification & access',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create an organization profile and complete verification before recruitment features can be enabled.',
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color: AppColors.slate600,
              ),
            ),
            const SizedBox(height: 12),
            _statusCard(
              'Not Registered',
              Icons.domain_outlined,
              AppColors.slate50,
              AppColors.slate700,
            ),
            TextButton.icon(
              onPressed: widget.onRegisterOrganization,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Register your organization'),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _metricGroup(List<Widget> metrics) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 700) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < metrics.length; index++) ...[
              if (index > 0) const SizedBox(height: 9),
              metrics[index],
            ],
          ],
        );
      }
      return Row(
        children: [
          for (var index = 0; index < metrics.length; index++) ...[
            if (index > 0) const SizedBox(width: 9),
            Expanded(child: metrics[index]),
          ],
        ],
      );
    },
  );

  Widget _metric(
    String title,
    String value,
    IconData icon,
    Color bg,
    Color fg,
  ) => PortalCard(
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: fg, size: 18),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              Text(
                title,
                maxLines: 2,
                style: const TextStyle(fontSize: 10, color: AppColors.slate500),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _statusCard(String text, IconData icon, Color bg, Color fg) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      );
  Widget _tag(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.primary50,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 10, color: AppColors.primary800),
    ),
  );
  Widget _shortcut(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => InkWell(
    onTap: onTap,
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.primary50,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary700),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 10, color: AppColors.slate500),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: AppColors.slate400,
        ),
      ],
    ),
  );
}

class _EmployerOverviewData {
  const _EmployerOverviewData(
    this.organization,
    this.requests,
    this.subscriptions,
    this.usage,
  );
  final Map<String, dynamic> organization;
  final List<Map<String, dynamic>> requests;
  final List<Map<String, dynamic>> subscriptions;
  final Map<String, dynamic> usage;
}
