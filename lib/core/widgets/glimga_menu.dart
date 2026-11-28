import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import 'glimga_pressable.dart';
import 'glimga_widgets.dart';

/// iOS-settings-style group: a white rounded card with hairlines between
/// its rows.
class GlimgaMenuGroup extends StatelessWidget {
  const GlimgaMenuGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: GlimgaColors.surface,
        borderRadius: BorderRadius.circular(GlimgaRadius.md),
        border: Border.all(color: GlimgaColors.border, width: GlimgaSize.cardBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(GlimgaRadius.md),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.only(left: GlimgaSpace.lg + 40 + GlimgaSpace.md),
                  child: Divider(height: 1, thickness: 1, color: GlimgaColors.border),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// One big row (>= 56 dp): icon, label, optional value, chevron.
class GlimgaMenuRow extends StatelessWidget {
  const GlimgaMenuRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final v = value;
    return GlimgaPressable(
      onTap: onTap,
      scale: false,
      semanticLabel: v == null ? label : '$label, $v',
      child: ExcludeSemantics(
        child: _RowLayout(
          icon: icon,
          label: label,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (v != null) ...[
                Text(v, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
                const SizedBox(width: GlimgaSpace.xs),
              ],
              const Icon(GlimgaIcons.chevron, size: 22, color: GlimgaColors.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row with a switch instead of a chevron; the whole row toggles.
class GlimgaMenuSwitchRow extends StatelessWidget {
  const GlimgaMenuSwitchRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: GlimgaPressable(
        onTap: () => onChanged(!value),
        scale: false,
        child: _RowLayout(
          icon: icon,
          label: label,
          subtitle: subtitle,
          trailing: CupertinoSwitch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: GlimgaColors.ink,
            inactiveTrackColor: GlimgaColors.borderStrong,
          ),
        ),
      ),
    );
  }
}

class _RowLayout extends StatelessWidget {
  const _RowLayout({required this.icon, required this.label, required this.trailing, this.subtitle});

  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.lg, vertical: GlimgaSpace.sm),
        child: Row(
          children: [
            IconTile(icon: icon, size: 40),
            const SizedBox(width: GlimgaSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: GlimgaText.label),
                  if (sub != null) Text(sub, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: GlimgaSpace.sm),
            trailing,
          ],
        ),
      ),
    );
  }
}
