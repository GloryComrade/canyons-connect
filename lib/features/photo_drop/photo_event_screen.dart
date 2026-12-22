import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';

import '../../core/utils/date_format.dart';
import '../../data/providers.dart';
import '../../design_system/ds.dart';
import '../../models/models.dart';
import 'photo_image.dart';
import 'photo_viewer.dart';

class PhotoEventScreen extends ConsumerWidget {
  const PhotoEventScreen({super.key, required this.eventId});
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final events = ref.watch(photoEventsProvider).value ?? const <PhotoEvent>[];
    PhotoEvent? event;
    for (final e in events) {
      if (e.id == eventId) event = e;
    }
    final photosAsync = ref.watch(photosProvider(eventId));

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: Text(event?.title ?? 'Photo Drop')),
      floatingActionButton: FloatingActionButton.extended(
        // Photo Drop drops upload in Photo Drop itself (it owns sign-in and
        // storage); the photos then show up here on refresh.
        onPressed: AppConfig.usePhotoDrop
            ? () => launchUrl(ref.read(photoDropClientProvider).albumUri(eventId),
                mode: LaunchMode.externalApplication)
            : () => _addPhotos(context, ref, eventId),
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        icon: Icon(AppConfig.usePhotoDrop ? Icons.open_in_new : Icons.add_a_photo_outlined),
        label: Text(AppConfig.usePhotoDrop ? 'Add in Photo Drop' : 'Add photos'),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Layout.maxContentWidth),
            child: photosAsync.when(
              loading: () => const LoadingStateView(label: 'Loading photos…'),
              error: (e, _) => ErrorStateView(onRetry: () => ref.invalidate(photosProvider(eventId))),
              data: (photos) {
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(photosProvider(eventId).future),
                  child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.md),
                        child: _Header(event: event, photoCount: photos.length),
                      ),
                    ),
                    if (photos.isEmpty)
                      const SliverToBoxAdapter(
                        child: EmptyState(
                          icon: Icons.photo_outlined,
                          title: 'No photos yet',
                          message: 'Be the first to add one with the button below.',
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, 96),
                        sliver: SliverGrid(
                          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 160,
                            mainAxisSpacing: Space.sm,
                            crossAxisSpacing: Space.sm,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => _PhotoTile(
                              photo: photos[i],
                              onTap: () => PhotoViewer.open(context, photos, i),
                            ),
                            childCount: photos.length,
                          ),
                        ),
                      ),
                  ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Picks photos (camera or library), lets the user add a caption, then uploads.
Future<void> _addPhotos(BuildContext context, WidgetRef ref, String eventId) async {
  final c = context.colors;
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.md)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.photo_camera_outlined, color: c.textSecondary),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: Icon(Icons.photo_library_outlined, color: c.textSecondary),
            title: const Text('Choose from library'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          Space.vSm,
        ],
      ),
    ),
  );
  if (source == null) return;

  final picker = ImagePicker();
  List<XFile> files;
  try {
    if (source == ImageSource.camera) {
      final f = await picker.pickImage(source: source, imageQuality: 85, maxWidth: 2048);
      files = [?f];
    } else {
      files = await picker.pickMultiImage(imageQuality: 85, maxWidth: 2048, limit: 10);
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open photos: $e')));
    }
    return;
  }
  if (files.isEmpty || !context.mounted) return;
  if (files.length > 10) files = files.take(10).toList();

  final picked = <Uint8List>[for (final f in files) await f.readAsBytes()];
  if (!context.mounted) return;

  final uploaded = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.md)),
    ),
    builder: (_) => _UploadSheet(images: picked, eventId: eventId),
  );
  if (uploaded == null || uploaded == 0 || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(uploaded == 1 ? 'Photo added to the drop' : '$uploaded photos added to the drop')),
  );
}

/// Preview + caption + upload progress for freshly picked photos.
class _UploadSheet extends ConsumerStatefulWidget {
  const _UploadSheet({required this.images, required this.eventId});
  final List<Uint8List> images;
  final String eventId;

  @override
  ConsumerState<_UploadSheet> createState() => _UploadSheetState();
}

class _UploadSheetState extends ConsumerState<_UploadSheet> {
  final _caption = TextEditingController();
  int _done = 0;
  bool _uploading = false;
  String? _error;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _upload() async {
    setState(() {
      _uploading = true;
      _error = null;
    });
    final repo = ref.read(repositoryProvider);
    try {
      for (var i = _done; i < widget.images.length; i++) {
        await repo.addPhoto(widget.eventId, widget.images[i], caption: _caption.text);
        if (!mounted) return;
        setState(() => _done = i + 1);
      }
      ref.invalidate(photosProvider(widget.eventId));
      ref.invalidate(photoEventsProvider);
      if (mounted) Navigator.pop(context, _done);
    } catch (e) {
      if (!mounted) return;
      ref.invalidate(photosProvider(widget.eventId));
      setState(() {
        _uploading = false;
        _error = 'Upload failed after $_done of ${widget.images.length}. $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = widget.images.length;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(n == 1 ? 'Add 1 photo' : 'Add $n photos',
                  style: AppType.title.copyWith(color: c.textPrimary)),
              Space.vMd,
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: n,
                  separatorBuilder: (_, _) => Space.hSm,
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.md),
                    child: Stack(children: [
                      Image.memory(widget.images[i], width: 96, height: 96, fit: BoxFit.cover),
                      if (i < _done)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black45,
                            child: const Icon(Icons.check_circle, color: Colors.white),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
              Space.vMd,
              TextField(
                controller: _caption,
                enabled: !_uploading,
                maxLength: 140,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Caption (optional)',
                  hintText: 'Say something about this moment',
                ),
              ),
              if (_uploading) ...[
                AppProgressBar(value: n == 0 ? 0 : _done / n),
                Space.vXs,
                Text('Uploading ${_done + 1 > n ? n : _done + 1} of $n…',
                    style: AppType.body.copyWith(color: c.textTertiary)),
                Space.vSm,
              ],
              if (_error != null) ...[
                Text(_error!, style: AppType.body.copyWith(color: c.danger)),
                Space.vSm,
              ],
              AppButton(
                label: _error != null ? 'Retry upload' : (n == 1 ? 'Upload photo' : 'Upload $n photos'),
                icon: Icons.cloud_upload_outlined,
                loading: _uploading,
                fullWidth: true,
                onPressed: _uploading ? null : _upload,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _Header extends StatelessWidget {
  const _Header({required this.event, required this.photoCount});
  final PhotoEvent? event;
  final int photoCount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (event == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (event!.subtitle != null)
          Text(event!.subtitle!, style: AppType.body.copyWith(color: c.textSecondary)),
        Space.vXs,
        Row(
          children: [
            Text('$photoCount photos', style: AppType.body.copyWith(color: c.textTertiary)),
            Space.hSm,
            Text('·', style: AppType.body.copyWith(color: c.textTertiary)),
            Space.hSm,
            Text('${event!.contributorCount} contributors',
                style: AppType.body.copyWith(color: c.textTertiary)),
            const Spacer(),
            Text(Dates.monthDay(event!.startsAt), style: AppType.body.copyWith(color: c.textTertiary)),
          ],
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo, required this.onTap});
  final Photo photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: photo.caption ?? 'Photo${photo.uploaderName != null ? ' by ${photo.uploaderName}' : ''}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.md),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PhotoImage(photo: photo),
            Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}
