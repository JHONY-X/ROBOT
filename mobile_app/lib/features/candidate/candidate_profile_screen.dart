import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/portal_page.dart';
import '../../shared/widgets/profile_avatar.dart';
import 'candidate_api_helpers.dart';

class CandidateProfileScreen extends StatefulWidget {
  const CandidateProfileScreen({super.key});
  @override
  State<CandidateProfileScreen> createState() => _CandidateProfileScreenState();
}

class _CandidateProfileScreenState extends State<CandidateProfileScreen> {
  final _api = RohobotApiService();
  late Future<_ProfileData> _data = _load();
  String? _savingError;
  String? _saved;
  bool _saving = false;
  Future<_ProfileData> _load() async {
    final rows = await Future.wait([
      _api.getUserProfile(),
      _api.getMyProfessionalProfile().catchError((Object error) {
        if ((error is ApiException && error.statusCode == 404) ||
            isCandidateProfileUnavailable(error)) {
          return <String, dynamic>{};
        }
        throw error;
      }),
      _api.listQualifications().catchError((Object error) {
        if (isCandidateProfileUnavailable(error)) return const <dynamic>[];
        throw error;
      }),
      _api.listExperiences().catchError((Object error) {
        if (isCandidateProfileUnavailable(error)) return const <dynamic>[];
        throw error;
      }),
    ]);
    final account = _asMap(rows[0]);
    final profile = _asMap(rows[1]);
    final embeddedProfile = _embeddedProfile(account);
    final resolvedProfile = profile.isNotEmpty ? profile : embeddedProfile;
    final qualifications = portalMapList(rows[2]);
    final experiences = portalMapList(rows[3]);
    return _ProfileData(
      account,
      resolvedProfile,
      qualifications.isNotEmpty
          ? qualifications
          : portalMapList(resolvedProfile['qualifications']),
      experiences.isNotEmpty
          ? experiences
          : portalMapList(resolvedProfile['work_experiences']),
    );
  }

  Future<void> _refresh() async {
    if (_saving) return;
    final next = _load();
    setState(() {
      _data = next;
      _savingError = null;
      _saved = null;
    });
    try {
      await next;
    } catch (_) {}
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is List && value.length == 1) return _asMap(value.single);
    if (value is! Map) return <String, dynamic>{};
    var result = Map<String, dynamic>.from(value);
    for (final key in const [
      'data',
      'results',
      'profile',
      'professional_profile',
      'candidate',
    ]) {
      final nested = value[key];
      if (nested is Map) {
        result = {...result, ..._asMap(nested)};
      }
    }
    return result;
  }

  Map<String, dynamic> _embeddedProfile(Map<String, dynamic> account) {
    for (final key in const [
      'professional_profile',
      'candidate_profile',
      'candidate',
      'profile',
    ]) {
      final nested = account[key];
      final profile = _asMap(nested);
      if (profile.isNotEmpty) return profile;
    }
    const profileFields = [
      'professional_category',
      'profile_picture',
      'current_location',
      'professional_summary',
      'availability_status',
    ];
    if (profileFields.any((field) => account[field] != null)) return account;
    return <String, dynamic>{};
  }

  String _labels(dynamic value) {
    if (value is! List) return value?.toString() ?? 'Not provided';
    final labels = value
        .map((item) {
          if (item is Map) {
            return portalString(Map<String, dynamic>.from(item), [
              'name',
              'title',
              'label',
            ]);
          }
          return item.toString();
        })
        .where((item) => item.isNotEmpty)
        .toList();
    return labels.isEmpty ? 'Not provided' : labels.join(', ');
  }

  Future<void> _createProfile() async {
    final category = TextEditingController();
    final location = TextEditingController();
    final summary = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create your professional profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: category,
                decoration: const InputDecoration(
                  labelText: 'Professional category',
                ),
              ),
              TextField(
                controller: location,
                decoration: const InputDecoration(
                  labelText: 'Current location',
                ),
              ),
              TextField(
                controller: summary,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Professional summary',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Create profile'),
          ),
        ],
      ),
    );
    if (submitted != true) {
      category.dispose();
      location.dispose();
      summary.dispose();
      return;
    }
    if (category.text.trim().isEmpty ||
        location.text.trim().isEmpty ||
        summary.text.trim().isEmpty) {
      category.dispose();
      location.dispose();
      summary.dispose();
      setState(
        () => _savingError = 'Complete all fields to create your profile.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _savingError = null;
      _saved = null;
    });
    try {
      await _api.createProfessionalProfile({
        'professional_category': category.text.trim(),
        'current_location': location.text.trim(),
        'professional_summary': summary.text.trim(),
      });
      if (mounted) {
        setState(() {
          _data = _load();
          _saved = 'Professional profile created.';
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _savingError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _savingError = 'Could not create your profile.');
      }
    } finally {
      category.dispose();
      location.dispose();
      summary.dispose();
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveAvailability(
    Map<String, dynamic> profile,
    String value,
  ) async {
    setState(() {
      _saving = true;
      _savingError = null;
      _saved = null;
    });
    try {
      await _api.patchMyProfessionalProfile({'availability_status': value});
      if (mounted) {
        setState(() {
          profile['availability_status'] = value;
          _saved = 'Availability updated.';
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        if (error is OfflineQueuedException) {
          setState(() {
            profile['availability_status'] = value;
            _saved = error.message;
            _savingError = null;
          });
        } else {
          setState(() => _savingError = error.message);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _savingError = 'Could not update availability.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editProfile(Map<String, dynamic> profile) async {
    final summary = TextEditingController(
      text: profile['professional_summary']?.toString() ?? '',
    );
    final location = TextEditingController(
      text: profile['current_location']?.toString() ?? '',
    );
    final preferred = TextEditingController(
      text: profile['preferred_location']?.toString() ?? '',
    );
    final preference = ValueNotifier<String>(
      profile['employment_preference']?.toString() ?? 'any',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit professional profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: summary,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Professional summary',
                ),
              ),
              TextField(
                controller: location,
                decoration: const InputDecoration(
                  labelText: 'Current location',
                ),
              ),
              TextField(
                controller: preferred,
                decoration: const InputDecoration(
                  labelText: 'Preferred location',
                ),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<String>(
                valueListenable: preference,
                builder: (context, value, _) => DropdownButtonFormField<String>(
                  initialValue: value,
                  decoration: const InputDecoration(
                    labelText: 'Employment preference',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'any', child: Text('Any')),
                    DropdownMenuItem(
                      value: 'full_time',
                      child: Text('Full time'),
                    ),
                    DropdownMenuItem(
                      value: 'part_time',
                      child: Text('Part time'),
                    ),
                    DropdownMenuItem(
                      value: 'contract',
                      child: Text('Contract'),
                    ),
                  ],
                  onChanged: (next) {
                    if (next != null) preference.value = next;
                  },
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
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _saving = true;
        _savingError = null;
        _saved = null;
      });
      try {
        await _api.patchMyProfessionalProfile({
          'professional_summary': summary.text.trim(),
          'current_location': location.text.trim(),
          'preferred_location': preferred.text.trim(),
          'employment_preference': preference.value,
        });
        if (mounted) {
          setState(() {
            _data = _load();
            _saved = 'Profile updated.';
          });
        }
      } on ApiException catch (error) {
        if (mounted) {
          if (error is OfflineQueuedException) {
            setState(() {
              _data = _load();
              _saved = error.message;
            });
          } else {
            setState(() => _savingError = error.message);
          }
        }
      } catch (_) {
        if (mounted) setState(() => _savingError = 'Could not update profile.');
      } finally {
        if (mounted) setState(() => _saving = false);
      }
    }
    summary.dispose();
    location.dispose();
    preferred.dispose();
    preference.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_ProfileData>(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return PortalPage(
          title: 'My Profile',
          description: 'Manage your professional information and availability.',
          onRefresh: _refresh,
          children: [
            PortalCard(
              child: Column(
                children: [
                  const Text(
                    'Your profile could not be loaded.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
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
      if (profile.isEmpty) {
        return RefreshIndicator(
          color: AppColors.primary700,
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: PortalCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Create your professional profile',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.slate900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Complete your profile and submit your credentials to access your professional account.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: AppColors.slate600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _saving ? null : _createProfile,
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Create profile'),
                      ),
                      if (_savingError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            _savingError!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 12,
                            ),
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
      final accountName = [
        portalString(data.account, ['first_name']),
        portalString(data.account, ['middle_name']),
        portalString(data.account, ['last_name']),
      ].where((part) => part.isNotEmpty).join(' ');
      final name = portalString(
        profile,
        ['full_name', 'name'],
        fallback: portalString(data.account, [
          'full_name',
          'name',
        ], fallback: accountName.isEmpty ? 'Professional' : accountName),
      );
      final status = portalString(profile, [
        'verification_status',
      ], fallback: 'pending');
      final availability = portalString(profile, [
        'availability_status',
      ], fallback: 'available');
      final preferenceValue = portalString(profile, [
        'employment_preference',
      ], fallback: 'any');
      final preference = preferenceValue.replaceAll('_', ' ');
      final qualifications = data.qualifications;
      final firstQualification = qualifications.isEmpty
          ? <String, dynamic>{}
          : qualifications.first;
      final qualificationLevel = portalString(profile, [
        'qualification_level',
        'education_level',
      ], fallback: portalString(firstQualification, ['qualification_level']));
      final education = portalString(
        profile,
        ['education', 'education_title'],
        fallback: portalString(firstQualification, ['title', 'field_of_study']),
      );
      final institution = portalString(profile, [
        'institution',
      ], fallback: portalString(firstQualification, ['institution']));
      final certificationValue = profile['certifications'];
      final certificationNames = certificationValue is List
          ? _labels(certificationValue)
          : portalString(
              profile,
              ['certifications'],
              fallback: qualifications
                  .where(
                    (row) =>
                        portalString(row, [
                          'qualification_type',
                        ]).toLowerCase() ==
                        'certification',
                  )
                  .map((row) => portalString(row, ['title']))
                  .where((title) => title.isNotEmpty)
                  .join(', '),
            );
      final workArrangement = portalString(
        profile,
        ['work_arrangement'],
        fallback: switch (preferenceValue) {
          'part_time' => 'Part-time',
          'full_time' => 'Full-time',
          'contract' => 'Contract',
          'temporary' => 'Temporary',
          _ => 'Not provided',
        },
      );
      final profileFiles = <String, String>{
        'Profile photo': portalString(profile, [
          'profile_picture',
          'profile_pic',
          'profile_photo',
          'profile_photo_url',
        ]),
        'Professional license': portalString(profile, [
          'license',
          'professional_license',
        ]),
        'ID front': portalString(profile, ['id_front']),
        'ID back': portalString(profile, ['id_back']),
        'Crime clearance letter': portalString(profile, [
          'crime_letter',
          'crime_clearance_letter',
        ]),
      }..removeWhere((_, url) => url.isEmpty);
      final summary = portalString(profile, [
        'professional_summary',
      ], fallback: 'No summary provided.');
      return PortalPage(
        title: 'My Profile',
        description: 'Manage your professional information and availability.',
        onRefresh: _refresh,
        children: [
          PortalCard(
            child: Row(
              children: [
                ProfileAvatar(
                  sources: [profile, data.account],
                  name: name,
                  radius: 30,
                  fallback: 'R',
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${portalString(profile, ['professional_category'], fallback: 'Healthcare professional')} · Candidate profile',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.slate500,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: _saving ? null : () => _editProfile(profile),
                  child: const Text('Edit Profile'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _verificationBanner(status),
          const SizedBox(height: 10),
          _section('Personal & contact information', Icons.person_outline, [
            _detail('Full name', name),
            _detail(
              'Email address',
              portalString(data.account, [
                'email_address',
                'email',
              ], fallback: 'Not provided'),
            ),
            _detail(
              'Phone number',
              portalString(data.account, [
                'phone_number',
                'phone',
              ], fallback: 'Not provided'),
            ),
            _detail(
              'Date of birth',
              portalString(profile, [
                'date_of_birth',
              ], fallback: 'Not provided'),
            ),
            _detail(
              'Gender',
              portalString(profile, ['gender'], fallback: 'Not provided'),
            ),
            _detail(
              'Current location',
              portalString(profile, [
                'current_location',
              ], fallback: 'Not provided'),
            ),
          ]),
          const SizedBox(height: 10),
          _section(
            'Professional information',
            Icons.health_and_safety_outlined,
            [
              _detail(
                'Category',
                portalString(profile, [
                  'professional_category',
                ], fallback: 'Not provided'),
              ),
              _detail(
                'Rejection count',
                portalString(profile, ['rejection_count'], fallback: '0'),
              ),
              _detail(
                'Qualification level',
                qualificationLevel.isEmpty
                    ? 'Not provided'
                    : qualificationLevel,
              ),
              _detail(
                'Education',
                education.isEmpty ? 'Not provided' : education,
              ),
              _detail(
                'Institution',
                institution.isEmpty ? 'Not provided' : institution,
              ),
              _detail('Professional summary', summary),
              _detail('Skills', _labels(profile['skills'])),
              _detail(
                'Certifications',
                certificationNames.isEmpty ? 'None listed' : certificationNames,
              ),
              _detail(
                'Previous employment',
                data.experiences.isEmpty
                    ? 'None listed'
                    : data.experiences
                          .map(
                            (row) => [
                              portalString(row, [
                                'job_position',
                                'position_title',
                              ]),
                              portalString(row, [
                                'organization_name',
                                'organization',
                              ]),
                            ].where((part) => part.isNotEmpty).join(' · '),
                          )
                          .where((text) => text.isNotEmpty)
                          .join('\n'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _section(
            'Uploaded verification files',
            Icons.description_outlined,
            profileFiles.isEmpty
                ? [
                    const Text(
                      'No verification files uploaded.',
                      style: TextStyle(fontSize: 12, color: AppColors.slate500),
                    ),
                  ]
                : profileFiles.entries
                      .map((entry) => _detail(entry.key, entry.value))
                      .toList(),
          ),
          const SizedBox(height: 10),
          _section('Employment preferences', Icons.work_outline, [
            _detail(
              'Preferred location',
              portalString(profile, [
                'preferred_location',
              ], fallback: 'No preference'),
            ),
            _detail('Work arrangement', workArrangement),
            _detail('Employment preference', preference),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue:
                  const [
                    'available',
                    'unavailable',
                    'employed',
                  ].contains(availability)
                  ? availability
                  : 'available',
              decoration: const InputDecoration(labelText: 'Availability'),
              items: const [
                DropdownMenuItem(value: 'available', child: Text('Available')),
                DropdownMenuItem(
                  value: 'unavailable',
                  child: Text('Unavailable'),
                ),
                DropdownMenuItem(value: 'employed', child: Text('Employed')),
              ],
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value != null) _saveAvailability(profile, value);
                    },
            ),
            if (_savingError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _savingError!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
            if (_saved != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _saved!,
                  style: const TextStyle(
                    color: AppColors.primary700,
                    fontSize: 12,
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 10),
          _section(
            'Qualifications & certificates',
            Icons.school_outlined,
            qualifications.isEmpty
                ? [
                    const Text(
                      'No qualifications added.',
                      style: TextStyle(fontSize: 12, color: AppColors.slate500),
                    ),
                  ]
                : qualifications
                      .map(
                        (row) => _bullet(
                          portalString(row, [
                            'title',
                          ], fallback: 'Qualification'),
                          [
                            portalString(row, ['institution']),
                            portalString(row, ['qualification_level']),
                          ].where((part) => part.isNotEmpty).join(' · '),
                        ),
                      )
                      .toList(),
          ),
          const SizedBox(height: 10),
          _section('Work experience', Icons.work_history_outlined, [
            if (data.experiences.isEmpty)
              const Text(
                'No work experience added.',
                style: TextStyle(fontSize: 12, color: AppColors.slate500),
              )
            else
              ...data.experiences.map(
                (row) => _bullet(
                  portalString(row, [
                    'job_position',
                    'position_title',
                  ], fallback: 'Position'),
                  portalString(row, [
                    'organization_name',
                    'organization',
                  ], fallback: ''),
                ),
              ),
          ]),
        ],
      );
    },
  );

  Widget _verificationBanner(String status) {
    final normalizedStatus = status.toLowerCase();
    final isVerified = normalizedStatus == 'verified';
    final isRejected =
        normalizedStatus == 'rejected' || normalizedStatus == 'declined';
    final isPending =
        normalizedStatus == 'pending' ||
        normalizedStatus == 'pending_review' ||
        normalizedStatus == 'under_review';
    final color = isVerified
        ? AppColors.success
        : isRejected
        ? AppColors.error
        : AppColors.warning;
    final bg = isVerified
        ? AppColors.successLight
        : isRejected
        ? AppColors.errorLight
        : AppColors.warningLight;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isVerified ? Icons.verified_outlined : Icons.pending_outlined,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profile Status: ${isPending ? 'Pending Review' : _label(status)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isVerified
                      ? 'Your profile is visible to employers.'
                      : isRejected
                      ? 'Review the rejection details and update your documents.'
                      : 'Your documents are under review by Rohobot administration. This usually takes 1-2 business days.',
                  style: TextStyle(fontSize: 11, color: color, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _label(String value) =>
      value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
  Widget _section(String title, IconData icon, List<Widget> children) =>
      PortalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: AppColors.primary700),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            ...children,
          ],
        ),
      );
  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.slate500),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.slate800,
          ),
        ),
      ],
    ),
  );
  Widget _bullet(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.circle, size: 6, color: AppColors.primary600),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.slate500,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProfileData {
  const _ProfileData(
    this.account,
    this.profile,
    this.qualifications,
    this.experiences,
  );
  final Map<String, dynamic> account;
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> qualifications;
  final List<Map<String, dynamic>> experiences;
}
