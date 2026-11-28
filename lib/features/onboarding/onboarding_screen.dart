import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/theme.dart';
import '../../core/widgets/animations.dart';
import '../../core/widgets/common_widgets.dart';
import '../../data/models/common.dart';
import '../../l10n/app_strings.dart';
import '../settings/settings_controller.dart';

/// First launch only: language, "Are you from Munich?", usual company.
/// One question per step, big tiles, no typing.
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
        ref.read(settingsProvider.notifier).completeOnboarding(
              isLocal: _isLocal ?? false,
              company: _company,
            ),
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
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(vertical: context.sectionGap),
                child: ResponsiveCenter(
                  maxWidth: 560,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _StepDots(step: _step, total: _steps),
                      SizedBox(height: context.sectionGap),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(animation),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(key: ValueKey(_step), child: page),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ResponsiveCenter(
              maxWidth: 560,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16, top: 8),
                child: Row(
                  children: [
                    if (_step > 0) ...[
                      Expanded(child: BigButton(label: s.back, outlined: true, onPressed: _back)),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: BigButton(
                        label: isLast ? s.letsGo : s.next,
                        icon: isLast ? Icons.auto_awesome_rounded : Icons.arrow_forward_rounded,
                        onPressed: canContinue ? _next : null,
                      ),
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

class _StepDots extends StatelessWidget {
  const _StepDots({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${step + 1} / $total',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: i == step ? 32 : 12,
              height: 12,
              decoration: BoxDecoration(
                color: i <= step ? AppColors.primary : AppColors.outline,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
        ],
      ),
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
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          child: Text(
            'Glimga ✨',
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 8),
        Text(s.tagline, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 28),
        Text(s.welcomeTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(s.welcomeBody, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 24),
        Text(s.chooseLanguage, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        ChoiceTile(
          emoji: '🥨',
          label: 'Deutsch',
          selected: selected == AppLanguage.de,
          onTap: () => onSelect(AppLanguage.de),
        ),
        const SizedBox(height: 12),
        ChoiceTile(
          emoji: '🌍',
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
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('🏔️', textAlign: TextAlign.center, style: TextStyle(fontSize: 64)),
        const SizedBox(height: 12),
        Text(s.fromMunichQuestion, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 20),
        ChoiceTile(
          emoji: '🥨',
          label: s.fromMunichYes,
          selected: selected == true,
          onTap: () => onSelect(true),
        ),
        const SizedBox(height: 12),
        ChoiceTile(
          emoji: '🗺️',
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
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.companyQuestion, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(s.companyHint, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft)),
        const SizedBox(height: 20),
        for (final c in Company.values) ...[
          ChoiceTile(
            emoji: s.companyEmoji(c),
            label: s.company(c),
            selected: selected == c,
            onTap: () => onSelect(c),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
