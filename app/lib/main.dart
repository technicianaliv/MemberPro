import 'package:flutter/material.dart';

void main() {
  runApp(const MemberProApp());
}

const Color bg = Color(0xFF101019);
const Color panel = Color(0xFF1D1B24);
const Color purple = Color(0xFFB38CFF);

class MemberProApp extends StatelessWidget {
  const MemberProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MemberPro',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: purple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class MembershipPlan {
  final String name;
  final String duration;
  final String description;
  final List<String> features;
  final bool featured;

  const MembershipPlan({
    required this.name,
    required this.duration,
    required this.description,
    required this.features,
    this.featured = false,
  });
}

const plans = [
  MembershipPlan(
    name: 'ماهانه',
    duration: '۱ ماه',
    description: 'مناسب شروع و استفاده کوتاه‌مدت',
    features: ['دسترسی به خدمات پایه', 'پشتیبانی کاربران', 'تمدید در پایان دوره'],
  ),
  MembershipPlan(
    name: 'سه‌ماهه',
    duration: '۳ ماه',
    description: 'برای استفاده منظم از خدمات',
    featured: true,
    features: ['تمام امکانات پلن ماهانه', 'مدت عضویت بیشتر', 'پشتیبانی کاربران'],
  ),
  MembershipPlan(
    name: 'سالانه',
    duration: '۱۲ ماه',
    description: 'برای عضویت بلندمدت',
    features: ['تمام امکانات پلن‌های دیگر', 'عضویت یک‌ساله', 'پشتیبانی کاربران'],
  ),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homeContent(),
      const PlansPage(),
      const SupportPage(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: bg,
          title: const Text(
            'MemberPro',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          centerTitle: false,
        ),
        body: SafeArea(child: pages[selectedTab]),
        bottomNavigationBar: NavigationBar(
          backgroundColor: panel,
          indicatorColor: purple.withOpacity(.18),
          selectedIndex: selectedTab,
          onDestinationSelected: (value) {
            setState(() => selectedTab = value);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'خانه',
            ),
            NavigationDestination(
              icon: Icon(Icons.workspace_premium_outlined),
              selectedIcon: Icon(Icons.workspace_premium),
              label: 'پلن‌ها',
            ),
            NavigationDestination(
              icon: Icon(Icons.support_agent_outlined),
              selectedIcon: Icon(Icons.support_agent),
              label: 'پشتیبانی',
            ),
          ],
        ),
      ),
    );
  }

  Widget _homeContent() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 24),
        const Icon(Icons.workspace_premium, color: purple, size: 76),
        const SizedBox(height: 18),
        const Text(
          'مدیریت هوشمند عضویت',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Text(
          'اشتراک‌ها و خدمات خود را در یک مکان مدیریت کنید.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withOpacity(.72), fontSize: 15),
        ),
        const SizedBox(height: 34),
        _HomeTile(
          icon: Icons.login,
          title: 'ورود به حساب',
          subtitle: 'اتصال ورود در مرحله بعدی توسعه فعال می‌شود.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AuthPage()),
          ),
        ),
        const SizedBox(height: 14),
        _HomeTile(
          icon: Icons.card_membership,
          title: 'پلن‌های عضویت',
          subtitle: 'مشاهده و بررسی اشتراک‌ها',
          onTap: () => setState(() => selectedTab = 1),
        ),
        const SizedBox(height: 14),
        _HomeTile(
          icon: Icons.support_agent,
          title: 'پشتیبانی',
          subtitle: 'راه‌های ارتباط با پشتیبانی',
          onTap: () => setState(() => selectedTab = 2),
        ),
      ],
    );
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value), behavior: SnackBarBehavior.floating),
    );
  }
}

class _HomeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HomeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: panel,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        leading: Icon(icon, color: purple, size: 29),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}

class PlansPage extends StatelessWidget {
  const PlansPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const SizedBox(height: 8),
        const Text(
          'پلن‌های عضویت',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'پلن مناسب خودت را انتخاب و جزئیات آن را بررسی کن.',
          style: TextStyle(color: Colors.white.withOpacity(.7)),
        ),
        const SizedBox(height: 20),
        ...plans.map((plan) => PlanCard(plan: plan)),
        const SizedBox(height: 14),
        Text(
          'قیمت‌ها و پرداخت آنلاین پس از تنظیم پنل مدیریت و اتصال درگاه نمایش داده می‌شوند.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withOpacity(.55), fontSize: 12),
        ),
      ],
    );
  }
}

class PlanCard extends StatelessWidget {
  final MembershipPlan plan;

  const PlanCard({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: plan.featured ? const Color(0xFF292238) : panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: plan.featured ? purple : Colors.white10,
          width: plan.featured ? 1.5 : 1,
        ),
      ),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (plan.featured)
              const Align(
                alignment: Alignment.centerRight,
                child: Chip(
                  label: Text('پیشنهاد ویژه'),
                  backgroundColor: purple,
                  labelStyle: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                ),
              ),
            Row(
              children: [
                const Icon(Icons.workspace_premium, color: purple, size: 30),
                const SizedBox(width: 10),
                Text(
                  'پلن ${plan.name}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(plan.description, style: TextStyle(color: Colors.white.withOpacity(.7))),
            const SizedBox(height: 14),
            Text(
              plan.duration,
              style: const TextStyle(fontSize: 17, color: purple, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Divider(color: Colors.white12),
            ...plan.features.map(
              (feature) => Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: purple, size: 18),
                    const SizedBox(width: 9),
                    Expanded(child: Text(feature)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: () => _showPlanDialog(context, plan),
                child: const Text('مشاهده جزئیات پلن'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPlanDialog(BuildContext context, MembershipPlan plan) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        title: Text('پلن ${plan.name}'),
        content: Text(
          '${plan.description}\n\nمدت عضویت: ${plan.duration}\n\nقیمت و فعال‌سازی این پلن پس از اتصال پنل مدیریت و درگاه پرداخت در دسترس قرار می‌گیرد.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('متوجه شدم'),
          ),
        ],
      ),
    );
  }
}

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.support_agent, color: purple, size: 68),
            const SizedBox(height: 18),
            const Text(
              'پشتیبانی MemberPro',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'بخش ثبت درخواست و ارتباط با پشتیبانی در مرحله بعدی توسعه اضافه می‌شود.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withOpacity(.7)),
            ),
          ],
        ),
      ),
    );
  }
}


class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool isRegister = false;
  bool obscurePassword = true;
  bool obscureConfirm = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isRegister
            ? 'فرم ثبت‌نام آماده است؛ اتصال به سرور در مرحله بک‌اند انجام می‌شود.'
            : 'فرم ورود آماده است؛ بررسی حساب پس از اتصال بک‌اند فعال می‌شود.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: purple),
      suffixIcon: suffix,
      filled: true,
      fillColor: panel,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.white12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: purple, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('حساب کاربری'), backgroundColor: bg),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.workspace_premium, color: purple, size: 66),
                      const SizedBox(height: 14),
                      Text(
                        isRegister ? 'ساخت حساب MemberPro' : 'خوش آمدی',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isRegister ? 'برای ساخت حساب، اطلاعات زیر را وارد کن.' : 'برای ادامه وارد حساب کاربری‌ات شو.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withOpacity(.68)),
                      ),
                      const SizedBox(height: 28),
                      TextFormField(
                        controller: _usernameController,
                        textInputAction: TextInputAction.next,
                        decoration: _decoration('نام کاربری', Icons.person_outline),
                        validator: (value) {
                          if (value == null || value.trim().length < 3) return 'نام کاربری باید حداقل ۳ حرف باشد.';
                          if (value.contains(' ')) return 'نام کاربری نباید فاصله داشته باشد.';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: obscurePassword,
                        textInputAction: isRegister ? TextInputAction.next : TextInputAction.done,
                        decoration: _decoration(
                          'رمز عبور', Icons.lock_outline,
                          suffix: IconButton(
                            onPressed: () => setState(() => obscurePassword = !obscurePassword),
                            icon: Icon(obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.length < 8) return 'رمز عبور باید حداقل ۸ کاراکتر باشد.';
                          return null;
                        },
                      ),
                      if (isRegister) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _confirmController,
                          obscureText: obscureConfirm,
                          decoration: _decoration(
                            'تکرار رمز عبور', Icons.lock_reset_outlined,
                            suffix: IconButton(
                              onPressed: () => setState(() => obscureConfirm = !obscureConfirm),
                              icon: Icon(obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            ),
                          ),
                          validator: (value) {
                            if (value != _passwordController.text) return 'تکرار رمز عبور مطابقت ندارد.';
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: purple, foregroundColor: Colors.black),
                          onPressed: _submit,
                          child: Text(isRegister ? 'ساخت حساب' : 'ورود به حساب', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: () => setState(() => isRegister = !isRegister),
                        child: Text(isRegister ? 'قبلاً حساب داری؟ ورود' : 'حساب نداری؟ ثبت‌نام کن'),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'نکته: این فرم فعلاً رابط کاربری و اعتبارسنجی اولیه است؛ حساب واقعی پس از اتصال امن به سرور ساخته یا بررسی می‌شود.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(.48)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
