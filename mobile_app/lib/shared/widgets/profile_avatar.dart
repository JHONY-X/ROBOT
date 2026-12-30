import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.sources,
    required this.name,
    this.imageFields = const [
      'profile_picture',
      'profile_pic',
      'profile_photo',
      'profilePhoto',
      'profile_photo_url',
      'profile_image_url',
      'profile_pic_url',
      'photo_url',
      'picture_url',
      'image_url',
      'avatar_url',
      'profile_image',
      'user_image',
      'user_photo',
      'picture',
      'photo',
      'image',
      'avatar',
      'organization_logo',
      'organazation_logo',
      'logo_url',
    ],
    this.radius = 18,
    this.fallback,
  });

  final List<Map<String, dynamic>> sources;
  final String name;
  final List<String> imageFields;
  final double radius;
  final String? fallback;

  String? _imageUrl() {
    for (final source in sources) {
      final url = _findImageUrl(source);
      if (url == null) continue;
      final uri = Uri.tryParse(url);
      if (uri == null) continue;
      if (uri.hasScheme) return uri.toString();
      final base = Uri.parse(ApiClient.baseUrl);
      if (url.startsWith('/')) {
        return base
            .replace(path: '', query: null, fragment: null)
            .resolve(url)
            .toString();
      }
      return base
          .replace(path: '${base.path}/', query: null, fragment: null)
          .resolve(url)
          .toString();
    }
    return null;
  }

  String? _findImageUrl(Map<dynamic, dynamic> source) {
    for (final field in imageFields) {
      final value = source[field];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is Map) {
        final url = _extractUrl(value);
        if (url != null) return url;
      }
    }
    for (final key in const [
      'profile',
      'professional_profile',
      'candidate',
      'user',
      'organization',
      'account',
      'data',
      'results',
    ]) {
      final nested = source[key];
      if (nested is Map) {
        final url = _findImageUrl(nested);
        if (url != null) return url;
      }
    }
    return null;
  }

  String? _extractUrl(Object? value) {
    if (value is String) {
      final url = value.trim();
      return url.isEmpty ? null : url;
    }
    if (value is Map) {
      for (final key in const [
        'url',
        'image_url',
        'photo_url',
        'profile_picture',
        'profile_image',
        'src',
      ]) {
        final url = _extractUrl(value[key]);
        if (url != null) return url;
      }
    }
    return null;
  }

  String _initials() {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = parts.take(2).map((part) => part[0]).join().toUpperCase();
    return initials.isEmpty ? (fallback ?? 'RH') : initials;
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _imageUrl();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary100,
      child: ClipOval(
        child: imageUrl == null
            ? _fallback()
            : Image.network(
                imageUrl,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _fallback(),
              ),
      ),
    );
  }

  Widget _fallback() => SizedBox(
    width: radius * 2,
    height: radius * 2,
    child: Center(
      child: Text(
        _initials(),
        style: const TextStyle(
          color: AppColors.primary800,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}
