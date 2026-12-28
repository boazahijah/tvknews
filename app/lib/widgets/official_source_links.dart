import 'package:flutter/material.dart';

import '../config/official_sources.dart';
import '../theme/app_theme.dart';

/// Wrap of tappable official-source chips (`label · domain` with an
/// open-in-new icon). Used on the article screen and in the About sheet so the
/// official government sources are always one tap away.
class OfficialSourceLinks extends StatelessWidget {
  const OfficialSourceLinks({
    super.key,
    required this.onOpen,
    this.sources = OfficialSources.all,
  });

  final void Function(OfficialSource source) onOpen;
  final List<OfficialSource> sources;

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accentOf(context);
    final ink = AppTheme.inkOf(context);
    final borderColor = AppTheme.borderOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final source in sources)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                child: Material(
                  color: AppTheme.accentSoftOf(context),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                    side: BorderSide(color: borderColor),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onOpen(source),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.account_balance_outlined, size: 13, color: accent),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${source.label} · ${source.domain}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.open_in_new_rounded, size: 12, color: accent),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
