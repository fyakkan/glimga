import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../data/models/common.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';

/// First launch only: language, "Are you from Munich?", usual company.
/// Kit walkthrough structure: wordmark top-left, big display question,
/// body text, step dots and one full-width call to action.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 3;
  int _step = 0;
  bool? _isLocal;
  Company? _company;

  void _next() {
    if (_step < _steps - 1) {
      setState(() => _step++);
    } else {
      unawaited(
        ref.read(settingsProvider.notifier).completeOnboarding(isLocal: _isLocal ?? false, company: _company),
      );
    }
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final language = ref.watch(settingsProvider.select((x) => x.language));

    final Widget page = switch (_step) {
      0 => _LanguageStep(
          selected: language,
          onSelect: (l) => unawaited(ref.read(settingsProvider.notifier).setLanguage(l)),
        ),
      1 => _LocalStep(selected: _isLocal, onSelect: (v) => setState(() => _isLocal = v)),
      _ => _CompanyStep(
          selected: _company,
          onSelect: (c) => setState(() => _company = _company == c ? null : c),
        ),
    };

    final canContinue = _step != 1 || _isLocal != null;
    final isLast = _step == _steps - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ResponsiveCenter(
              maxWidth: 560,
              child: SizedBox(
                height: 64,
                child: Align(alignment: Alignment.centerLeft, child: GlimgaWordmark()),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(top: GlimgaSpace.lg, bottom: context.sectionGap),
                child: ResponsiveCenter(
                  maxWidth: 560,
                  child: AnimatedSwitcher(
                    duration: GlimgaMotion.standard,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(key: ValueKey(_step), child: page),
                  ),
                ),
              ),
            ),
            ResponsiveCenter(
              maxWidth: 560,
              child: Padding(
                padding: const EdgeInsets.only(top: GlimgaSpace.md, bottom: GlimgaSpace.lg),
                child: Column(
                  children: [
                    StepDots(step: _step, total: _steps),
                    const SizedBox(height: GlimgaSpace.xl),
                    Row(
                      children: [
                        if (_step > 0) ...[
                          GlimgaButton(
                            label: s.back,
                            kind: GlimgaButtonKind.link,
                            expand: false,
                            onPressed: _back,
                          ),
                          const SizedBox(width: GlimgaSpace.lg),
                        ],
                        Expanded(
                          child: GlimgaButton(
                            label: isLast ? s.letsGo : s.next,
                            icon: isLast ? GlimgaIcons.sparkle : GlimgaIcons.next,
                            onPressed: canContinue ? _next : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.title, this.body});

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final b = body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: GlimgaText.display)),
        if (b != null) ...[
          const SizedBox(height: GlimgaSpace.lg),
          Text(b, style: GlimgaText.bodyLarge),
        ],
        const SizedBox(height: GlimgaSpace.xxl),
      ],
    );
  }
}

class _LanguageStep extends StatelessWidget {
  const _LanguageStep({required this.selected, required this.onSelect});

  final AppLanguage selected;
  final ValueChanged<AppLanguage> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepHeader(title: s.welcomeTitle, body: '${s.tagline} ${s.welcomeBody}'),
        SectionTitle(s.chooseLanguage, style: GlimgaText.navTitle),
        GlimgaChoiceTile(
          icon: GlimgaIcons.language,
          label: 'Deutsch',
          selected: selected == AppLanguage.de,
          onTap: () => onSelect(AppLanguage.de),
        ),
        const SizedBox(height: GlimgaSpace.md),
        GlimgaChoiceTile(
          icon: GlimgaIcons.language,
          label: 'English',
          selected: selected == AppLanguage.en,
          onTap: () => onSelect(AppLanguage.en),
        ),
      ],
    );
  }
}

class _LocalStep extends StatelessWidget {
  const _LocalStep({required this.selected, required this.onSelect});

  final bool? selected;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepHeader(title: s.fromMunichQuestion),
        GlimgaChoiceTile(
          icon: GlimgaIcons.local,
          label: s.fromMunichYes,
          selected: selected == true,
          onTap: () => onSelect(true),
        ),
        const SizedBox(height: GlimgaSpace.md),
        GlimgaChoiceTile(
          icon: GlimgaIcons.visitor,
          label: s.fromMunichNo,
          subtitle: s.fromMunichHint,
          selected: selected == false,
          onTap: () => onSelect(false),
        ),
      ],
    );
  }
}

class _CompanyStep extends StatelessWidget {
  const _CompanyStep({required this.selected, required this.onSelect});

  final Company? selected;
  final ValueChanged<Company> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepHeader(title: s.companyQuestion, body: s.companyHint),
        for (final c in Company.values) ...[
          GlimgaChoiceTile(
            icon: GlimgaIcons.company(c),
            label: s.company(c),
            selected: selected == c,
            onTap: () => onSelect(c),
          ),
          const SizedBox(height: GlimgaSpace.md),
        ],
      ],
    );
  }
}
