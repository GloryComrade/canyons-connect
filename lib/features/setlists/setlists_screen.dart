import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/utils/date_format.dart';
import '../../data/providers.dart';
import '../../design_system/ds.dart';
import '../../models/models.dart';

/// Setlist tracker: upcoming and past performances for band, choir, and clubs.
class SetlistsScreen extends ConsumerStatefulWidget {
  const SetlistsScreen({super.key});

  @override
  ConsumerState<SetlistsScreen> createState() => _SetlistsScreenState();
}

class _SetlistsScreenState extends ConsumerState<SetlistsScreen> {
  int _tab = 0; // 0 = upcoming, 1 = past

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final async = ref.watch(setlistsProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Setlists')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.setlistNew),
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        icon: const Icon(Icons.playlist_add),
        label: const Text('New setlist'),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Layout.readableWidth),
            child: async.when(
              loading: () => const Padding(padding: EdgeInsets.all(Space.md), child: SkeletonList(rows: 4)),
              error: (e, _) => ErrorStateView(onRetry: () => ref.invalidate(setlistsProvider)),
              data: (all) {
                if (all.isEmpty) {
                  return EmptyState(
                    icon: Icons.queue_music,
                    title: 'No setlists yet',
                    message: 'Plan the songs for your next concert, show, or gig and check them off as you play.',
                    actionLabel: 'New setlist',
                    onAction: () => context.push(Routes.setlistNew),
                  );
                }
                final upcoming = all.where((s) => s.isUpcoming()).toList()
                  ..sort((a, b) => a.performedAt.compareTo(b.performedAt));
                final past = all.where((s) => !s.isUpcoming()).toList()
                  ..sort((a, b) => b.performedAt.compareTo(a.performedAt));
                final shown = _tab == 0 ? upcoming : past;
                final top = mostPlayedSongs(all, limit: 3);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, 96),
                  children: [
                    _StatsRow(
                      performances: past.length,
                      upcoming: upcoming.length,
                      songs: {for (final s in all) for (final x in s.songs) x.title.trim().toLowerCase()}.length,
                    ),
                    Space.vMd,
                    AppSegmented(
                      labels: ['Upcoming (${upcoming.length})', 'Past (${past.length})'],
                      selected: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    Space.vMd,
                    if (shown.isEmpty)
                      EmptyState(
                        compact: true,
                        icon: Icons.event_note_outlined,
                        title: _tab == 0 ? 'Nothing scheduled' : 'No past performances',
                        message: _tab == 0 ? 'Add a setlist for your next performance.' : null,
                      )
                    else
                      for (final s in shown)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.sm),
                          child: SetlistCard(setlist: s, onTap: () => context.push(Routes.setlist(s.id))),
                        ),
                    if (top.isNotEmpty && top.first.count > 1) ...[
                      Space.vLg,
                      Text('Most played', style: AppType.title.copyWith(color: c.textPrimary)),
                      Space.vSm,
                      AppCard(
                        child: Column(
                          children: [
                            for (var i = 0; i < top.length; i++)
                              Padding(
                                padding: EdgeInsets.only(bottom: i == top.length - 1 ? 0 : Space.sm),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      child: Text('${i + 1}', style: AppType.subtitle.copyWith(color: c.textTertiary)),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(top[i].title, style: AppType.subtitle.copyWith(color: c.textPrimary)),
                                          if (top[i].artist != null)
                                            Text(top[i].artist!, style: AppType.body.copyWith(color: c.textTertiary)),
                                        ],
                                      ),
                                    ),
                                    Text('${top[i].count} sets', style: AppType.body.copyWith(color: c.textSecondary)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.performances, required this.upcoming, required this.songs});
  final int performances;
  final int upcoming;
  final int songs;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _Stat(value: '$upcoming', label: 'Upcoming')),
        Space.hSm,
        Expanded(child: _Stat(value: '$performances', label: 'Performed')),
        Space.hSm,
        Expanded(child: _Stat(value: '$songs', label: 'Songs')),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppType.heading.copyWith(color: c.textPrimary)),
          Text(label, style: AppType.body.copyWith(color: c.textTertiary)),
        ],
      ),
    );
  }
}

/// Summary card for one setlist. Also used by search results.
class SetlistCard extends StatelessWidget {
  const SetlistCard({super.key, required this.setlist, required this.onTap});
  final Setlist setlist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = setlist;
    final meta = [
      if (s.ensemble != null && s.ensemble!.isNotEmpty) s.ensemble!,
      if (s.venue != null && s.venue!.isNotEmpty) s.venue!,
    ].join(' · ');
    final runtime = formatRuntime(s.totalSeconds);
    final upcoming = s.isUpcoming();

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            decoration: BoxDecoration(
              color: upcoming ? c.accentSubtle : c.surfaceVariant,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: Column(
              children: [
                Text(Dates.weekday(s.performedAt).toUpperCase(),
                    style: AppType.label.copyWith(color: upcoming ? c.accent : c.textTertiary)),
                Text(Dates.dayNumber(s.performedAt),
                    style: AppType.heading.copyWith(color: upcoming ? c.accent : c.textSecondary)),
              ],
            ),
          ),
          Space.hMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.subtitle.copyWith(color: c.textPrimary)),
                if (meta.isNotEmpty)
                  Text(meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.body.copyWith(color: c.textSecondary)),
                Text(
                  [
                    Dates.monthDay(s.performedAt),
                    '${s.songs.length} ${s.songs.length == 1 ? 'song' : 'songs'}',
                    if (s.totalSeconds > 0) runtime,
                  ].join(' · '),
                  style: AppType.body.copyWith(color: c.textTertiary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: c.textTertiary),
        ],
      ),
    );
  }
}
