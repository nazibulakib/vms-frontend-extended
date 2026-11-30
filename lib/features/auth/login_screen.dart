import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/app/app_shell.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/theme/theme_controller.dart';
import 'package:vms_frontend/features/auth/data/auth_api_exception.dart';
import 'package:vms_frontend/features/auth/data/auth_service.dart';
import 'package:vms_frontend/features/auth/widgets/magnetic_telemetry_field.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/server_request_progress.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardKey = GlobalKey();
  final _themeToggleKey = GlobalKey();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService.instance;
  late final MagneticTelemetryController _telemetryController;

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _isRestoring = true;
  String? _authError;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    _telemetryController = MagneticTelemetryController();
    unawaited(_restoreSession());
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
    _telemetryController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isWithinKey(GlobalKey key, Offset globalPosition) {
    final renderObject = key.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return false;
    final topLeft = renderObject.localToGlobal(Offset.zero);
    final rect = topLeft & renderObject.size;
    return rect.contains(globalPosition);
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_isWithinKey(_cardKey, event.position)) return;
    if (_isWithinKey(_themeToggleKey, event.position)) return;
    _telemetryController.spawnRipple(event.localPosition);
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
    final isBusy = _isSubmitting || _isRestoring;

    return Scaffold(
      backgroundColor: const Color(0xFF040D1F),
      body: MouseRegion(
        onExit: (_) => _telemetryController.clearPointer(),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerHover: (event) =>
              _telemetryController.updatePointer(event.localPosition),
          onPointerMove: (event) =>
              _telemetryController.updatePointer(event.localPosition),
          onPointerDown: _handlePointerDown,
          child: Stack(
            children: [
              // Playable 120fps Interactive Telemetry Background inside RepaintBoundary
              Positioned.fill(
                child: MagneticTelemetryField(
                  controller: _telemetryController,
                  isAuthenticating: isBusy,
                ),
              ),

              // Subtle top-right Light/Dark switcher
              if (themeController != null)
                Positioned(
                  top: 20,
                  right: 20,
                  child: SafeArea(
                    child: IconButton(
                      key: _themeToggleKey,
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

              // Centered Auth Card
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
                              key: _cardKey,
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
                                  Container(
                                    height: 2,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          p.primaryHover.withValues(
                                            alpha: 0.85,
                                          ),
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
                                                  style:
                                                      StarkTokens.displayStyle(
                                                        color: p.ink,
                                                        fontSize: 22,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  'Sign in to manage vehicles, drivers, and compliance.',
                                                  style: TextStyle(
                                                    color: p.mutedInk,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w400,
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
                                                    controller:
                                                        _emailController,
                                                    keyboardType: TextInputType
                                                        .emailAddress,
                                                    autofillHints: const [
                                                      AutofillHints.username,
                                                    ],
                                                    textInputAction:
                                                        TextInputAction.next,
                                                    decoration: InputDecoration(
                                                      hintText:
                                                          'e.g. admin@stark.com',
                                                      prefixIcon: Icon(
                                                        Icons
                                                            .alternate_email_rounded,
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
                                                      if (!RegExp(
                                                        r'^.+@.+\..+$',
                                                      ).hasMatch(email)) {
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
                                                    controller:
                                                        _passwordController,
                                                    obscureText:
                                                        _obscurePassword,
                                                    autofillHints: const [
                                                      AutofillHints.password,
                                                    ],
                                                    onFieldSubmitted: isBusy
                                                        ? null
                                                        : (_) => _signIn(),
                                                    decoration: InputDecoration(
                                                      hintText: '••••••••',
                                                      prefixIcon: Icon(
                                                        Icons
                                                            .lock_outline_rounded,
                                                        size: 18,
                                                        color: p.subtleInk,
                                                      ),
                                                      suffixIcon: IconButton(
                                                        tooltip:
                                                            _obscurePassword
                                                            ? 'Show password'
                                                            : 'Hide password',
                                                        onPressed: () => setState(
                                                          () =>
                                                              _obscurePassword =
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
                                            duration:
                                                StarkTokens.standardDuration,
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
                                                if (isBusy) ...[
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
                                                onPressed: isBusy
                                                    ? null
                                                    : _signIn,
                                                child: AnimatedSwitcher(
                                                  duration: StarkTokens
                                                      .microDuration,
                                                  child: isBusy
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
                                                              child: CircularProgressIndicator(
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

                                          // Sleek Wait-State Telemetry Status Cycle below CTA
                                          AnimatedSize(
                                            duration:
                                                StarkTokens.standardDuration,
                                            curve: StarkTokens.easeOut,
                                            child: isBusy
                                                ? Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          top: 12,
                                                        ),
                                                    child:
                                                        _AuthTelemetryStatusCycle(
                                                          isRestoring:
                                                              _isRestoring,
                                                        ),
                                                  )
                                                : const SizedBox.shrink(),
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
                                    fontWeight: FontWeight.w400,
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
        ),
      ),
    );
  }
}

/// Self-contained leaf status cycler below the Login button when authenticating
/// so periodic status transitions never rebuild inputs or background physics.
class _AuthTelemetryStatusCycle extends StatefulWidget {
  const _AuthTelemetryStatusCycle({required this.isRestoring});

  final bool isRestoring;

  @override
  State<_AuthTelemetryStatusCycle> createState() =>
      _AuthTelemetryStatusCycleState();
}

class _AuthTelemetryStatusCycleState extends State<_AuthTelemetryStatusCycle> {
  static const _loginMessages = <String>[
    'Authenticating credentials…',
    'Syncing fleet telemetry…',
    'Establishing secure session…',
  ];
  static const _restoreMessages = <String>[
    'Checking existing session…',
    'Syncing fleet telemetry…',
    'Preparing command workspace…',
  ];

  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (MotionConfig.shouldAnimateContinuously) {
      _timer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
        if (!mounted) return;
        setState(() => _index = (_index + 1) % _activeList.length);
      });
    }
  }

  List<String> get _activeList =>
      widget.isRestoring ? _restoreMessages : _loginMessages;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final message = _activeList[_index % _activeList.length];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PulsingStatusDot(color: p.primary, size: 5.5, pulse: true),
        const SizedBox(width: 8),
        Flexible(
          child: AnimatedSwitcher(
            duration: StarkTokens.microDuration,
            child: Text(
              message,
              key: ValueKey(message),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: StarkTokens.monoStyle(
                color: p.mutedInk,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ),
      ],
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
            fontWeight: FontWeight.w700,
            letterSpacing: 3.8,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Vehicle Management System',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}
