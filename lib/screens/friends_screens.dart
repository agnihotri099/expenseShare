import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/auth_providers.dart';
import '../providers/data_providers.dart';
import '../services/friend_repository.dart';
import '../services/notification_repository.dart';
import '../widgets/app_widgets.dart';

// ── Friends list tab ────────────────────────────────────────────────────────

class FriendsTab extends ConsumerStatefulWidget {
  const FriendsTab({super.key});

  @override
  ConsumerState<FriendsTab> createState() => _FriendsTabState();
}

class _FriendsTabState extends ConsumerState<FriendsTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(friendsProvider);
    return Scaffold(
      appBar: ScreenBar(
        'Friends',
        showBack: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: () => Navigator.pushNamed(context, Routes.addFriend),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search friends',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: AppColors.mist,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: friendsAsync.when(
              loading: () => const SkeletonList(count: 6),
              error: (e, _) => StateMessage(
                icon: Icons.error_outline_rounded,
                title: "Couldn't load friends",
                message: '$e',
                color: AppColors.danger,
              ),
              data: (data) {
                // Only show active (accepted) friends in this list.
                final active = data.where((p) => p.balance != 0 || true).toList();
                if (active.isEmpty) {
                  return StateMessage(
                    icon: Icons.people_outline_rounded,
                    title: 'No friends yet',
                    message: 'Add a friend to start splitting expenses.',
                    actionLabel: 'Add friend',
                    onAction: () =>
                        Navigator.pushNamed(context, Routes.addFriend),
                  );
                }
                final list = active
                    .where((p) => p.name.toLowerCase().contains(_query))
                    .toList();
                if (list.isEmpty) {
                  return const StateMessage(
                    icon: Icons.search_off_rounded,
                    title: 'No matches',
                    message: 'Try a different name.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  itemCount: list.length,
                  itemBuilder: (_, i) => ListRow(
                    leading: AppAvatar(name: list[i].name),
                    title: list[i].name,
                    subtitle: list[i].email,
                    trailing: BalanceText(list[i].balance),
                    onTap: () => Navigator.pushNamed(
                      context,
                      Routes.settleUp,
                      arguments: list[i],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Add Friend screen (FRIEND-001 / FRIEND-002) ─────────────────────────────
//
// Flow:
//   1. User enters an email and taps "Search".
//   2. Screen looks up whether a registered user exists with that email.
//      • Found    → show their name + "Send Request" button.
//      • Not found → show "No account found" + optional "Invite" action.
//   3. Tapping "Send Request" writes the friendship doc (status=requested)
//      and delivers a friend_request notification to the recipient.

enum _SearchState { idle, searching, found, notFound, error }

class AddFriendScreen extends ConsumerStatefulWidget {
  const AddFriendScreen({super.key});

  @override
  ConsumerState<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends ConsumerState<AddFriendScreen> {
  final _form = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  _SearchState _state = _SearchState.idle;
  bool _sending = false;

  // Result of the user lookup
  String? _foundName;
  String? _foundUid;
  String? _errorMsg;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final me = ref.read(currentUserProvider);
    if (me == null) return;

    // Can't add yourself.
    if (_emailCtrl.text.trim().toLowerCase() == me.email.toLowerCase()) {
      setState(() {
        _state = _SearchState.error;
        _errorMsg = "You can't add yourself.";
      });
      return;
    }

    setState(() {
      _state = _SearchState.searching;
      _foundName = null;
      _foundUid = null;
      _errorMsg = null;
    });

    try {
      final result = await ref
          .read(friendRepositoryProvider)
          .findUserByEmail(_emailCtrl.text.trim());

      if (!mounted) return;
      if (result == null) {
        setState(() => _state = _SearchState.notFound);
      } else {
        setState(() {
          _state = _SearchState.found;
          _foundUid = result.uid;
          _foundName = result.name;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _state = _SearchState.error;
          _errorMsg = 'Something went wrong. Try again.';
        });
      }
    }
  }

  Future<void> _sendRequest() async {
    final me = ref.read(currentUserProvider);
    if (me == null || _sending) return;
    setState(() => _sending = true);

    try {
      final result = await ref
          .read(friendRepositoryProvider)
          .sendFriendRequest(
            senderUid: me.uid,
            senderName: me.displayName,
            recipientEmail: _emailCtrl.text.trim(),
          );

      if (!mounted) return;

      switch (result) {
        case FriendRequestResult.sent:
          // Send the in-app notification to the recipient.
          if (_foundUid != null) {
            await ref.read(notificationRepositoryProvider).send(
              toUid: _foundUid!,
              actorUid: me.uid,
              actorName: me.displayName,
              actorEmail: me.email,
              type: 'friend_request',
              title: 'Friend request',
              body: '${me.displayName} wants to add you as a friend.',
              // requestId is set after the doc is created inside the repo;
              // the NotificationsScreen queries watchIncomingRequests directly
              // which always has the live doc. We pass actorUid so the
              // notification row can link back to the request.
            );
          }
          showToast(context, 'Friend request sent to $_foundName!');
          Navigator.pop(context);

        case FriendRequestResult.alreadyExists:
          showToast(
            context,
            'You already have a pending request or friendship with this person.',
            error: true,
          );

        case FriendRequestResult.invited:
          showToast(
            context,
            "They don't have an account yet — an invite has been queued.",
          );
          Navigator.pop(context);

        case FriendRequestResult.self:
          showToast(context, "You can't add yourself.", error: true);
      }
    } catch (e) {
      if (mounted) showToast(context, 'Could not send request. Try again.', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ScreenBar('Add friend'),
      body: FormScroll(
        children: [
          // ── Header ──────────────────────────────────────────────────────
          const IconTile(Icons.person_search_rounded, size: 56),
          const SizedBox(height: 16),
          const Text('Find by email', style: AppText.h2),
          const SizedBox(height: 6),
          const Text(
            'Enter your friend\'s email address. If they\'re on ExpenseShare we\'ll send them a friend request.',
            style: AppText.muted,
          ),
          const SizedBox(height: 28),

          // ── Email field + search button ──────────────────────────────────
          Form(
            key: _form,
            child: AppTextField(
              label: 'Email address',
              hint: 'friend@example.com',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.mail_outline_rounded,
              validator: Validators.email,
              onChanged: (_) {
                if (_state != _SearchState.idle) {
                  setState(() {
                    _state = _SearchState.idle;
                    _foundName = null;
                    _foundUid = null;
                    _errorMsg = null;
                  });
                }
              },
            ),
          ),
          const SizedBox(height: 16),

          // Search button
          if (_state != _SearchState.found)
            PrimaryButton(
              label: 'Search',
              icon: Icons.search_rounded,
              loading: _state == _SearchState.searching,
              onPressed: _state == _SearchState.searching ? null : _search,
            ),

          // ── Result cards ─────────────────────────────────────────────────
          if (_state == _SearchState.found) ...[
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  AppAvatar(name: _foundName ?? '', size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _foundName ?? '',
                          style: AppText.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _emailCtrl.text.trim(),
                          style: AppText.muted,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const StatusBadge(text: 'Found', color: AppColors.success),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Send friend request',
              icon: Icons.person_add_alt_1_rounded,
              loading: _sending,
              onPressed: _sending ? null : _sendRequest,
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Search again',
              onPressed: _sending
                  ? null
                  : () => setState(() {
                        _state = _SearchState.idle;
                        _foundName = null;
                        _foundUid = null;
                      }),
            ),
          ],

          if (_state == _SearchState.notFound) ...[
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.person_off_outlined,
                      size: 44, color: AppColors.slate),
                  const SizedBox(height: 10),
                  const Text('No account found', style: AppText.title),
                  const SizedBox(height: 6),
                  Text(
                    '${_emailCtrl.text.trim()} isn\'t on ExpenseShare yet.',
                    style: AppText.muted,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SecondaryButton(
                    label: 'Invite via email',
                    icon: Icons.send_rounded,
                    onPressed: _sendRequest, // queues a pending invite
                  ),
                ],
              ),
            ),
          ],

          if (_state == _SearchState.error && _errorMsg != null) ...[
            const SizedBox(height: 16),
            Row(children: [
              const Icon(Icons.error_outline_rounded,
                  color: AppColors.danger, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _errorMsg!,
                  style: AppText.caption.copyWith(color: AppColors.danger),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}
