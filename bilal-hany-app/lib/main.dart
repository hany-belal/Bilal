import 'package:flutter/material.dart';

void main() => runApp(const BilalHanyApp());

const ink = Color(0xFF101B24);
const green = Color(0xFF38D9A9);
const muted = Color(0xFF91A0AA);

class BilalHanyApp extends StatelessWidget {
  const BilalHanyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bilal Hany',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: ink,
        colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: Brightness.dark),
        fontFamily: 'Roboto',
      ),
      home: const InboxScreen(),
    );
  }
}

class ChatPreview {
  final String name, message, time, initials;
  final int unread;
  final Color color;
  const ChatPreview(this.name, this.message, this.time, this.initials, this.unread, this.color);
}

const chats = <ChatPreview>[
  ChatPreview('Mariam', 'تمام، هشوفك بكرة 👋', 'الآن', 'M', 2, Color(0xFF8B7CFF)),
  ChatPreview('Ahmed Samir', 'بعتلك الصور', '12:42', 'A', 0, Color(0xFFFFB86B)),
  ChatPreview('Family group', 'ماما: متتأخرش ❤️', '11:18', 'F', 4, Color(0xFFFF7B8A)),
  ChatPreview('Omar', 'Voice message · 0:18', 'أمس', 'O', 0, Color(0xFF4DB6AC)),
  ChatPreview('Nour', 'تصبح على خير ✨', 'أمس', 'N', 0, Color(0xFF6EA8FE)),
];

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  int tab = 0;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = chats.where((c) => c.name.toLowerCase().contains(query.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ink,
        titleSpacing: 20,
        title: const Row(children: [
          CircleAvatar(backgroundColor: green, radius: 17, child: Icon(Icons.chat_bubble_rounded, color: ink, size: 18)),
          SizedBox(width: 10),
          Text('Bilal Hany', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.5)),
        ]),
        actions: [
          IconButton(onPressed: () => _info(context, 'البحث', 'اكتب اسم جهة الاتصال في مربع البحث.'), icon: const Icon(Icons.search_rounded)),
          IconButton(onPressed: () => _info(context, 'الملف الشخصي', 'إعدادات الحساب هتتضاف في المرحلة القادمة.'), icon: const Icon(Icons.more_vert_rounded)),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1D3A3A), Color(0xFF182B36)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: .07)),
            ),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('YOUR SPACE. YOUR PEOPLE.', style: TextStyle(color: green, fontSize: 10, letterSpacing: 1.6, fontWeight: FontWeight.w800)),
                const SizedBox(height: 9),
                const Text('كل كلامك،\nفي مكان واحد.', style: TextStyle(fontSize: 23, height: 1.2, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text('أهلاً بيك في Bilal Hany', style: TextStyle(color: Colors.white.withValues(alpha: .65), fontSize: 12)),
              ])),
              Container(width: 62, height: 62, decoration: BoxDecoration(color: green.withValues(alpha: .12), shape: BoxShape.circle), child: const Icon(Icons.forum_rounded, color: green, size: 31)),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              hintText: 'دور على محادثة...',
              hintStyle: const TextStyle(color: muted),
              prefixIcon: const Icon(Icons.search_rounded, color: muted),
              filled: true, fillColor: const Color(0xFF17242D),
              contentPadding: const EdgeInsets.symmetric(vertical: 2),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
          child: Row(children: [
            const Expanded(child: Text('المحادثات', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
            Text('${filtered.length} chats', style: const TextStyle(color: muted, fontSize: 12)),
          ]),
        ),
        Expanded(child: filtered.isEmpty
          ? const Center(child: Text('مفيش محادثات بالاسم ده', style: TextStyle(color: muted)))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 3),
              itemBuilder: (context, i) {
                final c = filtered[i];
                return ListTile(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(chat: c))),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  leading: CircleAvatar(radius: 25, backgroundColor: c.color.withValues(alpha: .18), child: Text(c.initials, style: TextStyle(color: c.color, fontWeight: FontWeight.w800, fontSize: 17))),
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text(c.message, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 12))),
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(c.time, style: TextStyle(color: c.unread > 0 ? green : muted, fontSize: 10)),
                    if (c.unread > 0) ...[
                      const SizedBox(height: 7),
                      Container(padding: const EdgeInsets.all(5), decoration: const BoxDecoration(color: green, shape: BoxShape.circle), child: Text('${c.unread}', style: const TextStyle(color: ink, fontSize: 9, fontWeight: FontWeight.w900))),
                    ],
                  ]),
                );
              },
            )),
      ]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF121F28),
        indicatorColor: green.withValues(alpha: .15),
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() {
          tab = v;
          if (v != 0) _info(context, v == 1 ? 'المكالمات' : 'الإعدادات', 'القسم ده هيتبني في المرحلة القادمة.');
        }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded, color: green), label: 'الشات'),
          NavigationDestination(icon: Icon(Icons.call_outlined), selectedIcon: Icon(Icons.call_rounded, color: green), label: 'المكالمات'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded, color: green), label: 'الإعدادات'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: green,
        foregroundColor: ink,
        onPressed: () => _info(context, 'محادثة جديدة', 'البحث عن المستخدمين وتسجيل الحسابات هيتوصلوا بالسيرفر لاحقًا.'),
        child: const Icon(Icons.edit_rounded),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final ChatPreview chat;
  const ChatScreen({super.key, required this.chat});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final controller = TextEditingController();
  final messages = <String>['أهلاً بيك في Bilal Hany 👋', 'دي نسخة تجريبية من واجهة الشات.'];
  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [
      CircleAvatar(backgroundColor: widget.chat.color.withValues(alpha: .2), child: Text(widget.chat.initials, style: TextStyle(color: widget.chat.color))),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.chat.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const Text('واجهة تجريبية', style: TextStyle(fontSize: 11, color: muted)),
      ]),
    ])),
    body: Column(children: [
      Expanded(child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: messages.length,
        itemBuilder: (_, i) => Align(
          alignment: i.isEven ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            constraints: const BoxConstraints(maxWidth: 290),
            decoration: BoxDecoration(color: i.isEven ? const Color(0xFF1B2B35) : const Color(0xFF1B5748), borderRadius: BorderRadius.circular(17)),
            child: Text(messages[i]),
          ),
        ),
      )),
      SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [
        Expanded(child: TextField(controller: controller, decoration: InputDecoration(hintText: 'اكتب رسالة...', filled: true, fillColor: const Color(0xFF17242D), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)))),
        const SizedBox(width: 8),
        IconButton.filled(onPressed: () {
          final text = controller.text.trim();
          if (text.isEmpty) return;
          setState(() => messages.add(text));
          controller.clear();
        }, style: IconButton.styleFrom(backgroundColor: green, foregroundColor: ink), icon: const Icon(Icons.arrow_upward_rounded)),
      ]))),
    ]),
  );
}

void _info(BuildContext context, String title, String message) {
  showDialog<void>(context: context, builder: (_) => AlertDialog(
    backgroundColor: const Color(0xFF1B2B35),
    title: Text(title),
    content: Text(message),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('تمام'))],
  ));
}
