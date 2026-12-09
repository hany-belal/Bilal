import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as io;

const ink = Color(0xFF101B24);
const green = Color(0xFF38D9A9);
const muted = Color(0xFF91A0AA);

void main() => runApp(const BilalHanyApp());

class BilalHanyApp extends StatelessWidget {
  const BilalHanyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Bilal Hany',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: Brightness.dark),
      appBarTheme: const AppBarTheme(backgroundColor: ink),
    ),
    home: const AuthScreen(),
  );
}

class Api {
  static String base = '';
  static String token = '';
  static Map<String, dynamic> me = {};

  static Uri uri(String path) => Uri.parse('${base.replaceAll(RegExp(r'/+$'), '')}$path');

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final response = await http.post(uri(path), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 25));
    final data = _decode(response);
    if (response.statusCode < 200 || response.statusCode >= 300) throw Exception(data['error'] ?? 'حصل خطأ في الاتصال.');
    return data;
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final response = await http.get(uri(path), headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 25));
    final data = _decode(response);
    if (response.statusCode < 200 || response.statusCode >= 300) throw Exception(data['error'] ?? 'حصل خطأ في الاتصال.');
    return data;
  }

  static Map<String, dynamic> _decode(http.Response response) {
    try { return Map<String, dynamic>.from(jsonDecode(response.body) as Map); }
    catch (_) { return {'error': 'رد غير مفهوم من السيرفر (HTTP ${response.statusCode}).'}; }
  }
}

String errorText(Object e) => e.toString().replaceFirst('Exception: ', '');

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final url = TextEditingController(text: const String.fromEnvironment('API_BASE_URL', defaultValue: 'https://bilal-hany-api-production.up.railway.app'));
  final username = TextEditingController();
  final password = TextEditingController();
  bool register = false, busy = false, hidePassword = true;
  String? error;

  @override
  void dispose() { url.dispose(); username.dispose(); password.dispose(); super.dispose(); }

  Future<void> submit() async {
    final base = url.text.trim().replaceAll(RegExp(r'\s+'), '').replaceAll(RegExp(r'/+
    if (!base.startsWith('https://') && !base.startsWith('http://')) {
      setState(() => error = 'رابط السيرفر لازم يبدأ بـ https://، مثال: https://bilal-hany-api-production.up.railway.app');
      return;
    }
    if (username.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => error = 'اكتب اسم المستخدم وكلمة المرور.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      Api.base = base;
      final result = await Api.post(register ? '/api/auth/register' : '/api/auth/login', {
        'username': username.text.trim(), 'password': password.text
      });
      Api.token = result['token'] as String;
      Api.me = Map<String, dynamic>.from(result['user'] as Map);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const InboxScreen()));
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CircleAvatar(radius: 36, backgroundColor: green, child: Icon(Icons.forum_rounded, color: ink, size: 34)),
          const SizedBox(height: 18),
          const Text('Bilal Hany', textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('مراسلاتك الخاصة، بحسابك الحقيقي', textAlign: TextAlign.center, style: TextStyle(color: muted)),
          const SizedBox(height: 30),
          TextField(controller: url, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'رابط السيرفر', hintText: 'https://bilal-hany-api-production.up.railway.app', prefixIcon: Icon(Icons.dns_outlined), border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: username, autocorrect: false, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'اسم المستخدم', hintText: 'bilal_123', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: password, obscureText: hidePassword, onSubmitted: (_) => submit(), decoration: InputDecoration(labelText: 'كلمة المرور', prefixIcon: const Icon(Icons.lock_outline), border: const OutlineInputBorder(), suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword), icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)))),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : submit, style: FilledButton.styleFrom(backgroundColor: green, foregroundColor: ink, padding: const EdgeInsets.all(16)), child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(register ? 'إنشاء حساب جديد' : 'تسجيل الدخول', style: const TextStyle(fontWeight: FontWeight.bold))),
          TextButton(onPressed: busy ? null : () => setState(() { register = !register; error = null; }), child: Text(register ? 'عندك حساب؟ سجّل دخولك' : 'أول مرة؟ اعمل حساب جديد')),
          const SizedBox(height: 8),
          const Text('اسم المستخدم من 3 إلى 24 حرفًا إنجليزيًا أو رقمًا أو _. كلمة المرور 8 أحرف على الأقل.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
        ],
      )),
    ))),
  );
}

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  List<Map<String, dynamic>> users = [];
  final search = TextEditingController();
  bool busy = true;
  String? error;

  @override
  void initState() { super.initState(); loadUsers(); search.addListener(() => loadUsers(silent: true)); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadUsers({bool silent = false}) async {
    if (!silent && mounted) setState(() { busy = true; error = null; });
    try {
      final result = await Api.get('/api/users?q=${Uri.encodeQueryComponent(search.text.trim())}');
      if (mounted) setState(() { users = List<Map<String, dynamic>>.from((result['users'] as List).map((e) => Map<String, dynamic>.from(e as Map))); busy = false; error = null; });
    } catch (e) {
      if (mounted) setState(() { busy = false; error = errorText(e); });
    }
  }

  void logout() {
    Api.token = ''; Api.me = {};
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Row(children: [CircleAvatar(backgroundColor: green, radius: 17, child: Icon(Icons.chat_bubble_rounded, color: ink, size: 18)), SizedBox(width: 10), Text('Bilal Hany', style: TextStyle(fontWeight: FontWeight.w800))]),
      actions: [IconButton(tooltip: 'تسجيل الخروج', onPressed: logout, icon: const Icon(Icons.logout_rounded))],
    ),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 12, 18, 16), child: Container(
        width: double.infinity, padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1D3A3A), Color(0xFF182B36)]), borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('YOUR SPACE. YOUR PEOPLE.', style: TextStyle(color: green, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('أهلاً ${Api.me['username'] ?? ''} 👋', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          const Text('اختار مستخدم عشان تبدأ محادثة خاصة.', style: TextStyle(color: muted)),
        ]),
      )),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: TextField(controller: search, decoration: InputDecoration(hintText: 'ابحث عن مستخدم...', prefixIcon: const Icon(Icons.search, color: muted), filled: true, fillColor: const Color(0xFF17242D), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)))),
      const Padding(padding: EdgeInsets.fromLTRB(20, 22, 20, 10), child: Align(alignment: Alignment.centerRight, child: Text('المستخدمون', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)))),
      if (error != null) Padding(padding: const EdgeInsets.all(16), child: Column(children: [Text(error!, style: const TextStyle(color: Colors.redAccent)), TextButton(onPressed: loadUsers, child: const Text('حاول تاني'))])),
      if (busy) const Expanded(child: Center(child: CircularProgressIndicator(color: green)))
      else if (error == null && users.isEmpty) const Expanded(child: Center(child: Text('مفيش مستخدمين لسه. خلي الطرف التاني يعمل حساب.', style: TextStyle(color: muted), textAlign: TextAlign.center)))
      else Expanded(child: ListView.separated(
        itemCount: users.length, separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
        itemBuilder: (context, i) {
          final user = users[i];
          final name = user['username'] as String? ?? 'user';
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            leading: const CircleAvatar(backgroundColor: Color(0xFF1D3A3A), child: Icon(Icons.person, color: green)),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('ابدأ محادثة خاصة', style: TextStyle(color: muted)),
            trailing: const Icon(Icons.chevron_right, color: green),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(user: user))),
          );
        },
      )),
    ]),
  );
}

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const ChatScreen({super.key, required this.user});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final List<Map<String, dynamic>> messages = [];
  io.Socket? socket;
  bool loading = true, sending = false;
  String? error;

  int get otherId => int.parse(widget.user['id'].toString());

  @override
  void initState() { super.initState(); loadHistory(); connectSocket(); }
  @override
  void dispose() { socket?.dispose(); input.dispose(); scroll.dispose(); super.dispose(); }

  Future<void> loadHistory() async {
    try {
      final result = await Api.get('/api/messages/$otherId');
      if (!mounted) return;
      setState(() {
        messages
          ..clear()
          ..addAll(List<Map<String, dynamic>>.from((result['messages'] as List).map((raw) {
            final m = Map<String, dynamic>.from(raw as Map);
            return {'id': m['id'], 'text': m['body'], 'senderId': m['sender_id'], 'senderUsername': m['sender_username'], 'createdAt': m['created_at']};
          })));
        loading = false;
      });
      jumpToBottom();
    } catch (e) { if (mounted) setState(() { loading = false; error = errorText(e); }); }
  }

  void connectSocket() {
    socket = io.io(Api.base, io.OptionBuilder().setTransports(['websocket']).setAuth({'token': Api.token}).enableReconnection().build());
    socket!.onConnect((_) => socket!.emit('chat:join', {'otherUserId': otherId}));
    socket!.on('chat:message', (raw) {
      if (raw is! Map) return;
      final m = Map<String, dynamic>.from(raw);
      if (m['conversationKey'] != null) {
        final expected = [int.parse(Api.me['id'].toString()), otherId]..sort();
        if (m['conversationKey'].toString() != expected.join(':')) return;
      }
      if (!mounted) return;
      if (!messages.any((old) => old['id'].toString() == m['id'].toString())) {
        setState(() => messages.add({'id': m['id'], 'text': m['text'], 'senderId': m['senderId'], 'senderUsername': m['senderUsername'], 'createdAt': m['createdAt']}));
        jumpToBottom();
      }
    });
    socket!.onConnectError((_) { if (mounted) setState(() => error = 'الاتصال اللحظي بالسيرفر فشل.'); });
  }

  void jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
    });
  }

  void send() {
    final text = input.text.trim();
    if (text.isEmpty || sending || socket?.connected != true) {
      if (socket?.connected != true) setState(() => error = 'لسه بنتصل بالسيرفر، جرّب بعد لحظة.');
      return;
    }
    setState(() { sending = true; error = null; });
    socket!.emitWithAck('chat:send', {'otherUserId': otherId, 'text': text}, ack: (response) {
      if (!mounted) return;
      setState(() {
        sending = false;
        if (response is Map && response['ok'] == true) {
          input.clear();
        } else {
          error = 'الرسالة ما اتبعتتش. اتأكد من اتصال السيرفر.';
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [
      const CircleAvatar(backgroundColor: Color(0xFF1D3A3A), child: Icon(Icons.person, color: green)),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.user['username'] as String? ?? 'User', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const Text('محادثة مباشرة', style: TextStyle(fontSize: 11, color: muted)),
      ]),
    ])),
    body: Column(children: [
      if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 12))),
      Expanded(child: loading ? const Center(child: CircularProgressIndicator(color: green)) : messages.isEmpty
        ? const Center(child: Text('دي بداية المحادثة 👋', style: TextStyle(color: muted)))
        : ListView.builder(
          controller: scroll, padding: const EdgeInsets.all(16), itemCount: messages.length,
          itemBuilder: (_, i) {
            final m = messages[i];
            final mine = m['senderId'].toString() == Api.me['id'].toString();
            return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
              margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              constraints: const BoxConstraints(maxWidth: 300),
              decoration: BoxDecoration(color: mine ? const Color(0xFF1B5748) : const Color(0xFF1B2B35), borderRadius: BorderRadius.circular(17)),
              child: Text(m['text']?.toString() ?? ''),
            ));
          },
        )),
      SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [
        Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), decoration: InputDecoration(hintText: 'اكتب رسالة...', filled: true, fillColor: const Color(0xFF17242D), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)))),
        const SizedBox(width: 8),
        IconButton.filled(onPressed: sending ? null : send, style: IconButton.styleFrom(backgroundColor: green, foregroundColor: ink), icon: const Icon(Icons.arrow_upward_rounded)),
      ]))),
    ]),
  );
}
), '');
    if (!base.startsWith('https://') && !base.startsWith('http://')) {
      setState(() => error = 'اكتب رابط السيرفر كاملًا، مثل https://your-service.onrender.com');
      return;
    }
    if (username.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => error = 'اكتب اسم المستخدم وكلمة المرور.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      Api.base = base;
      final result = await Api.post(register ? '/api/auth/register' : '/api/auth/login', {
        'username': username.text.trim(), 'password': password.text
      });
      Api.token = result['token'] as String;
      Api.me = Map<String, dynamic>.from(result['user'] as Map);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const InboxScreen()));
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CircleAvatar(radius: 36, backgroundColor: green, child: Icon(Icons.forum_rounded, color: ink, size: 34)),
          const SizedBox(height: 18),
          const Text('Bilal Hany', textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('مراسلاتك الخاصة، بحسابك الحقيقي', textAlign: TextAlign.center, style: TextStyle(color: muted)),
          const SizedBox(height: 30),
          TextField(controller: url, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'رابط السيرفر', hintText: 'https://bilal-hany-api-production.up.railway.app', prefixIcon: Icon(Icons.dns_outlined), border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: username, autocorrect: false, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'اسم المستخدم', hintText: 'bilal_123', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: password, obscureText: hidePassword, onSubmitted: (_) => submit(), decoration: InputDecoration(labelText: 'كلمة المرور', prefixIcon: const Icon(Icons.lock_outline), border: const OutlineInputBorder(), suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword), icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)))),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : submit, style: FilledButton.styleFrom(backgroundColor: green, foregroundColor: ink, padding: const EdgeInsets.all(16)), child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(register ? 'إنشاء حساب جديد' : 'تسجيل الدخول', style: const TextStyle(fontWeight: FontWeight.bold))),
          TextButton(onPressed: busy ? null : () => setState(() { register = !register; error = null; }), child: Text(register ? 'عندك حساب؟ سجّل دخولك' : 'أول مرة؟ اعمل حساب جديد')),
          const SizedBox(height: 8),
          const Text('اسم المستخدم من 3 إلى 24 حرفًا إنجليزيًا أو رقمًا أو _. كلمة المرور 8 أحرف على الأقل.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
        ],
      )),
    ))),
  );
}

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  List<Map<String, dynamic>> users = [];
  final search = TextEditingController();
  bool busy = true;
  String? error;

  @override
  void initState() { super.initState(); loadUsers(); search.addListener(() => loadUsers(silent: true)); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadUsers({bool silent = false}) async {
    if (!silent && mounted) setState(() { busy = true; error = null; });
    try {
      final result = await Api.get('/api/users?q=${Uri.encodeQueryComponent(search.text.trim())}');
      if (mounted) setState(() { users = List<Map<String, dynamic>>.from((result['users'] as List).map((e) => Map<String, dynamic>.from(e as Map))); busy = false; error = null; });
    } catch (e) {
      if (mounted) setState(() { busy = false; error = errorText(e); });
    }
  }

  void logout() {
    Api.token = ''; Api.me = {};
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Row(children: [CircleAvatar(backgroundColor: green, radius: 17, child: Icon(Icons.chat_bubble_rounded, color: ink, size: 18)), SizedBox(width: 10), Text('Bilal Hany', style: TextStyle(fontWeight: FontWeight.w800))]),
      actions: [IconButton(tooltip: 'تسجيل الخروج', onPressed: logout, icon: const Icon(Icons.logout_rounded))],
    ),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 12, 18, 16), child: Container(
        width: double.infinity, padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1D3A3A), Color(0xFF182B36)]), borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('YOUR SPACE. YOUR PEOPLE.', style: TextStyle(color: green, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('أهلاً ${Api.me['username'] ?? ''} 👋', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          const Text('اختار مستخدم عشان تبدأ محادثة خاصة.', style: TextStyle(color: muted)),
        ]),
      )),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: TextField(controller: search, decoration: InputDecoration(hintText: 'ابحث عن مستخدم...', prefixIcon: const Icon(Icons.search, color: muted), filled: true, fillColor: const Color(0xFF17242D), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)))),
      const Padding(padding: EdgeInsets.fromLTRB(20, 22, 20, 10), child: Align(alignment: Alignment.centerRight, child: Text('المستخدمون', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)))),
      if (error != null) Padding(padding: const EdgeInsets.all(16), child: Column(children: [Text(error!, style: const TextStyle(color: Colors.redAccent)), TextButton(onPressed: loadUsers, child: const Text('حاول تاني'))])),
      if (busy) const Expanded(child: Center(child: CircularProgressIndicator(color: green)))
      else if (error == null && users.isEmpty) const Expanded(child: Center(child: Text('مفيش مستخدمين لسه. خلي الطرف التاني يعمل حساب.', style: TextStyle(color: muted), textAlign: TextAlign.center)))
      else Expanded(child: ListView.separated(
        itemCount: users.length, separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
        itemBuilder: (context, i) {
          final user = users[i];
          final name = user['username'] as String? ?? 'user';
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            leading: const CircleAvatar(backgroundColor: Color(0xFF1D3A3A), child: Icon(Icons.person, color: green)),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('ابدأ محادثة خاصة', style: TextStyle(color: muted)),
            trailing: const Icon(Icons.chevron_right, color: green),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(user: user))),
          );
        },
      )),
    ]),
  );
}

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const ChatScreen({super.key, required this.user});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final List<Map<String, dynamic>> messages = [];
  io.Socket? socket;
  bool loading = true, sending = false;
  String? error;

  int get otherId => int.parse(widget.user['id'].toString());

  @override
  void initState() { super.initState(); loadHistory(); connectSocket(); }
  @override
  void dispose() { socket?.dispose(); input.dispose(); scroll.dispose(); super.dispose(); }

  Future<void> loadHistory() async {
    try {
      final result = await Api.get('/api/messages/$otherId');
      if (!mounted) return;
      setState(() {
        messages
          ..clear()
          ..addAll(List<Map<String, dynamic>>.from((result['messages'] as List).map((raw) {
            final m = Map<String, dynamic>.from(raw as Map);
            return {'id': m['id'], 'text': m['body'], 'senderId': m['sender_id'], 'senderUsername': m['sender_username'], 'createdAt': m['created_at']};
          })));
        loading = false;
      });
      jumpToBottom();
    } catch (e) { if (mounted) setState(() { loading = false; error = errorText(e); }); }
  }

  void connectSocket() {
    socket = io.io(Api.base, io.OptionBuilder().setTransports(['websocket']).setAuth({'token': Api.token}).enableReconnection().build());
    socket!.onConnect((_) => socket!.emit('chat:join', {'otherUserId': otherId}));
    socket!.on('chat:message', (raw) {
      if (raw is! Map) return;
      final m = Map<String, dynamic>.from(raw);
      if (m['conversationKey'] != null) {
        final expected = [int.parse(Api.me['id'].toString()), otherId]..sort();
        if (m['conversationKey'].toString() != expected.join(':')) return;
      }
      if (!mounted) return;
      if (!messages.any((old) => old['id'].toString() == m['id'].toString())) {
        setState(() => messages.add({'id': m['id'], 'text': m['text'], 'senderId': m['senderId'], 'senderUsername': m['senderUsername'], 'createdAt': m['createdAt']}));
        jumpToBottom();
      }
    });
    socket!.onConnectError((_) { if (mounted) setState(() => error = 'الاتصال اللحظي بالسيرفر فشل.'); });
  }

  void jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
    });
  }

  void send() {
    final text = input.text.trim();
    if (text.isEmpty || sending || socket?.connected != true) {
      if (socket?.connected != true) setState(() => error = 'لسه بنتصل بالسيرفر، جرّب بعد لحظة.');
      return;
    }
    setState(() { sending = true; error = null; });
    socket!.emitWithAck('chat:send', {'otherUserId': otherId, 'text': text}, ack: (response) {
      if (!mounted) return;
      setState(() {
        sending = false;
        if (response is Map && response['ok'] == true) {
          input.clear();
        } else {
          error = 'الرسالة ما اتبعتتش. اتأكد من اتصال السيرفر.';
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [
      const CircleAvatar(backgroundColor: Color(0xFF1D3A3A), child: Icon(Icons.person, color: green)),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.user['username'] as String? ?? 'User', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const Text('محادثة مباشرة', style: TextStyle(fontSize: 11, color: muted)),
      ]),
    ])),
    body: Column(children: [
      if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 12))),
      Expanded(child: loading ? const Center(child: CircularProgressIndicator(color: green)) : messages.isEmpty
        ? const Center(child: Text('دي بداية المحادثة 👋', style: TextStyle(color: muted)))
        : ListView.builder(
          controller: scroll, padding: const EdgeInsets.all(16), itemCount: messages.length,
          itemBuilder: (_, i) {
            final m = messages[i];
            final mine = m['senderId'].toString() == Api.me['id'].toString();
            return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
              margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              constraints: const BoxConstraints(maxWidth: 300),
              decoration: BoxDecoration(color: mine ? const Color(0xFF1B5748) : const Color(0xFF1B2B35), borderRadius: BorderRadius.circular(17)),
              child: Text(m['text']?.toString() ?? ''),
            ));
          },
        )),
      SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [
        Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), decoration: InputDecoration(hintText: 'اكتب رسالة...', filled: true, fillColor: const Color(0xFF17242D), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)))),
        const SizedBox(width: 8),
        IconButton.filled(onPressed: sending ? null : send, style: IconButton.styleFrom(backgroundColor: green, foregroundColor: ink), icon: const Icon(Icons.arrow_upward_rounded)),
      ]))),
    ]),
  );
}
