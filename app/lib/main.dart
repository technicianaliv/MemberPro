import 'package:flutter/material.dart';
import 'api_service.dart';

const navy = Color(0xFF111329);
const navy2 = Color(0xFF1B1D3B);
const purple = Color(0xFF8065F6);
const violet = Color(0xFFB39CFF);
const page = Color(0xFF0D0F20);

void main() => runApp(const MemberPro());

class MemberPro extends StatelessWidget {
  const MemberPro({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: purple, brightness: Brightness.dark);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MemberPro',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme,
        scaffoldBackgroundColor: page,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(backgroundColor: page, foregroundColor: Colors.white),
        cardTheme: CardThemeData(color: navy2, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: navy2,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.white.withValues(alpha: .07))),
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  bool loggedIn = false;
  bool loading = false;
  String username = '';
  String notice = '';
  List<dynamic> plans = [];
  List<dynamic> orders = [];

  @override
  void initState() { super.initState(); _refresh(); }

  Future<void> _refresh() async {
    final token = await ApiService.token;
    if (!mounted) return;
    setState(() => loggedIn = token != null);
    try {
      final p = await ApiService.request('/plans', auth: false);
      if (mounted) setState(() => plans = List<dynamic>.from(p));
    } catch (_) {}
    if (token != null) await _loadOrders();
  }

  Future<void> _loadOrders() async {
    try {
      final data = await ApiService.request('/subscriptions/mine');
      if (mounted) setState(() => orders = List<dynamic>.from(data));
    } catch (_) {}
  }

  Future<void> _auth() async {
    final result = await showDialog<Map<String, String>>(context: context, builder: (_) => const AuthDialog());
    if (result == null) return;
    setState(() => loading = true);
    try {
      await ApiService.login(result['username']!, result['password']!);
      if (!mounted) return;
      setState(() { loggedIn = true; username = result['username']!; notice = 'با موفقیت وارد شدید'; });
      await _loadOrders();
    } catch (e) {
      if (mounted) setState(() => notice = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> _subscribe(int id) async {
    if (!loggedIn) { await _auth(); if (!loggedIn) return; }
    try {
      final result = await ApiService.request('/subscriptions?plan_id=$id', method: 'POST');
      setState(() => notice = result['message'] ?? 'درخواست ثبت شد');
      await _loadOrders();
    } catch (e) { setState(() => notice = e.toString().replaceFirst('Exception: ', '')); }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    setState(() { loggedIn = false; username = ''; orders = []; tab = 0; notice = 'از حساب خارج شدید'; });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(loggedIn: loggedIn, plans: plans, notice: notice, onLogin: _auth, onStore: () => setState(() => tab = 1), onSubscribe: _subscribe),
      StoreTab(plans: plans, onSubscribe: _subscribe),
      OrdersTab(loggedIn: loggedIn, orders: orders, onLogin: _auth, onRefresh: _loadOrders),
      ProfileTab(loggedIn: loggedIn, username: username, onLogin: _auth, onLogout: _logout),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        backgroundColor: navy,
        indicatorColor: purple.withValues(alpha: .25),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.storefront_rounded), label: 'فروشگاه'),
          NavigationDestination(icon: Icon(Icons.receipt_long_rounded), label: 'سفارش‌ها'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'پروفایل'),
        ],
      ),
      floatingActionButton: loading ? const FloatingActionButton(onPressed: null, child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))) : null,
    );
  }
}

class PageTitle extends StatelessWidget {
  final String title; final String subtitle;
  const PageTitle(this.title, this.subtitle, {super.key});
  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5), Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: .58), fontSize: 13)),
    ]),
  );
}

class HomeTab extends StatelessWidget {
  final bool loggedIn; final List<dynamic> plans; final String notice;
  final VoidCallback onLogin, onStore; final Future<void> Function(int) onSubscribe;
  const HomeTab({super.key, required this.loggedIn, required this.plans, required this.notice, required this.onLogin, required this.onStore, required this.onSubscribe});
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.only(bottom: 20), children: [
    Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF343064), Color(0xFF171A36), navy]), borderRadius: BorderRadius.vertical(bottom: Radius.circular(30))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Container(width: 42, height: 42, decoration: BoxDecoration(color: purple.withValues(alpha: .22), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.auto_awesome_rounded, color: violet)), const SizedBox(width: 11), const Text('MemberPro', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)), const Spacer(), IconButton(onPressed: onLogin, icon: const Icon(Icons.account_circle_outlined, size: 29))]),
        const SizedBox(height: 22), const Text('خدمات دیجیتال،\nهوشمند و ساده', style: TextStyle(fontSize: 27, height: 1.35, fontWeight: FontWeight.w800)),
        const SizedBox(height: 9), Text('مدیریت خدمات و سفارش‌ها در یک فضای یکپارچه', style: TextStyle(color: Colors.white.withValues(alpha: .68))),
        const SizedBox(height: 22), Row(children: [Expanded(child: FilledButton.icon(onPressed: onStore, icon: const Icon(Icons.explore_rounded), label: const Text('مشاهده فروشگاه'), style: FilledButton.styleFrom(backgroundColor: purple, padding: const EdgeInsets.symmetric(vertical: 14)))), const SizedBox(width: 10), OutlinedButton(onPressed: onLogin, style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: BorderSide(color: Colors.white.withValues(alpha: .25)), padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16)), child: Text(loggedIn ? 'حساب من' : 'ورود'))]),
      ]),
    ),
    if (notice.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 0), child: _Notice(notice)),
    Padding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 10), child: Row(children: [const Text('دسته‌بندی خدمات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const Spacer(), TextButton(onPressed: onStore, child: const Text('همه خدمات'))])),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, childAspectRatio: 1.72, crossAxisSpacing: 11, mainAxisSpacing: 11, children: const [
      CategoryTile('تولید محتوا', 'طراحی و ایده‌پردازی', Icons.draw_rounded, Color(0xFF8B6CF6)),
      CategoryTile('مدیریت شبکه‌ها', 'برنامه‌ریزی و انتشار', Icons.calendar_month_rounded, Color(0xFF4F8CEB)),
      CategoryTile('طراحی گرافیک', 'پست، استوری و هویت بصری', Icons.palette_rounded, Color(0xFFE18BBD)),
      CategoryTile('مشاوره دیجیتال', 'تحلیل و راهبرد رشد', Icons.insights_rounded, Color(0xFF35B9A1)),
    ])),
    Padding(padding: const EdgeInsets.fromLTRB(20, 23, 20, 10), child: const Text('پلن‌های عضویت', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
    if (plans.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('برای نمایش پلن‌ها، اتصال سرور را بررسی کنید.', textAlign: TextAlign.center))
    else ...plans.take(3).map((p) => PlanCard(plan: p, onTap: () => onSubscribe(p['id'] as int))),
  ]);
}

class CategoryTile extends StatelessWidget {
  final String title, subtitle; final IconData icon; final Color color;
  const CategoryTile(this.title, this.subtitle, this.icon, this.color, {super.key});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: navy2, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withValues(alpha: .05))), child: Row(children: [Container(width: 43, height: 43, decoration: BoxDecoration(color: color.withValues(alpha: .17), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color)), const SizedBox(width: 10), Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), const SizedBox(height: 4), Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: .52), fontSize: 10))]))]));
}

class StoreTab extends StatelessWidget {
  final List<dynamic> plans; final Future<void> Function(int) onSubscribe;
  const StoreTab({super.key, required this.plans, required this.onSubscribe});
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.only(bottom: 20), children: [
    const PageTitle('فروشگاه', 'خدمات و پلن‌های قابل سفارش'),
    const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Text('دسته‌بندی‌ها', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
    const SizedBox(height: 12),
    const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Column(children: [
      CategoryRow('تولید محتوا و کپشن', 'ایده‌پردازی، تقویم محتوا و نگارش', Icons.edit_note_rounded, Color(0xFF8B6CF6)),
      CategoryRow('طراحی پست و استوری', 'قالب گرافیکی و محتوای بصری', Icons.dashboard_customize_rounded, Color(0xFFE18BBD)),
      CategoryRow('مدیریت شبکه‌های اجتماعی', 'زمان‌بندی و مدیریت انتشار محتوا', Icons.share_rounded, Color(0xFF4F8CEB)),
      CategoryRow('تحلیل و مشاوره', 'بررسی عملکرد و پیشنهاد راهبرد', Icons.query_stats_rounded, Color(0xFF35B9A1)),
    ])),
    const Padding(padding: EdgeInsets.fromLTRB(20, 22, 20, 10), child: Text('پلن‌های عضویت', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
    if (plans.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('فعلاً پلنی دریافت نشده است.')) else ...plans.map((p) => PlanCard(plan: p, onTap: () => onSubscribe(p['id'] as int))),
  ]);
}

class CategoryRow extends StatelessWidget {
  final String title, subtitle; final IconData icon; final Color color;
  const CategoryRow(this.title, this.subtitle, this.icon, this.color, {super.key});
  @override Widget build(BuildContext context) => Card(child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), leading: Container(width: 46, height: 46, decoration: BoxDecoration(color: color.withValues(alpha: .16), borderRadius: BorderRadius.circular(15)), child: Icon(icon, color: color)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white60)), trailing: const Icon(Icons.chevron_left_rounded)));
}

class PlanCard extends StatelessWidget {
  final dynamic plan; final VoidCallback onTap;
  const PlanCard({super.key, required this.plan, required this.onTap});
  @override Widget build(BuildContext context) => Card(margin: const EdgeInsets.fromLTRB(16, 5, 16, 8), child: Padding(padding: const EdgeInsets.all(15), child: Row(children: [Container(width: 44, height: 44, decoration: BoxDecoration(color: purple.withValues(alpha: .17), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.workspace_premium_rounded, color: violet)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${plan['name']}', style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text('${plan['description'] ?? ''} • ${plan['duration_days']} روز', style: const TextStyle(fontSize: 11, color: Colors.white60)), const SizedBox(height: 5), const Text('رایگان', style: TextStyle(color: violet, fontWeight: FontWeight.bold))])), const SizedBox(width: 6), FilledButton(onPressed: onTap, style: FilledButton.styleFrom(backgroundColor: purple), child: const Text('درخواست'))]));
}

class OrdersTab extends StatelessWidget {
  final bool loggedIn; final List<dynamic> orders; final VoidCallback onLogin; final Future<void> Function() onRefresh;
  const OrdersTab({super.key, required this.loggedIn, required this.orders, required this.onLogin, required this.onRefresh});
  @override Widget build(BuildContext context) {
    if (!loggedIn) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.lock_outline_rounded, size: 48, color: violet), const SizedBox(height: 12), const Text('برای مشاهده سفارش‌ها وارد حساب شوید'), const SizedBox(height: 12), FilledButton(onPressed: onLogin, child: const Text('ورود به حساب'))]));
    return RefreshIndicator(onRefresh: onRefresh, child: ListView(padding: const EdgeInsets.only(bottom: 20), children: [const PageTitle('سفارش‌های من', 'وضعیت درخواست‌ها و اشتراک‌های شما'), if (orders.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Column(children: [Icon(Icons.inbox_rounded, size: 54, color: Colors.white30), SizedBox(height: 12), Text('هنوز سفارشی ثبت نکرده‌اید', style: TextStyle(color: Colors.white60))])) else ...orders.map((o) => Card(margin: const EdgeInsets.fromLTRB(16, 5, 16, 8), child: ListTile(leading: const Icon(Icons.receipt_long_rounded, color: violet), title: Text('${o['name']}'), subtitle: Text('${o['created_at'] ?? ''} • رایگان'), trailing: _StatusChip('${o['status']}')))]));
  }
}

class _StatusChip extends StatelessWidget {
  final String status; const _StatusChip(this.status);
  @override Widget build(BuildContext context) { final active = status == 'active'; final rejected = status == 'rejected'; final label = active ? 'فعال' : rejected ? 'رد شده' : 'در انتظار'; final color = active ? Colors.greenAccent : rejected ? Colors.redAccent : Colors.orangeAccent; return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(30)), child: Text(label, style: TextStyle(color: color, fontSize: 11))); }
}

class ProfileTab extends StatelessWidget {
  final bool loggedIn; final String username; final VoidCallback onLogin, onLogout;
  const ProfileTab({super.key, required this.loggedIn, required this.username, required this.onLogin, required this.onLogout});
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.only(bottom: 20), children: [const PageTitle('پروفایل', 'مدیریت حساب کاربری'), Container(margin: const EdgeInsets.symmetric(horizontal: 16), padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF353065), Color(0xFF1B1D3B)]), borderRadius: BorderRadius.circular(22)), child: Row(children: [const CircleAvatar(radius: 27, backgroundColor: Color(0xFF51428E), child: Icon(Icons.person_rounded, size: 30)), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(loggedIn ? (username.isEmpty ? 'حساب MemberPro' : username) : 'مهمان', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)), const SizedBox(height: 4), Text(loggedIn ? 'حساب کاربری شما' : 'برای دسترسی به امکانات وارد شوید', style: const TextStyle(color: Colors.white60, fontSize: 12))])), if (!loggedIn) IconButton(onPressed: onLogin, icon: const Icon(Icons.login_rounded))]),), const SizedBox(height: 18), _ProfileRow(Icons.support_agent_rounded, 'پشتیبانی', 'ثبت و پیگیری تیکت'), _ProfileRow(Icons.card_giftcard_rounded, 'هدایا و کد تخفیف', 'به‌زودی'), _ProfileRow(Icons.settings_rounded, 'تنظیمات', 'تنظیمات حساب و برنامه'), if (loggedIn) Padding(padding: const EdgeInsets.all(18), child: OutlinedButton.icon(onPressed: onLogout, icon: const Icon(Icons.logout_rounded), label: const Text('خروج از حساب'), style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, padding: const EdgeInsets.all(14))))]);
}

class _ProfileRow extends StatelessWidget {
  final IconData icon; final String title, subtitle; const _ProfileRow(this.icon, this.title, this.subtitle);
  @override Widget build(BuildContext context) => Card(margin: const EdgeInsets.fromLTRB(16, 5, 16, 5), child: ListTile(leading: Icon(icon, color: violet), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)), subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white54)), trailing: const Icon(Icons.chevron_left_rounded)));
}

class AuthDialog extends StatefulWidget { const AuthDialog({super.key}); @override State<AuthDialog> createState() => _AuthDialogState(); }
class _AuthDialogState extends State<AuthDialog> {
  final user = TextEditingController(), pass = TextEditingController();
  @override void dispose() { user.dispose(); pass.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => AlertDialog(
    backgroundColor: navy2,
    title: const Text('ورود به MemberPro'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: user, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'نام کاربری دلخواه', prefixIcon: Icon(Icons.person_outline))),
      const SizedBox(height: 12),
      TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'رمز عبور مشترک', prefixIcon: Icon(Icons.lock_outline))),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
      FilledButton(onPressed: () {
        if (user.text.trim().length < 3 || pass.text.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نام کاربری باید حداقل ۳ نویسه باشد.'))); return;
        }
        Navigator.pop(context, {'username': user.text.trim(), 'password': pass.text});
      }, child: const Text('ورود')),
    ],
  );
}

class _Notice extends StatelessWidget { final String text; const _Notice(this.text); @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: purple.withValues(alpha: .13), borderRadius: BorderRadius.circular(14)), child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: violet, fontSize: 12))); }
