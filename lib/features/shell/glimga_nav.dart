import 'package:flutter/material.dart';

import '../../core/widgets/glimga_pressable.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';

class GlimgaNavItem {
  const GlimgaNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// Phone bottom bar: icon + label always visible, >= 48 dp targets,
/// labels >= 14 sp that shrink-to-fit instead of clipping at large text.
/// Respects the gesture bar / home indicator via SafeArea.
class GlimgaBottomBar extends StatelessWidget {
  const GlimgaBottomBar({super.key, required this.items, required this.selected, required this.onSelect});

  final List<GlimgaNavItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: GlimgaColors.surface,
        border: Border(top: BorderSide(color: GlimgaColors.border, width: GlimgaSize.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.sm),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: items[i],
                    selected: i == selected,
                    onTap: () => onSelect(i),
                    vertical: true,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tablet navigation rail on the left.
class GlimgaNavRail extends StatelessWidget {
  const GlimgaNavRail({super.key, required this.items, required this.selected, required this.onSelect});

  final List<GlimgaNavItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  static const double width = 112;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: GlimgaColors.surface,
        border: Border(right: BorderSide(color: GlimgaColors.border, width: GlimgaSize.cardBorder)),
      ),
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: GlimgaSpace.lg, horizontal: GlimgaSpace.sm),
            child: Column(
              children: [
                const IconTile(icon: GlimgaIcons.sparkle, size: 44, background: GlimgaColors.glimmer),
                const SizedBox(height: GlimgaSpace.xl),
                for (var i = 0; i < items.length; i++) ...[
                  _NavButton(item: items[i], selected: i == selected, onTap: () => onSelect(i), vertical: true),
                  const SizedBox(height: GlimgaSpace.sm),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.onTap, required this.vertical});

  final GlimgaNavItem item;
  final bool selected;
  final VoidCallback onTap;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final color = selected ? GlimgaColors.ink : GlimgaColors.inkSoft;
    return GlimgaPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: item.label,
      scale: false,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: GlimgaSpace.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: GlimgaMotion.standard,
                width: 56,
                height: 32,
                decoration: BoxDecoration(
                  color: selected ? GlimgaColors.glimmer : Colors.transparent,
                  borderRadius: BorderRadius.circular(GlimgaRadius.pill),
                ),
                child: Icon(item.icon, size: 24, color: color, fill: selected ? 1 : 0),
              ),
              const SizedBox(height: GlimgaSpace.xs),
              // Shrink-to-fit keeps long German labels on one line at 1.3x.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: GlimgaText.meta.copyWith(
                    fontSize: 14,
                    color: color,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
