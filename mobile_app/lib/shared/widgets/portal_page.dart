import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class PortalPage extends StatelessWidget {
  const PortalPage({
    super.key,
    required this.title,
    required this.description,
    required this.children,
    this.icon,
    this.onRefresh,
  });
  final String title;
  final String description;
  final List<Widget> children;
  final IconData? icon;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final content = SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (icon != null) ...[
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.primary50,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          icon,
                          size: 20,
                          color: AppColors.primary700,
                        ),
                      ),
                      const SizedBox(width: 11),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slate900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            description,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AppColors.slate600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ...children,
              ],
            ),
          ),
        ),
      );
      if (onRefresh == null) return content;
      return RefreshIndicator(
        color: AppColors.primary700,
        onRefresh: onRefresh!,
        child: content,
      );
    },
  );
}

class PortalCard extends StatelessWidget {
  const PortalCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: AppColors.slate200),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08000000),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

class PortalEmptyState extends StatelessWidget {
  const PortalEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
  });
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => PortalCard(
    child: Column(
      children: [
        Icon(icon, size: 30, color: AppColors.slate400),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppColors.slate600),
        ),
      ],
    ),
  );
}

class PortalDashedEmptyState extends StatelessWidget {
  const PortalDashedEmptyState({
    super.key,
    required this.message,
    this.subtitle,
    this.icon,
    this.minHeight = 150,
  });

  final String message;
  final String? subtitle;
  final IconData? icon;
  final double minHeight;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PortalDashedBorderPainter(),
    child: Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 32, color: AppColors.slate300),
            const SizedBox(height: 10),
          ],
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.slate700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.slate500),
            ),
          ],
        ],
      ),
    ),
  );
}

class _PortalDashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD7E1E8)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );
    for (final metric in path.computeMetrics()) {
      var position = 0.0;
      while (position < metric.length) {
        final end = (position + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(position, end), paint);
        position += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

List<Map<String, dynamic>> portalMapList(dynamic value) {
  dynamic rows = value;
  if (rows is Map) {
    final collection =
        rows['results'] ?? rows['data'] ?? rows['items'] ?? rows['records'];
    rows = collection ?? (rows.isEmpty ? const [] : [rows]);
  }
  if (rows is! List) return const [];
  return rows
      .whereType<Map>()
      .map((row) => Map<String, dynamic>.from(row))
      .toList();
}

String portalString(
  Map<String, dynamic> map,
  List<String> keys, {
  String fallback = '',
}) {
  for (final key in keys) {
    final value = map[key];
    if (value != null && value.toString().trim().isNotEmpty) {
      if (value is Map) {
        for (final nestedKey in const [
          'name',
          'title',
          'organization_name',
          'full_name',
          'url',
          'image_url',
          'path',
        ]) {
          final nestedValue = value[nestedKey];
          if (nestedValue != null && nestedValue.toString().trim().isNotEmpty) {
            return nestedValue.toString();
          }
        }
        continue;
      }
      return value.toString();
    }
  }
  return fallback;
}

String portalProfessionalName(Map<String, dynamic> profile) {
  final user = profile['user'] is Map
      ? Map<String, dynamic>.from(profile['user'] as Map)
      : const <String, dynamic>{};
  for (final source in [profile, user]) {
    for (final key in const [
      'professional_name',
      'full_name',
      'display_name',
      'name',
    ]) {
      final value = source[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
  }
  final firstName = user['first_name'] ?? profile['first_name'];
  final lastName = user['last_name'] ?? profile['last_name'];
  final name = [firstName, lastName]
      .map((part) => part?.toString().trim() ?? '')
      .where((part) => part.isNotEmpty)
      .join(' ');
  return name.isNotEmpty ? name : 'Professional #${profile['id'] ?? ''}';
}
