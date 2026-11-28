import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://wvkmgqnjboalhpjxgivx.supabase.co';
const supabaseKey = 'sb_publishable_aMwAAK5J6eUU_KlTsDke0Q_wsaosWUN';

SupabaseClient get sb => Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (d) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(d.exceptionAsString()),
          ),
        ),
      );
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      builder: (c, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: sb.auth.onAuthStateChange,
      builder: (context, snap) {
        return sb.auth.currentSession == null
            ? const LoginPage()
            : const Home();
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool _loading = false;
  String? _msg;

  Future<void> _submit(bool signUp) async {
    setState(() {
      _loading = true;
      _msg = null;
    });
    try {
      final email = _email.text.trim();
      final pass = _pass.text;
      if (signUp) {
        final r = await sb.auth.signUp(
          email: email,
          password: pass,
          data: {'username': _name.text.trim()},
        );
        if (r.session == null) {
          _msg = 'تم إنشاء الحساب. أكّد بريدك ثم سجّل الدخول.';
        }
      } else {
        await sb.auth.signInWithPassword(email: email, password: pass);
      }
    } on AuthException catch (e) {
      _msg = e.message;
    } catch (e) {
      _msg = 'خطأ: $e';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سوق الأصول الرقمية - v4')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'اسم المستخدم (للتسجيل الجديد)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'كلمة المرور (6 أحرف على الأقل)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (_msg != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_msg!, style: const TextStyle(color: Colors.red)),
            ),
          FilledButton(
            onPressed: _loading ? null : () => _submit(false),
            child: Text(_loading ? '...' : 'تسجيل الدخول'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _loading ? null : () => _submit(true),
            child: const Text('إنشاء حساب جديد'),
          ),
        ],
      ),
    );
  }
}

class Home extends StatelessWidget {
  const Home({super.key});

  Future<List<Map<String, dynamic>>> load() {
    return sb.from('assets').select().order('created_at', ascending: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سوق الأصول الرقمية'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => sb.auth.signOut(),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: load(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('خطأ: ${snap.error}'));
          }
          final items = snap.data ?? [];
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (c, i) {
              final a = items[i];
              return Card(
                child: ListTile(
                  title: Text(a['title'] ?? ''),
                  subtitle: Text(a['description'] ?? ''),
                  trailing: Text('\$${a['price']}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
