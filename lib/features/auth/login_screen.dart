import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vms_frontend/app/app_shell.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/theme/theme_controller.dart';
import 'package:vms_frontend/features/auth/data/auth_api_exception.dart';
import 'package:vms_frontend/features/auth/data/auth_service.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/server_request_progress.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService.instance;

  AnimationController? _driftController;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _isRestoring = true;
  String? _authError;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreSession());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldDrift =
        MotionConfig.shouldAnimateContinuously &&
        !MotionConfig.animationsDisabled(context);
    if (shouldDrift && _driftController == null) {
      _driftController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 16),
      )..repeat();
    } else if (!shouldDrift && _driftController != null) {
      _driftController!.dispose();
      _driftController = null;
    }
  }

  Future<void> _restoreSession() async {
    setState(() {
      _isRestoring = true;
      _restoreError = null;
    });
    try {
      final session = await _authService.restoreSession();
      if (!mounted) return;
      setState(() => _isRestoring = false);
      if (session != null) _openWorkspace();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isRestoring = false;
        _restoreError = error is AuthApiException
            ? error.message
            : 'Could not restore your session. Please try again.';
      });
    }
  }

  @override
  void dispose() {
    _driftController?.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_isSubmitting || _isRestoring) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _authError = null;
    });
    try {
      await _authService.login(_emailController.text, _passwordController.text);
      _passwordController.clear();
      if (mounted) _openWorkspace();
    } catch (error) {
      if (mounted) {
        setState(() {
          _authError = error is AuthApiException
              ? error.message
              : 'Sign in failed. Please check your credentials and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openWorkspace() {
    Navigator.of(context).pushReplacement(
      SmoothRouteTransition<void>(
        builder: (_) => AppShell(authService: _authService),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final themeController = ThemeScope.maybeOf(context);
    final isDark = context.isDarkMode;
    final cardSurface = isDark ? const Color(0xEE0C1424) : Colors.white;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.92);

    return Scaffold(
      backgroundColor: const Color(0xFF040A17),
      body: Stack(
        children: [
          // Static telemetry grid + ambient luminance layer inside RepaintBoundary
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _FleetTechBackgroundPainter()),
            ),
          ),

          // Ambient radial luminance cones with ultra-slow drift
          if (_driftController != null)
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _driftController!,
                  builder: (context, _) {
                    final angle = _driftController!.value * math.pi * 2;
                    final dx = math.cos(angle) * 28;
                    final dy = math.sin(angle) * 18;
                    return _AmbientGlowLayer(offset: Offset(dx, dy));
                  },
                ),
              ),
            )
          else
            const Positioned.fill(
              child: RepaintBoundary(
                child: _AmbientGlowLayer(offset: Offset.zero),
              ),
            ),

          // Subtle top-right Light/Dark switcher so operators can toggle theme
          if (themeController != null)
            Positioned(
              top: 20,
              right: 20,
              child: SafeArea(
                child: IconButton(
                  tooltip: isDark
                      ? 'Switch to Light Mode'
                      : 'Switch to Dark Mode',
                  onPressed: themeController.toggle,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    fixedSize: const Size(38, 38),
                  ),
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_outlined,
                    size: 18,
                    color: isDark ? p.warning : Colors.white,
                  ),
                ),
              ),
            ),

          // Main centered auth card with choreographed reveal
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 432),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const StaggeredEntrance(
                        delayMs: 0,
                        yOffset: 10,
                        child: _StarkBrandHeader(),
                      ),
                      const SizedBox(height: 28),
                      StaggeredEntrance(
                        delayMs: 80,
                        yOffset: 16,
                        child: Container(
                          decoration: BoxDecoration(
                            color: cardSurface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: cardBorder),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x55020612),
                                blurRadius: 48,
                                offset: Offset(0, 22),
                              ),
                              BoxShadow(
                                color: Color(0x282563EB),
                                blurRadius: 20,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Subtle luminous top highlight edge
                              Container(
                                height: 2,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      p.primaryHover.withValues(alpha: 0.85),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  36,
                                  32,
                                  36,
                                  32,
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      StaggeredEntrance(
                                        delayMs: 130,
                                        yOffset: 8,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Welcome back',
                                              style: StarkTokens.displayStyle(
                                                color: p.ink,
                                                fontSize: 22,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              'Sign in to manage vehicles, drivers, and compliance.',
                                              style: TextStyle(
                                                color: p.mutedInk,
                                                fontSize: 13,
                                                height: 1.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 26),

                                      // Email field
                                      StaggeredEntrance(
                                        delayMs: 180,
                                        yOffset: 8,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'WORK EMAIL',
                                              style: StarkTokens
                                                  .sectionEyebrowStyle(
                                                    p.mutedInk,
                                                  ),
                                            ),
                                            const SizedBox(height: 7),
                                            Semantics(
                                              container: true,
                                              label: 'Work email',
                                              textField: true,
                                              child: TextFormField(
                                                controller: _emailController,
                                                keyboardType:
                                                    TextInputType.emailAddress,
                                                autofillHints: const [
                                                  AutofillHints.username,
                                                ],
                                                textInputAction:
                                                    TextInputAction.next,
                                                decoration: InputDecoration(
                                                  hintText:
                                                      'e.g. admin@stark.com',
                                                  prefixIcon: Icon(
                                                    Icons.alternate_email_rounded,
                                                    size: 18,
                                                    color: p.subtleInk,
                                                  ),
                                                ),
                                                validator: (value) {
                                                  final email =
                                                      value?.trim() ?? '';
                                                  if (email.isEmpty) {
                                                    return 'Enter your work email.';
                                                  }
                                                  if (!RegExp(r'^.+@.+\..+$')
                                                      .hasMatch(email)) {
                                                    return 'Enter a valid email address.';
                                                  }
                                                  return null;
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 18),

                                      // Password field
                                      StaggeredEntrance(
                                        delayMs: 220,
                                        yOffset: 8,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'PASSWORD',
                                              style: StarkTokens
                                                  .sectionEyebrowStyle(
                                                    p.mutedInk,
                                                  ),
                                            ),
                                            const SizedBox(height: 7),
                                            Semantics(
                                              container: true,
                                              label: 'Password',
                                              textField: true,
                                              child: TextFormField(
                                                controller: _passwordController,
                                                obscureText: _obscurePassword,
                                                autofillHints: const [
                                                  AutofillHints.password,
                                                ],
                                                onFieldSubmitted:
                                                    _isSubmitting ||
                                                        _isRestoring
                                                    ? null
                                                    : (_) => _signIn(),
                                                decoration: InputDecoration(
                                                  hintText: '••••••••',
                                                  prefixIcon: Icon(
                                                    Icons.lock_outline_rounded,
                                                    size: 18,
                                                    color: p.subtleInk,
                                                  ),
                                                  suffixIcon: IconButton(
                                                    tooltip: _obscurePassword
                                                        ? 'Show password'
                                                        : 'Hide password',
                                                    onPressed: () => setState(
                                                      () => _obscurePassword =
                                                          !_obscurePassword,
                                                    ),
                                                    icon: AnimatedSwitcher(
                                                      duration: StarkTokens
                                                          .microDuration,
                                                      child: Icon(
                                                        _obscurePassword
                                                            ? Icons
                                                                  .visibility_outlined
                                                            : Icons
                                                                  .visibility_off_outlined,
                                                        key: ValueKey(
                                                          _obscurePassword,
                                                        ),
                                                        size: 18,
                                                        color: p.subtleInk,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                validator: (value) =>
                                                    (value?.isEmpty ?? true)
                                                    ? 'Enter a password to continue.'
                                                    : null,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Animated inline error + cold-start banner
                                      AnimatedSize(
                                        duration: StarkTokens.standardDuration,
                                        curve: StarkTokens.easeOut,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            if (_authError != null) ...[
                                              const SizedBox(height: 18),
                                              _LoginAlertBanner(
                                                message: _authError!,
                                              ),
                                            ],
                                            if (_restoreError != null) ...[
                                              const SizedBox(height: 18),
                                              _LoginAlertBanner(
                                                message: _restoreError!,
                                                retryAction: _isRestoring
                                                    ? null
                                                    : _restoreSession,
                                              ),
                                            ],
                                            if (_isRestoring ||
                                                _isSubmitting) ...[
                                              const SizedBox(height: 18),
                                              const ServerRequestProgress(),
                                            ],
                                          ],
                                        ),
                                      ),

                                      const SizedBox(height: 24),

                                      // Width-locked Primary Action CTA
                                      StaggeredEntrance(
                                        delayMs: 260,
                                        yOffset: 8,
                                        child: SizedBox(
                                          width: double.infinity,
                                          height: 48,
                                          child: FilledButton(
                                            onPressed:
                                                _isSubmitting || _isRestoring
                                                ? null
                                                : _signIn,
                                            child: AnimatedSwitcher(
                                              duration:
                                                  StarkTokens.microDuration,
                                              child:
                                                  _isSubmitting || _isRestoring
                                                  ? Row(
                                                      key: const ValueKey(
                                                        'busy',
                                                      ),
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        const SizedBox(
                                                          width: 17,
                                                          height: 17,
                                                          child:
                                                              CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          width: 10,
                                                        ),
                                                        Text(
                                                          _isRestoring
                                                              ? 'Checking session…'
                                                              : 'Signing in…',
                                                        ),
                                                      ],
                                                    )
                                                  : const Text(
                                                      'Login',
                                                      key: ValueKey('idle'),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      StaggeredEntrance(
                        delayMs: 300,
                        yOffset: 6,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 13.5,
                              color: Colors.white.withValues(alpha: 0.56),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Secure Enterprise Fleet Portal',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.56),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginAlertBanner extends StatelessWidget {
  const _LoginAlertBanner({required this.message, this.retryAction});

  final String message;
  final VoidCallback? retryAction;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.dangerBg,
          borderRadius: BorderRadius.circular(StarkTokens.radiusControl),
          border: Border.all(color: p.dangerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline_rounded, color: p.danger, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: p.danger,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            if (retryAction != null) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: retryAction,
                icon: const Icon(Icons.refresh_rounded, size: 15),
                label: const Text(
                  'Retry session restore',
                  style: TextStyle(fontSize: 12),
                ),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AmbientGlowLayer extends StatelessWidget {
  const _AmbientGlowLayer({required this.offset});

  final Offset offset;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -120 + offset.dy,
          right: -120 + offset.dx,
          child: Container(
            width: 560,
            height: 560,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x362563EB), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -140 - offset.dy,
          left: -130 - offset.dx,
          child: Container(
            width: 600,
            height: 600,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x520F274D), Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StarkBrandHeader extends StatelessWidget {
  const _StarkBrandHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: const Color(0xFF0A1B3B),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFF3B82F6).withValues(alpha: 0.45),
              width: 1.5,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x662563EB),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/stark_logo.jpg',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Icon(
                  Icons.directions_car_filled_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'STARK',
          style: StarkTokens.displayStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: 4.0,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Vehicle Management System',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

class _FleetTechBackgroundPainter extends CustomPainter {
  const _FleetTechBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF040814), Color(0xFF06152E), Color(0xFF050A18)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final gridPaint = Paint()
      ..color = const Color(0xFF3B82F6).withValues(alpha: 0.055)
      ..strokeWidth = 1.0;

    const gridSize = 44.0;
    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final nodePaint = Paint()
      ..color = const Color(0xFF60A5FA).withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;

    for (double x = gridSize; x < size.width; x += gridSize * 3) {
      for (double y = gridSize; y < size.height; y += gridSize * 3) {
        canvas.drawCircle(Offset(x, y), 1.4, nodePaint);
      }
    }

    final routePaint = Paint()
      ..color = const Color(0xFF60A5FA).withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final route1 = Path()
      ..moveTo(0, size.height * 0.75)
      ..cubicTo(
        size.width * 0.3,
        size.height * 0.65,
        size.width * 0.6,
        size.height * 0.9,
        size.width,
        size.height * 0.8,
      );
    canvas.drawPath(route1, routePaint);

    final route2 = Path()
      ..moveTo(0, size.height * 0.28)
      ..cubicTo(
        size.width * 0.4,
        size.height * 0.18,
        size.width * 0.7,
        size.height * 0.44,
        size.width,
        size.height * 0.34,
      );
    canvas.drawPath(route2, routePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
