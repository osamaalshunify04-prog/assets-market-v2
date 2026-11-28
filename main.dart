import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://wvkmgqnjboalhpjxgivx.supabase.co';
const supabaseKey = 'sb_publishable_aMwAAK5J6eUU_KlTsDke0Q_wsaosWUN';

SupabaseClient get sb => Supabase.instance.client;
String get myId => sb.auth.currentUser?.id ?? '';

void toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
}

String uname(dynamic profile) {
  if (profile is Map &&
      profile['username'] != null &&
      '${profile['username']}'.isNotEmpty) {
    return '${profile['username']}';
  }
  return 'مستخدم';
}

String errText(Object e) {
  if (e is AuthException) {
    final m = e.message;
    if (m.contains('Invalid login credentials')) {
      return 'البريد أو كلمة المرور غير صحيحة، أو لا يوجد حساب بهذا البريد. أنشئ حساباً جديداً أولاً.';
    }
    if (m.contains('already registered')) {
      return 'هذا البريد مسجّل مسبقاً، سجّل الدخول.';
    }
    if (m.contains('Email not confirmed')) {
      return 'يجب تأكيد البريد الإلكتروني أولاً.';
    }
    return m;
  }
  if (e is PostgrestException) return e.message;
  return '$e';
}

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
            : const Shell();
      },
    );
  }
}

// ---------------- تسجيل الدخول ----------------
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
    final email = _email.text.trim();
    final pass = _pass.text;
    final name = _name.text.trim();
    if (email.isEmpty || pass.length < 6) {
      setState(() => _msg = 'أدخل بريداً صحيحاً وكلمة مرور 6 أحرف على الأقل.');
      return;
    }
    if (signUp && name.isEmpty) {
      setState(() => _msg = 'أدخل اسم المستخدم لإنشاء الحساب.');
      return;
    }
    setState(() {
      _loading = true;
      _msg = null;
    });
    try {
      if (signUp) {
        final r = await sb.auth.signUp(
          email: email,
          password: pass,
          data: {'username': name},
        );
        if (r.session == null) {
          _msg = 'تم إنشاء الحساب. أكّد بريدك الإلكتروني ثم سجّل الدخول.';
        }
      } else {
        await sb.auth.signInWithPassword(email: email, password: pass);
      }
    } catch (e) {
      _msg = errText(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سوق الأصول الرقمية')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'اسم المستخدم (للتسجيل الجديد فقط)',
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

// ---------------- الهيكل الرئيسي ----------------
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const MarketPage(),
      const FeedPage(),
      AddAssetPage(onDone: () => setState(() => i = 0)),
      const ProfilePage(),
    ];
    return Scaffold(
      body: pages[i],
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront), label: 'السوق'),
          NavigationDestination(icon: Icon(Icons.forum), label: 'المجتمع'),
          NavigationDestination(icon: Icon(Icons.add_circle), label: 'بيع'),
          NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
    );
  }
}

// ---------------- السوق ----------------
const kCats = [
  'قوالب',
  'تصميم',
  'أكواد',
  'حسابات',
  'دورات',
  'عملات رقمية',
  'خدمات',
  'تطبيقات',
];

class MarketPage extends StatefulWidget {
  const MarketPage({super.key});
  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  final _q = TextEditingController();
  String _cat = 'الكل';
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      var q = sb.from('assets').select('*, profiles(username)');
      if (_cat != 'الكل') q = q.eq('category', _cat);
      final t = _q.text.trim();
      if (t.isNotEmpty) q = q.ilike('title', '%$t%');
      final r = await q.order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _items = List<Map<String, dynamic>>.from(r);
        _loading = false;
        _err = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = errText(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سوق الأصول الرقمية')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'ابحث عن أصل...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _load,
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: ['الكل', ...kCats].map((c) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _cat == c,
                    onSelected: (_) {
                      setState(() => _cat = c);
                      _load();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_err != null) return Center(child: Text('خطأ: $_err'));
    if (_items.isEmpty) return const Center(child: Text('لا توجد أصول مطابقة'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _items.length,
        itemBuilder: (c, i) {
          final a = _items[i];
          return Card(
            child: ListTile(
              title: Text(a['title'] ?? ''),
              subtitle: Text(
                '${a['category'] ?? 'بدون تصنيف'} • ${uname(a['profiles'])}',
              ),
              trailing: Text('\$${a['price']}'),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AssetPage(asset: a)),
                );
                _load();
              },
            ),
          );
        },
      ),
    );
  }
}

class AssetPage extends StatelessWidget {
  final Map<String, dynamic> asset;
  const AssetPage({super.key, required this.asset});

  @override
  Widget build(BuildContext context) {
    final isOwner = asset['owner_id'] == myId;
    return Scaffold(
      appBar: AppBar(title: Text(asset['title'] ?? '')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            asset['title'] ?? '',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '\$${asset['price']}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Chip(label: Text(asset['category'] ?? 'بدون تصنيف')),
          ),
          const SizedBox(height: 8),
          Text('البائع: ${uname(asset['profiles'])}'),
          const SizedBox(height: 16),
          Text(asset['description'] ?? ''),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () =>
                toast(context, 'الدفع الآمن سيُضاف في مرحلة قادمة'),
            child: const Text('شراء'),
          ),
          if (isOwner) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                try {
                  await sb.from('assets').delete().eq('id', asset['id']);
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                  if (context.mounted) toast(context, errText(e));
                }
              },
              child: const Text('حذف الأصل'),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------- إضافة أصل ----------------
class AddAssetPage extends StatefulWidget {
  final VoidCallback onDone;
  const AddAssetPage({super.key, required this.onDone});
  @override
  State<AddAssetPage> createState() => _AddAssetPageState();
}

class _AddAssetPageState extends State<AddAssetPage> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  String _cat = kCats.first;
  bool _busy = false;

  Future<void> _save() async {
    final t = _title.text.trim();
    final p = double.tryParse(_price.text.trim());
    if (t.isEmpty || p == null || p < 0) {
      toast(context, 'أدخل عنواناً وسعراً صحيحاً');
      return;
    }
    setState(() => _busy = true);
    try {
      await sb.from('assets').insert({
        'title': t,
        'description': _desc.text.trim(),
        'price': p,
        'category': _cat,
      });
      if (!mounted) return;
      toast(context, 'تم نشر الأصل');
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      toast(context, errText(e));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('بيع أصل رقمي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'عنوان الأصل',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'الوصف',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'السعر بالدولار',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _cat,
            decoration: const InputDecoration(
              labelText: 'التصنيف',
              border: OutlineInputBorder(),
            ),
            items: kCats
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _cat = v ?? _cat),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? '...' : 'نشر الأصل'),
          ),
        ],
      ),
    );
  }
}

// ---------------- المجتمع ----------------
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});
  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  final _post = TextEditingController();
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await sb
          .from('posts')
          .select('*, profiles(username), likes(user_id), comments(count)')
          .order('created_at', ascending: false)
          .limit(50);
      if (!mounted) return;
      setState(() {
        _posts = List<Map<String, dynamic>>.from(r);
        _loading = false;
        _err = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = errText(e);
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final t = _post.text.trim();
    if (t.isEmpty) return;
    try {
      await sb.from('posts').insert({'content': t});
      _post.clear();
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  Future<void> _toggleLike(Map<String, dynamic> p, bool liked) async {
    try {
      if (liked) {
        await sb
            .from('likes')
            .delete()
            .eq('post_id', p['id'])
            .eq('user_id', myId);
      } else {
        await sb.from('likes').insert({'post_id': p['id']});
      }
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  Future<void> _delete(Map<String, dynamic> p) async {
    try {
      await sb.from('posts').delete().eq('id', p['id']);
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مجتمع الأصول')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _post,
                    decoration: const InputDecoration(
                      hintText: 'شارك فكرة أو فرصة...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(icon: const Icon(Icons.send), onPressed: _send),
              ],
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_err != null) return Center(child: Text('خطأ: $_err'));
    if (_posts.isEmpty) {
      return const Center(child: Text('لا توجد منشورات بعد. كن أول من ينشر!'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _posts.length,
        itemBuilder: (c, i) {
          final p = _posts[i];
          final likes = (p['likes'] as List?) ?? [];
          final liked = likes.any((l) => l['user_id'] == myId);
          final cl = (p['comments'] as List?) ?? [];
          final commentsCount = cl.isNotEmpty ? (cl[0]['count'] ?? 0) : 0;
          final name = uname(p['profiles']);
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        child: Text(name.substring(0, 1)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (p['user_id'] == myId)
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(p['content'] ?? ''),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _toggleLike(p, liked),
                        icon: Icon(
                          liked ? Icons.favorite : Icons.favorite_border,
                          color: liked ? Colors.red : null,
                        ),
                        label: Text('${likes.length}'),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  CommentsPage(postId: '${p['id']}'),
                            ),
                          );
                          _load();
                        },
                        icon: const Icon(Icons.comment_outlined),
                        label: Text('$commentsCount'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class CommentsPage extends StatefulWidget {
  final String postId;
  const CommentsPage({super.key, required this.postId});
  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final _c = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await sb
          .from('comments')
          .select('*, profiles(username)')
          .eq('post_id', widget.postId)
          .order('created_at', ascending: true);
      if (!mounted) return;
      setState(() {
        _items = List<Map<String, dynamic>>.from(r);
        _loading = false;
        _err = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = errText(e);
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    try {
      await sb
          .from('comments')
          .insert({'post_id': widget.postId, 'content': t});
      _c.clear();
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget list;
    if (_loading) {
      list = const Center(child: CircularProgressIndicator());
    } else if (_err != null) {
      list = Center(child: Text('خطأ: $_err'));
    } else if (_items.isEmpty) {
      list = const Center(child: Text('لا توجد تعليقات بعد'));
    } else {
      list = ListView.builder(
        itemCount: _items.length,
        itemBuilder: (c, i) {
          final m = _items[i];
          return ListTile(
            title: Text(uname(m['profiles'])),
            subtitle: Text(m['content'] ?? ''),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('التعليقات')),
      body: Column(
        children: [
          Expanded(child: list),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _c,
                    decoration: const InputDecoration(
                      hintText: 'اكتب تعليقاً...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(icon: const Icon(Icons.send), onPressed: _send),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- حسابي ----------------
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _name = TextEditingController();
  List<Map<String, dynamic>> _mine = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p =
          await sb.from('profiles').select().eq('id', myId).maybeSingle();
      final a = await sb
          .from('assets')
          .select('*, profiles(username)')
          .eq('owner_id', myId)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _name.text = (p?['username'] ?? '').toString();
        _mine = List<Map<String, dynamic>>.from(a);
        _loading = false;
        _err = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = errText(e);
        _loading = false;
      });
    }
  }

  Future<void> _saveName() async {
    final n = _name.text.trim();
    if (n.isEmpty) return;
    try {
      await sb.from('profiles').update({'username': n}).eq('id', myId);
      if (mounted) toast(context, 'تم حفظ الاسم');
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حسابي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => sb.auth.signOut(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? Center(child: Text('خطأ: $_err'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(sb.auth.currentUser?.email ?? ''),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _name,
                      decoration: InputDecoration(
                        labelText: 'اسم المستخدم',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.save),
                          onPressed: _saveName,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'أصولي (${_mine.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (_mine.isEmpty)
                      const Text('لم تنشر أي أصل بعد. اضغط تبويب "بيع".'),
                    ..._mine.map(
                      (a) => Card(
                        child: ListTile(
                          title: Text(a['title'] ?? ''),
                          subtitle: Text(a['category'] ?? ''),
                          trailing: Text('\$${a['price']}'),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AssetPage(asset: a),
                              ),
                            );
                            _load();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
