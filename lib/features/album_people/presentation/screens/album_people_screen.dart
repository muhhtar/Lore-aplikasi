import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart' show resolveFileUrl;
import '../../../../shared/models/album.dart';
import '../../../../shared/models/person.dart';
import '../../../../shared/providers/repository_providers.dart';

/// Layar Album dan Orang.
///
/// Tab Album (daftar + tambah/hapus) & tab Orang (daftar + tambah/hapus).
/// Lihat wireframe: Lore - 7. Album dan Orang
class AlbumPeopleScreen extends ConsumerWidget {
  const AlbumPeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Album & Orang'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Album'), Tab(text: 'Orang')],
          ),
        ),
        body: const TabBarView(
          children: [_AlbumTab(), _PeopleTab()],
        ),
      ),
    );
  }
}

class _AlbumTab extends ConsumerWidget {
  const _AlbumTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(albumsProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorList(message: 'Gagal memuat album'),
      data: (albums) => Scaffold(
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showAddDialog(context, ref, isAlbum: true),
          child: const Icon(Icons.add),
        ),
        body: albums.isEmpty
            ? const Center(child: Text('Belum ada album'))
            : RefreshIndicator(
                onRefresh: () => ref.refresh(albumsProvider.future),
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: albums.length,
                  itemBuilder: (context, i) => _AlbumTile(album: albums[i]),
                ),
              ),
      ),
    );
  }
}

class _AlbumTile extends ConsumerWidget {
  const _AlbumTile({required this.album});
  final Album album;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 52,
          height: 52,
          child: album.coverUrl != null
              ? CachedNetworkImage(
                  imageUrl: resolveFileUrl(album.coverUrl),
                  fit: BoxFit.cover,
                  errorWidget: (c, u, e) => const _AlbumFallback(),
                )
              : const _AlbumFallback(),
        ),
      ),
      title: Text(album.name),
      subtitle: Text('${album.memoryCount} kenangan'),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        onPressed: () async {
          final ok = await _confirm(context, 'album', album.name);
          if (ok) {
            await ref.read(albumRepositoryProvider).deleteAlbum(album.id);
            ref.invalidate(albumsProvider);
          }
        },
      ),
    );
  }
}

class _AlbumFallback extends StatelessWidget {
  const _AlbumFallback();
  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.primaryContainer,
        child: Icon(Icons.photo_album_outlined,
            color: Theme.of(context).colorScheme.onPrimaryContainer),
      );
}

class _PeopleTab extends ConsumerWidget {
  const _PeopleTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(peopleProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorList(message: 'Gagal memuat orang'),
      data: (people) => Scaffold(
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showAddDialog(context, ref, isAlbum: false),
          child: const Icon(Icons.person_add_alt),
        ),
        body: people.isEmpty
            ? const Center(child: Text('Belum ada orang'))
            : RefreshIndicator(
                onRefresh: () => ref.refresh(peopleProvider.future),
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: people.length,
                  itemBuilder: (context, i) => _PersonTile(person: people[i]),
                ),
              ),
      ),
    );
  }
}

class _PersonTile extends ConsumerWidget {
  const _PersonTile({required this.person});
  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: person.avatarUrl != null
            ? CachedNetworkImageProvider(resolveFileUrl(person.avatarUrl))
            : null,
        child: person.avatarUrl == null ? Text(person.name.characters.first.toUpperCase()) : null,
      ),
      title: Text(person.name),
      subtitle: Text('${person.memoryCount} kenangan'),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        onPressed: () async {
          final ok = await _confirm(context, 'orang', person.name);
          if (ok) {
            await ref.read(personRepositoryProvider).deletePerson(person.id);
            ref.invalidate(peopleProvider);
          }
        },
      ),
    );
  }
}

class _ErrorList extends StatelessWidget {
  const _ErrorList({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(child: Text(message));
}

/// Dialog tambah album/orang.
Future<void> _showAddDialog(
  BuildContext context,
  WidgetRef ref, {
  required bool isAlbum,
}) async {
  final controller = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(isAlbum ? 'Album baru' : 'Orang baru'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: isAlbum ? 'Nama album' : 'Nama orang',
        ),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
  if (name == null || name.isEmpty) return;

  if (isAlbum) {
    await ref.read(albumRepositoryProvider).createAlbum(Album(id: '', name: name));
    ref.invalidate(albumsProvider);
  } else {
    await ref.read(personRepositoryProvider).createPerson(Person(id: '', name: name));
    ref.invalidate(peopleProvider);
  }
}

/// Konfirmasi hapus generik.
Future<bool> _confirm(BuildContext context, String type, String name) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Hapus $type "$name"?'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return result ?? false;
}
