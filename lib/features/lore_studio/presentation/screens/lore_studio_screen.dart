import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart' show resolveFileUrl;
import '../../../../shared/models/memory.dart';
import '../../../../shared/network/studio_service.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../../../../shared/widgets/widgets.dart';

/// Layar Lore Studio — Ilustrasi AI.
///
/// Input deskripsi → generate ilustrasi (mock backend) → pratinjau
/// → simpan sebagai kenangan bergaya ilustrasi.
/// Lihat wireframe: Lore - 5. Lore Studio (Ilustrasi AI)
class LoreStudioScreen extends ConsumerStatefulWidget {
  const LoreStudioScreen({super.key});

  @override
  ConsumerState<LoreStudioScreen> createState() => _LoreStudioScreenState();
}

class _LoreStudioScreenState extends ConsumerState<LoreStudioScreen> {
  final _controller = TextEditingController();
  bool _isGenerating = false;
  IllustrationResult? _result;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final description = _controller.text.trim();
    if (description.isEmpty) return;

    setState(() {
      _isGenerating = true;
      _error = null;
      _result = null;
    });

    try {
      final result =
          await ref.read(studioServiceProvider).generateIllustration(description);
      setState(() => _result = result);
      ref.invalidate(userSettingsProvider);
    } catch (e) {
      setState(() => _error = 'Gagal membuat ilustrasi: $e');
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _saveAsMemory() async {
    final result = _result;
    if (result == null) return;
    setState(() => _isSaving = true);

    try {
      await ref.read(memoryRepositoryProvider).createMemory(
            Memory(
              id: '',
              title: 'Ilustrasi: ${_controller.text.trim()}',
              content: _controller.text.trim(),
              date: DateTime.now(),
              isApproximate: false,
              mood: MemoryMood.hangat,
              imageSource: ImageSource.ilustrasiAi,
              imageUrl: result.illustrationUrl,
              createdAt: DateTime.now(),
            ),
          );
      ref.invalidate(allMemoriesProvider);
      ref.invalidate(memoriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ilustrasi tersimpan sebagai kenangan ✓')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final settings = ref.watch(userSettingsProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Lore Studio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (settings != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Kuota hari ini: ${settings.dailyIllustrationRemaining} dari ${settings.dailyIllustrationLimit}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          TextField(
            controller: _controller,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Deskripsikan ilustrasi yang ingin dibuat',
              hintText: 'Contoh: ilustrasi nostalgia kota Bandung di malam hari',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Buat Ilustrasi',
            isLoading: _isGenerating,
            onPressed: _generate,
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: TextStyle(color: scheme.error)),
          ],
          const SizedBox(height: 20),

          // Hasil.
          if (_result != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CachedNetworkImage(
                imageUrl: resolveFileUrl(_result!.illustrationUrl),
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Sisa kuota: ${_result!.remaining}',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Simpan sebagai Kenangan',
              isLoading: _isSaving,
              onPressed: _saveAsMemory,
            ),
          ],
        ],
      ),
    );
  }
}
