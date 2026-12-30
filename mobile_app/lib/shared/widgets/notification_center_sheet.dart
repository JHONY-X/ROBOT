import 'package:flutter/material.dart';

import '../../core/network/rohobot_api_service.dart';
import '../../core/theme/app_colors.dart';
import 'portal_page.dart';

class NotificationCenterSheet extends StatefulWidget {
  const NotificationCenterSheet({super.key, this.onChanged});

  final VoidCallback? onChanged;

  @override
  State<NotificationCenterSheet> createState() =>
      _NotificationCenterSheetState();
}

class _NotificationCenterSheetState extends State<NotificationCenterSheet> {
  final _api = RohobotApiService();
  late Future<List<Map<String, dynamic>>> _notifications = _load();
  Object? _actionError;
  Object? _busyId;
  bool _markingAll = false;

  Future<List<Map<String, dynamic>>> _load() async =>
      portalMapList(await _api.listNotifications());

  Future<void> _markRead(Map<String, dynamic> notification) async {
    final id = notification['id'];
    if (id == null) return;
    setState(() {
      _busyId = id;
      _actionError = null;
    });
    try {
      await _api.markNotificationRead(id);
      if (!mounted) return;
      setState(() => _notifications = _load());
      widget.onChanged?.call();
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _markAllRead() async {
    setState(() {
      _markingAll = true;
      _actionError = null;
    });
    try {
      await _api.markAllNotificationsRead();
      if (!mounted) return;
      setState(() => _notifications = _load());
      widget.onChanged?.call();
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .78,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Notifications',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.slate900,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _markingAll ? null : _markAllRead,
                  child: _markingAll
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Mark all as read'),
                ),
              ],
            ),
            if (_actionError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _actionError.toString(),
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _notifications,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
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
                            onPressed: () =>
                                setState(() => _notifications = _load()),
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    );
                  }
                  final rows = snapshot.data ?? const [];
                  if (rows.isEmpty) {
                    return const PortalEmptyState(
                      message: 'You have no notifications.',
                      icon: Icons.notifications_none_outlined,
                    );
                  }
                  return ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      final unread = row['is_read'] != true;
                      final id = row['id'];
                      return PortalCard(
                        padding: const EdgeInsets.all(13),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              unread
                                  ? Icons.notifications_active_outlined
                                  : Icons.notifications_none_outlined,
                              color: unread
                                  ? AppColors.primary700
                                  : AppColors.slate400,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    portalString(row, [
                                      'title',
                                    ], fallback: 'Notification'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: unread
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    portalString(row, ['message']),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      color: AppColors.slate600,
                                    ),
                                  ),
                                  if (portalString(row, [
                                    'created_at',
                                  ]).isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    Text(
                                      portalString(row, ['created_at']),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.slate500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (unread)
                              IconButton(
                                tooltip: 'Mark as read',
                                visualDensity: VisualDensity.compact,
                                onPressed: _busyId == id
                                    ? null
                                    : () => _markRead(row),
                                icon: _busyId == id
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.done,
                                        color: AppColors.primary700,
                                      ),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
