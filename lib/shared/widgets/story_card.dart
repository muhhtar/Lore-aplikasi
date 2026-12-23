import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../models/social.dart';
import 'user_avatar.dart';

/// Kartu satu cerita teman: penulis, isi, foto opsional, suka, dan komentar.
class StoryCard extends StatefulWidget {
  const StoryCard({
    super.key,
    required this.story,
    required this.isMine,
    required this.onToggleLike,
    required this.onAddComment,
    required this.onDelete,
  });

  final SharedStory story;
  final bool isMine;
  final VoidCallback onToggleLike;
  final ValueChanged<String> onAddComment;
  final VoidCallback onDelete;

  @override
  State<StoryCard> createState() => _StoryCardState();
}

class _StoryCardState extends State<StoryCard> {
  final _commentController = TextEditingController();
  bool _showComments = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final story = widget.story;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Kepala: penulis + waktu ────────────────────
            Row(
              children: [
                UserAvatar(
                  label: story.author.label,
                  avatarUrl: story.author.avatarUrl,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        story.author.label,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _relativeTime(story.createdAt),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (widget.isMine)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Hapus cerita',
                    onPressed: widget.onDelete,
                  ),
              ],
            ),

            if (story.body.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(story.body, style: theme.textTheme.bodyMedium),
            ],

            if (story.imageUrl != null && story.imageUrl!.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CachedNetworkImage(
                  imageUrl: resolveFileUrl(story.imageUrl),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  placeholder: (_, _) => const AspectRatio(
                    aspectRatio: 1.4,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (_, _, _) => const AspectRatio(
                    aspectRatio: 1.4,
                    child: Icon(Icons.broken_image_outlined, size: 40),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 8),

            // ── Aksi: suka & komentar ──────────────────────
            Row(
              children: [
                TextButton.icon(
                  onPressed: widget.onToggleLike,
                  icon: Icon(
                    story.likedByMe ? Icons.favorite : Icons.favorite_border,
                    size: 20,
                    color: story.likedByMe ? theme.colorScheme.error : null,
                  ),
                  label: Text('${story.likeCount}'),
                ),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _showComments = !_showComments),
                  icon: const Icon(Icons.mode_comment_outlined, size: 20),
                  label: Text('${story.comments.length}'),
                ),
              ],
            ),

            if (_showComments) ...[
              const Divider(height: 8),
              for (final c in story.comments)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UserAvatar(
                        label: c.author.label,
                        avatarUrl: c.author.avatarUrl,
                        radius: 14,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: theme.textTheme.bodySmall,
                            children: [
                              TextSpan(
                                text: '${c.author.label} ',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              TextSpan(text: c.body),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        hintText: 'Tulis komentar...',
                        isDense: true,
                      ),
                      onSubmitted: _submitComment,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: () => _submitComment(_commentController.text),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _submitComment(String value) {
    final text = value.trim();
    if (text.isEmpty) return;
    widget.onAddComment(text);
    _commentController.clear();
  }

  /// Waktu relatif sederhana ("baru saja", "5 mnt", "2 jam", "3 hr").
  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hr lalu';
    return '${time.day}/${time.month}/${time.year}';
  }
}
