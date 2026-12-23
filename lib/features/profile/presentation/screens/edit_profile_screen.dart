import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/api_client.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Layar Edit Profil: foto profil, nama tampilan, dan ganti kata sandi.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _savingName = false;
  bool _savingPassword = false;
  bool _uploadingAvatar = false;
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    // Isi kolom nama sekali saja dari user yang sedang login.
    if (!_initialized && user != null) {
      _nameController.text = user.displayName ?? '';
      _initialized = true;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Foto profil ──────────────────────────────────
          Center(
            child: _AvatarPicker(
              avatarUrl: user?.avatarUrl,
              initials: _initials(user?.displayName, user?.email),
              busy: _uploadingAvatar,
              onTap: _pickAvatar,
            ),
          ),
          const SizedBox(height: 28),

          // ── Nama tampilan ────────────────────────────────
          Text('Nama', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Nama tampilan kamu',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) {
                if ((v ?? '').trim().isEmpty) return 'Nama tidak boleh kosong';
                if (v!.trim().length > 120) return 'Nama maksimal 120 karakter';
                return null;
              },
            ),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Simpan Nama',
            isLoading: _savingName,
            onPressed: _savingName ? null : _saveName,
          ),

          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 16),

          // ── Ganti kata sandi ─────────────────────────────
          Text(
            'Ganti Kata Sandi',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _currentPasswordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Kata sandi lama',
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _newPasswordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Kata sandi baru',
              prefixIcon: Icon(Icons.lock_reset_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Ulangi kata sandi baru',
              prefixIcon: Icon(Icons.lock_reset_outlined),
            ),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Ganti Kata Sandi',
            isLoading: _savingPassword,
            onPressed: _savingPassword ? null : _savePassword,
          ),
        ],
      ),
    );
  }

  /// Ambil foto dari kamera atau galeri.
  Future<void> _pickAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil dari kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _uploadingAvatar = true);
    try {
      await ref.read(authRepositoryProvider).updateAvatar(picked);
      _toast('Foto profil diperbarui');
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  /// Simpan nama tampilan.
  Future<void> _saveName() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _savingName = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .updateDisplayName(_nameController.text.trim());
      _toast('Nama berhasil disimpan');
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  /// Ganti kata sandi (wajib sandi lama).
  Future<void> _savePassword() async {
    final current = _currentPasswordController.text;
    final next = _newPasswordController.text;
    final confirm = _confirmPasswordController.text;

    if (current.isEmpty || next.isEmpty) {
      _toast('Isi kata sandi lama dan baru');
      return;
    }
    if (next.length < 6) {
      _toast('Kata sandi baru minimal 6 karakter');
      return;
    }
    if (next != confirm) {
      _toast('Ulangi kata sandi tidak sama');
      return;
    }

    setState(() => _savingPassword = true);
    try {
      await ref.read(authRepositoryProvider).updatePassword(
            currentPassword: current,
            newPassword: next,
          );
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _toast('Kata sandi berhasil diganti');
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Inisial dari nama/email untuk avatar tanpa foto.
  String _initials(String? name, String? email) {
    final source = (name?.trim().isNotEmpty ?? false)
        ? name!.trim()
        : (email ?? '?');
    if (source.isEmpty) return '?';
    final parts = source.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return source[0].toUpperCase();
  }
}

/// Avatar bulat besar dengan tombol kamera.
class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({
    required this.avatarUrl,
    required this.initials,
    required this.busy,
    required this.onTap,
  });

  final String? avatarUrl;
  final String initials;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final full = resolveFileUrl(avatarUrl);
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        CircleAvatar(
          radius: 52,
          backgroundColor:
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
          foregroundImage:
              full.isEmpty ? null : CachedNetworkImageProvider(full),
          child: Text(
            initials,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        if (busy)
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 0,
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
            ),
          ),
        Material(
          color: Theme.of(context).colorScheme.primary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: busy ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                Icons.photo_camera,
                size: 20,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
