import 'package:flutter/material.dart';

import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';
import '../../shared/widgets/profile_avatar.dart';
import 'saved_talent_store.dart';

class EmployerSearchScreen extends StatefulWidget {
  const EmployerSearchScreen({super.key});
  @override
  State<EmployerSearchScreen> createState() => _EmployerSearchScreenState();
}

class _EmployerSearchScreenState extends State<EmployerSearchScreen> {
  final _search = TextEditingController();
  final _api = RohobotApiService();
  final _savedStore = SavedTalentStore();
  final _minAge = TextEditingController();
  final _maxAge = TextEditingController();
  final _address = TextEditingController();
  final _experience = TextEditingController();
  final _qualification = TextEditingController();
  final _location = TextEditingController();
  String _gender = 'Any gender';
  String _workArrangement = 'Any arrangement';
  late Future<List<Map<String, dynamic>>> _candidates = _load();
  String _category = 'All categories';
  Object? _busyId;
  String? _error;
  Future<List<Map<String, dynamic>>> _load() async {
    final candidates = portalMapList(await _api.listCandidates());
    final savedIds = await _savedStore.getIds();
    return candidates
        .map(
          (candidate) => {
            ...candidate,
            'is_saved': savedIds.contains(candidate['id']?.toString()),
          },
        )
        .toList();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _candidates = next);
    try {
      await next;
    } catch (_) {
      // The list keeps the error state; pull-to-refresh itself still completes.
    }
  }

  Future<void> _toggleSaved(Map<String, dynamic> candidate) async {
    final id = candidate['id']?.toString();
    if (id == null || id.isEmpty) return;
    final isSaved = await _savedStore.toggle(id);
    if (!mounted) return;
    setState(() {
      _candidates = _candidates.then(
        (rows) => rows
            .map(
              (row) => row['id']?.toString() == id
                  ? {...row, 'is_saved': isSaved}
                  : row,
            )
            .toList(),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isSaved ? 'Candidate saved.' : 'Candidate removed from saved talent.',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    _minAge.dispose();
    _maxAge.dispose();
    _address.dispose();
    _experience.dispose();
    _qualification.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _requestInterview(Map<String, dynamic> candidate) async {
    final description = TextEditingController();
    final meeting = TextEditingController();
    final key = GlobalKey<FormState>();
    final submit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send interview request'),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'For ${portalProfessionalName(candidate)}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: description,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Add request details.'
                    : null,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Details'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: meeting,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Provide an address or meeting link.'
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Address or meeting link',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(context, true);
            },
            child: const Text('Send request'),
          ),
        ],
      ),
    );
    if (submit != true) {
      description.dispose();
      meeting.dispose();
      return;
    }
    final id = candidate['id'];
    if (id == null) {
      description.dispose();
      meeting.dispose();
      setState(() => _error = 'This profile is missing an identifier.');
      return;
    }
    setState(() {
      _busyId = id;
      _error = null;
    });
    try {
      await _api.createApplication({
        'professional_id': id,
        'request_type': 'interview',
        'description': description.text.trim(),
        'deadline': DateTime.now()
            .add(const Duration(days: 7))
            .toIso8601String(),
        'address': meeting.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Interview request sent.')),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      description.dispose();
      meeting.dispose();
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Smart Candidate Matching',
    description: 'Find healthcare professionals for your organization.',
    icon: Icons.search_rounded,
    onRefresh: _refresh,
    children: [
      PortalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Filter candidates',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search by name, role, or skills',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Professional category',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'All categories',
                  child: Text('All categories'),
                ),
                DropdownMenuItem(value: 'nurse', child: Text('Nurse')),
                DropdownMenuItem(value: 'midwife', child: Text('Midwife')),
                DropdownMenuItem(value: 'caregiver', child: Text('Caregiver')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (value) =>
                  setState(() => _category = value ?? 'All categories'),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'More filters',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minAge,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: 'Min age'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _maxAge,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: 'Max age'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  initialValue: _gender,
                  decoration: const InputDecoration(labelText: 'Gender'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Any gender',
                      child: Text('Any gender'),
                    ),
                    DropdownMenuItem(value: 'female', child: Text('Female')),
                    DropdownMenuItem(value: 'male', child: Text('Male')),
                  ],
                  onChanged: (value) =>
                      setState(() => _gender = value ?? 'Any gender'),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: _address,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Address or area',
                  ),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: _qualification,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Minimum qualification',
                  ),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: _experience,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Minimum experience (years)',
                  ),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: _location,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  initialValue: _workArrangement,
                  decoration: const InputDecoration(
                    labelText: 'Work arrangement',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Any arrangement',
                      child: Text('Any arrangement'),
                    ),
                    DropdownMenuItem(value: 'onsite', child: Text('On site')),
                    DropdownMenuItem(value: 'hybrid', child: Text('Hybrid')),
                    DropdownMenuItem(value: 'remote', child: Text('Remote')),
                  ],
                  onChanged: (value) => setState(
                    () => _workArrangement = value ?? 'Any arrangement',
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _search.clear();
                    _minAge.clear();
                    _maxAge.clear();
                    _address.clear();
                    _experience.clear();
                    _qualification.clear();
                    _location.clear();
                    _gender = 'Any gender';
                    _workArrangement = 'Any arrangement';
                    _category = 'All categories';
                  }),
                  child: const Text('Clear all filters'),
                ),
              ],
            ),
          ],
        ),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            _error!,
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ),
      const SizedBox(height: 12),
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
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _candidates = _load()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final query = _search.text.trim().toLowerCase();
          final rows = (snapshot.data ?? const []).where((candidate) {
            final category = portalString(candidate, [
              'professional_category',
            ]).toLowerCase();
            final skills = candidate['skills'] is List
                ? (candidate['skills'] as List).join(' ')
                : candidate['skills']?.toString() ?? '';
            final searchable =
                '${portalProfessionalName(candidate)} $category $skills ${portalString(candidate, ['current_location'])}'
                    .toLowerCase();
            final age =
                num.tryParse(
                  portalString(candidate, ['age', 'professional_age']),
                ) ??
                0;
            final minAge = num.tryParse(_minAge.text) ?? 0;
            final maxAge = num.tryParse(_maxAge.text) ?? 200;
            final years =
                num.tryParse(
                  portalString(candidate, [
                    'years_experience',
                    'experience_years',
                  ]),
                ) ??
                0;
            final minimumYears = num.tryParse(_experience.text) ?? 0;
            final gender = portalString(candidate, ['gender']).toLowerCase();
            final qualification =
                '${portalString(candidate, ['qualification_level', 'education_level'])} ${candidate['qualifications'] ?? ''}'
                    .toLowerCase();
            final arrangement = portalString(candidate, [
              'work_arrangement',
              'employment_preference',
            ]).toLowerCase();
            final addressQuery = _address.text.trim().toLowerCase();
            final locationQuery = _location.text.trim().toLowerCase();
            final candidateLocation =
                '${portalString(candidate, ['current_location', 'address'])} ${candidate['region'] ?? ''}'
                    .toLowerCase();
            return (query.isEmpty || searchable.contains(query)) &&
                (_category == 'All categories' || category == _category) &&
                (age == 0 || (age >= minAge && age <= maxAge)) &&
                (_gender == 'Any gender' || gender == _gender) &&
                (addressQuery.isEmpty ||
                    candidateLocation.contains(addressQuery)) &&
                (locationQuery.isEmpty ||
                    candidateLocation.contains(locationQuery)) &&
                (minimumYears == 0 || years >= minimumYears) &&
                (_qualification.text.trim().isEmpty ||
                    qualification.contains(
                      _qualification.text.trim().toLowerCase(),
                    )) &&
                (_workArrangement == 'Any arrangement' ||
                    arrangement == _workArrangement);
          }).toList();
          if (rows.isEmpty) {
            return PortalEmptyState(
              message: snapshot.data!.isEmpty
                  ? 'No professionals are available yet.'
                  : 'No professionals match these filters.',
              icon: Icons.person_search_outlined,
            );
          }
          return Column(
            children: rows
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PortalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ProfileAvatar(
                                sources: [row],
                                name: portalProfessionalName(row),
                                radius: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      portalProfessionalName(row),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      portalString(
                                        row,
                                        ['professional_category'],
                                        fallback: 'Healthcare professional',
                                      ).replaceAll('_', ' '),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.slate500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: row['is_saved'] == true
                                    ? 'Remove saved candidate'
                                    : 'Save candidate',
                                onPressed: () => _toggleSaved(row),
                                icon: Icon(
                                  row['is_saved'] == true
                                      ? Icons.bookmark
                                      : Icons.bookmark_border,
                                  color: AppColors.accent600,
                                ),
                              ),
                              if (portalString(row, [
                                    'verification_status',
                                  ]).toLowerCase() ==
                                  'verified')
                                const Icon(
                                  Icons.verified,
                                  color: AppColors.primary700,
                                  size: 18,
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            portalString(row, [
                              'professional_summary',
                            ], fallback: 'Professional profile'),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: AppColors.slate600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              _meta(
                                Icons.location_on_outlined,
                                portalString(row, [
                                  'current_location',
                                ], fallback: 'Location not provided'),
                              ),
                              _meta(
                                Icons.schedule_outlined,
                                portalString(row, [
                                  'availability_status',
                                ], fallback: 'available'),
                              ),
                            ],
                          ),
                          if (row['skills'] is List &&
                              (row['skills'] as List).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 5,
                              runSpacing: 5,
                              children: (row['skills'] as List)
                                  .take(6)
                                  .map(
                                    (skill) => Chip(
                                      label: Text(skill.toString()),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      labelStyle: const TextStyle(fontSize: 10),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _busyId == row['id']
                                  ? null
                                  : () => _requestInterview(row),
                              icon: _busyId == row['id']
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.calendar_month_outlined,
                                      size: 16,
                                    ),
                              label: const Text('Request interview'),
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

  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: AppColors.slate500),
      const SizedBox(width: 4),
      Text(
        text,
        style: const TextStyle(fontSize: 11, color: AppColors.slate600),
      ),
    ],
  );
}
