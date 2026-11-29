import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../shared/models/user_settings.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../app/router/app_router.dart';

/// Layar Pengaturan.
///
/// Profil, tema (tersimpan di backend + lokal), pengingat, kuota ilustrasi,
/// dan keluar.
/// Lihat wireframe: Lore - 9. Pengaturan
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final settingsAsync = ref.watch(userSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          // Profil — ketuk untuk edit foto/nama/sandi.
          ListTile(
            leading: UserAvatar(
              label: user?.displayName ?? user?.email ?? '?',
              avatarUrl: user?.avatarUrl,
              radius: 26,
            ),
            title: Text(user?.displayName ?? user?.email ?? 'Pengguna'),
            subtitle: Text(user?.email ?? ''),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(RoutePaths.editProfile),
          ),
          const Divider(),

          // Tema.
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Tema'),
            trailing: Text(switch (ref.watch(themeModeProvider)) {
              ThemeMode.light => 'Terang',
              ThemeMode.dark => 'Gelap',
              ThemeMode.system => 'Sistem',
            }),
            onTap: () => _pickTheme(context, ref),
          ),

          // Pengingat harian + waktu.
          settingsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (settings) => Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('Pengingat harian kenangan'),
                  value: settings.reminderEnabled,
                  onChanged: (v) => _saveSettings(
                    ref,
                    settings.copyWith(reminderEnabled: v),
                  ),
                ),
                ListTile(
                  enabled: settings.reminderEnabled,
                  leading: const Icon(Icons.schedule),
                  title: const Text('Waktu pengingat'),
                  trailing: Text(settings.reminderTime),
                  onTap: () => _pickReminderTime(context, ref, settings),
                ),
              ],
            ),
          ),

          // Kuota ilustrasi.
          settingsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (settings) => ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Kuota ilustrasi AI hari ini'),
              trailing: Text(
                '${settings.dailyIllustrationUsed}/${settings.dailyIllustrationLimit}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),

          const Divider(),

          // Keluar + hapus akun.
          ListTile(
            leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
            title: Text(
              'Keluar',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () async {
              await ref.read(authRepositoryProvider).signOut();
              ref.invalidate(allMemoriesProvider);
              ref.invalidate(albumsProvider);
              ref.invalidate(peopleProvider);
              ref.invalidate(capsulesProvider);
              ref.invalidate(userSettingsProvider);
            },
          ),
          ListTile(
            leading:
                Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
            title: Text(
              'Hapus akun',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            subtitle: const Text('Menghapus akun beserta seluruh datanya'),
            onTap: () => _confirmDeleteAccount(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTheme(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in [ThemeMode.system, ThemeMode.light, ThemeMode.dark])
              ListTile(
                leading: Icon(
                  switch (mode) {
                    ThemeMode.system => Icons.settings_suggest_outlined,
                    ThemeMode.light => Icons.light_mode_outlined,
                    ThemeMode.dark => Icons.dark_mode_outlined,
                  },
                ),
                title: Text(switch (mode) {
                  ThemeMode.system => 'Ikuti sistem',
                  ThemeMode.light => 'Terang',
                  ThemeMode.dark => 'Gelap',
                }),
                trailing: ref.read(themeModeProvider) == mode
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(ctx, mode),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;

    // Terapkan lokal + simpan ke backend.
    await ref.read(themeModeProvider.notifier).setMode(selected);
    final settingsAsync = ref.read(userSettingsProvider);
    final settings = settingsAsync.valueOrNull;
    if (settings != null) {
      _saveSettings(ref, settings.copyWith(themeMode: selected.name));
    }
  }

  /// Pilih jam pengingat (TimePicker), simpan ke backend.
  Future<void> _pickReminderTime(
    BuildContext context,
    WidgetRef ref,
    UserSettings settings,
  ) async {
    final parts = settings.reminderTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 20,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );

    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;

    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    _saveSettings(ref, settings.copyWith(reminderTime: value));
  }

  /// Konfirmasi lalu hapus akun permanen.
  Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus akun?'),
        content: const Text(
          'Seluruh kenangan, album, kapsul waktu, dan pengaturan akan '
          'terhapus permanen. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(authRepositoryProvider).deleteAccount();
      ref.invalidate(allMemoriesProvider);
      ref.invalidate(albumsProvider);
      ref.invalidate(peopleProvider);
      ref.invalidate(capsulesProvider);
      ref.invalidate(userSettingsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal menghapus akun: $e')));
      }
    }
  }

  void _saveSettings(WidgetRef ref, UserSettings settings) async {
    try {
      await ref.read(userSettingsRepositoryProvider).saveSettings(settings);
      ref.invalidate(userSettingsProvider);
    } catch (e) {
      // Gagal simpan backend tidak fatal — tema lokal tetap berlaku.
    }
  }
}
