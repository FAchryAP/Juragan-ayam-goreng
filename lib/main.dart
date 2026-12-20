import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ==========================================
// KONFIGURASI API & GOOGLE SIGN-IN
// ==========================================
const String kApiBaseUrl = 'https://api-ayam.fachryap.my.id';
const String kGoogleServerClientId =
    '844717124140-5mesua1uoljghlnfbep9qks7p6okh0lh.apps.googleusercontent.com';

// ==========================================
// KONSTANTA GAME (IDENTIK DENGAN SERVER.JS)
// ==========================================
const Map<String, int> kStockPrices = {
  'ayam': 6000,
  'tepung': 1500,
  'sambal': 1000,
};

class LocationDef {
  final String id;
  final String name;
  final int rent;
  final int minTraffic;
  final int maxTraffic;
  final int maxPrice;
  final int prefBumbu;
  final int prefSambal;
  final String desc;

  const LocationDef({
    required this.id,
    required this.name,
    required this.rent,
    required this.minTraffic,
    required this.maxTraffic,
    required this.maxPrice,
    required this.prefBumbu,
    required this.prefSambal,
    required this.desc,
  });
}

const List<LocationDef> kLocations = [
  LocationDef(
    id: 'gang',
    name: 'Depan Gang',
    rent: 0,
    minTraffic: 20,
    maxTraffic: 35,
    maxPrice: 10000,
    prefBumbu: 1,
    prefSambal: 1,
    desc: 'Gratis sewa, pembeli santai & cari murah',
  ),
  LocationDef(
    id: 'sekolah',
    name: 'Area Sekolah',
    rent: 25000,
    minTraffic: 40,
    maxTraffic: 65,
    maxPrice: 12000,
    prefBumbu: 2,
    prefSambal: 3,
    desc: 'Ramai pelajar, suka pedas nampol!',
  ),
  LocationDef(
    id: 'kantor',
    name: 'Perkantoran',
    rent: 60000,
    minTraffic: 50,
    maxTraffic: 80,
    maxPrice: 18000,
    prefBumbu: 3,
    prefSambal: 2,
    desc: 'Daya beli tinggi, cari bumbu premium',
  ),
  LocationDef(
    id: 'cfd',
    name: 'Car Free Day',
    rent: 120000,
    minTraffic: 90,
    maxTraffic: 140,
    maxPrice: 15000,
    prefBumbu: 3,
    prefSambal: 3,
    desc: 'Trafik meledak, risiko tinggi kalau hujan',
  ),
];

class WeatherDef {
  final String id;
  final String label;
  final IconData icon;
  final double trafficMult;
  final int priceBonus;
  final double spicyBonus;

  const WeatherDef({
    required this.id,
    required this.label,
    required this.icon,
    required this.trafficMult,
    required this.priceBonus,
    required this.spicyBonus,
  });
}

const List<WeatherDef> kWeathers = [
  WeatherDef(
    id: 'cerah',
    label: 'Cerah Berawan',
    icon: Icons.wb_sunny,
    trafficMult: 1.0,
    priceBonus: 0,
    spicyBonus: 0,
  ),
  WeatherDef(
    id: 'panas_terik',
    label: 'Panas Terik',
    icon: Icons.wb_sunny_outlined,
    trafficMult: 1.1,
    priceBonus: -500,
    spicyBonus: 0,
  ),
  WeatherDef(
    id: 'hujan',
    label: 'Hujan Deras',
    icon: Icons.thunderstorm,
    trafficMult: 0.65,
    priceBonus: 0,
    spicyBonus: 0.2,
  ),
  WeatherDef(
    id: 'gajian',
    label: 'Hari Gajian!',
    icon: Icons.payments,
    trafficMult: 1.3,
    priceBonus: 3000,
    spicyBonus: 0.05,
  ),
];

class UpgradeDef {
  final String key;
  final String name;
  final int cost;
  final int max;
  final String desc;

  const UpgradeDef({
    required this.key,
    required this.name,
    required this.cost,
    required this.max,
    required this.desc,
  });
}

const List<UpgradeDef> kUpgrades = [
  UpgradeDef(
    key: 'kompor',
    name: 'Kompor Ekstra',
    cost: 200000,
    max: 3,
    desc: '+35 kapasitas antrean pembeli/hari',
  ),
  UpgradeDef(
    key: 'kulkas',
    name: 'Kulkas Stok',
    cost: 180000,
    max: 1,
    desc: 'Simpan 50% sisa bahan agar tidak basi',
  ),
  UpgradeDef(
    key: 'spanduk',
    name: 'Spanduk Neon',
    cost: 120000,
    max: 2,
    desc: '+10% jumlah orang yang lewat & mampir',
  ),
];

// Deterministic PRNG (Mulberry32) sinkron dengan backend server.js
double Function() createSeededRandom(String seedStr) {
  int h = 2166136261;
  for (int i = 0; i < seedStr.length; i++) {
    h ^= seedStr.codeUnitAt(i);
    h = (h * 16777619) & 0xFFFFFFFF;
  }
  return () {
    h = (h + 0x6d2b79f5) & 0xFFFFFFFF;
    int t = ((h ^ (h >> 15)) * (1 | h)) & 0xFFFFFFFF;
    t = (t ^ (t + (((t ^ (t >> 7)) * (61 | t)) & 0xFFFFFFFF))) & 0xFFFFFFFF;
    return ((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0;
  };
}

String formatRp(int amount) {
  final neg = amount < 0;
  final s = amount.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${neg ? "-" : ""}Rp${buf.toString()}';
}

void main() {
  runApp(const JuraganAyamApp());
}

class JuraganAyamApp extends StatelessWidget {
  const JuraganAyamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Juragan Ayam Goreng Tycoon',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepOrange,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const GameHomePage(),
    );
  }
}

class GameHomePage extends StatefulWidget {
  const GameHomePage({super.key});

  @override
  State<GameHomePage> createState() => _GameHomePageState();
}

class _GameHomePageState extends State<GameHomePage> {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: kGoogleServerClientId,
    scopes: ['email', 'profile'],
  );

  bool _loading = true;
  bool _syncing = false;

  // Auth & Akun
  String? _jwtToken;
  String? _displayName;
  String? _email;

  // State Game (Offline-First)
  String _worldSeed = 'local_guest_seed_2026';
  int _currentDay = 1;
  int _cash = 150000;
  double _reputation = 1.0;
  int _stockAyam = 0;
  int _stockTepung = 0;
  int _stockSambal = 0;
  Map<String, int> _upgrades = {'kompor': 1, 'kulkas': 0, 'spanduk': 0};
  List> _pendingActions = [];

  // Rencana Harian (Fase Persiapan)
  int _buyAyam = 15;
  int _buyTepung = 15;
  int _buySambal = 15;
  int _recipeBumbu = 1;
  int _recipeSambal = 1;
  int _pricePerPcs = 10000;
  String _selectedLocId = 'gang';
  List<String> _queuedUpgrades = [];

  // Tab Navigasi
  int _tabIndex = 0;

  // Leaderboard Cache
  List<dynamic> _leaderboard = [];
  int? _myRank;

  @override
  void initState() {
    super.initState();
    _loadLocalState();
  }

  WeatherDef get _todayWeather {
    final rng = createSeededRandom('${_worldSeed}_weather_$_currentDay');
    return kWeathers[(rng() * kWeathers.length).floor()];
  }

  LocationDef get _selectedLocation =>
      kLocations.firstWhere((e) => e.id == _selectedLocId);

  int get _plannedStockCost =>
      _buyAyam * kStockPrices['ayam']! +
      _buyTepung * kStockPrices['tepung']! +
      _buySambal * kStockPrices['sambal']!;

  int get _plannedUpgradeCost {
    int total = 0;
    for (final key in _queuedUpgrades) {
      total += kUpgrades.firstWhere((u) => u.key == key).cost;
    }
    return total;
  }

  int get _plannedTotalExpense =>
      _plannedStockCost + _selectedLocation.rent + _plannedUpgradeCost;

  Future<void> _loadLocalState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _jwtToken = prefs.getString('jwt_token');
      _displayName = prefs.getString('display_name');
      _email = prefs.getString('email');
      _worldSeed = prefs.getString('world_seed') ?? 'local_${Random().nextInt(999999)}';
      _currentDay = prefs.getInt('current_day') ?? 1;
      _cash = prefs.getInt('cash') ?? 150000;
      _reputation = prefs.getDouble('reputation') ?? 1.0;
      _stockAyam = prefs.getInt('stock_ayam') ?? 0;
      _stockTepung = prefs.getInt('stock_tepung') ?? 0;
      _stockSambal = prefs.getInt('stock_sambal') ?? 0;

      final upStr = prefs.getString('upgrades_json');
      if (upStr != null) {
        final decoded = jsonDecode(upStr) as Map<String, dynamic>;
        _upgrades = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      }

      final pendingStr = prefs.getString('pending_actions');
      if (pendingStr != null) {
        final list = jsonDecode(pendingStr) as List<dynamic>;
        _pendingActions = list.map((e) => Map<String, dynamic>.from(e)).toList();
      }
      _loading = false;
    });
  }

  Future<void> _saveLocalState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('world_seed', _worldSeed);
    await prefs.setInt('current_day', _currentDay);
    await prefs.setInt('cash', _cash);
    await prefs.setDouble('reputation', _reputation);
    await prefs.setInt('stock_ayam', _stockAyam);
    await prefs.setInt('stock_tepung', _stockTepung);
    await prefs.setInt('stock_sambal', _stockSambal);
    await prefs.setString('upgrades_json', jsonEncode(_upgrades));
    await prefs.setString('pending_actions', jsonEncode(_pendingActions));
    if (_jwtToken != null) {
      await prefs.setString('jwt_token', _jwtToken!);
      await prefs.setString('display_name', _displayName ?? '');
      await prefs.setString('email', _email ?? '');
    } else {
      await prefs.remove('jwt_token');
      await prefs.remove('display_name');
      await prefs.remove('email');
    }
  }

  void _applyServerPlayer(Map<String, dynamic> p) {
    _worldSeed = p['world_seed'];
    _currentDay = p['current_day'];
    _cash = p['cash'];
    _reputation = (p['reputation'] as num).toDouble();
    _stockAyam = p['stock']['ayam'];
    _stockTepung = p['stock']['tepung'];
    _stockSambal = p['stock']['sambal'];
    final up = p['upgrades'] as Map<String, dynamic>;
    _upgrades = up.map((k, v) => MapEntry(k, (v as num).toInt()));
    _displayName = p['display_name'];
    _email = p['email'];
  }

  Future<void> _signInWithGoogle() async {
    try {
      setState(() => _syncing = true);
      final account = await _googleSignIn.signIn();
      if (account == null) {
        setState(() => _syncing = false);
        return;
      }
      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null) throw Exception('Gagal mengambil Google ID Token');

      final res = await http.post(
        Uri.parse('$kApiBaseUrl/api/auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_token': idToken}),
      );

      if (res.statusCode != 200) {
        throw Exception('Server menolak login (${res.statusCode})');
      }

      final data = jsonDecode(res.body);
      _jwtToken = data['token'];
      _applyServerPlayer(data['player']);
      _pendingActions.clear();
      await _saveLocalState();
      _showSnack('Login berhasil! Selamat datang, $_displayName');
      await _fetchLeaderboard();
    } catch (e) {
      _showSnack('Login gagal: $e');
    } finally {
      setState(() => _syncing = false);
    }
  }

  Future<void> _syncToServer() async {
    if (_jwtToken == null) {
      _showSnack('Silakan login Google dulu untuk Sync ke Leaderboard.');
      return;
    }
    if (_pendingActions.isEmpty) {
      _showSnack('Semua data sudah sinkron dengan server!');
      return;
    }

    try {
      setState(() => _syncing = true);
      final res = await http.post(
        Uri.parse('$kApiBaseUrl/api/game/sync'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_jwtToken',
        },
        body: jsonEncode({'actions': _pendingActions}),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        _applyServerPlayer(data['player']);
        _pendingActions.clear();
        await _saveLocalState();
        final rejected = (data['rejected_actions'] as List).length;
        if (rejected > 0) {
          _showSnack('Sync selesai (${data['synced_count']} hari valid, $rejected ditolak server).');
        } else {
          _showSnack('Sync sukses! ${data['synced_count']} hari terverifikasi server.');
        }
        await _fetchLeaderboard();
      } else {
        throw Exception(data['error'] ?? 'Gagal sync');
      }
    } catch (e) {
      _showSnack('Sync gagal (tetap tersimpan offline): $e');
    } finally {
      setState(() => _syncing = false);
    }
  }

  Future<void> _fetchLeaderboard() async {
    if (_jwtToken == null) return;
    try {
      final res = await http.get(
        Uri.parse('$kApiBaseUrl/api/leaderboard'),
        headers: {'Authorization': 'Bearer $_jwtToken'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          _myRank = data['my_rank'];
          _leaderboard = data['leaderboard'];
        });
      }
    } catch (_) {}
  }

  Future<void> _deleteAccount() async {
    if (_jwtToken == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Akun?'),
        content: const Text(
          'Seluruh data permainan dan posisi Leaderboard kamu akan dihapus permanen dari server.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await http.delete(
        Uri.parse('$kApiBaseUrl/api/auth/account'),
        headers: {'Authorization': 'Bearer $_jwtToken'},
      );
      await _googleSignIn.signOut();
      _jwtToken = null;
      _displayName = null;
      _email = null;
      _currentDay = 1;
      _cash = 150000;
      _reputation = 1.0;
      _stockAyam = 0;
      _stockTepung = 0;
      _stockSambal = 0;
      _upgrades = {'kompor': 1, 'kulkas': 0, 'spanduk': 0};
      _pendingActions.clear();
      _leaderboard.clear();
      await _saveLocalState();
      setState(() {});
      _showSnack('Akun berhasil dihapus.');
    } catch (e) {
      _showSnack('Gagal menghapus akun: $e');
    }
  }

  void _startDay() {
    if (_cash < _plannedTotalExpense) {
      _showSnack('Uang tidak cukup! Kurangi stok atau pilih lokasi lebih murah.');
      return;
    }

    final action = {
      'day': _currentDay,
      'buy_stock': {
        'ayam': _buyAyam,
        'tepung': _buyTepung,
        'sambal': _buySambal,
      },
      'buy_upgrades': List<String>.from(_queuedUpgrades),
      'location_id': _selectedLocId,
      'recipe': {
        'bumbu': _recipeBumbu,
        'sambal': _recipeSambal,
      },
      'price_per_pcs': _pricePerPcs,
    };

    // Hitung simulasi lokal menggunakan rumus yang identik dengan server.js
    final loc = _selectedLocation;
    final weather = _todayWeather;
    final rng = createSeededRandom('${_worldSeed}_sim_${_currentDay}_$_selectedLocId');

    _cash -= _plannedTotalExpense;
    for (final upKey in _queuedUpgrades) {
      _upgrades[upKey] = (_upgrades[upKey] ?? 0) + 1;
    }
    _stockAyam += _buyAyam;
    _stockTepung += _buyTepung;
    _stockSambal += _buySambal;

    final baseTraffic = loc.minTraffic + rng() * (loc.maxTraffic - loc.minTraffic);
    final spandukBonus = 1 + ((_upgrades['spanduk'] ?? 0) * 0.1);
    final totalTraffic = (baseTraffic * weather.trafficMult * spandukBonus).round();
    final maxPrice = loc.maxPrice + weather.priceBonus;
    final maxCap = (_upgrades['kompor'] ?? 1) * 35;

    int sold = 0;
    int queueDrop = 0;
    int happy = 0;
    final List<String> comments = [];

    for (int i = 0; i < totalTraffic; i++) {
      if (_stockAyam < 1 || _stockTepung < _recipeBumbu || _stockSambal < _recipeSambal) {
        if (comments.length < 8) comments.add('Yah, stok ayam/bumbu habis!');
        break;
      }
      if (sold >= maxCap) {
        queueDrop++;
        if (comments.length < 8) comments.add('Antre lama banget, cabut ah!');
        continue;
      }
      double chance = 0.5;
      final diffK = (_pricePerPcs - maxPrice) / 1000.0;
      if (diffK <= 0) {
        chance += diffK.abs() * 0.08;
      } else {
        chance -= diffK * 0.15;
      }
      if (_recipeBumbu >= loc.prefBumbu) chance += 0.1;
      if (_recipeSambal == loc.prefSambal) chance += 0.1;
      if (_recipeSambal == 3 && weather.spicyBonus > 0) chance += weather.spicyBonus;
      chance += _reputation * 0.05;
      chance = chance.clamp(0.05, 0.95);

      if (rng() <= chance) {
        _stockAyam -= 1;
        _stockTepung -= _recipeBumbu;
        _stockSambal -= _recipeSambal;
        sold++;
        if (_recipeBumbu >= loc.prefBumbu && diffK <= 1) {
          happy++;
          if (comments.length < 8) comments.add('Kriuk enak banget, mantap!');
        } else if (comments.length < 8) {
          comments.add('Lumayan lah buat ganjel perut.');
        }
      } else if (diffK > 1 && comments.length < 8) {
        comments.add('Kemahalan buat di ${loc.name}!');
      }
    }

    final revenue = sold * _pricePerPcs;
    final profit = revenue - _plannedTotalExpense;
    _cash += revenue;
    _reputation = (_reputation + (happy * 0.015) - (queueDrop * 0.02)).clamp(0.5, 5.0);

    // Sisa stok basi
    if ((_upgrades['kulkas'] ?? 0) == 0) {
      _stockAyam = 0;
      _stockTepung = 0;
      _stockSambal = 0;
    } else {
      _stockAyam = (_stockAyam * 0.5).floor();
      _stockTepung = (_stockTepung * 0.5).floor();
      _stockSambal = (_stockSambal * 0.5).floor();
    }

    final finishedDay = _currentDay;
    _currentDay += 1;
    _queuedUpgrades.clear();
    _pendingActions.add(action);
    _saveLocalState();

    // Tampilkan Dialog Animasi Hasil Hari Ini
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SimulationScreen(
          day: finishedDay,
          locationName: loc.name,
          weatherLabel: weather.label,
          traffic: totalTraffic,
          sold: sold,
          queueDrop: queueDrop,
          revenue: revenue,
          expenses: _plannedTotalExpense,
          profit: profit,
          comments: comments,
        ),
      ),
    ).then((_) {
      setState(() {});
      if (_jwtToken != null) _syncToServer();
    });
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hari #$_currentDay • ${_todayWeather.label}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(
              'Saldo: ${formatRp(_cash)} • ⭐ ${_reputation.toStringAsFixed(2)}',
              style: TextStyle(fontSize: 12, color: Colors.amber[300]),
            ),
          ],
        ),
        actions: [
          if (_pendingActions.isNotEmpty)
            Badge(
              label: Text('${_pendingActions.length}'),
              child: IconButton(
                icon: _syncing
                    ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.cloud_upload),
                onPressed: _syncing ? null : _syncToServer,
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.cloud_done, color: Colors.greenAccent),
              onPressed: _syncToServer,
            ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildPrepTab(),
          _buildUpgradeTab(),
          _buildLeaderboardTab(),
          _buildAccountTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
          if (i == 2 && _jwtToken != null) _fetchLeaderboard();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront), label: 'Jualan'),
          NavigationDestination(icon: Icon(Icons.upgrade), label: 'Upgrade'),
          NavigationDestination(icon: Icon(Icons.leaderboard), label: 'Rank'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Akun'),
        ],
      ),
    );
  }

  Widget _buildPrepTab() {
    final loc = _selectedLocation;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: ListTile(
            leading: Icon(_todayWeather.icon, color: Colors.amber, size: 32),
            title: Text('Cuaca Hari Ini: ${_todayWeather.label}'),
            subtitle: Text(
              'Trafik ${_todayWeather.trafficMult}x | Bonus Harga ${formatRp(_todayWeather.priceBonus)}',
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text('1. Pilih Lokasi Jualan', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kLocations.map((l) {
            final selected = l.id == _selectedLocId;
            return ChoiceChip(
              label: Text('${l.name} (${l.rent == 0 ? "Gratis" : formatRp(l.rent)})'),
              selected: selected,
              onSelected: (_) => setState(() => _selectedLocId = l.id),
            );
          }).toList(),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(loc.desc, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ),
        const SizedBox(height: 14),
        const Text('2. Atur Resep & Harga Jual', style: TextStyle(fontWeight: FontWeight.bold)),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _sliderRow('Level Bumbu', _recipeBumbu, 1, 3, (v) => setState(() => _recipeBumbu = v)),
                _sliderRow('Level Sambal', _recipeSambal, 1, 3, (v) => setState(() => _recipeSambal = v)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Harga per Potong'),
                    Text(formatRp(_pricePerPcs),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber)),
                  ],
                ),
                Slider(
                  value: _pricePerPcs.toDouble(),
                  min: 5000,
                  max: 30000,
                  divisions: 25,
                  onChanged: (v) => setState(() => _pricePerPcs = (v / 1000).round() * 1000),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('3. Belanja Stok Hari Ini', style: TextStyle(fontWeight: FontWeight.bold)),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _stockCounter('Ayam (Rp6.000)', _buyAyam, _stockAyam,
                    (v) => setState(() => _buyAyam = v)),
                _stockCounter('Tepung (Rp1.500)', _buyTepung, _stockTepung,
                    (v) => setState(() => _buyTepung = v)),
                _stockCounter('Sambal (Rp1.000)', _buySambal, _stockSambal,
                    (v) => setState(() => _buySambal = v)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: Colors.deepOrange,
          ),
          icon: const Icon(Icons.local_fire_department),
          label: Text(
            'BUKA GEROBAK! (Modal ${formatRp(_plannedTotalExpense)})',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          onPressed: _startDay,
        ),
      ],
    );
  }

  Widget _sliderRow(String label, int val, int min, int max, ValueChanged<int> onChanged) {
    return Row(
      children: [
        SizedBox(width: 110, child: Text('$label ($val/$max)')),
        Expanded(
          child: Slider(
            value: val.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
      ],
    );
  }

  Widget _stockCounter(String label, int buyVal, int current, ValueChanged<int> onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('$label • Sisa: $current'),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: buyVal >= 5 ? () => onChanged(buyVal - 5) : null,
            ),
            SizedBox(width: 30, child: Text('$buyVal', textAlign: TextAlign.center)),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => onChanged(buyVal + 5),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUpgradeTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: kUpgrades.map((u) {
        final curLvl = _upgrades[u.key] ?? 0;
        final queued = _queuedUpgrades.contains(u.key);
        final isMax = curLvl >= u.max;
        return Card(
          child: ListTile(
            title: Text('${u.name} (Lv $curLvl/${u.max})'),
            subtitle: Text('${u.desc}\nHarga: ${formatRp(u.cost)}'),
            isThreeLine: true,
            trailing: isMax
                ? const Chip(label: Text('MAX'))
                : FilledButton(
                    onPressed: () {
                      setState(() {
                        if (queued) {
                          _queuedUpgrades.remove(u.key);
                        } else {
                          _queuedUpgrades.add(u.key);
                        }
                      });
                    },
                    child: Text(queued ? 'Batal' : 'Beli'),
                  ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLeaderboardTab() {
    if (_jwtToken == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 64, color: Colors.amber),
            const SizedBox(height: 12),
            const Text('Login Google untuk melihat Rank Global'),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.login),
              label: const Text('Login dengan Google'),
              onPressed: _signInWithGoogle,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchLeaderboard,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (_myRank != null)
            Card(
              color: Colors.deepOrange.withOpacity(0.25),
              child: ListTile(
                leading: const Icon(Icons.stars, color: Colors.amber),
                title: Text('Peringkat Kamu: #$_myRank'),
                subtitle: Text('$_displayName'),
              ),
            ),
          const SizedBox(height: 8),
          ..._leaderboard.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final row = entry.value;
            return Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('#$idx')),
                title: Text(row['display_name'] ?? 'Pemain'),
                subtitle: Text('${row['rank_tier']} • Hari #${row['highest_day']}'),
                trailing: Text(
                  formatRp(row['net_worth']),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAccountTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.account_circle, size: 40),
            title: Text(_displayName ?? 'Mode Offline (Tamu)'),
            subtitle: Text(_email ?? 'Progres disimpan lokal di HP'),
          ),
        ),
        const SizedBox(height: 12),
        if (_jwtToken == null)
          FilledButton.icon(
            icon: const Icon(Icons.login),
            label: const Text('Login dengan Google'),
            onPressed: _syncing ? null : _signInWithGoogle,
          )
        else ...[
          FilledButton.icon(
            icon: const Icon(Icons.sync),
            label: Text('Sync ke Server (${_pendingActions.length} hari pending)'),
            onPressed: _syncing ? null : _syncToServer,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            label: const Text('Keluar Akun'),
            onPressed: () async {
              await _googleSignIn.signOut();
              _jwtToken = null;
              _displayName = null;
              _email = null;
              await _saveLocalState();
              setState(() {});
            },
          ),
          const SizedBox(height: 24),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            icon: const Icon(Icons.delete_forever),
            label: const Text('Hapus Akun & Data Server'),
            onPressed: _deleteAccount,
          ),
        ],
      ],
    );
  }
}

// ==========================================
// LAYAR SIMULASI SIANG (ANIMASI + KOMENTAR)
// ==========================================
class SimulationScreen extends StatefulWidget {
  final int day;
  final String locationName;
  final String weatherLabel;
  final int traffic;
  final int sold;
  final int queueDrop;
  final int revenue;
  final int expenses;
  final int profit;
  final List<String> comments;

  const SimulationScreen({
    super.key,
    required this.day,
    required this.locationName,
    required this.weatherLabel,
    required this.traffic,
    required this.sold,
    required this.queueDrop,
    required this.revenue,
    required this.expenses,
    required this.profit,
    required this.comments,
  });

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen> {
  double _progress = 0.0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 80), (t) {
      setState(() {
        _progress += 0.04;
        if (_progress >= 1.0) {
          _progress = 1.0;
          t.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = 8 + (_progress * 12).floor();
    final curSold = (widget.sold * _progress).round();
    final curComment = widget.comments.isEmpty
        ? 'Gerobak sepi...'
        : widget.comments[
            ((_progress * widget.comments.length).floor()).clamp(0, widget.comments.length - 1)];

    return Scaffold(
      appBar: AppBar(title: Text('Simulasi Hari #${widget.day}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('${hour.toString().padLeft(2, '0')}:00 WIB',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            Text('${widget.locationName} • ${widget.weatherLabel}'),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progress, minHeight: 10),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.deepOrange),
              ),
              child: Column(
                children: [
                  const Icon(Icons.fastfood, size: 54, color: Colors.amber),
                  const SizedBox(height: 8),
                  Text('"$curComment"',
                      style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 15)),
                  const SizedBox(height: 8),
                  Text('Terjual: $curSold / ${widget.traffic} orang lewat',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_progress >= 1.0) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _summaryRow('Omzet', formatRp(widget.revenue), Colors.greenAccent),
                      _summaryRow('Modal + Sewa', '-${formatRp(widget.expenses)}', Colors.redAccent),
                      const Divider(),
                      _summaryRow(
                        'Profit Bersih',
                        formatRp(widget.profit),
                        widget.profit >= 0 ? Colors.amber : Colors.red,
                      ),
                      if (widget.queueDrop > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${widget.queueDrop} pembeli kabur karena antre (upgrade Kompor!)',
                            style: const TextStyle(fontSize: 12, color: Colors.orangeAccent),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Lanjut ke Hari Berikutnya'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String val, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(val, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}
