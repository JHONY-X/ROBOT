import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/network/offline_sync_manager.dart';
import '../core/network/rohobot_api_service.dart';
import '../shared/widgets/brand_ribbon.dart';
import '../shared/widgets/notification_center_sheet.dart';
import '../shared/widgets/portal_page.dart';
import '../shared/widgets/profile_avatar.dart';

class NavItem {
  final String title;
  final IconData icon;
  final Widget screen;

  const NavItem({
    required this.title,
    required this.icon,
    required this.screen,
  });
}

class DashboardScaffold extends StatefulWidget {
  final String role; // 'candidate' | 'employer'
  final List<NavItem> navItems;
  final VoidCallback onSignOut;
  final String? organizationName;
  final String? packageTier;

  const DashboardScaffold({
    super.key,
    required this.role,
    required this.navItems,
    required this.onSignOut,
    this.organizationName,
    this.packageTier,
  });

  @override
  State<DashboardScaffold> createState() => DashboardScaffoldState();
}

class DashboardScaffoldState extends State<DashboardScaffold> {
  int _currentIndex = 0;
  String? _accountInitials;
  String? _accountName;
  Map<String, dynamic> _accountProfile = const {};
  Map<String, dynamic> _professionalProfile = const {};
  Map<String, dynamic> _organizationProfile = const {};
  int? _unreadNotificationCount;
  Object? _notificationLoadError;

  @override
  void initState() {
    super.initState();
    _loadAccountInitials();
    _refreshNotificationCount();
    if (widget.role == 'employer') _loadOrganizationProfile();
    if (widget.role == 'candidate') _loadProfessionalProfile();
  }

  Future<void> _loadOrganizationProfile() async {
    try {
      final organization = await RohobotApiService().getMyOrganization();
      if (!mounted || organization is! Map) return;
      setState(
        () => _organizationProfile = Map<String, dynamic>.from(organization),
      );
    } catch (_) {
      // The account avatar remains available when organization data is offline.
    }
  }

  Future<void> _loadProfessionalProfile() async {
    try {
      final profile = await RohobotApiService().getMyProfessionalProfile();
      if (!mounted || profile is! Map) return;
      setState(() => _professionalProfile = Map<String, dynamic>.from(profile));
    } catch (_) {
      // The account avatar remains available when profile data is offline.
    }
  }

  Future<void> _loadAccountInitials() async {
    try {
      final profile = await RohobotApiService().getUserProfile();
      if (profile is! Map || !mounted) return;
      final accountProfile = Map<String, dynamic>.from(profile);
      final first = profile['first_name']?.toString().trim() ?? '';
      final last = profile['last_name']?.toString().trim() ?? '';
      final fullName =
          (profile['full_name'] ?? profile['name'])?.toString().trim() ?? '';
      final displayName = fullName.isNotEmpty
          ? fullName
          : [first, last].where((part) => part.isNotEmpty).join(' ');
      final parts = displayName
          .split(RegExp(r'\s+'))
          .where((part) => part.isNotEmpty)
          .toList();
      final initials = first.isNotEmpty && last.isNotEmpty
          ? '${first[0]}${last[0]}'
          : parts.length >= 2
          ? '${parts.first[0]}${parts.last[0]}'
          : parts.isNotEmpty
          ? parts.first.substring(0, parts.first.length > 1 ? 2 : 1)
          : '';
      if (initials.isNotEmpty || displayName.isNotEmpty) {
        setState(() {
          _accountInitials = initials.isEmpty ? null : initials.toUpperCase();
          _accountName = displayName.isEmpty ? null : displayName;
        });
      }
      setState(() => _accountProfile = accountProfile);
    } catch (_) {
      // Keep a role-based avatar when account details are unavailable offline.
    }
  }

  Future<void> _refreshNotificationCount() async {
    try {
      final notifications = portalMapList(
        await RohobotApiService().listNotifications(),
      );
      if (!mounted) return;
      setState(() {
        _unreadNotificationCount = notifications
            .where((notification) => notification['is_read'] != true)
            .length;
        _notificationLoadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _notificationLoadError = error);
    }
  }

  Future<void> _openNotifications() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) =>
          NotificationCenterSheet(onChanged: _refreshNotificationCount),
    );
    if (mounted) _refreshNotificationCount();
  }

  List<Map<String, dynamic>> get _accountImageSources {
    final sources = <Map<String, dynamic>>[_accountProfile];
    void addNestedMaps(Map<String, dynamic> map) {
      for (final value in map.values) {
        if (value is Map) {
          final nested = Map<String, dynamic>.from(value);
          sources.add(nested);
          addNestedMaps(nested);
        } else if (value is List) {
          for (final item in value.whereType<Map>()) {
            final nested = Map<String, dynamic>.from(item);
            sources.add(nested);
            addNestedMaps(nested);
          }
        }
      }
    }

    addNestedMaps(_accountProfile);
    if (_professionalProfile.isNotEmpty) {
      sources.add(_professionalProfile);
      addNestedMaps(_professionalProfile);
    }
    if (_organizationProfile.isNotEmpty) {
      sources.add(_organizationProfile);
      addNestedMaps(_organizationProfile);
    }
    return sources;
  }

  void selectIndex(int index) {
    if (index < 0 || index >= widget.navItems.length) return;
    setState(() => _currentIndex = index);
  }

  bool get canGoBack => _currentIndex != 0;

  bool handleSystemBack() {
    if (!canGoBack) return false;
    selectIndex(0);
    return true;
  }

  String get _roleTitle {
    switch (widget.role) {
      case 'employer':
        return 'Employer';
      default:
        return 'Professional';
    }
  }

  String get _roleInitials {
    switch (widget.role) {
      case 'employer':
        return 'HR';
      default:
        return 'HP';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = widget.navItems[_currentIndex];
    final screenWidth = MediaQuery.sizeOf(context).width;
    final showAccountName = screenWidth >= 700;
    final showPackageTier = screenWidth >= 640;
    final reservedActionsWidth =
        104 + (showAccountName ? 154 : 0) + (showPackageTier ? 110 : 0);
    final titleMaxWidth = (screenWidth - 88 - reservedActionsWidth)
        .clamp(80.0, 600.0)
        .toDouble();
    final baseTheme = Theme.of(context);
    final dashboardTheme = baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: AppColors.accent600,
        secondary: AppColors.primary700,
      ),
    );

    return Theme(
      data: dashboardTheme,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Column(
            children: [
              const BrandRibbon(height: 3),
              AppBar(
                elevation: 0,
                backgroundColor: Colors.white,
                titleSpacing: 8,
                title: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: titleMaxWidth),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.accent600,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'RH',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          currentItem.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  if (widget.role == 'employer' &&
                      widget.packageTier != null &&
                      showPackageTier) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primary200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.packageTier!,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  IconButton(
                    tooltip: _notificationLoadError == null
                        ? 'Notifications'
                        : 'Notifications could not be loaded. Tap to retry.',
                    onPressed: _openNotifications,
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(
                          Icons.notifications_none_rounded,
                          color: AppColors.slate600,
                        ),
                        if (_notificationLoadError != null)
                          Positioned(
                            right: -3,
                            top: -3,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                color: AppColors.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                          )
                        else if ((_unreadNotificationCount ?? 0) > 0)
                          Positioned(
                            right: -8,
                            top: -7,
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              decoration: const BoxDecoration(
                                color: AppColors.accent600,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _unreadNotificationCount! > 99
                                    ? '99+'
                                    : '$_unreadNotificationCount',
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: TextButton(
                      onPressed: () {
                        final settingsIndex = widget.navItems.indexWhere(
                          (item) => item.title == 'Account settings',
                        );
                        if (settingsIndex >= 0) selectIndex(settingsIndex);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.slate900,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ProfileAvatar(
                            sources: _accountImageSources,
                            name: _accountName ?? '',
                            radius: 16,
                            fallback: _accountInitials ?? _roleInitials,
                          ),
                          if (showAccountName && _accountName != null) ...[
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(
                                _accountName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        drawer: Drawer(
          backgroundColor: Colors.white,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.accent600,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'RH',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Rohobot',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary800,
                            ),
                          ),
                          Text(
                            '$_roleTitle Portal',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.slate500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.slate100),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    itemCount: widget.navItems.length,
                    itemBuilder: (context, index) {
                      final item = widget.navItems[index];
                      final isSelected = index == _currentIndex;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ListTile(
                          leading: Icon(
                            item.icon,
                            size: 20,
                            color: isSelected
                                ? AppColors.primary700
                                : AppColors.slate500,
                          ),
                          title: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primary700
                                  : AppColors.slate700,
                            ),
                          ),
                          selected: isSelected,
                          selectedTileColor: AppColors.primary50,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          onTap: () {
                            setState(() => _currentIndex = index);
                            Navigator.pop(context); // close drawer
                          },
                        ),
                      );
                    },
                  ),
                ),
                const Divider(height: 1, color: AppColors.slate100),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ListTile(
                    leading: const Icon(
                      Icons.logout_rounded,
                      color: AppColors.error,
                    ),
                    title: const Text(
                      'Sign out',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onTap: () async {
                      Navigator.pop(context);
                      final pending = OfflineSyncManager.instance.pendingCount;
                      if (pending > 0) {
                        final shouldSignOut = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Pending changes'),
                            content: Text(
                              '$pending change(s) have not reached the server yet. They will remain encrypted on this device and can sync after you sign in again as the same account.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Stay signed in'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Sign out'),
                              ),
                            ],
                          ),
                        );
                        if (shouldSignOut != true) return;
                      }
                      widget.onSignOut();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        body: currentItem.screen,
      ),
    );
  }
}
