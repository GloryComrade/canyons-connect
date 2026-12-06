import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../design_system/ds.dart';
import '../../models/models.dart';

/// Renders a [Photo] from in-memory bytes (fresh demo uploads) or its URL.
class PhotoImage extends StatelessWidget {
  const PhotoImage({super.key, required this.photo, this.fit = BoxFit.cover});
  final Photo photo;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bytes = photo.localBytes;
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(bytes, fit: fit, gaplessPlayback: true);
    }
    return CachedNetworkImage(
      imageUrl: photo.displayUrl,
      fit: fit,
      placeholder: (_, _) => Container(color: c.surfaceVariant),
      errorWidget: (_, _, _) => Container(
        color: c.surfaceVariant,
        child: Icon(Icons.broken_image_outlined, color: c.textTertiary),
      ),
    );
  }
}
