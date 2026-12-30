import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'main.dart';
import 'student.dart';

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

// Opens the page that matches the role saved in Firestore
Future<void> goHome(BuildContext context) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final doc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();
  if (!context.mounted) return;
  final isDriver = doc.data()?['role'] == 'driver';
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (_) =>
          isDriver ? const DriverScreen() : const StudentHome(),
    ),
    (route) => false,
  );
}

void showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  @override
  void initState() {
    super.initState();
    resume(); // stay signed in
  }

  Future<void> resume() async {
    final user = await FirebaseAuth.instance.authStateChanges().first;
    if (user != null && mounted) await goHome(context);
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (!form.currentState!.validate()) return;
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      if (mounted) await goHome(context);
    } on FirebaseException catch (e) {
      if (mounted) showError(context, e.message ?? 'Login failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: form,
      child: AuthLayout(
        title: 'Welcome back',
        subtitle: 'Log in to track your college bus',
        children: [
          field('Email', Icons.mail_outline, controller: email),
          field('Password', Icons.lock_outline,
              hidden: true, controller: password),
          mainButton('Log in', login),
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
  final name = TextEditingController();
  final collegeId = TextEditingController();
  final course = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    collegeId.dispose();
    course.dispose();
    phone.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> signUp() async {
    if (!form.currentState!.validate()) return;
    try {
      final result =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      final user = result.user!;
      try {
        // The password is never saved here; Firebase Auth handles it
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'name': name.text.trim(),
          'collegeId': collegeId.text.trim(),
          'course': course.text.trim(),
          'email': email.text.trim(),
          'phone': phone.text.trim(),
          'role': 'student',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseException {
        await user.delete(); // lets the person try signing up again
        rethrow;
      }
      if (mounted) await goHome(context);
    } on FirebaseException catch (e) {
      if (mounted) showError(context, '${e.code}: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: form,
      child: AuthLayout(
        title: 'Create account',
        subtitle: 'For students and faculty',
        children: [
          field('Full name', Icons.person_outline, controller: name),
          field('Student / Faculty ID', Icons.badge_outlined,
              controller: collegeId),
          field('Course / Branch', Icons.school_outlined, controller: course),
          field('Email', Icons.mail_outline, controller: email),
          field('Phone', Icons.phone_outlined, controller: phone),
          field('Password', Icons.lock_outline,
              hidden: true,
              controller: password,
              check: (v) =>
                  (v ?? '').length < 6 ? 'Use at least 6 characters' : null),
          field('Confirm password', Icons.lock_outline,
              hidden: true,
              check: (v) =>
                  v != password.text ? 'Passwords do not match' : null),
          mainButton('Sign up', signUp),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Already have an account? Log in'),
          ),
        ],
      ),
    );
  }
}