import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

const _forest = Color(0xFF173F32);
const _forestDeep = Color(0xFF102E25);
const _cream = Color(0xFFF6F1E5);
const _gold = Color(0xFFC69A45);
const _muted = Color(0xFF78827B);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final configured = _supabaseUrl.startsWith('https://') &&
      _supabaseAnonKey.isNotEmpty;
  if (configured) {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseAnonKey,
    );
  }
  runApp(AngkringanApp(configured: configured));
}

class AngkringanApp extends StatelessWidget {
  const AngkringanApp({required this.configured, super.key});

  final bool configured;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Angkringan Van Java',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _cream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _forest,
          primary: _forest,
          secondary: _gold,
          surface: Colors.white,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: _cream,
          foregroundColor: _forestDeep,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: configured ? const AuthGate() : const ConfigurationScreen(),
    );
  }
}

class ConfigurationScreen extends StatelessWidget {
  const ConfigurationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandMark(),
                SizedBox(height: 22),
                Text(
                  'Aplikasi sedang disiapkan',
                  style: TextStyle(
                    color: _forestDeep,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 10),
                Text(
                  'Build ini belum menerima konfigurasi Supabase QA. '
                  'Tambahkan SUPABASE_QA_URL dan SUPABASE_QA_ANON_KEY '
                  'pada GitHub Actions untuk mengaktifkan login.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 54.0 : 76.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _forest,
        borderRadius: BorderRadius.circular(compact ? 17 : 24),
        border: Border.all(color: _gold, width: 2),
      ),
      child: Icon(
        Icons.local_dining_rounded,
        color: _cream,
        size: compact ? 29 : 42,
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        if (session == null) return const LoginScreen();
        return const ProfileRouter();
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
    } on AuthException catch (error) {
      setState(() => _error = error.message);
    } catch (_) {
      setState(() => _error = 'Tidak dapat masuk. Periksa koneksi lalu coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 18),
                  const Center(child: BrandMark()),
                  const SizedBox(height: 18),
                  const Text(
                    'ANGKRINGAN',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _forest,
                      fontSize: 12,
                      letterSpacing: 4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Van Java',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _forestDeep,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Satu aplikasi untuk dua lapak',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted),
                  ),
                  const SizedBox(height: 28),
                  const Row(
                    children: [
                      Expanded(child: StallPill(name: 'VANJAVA65', place: 'Simpang Bangkal')),
                      SizedBox(width: 10),
                      Expanded(child: StallPill(name: 'ARJUNA85', place: 'Simpang Sebabi')),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Selamat datang kembali',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: _forestDeep,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('Masuk menggunakan akun yang sudah terdaftar.'),
                  const SizedBox(height: 20),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.username],
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                            labelText: 'Email',
                          ),
                          validator: (value) => value == null || !value.contains('@')
                              ? 'Masukkan email yang valid'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _signIn(),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            labelText: 'Password',
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(_obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                            ),
                          ),
                          validator: (value) =>
                              value == null || value.isEmpty ? 'Password wajib diisi' : null,
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: _loading ? null : _signIn,
                      style: FilledButton.styleFrom(
                        backgroundColor: _forest,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Masuk',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Akses lapak mengikuti akun dan penugasan kasir.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StallPill extends StatelessWidget {
  const StallPill({required this.name, required this.place, super.key});

  final String name;
  final String place;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: .45)),
      ),
      child: Column(
        children: [
          Text(name, style: const TextStyle(color: _forest, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(place, style: const TextStyle(color: _muted, fontSize: 11)),
        ],
      ),
    );
  }
}

class ProfileRouter extends StatelessWidget {
  const ProfileRouter({super.key});

  Future<Map<String, dynamic>?> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;
    return Supabase.instance.client
        .from('profiles')
        .select('id, role, full_name, location_id')
        .eq('id', user.id)
        .maybeSingle();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _loadProfile(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingScreen();
        }
        if (snapshot.hasError || snapshot.data == null) {
          return AccessProblemScreen(
            message: snapshot.hasError
                ? 'Profil akun tidak dapat dibaca. Periksa kebijakan akses Supabase.'
                : 'Profil akun belum tersedia. Hubungi Owner.',
          );
        }
        final profile = snapshot.data!;
        final role = profile['role'] as String?;
        if (role == 'owner') return const OwnerDashboard();
        if (role == 'kasir') {
          final locationId = profile['location_id'] as String?;
          if (locationId == null) {
            return const AccessProblemScreen(
              message: 'Akun kasir belum ditugaskan ke lapak. Hubungi Owner.',
            );
          }
          return CashierDashboard(
            locationId: locationId,
            name: profile['full_name'] as String? ?? 'Kasir',
          );
        }
        return const AccessProblemScreen(
          message: 'Role akun tidak dikenali. Akses aplikasi ditolak.',
        );
      },
    );
  }
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator(color: _forest)),
      );
}

class AccessProblemScreen extends StatelessWidget {
  const AccessProblemScreen({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_outlined, size: 52, color: _gold),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Supabase.instance.client.auth.signOut(),
                child: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  late Future<OwnerData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<OwnerData> _load() async {
    final client = Supabase.instance.client;
    final locations = await client.from('locations').select('id,name').order('name');
    final orders = await client
        .from('orders')
        .select('id,total,status,created_at,customer_name,location_id')
        .order('created_at', ascending: false)
        .limit(100);
    return OwnerData(
      locations: List<Map<String, dynamic>>.from(locations),
      orders: List<Map<String, dynamic>>.from(orders),
    );
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Pantauan angkringan',
      subtitle: 'OWNER DASHBOARD',
      onRefresh: _refresh,
      child: FutureBuilder<OwnerData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorPanel(message: 'Data dashboard gagal dimuat: ${snapshot.error}');
          }
          if (!snapshot.hasData) return const LoadingPanel();
          final data = snapshot.data!;
          final activeOrders = data.orders.where((o) => o['status'] != 'cancelled').toList();
          final total = activeOrders.fold<int>(
            0,
            (sum, order) => sum + ((order['total'] as num?)?.toInt() ?? 0),
          );
          final today = DateTime.now();
          final todayOrders = activeOrders.where((order) {
            final date = DateTime.tryParse(order['created_at']?.toString() ?? '');
            return date != null &&
                date.year == today.year &&
                date.month == today.month &&
                date.day == today.day;
          }).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_forest, _forestDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('TOTAL OMZET · 100 PESANAN TERBARU',
                        style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1)),
                    const SizedBox(height: 8),
                    Text(rupiah(total),
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: MiniMetric(label: 'Transaksi hari ini', value: '${todayOrders.length}')),
                        Expanded(child: MiniMetric(label: 'Lapak terpantau', value: '${data.locations.length}')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeading(title: 'Lapak operasional', subtitle: 'Ringkasan akses Owner'),
              const SizedBox(height: 10),
              ...data.locations.map((location) {
                final id = location['id'];
                final count = activeOrders.where((o) => o['location_id'] == id).length;
                final sales = activeOrders
                    .where((o) => o['location_id'] == id)
                    .fold<int>(0, (sum, o) => sum + ((o['total'] as num?)?.toInt() ?? 0));
                final name = location['name']?.toString() ?? 'Lapak';
                final isVan = name.toUpperCase().contains('VANJAVA');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: StallCard(
                    name: name,
                    place: isVan ? 'Simpang Bangkal' : 'Simpang Sebabi',
                    sales: rupiah(sales),
                    transactions: count,
                    icon: isVan ? Icons.storefront_rounded : Icons.restaurant_rounded,
                  ),
                );
              }),
              const SizedBox(height: 10),
              const SectionHeading(title: 'Pesanan terbaru', subtitle: 'Data dari Supabase QA'),
              const SizedBox(height: 8),
              if (activeOrders.isEmpty)
                const EmptyPanel(message: 'Belum ada pesanan pada data yang terbaca.')
              else
                ...activeOrders.take(8).map((order) => OrderTile(order: order)),
            ],
          );
        },
      ),
    );
  }
}

class OwnerData {
  const OwnerData({required this.locations, required this.orders});
  final List<Map<String, dynamic>> locations;
  final List<Map<String, dynamic>> orders;
}

class CashierDashboard extends StatefulWidget {
  const CashierDashboard({
    required this.locationId,
    required this.name,
    super.key,
  });

  final String locationId;
  final String name;

  @override
  State<CashierDashboard> createState() => _CashierDashboardState();
}

class _CashierDashboardState extends State<CashierDashboard> {
  late Future<CashierData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<CashierData> _load() async {
    final client = Supabase.instance.client;
    final location = await client
        .from('locations')
        .select('id,name')
        .eq('id', widget.locationId)
        .maybeSingle();
    final orders = await client
        .from('orders')
        .select('id,total,status,created_at,customer_name,location_id')
        .eq('location_id', widget.locationId)
        .order('created_at', ascending: false)
        .limit(50);
    return CashierData(
      location: location,
      orders: List<Map<String, dynamic>>.from(orders),
    );
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Halo, ${widget.name}',
      subtitle: 'DASHBOARD KASIR',
      onRefresh: _refresh,
      child: FutureBuilder<CashierData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorPanel(message: 'Data lapak gagal dimuat: ${snapshot.error}');
          }
          if (!snapshot.hasData) return const LoadingPanel();
          final data = snapshot.data!;
          final locationName = data.location?['name']?.toString() ?? 'Lapak tugas';
          final active = data.orders.where((o) => o['status'] != 'cancelled').toList();
          final today = DateTime.now();
          final todayOrders = active.where((order) {
            final date = DateTime.tryParse(order['created_at']?.toString() ?? '');
            return date != null &&
                date.year == today.year &&
                date.month == today.month &&
                date.day == today.day;
          }).toList();
          final todaySales = todayOrders.fold<int>(
            0,
            (sum, o) => sum + ((o['total'] as num?)?.toInt() ?? 0),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _forest,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('LAPAK AKTIF', style: TextStyle(color: Colors.white70, letterSpacing: 1, fontSize: 11)),
                    const SizedBox(height: 6),
                    Text(locationName,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 16),
                    Text(rupiah(todaySales),
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                    const Text('Omzet dari pesanan hari ini', style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: MetricCard(label: 'Transaksi hari ini', value: '${todayOrders.length}', icon: Icons.receipt_long_rounded)),
                  const SizedBox(width: 10),
                  Expanded(child: MetricCard(label: 'Pesanan terbaca', value: '${active.length}', icon: Icons.shopping_bag_outlined)),
                ],
              ),
              const SizedBox(height: 20),
              const SectionHeading(title: 'Aktivitas pesanan', subtitle: 'Hanya lapak yang ditugaskan'),
              const SizedBox(height: 8),
              if (active.isEmpty)
                const EmptyPanel(message: 'Belum ada pesanan pada lapak ini.')
              else
                ...active.take(10).map((order) => OrderTile(order: order)),
              const SizedBox(height: 16),
              const Text(
                'Akses data tetap dibatasi oleh kebijakan keamanan database.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }
}

class CashierData {
  const CashierData({required this.location, required this.orders});
  final Map<String, dynamic>? location;
  final List<Map<String, dynamic>> orders;
}

class AppShell extends StatelessWidget {
  const AppShell({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.onRefresh,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Future<void> Function() onRefresh;

  Future<void> _logout(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          children: [
            const BrandMark(compact: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(subtitle, style: const TextStyle(fontSize: 9, letterSpacing: 1.3, color: _muted)),
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: _forest,
          onRefresh: onRefresh,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.maxWidth > 700 ? 36.0 : 18.0;
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(horizontal, 10, horizontal, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: child,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({required this.title, required this.subtitle, super.key});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: _forestDeep, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      );
}

class MiniMetric extends StatelessWidget {
  const MiniMetric({required this.label, required this.value, super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      );
}

class MetricCard extends StatelessWidget {
  const MetricCard({required this.label, required this.value, required this.icon, super.key});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _forest.withValues(alpha: .06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _gold),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(color: _forestDeep, fontSize: 22, fontWeight: FontWeight.w900)),
            Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
          ],
        ),
      );
}

class StallCard extends StatelessWidget {
  const StallCard({
    required this.name,
    required this.place,
    required this.sales,
    required this.transactions,
    required this.icon,
    super.key,
  });

  final String name;
  final String place;
  final String sales;
  final int transactions;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _forest.withValues(alpha: .06)),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: _cream, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: _forest),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w900, color: _forestDeep)),
                  Text(place, style: const TextStyle(color: _muted, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text('$transactions transaksi', style: const TextStyle(color: _muted, fontSize: 11)),
                ],
              ),
            ),
            Flexible(
              child: Text(sales, textAlign: TextAlign.end,
                  style: const TextStyle(color: _forest, fontSize: 14, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      );
}

class OrderTile extends StatelessWidget {
  const OrderTile({required this.order, super.key});
  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) {
    final name = order['customer_name']?.toString().trim();
    final created = DateTime.tryParse(order['created_at']?.toString() ?? '');
    final date = created == null ? '-' : DateFormat('dd MMM, HH:mm', 'id_ID').format(created.toLocal());
    final status = order['status']?.toString() ?? 'unknown';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_outlined, color: _gold),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name == null || name.isEmpty ? 'Pelanggan' : name,
                    style: const TextStyle(color: _forestDeep, fontWeight: FontWeight.w800)),
                Text(date, style: const TextStyle(color: _muted, fontSize: 11)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(rupiah((order['total'] as num?)?.toInt() ?? 0),
                  style: const TextStyle(color: _forest, fontWeight: FontWeight.w900, fontSize: 12)),
              Text(statusLabel(status), style: const TextStyle(color: _muted, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

class LoadingPanel extends StatelessWidget {
  const LoadingPanel({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(36),
        child: Center(child: CircularProgressIndicator(color: _forest)),
      );
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({required this.message, super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Text(message, style: const TextStyle(color: Colors.red)),
      );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({required this.message, super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _muted)),
      );
}

String rupiah(int value) => NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);

String statusLabel(String status) {
  switch (status) {
    case 'completed':
      return 'Selesai';
    case 'pending':
      return 'Menunggu';
    case 'processing':
      return 'Diproses';
    case 'cancelled':
      return 'Dibatalkan';
    default:
      return status;
  }
}
