import 'package:material_ui/material_ui.dart';
import 'main.dart';

const blue = Color(0xFF1565C0);
const pageColor = Color(0xFFF5F7FB);

// Shared layout: blue header with a white card
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title, subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: blue,
              padding: const EdgeInsets.fromLTRB(24, 72, 24, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.directions_bus, color: Colors.white, size: 44),
                  const SizedBox(height: 16),
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              constraints: const BoxConstraints(maxWidth: 420),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget field(String label, IconData icon,
    {bool hidden = false,
    TextEditingController? controller,
    String? Function(String?)? check}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      obscureText: hidden,
      validator: check ??
          (v) => (v == null || v.trim().isEmpty) ? 'Enter $label' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: blue),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}

Widget mainButton(String text, VoidCallback onPressed) {
  return FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: blue,
      padding: const EdgeInsets.symmetric(vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(text),
  );
}

void goHome(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const RoleScreen()),
    (route) => false,
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Form(
      key: form,
      child: AuthLayout(
        title: 'Welcome back',
        subtitle: 'Log in to track your college bus',
        children: [
          field('Email', Icons.mail_outline),
          field('Password', Icons.lock_outline, hidden: true),
          mainButton('Log in', () {
            if (form.currentState!.validate()) goHome(context);
          }),
          TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SignupScreen())),
            child: const Text('New here? Create an account'),
          ),
        ],
      ),
    );
  }
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final form = GlobalKey<FormState>();
  final password = TextEditingController();

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: form,
      child: AuthLayout(
        title: 'Create account',
        subtitle: 'For students and faculty',
        children: [
          field('Full name', Icons.person_outline),
          field('Student / Faculty ID', Icons.badge_outlined),
          field('Email', Icons.mail_outline),
          field('Phone', Icons.phone_outlined),
          field('Password', Icons.lock_outline,
              hidden: true,
              controller: password,
              check: (v) =>
                  (v ?? '').length < 6 ? 'Use at least 6 characters' : null),
          field('Confirm password', Icons.lock_outline,
              hidden: true,
              check: (v) =>
                  v != password.text ? 'Passwords do not match' : null),
          mainButton('Sign up', () {
            if (form.currentState!.validate()) goHome(context);
          }),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Already have an account? Log in'),
          ),
        ],
      ),
    );
  }
}