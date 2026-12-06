import 'package:material_ui/material_ui.dart';

import '../../core/utils/date_format.dart';
import '../../design_system/ds.dart';
import '../../models/models.dart';
import 'photo_image.dart';

/// Full-screen, swipeable, pinch-to-zoom viewer for a drop's photos.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.photos, required this.initialIndex});
  final List<Photo> photos;
  final int initialIndex;

  static Future<void> open(BuildContext context, List<Photo> photos, int index) {
    return Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: true,
        pageBuilder: (_, _, _) => PhotoViewer(photos: photos, initialIndex: index),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final PageController _controller = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = (_index + delta).clamp(0, widget.photos.length - 1);
    _controller.animateToPage(next, duration: Motion.normal, curve: Motion.curve);
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photos[_index];
    final meta = [
      if (photo.uploaderName != null) photo.uploaderName!,
      Dates.timeAgo(photo.createdAt),
    ].join(' · ');

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} of ${widget.photos.length}',
            style: AppType.subtitle.copyWith(color: Colors.white)),
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.photos.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(child: PhotoImage(photo: widget.photos[i], fit: BoxFit.contain)),
            ),
          ),
          // Arrow buttons help on desktop/web where swiping isn't natural.
          if (_index > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Previous',
                color: Colors.white,
                icon: const Icon(Icons.chevron_left, size: 36),
                onPressed: () => _go(-1),
              ),
            ),
          if (_index < widget.photos.length - 1)
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Next',
                color: Colors.white,
                icon: const Icon(Icons.chevron_right, size: 36),
                onPressed: () => _go(1),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(Space.md, Space.lg, Space.md, Space.lg),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87],
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (photo.caption != null) ...[
                      Text(photo.caption!, style: AppType.bodyLarge.copyWith(color: Colors.white)),
                      Space.vXs,
                    ],
                    Text(meta, style: AppType.body.copyWith(color: Colors.white70)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
