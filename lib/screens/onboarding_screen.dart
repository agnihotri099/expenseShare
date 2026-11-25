import 'package:material_ui/material_ui.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../widgets/app_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _pages = [
    (Icons.receipt_long_rounded, 'Split expenses easily', 'Add a bill in seconds and split it equally, by percentage, or by shares.'),
    (Icons.groups_rounded, 'Groups for everything', 'Trips, flatmates, dinners — keep every shared cost organised in one place.'),
    (Icons.account_balance_wallet_rounded, 'Always know who owes', 'Live balances across friends and groups, simplified automatically.'),
    (Icons.task_alt_rounded, 'Settle up in a tap', 'Record full or partial payments and clear debts without awkwardness.'),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() => Navigator.pushReplacementNamed(context, Routes.login);

  @override
  Widget build(BuildContext context) {
    final last = _index == _pages.length - 1;
    return Scaffold(
      body: AuthBackdrop(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: const Text('Skip', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 24),
                        Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppGradients.brand,
                            boxShadow: AppShadows.glow,
                          ),
                          child: Icon(p.$1, size: 88, color: Colors.white),
                        ),
                        const SizedBox(height: 48),
                        Text(p.$2, style: AppText.h1, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Text(p.$3, style: AppText.muted.copyWith(fontSize: 16), textAlign: TextAlign.center),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: PrimaryButton(
                label: last ? 'Get Started' : 'Next',
                onPressed: () => last
                    ? _finish()
                    : _page.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
