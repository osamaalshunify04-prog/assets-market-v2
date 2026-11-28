import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://wvkmgqnjboalhpjxgivx.supabase.co';
const supabaseKey = 'sb_publishable_aMwAAK5J6eUU_KlTsDke0Q_wsaosWUN';

SupabaseClient get sb => Supabase.instance.client;
String get myId => sb.auth.currentUser?.id ?? '';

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
  if (e is StorageException) return e.message;
  return '$e';
}

Widget avatar(String name, {double r = 16}) {
  return CircleAvatar(
    radius: r,
    child: Text(name.isEmpty ? '?' : name.substring(0, 1)),
  );
}

Widget netImage(String? url, {double? w, double? h}) {
  if (url == null || url.isEmpty) {
    return Container(
      width: w,
      height: h,
      color: Colors.black12,
      child: const Icon(Icons.image_outlined),
    );
  }
  return Image.network(
    url,
    width: w,
    height: h,
    fit: BoxFit.cover,
    errorBuilder: (c, e, s) => Container(
      width: w,
      height: h,
      color: Colors.black12,
      child: const Icon(Icons.broken_image_outlined),
    ),
  );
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

// ================= تسجيل الدخول =================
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

// ================= الهيكل الرئيسي =================
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  bool _checking = true;
  bool _onboarded = true;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final p = await sb
          .from('profiles')
          .select('onboarded')
          .eq('id', myId)
          .maybeSingle();
      _onboarded = p == null ? true : (p['onboarded'] == true);
    } catch (_) {
      _onboarded = true;
    }
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_onboarded) {
      return OnboardingPage(onDone: () => setState(() => _onboarded = true));
    }
    final pages = <Widget>[
      const MarketPage(),
      const FeedPage(),
      AddAssetPage(onDone: () => setState(() => i = 0)),
      const ChatsPage(),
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
          NavigationDestination(icon: Icon(Icons.chat), label: 'الرسائل'),
          NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
    );
  }
}

// ================= الترحيب بالمستخدم الجديد =================
class OnboardingPage extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingPage({super.key, required this.onDone});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _bio = TextEditingController();
  final Set<String> _sel = {};
  final Set<String> _following = {};
  List<Map<String, dynamic>> _people = [];
  String _name = '';
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final me = await sb
          .from('profiles')
          .select('username')
          .eq('id', myId)
          .maybeSingle();
      final ppl = await sb
          .from('profiles')
          .select()
          .neq('id', myId)
          .order('created_at', ascending: false)
          .limit(20);
      final fl = await sb
          .from('follows')
          .select('following_id')
          .eq('follower_id', myId);
      if (!mounted) return;
      setState(() {
        _name = uname(me);
        _people = List<Map<String, dynamic>>.from(ppl);
        _following
          ..clear()
          ..addAll(fl.map((x) => '${x['following_id']}'));
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      toast(context, errText(e));
    }
  }

  int _overlap(Map<String, dynamic> p) {
    final list = (p['interests'] as List?) ?? [];
    return list.where((x) => _sel.contains('$x')).length;
  }

  Future<void> _toggle(String id) async {
    try {
      if (_following.contains(id)) {
        await sb
            .from('follows')
            .delete()
            .eq('follower_id', myId)
            .eq('following_id', id);
        _following.remove(id);
      } else {
        await sb.from('follows').insert({'following_id': id});
        _following.add(id);
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  Future<void> _finish() async {
    setState(() => _busy = true);
    try {
      await sb.from('profiles').update({
        'bio': _bio.text.trim(),
        'interests': _sel.toList(),
        'onboarded': true,
      }).eq('id', myId);
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      toast(context, errText(e));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [..._people]..sort((a, b) => _overlap(b).compareTo(_overlap(a)));
    return Scaffold(
      appBar: AppBar(title: const Text('أهلاً بك')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'مرحباً $_name 👋',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                const Text('جهّز ملفك في دقيقة لتبدأ البيع والتواصل.'),
                const SizedBox(height: 16),
                TextField(
                  controller: _bio,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'نبذة عنك (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'ما اهتماماتك؟',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: kCats.map((c) {
                    return FilterChip(
                      label: Text(c),
                      selected: _sel.contains(c),
                      onSelected: (v) => setState(() {
                        if (v) {
                          _sel.add(c);
                        } else {
                          _sel.remove(c);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'أشخاص قد تهتم بمتابعتهم',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (sorted.isEmpty)
                  const Text('لا يوجد مستخدمون آخرون بعد. ادعُ أصدقاءك!'),
                ...sorted.map((p) {
                  final id = '${p['id']}';
                  final f = _following.contains(id);
                  return Card(
                    child: ListTile(
                      leading: avatar(uname(p)),
                      title: Text(uname(p)),
                      subtitle: Text(
                        '${p['bio'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: f
                          ? OutlinedButton(
                              onPressed: () => _toggle(id),
                              child: const Text('تتابعه'),
                            )
                          : FilledButton(
                              onPressed: () => _toggle(id),
                              child: const Text('متابعة'),
                            ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _finish,
                  child: Text(_busy ? '...' : 'ابدأ'),
                ),
              ],
            ),
    );
  }
}

// ================= الإشعارات =================
class NotifBell extends StatefulWidget {
  const NotifBell({super.key});
  @override
  State<NotifBell> createState() => _NotifBellState();
}

class _NotifBellState extends State<NotifBell> {
  late final Stream<List<Map<String, dynamic>>> _s;

  @override
  void initState() {
    super.initState();
    _s = sb
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', myId)
        .order('created_at', ascending: false);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _s,
      builder: (context, snap) {
        final n = (snap.data ?? []).where((x) => x['is_read'] != true).length;
        return IconButton(
          icon: Badge(
            label: Text('$n'),
            isLabelVisible: n > 0,
            child: const Icon(Icons.notifications_outlined),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NotificationsPage()),
          ),
        );
      },
    );
  }
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late final Stream<List<Map<String, dynamic>>> _s;

  @override
  void initState() {
    super.initState();
    _s = sb
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', myId)
        .order('created_at', ascending: false);
  }

  Future<void> _readAll() async {
    try {
      await sb
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', myId)
          .eq('is_read', false);
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  IconData _icon(String? t) {
    switch (t) {
      case 'message':
        return Icons.chat_bubble_outline;
      case 'follow':
        return Icons.person_add_alt;
      case 'like':
        return Icons.favorite_border;
      case 'comment':
        return Icons.comment_outlined;
      default:
        return Icons.notifications_none;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          IconButton(
            tooltip: 'تحديد الكل كمقروء',
            icon: const Icon(Icons.done_all),
            onPressed: _readAll,
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _s,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('خطأ: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return const Center(child: Text('لا توجد إشعارات بعد'));
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (c, i) {
              final n = items[i];
              final unread = n['is_read'] != true;
              return ListTile(
                tileColor: unread
                    ? Theme.of(context).colorScheme.primaryContainer
                    : null,
                leading: Icon(_icon(n['type'] as String?)),
                title: Text('${n['title'] ?? ''}'),
                subtitle: (n['body'] == null || '${n['body']}'.isEmpty)
                    ? null
                    : Text('${n['body']}'),
                onTap: () async {
                  try {
                    await sb
                        .from('notifications')
                        .update({'is_read': true}).eq('id', n['id']);
                  } catch (_) {}
                  if (!c.mounted) return;
                  final t = n['type'];
                  if (t == 'message') {
                    Navigator.push(
                      c,
                      MaterialPageRoute(builder: (_) => const ChatsPage()),
                    );
                  } else if (t == 'follow' && n['actor_id'] != null) {
                    Navigator.push(
                      c,
                      MaterialPageRoute(
                        builder: (_) => UserPage(userId: '${n['actor_id']}'),
                      ),
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

// ================= السوق =================
class AssetTile extends StatelessWidget {
  final Map<String, dynamic> a;
  final VoidCallback? onBack;
  const AssetTile({super.key, required this.a, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: netImage(a['image_url'] as String?, w: 56, h: 56),
        ),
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
          onBack?.call();
        },
      ),
    );
  }
}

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
      appBar: AppBar(
        title: const Text('سوق الأصول الرقمية'),
        actions: const [NotifBell()],
      ),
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
        itemBuilder: (c, i) => AssetTile(a: _items[i], onBack: _load),
      ),
    );
  }
}

class AssetPage extends StatelessWidget {
  final Map<String, dynamic> asset;
  const AssetPage({super.key, required this.asset});

  Future<void> _chat(BuildContext context) async {
    try {
      final id = await sb.rpc(
        'start_conversation',
        params: {'other': asset['owner_id']},
      );
      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatPage(
            conversationId: '$id',
            title: uname(asset['profiles']),
          ),
        ),
      );
    } catch (e) {
      if (context.mounted) toast(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ownerId = asset['owner_id'];
    final isOwner = ownerId == myId;
    return Scaffold(
      appBar: AppBar(title: Text(asset['title'] ?? '')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: netImage(
              asset['image_url'] as String?,
              w: double.infinity,
              h: 220,
            ),
          ),
          const SizedBox(height: 12),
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
          if (ownerId != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: avatar(uname(asset['profiles'])),
              title: Text(uname(asset['profiles'])),
              subtitle: const Text('عرض الملف الشخصي'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UserPage(userId: '$ownerId'),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(asset['description'] ?? ''),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () =>
                toast(context, 'الدفع الآمن سيُضاف في مرحلة قادمة'),
            child: const Text('شراء'),
          ),
          if (ownerId != null && !isOwner) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _chat(context),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('راسل البائع'),
            ),
          ],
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

// ================= إضافة أصل =================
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
  XFile? _file;
  Uint8List? _bytes;
  bool _busy = false;

  Future<void> _pick() async {
    try {
      final f = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (f == null) return;
      final b = await f.readAsBytes();
      if (!mounted) return;
      setState(() {
        _file = f;
        _bytes = b;
      });
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  Future<void> _save() async {
    final t = _title.text.trim();
    final p = double.tryParse(_price.text.trim());
    if (t.isEmpty || p == null || p < 0) {
      toast(context, 'أدخل عنواناً وسعراً صحيحاً');
      return;
    }
    setState(() => _busy = true);
    try {
      String? url;
      if (_bytes != null && _file != null) {
        final name = _file!.name.toLowerCase();
        final ext = name.endsWith('.png')
            ? 'png'
            : name.endsWith('.webp')
                ? 'webp'
                : 'jpg';
        final type = ext == 'jpg' ? 'image/jpeg' : 'image/$ext';
        final path = '$myId/${DateTime.now().millisecondsSinceEpoch}.$ext';
        await sb.storage.from('asset-images').uploadBinary(
              path,
              _bytes!,
              fileOptions: FileOptions(contentType: type),
            );
        url = sb.storage.from('asset-images').getPublicUrl(path);
      }
      await sb.from('assets').insert({
        'title': t,
        'description': _desc.text.trim(),
        'price': p,
        'category': _cat,
        'image_url': url,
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
      appBar: AppBar(
        title: const Text('بيع أصل رقمي'),
        actions: const [NotifBell()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InkWell(
            onTap: _pick,
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black26),
                borderRadius: BorderRadius.circular(12),
              ),
              child: _bytes == null
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined, size: 40),
                          SizedBox(height: 8),
                          Text('اضغط لاختيار صورة الأصل'),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _bytes!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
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
            child: Text(_busy ? 'جارٍ الرفع...' : 'نشر الأصل'),
          ),
        ],
      ),
    );
  }
}

// ================= المجتمع =================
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
      appBar: AppBar(
        title: const Text('مجتمع الأصول'),
        actions: [
          IconButton(
            tooltip: 'اكتشف الأشخاص',
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PeoplePage()),
            ),
          ),
          const NotifBell(),
        ],
      ),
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
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    UserPage(userId: '${p['user_id']}'),
                              ),
                            );
                            _load();
                          },
                          child: Row(
                            children: [
                              avatar(name),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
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
            leading: avatar(uname(m['profiles'])),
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
          SafeArea(
            child: Padding(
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
          ),
        ],
      ),
    );
  }
}

// ================= اكتشاف الأشخاص =================
class PeoplePage extends StatefulWidget {
  const PeoplePage({super.key});
  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  final _q = TextEditingController();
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
      var q = sb.from('profiles').select().neq('id', myId);
      final t = _q.text.trim();
      if (t.isNotEmpty) q = q.ilike('username', '%$t%');
      final r = await q.order('created_at', ascending: false).limit(50);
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
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_err != null) {
      body = Center(child: Text('خطأ: $_err'));
    } else if (_items.isEmpty) {
      body = const Center(child: Text('لا يوجد مستخدمون مطابقون'));
    } else {
      body = ListView.builder(
        itemCount: _items.length,
        itemBuilder: (c, i) {
          final p = _items[i];
          return ListTile(
            leading: avatar(uname(p)),
            title: Text(uname(p)),
            subtitle: Text(
              '${p['bio'] ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserPage(userId: '${p['id']}'),
              ),
            ),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('اكتشف الأشخاص')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'ابحث باسم المستخدم...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _load,
                ),
              ),
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

// ================= الملف الشخصي العام =================
class UserPage extends StatefulWidget {
  final String userId;
  const UserPage({super.key, required this.userId});
  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  Map<String, dynamic>? _p;
  List<Map<String, dynamic>> _assets = [];
  int _followers = 0;
  int _following = 0;
  bool _isFollowing = false;
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await sb
          .from('profiles')
          .select()
          .eq('id', widget.userId)
          .maybeSingle();
      final a = await sb
          .from('assets')
          .select('*, profiles(username)')
          .eq('owner_id', widget.userId)
          .order('created_at', ascending: false);
      final fers = await sb
          .from('follows')
          .select('follower_id')
          .eq('following_id', widget.userId);
      final fing = await sb
          .from('follows')
          .select('following_id')
          .eq('follower_id', widget.userId);
      if (!mounted) return;
      setState(() {
        _p = p;
        _assets = List<Map<String, dynamic>>.from(a);
        _followers = fers.length;
        _following = fing.length;
        _isFollowing = fers.any((x) => x['follower_id'] == myId);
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

  Future<void> _toggleFollow() async {
    try {
      if (_isFollowing) {
        await sb
            .from('follows')
            .delete()
            .eq('follower_id', myId)
            .eq('following_id', widget.userId);
      } else {
        await sb.from('follows').insert({'following_id': widget.userId});
      }
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  Future<void> _chat() async {
    try {
      final id = await sb.rpc(
        'start_conversation',
        params: {'other': widget.userId},
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatPage(conversationId: '$id', title: uname(_p)),
        ),
      );
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  Widget _stat(String label, int n) {
    return Column(
      children: [
        Text('$n', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_err != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('خطأ: $_err')),
      );
    }
    if (_p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('المستخدم غير موجود')),
      );
    }
    final name = uname(_p);
    final bio = '${_p!['bio'] ?? ''}';
    final interests =
        ((_p!['interests'] as List?) ?? []).map((e) => '$e').toList();
    final isMe = widget.userId == myId;
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: avatar(name, r: 40)),
          const SizedBox(height: 8),
          Center(
            child: Text(name, style: Theme.of(context).textTheme.headlineSmall),
          ),
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(child: Text(bio, textAlign: TextAlign.center)),
          ],
          if (interests.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              alignment: WrapAlignment.center,
              children: interests.map((e) => Chip(label: Text(e))).toList(),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _stat('متابِعون', _followers),
              _stat('يتابع', _following),
              _stat('أصول', _assets.length),
            ],
          ),
          const SizedBox(height: 12),
          if (!isMe)
            Row(
              children: [
                Expanded(
                  child: _isFollowing
                      ? OutlinedButton(
                          onPressed: _toggleFollow,
                          child: const Text('إلغاء المتابعة'),
                        )
                      : FilledButton(
                          onPressed: _toggleFollow,
                          child: const Text('متابعة'),
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _chat,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('مراسلة'),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          Text(
            'أصول $name',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (_assets.isEmpty) const Text('لا توجد أصول منشورة.'),
          ..._assets.map((a) => AssetTile(a: a, onBack: _load)),
        ],
      ),
    );
  }
}

// ================= الدردشة =================
class ChatsPage extends StatefulWidget {
  const ChatsPage({super.key});
  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<ChatsPage> {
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
          .from('conversations')
          .select(
            '*, a:profiles!conversations_user_a_fkey(username), b:profiles!conversations_user_b_fkey(username)',
          )
          .order('last_message_at', ascending: false);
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
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_err != null) {
      body = Center(child: Text('خطأ: $_err'));
    } else if (_items.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'لا توجد محادثات بعد.\nافتح أصلاً أو ملفاً شخصياً واضغط "مراسلة".',
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          itemCount: _items.length,
          itemBuilder: (c, i) {
            final cv = _items[i];
            final mineIsA = cv['user_a'] == myId;
            final other = mineIsA ? cv['b'] : cv['a'];
            final name = uname(other);
            return ListTile(
              leading: avatar(name, r: 20),
              title: Text(name),
              subtitle: const Text('اضغط لفتح المحادثة'),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ChatPage(conversationId: '${cv['id']}', title: name),
                  ),
                );
                _load();
              },
            );
          },
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('الرسائل'),
        actions: const [NotifBell()],
      ),
      body: body,
    );
  }
}

class ChatPage extends StatefulWidget {
  final String conversationId;
  final String title;
  const ChatPage({super.key, required this.conversationId, required this.title});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _c = TextEditingController();
  late final Stream<List<Map<String, dynamic>>> _s;

  @override
  void initState() {
    super.initState();
    _s = sb
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', widget.conversationId)
        .order('created_at', ascending: false);
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    _c.clear();
    try {
      await sb.from('messages').insert({
        'conversation_id': widget.conversationId,
        'content': t,
      });
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _s,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text('خطأ: ${snap.error}'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data!;
                if (items.isEmpty) {
                  return const Center(child: Text('ابدأ المحادثة بكتابة رسالة'));
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (c, i) {
                    final m = items[i];
                    final mine = m['sender_id'] == myId;
                    return Align(
                      alignment: mine
                          ? AlignmentDirectional.centerStart
                          : AlignmentDirectional.centerEnd,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 280),
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: mine
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('${m['content'] ?? ''}'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _c,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'اكتب رسالة...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.send), onPressed: _send),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================= حسابي =================
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  List<Map<String, dynamic>> _mine = [];
  int _followers = 0;
  int _following = 0;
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
      final fers =
          await sb.from('follows').select('follower_id').eq('following_id', myId);
      final fing =
          await sb.from('follows').select('following_id').eq('follower_id', myId);
      if (!mounted) return;
      setState(() {
        _name.text = (p?['username'] ?? '').toString();
        _bio.text = (p?['bio'] ?? '').toString();
        _mine = List<Map<String, dynamic>>.from(a);
        _followers = fers.length;
        _following = fing.length;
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

  Future<void> _save() async {
    final n = _name.text.trim();
    if (n.isEmpty) {
      toast(context, 'اسم المستخدم مطلوب');
      return;
    }
    try {
      await sb
          .from('profiles')
          .update({'username': n, 'bio': _bio.text.trim()}).eq('id', myId);
      if (mounted) toast(context, 'تم حفظ التغييرات');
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
          const NotifBell(),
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
                    const SizedBox(height: 4),
                    Text('متابِعون: $_followers   •   تتابع: $_following'),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'اسم المستخدم',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _bio,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'نبذة عنك',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _save,
                      child: const Text('حفظ'),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'أصولي (${_mine.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (_mine.isEmpty)
                      const Text('لم تنشر أي أصل بعد. اضغط تبويب "بيع".'),
                    ..._mine.map((a) => AssetTile(a: a, onBack: _load)),
                  ],
                ),
    );
  }
}
