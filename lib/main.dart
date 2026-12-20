import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const AyamGorengApp());
}

class AyamGorengApp extends StatelessWidget {
  const AyamGorengApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Juragan Ayam Goreng',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF1E1B24),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFB703),
          secondary: Color(0xFFFB8500),
        ),
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int day = 1;
  int money = 150000;
  int stockAyam = 15;
  int pricePerPiece = 10000;
  int soldToday = 0;
  int cartLevel = 1;
  bool isOpen = false;
  int hour = 8;
  int animTick = 0;
  bool customerVisible = false;
  double customerX = -2;
  Color customerColor = const Color(0xFF4CC9F0);
  String logMessage = 'Pagi! Atur stok & harga, lalu buka gerobak.';

  Timer? _gameTimer;
  Timer? _animTimer;
  final Random _rng = Random();

  final List<Color> _shirtColors = const [
    Color(0xFF4CC9F0),
    Color(0xFFF72585),
    Color(0xFF80ED99),
    Color(0xFFF9C74F),
    Color(0xFFB5179E),
  ];

  void toggleOpen() {
    if (isOpen) {
      _closeShop();
      return;
    }
    if (stockAyam <= 0) {
      setState(() => logMessage = 'Stok ayam habis! Beli dulu sebelum buka.');
      return;
    }

    setState(() {
      isOpen = true;
      hour = 8;
      soldToday = 0;
      customerVisible = true;
      customerX = -2;
      logMessage = 'Gerobak buka! Menunggu pembeli...';
    });

    _animTimer?.cancel();
    _animTimer = Timer.periodic(const Duration(milliseconds: 220), (timer) {
      if (!mounted || !isOpen) return;
      setState(() {
        animTick++;
        if (customerVisible) {
          customerX += 1.2;
          if (customerX > 25) {
            customerX = -2;
            customerColor = _shirtColors[_rng.nextInt(_shirtColors.length)];
          }
        }
      });
    });

    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(const Duration(milliseconds: 1100), (timer) {
      if (!mounted) return;
      setState(() {
        hour++;
        _simulateCustomer();
        if (hour >= 20 || stockAyam <= 0) {
          _closeShop();
        }
      });
    });
  }

  void _simulateCustomer() {
    if (stockAyam <= 0) return;

    int fairPrice = 10000 + (cartLevel - 1) * 2000;
    double buyChance = 0.75;
    if (pricePerPiece > fairPrice) {
      buyChance -= (pricePerPiece - fairPrice) / 10000;
    } else if (pricePerPiece < fairPrice) {
      buyChance += 0.15;
    }
    buyChance = buyChance.clamp(0.1, 0.95);

    if (_rng.nextDouble() < buyChance) {
      int qty = _rng.nextInt(2) + 1;
      qty = qty > stockAyam ? stockAyam : qty;
      stockAyam -= qty;
      soldToday += qty;
      money += qty * pricePerPiece;
      logMessage = 'Pembeli borong $qty potong! (+Rp${qty * pricePerPiece})';
    } else {
      logMessage = 'Pelanggan lewat... mungkin harga terlalu tinggi?';
    }
  }

  void _closeShop() {
    _gameTimer?.cancel();
    _animTimer?.cancel();
    setState(() {
      isOpen = false;
      customerVisible = false;
      day++;
      int omzet = soldToday * pricePerPiece;
      logMessage = 'Tutup! Hari ini laku $soldToday potong (Omzet: Rp$omzet).';
    });
  }

  void buyStock(int qty, int cost) {
    if (money < cost) {
      setState(() => logMessage = 'Uang belum cukup untuk kulakan!');
      return;
    }
    setState(() {
      money -= cost;
      stockAyam += qty;
      logMessage = 'Kulakan +$qty potong ayam (-Rp$cost).';
    });
  }

  void upgradeCart() {
    int cost = cartLevel * 200000;
    if (money < cost) {
      setState(() => logMessage = 'Butuh Rp$cost untuk upgrade gerobak!');
      return;
    }
    setState(() {
      money -= cost;
      cartLevel++;
      logMessage = 'Mantap! Gerobak naik ke Level $cartLevel.';
    });
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _animTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _hudChip('HARI $day', Icons.calendar_today),
                  _hudChip('${hour.toString().padLeft(2, '0')}:00', Icons.access_time),
                  _hudChip('Rp$money', Icons.payments),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B2D42),
                    border: Border.all(color: const Color(0xFFFFB703), width: 4),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(240, 180),
                        painter: PixelCartPainter(
                          cartLevel: cartLevel,
                          hasStock: stockAyam > 0,
                          isOpen: isOpen,
                          animTick: animTick,
                          customerVisible: customerVisible,
                          customerX: customerX,
                          customerColor: customerColor,
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          color: isOpen ? Colors.green[700] : Colors.red[700],
                          child: Text(
                            isOpen ? 'BUKA' : 'TUTUP',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: const Color(0xFF141118),
                child: Text(
                  '> $logMessage',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    color: Color(0xFF8ECAE6),
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Stok Ayam: $stockAyam pcs',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: isOpen
                            ? null
                            : () => setState(() {
                                  if (pricePerPiece > 5000) pricePerPiece -= 1000;
                                }),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        'Rp$pricePerPiece',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFB703),
                        ),
                      ),
                      IconButton(
                        onPressed: isOpen
                            ? null
                            : () => setState(() => pricePerPiece += 1000),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isOpen ? null : () => buyStock(10, 50000),
                      child: const Text(
                        'Beli 10 Ayam\n(Rp50rb)',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isOpen ? null : upgradeCart,
                      child: Text(
                        'Upgrade Lv.${cartLevel + 1}\n(Rp${cartLevel * 200}rb)',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isOpen ? Colors.red[700] : const Color(0xFFFB8500),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: toggleOpen,
                  child: Text(
                    isOpen ? 'TUTUP LEBIH AWAL' : 'BUKA GEROBAK SEKARANG',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hudChip(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141118),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFFFFB703)),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }
}

class PixelCartPainter extends CustomPainter {
  final int cartLevel;
  final bool hasStock;
  final bool isOpen;
  final int animTick;
  final bool customerVisible;
  final double customerX;
  final Color customerColor;

  PixelCartPainter({
    required this.cartLevel,
    required this.hasStock,
    required this.isOpen,
    required this.animTick,
    required this.customerVisible,
    required this.customerX,
    required this.customerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double p = 10;
    final paint = Paint();

    void rect(double x, double y, double w, double h, Color color) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x * p, y * p, w * p, h * p), paint);
    }

    // Aspal / Tanah
    rect(0, 15, 24, 3, const Color(0xFF3A3A4A));

    // Atap Gerobak
    Color roofColor = cartLevel == 1
        ? const Color(0xFFD62828)
        : (cartLevel == 2 ? const Color(0xFF219EBC) : const Color(0xFFFFB703));
    rect(3, 3, 18, 2, roofColor);
    rect(4, 2, 16, 1, roofColor.withOpacity(0.8));

    // Tiang
    rect(4, 5, 1, 5, const Color(0xFF8D5524));
    rect(19, 5, 1, 5, const Color(0xFF8D5524));

    // Lampu Gantung saat Buka
    if (isOpen) {
      rect(11, 5, 2, 1, const Color(0xFFFFE66D));
      rect(10, 6, 4, 1, const Color(0x44FFE66D));
    }

    // Badan Gerobak
    rect(4, 10, 16, 4, const Color(0xFFC68642));
    rect(4, 10, 16, 1, const Color(0xFFE0AC69));

    // Etalase Kaca & Ayam Goreng
    rect(6, 7, 7, 3, const Color(0x44A8DADC));
    if (hasStock) {
      rect(7, 8, 2, 1, const Color(0xFFFB8500));
      rect(10, 8, 2, 1, const Color(0xFFFFB703));
      rect(8, 7, 2, 1, const Color(0xFFD66A00));
    }

    // Wajan Penggorengan & Animasi Asap
    rect(14, 9, 4, 1, const Color(0xFF222222));
    if (isOpen) {
      rect(15, 8, 2, 1, const Color(0xFFFFD166));
      double smokeOffset = (animTick % 3).toDouble();
      rect(15 + (smokeOffset * 0.3), 6 - smokeOffset, 1, 1, const Color(0x88FFFFFF));
      rect(17 - (smokeOffset * 0.2), 5 - smokeOffset, 1, 1, const Color(0x55FFFFFF));
    }

    // Roda Gerobak
    rect(6, 14, 3, 2, const Color(0xFF1B1B1B));
    rect(7, 14.5, 1, 1, const Color(0xFF888888));
    rect(15, 14, 3, 2, const Color(0xFF1B1B1B));
    rect(16, 14.5, 1, 1, const Color(0xFF888888));

    // Animasi Pelanggan Pixel Berjalan
    if (customerVisible && customerX >= 0 && customerX <= 22) {
      double bob = (animTick % 2 == 0) ? 0 : -0.4;
      // Kepala
      rect(customerX, 11 + bob, 2, 2, const Color(0xFFFFDBAC));
      // Baju
      rect(customerX, 13 + bob, 2, 2, customerColor);
      // Kaki
      rect(customerX, 15, 0.8, 1, const Color(0xFF111111));
      rect(customerX + 1.2, 15, 0.8, 1, const Color(0xFF111111));
    }
  }

  @override
  bool shouldRepaint(covariant PixelCartPainter oldDelegate) => true;
}
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const AyamGorengApp());
}

class AyamGorengApp extends StatelessWidget {
  const AyamGorengApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Juragan Ayam Goreng',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF1E1B24),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFB703),
          secondary: Color(0xFFFB8500),
        ),
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int day = 1;
  int money = 150000;
  int stockAyam = 15;
  int pricePerPiece = 10000;
  int soldToday = 0;
  int cartLevel = 1;
  bool isOpen = false;
  int hour = 8;
  int animTick = 0;
  bool customerVisible = false;
  double customerX = -2;
  Color customerColor = const Color(0xFF4CC9F0);
  String logMessage = 'Pagi! Atur stok & harga, lalu buka gerobak.';

  Timer? _gameTimer;
  Timer? _animTimer;
  final Random _rng = Random();

  final List<Color> _shirtColors = const [
    Color(0xFF4CC9F0),
    Color(0xFFF72585),
    Color(0xFF80ED99),
    Color(0xFFF9C74F),
    Color(0xFFB5179E),
  ];

  void toggleOpen() {
    if (isOpen) {
      _closeShop();
      return;
    }
    if (stockAyam <= 0) {
      setState(() => logMessage = 'Stok ayam habis! Beli dulu sebelum buka.');
      return;
    }

    setState(() {
      isOpen = true;
      hour = 8;
      soldToday = 0;
      customerVisible = true;
      customerX = -2;
      logMessage = 'Gerobak buka! Menunggu pembeli...';
    });

    _animTimer?.cancel();
    _animTimer = Timer.periodic(const Duration(milliseconds: 220), (timer) {
      if (!mounted || !isOpen) return;
      setState(() {
        animTick++;
        if (customerVisible) {
          customerX += 1.2;
          if (customerX > 25) {
            customerX = -2;
            customerColor = _shirtColors[_rng.nextInt(_shirtColors.length)];
          }
        }
      });
    });

    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(const Duration(milliseconds: 1100), (timer) {
      if (!mounted) return;
      setState(() {
        hour++;
        _simulateCustomer();
        if (hour >= 20 || stockAyam <= 0) {
          _closeShop();
        }
      });
    });
  }

  void _simulateCustomer() {
    if (stockAyam <= 0) return;

    int fairPrice = 10000 + (cartLevel - 1) * 2000;
    double buyChance = 0.75;
    if (pricePerPiece > fairPrice) {
      buyChance -= (pricePerPiece - fairPrice) / 10000;
    } else if (pricePerPiece < fairPrice) {
      buyChance += 0.15;
    }
    buyChance = buyChance.clamp(0.1, 0.95);

    if (_rng.nextDouble() < buyChance) {
      int qty = _rng.nextInt(2) + 1;
      qty = qty > stockAyam ? stockAyam : qty;
      stockAyam -= qty;
      soldToday += qty;
      money += qty * pricePerPiece;
      logMessage = 'Pembeli borong $qty potong! (+Rp${qty * pricePerPiece})';
    } else {
      logMessage = 'Pelanggan lewat... mungkin harga terlalu tinggi?';
    }
  }

  void _closeShop() {
    _gameTimer?.cancel();
    _animTimer?.cancel();
    setState(() {
      isOpen = false;
      customerVisible = false;
      day++;
      int omzet = soldToday * pricePerPiece;
      logMessage = 'Tutup! Hari ini laku $soldToday potong (Omzet: Rp$omzet).';
    });
  }

  void buyStock(int qty, int cost) {
    if (money < cost) {
      setState(() => logMessage = 'Uang belum cukup untuk kulakan!');
      return;
    }
    setState(() {
      money -= cost;
      stockAyam += qty;
      logMessage = 'Kulakan +$qty potong ayam (-Rp$cost).';
    });
  }

  void upgradeCart() {
    int cost = cartLevel * 200000;
    if (money < cost) {
      setState(() => logMessage = 'Butuh Rp$cost untuk upgrade gerobak!');
      return;
    }
    setState(() {
      money -= cost;
      cartLevel++;
      logMessage = 'Mantap! Gerobak naik ke Level $cartLevel.';
    });
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _animTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _hudChip('HARI $day', Icons.calendar_today),
                  _hudChip('${hour.toString().padLeft(2, '0')}:00', Icons.access_time),
                  _hudChip('Rp$money', Icons.payments),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B2D42),
                    border: Border.all(color: const Color(0xFFFFB703), width: 4),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(240, 180),
                        painter: PixelCartPainter(
                          cartLevel: cartLevel,
                          hasStock: stockAyam > 0,
                          isOpen: isOpen,
                          animTick: animTick,
                          customerVisible: customerVisible,
                          customerX: customerX,
                          customerColor: customerColor,
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          color: isOpen ? Colors.green[700] : Colors.red[700],
                          child: Text(
                            isOpen ? 'BUKA' : 'TUTUP',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: const Color(0xFF141118),
                child: Text(
                  '> $logMessage',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    color: Color(0xFF8ECAE6),
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Stok Ayam: $stockAyam pcs',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: isOpen
                            ? null
                            : () => setState(() {
                                  if (pricePerPiece > 5000) pricePerPiece -= 1000;
                                }),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        'Rp$pricePerPiece',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFB703),
                        ),
                      ),
                      IconButton(
                        onPressed: isOpen
                            ? null
                            : () => setState(() => pricePerPiece += 1000),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isOpen ? null : () => buyStock(10, 50000),
                      child: const Text(
                        'Beli 10 Ayam\n(Rp50rb)',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isOpen ? null : upgradeCart,
                      child: Text(
                        'Upgrade Lv.${cartLevel + 1}\n(Rp${cartLevel * 200}rb)',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isOpen ? Colors.red[700] : const Color(0xFFFB8500),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: toggleOpen,
                  child: Text(
                    isOpen ? 'TUTUP LEBIH AWAL' : 'BUKA GEROBAK SEKARANG',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hudChip(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141118),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFFFFB703)),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }
}

class PixelCartPainter extends CustomPainter {
  final int cartLevel;
  final bool hasStock;
  final bool isOpen;
  final int animTick;
  final bool customerVisible;
  final double customerX;
  final Color customerColor;

  PixelCartPainter({
    required this.cartLevel,
    required this.hasStock,
    required this.isOpen,
    required this.animTick,
    required this.customerVisible,
    required this.customerX,
    required this.customerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double p = 10;
    final paint = Paint();

    void rect(double x, double y, double w, double h, Color color) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x * p, y * p, w * p, h * p), paint);
    }

    // Aspal / Tanah
    rect(0, 15, 24, 3, const Color(0xFF3A3A4A));

    // Atap Gerobak
    Color roofColor = cartLevel == 1
        ? const Color(0xFFD62828)
        : (cartLevel == 2 ? const Color(0xFF219EBC) : const Color(0xFFFFB703));
    rect(3, 3, 18, 2, roofColor);
    rect(4, 2, 16, 1, roofColor.withOpacity(0.8));

    // Tiang
    rect(4, 5, 1, 5, const Color(0xFF8D5524));
    rect(19, 5, 1, 5, const Color(0xFF8D5524));

    // Lampu Gantung saat Buka
    if (isOpen) {
      rect(11, 5, 2, 1, const Color(0xFFFFE66D));
      rect(10, 6, 4, 1, const Color(0x44FFE66D));
    }

    // Badan Gerobak
    rect(4, 10, 16, 4, const Color(0xFFC68642));
    rect(4, 10, 16, 1, const Color(0xFFE0AC69));

    // Etalase Kaca & Ayam Goreng
    rect(6, 7, 7, 3, const Color(0x44A8DADC));
    if (hasStock) {
      rect(7, 8, 2, 1, const Color(0xFFFB8500));
      rect(10, 8, 2, 1, const Color(0xFFFFB703));
      rect(8, 7, 2, 1, const Color(0xFFD66A00));
    }

    // Wajan Penggorengan & Animasi Asap
    rect(14, 9, 4, 1, const Color(0xFF222222));
    if (isOpen) {
      rect(15, 8, 2, 1, const Color(0xFFFFD166));
      double smokeOffset = (animTick % 3).toDouble();
      rect(15 + (smokeOffset * 0.3), 6 - smokeOffset, 1, 1, const Color(0x88FFFFFF));
      rect(17 - (smokeOffset * 0.2), 5 - smokeOffset, 1, 1, const Color(0x55FFFFFF));
    }

    // Roda Gerobak
    rect(6, 14, 3, 2, const Color(0xFF1B1B1B));
    rect(7, 14.5, 1, 1, const Color(0xFF888888));
    rect(15, 14, 3, 2, const Color(0xFF1B1B1B));
    rect(16, 14.5, 1, 1, const Color(0xFF888888));

    // Animasi Pelanggan Pixel Berjalan
    if (customerVisible && customerX >= 0 && customerX <= 22) {
      double bob = (animTick % 2 == 0) ? 0 : -0.4;
      // Kepala
      rect(customerX, 11 + bob, 2, 2, const Color(0xFFFFDBAC));
      // Baju
      rect(customerX, 13 + bob, 2, 2, customerColor);
      // Kaki
      rect(customerX, 15, 0.8, 1, const Color(0xFF111111));
      rect(customerX + 1.2, 15, 0.8, 1, const Color(0xFF111111));
    }
  }

  @override
  bool shouldRepaint(covariant PixelCartPainter oldDelegate) => true;
}
