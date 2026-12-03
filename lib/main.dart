import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

extension FirstOrNullExtension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

const _url = String.fromEnvironment('SUPABASE_URL');
const _anon = String.fromEnvironment('SUPABASE_ANON_KEY');
const _ink = Color(0xFF191310);
const _wood = Color(0xFF302019);
const _maroon = Color(0xFF702D32);
const _maroonDark = Color(0xFF4C1D24);
const _gold = Color(0xFFC6A15A);
const _paper = Color(0xFFF4EBDD);
const _paper2 = Color(0xFFE9DDCA);
const _muted = Color(0xFF796F65);
const _white = Color(0xFFFFFCF6);

SupabaseClient get db => Supabase.instance.client;
String money(num? value) => NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(value ?? 0);
String dateKey(DateTime value) => DateFormat('yyyy-MM-dd').format(value);
String dateTimeLabel(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  return parsed == null ? '-' : DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(parsed.toLocal());
}
String statusText(String? value) => switch (value) {
  'completed' => 'Selesai', 'pending' => 'Menunggu', 'cancelled' => 'Dibatalkan', _ => value ?? '-'
};
String logoFor(String name) => name.toLowerCase().contains('arjuna') || name.toLowerCase().contains('sebabi')
    ? 'assets/branding/logo-arjuna85.jpg' : 'assets/branding/logo-vanjava65.jpg';
bool isBeverageCategory(Object? category) =>
    category?.toString().trim().toLowerCase() == 'minuman';

String shortBrand(String name) => name.toLowerCase().contains('arjuna') || name.toLowerCase().contains('sebabi') ? 'ARJUNA85' : 'VANJAVA65';
String placeFor(String name) => shortBrand(name) == 'ARJUNA85' ? 'Simpang Sebabi' : 'Simpang Bangkal';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final configured = _url.startsWith('https://') && _anon.isNotEmpty;
  if (configured) {
    await Supabase.initialize(url: _url, publishableKey: _anon);
  }
  runApp(AngkringanApp(configured: configured));
}

class AngkringanApp extends StatelessWidget {
  const AngkringanApp({required this.configured, super.key});
  final bool configured;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Angkringan Nusantara',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: _paper,
      colorScheme: ColorScheme.fromSeed(seedColor: _maroon, primary: _maroon, secondary: _gold, surface: _white),
      fontFamily: 'serif',
      appBarTheme: const AppBarTheme(backgroundColor: _wood, foregroundColor: _paper, elevation: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: _white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _gold.withValues(alpha: .35))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _gold.withValues(alpha: .35))),
      ),
      cardTheme: CardThemeData(color: _white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: _gold.withValues(alpha: .22)))),
    ),
    home: configured ? const AuthGate() : const SetupScreen(),
  );
}

class WayangLine extends StatelessWidget {
  const WayangLine({super.key, this.height = 7});
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Row(children: List.generate(18, (i) => Expanded(child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        color: i.isEven ? _gold : _maroon,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(i.isEven ? 6 : 1), bottomRight: Radius.circular(i.isEven ? 1 : 6)),
      ),
    )))),
  );
}

class JawaPanel extends StatelessWidget {
  const JawaPanel({required this.child, super.key, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [_wood, _ink], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: _gold, width: 1.2),
      boxShadow: [BoxShadow(color: _wood.withValues(alpha: .14), blurRadius: 18, offset: const Offset(0, 8))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      child, const SizedBox(height: 13), const WayangLine(height: 5),
    ]),
  );
}

class AppBrandMark extends StatelessWidget {
  const AppBrandMark({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: _maroonDark,
      borderRadius: BorderRadius.circular(size * .23),
      border: Border.all(color: _gold, width: 2),
      boxShadow: [BoxShadow(color: _wood.withValues(alpha: .18), blurRadius: 16, offset: const Offset(0, 6))],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * .19),
      child: SvgPicture.asset('assets/branding/angkringan-nusantara.svg', fit: BoxFit.contain),
    ),
  );
}

class BrandPair extends StatelessWidget {
  const BrandPair({super.key, this.size = 64, this.selected});
  final double size;
  final String? selected;
  @override
  Widget build(BuildContext context) {
    final names = selected == null ? ['VANJAVA65', 'ARJUNA85'] : [selected!];
    return Row(mainAxisSize: MainAxisSize.min, children: names.map((name) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Container(
        width: size, height: size, padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(shape: BoxShape.circle, color: _ink, border: Border.all(color: _gold, width: 1.6)),
        child: ClipOval(child: Image.asset(logoFor(name), fit: BoxFit.contain, filterQuality: FilterQuality.high)),
      ),
    )).toList());
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: db.auth.onAuthStateChange,
    builder: (context, snapshot) {
      final user = db.auth.currentUser;
      return user == null ? const LoginScreen() : ProfileGate(key: ValueKey(user.id));
    },
  );
}

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        const AppBrandMark(size: 104), const SizedBox(height: 16),
        const BrandPair(size: 43), const SizedBox(height: 14),
        const Text('Konfigurasi aplikasi belum tersedia', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _wood)),
        const SizedBox(height: 10),
        const Text('Build harus menerima kredensial Supabase QA melalui GitHub Actions. Tidak ada koneksi ke database Production.', textAlign: TextAlign.center, style: TextStyle(color: _muted, height: 1.5)),
      ],
    ))),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, hidden = true;
  String? error;
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  Future<void> signIn() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) { setState(() => error = 'Email dan password wajib diisi.'); return; }
    setState(() { busy = true; error = null; });
    try {
      await db.auth.signInWithPassword(email: email.text.trim(), password: password.text);
    } on AuthException catch (e) { setState(() => error = e.message); }
      catch (_) { setState(() => error = 'Tidak dapat masuk. Periksa koneksi internet.'); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 18),
          const Center(child: AppBrandMark(size: 116)),
          const SizedBox(height: 18),
          const Text('ANGKRINGAN', textAlign: TextAlign.center, style: TextStyle(color: _gold, letterSpacing: 4, fontWeight: FontWeight.w900, fontSize: 11)),
          const Text('NUSANTARA', textAlign: TextAlign.center, style: TextStyle(color: _maroonDark, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
          const Text('Warisan rasa, semangat Nusantara', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 13)),
          const SizedBox(height: 25),
          const JawaPanel(child: Column(children: [
            Text('Sugeng Rawuh', style: TextStyle(color: _paper, fontSize: 24, fontWeight: FontWeight.w800)),
            SizedBox(height: 4), Text('Masuk ke ruang operasional angkringan', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ])),
          const SizedBox(height: 18),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.alternate_email))),
          const SizedBox(height: 12),
          TextField(controller: password, obscureText: hidden, onSubmitted: (_) => signIn(), decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => hidden = !hidden), icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 18),
          SizedBox(height: 52, child: FilledButton(
            onPressed: busy ? null : signIn,
            style: FilledButton.styleFrom(backgroundColor: _maroonDark, foregroundColor: _paper, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
            child: busy ? const CircularProgressIndicator(color: _paper) : const Text('MASUK', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.4)),
          )),
          const SizedBox(height: 14),
          const Text('Hak akses mengikuti peran akun dan lapak yang ditugaskan.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 11)),
        ],
      )),
    ))),
  );
}

class ProfileGate extends StatelessWidget {
  const ProfileGate({super.key});
  Future<Map<String, dynamic>?> load() async => db.from('profiles').select('id,role,full_name,location_id').eq('id', db.auth.currentUser!.id).maybeSingle();
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
    future: load(),
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) return const Scaffold(body: Center(child: CircularProgressIndicator(color: _maroon)));
      if (snap.hasError || snap.data == null) return ProblemScreen(message: snap.hasError ? 'Profil tidak bisa dibaca. Pastikan kebijakan akses QA mengizinkan akun ini.' : 'Profil belum tersedia. Hubungi Owner.');
      final profile = snap.data!;
      final role = profile['role']?.toString() ?? '';
      if (role != 'owner' && role != 'kasir') return const ProblemScreen(message: 'Peran akun tidak dikenali.');
      if (role == 'kasir' && profile['location_id'] == null) return const ProblemScreen(message: 'Akun Kasir belum ditugaskan ke lapak. Hubungi Owner.');
      return Workspace(profile: profile);
    },
  );
}

class ProblemScreen extends StatelessWidget {
  const ProblemScreen({required this.message, super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.gpp_bad_outlined, size: 52, color: _maroon),
    const SizedBox(height: 12), Text(message, textAlign: TextAlign.center),
    const SizedBox(height: 18), FilledButton(onPressed: () => db.auth.signOut(), child: const Text('Keluar')),
  ]))));
}

class Workspace extends StatefulWidget {
  const Workspace({required this.profile, super.key});
  final Map<String, dynamic> profile;
  @override
  State<Workspace> createState() => _WorkspaceState();
}
class _WorkspaceState extends State<Workspace> {
  int index = 0;
  List<Map<String, dynamic>> locations = [];
  bool loadingLocations = true;
  String get role => widget.profile['role'].toString();
  bool get owner => role == 'owner';
  String get assigned => widget.profile['location_id']?.toString() ?? '';
  String get name => widget.profile['full_name']?.toString().trim().isNotEmpty == true ? widget.profile['full_name'].toString() : 'Pengguna';
  @override
  void initState() { super.initState(); loadLocations(); }
  Future<void> loadLocations() async {
    try {
      final rows = owner
          ? await db.from('locations').select('id,name').order('name')
          : await db.from('locations').select('id,name').eq('id', assigned);
      if (mounted) setState(() { locations = List<Map<String, dynamic>>.from(rows); loadingLocations = false; });
    } catch (_) { if (mounted) setState(() => loadingLocations = false); }
  }
  List<Widget> get pages => owner ? [
    OwnerHome(locations: locations, onHistory: () => setState(() => index = 5)),
    MenuManager(locations: locations),
    InventoryScreen(owner: true, locations: locations, assignedLocation: assigned),
    ReportsScreen(locations: locations),
    StaffScreen(locations: locations),
    HistoryScreen(owner: true, assignedLocation: assigned),
    AccountScreen(name: name, role: role, assignedLocation: assigned, locations: locations),
  ] : [
    PosScreen(locationId: assigned, locationName: locations.isEmpty ? 'Lapak tugas' : locations.first['name'].toString(), cashierName: name),
    InventoryScreen(owner: false, locations: locations, assignedLocation: assigned),
    HistoryScreen(owner: false, assignedLocation: assigned),
    AccountScreen(name: name, role: role, assignedLocation: assigned, locations: locations),
  ];
  List<NavigationDestination> get destinations => owner ? const [
    NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Ringkasan'),
    NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: 'Menu'),
    NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Stok'),
    NavigationDestination(icon: Icon(Icons.query_stats_outlined), selectedIcon: Icon(Icons.query_stats), label: 'Laporan'),
    NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Tim'),
  ] : const [
    NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: 'Kasir'),
    NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Stok'),
    NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Riwayat'),
    NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Akun'),
  ];
  void select(int next) => setState(() => index = next);
  @override
  Widget build(BuildContext context) {
    if (loadingLocations) return const Scaffold(body: Center(child: CircularProgressIndicator(color: _maroon)));
    final selectedLogo = owner ? null : (locations.isEmpty ? 'VANJAVA65' : shortBrand(locations.first['name'].toString()));
    final currentIndex = owner ? index.clamp(0, 6) : index.clamp(0, 3);
    final shownTitle = owner ? 'Pawon Utama' : shortBrand(locations.isEmpty ? 'VANJAVA65' : locations.first['name'].toString());
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: Row(children: [
          BrandPair(size: 48, selected: selectedLogo),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(owner ? 'PUSAT KENDALI' : 'LAPAK KASIR', style: const TextStyle(fontSize: 9, letterSpacing: 1.5, color: _gold, fontWeight: FontWeight.w900)),
            Text(shownTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _paper)),
          ])),
        ]),
        actions: [
          IconButton(tooltip: 'Muat ulang halaman', onPressed: () => setState(() {}), icon: const Icon(Icons.refresh)),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) { if (value == 'history' && owner) select(5); if (value == 'account') select(owner ? 6 : 3); if (value == 'logout') db.auth.signOut(); },
            itemBuilder: (_) => [
              if (owner) const PopupMenuItem(value: 'history', child: Text('Riwayat pesanan')),
              const PopupMenuItem(value: 'account', child: Text('Profil & akun')),
              const PopupMenuItem(value: 'logout', child: Text('Keluar')),
            ],
          ),
        ],
      ),
      body: Column(children: [
        const WayangLine(height: 5),
        Expanded(child: IndexedStack(index: currentIndex, children: pages)),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index > 4 && owner ? 0 : index,
        height: 68,
        backgroundColor: _wood,
        indicatorColor: _gold.withValues(alpha: .2),
        onDestinationSelected: select,
        destinations: destinations.map((d) => NavigationDestination(
          icon: Icon((d.icon as Icon).icon, color: _paper2),
          selectedIcon: Icon((d.selectedIcon as Icon).icon, color: _gold),
          label: d.label,
        )).toList(),
      ),
    );
  }
}

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, this.subtitle, {super.key});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: _wood)),
    const SizedBox(height: 3), Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
  ]));
}
Widget messageBox(String value, {bool danger = false}) => Container(
  width: double.infinity, padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(color: danger ? const Color(0xFFFFE9E6) : const Color(0xFFEDE4D6), borderRadius: BorderRadius.circular(14)),
  child: Text(value, style: TextStyle(color: danger ? _maroon : _wood, fontSize: 12)),
);
Widget loadingView() => const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(color: _maroon)));
Widget moneyCard(String label, String value, IconData icon) => Container(
  padding: const EdgeInsets.all(15),
  decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _gold.withValues(alpha: .25))),
  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(icon, color: _maroon, size: 22), const SizedBox(height: 10),
    Text(value, style: const TextStyle(fontSize: 20, color: _wood, fontWeight: FontWeight.w900)),
    Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
  ]),
);

class OwnerHome extends StatefulWidget {
  const OwnerHome({required this.locations, required this.onHistory, super.key});
  final List<Map<String, dynamic>> locations;
  final VoidCallback onHistory;
  @override
  State<OwnerHome> createState() => _OwnerHomeState();
}
class _OwnerHomeState extends State<OwnerHome> {
  late Future<List<Map<String, dynamic>>> future;
  String range = '7';
  @override
  void initState() { super.initState(); future = load(); }
  Future<List<Map<String, dynamic>>> load() async {
    final rows = await db.from('orders').select('id,total,status,created_at,ordered_at,customer_name,location_id').order('created_at', ascending: false).limit(500);
    return List<Map<String, dynamic>>.from(rows);
  }
  Future<void> refresh() async { setState(() => future = load()); await future; }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future, builder: (context, snap) {
      if (snap.hasError) return ListView(padding: const EdgeInsets.all(18), children: [messageBox('Dashboard tidak dapat dimuat: ' + snap.error.toString(), danger: true)]);
      if (!snap.hasData) return loadingView();
      final now = DateTime.now();
      final orders = snap.data!.where((o) {
        if (o['status'] == 'cancelled') return false;
        final when = DateTime.tryParse((o['ordered_at'] ?? o['created_at']).toString());
        if (when == null) return false;
        return range == 'all' || now.difference(when.toLocal()).inDays <= int.parse(range);
      }).toList();
      final total = orders.fold<num>(0, (v, o) => v + ((o['total'] as num?) ?? 0));
      final todayCount = orders.where((o) {
        final d = DateTime.tryParse((o['ordered_at'] ?? o['created_at']).toString())?.toLocal();
        return d != null && d.year == now.year && d.month == now.month && d.day == now.day;
      }).length;
      final byLocation = widget.locations.map((location) {
        final matches = orders.where((o) => o['location_id'] == location['id']);
        return {'location': location, 'count': matches.length, 'total': matches.fold<num>(0, (v, o) => v + ((o['total'] as num?) ?? 0))};
      }).toList();
      return RefreshIndicator(color: _maroon, onRefresh: refresh, child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        const ScreenTitle('Sugeng Rawuh, Owner', 'Ringkasan operasional dua angkringan'),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: JawaPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('PENDAPATAN TERCATAT', style: TextStyle(color: _gold, letterSpacing: 1.5, fontSize: 10, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6), Text(money(total), style: const TextStyle(color: _paper, fontSize: 29, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5), Text(todayCount.toString() + ' transaksi hari ini', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 14), BrandPair(size: 55),
        ]))),
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 6), child: Wrap(spacing: 8, children: [
          _choice('7', '7 hari'), _choice('30', '30 hari'), _choice('all', 'Semua'),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.7, children: [
          moneyCard('Transaksi periode ini', orders.length.toString(), Icons.receipt_long),
          moneyCard('Rata-rata transaksi', money(orders.isEmpty ? 0 : total / orders.length), Icons.query_stats),
        ])),
        const Padding(padding: EdgeInsets.fromLTRB(18, 20, 18, 8), child: Text('Lapak operasional', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _wood))),
        ...byLocation.map((row) {
          final location = row['location'] as Map<String, dynamic>;
          final n = location['name'].toString();
          return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5), child: ListTile(
            leading: ClipOval(child: Image.asset(logoFor(n), width: 52, height: 52, fit: BoxFit.cover)),
            title: Text(shortBrand(n), style: const TextStyle(fontWeight: FontWeight.w900, color: _wood)),
            subtitle: Text(placeFor(n) + ' · ' + row['count'].toString() + ' transaksi'),
            trailing: Text(money(row['total'] as num), style: const TextStyle(fontWeight: FontWeight.w900, color: _maroon)),
          ));
        }),
        Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Pesanan terbaru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _wood)),
          TextButton(onPressed: widget.onHistory, child: const Text('Semua riwayat')),
        ])),
        ...orders.take(8).map((o) {
          final location = widget.locations.where((l) => l['id'] == o['location_id']).firstOrNull;
          return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: ListTile(
            leading: const Icon(Icons.receipt_long, color: _gold),
            title: Text(o['customer_name']?.toString().trim().isNotEmpty == true ? o['customer_name'].toString() : 'Pelanggan', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(shortBrand(location?['name']?.toString() ?? '') + ' · ' + dateTimeLabel(o['ordered_at'] ?? o['created_at'])),
            trailing: Text(money(o['total'] as num), style: const TextStyle(color: _maroon, fontWeight: FontWeight.w900)),
          ));
        }),
      ]));
    },
  );
  Widget _choice(String value, String label) => ChoiceChip(label: Text(label), selected: range == value, onSelected: (_) => setState(() => range = value), selectedColor: _gold.withValues(alpha: .3));
}

class MenuManager extends StatefulWidget {
  const MenuManager({required this.locations, super.key});
  final List<Map<String, dynamic>> locations;
  @override
  State<MenuManager> createState() => _MenuManagerState();
}
class _MenuManagerState extends State<MenuManager> {
  String? locationId;
  bool busy = false;
  List<Map<String, dynamic>> menus = [];
  String category = 'makanan';
  String? error;
  @override
  void initState() { super.initState(); if (widget.locations.isNotEmpty) { locationId = widget.locations.first['id'].toString(); load(); } }
  Future<void> load() async {
    if (locationId == null) return;
    setState(() { busy = true; error = null; });
    try {
      final rows = await db.from('menus').select('id,name,price,category,unit,is_active,location_id').eq('location_id', locationId!).order('name');
      if (mounted) setState(() { menus = List<Map<String, dynamic>>.from(rows); busy = false; });
    } catch (e) { if (mounted) setState(() { error = e.toString(); busy = false; }); }
  }
  Future<void> editMenu([Map<String, dynamic>? current]) async {
    final name = TextEditingController(text: current?['name']?.toString() ?? '');
    final price = TextEditingController(text: current?['price']?.toString() ?? '');
    final unit = TextEditingController(text: current?['unit']?.toString() ?? (category == 'minuman' ? 'gelas' : 'tusuk'));
    var kind = current?['category']?.toString() ?? category;
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
      title: Text(current == null ? 'Tambah menu' : 'Ubah menu'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama menu')),
        const SizedBox(height: 10), TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga (rupiah)')),
        const SizedBox(height: 10), TextField(controller: unit, decoration: const InputDecoration(labelText: 'Satuan')),
        const SizedBox(height: 10), DropdownButtonFormField<String>(value: kind, items: const [DropdownMenuItem(value: 'makanan', child: Text('Makanan')), DropdownMenuItem(value: 'minuman', child: Text('Minuman'))], onChanged: (v) => setLocal(() => kind = v ?? 'makanan'), decoration: const InputDecoration(labelText: 'Kategori')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan'))],
    )));
    if (ok == true) {
      final parsedPrice = int.tryParse(price.text.trim());
      if (name.text.trim().isEmpty || parsedPrice == null || parsedPrice < 0 || unit.text.trim().isEmpty) {
        setState(() => error = 'Nama, harga, dan satuan harus benar.'); return;
      }
      try {
        final payload = {'name': name.text.trim(), 'price': parsedPrice, 'unit': unit.text.trim(), 'category': kind, 'is_active': true, 'location_id': locationId};
        if (current == null) {
          final inserted = await db.from('menus').insert(payload).select('id').single();
          await db.from('stocks').insert({'menu_id': inserted['id'], 'location_id': locationId, 'quantity': 0});
        } else {
          await db.from('menus').update(payload).eq('id', current['id']);
        }
        await load();
      } catch (e) { setState(() => error = e.toString()); }
    }
    name.dispose(); price.dispose(); unit.dispose();
  }
  Future<void> archive(Map<String, dynamic> menu) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Nonaktifkan menu?'), content: Text(menu['name'].toString() + ' tidak akan tampil di POS. Riwayat dan stok tidak dihapus.'), actions: [
      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Kembali')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Nonaktifkan')),
    ]));
    if (ok == true) { try { await db.from('menus').update({'is_active': false}).eq('id', menu['id']); await load(); } catch (e) { setState(() => error = e.toString()); } }
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    const ScreenTitle('Pawitan Menu', 'Kelola katalog makanan dan minuman setiap lapak'),
    if (widget.locations.isEmpty) Padding(padding: const EdgeInsets.all(16), child: messageBox('Data lapak tidak ditemukan.')),
    if (widget.locations.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: DropdownButtonFormField<String>(
      value: locationId, decoration: const InputDecoration(labelText: 'Lapak'),
      items: widget.locations.map((l) => DropdownMenuItem(value: l['id'].toString(), child: Text(shortBrand(l['name'].toString())))).toList(),
      onChanged: (v) { setState(() => locationId = v); load(); },
    )),
    Padding(padding: const EdgeInsets.all(14), child: Row(children: [
      Expanded(child: SegmentedButton<String>(segments: const [ButtonSegment(value: 'makanan', label: Text('Makanan')), ButtonSegment(value: 'minuman', label: Text('Minuman'))], selected: {category}, onSelectionChanged: (v) => setState(() => category = v.first))),
      const SizedBox(width: 8), FilledButton.icon(onPressed: () => editMenu(), icon: const Icon(Icons.add), label: const Text('Tambah')),
    ])),
    if (error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: messageBox(error!, danger: true)),
    Expanded(child: busy ? loadingView() : RefreshIndicator(color: _maroon, onRefresh: load, child: ListView(padding: const EdgeInsets.only(bottom: 20), children: menus.where((m) => m['category'] == category).map((m) => Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: ListTile(
        title: Text(m['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(money(m['price'] as num) + ' / ' + (m['unit']?.toString() ?? 'pcs') + (m['is_active'] == true ? '' : ' · Nonaktif')),
        trailing: Wrap(children: [
          IconButton(tooltip: 'Edit', onPressed: () => editMenu(m), icon: const Icon(Icons.edit_outlined, color: _maroon)),
          IconButton(tooltip: 'Nonaktifkan', onPressed: m['is_active'] == true ? () => archive(m) : null, icon: const Icon(Icons.visibility_off_outlined)),
        ]),
      ),
    )).toList()))),
  ]);
}

class PosScreen extends StatefulWidget {
  const PosScreen({required this.locationId, required this.locationName, required this.cashierName, super.key});
  final String locationId, locationName, cashierName;
  @override
  State<PosScreen> createState() => _PosScreenState();
}
class _PosScreenState extends State<PosScreen> {
  List<Map<String, dynamic>> menus = [];
  Map<String, int> stocks = {};
  Map<String, int> cart = {};
  String category = 'makanan', search = '';
  bool loading = true, sending = false;
  String? error;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final results = await Future.wait([
        db.from('menus').select('id,name,price,unit,category,location_id').eq('is_active', true).order('name'),
        db.from('stocks').select('menu_id,quantity').eq('location_id', widget.locationId),
      ]);
      final all = List<Map<String, dynamic>>.from(results[0]);
      final stockRows = List<Map<String, dynamic>>.from(results[1]);
      final stockMap = {for (final row in stockRows) row['menu_id'].toString(): (row['quantity'] as num).toInt()};
      if (mounted) setState(() {
        menus = all.where((m) => m['location_id'] == null || m['location_id'] == widget.locationId).toList();
        stocks = stockMap; loading = false;
        cart.removeWhere((id, qty) => !menus.any((m) => m['id'].toString() == id));
      });
    } catch (e) { if (mounted) setState(() { error = e.toString(); loading = false; }); }
  }
  List<Map<String, dynamic>> get visible => menus.where((m) =>
    (m['category']?.toString() == category) && m['name'].toString().toLowerCase().contains(search.toLowerCase())).toList();
  int get itemCount => cart.values.fold(0, (a, b) => a + b);
  int get total => menus.fold(0, (sum, m) => sum + ((m['price'] as num).toInt() * (cart[m['id'].toString()] ?? 0)));
  void changeQty(Map<String, dynamic> menu, int delta) {
    final id = menu['id'].toString(), next = (cart[id] ?? 0) + delta;
    final available = stocks[id] ?? 0;
    if (next < 0) return;
    if (next > available) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Stok ' + menu['name'].toString() + ' hanya ' + available.toString()))); return; }
    setState(() { if (next == 0) { cart.remove(id); } else { cart[id] = next; } });
  }
  Future<void> checkout() async {
    if (cart.isEmpty || sending) return;
    final customer = TextEditingController();
    final note = TextEditingController();
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Konfirmasi pesanan'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Lapak: ' + shortBrand(widget.locationName) + '\nTotal: ' + money(total), style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12), TextField(controller: customer, decoration: const InputDecoration(labelText: 'Nama pelanggan')),
        const SizedBox(height: 10), TextField(controller: note, maxLines: 2, decoration: const InputDecoration(labelText: 'Catatan (opsional)')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Kembali')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Proses transaksi'))],
    ));
    if (accepted != true) { customer.dispose(); note.dispose(); return; }
    if (customer.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nama pelanggan wajib diisi.'))); customer.dispose(); note.dispose(); return; }
    setState(() { sending = true; error = null; });
    try {
      final orderId = await db.rpc('place_order', params: {
        'p_location_id': widget.locationId,
        'p_customer_name': customer.text.trim(),
        'p_ordered_at': DateTime.now().toUtc().toIso8601String(),
        'p_items': cart.entries.map((e) => {'menu_id': e.key, 'quantity': e.value}).toList(),
        'p_note': note.text.trim().isEmpty ? null : note.text.trim(),
      });
      final receipt = StringBuffer()
        ..writeln(shortBrand(widget.locationName))
        ..writeln(placeFor(widget.locationName))
        ..writeln('Pelanggan: ' + customer.text.trim())
        ..writeln('Kasir: ' + widget.cashierName)
        ..writeln(DateFormat('dd MMM yyyy HH:mm').format(DateTime.now()))
        ..writeln('--------------------------------');
      for (final e in cart.entries) {
        final menu = menus.firstWhere((m) => m['id'].toString() == e.key);
        receipt.writeln(e.value.toString() + ' x ' + menu['name'].toString() + '  ' + money((menu['price'] as num) * e.value));
      }
      receipt..writeln('--------------------------------')..writeln('TOTAL  ' + money(total))..writeln('Catatan: ' + note.text.trim())..writeln('ID: ' + orderId.toString())..writeln('Terima kasih');
      if (!mounted) return;
      setState(() { cart.clear(); sending = false; });
      await load();
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Transaksi berhasil disimpan'),
        content: SingleChildScrollView(child: SelectableText(receipt.toString())),
        actions: [
          TextButton(onPressed: () => Share.share(receipt.toString(), subject: 'Struk ' + shortBrand(widget.locationName)), child: const Text('Bagikan struk')),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Selesai')),
        ],
      ));
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); sending = false; });
    } finally { customer.dispose(); note.dispose(); }
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    ScreenTitle('Kasir & Penjualan', shortBrand(widget.locationName) + ' · ' + placeFor(widget.locationName)),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: TextField(onChanged: (v) => setState(() => search = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari menu...'))),
    Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 8), child: SegmentedButton<String>(segments: const [ButtonSegment(value: 'makanan', label: Text('Makanan')), ButtonSegment(value: 'minuman', label: Text('Minuman'))], selected: {category}, onSelectionChanged: (v) => setState(() => category = v.first))),
    if (error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: messageBox(error!, danger: true)),
    Expanded(child: loading ? loadingView() : RefreshIndicator(color: _maroon, onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 90), children: visible.map((m) {
      final id = m['id'].toString(), qty = cart[id] ?? 0, stock = stocks[id] ?? 0;
      return Card(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: _paper2, borderRadius: BorderRadius.circular(13)), child: Icon(category == 'makanan' ? Icons.ramen_dining : Icons.local_cafe, color: _maroon)),
        const SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(m['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: _wood)),
          Text(money(m['price'] as num) + ' / ' + (m['unit']?.toString() ?? 'pcs'), style: const TextStyle(color: _muted, fontSize: 12)),
          Text('Stok ' + stock.toString(), style: TextStyle(color: stock > 0 ? _muted : _maroon, fontSize: 11)),
        ])),
        IconButton(onPressed: qty > 0 ? () => changeQty(m, -1) : null, icon: const Icon(Icons.remove_circle_outline)),
        Text(qty.toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
        IconButton(onPressed: stock > qty ? () => changeQty(m, 1) : null, icon: const Icon(Icons.add_circle, color: _maroon)),
      ])));
    }).toList()))),
    Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12), decoration: const BoxDecoration(color: _wood, border: Border(top: BorderSide(color: _gold))),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(itemCount.toString() + ' item di keranjang', style: const TextStyle(color: Colors.white70, fontSize: 11)),
          Text(money(total), style: const TextStyle(color: _paper, fontSize: 21, fontWeight: FontWeight.w900)),
        ])),
        FilledButton.icon(onPressed: cart.isEmpty || sending ? null : checkout, icon: sending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.shopping_bag_outlined), label: Text(sending ? 'Memproses' : 'Checkout'), style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: _ink)),
      ]),
    ),
  ]);
}

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({required this.owner, required this.locations, required this.assignedLocation, super.key});
  final bool owner;
  final List<Map<String, dynamic>> locations;
  final String assignedLocation;
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}
class _InventoryScreenState extends State<InventoryScreen> {
  String? locationId;
  List<Map<String, dynamic>> items = [], movements = [];
  bool loading = true;
  String? error;
  final Map<String, TextEditingController> controllers = {};

  @override
  void initState() {
    super.initState();
    locationId = widget.owner
        ? (widget.locations.isEmpty ? null : widget.locations.first['id'].toString())
        : widget.assignedLocation;
    load();
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>> get beverageItems =>
      items.where((item) => isBeverageCategory(item['category'])).toList();

  List<Map<String, dynamic>> get foodItems =>
      items.where((item) => !isBeverageCategory(item['category'])).toList();

  List<Map<String, dynamic>> get beverageMovements =>
      movements.where((movement) => isBeverageCategory(movement['menu_category'])).toList();

  List<Map<String, dynamic>> get foodMovements =>
      movements.where((movement) => !isBeverageCategory(movement['menu_category'])).toList();

  Future<void> load() async {
    if (locationId == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final results = await Future.wait([
        db.from('menus').select('id,name,category,unit,is_active,location_id').order('name'),
        db.from('stocks').select('id,menu_id,quantity,location_id').eq('location_id', locationId!),
        db.from('stock_movements').select('id,menu_id,quantity_delta,change_reason,changed_at')
            .eq('location_id', locationId!)
            .order('changed_at', ascending: false)
            .limit(12),
      ]);

      final scopedMenus = List<Map<String, dynamic>>.from(results[0])
          .where((menu) => menu['location_id'] == null || menu['location_id'] == locationId)
          .toList();
      final activeMenus = scopedMenus.where((menu) => menu['is_active'] == true).toList();
      final menuById = {
        for (final menu in scopedMenus) menu['id'].toString(): menu,
      };
      final stocks = {
        for (final row in List<Map<String, dynamic>>.from(results[1]))
          row['menu_id'].toString(): row,
      };
      final joined = activeMenus.map((menu) {
        final stock = stocks[menu['id'].toString()];
        return {
          ...menu,
          'stock_id': stock?['id'],
          'quantity': (stock?['quantity'] as num?)?.toInt() ?? 0,
        };
      }).toList();

      final mappedMovements = List<Map<String, dynamic>>.from(results[2]).map((movement) {
        final menu = menuById[movement['menu_id'].toString()];
        return {
          ...movement,
          'menu_name': menu?['name']?.toString() ?? 'Menu tidak tersedia',
          'menu_category': menu?['category'],
        };
      }).toList();

      if (mounted) {
        setState(() {
          items = joined;
          movements = mappedMovements;
          loading = false;
          for (final item in items) {
            final id = item['id'].toString();
            controllers.putIfAbsent(id, () => TextEditingController());
            controllers[id]!.text = item['quantity'].toString();
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'Data stok belum bisa dibaca: $e';
          loading = false;
        });
      }
    }
  }

  Future<void> save(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    final raw = controllers[id]?.text.trim() ?? '';
    final quantity = int.tryParse(raw);
    if (quantity == null || quantity < 0 || quantity > 100000) {
      setState(() => error = 'Stok harus berupa angka 0 sampai 100.000.');
      return;
    }
    try {
      if (item['stock_id'] == null) {
        await db.from('stocks').insert({
          'menu_id': id,
          'location_id': locationId,
          'quantity': quantity,
        });
      } else {
        await db.from('stocks').update({
          'quantity': quantity,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', item['stock_id']);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stok berhasil disimpan dan dicatat.')),
        );
      }
      await load();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  Widget sectionHeading(String title, int count, IconData icon) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
    child: Row(children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: _gold.withValues(alpha: .18),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: _maroon, size: 19),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: _wood),
      )),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: _paper2,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text('$count menu', style: const TextStyle(fontSize: 10, color: _muted, fontWeight: FontWeight.w800)),
      ),
    ]),
  );

  Widget stockCard(Map<String, dynamic> item) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      child: Row(children: [
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: _wood)),
            const SizedBox(height: 3),
            Text(
              '${item['unit']?.toString() ?? 'pcs'} · ${item['category']?.toString() ?? 'makanan'}',
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ],
        )),
        SizedBox(
          width: 82,
          child: TextField(
            controller: controllers[item['id'].toString()],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            decoration: const InputDecoration(labelText: 'Stok', isDense: true),
          ),
        ),
        const SizedBox(width: 7),
        IconButton(
          tooltip: 'Simpan stok',
          onPressed: () => save(item),
          icon: const Icon(Icons.save_outlined, color: _maroon),
        ),
      ]),
    ),
  );

  Widget stockGroup(String title, IconData icon, List<Map<String, dynamic>> group) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      sectionHeading(title, group.length, icon),
      if (group.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
          child: messageBox('Belum ada menu pada bagian ini.'),
        )
      else
        ...group.map(stockCard),
    ],
  );

  Widget movementGroup(String title, IconData icon, List<Map<String, dynamic>> group) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      sectionHeading(title, group.length, icon),
      if (group.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
          child: messageBox('Belum ada riwayat stok pada bagian ini.'),
        )
      else
        ...group.map((movement) {
          final delta = (movement['quantity_delta'] as num?)?.toInt() ?? 0;
          return ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 1),
            leading: CircleAvatar(
              radius: 17,
              backgroundColor: delta >= 0 ? const Color(0xFFE4EBDD) : const Color(0xFFF4E1DF),
              child: Icon(
                delta >= 0 ? Icons.south_west : Icons.north_east,
                color: delta >= 0 ? Colors.green.shade800 : _maroon,
                size: 17,
              ),
            ),
            title: Text(
              movement['menu_name']?.toString() ?? 'Perubahan stok',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: _wood),
            ),
            subtitle: Text(
              '${movement['change_reason']?.toString() ?? 'manual'} · ${dateTimeLabel(movement['changed_at'])}',
              style: const TextStyle(fontSize: 10, color: _muted),
            ),
            trailing: Text(
              '${delta > 0 ? '+' : ''}$delta',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: delta >= 0 ? Colors.green.shade800 : _maroon,
              ),
            ),
          );
        }),
    ],
  );

  @override
  Widget build(BuildContext context) => Column(children: [
    const ScreenTitle('Persediaan Lapak', 'Stok makanan dan minuman dipisahkan agar mudah dicatat'),
    if (widget.owner && widget.locations.isNotEmpty)
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DropdownButtonFormField<String>(
          value: locationId,
          decoration: const InputDecoration(labelText: 'Pilih lapak'),
          items: widget.locations.map((location) => DropdownMenuItem(
            value: location['id'].toString(),
            child: Text(shortBrand(location['name'].toString())),
          )).toList(),
          onChanged: (value) {
            setState(() => locationId = value);
            load();
          },
        ),
      ),
    if (!widget.owner && widget.locations.isNotEmpty)
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: messageBox('Lapak tugas: ${shortBrand(widget.locations.first['name'].toString())}'),
      ),
    if (error != null)
      Padding(
        padding: const EdgeInsets.all(12),
        child: messageBox(error!, danger: true),
      ),
    Expanded(
      child: loading
          ? loadingView()
          : RefreshIndicator(
              color: _maroon,
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  stockGroup('Stok Minuman', Icons.local_cafe_outlined, beverageItems),
                  stockGroup('Stok Makanan', Icons.restaurant_outlined, foodItems),
                  movementGroup('Riwayat Stok Minuman', Icons.local_cafe_outlined, beverageMovements),
                  movementGroup('Riwayat Stok Makanan', Icons.restaurant_outlined, foodMovements),
                ],
              ),
            ),
    ),
  ]);
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({required this.locations, super.key});
  final List<Map<String, dynamic>> locations;
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}
class _ReportsScreenState extends State<ReportsScreen> {
  String period = 'daily', stall = 'all';
  DateTime selected = DateTime.now();
  bool exporting = false;
  String? error;
  (DateTime, DateTime) bounds() {
    var start = DateTime(selected.year, selected.month, selected.day);
    if (period == 'weekly') start = start.subtract(Duration(days: start.weekday - 1));
    if (period == 'monthly') start = DateTime(selected.year, selected.month);
    if (period == 'yearly') start = DateTime(selected.year);
    DateTime end;
    if (period == 'daily') end = start.add(const Duration(days: 1));
    else if (period == 'weekly') end = start.add(const Duration(days: 7));
    else if (period == 'monthly') end = DateTime(start.year, start.month + 1);
    else end = DateTime(start.year + 1);
    return (start, end);
  }
  Future<void> export() async {
    setState(() { exporting = true; error = null; });
    final (start, end) = bounds();
    final from = DateTime.parse(start.toIso8601String().split('.').first + '+07:00').toUtc().toIso8601String();
    final to = DateTime.parse(end.toIso8601String().split('.').first + '+07:00').toUtc().toIso8601String();
    try {
      final filter = 'and(ordered_at.gte.' + from + ',ordered_at.lt.' + to + '),and(ordered_at.is.null,created_at.gte.' + from + ',created_at.lt.' + to + ')';
      var q = db.from('orders').select('id,total,status,created_at,ordered_at,customer_name,note,kasir_name,location_id,order_items(menu_name,quantity,price,subtotal)').neq('status', 'cancelled').or(filter);
      if (stall != 'all') q = q.eq('location_id', stall);
      final rows = List<Map<String, dynamic>>.from(await q.order('created_at'));
      final header = ['ID Pesanan','Tanggal','Lapak','Pelanggan','Kasir','Status','Menu','Jumlah','Harga','Subtotal','Total','Catatan'];
      String quote(dynamic value) => '"' + (value?.toString() ?? '').replaceAll('"', '""') + '"';
      final lines = <String>[header.map(quote).join(',')];
      for (final order in rows) {
        final location = widget.locations.where((l) => l['id'] == order['location_id']).firstOrNull;
        final items = List<Map<String, dynamic>>.from(order['order_items'] ?? []);
        final dataRows = items.isEmpty ? [<String, dynamic>{}] : items;
        for (final item in dataRows) {
          lines.add([
            order['id'], dateTimeLabel(order['ordered_at'] ?? order['created_at']), shortBrand(location?['name']?.toString() ?? ''),
            order['customer_name'], order['kasir_name'], statusText(order['status']), item['menu_name'], item['quantity'],
            item['price'], item['subtotal'], order['total'], order['note'],
          ].map(quote).join(','));
        }
      }
      final dir = await Directory.systemTemp.createTemp('angkringan_report_');
      final file = File(dir.path + '/laporan_' + period + '_' + dateKey(start) + '.csv');
      await file.writeAsString('\uFEFF' + lines.join('\r\n'));
      await Share.shareXFiles([XFile(file.path)], text: 'Laporan Angkringan ' + period);
    } catch (e) { setState(() => error = e.toString()); }
    if (mounted) setState(() => exporting = false);
  }
  @override
  Widget build(BuildContext context) {
    final (start, end) = bounds();
    return ListView(padding: const EdgeInsets.only(bottom: 30), children: [
      const ScreenTitle('Laporan Penjualan', 'Unduh laporan harian, mingguan, bulanan, dan tahunan'),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: JawaPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('REKAP OPERASIONAL', style: TextStyle(color: _gold, letterSpacing: 1.5, fontSize: 10, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6), Text(DateFormat('dd MMM yyyy').format(start) + ' — ' + DateFormat('dd MMM yyyy').format(end.subtract(const Duration(days: 1))), style: const TextStyle(color: _paper, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7), const Text('Laporan hanya mengambil transaksi yang dapat diakses oleh akun Owner.', style: TextStyle(color: Colors.white70, fontSize: 11)),
      ]))),
      Padding(padding: const EdgeInsets.all(16), child: DropdownButtonFormField<String>(
        value: period, decoration: const InputDecoration(labelText: 'Periode laporan'),
        items: const [
          DropdownMenuItem(value: 'daily', child: Text('Harian')),
          DropdownMenuItem(value: 'weekly', child: Text('Mingguan')),
          DropdownMenuItem(value: 'monthly', child: Text('Bulanan')),
          DropdownMenuItem(value: 'yearly', child: Text('Tahunan')),
        ],
        onChanged: (v) => setState(() => period = v ?? 'daily'),
      )),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: OutlinedButton.icon(
        onPressed: () async {
          final d = await showDatePicker(context: context, initialDate: selected, firstDate: DateTime(2020), lastDate: DateTime.now());
          if (d != null) setState(() => selected = d);
        }, icon: const Icon(Icons.calendar_month), label: Text('Tanggal acuan: ' + DateFormat('dd MMM yyyy').format(selected)),
      )),
      Padding(padding: const EdgeInsets.all(16), child: DropdownButtonFormField<String>(
        value: stall, decoration: const InputDecoration(labelText: 'Lapak'),
        items: [const DropdownMenuItem(value: 'all', child: Text('Semua lapak')), ...widget.locations.map((l) => DropdownMenuItem(value: l['id'].toString(), child: Text(shortBrand(l['name'].toString()))))],
        onChanged: (v) => setState(() => stall = v ?? 'all'),
      )),
      if (error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: messageBox(error!, danger: true)),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: FilledButton.icon(
        onPressed: exporting ? null : export,
        icon: exporting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.file_download_outlined),
        label: Text(exporting ? 'Menyiapkan laporan...' : 'Bagikan / unduh CSV'),
        style: FilledButton.styleFrom(backgroundColor: _maroonDark, foregroundColor: _paper, padding: const EdgeInsets.symmetric(vertical: 15)),
      )),
      Padding(padding: const EdgeInsets.all(16), child: messageBox('File CSV dapat dibuka dengan Excel atau Google Sheets. Transaksi yang dibatalkan tidak dimasukkan.')),
    ]);
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({required this.owner, required this.assignedLocation, super.key});
  final bool owner;
  final String assignedLocation;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}
class _HistoryScreenState extends State<HistoryScreen> {
  DateTime selected = DateTime.now();
  List<Map<String, dynamic>> orders = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading = true; error = null; });
    final from = DateTime(selected.year, selected.month, selected.day);
    final to = from.add(const Duration(days: 1));
    final a = DateTime.parse(from.toIso8601String() + '+07:00').toUtc().toIso8601String();
    final b = DateTime.parse(to.toIso8601String() + '+07:00').toUtc().toIso8601String();
    final filter = 'and(ordered_at.gte.' + a + ',ordered_at.lt.' + b + '),and(ordered_at.is.null,created_at.gte.' + a + ',created_at.lt.' + b + ')';
    try {
      var q = db.from('orders').select('id,total,status,created_at,ordered_at,customer_name,note,kasir_name,location_id,order_items(menu_name,quantity,price,subtotal)').neq('status', 'cancelled').or(filter);
      if (!widget.owner) q = q.eq('location_id', widget.assignedLocation);
      final rows = await q.order('created_at', ascending: false);
      if (mounted) setState(() { orders = List<Map<String, dynamic>>.from(rows); loading = false; });
    } catch (e) { if (mounted) setState(() { error = e.toString(); loading = false; }); }
  }
  Future<void> edit(Map<String, dynamic> order) async {
    final customer = TextEditingController(text: order['customer_name']?.toString() ?? '');
    final note = TextEditingController(text: order['note']?.toString() ?? '');
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Koreksi informasi pesanan'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: customer, decoration: const InputDecoration(labelText: 'Nama pelanggan')),
        const SizedBox(height: 10), TextField(controller: note, maxLines: 2, decoration: const InputDecoration(labelText: 'Catatan')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan'))],
    ));
    if (ok == true) { try { await db.from('orders').update({'customer_name': customer.text.trim(), 'note': note.text.trim().isEmpty ? null : note.text.trim()}).eq('id', order['id']); await load(); } catch (e) { setState(() => error = e.toString()); } }
    customer.dispose(); note.dispose();
  }
  Future<void> cancel(Map<String, dynamic> order) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Batalkan transaksi?'),
      content: const Text('Pembatalan oleh Owner akan mengembalikan stok sesuai rincian pesanan. Tindakan ini tidak dapat dibatalkan.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Kembali')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Batalkan pesanan'))],
    ));
    if (ok == true) { try { await db.from('orders').update({'status': 'cancelled'}).eq('id', order['id']); await load(); } catch (e) { setState(() => error = e.toString()); } }
  }
  String receipt(Map<String, dynamic> order) {
    final out = StringBuffer()
      ..writeln('ANGKRINGAN NUSANTARA')
      ..writeln('Pelanggan: ' + (order['customer_name']?.toString() ?? '-'))
      ..writeln('Waktu: ' + dateTimeLabel(order['ordered_at'] ?? order['created_at']))
      ..writeln('Kasir: ' + (order['kasir_name']?.toString() ?? '-'))
      ..writeln('--------------------------------');
    for (final item in List<Map<String, dynamic>>.from(order['order_items'] ?? [])) {
      out.writeln((item['quantity'] ?? 0).toString() + ' x ' + (item['menu_name'] ?? '-') + '  ' + money(item['subtotal'] as num?));
    }
    out..writeln('--------------------------------')..writeln('TOTAL ' + money(order['total'] as num?))..writeln('Terima kasih');
    return out.toString();
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    const ScreenTitle('Riwayat Transaksi', 'Lihat rincian, bagikan struk, dan koreksi pesanan'),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: OutlinedButton.icon(
      onPressed: () async { final d = await showDatePicker(context: context, initialDate: selected, firstDate: DateTime(2020), lastDate: DateTime.now()); if (d != null) { setState(() => selected = d); load(); } },
      icon: const Icon(Icons.calendar_month), label: Text(DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(selected)),
    )),
    if (error != null) Padding(padding: const EdgeInsets.all(12), child: messageBox(error!, danger: true)),
    Expanded(child: loading ? loadingView() : RefreshIndicator(color: _maroon, onRefresh: load, child: orders.isEmpty ? ListView(children: [const SizedBox(height: 50), Center(child: messageBox('Tidak ada transaksi pada tanggal ini.'))]) : ListView(padding: const EdgeInsets.only(bottom: 22), children: orders.map((o) => Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(o['customer_name']?.toString().trim().isNotEmpty == true ? o['customer_name'].toString() : 'Pelanggan', style: const TextStyle(fontWeight: FontWeight.w900, color: _wood)),
            Text(dateTimeLabel(o['ordered_at'] ?? o['created_at']) + ' · ' + (o['kasir_name']?.toString() ?? 'Kasir'), style: const TextStyle(fontSize: 11, color: _muted)),
          ])),
          Text(money(o['total'] as num?), style: const TextStyle(color: _maroon, fontWeight: FontWeight.w900)),
        ]),
        const Divider(height: 18),
        ...List<Map<String, dynamic>>.from(o['order_items'] ?? []).map((i) => Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(children: [
          Expanded(child: Text((i['quantity'] ?? 0).toString() + ' × ' + (i['menu_name'] ?? '-').toString(), style: const TextStyle(fontSize: 12))),
          Text(money(i['subtotal'] as num?), style: const TextStyle(fontSize: 12)),
        ]))),
        if (o['note']?.toString().isNotEmpty == true) Text('Catatan: ' + o['note'].toString(), style: const TextStyle(color: _muted, fontSize: 11)),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton.icon(onPressed: () => Share.share(receipt(o), subject: 'Struk angkringan'), icon: const Icon(Icons.share_outlined), label: const Text('Struk')),
          if (widget.owner) TextButton.icon(onPressed: () => edit(o), icon: const Icon(Icons.edit_outlined), label: const Text('Edit')),
          if (widget.owner) TextButton.icon(onPressed: () => cancel(o), icon: const Icon(Icons.cancel_outlined, color: _maroon), label: const Text('Batalkan')),
        ]),
      ])),
    )).toList()))),
  ]);
}

class StaffScreen extends StatefulWidget {
  const StaffScreen({required this.locations, super.key});
  final List<Map<String, dynamic>> locations;
  @override
  State<StaffScreen> createState() => _StaffScreenState();
}
class _StaffScreenState extends State<StaffScreen> {
  List<Map<String, dynamic>> staff = [];
  bool loading = true;
  String? error;
  final Map<String, String> assignments = {};
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final rows = await db.rpc('list_staff_with_location');
      final people = List<Map<String, dynamic>>.from(rows);
      assignments
        ..clear()
        ..addEntries(people.where((p) => p['role'] == 'kasir').map((p) => MapEntry(p['id'].toString(), p['location_id']?.toString() ?? '')));
      if (mounted) setState(() { staff = people; loading = false; });
    } catch (e) { if (mounted) setState(() { error = 'Daftar akun gagal dimuat: ' + e.toString(); loading = false; }); }
  }
  Future<void> assign(Map<String, dynamic> person) async {
    try {
      await db.rpc('assign_kasir_location', params: {'p_user_id': person['id'], 'p_location_id': assignments[person['id'].toString()]});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Penugasan lapak diperbarui.')));
      await load();
    } catch (e) { setState(() => error = e.toString()); }
  }
  Future<void> rename(Map<String, dynamic> person) async {
    final value = TextEditingController(text: person['full_name']?.toString() ?? '');
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Ubah nama kasir'), content: TextField(controller: value, decoration: const InputDecoration(labelText: 'Nama')), actions: [
      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
    ]));
    if (ok == true && value.text.trim().isNotEmpty) { try { await db.rpc('rename_kasir', params: {'p_user_id': person['id'], 'p_full_name': value.text.trim()}); await load(); } catch (e) { setState(() => error = e.toString()); } }
    value.dispose();
  }
  Future<void> resetPassword(Map<String, dynamic> person) async {
    final value = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Reset password kasir'), content: TextField(controller: value, obscureText: true, decoration: const InputDecoration(labelText: 'Password baru (min. 6 karakter)')), actions: [
      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
    ]));
    if (ok == true) { if (value.text.length < 6) { setState(() => error = 'Password minimal 6 karakter.'); } else { try { await db.rpc('reset_kasir_password', params: {'p_user_id': person['id'], 'p_password': value.text}); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password kasir berhasil direset.'))); } catch (e) { setState(() => error = e.toString()); } } }
    value.dispose();
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    const ScreenTitle('Manajemen Tim', 'Kelola nama, lapak tugas, dan akses akun Kasir'),
    if (error != null) Padding(padding: const EdgeInsets.all(12), child: messageBox(error!, danger: true)),
    Expanded(child: loading ? loadingView() : RefreshIndicator(color: _maroon, onRefresh: load, child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      ...staff.map((p) {
        final cashier = p['role'] == 'kasir';
        return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5), child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(backgroundColor: _paper2, child: Icon(cashier ? Icons.point_of_sale : Icons.workspace_premium, color: _maroon)),
            const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p['full_name']?.toString() ?? p['email']?.toString() ?? 'Akun', style: const TextStyle(fontWeight: FontWeight.w900)),
              Text(p['email']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: _muted)),
            ])),
            Chip(label: Text(cashier ? 'KASIR' : 'OWNER')),
          ]),
          if (cashier) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: assignments[p['id'].toString()]?.isNotEmpty == true ? assignments[p['id'].toString()] : null,
              decoration: const InputDecoration(labelText: 'Lapak tugas'),
              items: widget.locations.map((l) => DropdownMenuItem(value: l['id'].toString(), child: Text(shortBrand(l['name'].toString())))).toList(),
              onChanged: (v) => setState(() => assignments[p['id'].toString()] = v ?? ''),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => rename(p), child: const Text('Ubah nama')),
              TextButton(onPressed: () => resetPassword(p), child: const Text('Reset password')),
              FilledButton(onPressed: () => assign(p), child: const Text('Simpan lapak')),
            ]),
          ],
        ])));
      }),
      Padding(padding: const EdgeInsets.all(16), child: messageBox('Akun Kasir yang sudah ada dipertahankan. Penambahan akun baru tetap dilakukan melalui alur Owner yang sudah digunakan, tanpa membuat akun duplikat dari aplikasi ini.')),
    ]))),
  ]);
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({required this.name, required this.role, required this.assignedLocation, required this.locations, super.key});
  final String name, role, assignedLocation;
  final List<Map<String, dynamic>> locations;
  @override
  Widget build(BuildContext context) {
    final location = locations.where((l) => l['id'].toString() == assignedLocation).firstOrNull;
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      const ScreenTitle('Akun & Pengaturan', 'Identitas akses aplikasi Angkringan Nusantara'),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: JawaPanel(child: Column(children: [
        const AppBrandMark(size: 76), const SizedBox(height: 12),
        const BrandPair(size: 35),
        Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _paper)),
        Text(role == 'owner' ? 'OWNER' : 'KASIR', style: const TextStyle(color: _gold, letterSpacing: 2, fontSize: 11)),
        if (location != null) Text(shortBrand(location['name'].toString()) + ' · ' + placeFor(location['name'].toString()), style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]))),
      Card(margin: const EdgeInsets.all(16), child: const ListTile(leading: Icon(Icons.shield_outlined, color: _maroon), title: Text('Keamanan akses lapak'), subtitle: Text('Hak akses dikendalikan oleh profil akun dan kebijakan Row Level Security database QA.'))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: OutlinedButton.icon(
        onPressed: () async {
          final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Keluar dari aplikasi?'), content: const Text('Sesi akun akan diakhiri pada perangkat ini.'), actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
          ]));
          if (ok == true) await db.auth.signOut();
        }, icon: const Icon(Icons.logout), label: const Text('Keluar dari akun'),
      )),
    ]);
  }
}
