import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/links.dart';
import '../../core/widgets/content_gate.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';
import 'surprise_state.dart';

/// Google Maps search for "[name], München" (opens the app if installed).
Uri googleMapsSearch(String name) => Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeQueryComponent('$name, München')}',
    );

/// The reward behind the smile: one little-known Munich fact or spot.
class SecretOfDayCard extends ConsumerWidget {
  const SecretOfDayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final secret = ref.watch(secretOfTheDayProvider);
    final language = ref.watch(settingsProvider.select((x) => x.language));

    return ContentGate(
      loading: const Skeleton(key: Key('secret-loading'), child: SkeletonLines(lines: 5, lineHeight: 24)),
      child: secret == null
          ? MessageView(icon: GlimgaIcons.sparkle, title: s.secretNone, body: s.secretNoneBody)
          : GlimgaCard(
              key: Key('secret-${secret.id}'),
              padding: const EdgeInsets.all(GlimgaSpace.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.secretTitle, style: GlimgaText.meta.copyWith(color: GlimgaColors.teal)),
                  const SizedBox(height: GlimgaSpace.sm),
                  Semantics(
                    header: true,
                    child: Text(
                      secret.title.resolve(language),
                      key: const Key('secret-title'),
                      style: GlimgaText.headline,
                    ),
                  ),
                  const SizedBox(height: GlimgaSpace.lg),
                  Text(secret.story.resolve(language), style: GlimgaText.bodyLarge),
                  const SizedBox(height: GlimgaSpace.lg),
                  MetaRow(icon: GlimgaIcons.location, text: secret.place.resolve(language), color: GlimgaColors.ink),
                  const SizedBox(height: GlimgaSpace.xl),
                  GlimgaButton(
                    key: const Key('secret-map'),
                    label: s.showOnMap,
                    icon: GlimgaIcons.map,
                    onPressed: () async {
                      final ok = await openFirstAvailable([googleMapsSearch(secret.mapsName)]);
                      if (!ok && context.mounted) showGlimgaToast(context, s.mapFailed, icon: GlimgaIcons.info);
                    },
                  ),
                  const SizedBox(height: GlimgaSpace.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GlimgaButton(
                      label: '${s.secretSource}: ${Uri.tryParse(secret.sourceUrl)?.host ?? ''}',
                      icon: GlimgaIcons.openLink,
                      kind: GlimgaButtonKind.link,
                      expand: false,
                      onPressed: () => unawaited(
                        openExternalUrl(secret.sourceUrl).then((ok) {
                          if (!ok && context.mounted) showGlimgaToast(context, s.linkFailed, icon: GlimgaIcons.info);
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
