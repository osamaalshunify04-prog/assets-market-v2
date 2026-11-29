import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get _sb => Supabase.instance.client;
String get _me => _sb.auth.currentUser?.id ?? '';

String aiErr(FunctionException e) {
  final d = e.details;
  if (d is Map) {
    if (d['message'] != null) return '${d['message']}';
    if (d['error'] != null) return '${d['error']}';
  }
  if (d is String && d.isNotEmpty) return d;
  if (e.status == 401) return 'انتهت الجلسة، سجّل الدخول من جديد.';
  if (e.status == 404) return 'دالة المساعد غير منشورة في Supabase.';
  return 'تعذّر الاتصال بالمساعد (${e.status}).';
}

String cleanMd(String s) {
  var t = s.replaceAll('\r', '');
  t = t.replaceAll(RegExp(r'^\s*[\*\-]\s+', multiLine: true), '• ');
  t = t.replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '');
  t = t.replaceAll('**', '').replaceAll('__', '');
  return t.trim();
}

String _msgOf(Object e) {
  if (e is FunctionException) return aiErr(e);
  if (e is PostgrestException) return e.message;
  return '$e';
}

const _quick = [
  [
    'حلّل اتجاهات السوق',
    'حلّل لي بإيجاز أبرز اتجاهات سوق الأصول الرقمية (القوالب، الأكواد، التصاميم، الحسابات، الدورات) وما الفئات الأكثر طلباً، مع التنبيه إلى حدود تحليلك.'
  ],
  [
    'اقترح لي أصولاً',
    'اقترح عليّ من الأصول المعروضة في التطبيق ما يناسب اهتماماتي، ووضّح سبب كل اقتراح.'
  ],
  [
    'تجنّب الاحتيال',
    'ما علامات الاحتيال عند شراء حساب أو أصل رقمي، وكيف أتحقق قبل الدفع؟'
  ],
  [
    'كيف أسعّر أصلي؟',
    'كيف أسعّر أصلاً رقمياً أريد بيعه؟ أعطني خطوات عملية ومعايير للمقارنة.'
  ],
  [
    'اكتب وصف أصل',
    'ساعدني في كتابة وصف احترافي لأصلي الرقمي. اسألني أولاً عن عنوانه ونوعه ومميزاته.'
  ],
];

class AiFab extends StatelessWidget {
  const AiFab({super.key});
  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'ai_fab',
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AssistantPage()),
      ),
      icon: const Icon(Icons.auto_awesome),
      label: const Text('المساعد الذكي'),
    );
  }
}

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});
  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final _c = TextEditingController();
  final List<Map<String, String>> _msgs = [];
  List<String> _interests = [];
  String _ctx = '';
  bool _loading = true;
  bool _busy = false;
  int? _remaining;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _sb
          .from('ai_chats')
          .select('role, content')
          .eq('user_id', _me)
          .order('created_at', ascending: false)
          .limit(30);
      final p = await _sb
          .from('profiles')
          .select('interests')
          .eq('id', _me)
          .maybeSingle();
      final list = List<Map<String, dynamic>>.from(r)
          .reversed
          .map<Map<String, String>>(
            (m) => {'role': '${m['role']}', 'text': '${m['content']}'},
          )
          .toList();
      if (!mounted) return;
      setState(() {
        _msgs
          ..clear()
          ..addAll(list);
        _interests =
            ((p?['interests'] as List?) ?? []).map((e) => '$e').toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _msgs.add({'role': 'error', 'text': 'تعذّر تحميل السجل: ${_msgOf(e)}'});
        _loading = false;
      });
    }
  }

  Future<void> _save(String role, String text) async {
    try {
      await _sb.from('ai_chats').insert({'role': role, 'content': text});
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _call(List<Map<String, String>> hist) async {
    final r = await _sb.functions.invoke(
      'ai-assistant',
      body: {'messages': hist, 'interests': _interests, 'context': _ctx},
    );
    final d = r.data;
    if (d is Map && d['reply'] != null) return Map<String, dynamic>.from(d);
    throw 'رد غير متوقع من المساعد';
  }

  Future<void> _send(String text) async {
    final t = text.trim();
    if (t.isEmpty || _busy) return;
    _c.clear();
    setState(() {
      _msgs.add({'role': 'user', 'text': t});
      _busy = true;
    });
    _save('user', t);
    try {
      final all = _msgs.where((m) => m['role'] != 'error').toList();
      final hist = all.length > 10 ? all.sublist(all.length - 10) : all;
      final res = await _call(hist);
      final reply = cleanMd('${res['reply']}');
      if (!mounted) return;
      setState(() {
        _msgs.add({'role': 'model', 'text': reply});
        if (res['remaining'] is int) _remaining = res['remaining'] as int;
        _busy = false;
      });
      _save('model', reply);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _msgs.add({'role': 'error', 'text': _msgOf(e)});
        _busy = false;
      });
    }
  }

  Future<void> _pickAsset() async {
    try {
      final r = await _sb
          .from('assets')
          .select('title, description, price, category')
          .order('created_at', ascending: false)
          .limit(30);
      final items = List<Map<String, dynamic>>.from(r);
      if (!mounted) return;
      if (items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لا توجد أصول لتقييمها بعد')),
        );
        return;
      }
      final a = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        builder: (c) => SafeArea(
          child: ListView(
            children: [
              const ListTile(title: Text('اختر أصلاً لتقييمه')),
              ...items.map(
                (x) => ListTile(
                  title: Text('${x['title']}'),
                  subtitle: Text('${x['category'] ?? ''} • \$${x['price']}'),
                  onTap: () => Navigator.pop(c, x),
                ),
              ),
            ],
          ),
        ),
      );
      if (a == null) return;
      _ctx = 'العنوان: ${a['title']}\n'
          'التصنيف: ${a['category'] ?? 'غير محدد'}\n'
          'السعر: ${a['price']} دولار\n'
          'الوصف: ${a['description'] ?? ''}';
      await _send(
        'قيّم الأصل المذكور في السياق: هل سعره معقول؟ ما المخاطر المحتملة؟ وما الأسئلة التي يجب أن أسألها للبائع قبل الشراء؟ أعطني تقييماً من 10 مع تبرير مختصر.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _msgs.add({'role': 'error', 'text': _msgOf(e)}));
    }
  }

  Future<void> _clear() async {
    try {
      await _sb.from('ai_chats').delete().eq('user_id', _me);
    } catch (_) {}
    if (mounted) {
      setState(() {
        _msgs.clear();
        _ctx = '';
      });
    }
  }

  Widget _bubble(String text, String role, ColorScheme cs) {
    final mine = role == 'user';
    final isErr = role == 'error';
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isErr
              ? Colors.red.shade50
              : mine
                  ? cs.primaryContainer
                  : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(14),
        ),
        child: SelectableText(
          text,
          style: TextStyle(
            height: 1.5,
            color: isErr ? Colors.red.shade900 : null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget list;
    if (_loading) {
      list = const Center(child: CircularProgressIndicator());
    } else if (_msgs.isEmpty && !_busy) {
      list = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome, size: 48),
              SizedBox(height: 12),
              Text(
                'مرحباً! أنا مساعدك في عالم الأصول الرقمية.\nاسألني عن الاتجاهات، أو الأصول المناسبة لك، أو مخاطر صفقة، أو تسعير أصلك.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    } else {
      list = ListView.builder(
        reverse: true,
        padding: const EdgeInsets.all(12),
        itemCount: _msgs.length + (_busy ? 1 : 0),
        itemBuilder: (c, i) {
          if (_busy && i == 0) return _bubble('يفكّر...', 'model', cs);
          final idx = _msgs.length - 1 - (i - (_busy ? 1 : 0));
          final m = _msgs[idx];
          return _bubble(m['text'] ?? '', m['role'] ?? 'model', cs);
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('المساعد الذكي'),
        actions: [
          IconButton(
            tooltip: 'مسح المحادثة',
            icon: const Icon(Icons.delete_outline),
            onPressed: _msgs.isEmpty ? null : _clear,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.amber.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              'المساعد استرشادي ولا يقدّم نصيحة مالية أو قانونية. تحقق بنفسك قبل أي صفقة.'
              '${_remaining == null ? '' : '  •  متبقٍ لك اليوم: $_remaining'}',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Expanded(child: list),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    avatar: const Icon(Icons.fact_check_outlined, size: 18),
                    label: const Text('قيّم أصلاً من السوق'),
                    onPressed: _busy ? null : _pickAsset,
                  ),
                ),
                ..._quick.map(
                  (q) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(
                      label: Text(q[0]),
                      onPressed: _busy ? null : () => _send(q[1]),
                    ),
                  ),
                ),
              ],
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
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'اسأل المساعد...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _busy ? null : () => _send(_c.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
