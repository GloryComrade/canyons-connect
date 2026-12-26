import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../design_system/ds.dart';
import '../../../core/config/edition.dart';

/// Home module: entry point to the on-device SI study helper.
class SiHelperCard extends StatelessWidget {
  const SiHelperCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      onTap: () => context.push(Routes.siHelper),
      semanticLabel: 'Open the ${Edition.ai} study helper',
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.accentSubtle, borderRadius: Radii.card),
            child: Icon(Icons.auto_awesome_outlined, color: c.accent),
          ),
          Space.hMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ask the study helper',
                    style: AppType.subtitle.copyWith(color: c.textPrimary)),
                Space.vXs,
                Text(
                  '${Edition.ai} plans your night from your due dates and grades.',
                  style: AppType.body.copyWith(color: c.textSecondary),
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
