import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/routes.dart';
import '../core/theme.dart';
import '../models/firestore_models.dart';
import '../models/models.dart';
import '../providers/auth_providers.dart';
import '../providers/data_providers.dart';
import '../widgets/app_widgets.dart';
import 'home_screen.dart' show categoryIcon;

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends ConsumerState<TransactionHistoryScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(myExpensesUiProvider);
    return Scaffold(
      appBar: const ScreenBar('Transaction history'),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final f in ['All', 'This month'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: expensesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => StateMessage(
                icon: Icons.error_outline_rounded,
                title: "Couldn't load history",
                message: '$e',
                color: AppColors.danger,
              ),
              data: (all) {
                final data = _filter == 'This month'
                    ? all
                          .where(
                            (e) =>
                                e.date == 'Today' ||
                                e.date == 'Yesterday' ||
                                !e.date.contains('/'),
                          )
                          .toList()
                    : all;
                if (data.isEmpty) {
                  return const StateMessage(
                    icon: Icons.history_rounded,
                    title: 'No transactions',
                    message: 'Expenses and settlements will appear here.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                  itemCount: data.length,
                  itemBuilder: (_, i) {
                    final e = data[i];
                    final showDate = i == 0 || data[i - 1].date != e.date;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showDate)
                          Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 4),
                            child: Text(e.date, style: AppText.caption),
                          ),
                        ListRow(
                          leading: IconTile(categoryIcon(e.category)),
                          title: e.title,
                          subtitle:
                              '${e.payer} paid ${money(e.amount)} · ${e.group}',
                          trailing: BalanceText(
                            e.payer == 'You'
                                ? e.amount - e.yourShare
                                : -e.yourShare,
                          ),
                          onTap: () => Navigator.pushNamed(
                            context,
                            Routes.expenseDetails,
                            arguments: e.id,
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _unreadOnly = false;
  // Tracks per-request action in progress ('accept'|'decline'|null).
  final Map<String, String?> _busy = {};

  (IconData, Color) _style(String t) => switch (t) {
        'expense' => (Icons.receipt_long_rounded, AppColors.primary),
        'settle' => (Icons.check_circle_rounded, AppColors.success),
        'reminder' => (Icons.alarm_rounded, AppColors.warning),
        'group' => (Icons.groups_rounded, AppColors.accent),
        'friend_request' => (Icons.person_add_alt_1_rounded, AppColors.cyan),
        _ => (Icons.notifications_rounded, AppColors.slate),
      };

  Future<void> _acceptRequest(AppNotification n) async {
    final me = ref.read(currentUserProvider);
    if (me == null || n.actorUid == null) return;
    setState(() => _busy[n.requestId ?? n.actorUid!] = 'accept');
    try {
      // Find the incoming request doc.
      final requests =
          ref.read(incomingFriendRequestsProvider).value ?? const [];
      final req = requests.where((r) => r.ownerUid == n.actorUid).firstOrNull;
      if (req == null) {
        showToast(context, 'Request no longer available.', error: true);
        return;
      }
      await ref.read(friendRepositoryProvider).acceptFriendRequest(
            requestDocId: req.id,
            acceptorUid: me.uid,
            acceptorName: me.displayName,
            acceptorEmail: me.email,
            senderUid: req.ownerUid,
            senderName: req.friendName,
            senderEmail: req.friendEmail,
          );
      // Send confirmation notification back to the requester.
      await ref.read(notificationRepositoryProvider).send(
            toUid: req.ownerUid,
            actorUid: me.uid,
            actorName: me.displayName,
            type: 'friend',
            title: 'Friend request accepted',
            body: '${me.displayName} accepted your friend request.',
          );
      // Mark this notification as read.
      await ref
          .read(notificationRepositoryProvider)
          .markRead(me.uid, n.id);
      if (mounted) showToast(context, 'You and ${req.friendName} are now friends!');
    } catch (e) {
      if (mounted) showToast(context, 'Could not accept. Try again.', error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(n.requestId ?? n.actorUid!));
    }
  }

  Future<void> _declineRequest(AppNotification n) async {
    final me = ref.read(currentUserProvider);
    if (me == null || n.actorUid == null) return;
    setState(() => _busy[n.requestId ?? n.actorUid!] = 'decline');
    try {
      final requests =
          ref.read(incomingFriendRequestsProvider).value ?? const [];
      final req = requests.where((r) => r.ownerUid == n.actorUid).firstOrNull;
      if (req != null) {
        await ref
            .read(friendRepositoryProvider)
            .declineFriendRequest(req.id);
      }
      if (mounted) showToast(context, 'Friend request declined.');
    } catch (e) {
      if (mounted) showToast(context, 'Could not decline. Try again.', error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(n.requestId ?? n.actorUid!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsUiProvider);
    final incomingRequests =
        ref.watch(incomingFriendRequestsProvider).value ?? const [];

    return Scaffold(
      appBar: ScreenBar(
        'Notifications',
        actions: [
          TextButton(
            onPressed: () async {
              await ref
                  .read(notificationRepositoryProvider)
                  .clearAll(ref.read(currentUserProvider)!.uid);
              if (mounted) showToast(context, 'Notifications cleared');
            },
            child: const Text('Clear all'),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Pending friend-request banner ─────────────────────────────
          if (incomingRequests.isNotEmpty)
            _FriendRequestBanner(
              requests: incomingRequests,
              onAccept: (req) => _acceptRequestDirect(req),
              onDecline: (req) => _declineRequestDirect(req),
              busy: _busy,
            ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: !_unreadOnly,
                    onSelected: (_) => setState(() => _unreadOnly = false),
                  ),
                  ChoiceChip(
                    label: const Text('Unread'),
                    selected: _unreadOnly,
                    onSelected: (_) => setState(() => _unreadOnly = true),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: notificationsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => StateMessage(
                icon: Icons.error_outline_rounded,
                title: "Couldn't load notifications",
                message: '$e',
                color: AppColors.danger,
              ),
              data: (data) {
                if (data.isEmpty) {
                  return const StateMessage(
                    icon: Icons.notifications_off_outlined,
                    title: "You're all caught up",
                    message: 'New activity will show up here.',
                  );
                }
                final list =
                    data.where((n) => !_unreadOnly || n.unread).toList();
                if (list.isEmpty) {
                  return const StateMessage(
                    icon: Icons.mark_email_read_outlined,
                    title: 'No unread notifications',
                    message: 'Everything has been read.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final n = list[i];
                    final s = _style(n.type);
                    final isFriendReq = n.type == 'friend_request';
                    final reqKey = n.requestId ?? n.actorUid ?? '';
                    final isBusy = _busy.containsKey(reqKey);

                    // For already-handled requests (not in incoming list),
                    // show without action buttons.
                    final hasOpenRequest = isFriendReq &&
                        n.actorUid != null &&
                        incomingRequests
                            .any((r) => r.ownerUid == n.actorUid);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListRow(
                          leading: IconTile(s.$1, color: s.$2),
                          title: n.title,
                          subtitle: '${n.body}\n${n.time}',
                          trailing: n.unread
                              ? const Icon(Icons.circle,
                                  size: 10, color: AppColors.primary)
                              : null,
                        ),
                        // Inline Accept / Decline for open friend requests
                        if (hasOpenRequest)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(56, 0, 0, 8),
                            child: Row(
                              children: [
                                _actionChip(
                                  label: 'Accept',
                                  color: AppColors.success,
                                  loading:
                                      isBusy && _busy[reqKey] == 'accept',
                                  enabled: !isBusy,
                                  onTap: () => _acceptRequest(n),
                                ),
                                const SizedBox(width: 8),
                                _actionChip(
                                  label: 'Decline',
                                  color: AppColors.danger,
                                  loading:
                                      isBusy && _busy[reqKey] == 'decline',
                                  enabled: !isBusy,
                                  onTap: () => _declineRequest(n),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Helper: accept directly from the banner (has the doc object).
  Future<void> _acceptRequestDirect(FriendshipDoc req) async {
    final me = ref.read(currentUserProvider);
    if (me == null) return;
    setState(() => _busy[req.id] = 'accept');
    try {
      await ref.read(friendRepositoryProvider).acceptFriendRequest(
            requestDocId: req.id,
            acceptorUid: me.uid,
            acceptorName: me.displayName,
            acceptorEmail: me.email,
            senderUid: req.ownerUid,
            senderName: req.friendName,
            senderEmail: req.friendEmail,
          );
      await ref.read(notificationRepositoryProvider).send(
            toUid: req.ownerUid,
            actorUid: me.uid,
            actorName: me.displayName,
            type: 'friend',
            title: 'Friend request accepted',
            body: '${me.displayName} accepted your friend request.',
          );
      if (mounted) showToast(context, 'You and ${req.friendName} are now friends!');
    } catch (_) {
      if (mounted) showToast(context, 'Could not accept. Try again.', error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(req.id));
    }
  }

  Future<void> _declineRequestDirect(FriendshipDoc req) async {
    setState(() => _busy[req.id] = 'decline');
    try {
      await ref.read(friendRepositoryProvider).declineFriendRequest(req.id);
      if (mounted) showToast(context, 'Request declined.');
    } catch (_) {
      if (mounted) showToast(context, 'Could not decline. Try again.', error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(req.id));
    }
  }

  Widget _actionChip({
    required String label,
    required Color color,
    required bool loading,
    required bool enabled,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: enabled ? 0.12 : 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: loading
              ? SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: color),
                )
              : Text(label,
                  style: TextStyle(
                      color: enabled ? color : AppColors.slate,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
        ),
      );
}

// ── Friend-request banner ───────────────────────────────────────────────────

class _FriendRequestBanner extends StatelessWidget {
  final List<FriendshipDoc> requests;
  final void Function(FriendshipDoc) onAccept;
  final void Function(FriendshipDoc) onDecline;
  final Map<String, String?> busy;

  const _FriendRequestBanner({
    required this.requests,
    required this.onAccept,
    required this.onDecline,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      decoration: BoxDecoration(
        color: AppColors.cyan.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                const Icon(Icons.person_add_alt_1_rounded,
                    color: AppColors.cyan, size: 18),
                const SizedBox(width: 8),
                Text(
                  '${requests.length} pending friend '
                  '${requests.length == 1 ? 'request' : 'requests'}',
                  style: AppText.label.copyWith(color: AppColors.cyan),
                ),
              ],
            ),
          ),
          for (final req in requests) _RequestRow(
            req: req,
            isBusy: busy.containsKey(req.id),
            action: busy[req.id],
            onAccept: () => onAccept(req),
            onDecline: () => onDecline(req),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _RequestRow extends StatelessWidget {
  final FriendshipDoc req;
  final bool isBusy;
  final String? action;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _RequestRow({
    required this.req,
    required this.isBusy,
    required this.action,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          AppAvatar(name: req.friendName.isNotEmpty ? req.friendName : req.friendEmail, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  req.friendName.isNotEmpty ? req.friendName : req.friendEmail,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(req.friendEmail, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Accept button
          _chip(
            label: 'Accept',
            color: AppColors.success,
            loading: isBusy && action == 'accept',
            enabled: !isBusy,
            onTap: onAccept,
          ),
          const SizedBox(width: 6),
          // Decline button
          _chip(
            label: 'Decline',
            color: AppColors.danger,
            loading: isBusy && action == 'decline',
            enabled: !isBusy,
            onTap: onDecline,
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required Color color,
    required bool loading,
    required bool enabled,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: enabled ? 0.12 : 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: loading
              ? SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 2, color: color),
                )
              : Text(
                  label,
                  style: TextStyle(
                    color: enabled ? color : AppColors.slate,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      );
}

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.thisMonth;

  static const _palette = [
    AppColors.primary,
    AppColors.cyan,
    AppColors.accent,
    AppColors.light,
    AppColors.slate,
  ];

  String _label(ReportPeriod p) => switch (p) {
    ReportPeriod.thisMonth => 'This month',
    ReportPeriod.lastMonth => 'Last month',
    ReportPeriod.year => 'Year',
  };

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(reportsProvider(_period));
    return Scaffold(
      appBar: ScreenBar(
        'Reports',
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            onPressed: () => showToast(context, 'Report exported as CSV'),
          ),
        ],
      ),
      body: reportAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StateMessage(
          icon: Icons.error_outline_rounded,
          title: "Couldn't load reports",
          message: '$e',
          color: AppColors.danger,
        ),
        data: (report) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final p in ReportPeriod.values)
                  ChoiceChip(
                    label: Text(_label(p)),
                    selected: _period == p,
                    onSelected: (_) => setState(() => _period = p),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _stat(
                    'Total spent',
                    money(report.totalSpent),
                    Icons.trending_up_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _stat(
                    'Your share',
                    money(report.yourShare),
                    Icons.pie_chart_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionHeader('Weekly spending'),
            const SizedBox(height: 8),
            AppCard(
              child: SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (int i = 0; i < report.weekly.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    heightFactor: report.weekly[i].clamp(
                                      0.02,
                                      1.0,
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: AppGradients.brand,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader('By category'),
            const SizedBox(height: 8),
            if (report.byCategory.isEmpty)
              const StateMessage(
                icon: Icons.pie_chart_outline_rounded,
                title: 'No spending yet',
                message: 'Add an expense to see your breakdown.',
              )
            else
              AppCard(
                child: Column(
                  children: [
                    for (int i = 0; i < report.byCategory.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    report.byCategory[i].$1,
                                    style: AppText.body,
                                  ),
                                ),
                                Text(
                                  '${(report.byCategory[i].$2 * 100).round()}%',
                                  style: AppText.label,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: report.byCategory[i].$2,
                                minHeight: 8,
                                color: _palette[i % _palette.length],
                                backgroundColor: AppColors.mist,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon, size: 36),
        const SizedBox(height: 12),
        Text(label, style: AppText.caption),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: AppText.h2),
        ),
      ],
    ),
  );
}
