import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'admin.dart';
import 'driver.dart';
import 'student.dart';

const blue = Color(0xFF2563EB);
const pageColor = Color(0x00000000);
const primaryText = Color(0xFFE6ECFF);
const secondaryText = Color(0xFFB6C2E2);
const borderColor = Color(0x33FFFFFF);

// --------------------------------------------------
// AUTHENTICATION LAYOUT
// --------------------------------------------------

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.directions_bus_rounded,
                    color: blue,
                    size: 48,
                  ),
                  const SizedBox(height: 24),

                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: primaryText,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 15,
                      color: secondaryText,
                    ),
                  ),

                  const SizedBox(height: 32),

                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Color(0x1AFFFFFF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    'YSRAFU COLLEGE BUS TRACKER',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// REUSABLE INPUT FIELD
// --------------------------------------------------

Widget field(
  String label,
  IconData icon, {
  bool hidden = false,
  TextEditingController? controller,
  String? Function(String?)? check,
  TextInputType? keyboardType,
  Widget? suffixIcon,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: TextFormField(
      controller: controller,
      obscureText: hidden,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: check ??
          (v) => (v == null || v.trim().isEmpty)
              ? 'Enter $label'
              : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: secondaryText),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0x00000000),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: blue, width: 1.5),
        ),
      ),
    ),
  );
}

// --------------------------------------------------
// PRIMARY BUTTON
// --------------------------------------------------

Widget mainButton(
  String text,
  VoidCallback? onPressed, {
  bool loading = false,
}) {
  return SizedBox(
    height: 52,
    child: FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: blue,
        disabledBackgroundColor: const Color(0xFF93B4F5),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: loading
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
    ),
  );
}

// --------------------------------------------------
// ROLE-BASED NAVIGATION
// --------------------------------------------------

Future<void> goHome(
  BuildContext context, [
  String? expected,
]) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    throw StateError('No authenticated user found.');
  }

  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .get();

  if (!doc.exists) {
    await FirebaseAuth.instance.signOut();
    throw StateError('Your user profile was not found.');
  }

  final role = doc.data()?['role'];

  const allowedRoles = ['student', 'driver', 'admin'];

  if (role is! String || !allowedRoles.contains(role)) {
    await FirebaseAuth.instance.signOut();
    throw StateError('Your account has an invalid role.');
  }

  if (expected != null && role != expected) {
    await FirebaseAuth.instance.signOut();
    throw StateError('This is not a $expected account.');
  }

  if (!context.mounted) return;

  final Widget destination = switch (role) {
    'driver' => const DriverScreen(),
    'admin' => const AdminHome(),
    'student' => const StudentHome(),
    _ => throw StateError('Invalid account role.'),
  };

  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => destination),
    (route) => false,
  );
}

// --------------------------------------------------
// LOGOUT
// --------------------------------------------------

Future<void> logOut(BuildContext context) async {
  await FirebaseAuth.instance.signOut();

  if (!context.mounted) return;

  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (_) => const LoginScreen(),
    ),
    (route) => false,
  );
}

// --------------------------------------------------
// ERROR MESSAGE
// --------------------------------------------------

void showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1E293B),
    ),
  );
}

// --------------------------------------------------
// LOGIN SCREEN
// --------------------------------------------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  String role = 'student';

  bool loading = false;
  bool obscurePassword = true;
  bool checkingSession = true;

  @override
  void initState() {
    super.initState();
    resume();
  }

  Future<void> resume() async {
    try {
      final user = await FirebaseAuth.instance
          .authStateChanges()
          .first;

      if (user != null && mounted) {
        await goHome(context);
      }
    } catch (e) {
      if (mounted) {
        showError(context, 'Session verification failed. Please log in.');
      }
    } finally {
      if (mounted) {
        setState(() => checkingSession = false);
      }
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (loading || !form.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      if (mounted) {
        await goHome(context, role);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showError(context, switch (e.code) {
          'user-not-found' => 'No account found with this email.',
          'wrong-password' => 'Incorrect password.',
          'invalid-credential' => 'Invalid email or password.',
          'invalid-email' => 'Please enter a valid email.',
          'user-disabled' => 'This account has been disabled.',
          'too-many-requests' => 'Too many attempts. Try again later.',
          'network-request-failed' => 'Check your internet connection.',
          _ => e.message ?? 'Login failed.',
        });
      }
    } catch (e) {
      if (mounted) {
        showError(context, 'Unable to log in. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (checkingSession) {
      return const Scaffold(
        backgroundColor: pageColor,
        body: Center(
          child: CircularProgressIndicator(color: blue),
        ),
      );
    }

    return Form(
      key: form,
      child: AuthLayout(
        title: 'Welcome back.',
        subtitle: 'Sign in to your college bus account.',
        children: [
          const Text(
            'SIGN IN AS',
            style: TextStyle(
              fontSize: 11,
              color: secondaryText,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 12),

          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: 'student',
                label: Text('Student'),
                icon: Icon(Icons.school_outlined),
              ),
              ButtonSegment(
                value: 'driver',
                label: Text('Driver'),
                icon: Icon(Icons.directions_bus_outlined),
              ),
              ButtonSegment(
                value: 'admin',
                label: Text('Admin'),
                icon: Icon(Icons.admin_panel_settings_outlined),
              ),
            ],
            selected: {role},
            onSelectionChanged: loading
                ? null
                : (value) {
                    setState(() => role = value.first);
                  },
          ),

          const SizedBox(height: 28),

          field(
            'Email address',
            Icons.mail_outline,
            controller: email,
            keyboardType: TextInputType.emailAddress,
            check: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Enter your email address';
              }
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(v.trim())) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),

          field(
            'Password',
            Icons.lock_outline,
            controller: password,
            hidden: obscurePassword,
            suffixIcon: IconButton(
              tooltip: obscurePassword
                  ? 'Show password'
                  : 'Hide password',
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () {
                setState(() {
                  obscurePassword = !obscurePassword;
                });
              },
            ),
          ),

          mainButton(
            'Log in',
            login,
            loading: loading,
          ),

          if (role == 'student') ...[
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: loading
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SignupScreen(),
                          ),
                        );
                      },
                child: const Text(
                  'New student? Create an account',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// --------------------------------------------------
// STUDENT SIGNUP
// --------------------------------------------------

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final form = GlobalKey<FormState>();

  final name = TextEditingController();
  final collegeId = TextEditingController();
  final course = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool loading = false;
  bool obscurePassword = true;
  bool obscureConfirm = true;

  @override
  void dispose() {
    name.dispose();
    collegeId.dispose();
    course.dispose();
    phone.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> signUp() async {
    if (loading || !form.currentState!.validate()) return;

    setState(() => loading = true);

    User? createdUser;

    try {
      final result = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      createdUser = result.user;

      if (createdUser == null) {
        throw StateError('Account creation failed.');
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(createdUser.uid)
          .set({
        'name': name.text.trim(),
        'collegeId': collegeId.text.trim(),
        'course': course.text.trim(),
        'email': email.text.trim(),
        'phone': phone.text.trim(),
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        await goHome(context, 'student');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showError(context, switch (e.code) {
          'email-already-in-use' =>
            'This email is already registered.',
          'invalid-email' => 'Please enter a valid email.',
          'weak-password' => 'Choose a stronger password.',
          'network-request-failed' =>
            'Check your internet connection.',
          _ => e.message ?? 'Registration failed.',
        });
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        showError(
          context,
          'Could not save your profile: ${e.message ?? e.code}',
        );
      }
    } catch (e) {
      if (mounted) {
        showError(context, 'Unable to create your account.');
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: form,
      child: AuthLayout(
        title: 'Create account.',
        subtitle: 'Register as a YSRAFU student.',
        children: [
          field(
            'Full name',
            Icons.person_outline,
            controller: name,
          ),
          field(
            'Student ID',
            Icons.badge_outlined,
            controller: collegeId,
          ),
          field(
            'Course / Branch',
            Icons.school_outlined,
            controller: course,
          ),
          field(
            'Email address',
            Icons.mail_outline,
            controller: email,
            keyboardType: TextInputType.emailAddress,
            check: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Enter your email';
              }
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(v.trim())) {
                return 'Enter a valid email';
              }
              return null;
            },
          ),
          field(
            'Phone number',
            Icons.phone_outlined,
            controller: phone,
            keyboardType: TextInputType.phone,
            check: (v) {
              if (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim())) {
                return 'Enter a valid 10-digit phone number';
              }
              return null;
            },
          ),
          field(
            'Password',
            Icons.lock_outline,
            controller: password,
            hidden: obscurePassword,
            suffixIcon: IconButton(
              tooltip: 'Toggle password visibility',
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () {
                setState(() => obscurePassword = !obscurePassword);
              },
            ),
            check: (v) {
              if ((v ?? '').length < 8) {
                return 'Use at least 8 characters';
              }
              return null;
            },
          ),
          field(
            'Confirm password',
            Icons.lock_outline,
            controller: confirmPassword,
            hidden: obscureConfirm,
            suffixIcon: IconButton(
              tooltip: 'Toggle password visibility',
              icon: Icon(
                obscureConfirm
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () {
                setState(() => obscureConfirm = !obscureConfirm);
              },
            ),
            check: (v) {
              if (v != password.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),

          mainButton(
            'Create student account',
            signUp,
            loading: loading,
          ),

          const SizedBox(height: 16),

          TextButton(
            onPressed: loading ? null : () => Navigator.pop(context),
            child: const Text('Already registered? Log in'),
          ),
        ],
      ),
    );
  }
}