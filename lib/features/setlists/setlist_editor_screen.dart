import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/utils/date_format.dart';
import '../../data/providers.dart';
import '../../design_system/ds.dart';
import '../../models/models.dart';
import '../../core/config/edition.dart';

/// Create or edit a setlist: details plus a drag-to-reorder song list.
class SetlistEditorScreen extends ConsumerStatefulWidget {
  const SetlistEditorScreen({super.key, this.setlistId});

  /// Null when creating a new setlist.
  final String? setlistId;

  @override
  ConsumerState<SetlistEditorScreen> createState() => _SetlistEditorScreenState();
}

class _SetlistEditorScreenState extends ConsumerState<SetlistEditorScreen> {
  final _title = TextEditingController();
  final _ensemble = TextEditingController();
  final _venue = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _when;
  List<SetlistSong> _songs = [];
  bool _loaded = false;
  bool _saving = false;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _when = DateTime(now.year, now.month, now.day, 19).add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _title.dispose();
    _ensemble.dispose();
    _venue.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _loadFrom(Setlist s) {
    _title.text = s.title;
    _ensemble.text = s.ensemble ?? '';
    _venue.text = s.venue ?? '';
    _notes.text = s.notes ?? '';
    _when = s.performedAt;
    _songs = [...s.songs];
  }

  String _newSongId() => 'song_${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_when));
    setState(() {
      _when = DateTime(d.year, d.month, d.day, t?.hour ?? _when.hour, t?.minute ?? _when.minute);
    });
  }

  Future<void> _editSong([int? index]) async {
    final existing = index == null ? null : _songs[index];
    final result = await showModalBottomSheet<SetlistSong>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.md)),
      ),
      builder: (_) => _SongSheet(song: existing, newId: _newSongId),
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        _songs.add(result);
      } else {
        _songs[index] = result;
      }
    });
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Give the setlist a name first.')),
      );
      return;
    }
    setState(() => _saving = true);
    String? clean(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    try {
      final id = await ref.read(repositoryProvider).saveSetlist(Setlist(
            id: widget.setlistId ?? '',
            title: title,
            performedAt: _when,
            ensemble: clean(_ensemble),
            venue: clean(_venue),
            notes: clean(_notes),
            songs: _songs,
          ));
      if (!mounted) return;
      if (widget.setlistId == null) {
        context.pushReplacement(Routes.setlist(id));
      } else {
        context.pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = ref.watch(setlistsProvider).value;

    if (!_loaded && widget.setlistId != null && all != null) {
      for (final s in all) {
        if (s.id == widget.setlistId) _loadFrom(s);
      }
      _loaded = true;
    }

    final ensembles = <String>{
      for (final s in all ?? const <Setlist>[])
        if (s.ensemble != null && s.ensemble!.isNotEmpty) s.ensemble!,
    }.toList();
    final total = _songs.fold<int>(0, (t, s) => t + (s.durationSeconds ?? 0));

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(widget.setlistId == null ? 'New setlist' : 'Edit setlist'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Space.sm),
            child: AppButton(
              label: 'Save',
              size: AppButtonSize.small,
              loading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Layout.readableWidth),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(Space.md),
                  sliver: SliverList.list(children: [
                    TextField(
                      controller: _title,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Performance', hintText: 'Winter Concert'),
                    ),
                    Space.vMd,
                    TextField(
                      controller: _ensemble,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Group', hintText: 'Jazz Band, Chamber Choir, …'),
                    ),
                    if (ensembles.isNotEmpty) ...[
                      Space.vSm,
                      Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
                        for (final e in ensembles)
                          AppChip(
                            label: e,
                            selected: _ensemble.text == e,
                            onTap: () => setState(() => _ensemble.text = e),
                          ),
                      ]),
                    ],
                    Space.vMd,
                    TextField(
                      controller: _venue,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Venue (optional)', hintText: Edition.auditorium),
                    ),
                    Space.vMd,
                    AppCard(
                      onTap: _pickDate,
                      child: Row(children: [
                        Icon(Icons.event_outlined, color: c.textSecondary),
                        Space.hMd,
                        Expanded(
                          child: Text('${Dates.fullDate(_when)} · ${Dates.time(_when)}',
                              style: AppType.bodyLarge.copyWith(color: c.textPrimary)),
                        ),
                        Text('Change', style: AppType.body.copyWith(color: c.accent)),
                      ]),
                    ),
                    Space.vMd,
                    TextField(
                      controller: _notes,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Notes (optional)', hintText: 'Call time, dress code, …'),
                    ),
                    Space.vLg,
                    Row(children: [
                      Expanded(child: Text('Songs', style: AppType.title.copyWith(color: c.textPrimary))),
                      if (_songs.isNotEmpty)
                        Text(
                          '${_songs.length} · ${formatRuntime(total)}',
                          style: AppType.body.copyWith(color: c.textTertiary),
                        ),
                    ]),
                    if (_songs.length > 1)
                      Text('Drag the handle to reorder.', style: AppType.body.copyWith(color: c.textTertiary)),
                    Space.vSm,
                  ]),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.md),
                  sliver: SliverReorderableList(
                    itemCount: _songs.length,
                    onReorderItem: (from, to) => setState(() {
                      _songs.insert(to, _songs.removeAt(from));
                    }),
                    itemBuilder: (context, i) {
                      final s = _songs[i];
                      final sub = [
                        if (s.artist != null && s.artist!.isNotEmpty) s.artist!,
                        if (s.musicalKey != null && s.musicalKey!.isNotEmpty) s.musicalKey!,
                        if (s.durationSeconds != null) formatSongLength(s.durationSeconds)!,
                      ].join(' · ');
                      return Padding(
                        key: ValueKey(s.id),
                        padding: const EdgeInsets.only(bottom: Space.sm),
                        child: AppCard(
                          onTap: () => _editSong(i),
                          padding: const EdgeInsets.only(left: Space.md),
                          child: Row(children: [
                            SizedBox(
                              width: 24,
                              child: Text('${i + 1}', style: AppType.subtitle.copyWith(color: c.textTertiary)),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: Space.sm),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.title, style: AppType.subtitle.copyWith(color: c.textPrimary)),
                                    if (sub.isNotEmpty)
                                      Text(sub, style: AppType.body.copyWith(color: c.textTertiary)),
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove',
                              icon: Icon(Icons.close, color: c.textTertiary),
                              onPressed: () => setState(() => _songs.removeAt(i)),
                            ),
                            ReorderableDragStartListener(
                              index: i,
                              child: Padding(
                                padding: const EdgeInsets.all(Space.sm),
                                child: Icon(Icons.drag_handle, color: c.textTertiary),
                              ),
                            ),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.xxl),
                  sliver: SliverToBoxAdapter(
                    child: AppButton.secondary(
                      label: 'Add song',
                      icon: Icons.add,
                      fullWidth: true,
                      onPressed: () => _editSong(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet form for one song.
class _SongSheet extends StatefulWidget {
  const _SongSheet({required this.song, required this.newId});
  final SetlistSong? song;
  final String Function() newId;

  @override
  State<_SongSheet> createState() => _SongSheetState();
}

class _SongSheetState extends State<_SongSheet> {
  late final _title = TextEditingController(text: widget.song?.title);
  late final _artist = TextEditingController(text: widget.song?.artist);
  late final _length = TextEditingController(text: formatSongLength(widget.song?.durationSeconds));
  late final _key = TextEditingController(text: widget.song?.musicalKey);
  late final _notes = TextEditingController(text: widget.song?.notes);
  String? _lengthError;

  @override
  void dispose() {
    for (final c in [_title, _artist, _length, _key, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _done() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final len = parseSongLength(_length.text);
    if (_length.text.trim().isNotEmpty && len == null) {
      setState(() => _lengthError = 'Use minutes:seconds, like 3:45');
      return;
    }
    String? clean(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    Navigator.pop(
      context,
      SetlistSong(
        id: widget.song?.id ?? widget.newId(),
        title: title,
        artist: clean(_artist),
        durationSeconds: len,
        musicalKey: clean(_key),
        notes: clean(_notes),
        played: widget.song?.played ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.song == null ? 'Add song' : 'Edit song',
                  style: AppType.title.copyWith(color: c.textPrimary)),
              Space.vMd,
              TextField(
                controller: _title,
                autofocus: widget.song == null,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Song title'),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _done(),
              ),
              Space.vMd,
              TextField(
                controller: _artist,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Composer / artist (optional)'),
              ),
              Space.vMd,
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _length,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: 'Length (optional)',
                      hintText: '3:45',
                      errorText: _lengthError,
                    ),
                    onChanged: (_) {
                      if (_lengthError != null) setState(() => _lengthError = null);
                    },
                  ),
                ),
                Space.hMd,
                Expanded(
                  child: TextField(
                    controller: _key,
                    decoration: const InputDecoration(labelText: 'Key (optional)', hintText: 'Bb'),
                  ),
                ),
              ]),
              Space.vMd,
              TextField(
                controller: _notes,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Notes (optional)', hintText: 'Solo, cue, tempo…'),
              ),
              Space.vLg,
              AppButton(
                label: widget.song == null ? 'Add to setlist' : 'Save song',
                fullWidth: true,
                onPressed: _title.text.trim().isEmpty ? null : _done,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
