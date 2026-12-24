import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Branded splash shown on launch.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LogoMark(size: 84, onDark: true),
                  SizedBox(height: 24),
                  Text('PocketCampus',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4)),
                  SizedBox(height: 8),
                  Text('Money and study, sorted.',
                      style: TextStyle(color: Colors.white70, fontSize: 15)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// First-launch welcome tour: three swipeable pages.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  static const _pages = [
    (
      icon: Icons.account_balance_wallet_outlined,
      title: 'Know where your money goes',
      body: 'Track allowance, hostel, food and transport in seconds, '
          'and see exactly what is left for the month.',
    ),
    (
      icon: Icons.savings_outlined,
      title: 'Save for what matters',
      body: 'Set a goal — a laptop, a trip home, next semester\'s fees — '
          'and watch it grow with every contribution.',
    ),
    (
      icon: Icons.menu_book_outlined,
      title: 'Stay on top of your studies',
      body: 'Plan assignments and revision, then focus with the '
          'built-in Pomodoro timer.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finish() => AppStateScope.of(context).completeOnboarding();

  void _next() {
    if (_page == _pages.length - 1) {
      _finish();
    } else {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLast = _page == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _finish, child: const Text('Skip')),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  final page = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 132,
                          height: 132,
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child:
                              Icon(page.icon, size: 60, color: scheme.primary),
                        ),
                        const SizedBox(height: 40),
                        Text(page.title,
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 14),
                        Text(page.body,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 15,
                                height: 1.55)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: FilledButton(
                onPressed: _next,
                child: Text(isLast ? 'Get started' : 'Next'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Continue with Google" button with the Google "G" drawn in code.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return OutlinedButton(
      onPressed: state.loading
          ? null
          : () async {
              final ok = await state.signInWithGoogle();
              if (!context.mounted || ok) return;
              if (state.error != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.error!)));
              }
            },
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F1F1F),
        side: const BorderSide(color: Color(0xFFDADCE0)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _GoogleG(size: 20),
          SizedBox(width: 12),
          Text('Continue with Google'),
        ],
      ),
    );
  }
}

class _GoogleG extends StatelessWidget {
  final double size;
  const _GoogleG({required this.size});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _GoogleGPainter());
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final stroke = size.width * 0.22;
    Paint arc(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final inner = rect.deflate(stroke / 2);
    canvas.drawArc(inner, -math.pi * 0.15, math.pi * 0.55, false,
        arc(const Color(0xFF4285F4)));
    canvas.drawArc(inner, math.pi * 0.42, math.pi * 0.5, false,
        arc(const Color(0xFF34A853)));
    canvas.drawArc(inner, math.pi * 0.94, math.pi * 0.42, false,
        arc(const Color(0xFFFBBC05)));
    canvas.drawArc(inner, math.pi * 1.38, math.pi * 0.5, false,
        arc(const Color(0xFFEA4335)));
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.48, size.height * 0.44,
          size.width * 0.52, stroke * 0.95),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(child: Divider(color: scheme.outlineVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('or',
              style: TextStyle(color: scheme.onSurfaceVariant)),
        ),
        Expanded(child: Divider(color: scheme.outlineVariant)),
      ],
    );
  }
}

class _AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _AuthHeader({required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LogoMark(size: 56),
        const SizedBox(height: 28),
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(subtitle,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 15,
                height: 1.45)),
      ],
    );
  }
}

Widget _loadingOr(String label, bool loading) => loading
    ? const SizedBox(
        width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
    : Text(label);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _sendingReset = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final state = AppStateScope.of(context);
    if (!_email.text.contains('@') || _password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enter your email and password')));
      return;
    }
    final ok = await state.login(_email.text.trim(), _password.text);
    if (!mounted || ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error ?? 'Something went wrong.')));
  }

  Future<void> _forgotPassword() async {
    final state = AppStateScope.of(context);
    final email = _email.text.trim();
    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enter your account email above first')));
      return;
    }
    setState(() => _sendingReset = true);
    final ok = await state.sendPasswordReset(email);
    if (!mounted) return;
    setState(() => _sendingReset = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Password reset email sent — check your inbox'
          : state.error ?? 'Something went wrong. Please try again.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          children: [
            const _AuthHeader(
              title: 'Welcome back',
              subtitle: 'Sign in to pick up where you left off.',
            ),
            const SizedBox(height: 36),
            const GoogleSignInButton(),
            const SizedBox(height: 24),
            const _OrDivider(),
            const SizedBox(height: 24),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                  labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _password,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _login(),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _sendingReset ? null : _forgotPassword,
                child: Text(_sendingReset ? 'Sending…' : 'Forgot password?'),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: state.loading ? null : _login,
              child: _loadingOr('Sign in', state.loading),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('New to PocketCampus? ',
                    style: TextStyle(
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant)),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const RegisterScreen()),
                  ),
                  child: const Text('Create account'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _university = TextEditingController();
  final _budget = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _university.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final state = AppStateScope.of(context);
    if (_name.text.trim().isEmpty ||
        !_email.text.contains('@') ||
        _password.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enter your name, a valid email and a '
              'password of at least 6 characters')));
      return;
    }
    double? budget;
    if (_budget.text.trim().isNotEmpty) {
      budget = double.tryParse(_budget.text.replaceAll(',', ''));
      if (budget == null || budget <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Monthly budget must be above Rs. 0')));
        return;
      }
    }
    final ok = await state.register(_name.text.trim(), _email.text.trim(),
        _password.text, _university.text.trim(),
        monthlyBudget: budget);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(state.error ?? 'Something went wrong.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          const _AuthHeader(
            title: 'Create your account',
            subtitle: 'A minute to set up, then your money and '
                'study plans live in one place.',
          ),
          const SizedBox(height: 32),
          const GoogleSignInButton(),
          const SizedBox(height: 24),
          const _OrDivider(),
          const SizedBox(height: 24),
          TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 14),
          TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                  labelText: 'Email', prefixIcon: Icon(Icons.mail_outline))),
          const SizedBox(height: 14),
          TextField(
              controller: _university,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'University (optional)',
                  prefixIcon: Icon(Icons.school_outlined))),
          const SizedBox(height: 14),
          TextField(
              controller: _password,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: 'At least 6 characters',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              )),
          const SizedBox(height: 14),
          TextField(
              controller: _budget,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Monthly budget (Rs., optional)',
                  hintText: 'e.g. 30000',
                  helperText: 'You can change this anytime',
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined))),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: state.loading ? null : _register,
            child: _loadingOr('Create account', state.loading),
          ),
        ],
      ),
    );
  }
}
