import 'package:flutter/material.dart';
void main() => runApp(const MemberProApp());
class MemberProApp extends StatelessWidget {
  const MemberProApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'MemberPro',
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xFF101018), colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7952D6), brightness: Brightness.dark), useMaterial3: true),
    home: const HomePage());
}
class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('MemberPro')),
    body: ListView(padding: const EdgeInsets.all(20), children: const [
      SizedBox(height: 28), Icon(Icons.workspace_premium, size: 68, color: Color(0xFFB69BFF)),
      SizedBox(height: 16), Text('مدیریت هوشمند عضویت', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      SizedBox(height: 8), Text('اشتراک‌ها و خدمات خود را در یک مکان مدیریت کنید.', textAlign: TextAlign.center),
      SizedBox(height: 28),
      _Tile(icon: Icons.login, title: 'ورود به حساب', subtitle: 'اتصال ورود در مرحله توسعه تکمیل می‌شود.'),
      _Tile(icon: Icons.card_membership, title: 'پلن‌های عضویت', subtitle: 'مشاهده و انتخاب اشتراک‌ها.'),
      _Tile(icon: Icons.support_agent, title: 'پشتیبانی', subtitle: 'ارتباط با پشتیبانی MemberPro.')
    ]));
}
class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.subtitle});
  final IconData icon; final String title; final String subtitle;
  @override
  Widget build(BuildContext context) => Card(margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: Icon(icon, color: const Color(0xFFB69BFF)), title: Text(title), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right)));
}
