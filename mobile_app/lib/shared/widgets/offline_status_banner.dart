import 'package:flutter/material.dart';

import 'dart:async';

import '../../core/network/offline_sync_manager.dart';

class OfflineStatusBanner extends StatefulWidget {
  const OfflineStatusBanner({super.key});

  @override
  State<OfflineStatusBanner> createState() => _OfflineStatusBannerState();
}

class _OfflineStatusBannerState extends State<OfflineStatusBanner>
    with WidgetsBindingObserver {
  final _status = OfflineSyncManager.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_status.onAppResumed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    return AnimatedBuilder(
      animation: status,
      builder: (context, _) {
        if (!status.isOffline &&
            status.pendingCount == 0 &&
            status.syncIssue == null) {
          return const SizedBox.shrink();
        }
        final hasIssue = status.syncIssue != null;
        final background = hasIssue
            ? const Color(0xFFFFE4E6)
            : const Color(0xFFFFF4D6);
        final foreground = hasIssue
            ? const Color(0xFF9F1239)
            : const Color(0xFF854D0E);
        final cachedAt = status.lastCacheReadAt?.toLocal();
        final cachedTime = cachedAt == null
            ? ''
            : ' · data saved ${cachedAt.year}-${cachedAt.month.toString().padLeft(2, '0')}-${cachedAt.day.toString().padLeft(2, '0')} ${cachedAt.hour.toString().padLeft(2, '0')}:${cachedAt.minute.toString().padLeft(2, '0')}';
        final message =
            status.syncIssue ??
            (status.isOffline
                ? 'Offline mode · showing saved data$cachedTime${status.pendingCount > 0 ? ' · ${status.pendingCount} change(s) waiting to sync' : ''}'
                : '${status.pendingCount} change(s) waiting to sync');
        return Material(
          color: background,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  Icon(
                    hasIssue ? Icons.sync_problem : Icons.cloud_off_outlined,
                    size: 17,
                    color: foreground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (status.pendingCount > 0 || hasIssue)
                    TextButton(
                      onPressed: hasIssue
                          ? status.clearSyncIssue
                          : status.onAppResumed,
                      style: TextButton.styleFrom(
                        foregroundColor: foreground,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: Text(hasIssue ? 'Dismiss' : 'Sync'),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
