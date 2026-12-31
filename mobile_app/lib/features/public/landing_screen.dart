import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/brand_ribbon.dart';

class LandingScreen extends StatelessWidget {
  final VoidCallback onLogin;
  final VoidCallback onRegisterEmployer;
  final VoidCallback onNavigateCandidate;
  final VoidCallback onNavigatePrivacy;

  const LandingScreen({
    super.key,
    required this.onLogin,
    required this.onRegisterEmployer,
    required this.onNavigateCandidate,
    required this.onNavigatePrivacy,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF6),
      body: SafeArea(
        child: Column(
          children: [
            const BrandRibbon(height: 4),
            _buildNavigation(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHero(),
                    _buildTrustPoints(),
                    _buildPathways(),
                    _buildPlatformFeatures(),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigation() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: const BoxDecoration(
      color: Color(0xFFFCFDF9),
      border: Border(bottom: BorderSide(color: Color(0xFFE7EBE4))),
    ),
    child: const Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.primary800,
          child: Icon(Icons.favorite_rounded, color: Colors.white, size: 16),
        ),
        SizedBox(width: 8),
        Text(
          'Rohobot',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.primary900,
          ),
        ),
      ],
    ),
  );

  Widget _buildHero() => Container(
    margin: const EdgeInsets.fromLTRB(12, 14, 12, 0),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0xFF194333),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 21, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'A digital platform designed to connect healthcare '
                'professionals and healthcare organizations across Ethiopia.',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 24,
                  height: 1.03,
                  letterSpacing: -.55,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 17),
              FilledButton.icon(
                onPressed: onRegisterEmployer,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                label: const Text('Register your Organization'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE2EEDC),
                  foregroundColor: const Color(0xFF194333),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: onLogin,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF9CB4A5)),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                child: const Text('Sign in'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 210,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/care-team-hero.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (context, error, stackTrace) => const ColoredBox(
                  color: AppColors.primary700,
                  child: Icon(
                    Icons.medical_services_outlined,
                    color: Colors.white70,
                    size: 64,
                  ),
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAF6),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primary100,
                        child: Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary800,
                          size: 18,
                        ),
                      ),
                      SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Built for Ethiopia',
                            style: TextStyle(
                              color: AppColors.primary900,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Rooted in Addis Ababa',
                            style: TextStyle(
                              color: Color(0xFF5B6C61),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildTrustPoints() => Container(
    margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF0F4ED),
      border: Border.all(color: const Color(0xFFDDE6D9)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Column(
      children: [
        _TrustPoint(
          icon: Icons.verified_user_outlined,
          label: 'Profile review workflow',
        ),
        _TrustPoint(
          icon: Icons.groups_2_outlined,
          label: 'Built for care teams',
        ),
        _TrustPoint(
          icon: Icons.favorite_border_rounded,
          label: 'People-first hiring',
        ),
      ],
    ),
  );

  Widget _buildPathways() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 38, 12, 34),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TWO PATHWAYS, ONE PURPOSE',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.35,
            fontWeight: FontWeight.w800,
            color: AppColors.accent700,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'A better starting point for healthcare work.',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 30,
            height: 1.02,
            letterSpacing: -.7,
            fontWeight: FontWeight.w700,
            color: AppColors.primary900,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Whether you’re building your career or looking for qualified people, '
          'Rohobot gives you a clear place to begin.',
          style: TextStyle(fontSize: 12, height: 1.6, color: Color(0xFF56685E)),
        ),
        const SizedBox(height: 18),
        _PathwayCard(
          icon: Icons.monitor_heart_outlined,
          index: '01',
          title: 'Healthcare professionals',
          description: 'Build your professional profile, share your experience, and explore career opportunities.',
          action: 'Sign in',
          onTap: onNavigateCandidate,
          candidate: true,
        ),
        const SizedBox(height: 11),
        _PathwayCard(
          icon: Icons.business_center_outlined,
          index: '02',
          title: 'Healthcare employers',
          description: 'Register your organization and find a clearer way to connect with healthcare talent.',
          action: 'Register organization',
          onTap: onRegisterEmployer,
        ),
      ],
    ),
  );

  Widget _buildPlatformFeatures() => Container(
    color: const Color(0xFFF0F4ED),
    padding: const EdgeInsets.fromLTRB(12, 35, 12, 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ONE CONNECTED PLATFORM',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.35,
            fontWeight: FontWeight.w800,
            color: AppColors.primary700,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Designed around care teams.',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 29,
            height: 1.04,
            letterSpacing: -.6,
            fontWeight: FontWeight.w700,
            color: AppColors.primary900,
          ),
        ),
        const SizedBox(height: 17),
        const _FeatureCard(
          icon: Icons.groups_2_outlined,
          title: 'Professional profiles',
          description:
              'Experience, qualifications, and career details in one place.',
        ),
        const SizedBox(height: 9),
        const _FeatureCard(
          icon: Icons.business_center_outlined,
          title: 'Organization tools',
          description:
              'Recruitment workflows designed for healthcare employers.',
        ),
        const SizedBox(height: 9),
        const _FeatureCard(
          icon: Icons.verified_user_outlined,
          title: 'People-first process',
          description:
              'Profile review and support for both sides of healthcare hiring.',
        ),
      ],
    ),
  );

  Widget _buildFooter() => Container(
    width: double.infinity,
    color: const Color(0xFF102D22),
    padding: const EdgeInsets.fromLTRB(12, 23, 12, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: Color(0xFFD8EAD1),
              child: Icon(
                Icons.favorite_rounded,
                color: AppColors.primary800,
                size: 16,
              ),
            ),
            SizedBox(width: 8),
            Text(
              'Rohobot',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.center,
          child: TextButton(
            onPressed: onNavigatePrivacy,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              textStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Privacy & data protection'),
          ),
        ),
        const Text(
          '© 2026 Rohobot Job Creation Initiative. Addis Ababa, Ethiopia.',
          style: TextStyle(color: Color(0xFFD0DDD4), fontSize: 10, height: 1.5),
        ),
      ],
    ),
  );
}

class _TrustPoint extends StatelessWidget {
  const _TrustPoint({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Icon(icon, size: 15, color: AppColors.primary800),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primary800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PathwayCard extends StatelessWidget {
  const _PathwayCard({
    required this.icon,
    required this.index,
    required this.title,
    required this.description,
    required this.action,
    required this.onTap,
    this.candidate = false,
  });

  final IconData icon;
  final String index;
  final String title;
  final String description;
  final String action;
  final VoidCallback onTap;
  final bool candidate;

  @override
  Widget build(BuildContext context) {
    final accent = candidate ? AppColors.primary800 : AppColors.accent700;
    return Material(
      color: candidate ? const Color(0xFFEBF2E8) : const Color(0xFFF8ECEF),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFFE0E7DF)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      color: candidate
                          ? const Color(0xFFDCE9D8)
                          : const Color(0xFFF2DCE3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: accent, size: 19),
                  ),
                  const Spacer(),
                  Text(
                    '/ $index',
                    style: TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF17382B),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.55,
                  color: Color(0xFF53665C),
                ),
              ),
              const SizedBox(height: 9),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      action,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, color: accent, size: 15),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFFCFDF9),
      border: Border.all(color: const Color(0xFFE2E9DF)),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F0E3),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary800, size: 17),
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
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF17382B),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 10,
                  height: 1.5,
                  color: Color(0xFF53665C),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
