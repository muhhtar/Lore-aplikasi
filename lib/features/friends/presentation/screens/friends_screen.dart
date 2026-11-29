import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/utils/audio_recorder.dart' show toMultipartFile;
import '../../../../shared/models/social.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Layar Teman (mutualan): cerita teman, daftar teman, dan permintaan.
class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(friendRequestsProvider);
    final incomingCount = requestsAsync.valueOrNull?.incoming.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teman'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(text: 'Cerita'),
            const Tab(text: 'Teman'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Permintaan'),
                  if (incomingCount > 0) ...[
                    const SizedBox(width: 6),
                    _Badge(count: incomingCount),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCompose,
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Bagikan Cerita'),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _StoriesTab(onLike: _toggleLike, onComment: _addComment, onDelete: _deleteStory),
          _FriendsTab(onRemove: _removeFriend),
          _RequestsTab(onRespond: _respond, onAddFriend: _openAddFriend),
        ],
      ),
    );
  }

  // ── Aksi cerita ───────────────────────────────────────────

  Future<void> _toggleLike(SharedStory story) async {
    try {
      await ref.read(socialRepositoryProvider).toggleLike(story);
      ref.invalidate(socialFeedProvider);
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _addComment(SharedStory story, String body) async {
    try {
      await ref.read(socialRepositoryProvider).addComment(story, body);
      ref.invalidate(socialFeedProvider);
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _deleteStory(SharedStory story) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus cerita?'),
        content: const Text('Cerita ini akan dihapus dari linimasa teman.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(socialRepositoryProvider).deleteStory(story.id);
      ref.invalidate(socialFeedProvider);
    } catch (e) {
      _toast('$e');
    }
  }

  /// Formulir bagikan cerita (teks + foto opsional).
  ///
  /// Semua status form disimpan di dalam sheet (StatefulBuilder) — tidak ada
  /// `setState` pada layar induk, sehingga tidak ada assertion saat sheet ditutup.
  Future<void> _openCompose() async {
    final posted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => const _ComposeSheet(),
    );
    if (posted == true) _toast('Cerita dibagikan');
  }

  // ── Aksi teman ────────────────────────────────────────────

  Future<void> _respond(FriendRequest request, {required bool accept}) async {
    try {
      await ref
          .read(socialRepositoryProvider)
          .respond(request.requestId, accept: accept);
      refreshSocial(ref.invalidate);
      _toast(accept ? 'Permintaan diterima' : 'Permintaan ditolak');
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _removeFriend(FriendUser friend) async {
    try {
      await ref.read(socialRepositoryProvider).removeFriend(friend.id);
      refreshSocial(ref.invalidate);
      _toast('Teman dihapus');
    } catch (e) {
      _toast('$e');
    }
  }

  /// Dialog tambah teman: cari berdasarkan email/nama lalu kirim permintaan.
  Future<void> _openAddFriend() async {
    final controller = TextEditingController();
    List<FriendUser> results = [];
    bool searching = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> search(String q) async {
            if (q.trim().length < 2) {
              setSheetState(() => results = []);
              return;
            }
            setSheetState(() => searching = true);
            try {
              final users =
                  await ref.read(socialRepositoryProvider).searchUsers(q.trim());
              setSheetState(() => results = users);
            } catch (e) {
              _toast('$e');
            } finally {
              setSheetState(() => searching = false);
            }
          }

          Future<void> send(String email) async {
            try {
              await ref.read(socialRepositoryProvider).sendRequest(email);
              if (ctx.mounted) Navigator.pop(ctx);
              refreshSocial(ref.invalidate);
              _toast('Permintaan dikirim ke $email');
            } catch (e) {
              _toast('$e');
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Tambah Teman',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Cari berdasarkan email atau nama, lalu kirim permintaan.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'nama@email.com / nama',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: search,
                ),
                const SizedBox(height: 8),
                if (searching)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        // Opsi kirim langsung ke email persis.
                        if (_looksLikeEmail(controller.text.trim()))
                          ListTile(
                            leading: const Icon(Icons.alternate_email),
                            title: Text('Kirim ke ${controller.text.trim()}'),
                            onTap: () => send(controller.text.trim()),
                          ),
                        for (final u in results)
                          ListTile(
                            leading: UserAvatar(
                              label: u.label,
                              avatarUrl: u.avatarUrl,
                            ),
                            title: Text(u.label),
                            subtitle: Text(u.email),
                            trailing: const Icon(Icons.person_add_alt_1),
                            onTap: () => send(u.email),
                          ),
                        if (results.isEmpty &&
                            !_looksLikeEmail(controller.text.trim()))
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'Ketik minimal 2 karakter untuk mencari.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );

    controller.dispose();
  }

  bool _looksLikeEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

// ── Tab: cerita ─────────────────────────────────────────────

class _StoriesTab extends ConsumerWidget {
  const _StoriesTab({
    required this.onLike,
    required this.onComment,
    required this.onDelete,
  });

  final Future<void> Function(SharedStory) onLike;
  final Future<void> Function(SharedStory, String) onComment;
  final Future<void> Function(SharedStory) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedAsync = ref.watch(socialFeedProvider);
    final me = ref.watch(currentUserProvider);

    return feedAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorState(
        message: '$e',
        onRetry: () => ref.invalidate(socialFeedProvider),
      ),
      data: (stories) {
        if (stories.isEmpty) {
          return const _EmptyState(
            icon: Icons.auto_stories_outlined,
            title: 'Belum ada cerita',
            subtitle:
                'Bagikan cerita pertamamu, atau tambah teman untuk melihat cerita mereka.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(socialFeedProvider),
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 96),
            itemCount: stories.length,
            itemBuilder: (_, i) {
              final s = stories[i];
              return StoryCard(
                story: s,
                isMine: s.author.id == me?.uid,
                onToggleLike: () => onLike(s),
                onAddComment: (body) => onComment(s, body),
                onDelete: () => onDelete(s),
              );
            },
          ),
        );
      },
    );
  }
}

// ── Tab: teman ──────────────────────────────────────────────

class _FriendsTab extends ConsumerWidget {
  const _FriendsTab({required this.onRemove});

  final Future<void> Function(FriendUser) onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friendsAsync = ref.watch(friendsProvider);

    return friendsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorState(
        message: '$e',
        onRetry: () => ref.invalidate(friendsProvider),
      ),
      data: (friends) {
        if (friends.isEmpty) {
          return const _EmptyState(
            icon: Icons.group_outlined,
            title: 'Belum punya teman',
            subtitle:
                'Buka tab Permintaan untuk menambah teman lewat email atau nama.',
          );
        }
        return ListView.builder(
          itemCount: friends.length,
          itemBuilder: (_, i) {
            final f = friends[i];
            return ListTile(
              leading: UserAvatar(label: f.label, avatarUrl: f.avatarUrl),
              title: Text(f.label),
              subtitle: Text(f.email),
              trailing: IconButton(
                icon: const Icon(Icons.person_remove_outlined),
                tooltip: 'Hapus teman',
                onPressed: () => onRemove(f),
              ),
            );
          },
        );
      },
    );
  }
}

// ── Tab: permintaan ─────────────────────────────────────────

class _RequestsTab extends ConsumerWidget {
  const _RequestsTab({required this.onRespond, required this.onAddFriend});

  final Future<void> Function(FriendRequest, {required bool accept}) onRespond;
  final VoidCallback onAddFriend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(friendRequestsProvider);

    return requestsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorState(
        message: '$e',
        onRetry: () => ref.invalidate(friendRequestsProvider),
      ),
      data: (data) {
        return ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SecondaryButton(
                label: 'Tambah Teman',
                icon: Icons.person_add_alt_1,
                onPressed: onAddFriend,
              ),
            ),
            _SectionHeader('Permintaan Masuk (${data.incoming.length})'),
            if (data.incoming.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('Tidak ada permintaan masuk.'),
              ),
            for (final r in data.incoming)
              ListTile(
                leading: UserAvatar(
                  label: r.user.label,
                  avatarUrl: r.user.avatarUrl,
                ),
                title: Text(r.user.label),
                subtitle: Text(r.user.email),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle_outline),
                      color: Colors.green,
                      tooltip: 'Terima',
                      onPressed: () => onRespond(r, accept: true),
                    ),
                    IconButton(
                      icon: const Icon(Icons.cancel_outlined),
                      color: Theme.of(context).colorScheme.error,
                      tooltip: 'Tolak',
                      onPressed: () => onRespond(r, accept: false),
                    ),
                  ],
                ),
              ),
            _SectionHeader('Terkirim (${data.outgoing.length})'),
            if (data.outgoing.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('Tidak ada permintaan terkirim.'),
              ),
            for (final r in data.outgoing)
              ListTile(
                leading: UserAvatar(
                  label: r.user.label,
                  avatarUrl: r.user.avatarUrl,
                ),
                title: Text(r.user.label),
                subtitle: Text(r.user.email),
                trailing: const Text('Menunggu'),
              ),
          ],
        );
      },
    );
  }
}

// ── Sheet: bagikan cerita ───────────────────────────────────

/// Sheet "Bagikan Cerita" — mengelola statusnya sendiri (teks, foto, loading)
/// lalu menutup dengan `true` bila berhasil.
class _ComposeSheet extends ConsumerStatefulWidget {
  const _ComposeSheet();

  @override
  ConsumerState<_ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends ConsumerState<_ComposeSheet> {
  final _textController = TextEditingController();
  XFile? _image;
  bool _sending = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Bagikan Cerita',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _textController,
            maxLines: 4,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Apa yang ingin kamu bagikan hari ini?',
            ),
          ),
          const SizedBox(height: 12),
          if (_image != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  const Icon(Icons.image_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _image!.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _image = null),
                  ),
                ],
              ),
            ),
          SecondaryButton(
            label: _image == null ? 'Tambah Foto' : 'Ganti Foto',
            icon: Icons.add_photo_alternate_outlined,
            onPressed: _sending ? null : _pickImage,
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Bagikan',
            isLoading: _sending,
            onPressed: _sending ? null : _submit,
          ),
        ],
      ),
    );
  }

  /// Pilih foto dari galeri (dibatasi ukurannya agar upload ringan).
  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() => _image = picked);
    } catch (e) {
      _toast('Gagal memilih foto: $e');
    }
  }

  /// Kirim cerita ke backend (teks + foto opsional).
  Future<void> _submit() async {
    final text = _textController.text.trim();
    if (text.isEmpty && _image == null) {
      _toast('Tulis cerita atau pilih foto dulu');
      return;
    }

    setState(() => _sending = true);
    try {
      Object? upload;
      if (_image != null) upload = await toMultipartFile(_image!);
      await ref
          .read(socialRepositoryProvider)
          .createStory(text, imageFile: upload);
      ref.invalidate(socialFeedProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

// ── Widget kecil bersama ────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.error,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onError,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_outlined,
                size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            const Text('Gagal memuat data'),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            SecondaryButton(label: 'Coba lagi', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
