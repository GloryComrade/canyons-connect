import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/utils/date_format.dart';
import '../../data/providers.dart';
import '../../design_system/ds.dart';
import '../../models/models.dart';

/// One setlist: running order, runtime, and tap-to-check songs as they're played.
class SetlistDetailScreen extends ConsumerWidget {
  const SetlistDetailScreen({super.key, required this.setlistId});
  final String setlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(setlistsProvider);
    Setlist? setlist;
    for (final s in async.value ?? const <Setlist>[]) {
      if (s.id == setlistId) setlist = s;
    }

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(setlist?.title ?? 'Setlist'),
        actions: [
          if (setlist != null) ...[
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push(Routes.setlistEdit(setlistId)),
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                final repo = ref.read(repositoryProvider);
                if (v == 'reset') {
                  await repo.saveSetlist(setlist!.copyWith(
                    songs: [for (final s in setlist.songs) s.copyWith(played: false)],
                  ));
                } else if (v == 'duplicate') {
                  final id = await repo.saveSetlist(Setlist(
                    id: '',
                    title: '${setlist!.title} (copy)',
                    performedAt: DateTime.now().add(const Duration(days: 7)),
                    ensemble: setlist.ensemble,
                    venue: setlist.venue,
                    notes: setlist.notes,
                    songs: [for (final s in setlist.songs) s.copyWith(played: false)],
                  ));
                  if (context.mounted) context.pushReplacement(Routes.setlistEdit(id));
                } else if (v == 'delete') {
                  final ok = await _confirmDelete(context, setlist!.title);
                  if (ok == true) {
                    await repo.deleteSetlist(setlistId);
                    if (context.mounted) context.pop();
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'reset', child: Text('Clear checkmarks')),
                PopupMenuItem(value: 'duplicate', child: Text('Duplicate for a new show')),
                PopupMenuItem(value: 'delete', child: Text('Delete setlist')),
              ],
            ),
          ],
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Layout.readableWidth),
            child: async.isLoading && setlist == null
                ? const LoadingStateView()
                : setlist == null
                    ? const EmptyState(icon: Icons.queue_music, title: 'Setlist not found')
                    : _Body(setlist: setlist),
          ),
        ),
      ),
    );
  }

  static Future<bool?> _confirmDelete(BuildContext context, String title) => showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete setlist?'),
          content: Text('"$title" and its songs will be removed.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
          ],
        ),
      );
}

class _Body extends ConsumerWidget {
  const _Body({required this.setlist});
  final Setlist setlist;

  Future<void> _toggle(WidgetRef ref, int index) {
    final songs = [...setlist.songs];
    songs[index] = songs[index].copyWith(played: !songs[index].played);
    return ref.read(repositoryProvider).saveSetlist(setlist.copyWith(songs: songs));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = setlist;
    final remaining = s.songs.where((x) => !x.played).fold<int>(0, (t, x) => t + (x.durationSeconds ?? 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, Space.xxl),
      children: [
        if (s.ensemble != null && s.ensemble!.isNotEmpty)
          Text(s.ensemble!, style: AppType.subtitle.copyWith(color: c.accent)),
        Text(
          '${Dates.fullDate(s.performedAt)} · ${Dates.time(s.performedAt)}'
          '${s.venue != null && s.venue!.isNotEmpty ? ' · ${s.venue}' : ''}',
          style: AppType.body.copyWith(color: c.textSecondary),
        ),
        Space.vMd,
        Row(
          children: [
            _Pill(icon: Icons.music_note_outlined, label: '${s.songs.length} songs'),
            Space.hSm,
            if (s.totalSeconds > 0) _Pill(icon: Icons.timer_outlined, label: formatRuntime(s.totalSeconds)),
          ],
        ),
        if (s.songs.isNotEmpty) ...[
          Space.vMd,
          AppProgressBar(value: s.playedCount / s.songs.length),
          Space.vXs,
          Text(
            s.playedCount == s.songs.length
                ? 'All ${s.songs.length} played'
                : '${s.playedCount} of ${s.songs.length} played'
                    '${remaining > 0 ? ' · ${formatRuntime(remaining)} left' : ''}',
            style: AppType.body.copyWith(color: c.textTertiary),
          ),
        ],
        if (s.notes != null && s.notes!.isNotEmpty) ...[
          Space.vMd,
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.sticky_note_2_outlined, size: 18, color: c.textTertiary),
                Space.hSm,
                Expanded(child: Text(s.notes!, style: AppType.body.copyWith(color: c.textSecondary))),
              ],
            ),
          ),
        ],
        Space.vLg,
        Text('Running order', style: AppType.title.copyWith(color: c.textPrimary)),
        Text('Tap a song to check it off as you play.', style: AppType.body.copyWith(color: c.textTertiary)),
        Space.vSm,
        if (s.songs.isEmpty)
          EmptyState(
            compact: true,
            icon: Icons.music_off_outlined,
            title: 'No songs yet',
            actionLabel: 'Add songs',
            onAction: () => context.push(Routes.setlistEdit(s.id)),
          )
        else
          for (var i = 0; i < s.songs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: AppCard(
                selected: s.songs[i].played,
                onTap: () => _toggle(ref, i),
                padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
                semanticLabel: '${s.songs[i].title}, ${s.songs[i].played ? 'played' : 'not played'}',
                child: _SongRow(index: i, song: s.songs[i]),
              ),
            ),
      ],
    );
  }
}

class _SongRow extends StatelessWidget {
  const _SongRow({required this.index, required this.song});
  final int index;
  final SetlistSong song;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sub = [
      if (song.artist != null && song.artist!.isNotEmpty) song.artist!,
      if (song.musicalKey != null && song.musicalKey!.isNotEmpty) 'Key of ${song.musicalKey}',
    ].join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: song.played
              ? Icon(Icons.check_circle, color: c.success, size: 20)
              : Text('${index + 1}', style: AppType.subtitle.copyWith(color: c.textTertiary)),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                song.title,
                style: AppType.subtitle.copyWith(
                  color: song.played ? c.textTertiary : c.textPrimary,
                  decoration: song.played ? TextDecoration.lineThrough : null,
                ),
              ),
              if (sub.isNotEmpty) Text(sub, style: AppType.body.copyWith(color: c.textTertiary)),
              if (song.notes != null && song.notes!.isNotEmpty)
                Text(song.notes!, style: AppType.body.copyWith(color: c.textSecondary, fontStyle: FontStyle.italic)),
            ],
          ),
        ),
        if (song.durationSeconds != null)
          Text(formatSongLength(song.durationSeconds)!, style: AppType.body.copyWith(color: c.textTertiary)),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
      decoration: BoxDecoration(
        color: c.surfaceVariant,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: c.textSecondary),
        Space.hXs,
        Text(label, style: AppType.body.copyWith(color: c.textSecondary)),
      ]),
    );
  }
}
