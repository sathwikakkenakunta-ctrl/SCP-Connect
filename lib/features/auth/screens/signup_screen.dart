import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/auth_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final AuthService _authService = AuthService();

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;
  bool isLoading = false;
  String? errorMessage;

  static const Color _purple = Color(0xFF5550B8);
  static const Color _deepPurple = Color(0xFF403A98);
  static const Color _ink = Color(0xFF2F2F35);
  static const Color _muted = Color(0xFF8B8795);
  static const Color _fieldBorder = Color(0xFFC9C7CF);

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      setState(() {
        errorMessage = 'Please fill in all fields';
      });
      return;
    }

    if (name.length < 2) {
      setState(() {
        errorMessage = 'Name must be at least 2 characters';
      });
      return;
    }

    if (password != confirmPassword) {
      setState(() {
        errorMessage = 'Passwords do not match';
      });
      return;
    }

    if (password.length < 6) {
      setState(() {
        errorMessage = 'Password must be at least 6 characters';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      await _authService.signUpWithEmailAndPassword(
        email: email,
        password: password,
        name: name,
      );
      try {
        await _authService.signOut();
      } catch (_) {
        // The account is already registered; a sign-out failure should not
        // replace the success message with a registration error.
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account registered successfully. Please login.'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          errorMessage = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _purple,
      body: Stack(
        children: [
          const _SignupBackground(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isShort = constraints.maxHeight < 760;
                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: constraints.maxWidth < 380 ? 18 : 28,
                      vertical: 22,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 390),
                      child: Container(
                        padding: EdgeInsets.fromLTRB(
                          30,
                          isShort ? 22 : 30,
                          30,
                          26,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(38),
                          boxShadow: [
                            BoxShadow(
                              color: _deepPurple.withValues(alpha: 0.38),
                              blurRadius: 34,
                              offset: const Offset(0, 20),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: isShort ? 132 : 170,
                              child: const _SignupIllustration(),
                            ),
                            SizedBox(height: isShort ? 16 : 24),
                            const Text(
                              'Register',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _ink,
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: isShort ? 18 : 26),
                            _SignupLabeledField(
                              label: 'Name',
                              controller: nameController,
                              keyboardType: TextInputType.name,
                              autofillHints: const [AutofillHints.name],
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 14),
                            _SignupLabeledField(
                              label: 'Email',
                              controller: emailController,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 14),
                            _SignupLabeledField(
                              label: 'Password',
                              controller: passwordController,
                              obscureText: obscurePassword,
                              autofillHints: const [AutofillHints.newPassword],
                              textInputAction: TextInputAction.next,
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    obscurePassword = !obscurePassword;
                                  });
                                },
                                icon: Icon(
                                  obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: _muted,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _SignupLabeledField(
                              label: 'Confirm Password',
                              controller: confirmPasswordController,
                              obscureText: obscureConfirmPassword,
                              autofillHints: const [AutofillHints.newPassword],
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _handleSignup(),
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    obscureConfirmPassword =
                                        !obscureConfirmPassword;
                                  });
                                },
                                icon: Icon(
                                  obscureConfirmPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: _muted,
                                  size: 20,
                                ),
                              ),
                            ),
                            if (errorMessage != null) ...[
                              const SizedBox(height: 14),
                              _SignupErrorMessage(message: errorMessage!),
                            ],
                            const SizedBox(height: 22),
                            Align(
                              alignment: Alignment.centerRight,
                              child: SizedBox(
                                width: 124,
                                height: 46,
                                child: ElevatedButton(
                                  onPressed: isLoading ? null : _handleSignup,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _purple,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: _purple.withValues(
                                      alpha: 0.5,
                                    ),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                  child: isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  Colors.white,
                                                ),
                                          ),
                                        )
                                      : const Text(
                                          'Sign Up',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Center(
                              child: TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                child: const Text(
                                  'Already have an account? Login',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _purple,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fade(duration: 450.ms).slideY(begin: 0.08),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SignupLabeledField extends StatelessWidget {
  const _SignupLabeledField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.obscureText = false,
    this.onSubmitted,
    this.suffixIcon,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _SignupScreenState._muted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 42,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            textInputAction: textInputAction,
            obscureText: obscureText,
            onSubmitted: onSubmitted,
            style: const TextStyle(
              color: _SignupScreenState._ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              suffixIcon: suffixIcon,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: _SignupScreenState._fieldBorder,
                  width: 1.4,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: _SignupScreenState._fieldBorder,
                  width: 1.4,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: _SignupScreenState._purple,
                  width: 1.6,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SignupErrorMessage extends StatelessWidget {
  const _SignupErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEEF0),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFFC62828),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SignupBackground extends StatelessWidget {
  const _SignupBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -56,
          left: 34,
          child: _circle(138, const Color(0xFF453FA0)),
        ),
        Positioned(
          left: -44,
          bottom: 128,
          child: _circle(96, const Color(0xFF4943A5)),
        ),
        Positioned(
          right: -92,
          bottom: -48,
          child: _circle(236, const Color(0xFF4640A0)),
        ),
        Positioned(
          right: 28,
          top: 126,
          child: _circle(48, const Color(0xFF4640A0)),
        ),
      ],
    );
  }

  Widget _circle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.58),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _SignupIllustration extends StatelessWidget {
  const _SignupIllustration();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _SignupIllustrationPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _SignupIllustrationPainter extends CustomPainter {
  const _SignupIllustrationPainter();

  static const Color _purple = _SignupScreenState._purple;
  static const Color _deep = _SignupScreenState._deepPurple;
  static const Color _light = Color(0xFFEDECF4);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final stroke = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;

    final groundY = size.height * 0.84;
    stroke.color = const Color(0xFFDCD9E4);
    canvas.drawLine(
      Offset(size.width * 0.12, groundY),
      Offset(size.width * 0.88, groundY),
      stroke,
    );

    _drawDecor(canvas, size, paint, stroke);
    _drawDoor(canvas, size, paint, stroke, groundY);
    _drawPerson(canvas, size, paint, stroke, groundY);
  }

  void _drawDecor(Canvas canvas, Size size, Paint paint, Paint stroke) {
    paint.color = _purple;
    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.18), 4, paint);
    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.42), 3, paint);

    stroke
      ..color = _purple
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.35), 8, stroke);
    canvas.drawCircle(Offset(size.width * 0.86, size.height * 0.1), 9, stroke);

    _drawStar(canvas, Offset(size.width * 0.67, size.height * 0.2), 10);
    _drawStar(canvas, Offset(size.width * 0.86, size.height * 0.66), 7);

    stroke
      ..color = const Color(0xFFCFCBD8)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(size.width * 0.31, size.height * 0.08),
      Offset(size.width * 0.31, size.height * 0.14),
      stroke,
    );
    canvas.drawLine(
      Offset(size.width * 0.28, size.height * 0.11),
      Offset(size.width * 0.34, size.height * 0.11),
      stroke,
    );
  }

  void _drawDoor(
    Canvas canvas,
    Size size,
    Paint paint,
    Paint stroke,
    double groundY,
  ) {
    final door = Rect.fromLTWH(
      size.width * 0.3,
      size.height * 0.25,
      size.width * 0.24,
      size.height * 0.5,
    );
    paint.color = const Color(0xFFE5E4EA);
    canvas.drawRRect(
      RRect.fromRectAndRadius(door, const Radius.circular(44)),
      paint,
    );
    paint.color = Colors.white;
    canvas.drawRect(
      Rect.fromLTWH(
        door.left + door.width * 0.37,
        door.top + door.height * 0.18,
        door.width * 0.26,
        door.height * 0.58,
      ),
      paint,
    );
    stroke
      ..color = const Color(0xFFC7C4CE)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(door.center.dx, door.top + door.height * 0.18),
      Offset(door.center.dx, door.top + door.height * 0.76),
      stroke,
    );
    paint.color = _purple;
    canvas.drawCircle(Offset(door.right + 7, door.center.dy + 12), 4, paint);

    paint.color = _light;
    canvas.drawOval(
      Rect.fromLTWH(size.width * 0.1, groundY - 48, 70, 38),
      paint,
    );
    canvas.drawOval(
      Rect.fromLTWH(size.width * 0.66, groundY - 42, 62, 34),
      paint,
    );
  }

  void _drawPerson(
    Canvas canvas,
    Size size,
    Paint paint,
    Paint stroke,
    double groundY,
  ) {
    final x = size.width * 0.62;
    final y = groundY - 88;

    paint.color = const Color(0xFFFFB7A5);
    canvas.drawCircle(Offset(x + 14, y + 8), 7, paint);
    stroke
      ..color = const Color(0xFFFFB7A5)
      ..strokeWidth = 7;
    canvas.drawLine(Offset(x + 2, y + 45), Offset(x - 18, y + 72), stroke);
    canvas.drawLine(Offset(x + 28, y + 44), Offset(x + 42, y + 62), stroke);

    paint.color = _purple;
    final shirt = Path()
      ..moveTo(x, y + 18)
      ..lineTo(x + 34, y + 22)
      ..lineTo(x + 29, y + 66)
      ..lineTo(x - 4, y + 64)
      ..close();
    canvas.drawPath(shirt, paint);

    paint.color = const Color(0xFF292D3A);
    canvas.drawCircle(Offset(x + 9, y + 3), 7, paint);
    stroke
      ..color = const Color(0xFF292D3A)
      ..strokeWidth = 8;
    canvas.drawLine(Offset(x + 4, y + 65), Offset(x - 4, groundY - 4), stroke);
    canvas.drawLine(
      Offset(x + 24, y + 65),
      Offset(x + 43, groundY - 5),
      stroke,
    );

    stroke
      ..color = const Color(0xFF292D3A)
      ..strokeWidth = 4;
    canvas.drawLine(
      Offset(x - 4, groundY - 4),
      Offset(x - 14, groundY),
      stroke,
    );
    canvas.drawLine(
      Offset(x + 43, groundY - 5),
      Offset(x + 53, groundY),
      stroke,
    );
  }

  void _drawStar(Canvas canvas, Offset center, double radius) {
    final stroke = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2
      ..color = _deep;
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      stroke,
    );
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _SignupIllustrationPainter oldDelegate) => false;
}
