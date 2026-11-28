import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import 'glimga_pressable.dart';

enum GlimgaButtonKind {
  /// Amber fill, navy label. The one main action.
  primary,

  /// White fill, 2 px border, navy label.
  secondary,

  /// Text-only link in the secondary colour.
  link,
}

/// The only button in the app. Text wraps at large text sizes.
class GlimgaButton extends StatelessWidget {
  const GlimgaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = GlimgaButtonKind.primary,
    this.expand = true,
    this.pill,
    this.haptic = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GlimgaButtonKind kind;
  final bool expand;

  /// Defaults to pill for primary and 12 px radius otherwise.
  final bool? pill;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final isPill = pill ?? kind == GlimgaButtonKind.primary;
    final radius = BorderRadius.circular(isPill ? GlimgaRadius.pill : GlimgaRadius.md);
    final fg = kind == GlimgaButtonKind.link ? GlimgaColors.teal : GlimgaColors.ink;
    final leading = icon;

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: kind == GlimgaButtonKind.link && !expand
          ? MainAxisAlignment.start
          : MainAxisAlignment.center,
      children: [
        if (leading != null) ...[
          Icon(leading, size: GlimgaSize.icon, color: fg),
          const SizedBox(width: GlimgaSpace.sm),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GlimgaText.label.copyWith(color: fg),
          ),
        ),
      ],
    );

    final Widget body = switch (kind) {
      GlimgaButtonKind.link => Padding(
          padding: const EdgeInsets.symmetric(vertical: GlimgaSpace.md),
          child: content,
        ),
      _ => DecoratedBox(
          decoration: BoxDecoration(
            color: kind == GlimgaButtonKind.primary ? GlimgaColors.glimmer : GlimgaColors.surface,
            borderRadius: radius,
            border: kind == GlimgaButtonKind.secondary
                ? Border.all(color: GlimgaColors.border, width: GlimgaSize.controlBorder)
                : null,
            boxShadow: kind == GlimgaButtonKind.primary
                ? const [BoxShadow(color: Color(0x33000000), blurRadius: 1, offset: Offset(0, 2))]
                : null,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: GlimgaSize.button),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.xl, vertical: GlimgaSpace.md),
              child: Center(widthFactor: expand ? null : 1, child: content),
            ),
          ),
        ),
    };

    return GlimgaPressable(
      onTap: onPressed,
      haptic: haptic && kind != GlimgaButtonKind.link,
      semanticLabel: label,
      child: ExcludeSemantics(
        child: expand ? SizedBox(width: double.infinity, child: body) : body,
      ),
    );
  }
}

/// 48 dp icon-only button.
class GlimgaIconButton extends StatelessWidget {
  const GlimgaIconButton({super.key, required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: GlimgaPressable(
        onTap: onPressed,
        semanticLabel: label,
        child: SizedBox.square(
          dimension: GlimgaSize.minTap,
          child: Center(child: Icon(icon, size: 28, color: GlimgaColors.ink)),
        ),
      ),
    );
  }
}

/// Flat card: white, 1.5 px warm border, 12 px radius (no shadow).
class GlimgaCard extends StatelessWidget {
  const GlimgaCard({
    super.key,
    required this.child,
    this.color = GlimgaColors.surface,
    this.borderColor = GlimgaColors.border,
    this.padding = const EdgeInsets.all(GlimgaSpace.lg),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(GlimgaRadius.md),
        border: Border.all(color: borderColor, width: GlimgaSize.cardBorder),
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return card;
    return GlimgaPressable(onTap: onTap, semanticLabel: semanticLabel, child: card);
  }
}

/// Selectable pill/chip: 2 px border, 12 px radius; selected = navy fill.
class GlimgaChip extends StatelessWidget {
  const GlimgaChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? GlimgaColors.onInk : GlimgaColors.ink;
    final leading = icon;
    return GlimgaPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: GlimgaMotion.standard,
          constraints: const BoxConstraints(minHeight: GlimgaSize.minTap),
          padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.lg, vertical: GlimgaSpace.sm),
          decoration: BoxDecoration(
            color: selected ? GlimgaColors.ink : GlimgaColors.surface,
            borderRadius: BorderRadius.circular(GlimgaRadius.md),
            border: Border.all(
              color: selected ? GlimgaColors.ink : GlimgaColors.border,
              width: GlimgaSize.controlBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(GlimgaIcons.check, size: 20, color: fg),
                const SizedBox(width: GlimgaSpace.xs),
              ] else if (leading != null) ...[
                Icon(leading, size: 20, color: fg),
                const SizedBox(width: GlimgaSpace.xs + 2),
              ],
              Flexible(child: Text(label, style: GlimgaText.label.copyWith(color: fg))),
            ],
          ),
        ),
      ),
    );
  }
}

/// Square tinted tile holding one icon (replaces emoji everywhere).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.size = GlimgaSize.iconTile,
    this.background = GlimgaColors.tealSoft,
    this.foreground = GlimgaColors.ink,
  });

  final IconData icon;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(GlimgaRadius.md)),
        child: Icon(icon, size: size * 0.5, color: foreground),
      ),
    );
  }
}

/// Big selectable row used in onboarding and settings.
class GlimgaChoiceTile extends StatelessWidget {
  const GlimgaChoiceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    return GlimgaPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: sub == null ? label : '$label. $sub',
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: GlimgaMotion.standard,
          padding: const EdgeInsets.all(GlimgaSpace.md),
          decoration: BoxDecoration(
            color: GlimgaColors.surface,
            borderRadius: BorderRadius.circular(GlimgaRadius.md),
            border: Border.all(
              color: selected ? GlimgaColors.ink : GlimgaColors.border,
              width: selected ? GlimgaSize.controlBorder : GlimgaSize.cardBorder,
            ),
          ),
          child: Row(
            children: [
              IconTile(icon: icon, size: 48, background: selected ? GlimgaColors.glimmer : GlimgaColors.tealSoft),
              const SizedBox(width: GlimgaSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: GlimgaText.label),
                    if (sub != null) ...[
                      const SizedBox(height: 2),
                      Text(sub, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: GlimgaSpace.sm),
              AnimatedContainer(
                duration: GlimgaMotion.standard,
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? GlimgaColors.ink : Colors.transparent,
                  border: Border.all(
                    color: selected ? GlimgaColors.ink : GlimgaColors.borderStrong,
                    width: GlimgaSize.controlBorder,
                  ),
                ),
                child: selected ? const Icon(GlimgaIcons.check, size: 18, color: GlimgaColors.onInk) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Underlined tabs (kit "3 Tab" structure), used as a segmented choice.
class GlimgaTabs<T> extends StatelessWidget {
  const GlimgaTabs({super.key, required this.items, required this.selected, required this.onSelect});

  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (value, label) in items)
          Expanded(
            child: GlimgaPressable(
              onTap: () => onSelect(value),
              selected: value == selected,
              semanticLabel: label,
              scale: false,
              child: ExcludeSemantics(
                child: Column(
                  children: [
                    const SizedBox(height: GlimgaSpace.md),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: GlimgaText.label.copyWith(
                        color: value == selected ? GlimgaColors.ink : GlimgaColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: GlimgaSpace.md),
                    AnimatedContainer(
                      duration: GlimgaMotion.standard,
                      height: 4,
                      color: value == selected ? GlimgaColors.ink : GlimgaColors.border,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Title + subtitle row with an iOS-style switch. The whole row is tappable.
class GlimgaSwitchRow extends StatelessWidget {
  const GlimgaSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    final leading = icon;
    return MergeSemantics(
      child: GlimgaPressable(
        onTap: () => onChanged(!value),
        scale: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: GlimgaSpace.sm),
          child: Row(
            children: [
              if (leading != null) ...[
                IconTile(icon: leading, size: 48),
                const SizedBox(width: GlimgaSpace.lg),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GlimgaText.label),
                    if (sub != null) Text(sub, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
                  ],
                ),
              ),
              const SizedBox(width: GlimgaSpace.md),
              CupertinoSwitch(
                value: value,
                onChanged: onChanged,
                activeTrackColor: GlimgaColors.ink,
                inactiveTrackColor: GlimgaColors.borderStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon + short text (kit "meta data" row).
class MetaRow extends StatelessWidget {
  const MetaRow({super.key, required this.icon, required this.text, this.color = GlimgaColors.inkSoft});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: GlimgaSpace.sm - 2),
        Flexible(child: Text(text, style: GlimgaText.meta.copyWith(color: color))),
      ],
    );
  }
}

/// Small amber-filled tag with navy text, e.g. "Free".
class GlimmerTag extends StatelessWidget {
  const GlimmerTag({super.key, required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final leading = icon;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.sm + 2, vertical: GlimgaSpace.xs),
      decoration: BoxDecoration(color: GlimgaColors.glimmer, borderRadius: BorderRadius.circular(GlimgaRadius.sm)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            Icon(leading, size: 18, color: GlimgaColors.ink),
            const SizedBox(width: GlimgaSpace.xs),
          ],
          Flexible(child: Text(text, style: GlimgaText.meta)),
        ],
      ),
    );
  }
}

/// Dark info box (kit tooltip structure): navy fill, white text.
class InfoTip extends StatelessWidget {
  const InfoTip({super.key, required this.text, this.icon = GlimgaIcons.lightbulb});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(GlimgaSpace.lg),
      decoration: BoxDecoration(color: GlimgaColors.ink, borderRadius: BorderRadius.circular(GlimgaRadius.sm)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Amber on navy: 7.7:1.
          Icon(icon, size: 22, color: GlimgaColors.glimmer),
          const SizedBox(width: GlimgaSpace.md),
          Expanded(child: Text(text, style: GlimgaText.body.copyWith(color: GlimgaColors.onInk, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: GlimgaSpace.md),
      child: Semantics(header: true, child: Text(text, style: style ?? GlimgaText.title)),
    );
  }
}

class Separator extends StatelessWidget {
  const Separator({super.key, this.vertical = GlimgaSpace.xl});

  final double vertical;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(vertical: vertical),
        child: const ColoredBox(color: GlimgaColors.border, child: SizedBox(height: 1.5, width: double.infinity)),
      );
}

/// Carousel / step indicator dots.
class StepDots extends StatelessWidget {
  const StepDots({super.key, required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${step + 1} / $total',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: GlimgaMotion.standard,
              margin: const EdgeInsets.symmetric(horizontal: GlimgaSpace.xs),
              width: i == step ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == step ? GlimgaColors.ink : GlimgaColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Glimga" wordmark with the sparkle mark (navy icon on an amber tile).
class GlimgaWordmark extends StatelessWidget {
  const GlimgaWordmark({super.key, this.large = false});

  final bool large;

  @override
  Widget build(BuildContext context) {
    final tile = large ? 40.0 : 32.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconTile(icon: GlimgaIcons.sparkle, size: tile, background: GlimgaColors.glimmer),
        const SizedBox(width: GlimgaSpace.sm),
        Text('Glimga', style: (large ? GlimgaText.headline : GlimgaText.title).copyWith(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(GlimgaSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CupertinoActivityIndicator(radius: 16, color: GlimgaColors.ink),
            const SizedBox(height: GlimgaSpace.lg),
            Text(message ?? AppStrings.of(context).loading, textAlign: TextAlign.center, style: GlimgaText.body),
          ],
        ),
      ),
    );
  }
}

/// Empty and error states: icon, title, body, optional action.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(GlimgaSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTile(icon: icon, size: 64, background: GlimgaColors.sand),
            const SizedBox(height: GlimgaSpace.lg),
            Text(title, textAlign: TextAlign.center, style: GlimgaText.navTitle),
            const SizedBox(height: GlimgaSpace.sm),
            Text(body, textAlign: TextAlign.center, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
            if (label != null && onAction != null) ...[
              const SizedBox(height: GlimgaSpace.xl),
              GlimgaButton(label: label, onPressed: onAction, expand: false),
            ],
          ],
        ),
      ),
    );
  }
}

/// Fades and slides its child in once (respects "reduce motion").
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.delay = Duration.zero, this.offset = 16});

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final total = const Duration(milliseconds: 380) + delay;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * offset), child: child),
      ),
    );
  }
}

/// Floating confirmation toast (navy, icon + text).
void showGlimgaToast(BuildContext context, String text, {IconData icon = GlimgaIcons.done}) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Row(
          children: [
            Icon(icon, color: GlimgaColors.glimmer),
            const SizedBox(width: GlimgaSpace.md),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
}
