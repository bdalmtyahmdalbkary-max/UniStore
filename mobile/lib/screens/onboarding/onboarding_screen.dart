import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_localizations.dart';
import '../../widgets/brand_widgets.dart';
import '../auth/login_screen.dart';

/// Three-page first-run walkthrough, persisted so it appears only once.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  static const _icons = [
    Icons.storefront_rounded,
    Icons.search_rounded,
    Icons.favorite_rounded,
  ];

  Future<void> _finish() async {
    final app = AppScope.of(context, listen: false);
    await app.completeOnboarding();

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _next() {
    if (_index == _pagesCount - 1) {
      _finish();
      return;
    }

    _controller.nextPage(
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  int get _pagesCount => 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final pages = [
      _OnboardingPage(
        icon: _icons[0],
        title: l10n.onboardingTitle1,
        body: l10n.onboardingBody1,
        highlight: const BrandMark(size: 92, showWordmark: true),
      ),
      _OnboardingPage(
        icon: _icons[1],
        title: l10n.onboardingTitle2,
        body: l10n.onboardingBody2,
        chips: [l10n.feature1, l10n.feature2, l10n.feature3],
      ),
      _OnboardingPage(
        icon: _icons[2],
        title: l10n.onboardingTitle3,
        body: l10n.onboardingBody3,
        chips: [l10n.getStarted],
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _finish,
                child: Text(l10n.skip),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (_, index) => pages[index],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      pages.length,
                      (dot) => AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: dot == _index ? 26 : 8,
                        decoration: BoxDecoration(
                          color: dot == _index
                              ? AppColors.primary
                              : AppColors.primary.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _next,
                      child: Text(_index == pages.length - 1 ? l10n.getStarted : l10n.next),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.body,
    this.highlight,
    this.chips = const [],
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? highlight;
  final List<String> chips;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
      child: Column(
        children: [
          if (highlight != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 12),
              child: highlight!,
            )
          else
            Container(
              height: 168,
              width: 168,
              margin: const EdgeInsets.only(top: 24, bottom: 18),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(52),
              ),
              child: Icon(icon, size: 84, color: AppColors.primary),
            ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 14),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.7,
                ),
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 26),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: chips
                  .map(
                    (label) => Chip(
                      label: Text(label),
                      avatar: const Icon(Icons.check_circle_outline_rounded, size: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}