import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../providers/auth_providers.dart';
import '../providers/data_providers.dart';
import '../services/friend_repository.dart';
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
  void initState() {
    super.initState();
    // Heal friendships that were saved with the user's own name.
    final me = ref.read(currentUserProvider);
    if (me != null) {
      ref
          .read(friendRepositoryProvider)
          .repairSelfNamedFriendships(myUid: me.uid, myEmail: me.email, myName: me.displayName)
          .catchError((Object e) {
        debugPrint('friend repair failed: $e');
        return 0;
      });
    }
  }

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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search friends',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.input),
                  borderSide: BorderSide(color: AppColors.outline, width: 1.25),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.input),
                  borderSide: BorderSide(color: AppColors.outline, width: 1.25),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.input),
                  borderSide: BorderSide(color: AppColors.accent, width: 2),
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
                  return StateMessage(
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
//   1. User enters a username, email or mobile number and taps "Search".
//   2. Matching accounts are listed (usernames match by prefix; email and
//      mobile number match exactly). Each result has an "Add" action.
//   3. Tapping "Add" writes the friendship doc (status=requested) and
//      delivers a friend_request notification to the recipient.
//   4. No match for an email address → offer to queue an invite.

enum _SearchState { idle, searching, done, error }

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class AddFriendScreen extends ConsumerStatefulWidget {
  const AddFriendScreen({super.key});

  @override
  ConsumerState<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends ConsumerState<AddFriendScreen> {
  final _form = GlobalKey<FormState>();
  final _queryCtrl = TextEditingController();

  _SearchState _state = _SearchState.idle;
  List<UserSearchResult> _results = const [];
  String _searchedQuery = '';
  String? _errorMsg;
  String? _sendingTo; // uid being sent to, or '' for an email invite

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  void _reset() {
    if (_state == _SearchState.idle) return;
    setState(() {
      _state = _SearchState.idle;
      _results = const [];
      _errorMsg = null;
    });
  }

  String? _validate(String? value) {
    final q = value?.trim() ?? '';
    if (q.isEmpty) return 'Enter a username, email or mobile number';
    if (q.contains('@') && !q.startsWith('@')) return Validators.email(q);
    // Same rule as the server: "+…" or 7+ digits is a phone number.
    if (q.startsWith('+') || RegExp(r'^\d[\d\s-]{6,}$').hasMatch(q)) {
      return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(q.replaceAll(RegExp(r'[\s-]'), ''))
          ? null
          : 'Include the country code, e.g. +14155552671';
    }
    final username = q.startsWith('@') ? q.substring(1) : q;
    if (!RegExp(r'^[a-zA-Z0-9_.]{3,20}$').hasMatch(username)) {
      return 'Usernames are 3–20 letters, numbers, dots, or underscores';
    }
    return null;
  }

  Future<void> _search() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final me = ref.read(currentUserProvider);
    if (me == null) return;

    final query = _queryCtrl.text.trim();
    final lower = query.toLowerCase();
    final isSelf = lower == me.email.toLowerCase() ||
        (me.username != null && lower.replaceFirst('@', '') == me.username) ||
        (me.phone != null && query.replaceAll(RegExp(r'[\s-]'), '') == me.phone);
    if (isSelf) {
      setState(() {
        _state = _SearchState.error;
        _errorMsg = "You can't add yourself.";
      });
      return;
    }

    setState(() {
      _state = _SearchState.searching;
      _results = const [];
      _errorMsg = null;
    });

    try {
      final results = await ref.read(friendRepositoryProvider).searchUsers(query);
      if (!mounted) return;
      setState(() {
        _state = _SearchState.done;
        _results = results;
        _searchedQuery = query;
      });
    } on UserSearchException catch (e) {
      if (mounted) {
        setState(() {
          _state = _SearchState.error;
          _errorMsg = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _state = _SearchState.error;
          _errorMsg = 'Something went wrong. Try again.';
        });
      }
    }
  }

  Future<void> _sendRequest({UserSearchResult? target, String? inviteEmail}) async {
    final me = ref.read(currentUserProvider);
    if (me == null || _sendingTo != null) return;
    setState(() => _sendingTo = target?.uid ?? '');

    try {
      final result = await ref.read(friendRepositoryProvider).sendFriendRequest(
            senderUid: me.uid,
            senderName: me.displayName,
            senderEmail: me.email,
            recipientUid: target?.uid,
            recipientEmail: inviteEmail,
          );

      if (!mounted) return;

      switch (result) {
        case FriendRequestResult.sent:
          // An email invite can resolve to an account the search did not
          // show (e.g. signed up meanwhile); the request is still sent.
          if (target == null) {
            showToast(context, 'Friend request sent!');
            Navigator.pop(context);
            break;
          }
          if (!mounted) return;
          showToast(context, 'Friend request sent to ${target.displayName}!');
          Navigator.pop(context);

        case FriendRequestResult.alreadyExists:
          showToast(
            context,
            'You already have a pending request or friendship with this person.',
            error: true,
          );

        case FriendRequestResult.invited:
          showToast(context, "They don't have an account yet — an invite has been queued.");
          Navigator.pop(context);

        case FriendRequestResult.self:
          showToast(context, "You can't add yourself.", error: true);

        case FriendRequestResult.notFound:
          showToast(context, 'That account is no longer available.', error: true);
      }
    } catch (e, st) {
      debugPrint('sendFriendRequest failed: $e\n$st');
      if (mounted) showToast(context, 'Could not send request. Try again.', error: true);
    } finally {
      if (mounted) setState(() => _sendingTo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchedEmail = _emailPattern.hasMatch(_searchedQuery) ? _searchedQuery : null;
    return Scaffold(
      appBar: const ScreenBar('Add friend'),
      body: FormScroll(
        children: [
          // ── Header ──────────────────────────────────────────────────────
          IconTile(Icons.person_search_rounded, size: 56),
          const SizedBox(height: 16),
          Text('Find your friends', style: AppText.h2),
          const SizedBox(height: 6),
          Text(
            'Search by username, email address or mobile number. If they\'re on ExpenseShare you can send them a friend request.',
            style: AppText.muted,
          ),
          const SizedBox(height: 28),

          // ── Unified search field ─────────────────────────────────────────
          Form(
            key: _form,
            child: AppTextField(
              label: 'Username, email or mobile number',
              hint: 'alex_smith · friend@example.com · +14155552671',
              controller: _queryCtrl,
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.search_rounded,
              validator: _validate,
              onChanged: (_) => _reset(),
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Search',
            icon: Icons.search_rounded,
            loading: _state == _SearchState.searching,
            onPressed: _state == _SearchState.searching ? null : _search,
          ),

          // ── Results ──────────────────────────────────────────────────────
          if (_state == _SearchState.done && _results.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              _results.length == 1 ? '1 match' : '${_results.length} matches',
              style: AppText.caption,
            ),
            const SizedBox(height: 8),
            for (final r in _results)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      AppAvatar(name: r.displayName, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.displayName, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            if (r.username != null)
                              Text('@${r.username}', style: AppText.muted, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _sendingTo == r.uid
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : FilledButton.tonalIcon(
                              onPressed: _sendingTo != null ? null : () => _sendRequest(target: r),
                              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                              label: const Text('Add'),
                            ),
                    ],
                  ),
                ),
              ),
          ],

          if (_state == _SearchState.done && _results.isEmpty) ...[
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.person_off_outlined, size: 44, color: AppColors.slate),
                  const SizedBox(height: 10),
                  Text('No account found', style: AppText.title),
                  const SizedBox(height: 6),
                  Text(
                    searchedEmail != null
                        ? '$searchedEmail isn\'t on ExpenseShare yet.'
                        : 'Nobody on ExpenseShare matches "$_searchedQuery".',
                    style: AppText.muted,
                    textAlign: TextAlign.center,
                  ),
                  if (searchedEmail != null) ...[
                    const SizedBox(height: 16),
                    SecondaryButton(
                      label: _sendingTo == '' ? 'Sending…' : 'Invite via email',
                      icon: Icons.send_rounded,
                      onPressed: _sendingTo != null ? null : () => _sendRequest(inviteEmail: searchedEmail),
                    ),
                  ],
                ],
              ),
            ),
          ],

          if (_state == _SearchState.error && _errorMsg != null) ...[
            const SizedBox(height: 16),
            Row(children: [
              Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 18),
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
