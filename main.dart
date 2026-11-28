import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://wvkmgqnjboalhpjxgivx.supabase.co';
const supabaseKey = 'sb_publishable_aMwAAK5J6eUU_KlTsDke0Q_wsaosWUN';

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
      home: const Home(),
    );
  }
}

class Home extends StatelessWidget {
  const Home({super.key});

  Future<List<Map<String, dynamic>>> load() {
    return Supabase.instance.client
        .from('assets')
        .select()
        .order('created_at', ascending: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سوق الأصول الرقمية - v3')),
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
