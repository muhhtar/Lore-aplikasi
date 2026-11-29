import 'dart:async';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' as picker;

import '../../../../core/utils/audio_recorder.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/memory.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../../../../shared/widgets/widgets.dart';

/// Layar Tambah Kenangan.
///
/// Form: judul, cerita, tanggal (+ perkiraan), mood, foto, rekaman suara, tempat.
/// Lihat wireframe: Lore - 4. Tambah Kenangan
class AddMemoryScreen extends ConsumerStatefulWidget {
  const AddMemoryScreen({super.key});

  @override
  ConsumerState<AddMemoryScreen> createState() => _AddMemoryScreenState();
}

class _AddMemoryScreenState extends ConsumerState<AddMemoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _placeController = TextEditingController();

  DateTime _date = DateTime.now();
  bool _isApproximate = false;
  MemoryMood _mood = MemoryMood.hangat;

  XFile? _imageFile;
  XFile? _audioFile;
  bool _isRecording = false;
  DateTime? _recordStartedAt;
  int _recordedSeconds = 0;
  bool _isSaving = false;
  Timer? _recordTicker;

  final _recorder = SimpleAudioRecorder();
  final _picker = picker.ImagePicker();

  @override
  void dispose() {
    _recordTicker?.cancel();
    _titleController.dispose();
    _contentController.dispose();
    _placeController.dispose();
    // dispose() perekam bersifat async — panggil tanpa menunggu di sini.
    _recorder.dispose();
    super.dispose();
  }

  /// Mulai pembaruan label durasi tiap detik.
  void _startTicker() {
    _recordTicker?.cancel();
    _recordTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _isRecording) setState(() {});
    });
  }

  /// Hentikan timer & simpan durasi akhir.
  void _stopTicker() {
    _recordTicker?.cancel();
    _recordTicker = null;
    if (_recordStartedAt != null) {
      _recordedSeconds = DateTime.now().difference(_recordStartedAt!).inSeconds;
    }
  }

  int get _recordSeconds => _recordStartedAt == null
      ? 0
      : DateTime.now().difference(_recordStartedAt!).inSeconds;

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<picker.ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(ctx, picker.ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(ctx, picker.ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked != null) setState(() => _imageFile = picked);
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      try {
        final file = await _recorder.stop();
        _stopTicker();
        setState(() {
          _isRecording = false;
          _recordStartedAt = null;
          if (file != null) _audioFile = file;
        });
        if (file == null && mounted) {
          _showMessage(_recorder.lastError ?? 'Rekaman tidak menghasilkan file.');
        }
      } catch (e) {
        _stopTicker();
        setState(() {
          _isRecording = false;
          _recordStartedAt = null;
        });
        if (mounted) _showMessage('$e');
      }
      return;
    }

    // Mulai merekam.
    final granted = await _recorder.requestPermission();
    if (!granted) {
      if (mounted) {
        _showMessage(
          _recorder.lastError ??
              'Izin mikrofon diperlukan. Aktifkan di Pengaturan → Aplikasi → Lore → Izin.',
        );
      }
      return;
    }

    try {
      await _recorder.start();
      setState(() {
        _isRecording = true;
        _recordStartedAt = DateTime.now();
      });
      _startTicker();
    } catch (e) {
      if (mounted) _showMessage('$e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 5)),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      // Bila masih merekam, hentikan dulu agar rekaman tidak hilang.
      if (_isRecording) {
        final file = await _recorder.stop();
        _stopTicker();
        _isRecording = false;
        if (file != null) _audioFile = file;
      }

      final draft = Memory(
        id: '',
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        date: _date,
        isApproximate: _isApproximate,
        mood: _mood,
        imageSource: ImageSource.fotoAsli,
        audioDurationSec: _audioFile == null ? null : _recordedSeconds,
        place: _placeController.text.trim().isEmpty
            ? null
            : _placeController.text.trim(),
        createdAt: DateTime.now(),
      );

      await ref.read(memoryRepositoryProvider).createMemory(
            draft,
            imageFile: _imageFile,
            audioFile: _audioFile,
          );

      ref.invalidate(allMemoriesProvider);
      ref.invalidate(memoriesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kenangan tersimpan ✓')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Kenangan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Pratinjau / tombol foto.
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: _imageFile != null
                    ? FutureBuilder<Uint8List>(
                        future: _imageFile!.readAsBytes(),
                        builder: (context, snap) => snap.hasData
                            ? Image.memory(snap.data!, fit: BoxFit.cover)
                            : const Center(
                                child: CircularProgressIndicator(),
                              ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined,
                              size: 36, color: theme.colorScheme.primary),
                          const SizedBox(height: 8),
                          const Text('Tambah foto'),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Judul kenangan'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contentController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Ceritakan kenanganmu...',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Cerita wajib diisi' : null,
            ),
            const SizedBox(height: 12),

            // Tanggal + perkiraan.
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(fullDateLabel(_date)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Perkiraan'),
                  Switch(
                    value: _isApproximate,
                    onChanged: (v) => setState(() => _isApproximate = v),
                  ),
                ],
              ),
              onTap: _pickDate,
            ),
            const SizedBox(height: 8),

            // Mood.
            Text('Mood', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final mood in MemoryMood.values)
                  MoodChip(
                    mood: mood,
                    selected: _mood == mood,
                    onSelected: (_) => setState(() => _mood = mood),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Rekaman suara.
            Row(
              children: [
                Flexible(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                    onPressed: _toggleRecording,
                    icon: Icon(_isRecording ? Icons.stop : Icons.mic),
                    label: Text(
                      _isRecording
                          ? 'Berhenti ($_recordSeconds dtk)'
                          : _audioFile != null
                              ? 'Rekam ulang (${_recordedSeconds}dtk)'
                              : 'Rekam suara',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (_audioFile != null) ...[
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    onPressed: () => setState(() => _audioFile = null),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _placeController,
              decoration: const InputDecoration(
                labelText: 'Tempat (opsional)',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 24),

            PrimaryButton(
              label: 'Simpan Kenangan',
              isLoading: _isSaving,
              onPressed: _save,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
