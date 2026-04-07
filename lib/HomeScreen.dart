import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import "package:shared_preferences/shared_preferences.dart";
import 'dart:convert';
import 'ResultScreen.dart';
import 'HistoryScreen.dart';
import 'ProfileScreen.dart';

// ═════════════════════════════════════════════════════════════════════════════
// DATA MODEL
// ═════════════════════════════════════════════════════════════════════════════

class ScanResult {
  final String productName;
  final String brand;
  final bool isGenuine;
  final DateTime scannedAt;
  final String barcode;

  const ScanResult({
    required this.productName,
    required this.brand,
    required this.isGenuine,
    required this.scannedAt,
    required this.barcode,
  });

  Map<String, dynamic> toJson() => {
    'productName': productName,
    'brand': brand,
    'isGenuine': isGenuine,
    'scannedAt': scannedAt.toIso8601String(),
    'barcode': barcode,
  };

  factory ScanResult.fromJson(Map<String, dynamic> json) => ScanResult(
    productName: json['productName'] ?? 'Unknown Product',
    brand: json['brand'] ?? 'Unknown Brand',
    isGenuine: json['isGenuine'] ?? true,
    scannedAt: DateTime.parse(json['scannedAt']),
    barcode: json['barcode'] ?? '',
  );
}

// ═════════════════════════════════════════════════════════════════════════════
// SCAN HISTORY — PERSISTENT STORAGE
// ═════════════════════════════════════════════════════════════════════════════

class ScanHistory {
  static const _storageKey = 'safe_scan_history';
  static List<ScanResult> items = [];

  // Load from device storage on app start
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final List<dynamic> decoded = jsonDecode(raw);
        items = decoded
            .map((e) => ScanResult.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {
      items = [];
    }
  }

  // Save full list to device storage
  static Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _storageKey, jsonEncode(items.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  // Add new scan — skip duplicates within 1 minute
  static Future<void> add(ScanResult result) async {
    final isDuplicate = items.any((s) =>
    s.barcode == result.barcode &&
        DateTime.now().difference(s.scannedAt).inMinutes < 1);
    if (!isDuplicate) {
      items.insert(0, result);
      await save();
    }
  }

  static Future<void> removeAt(int index) async {
    items.removeAt(index);
    await save();
  }

  static Future<void> clearAll() async {
    items.clear();
    await save();
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// HOME SCREEN
// ═════════════════════════════════════════════════════════════════════════════

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _primaryGreen = Color(0xFF2E7D32);
  static const _lightGreen = Color(0xFF4CAF50);
  static const _bgColor = Color(0xFFF1F8E9);
  static const _dangerRed = Color(0xFFD32F2F);
  bool _isLoading = true;

  static const _tips = [
    '🧪 Always check for FSSAI license on packaged food.',
    '📦 Verify the seal is intact before buying.',
    '🔍 QR codes on genuine products have sharp, clear prints.',
    '📅 Cross-check expiry date with the QR scan result.',
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    await ScanHistory.load();
    if (mounted) setState(() => _isLoading = false);
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: _isLoading
          ? const Center(
          child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
          : CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 20),
                _buildStatsRow(),
                const SizedBox(height: 24),
                _buildScanButton(context),
                const SizedBox(height: 28),
                _buildTipCard(),
                const SizedBox(height: 28),
                _buildRecentScans(context),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: _primaryGreen,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.qr_code_scanner,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 8),
          const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Safe Scan',
                  style: TextStyle(color: Colors.white, fontSize: 18,
                      fontWeight: FontWeight.w800, letterSpacing: 0.3)),
              Text('Food Safety Checker',
                  style: TextStyle(color: Colors.white70, fontSize: 10,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ]),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(children: [
            Positioned(right: -30, top: -30,
                child: Container(width: 140, height: 140,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.06)))),
            Positioned(right: 30, bottom: 10,
                child: Container(width: 70, height: 70,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.05)))),
          ]),
        ),
      ),
      actions: [
        IconButton(icon: const Icon(Icons.notifications_outlined,
            color: Colors.white), onPressed: () {}),
        IconButton(icon: const Icon(Icons.account_circle_outlined,
            color: Colors.white), onPressed: () {}),
      ],
    );
  }

  Widget _buildStatsRow() {
    final total = ScanHistory.items.length;
    final genuine = ScanHistory.items.where((s) => s.isGenuine).length;
    final fake = total - genuine;
    return Row(children: [
      _StatCard(label: 'Total Scanned', value: '$total',
          icon: Icons.qr_code_2, color: _primaryGreen),
      const SizedBox(width: 12),
      _StatCard(label: 'Genuine', value: '$genuine',
          icon: Icons.verified, color: _lightGreen),
      const SizedBox(width: 12),
      _StatCard(label: 'Fake', value: '$fake',
          icon: Icons.dangerous_outlined, color: _dangerRed),
    ]);
  }

  Widget _buildScanButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const QRScannerScreen()))
          .then((_) => _refresh()),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(
              color: const Color(0xFF2E7D32).withOpacity(0.35),
              blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Column(children: [
          Container(
            width: 88, height: 88,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20)),
            child: Stack(children: [
              ..._buildCornerAccents(),
              const Center(child: Icon(Icons.qr_code_scanner,
                  color: Colors.white, size: 44)),
            ]),
          ),
          const SizedBox(height: 16),
          const Text('Tap to Scan Product',
              style: TextStyle(color: Colors.white, fontSize: 20,
                  fontWeight: FontWeight.w800, letterSpacing: 0.2)),
          const SizedBox(height: 6),
          Text('Point camera at product QR code or barcode',
              style: TextStyle(color: Colors.white.withOpacity(0.8),
                  fontSize: 13, fontWeight: FontWeight.w500)),
        ]),
      ),
    );
  }

  List<Widget> _buildCornerAccents() {
    const s = 16.0; const t = 3.0;
    const c = Colors.white; const o = 8.0;
    return [
      Positioned(top: o, left: o, child: Container(width: s, height: s,
          decoration: const BoxDecoration(border: Border(
              top: BorderSide(color: c, width: t),
              left: BorderSide(color: c, width: t))))),
      Positioned(top: o, right: o, child: Container(width: s, height: s,
          decoration: const BoxDecoration(border: Border(
              top: BorderSide(color: c, width: t),
              right: BorderSide(color: c, width: t))))),
      Positioned(bottom: o, left: o, child: Container(width: s, height: s,
          decoration: const BoxDecoration(border: Border(
              bottom: BorderSide(color: c, width: t),
              left: BorderSide(color: c, width: t))))),
      Positioned(bottom: o, right: o, child: Container(width: s, height: s,
          decoration: const BoxDecoration(border: Border(
              bottom: BorderSide(color: c, width: t),
              right: BorderSide(color: c, width: t))))),
    ];
  }

  Widget _buildTipCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFA5D6A7), width: 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: _primaryGreen,
                  borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.lightbulb_outline,
                  color: Colors.white, size: 16)),
          const SizedBox(width: 8),
          const Text('Food Safety Tips',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                  color: Color(0xFF1B5E20))),
        ]),
        const SizedBox(height: 12),
        ..._tips.map((tip) => Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Text(tip, style: const TextStyle(fontSize: 12.5,
              color: Color(0xFF388E3C), height: 1.5)),
        )),
      ]),
    );
  }

  Widget _buildRecentScans(BuildContext context) {
    final recent = ScanHistory.items.take(3).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Recent Scans',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800,
                color: Color(0xFF1B5E20))),
        TextButton(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const HistoryScreen()))
              .then((_) => _refresh()),
          child: const Text('See all',
              style: TextStyle(color: Color(0xFF2E7D32),
                  fontWeight: FontWeight.w600, fontSize: 13)),
        ),
      ]),
      const SizedBox(height: 8),
      if (recent.isEmpty)
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Icon(Icons.qr_code_scanner_outlined,
                  size: 48, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text('No scans yet.\nScan a product to get started!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
            ]),
          ),
        )
      else
        ...recent.map((scan) => _ScanItemCard(scan: scan)),
    ]);
  }

  Widget _buildBottomNav(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 0,
      selectedItemColor: _primaryGreen,
      unselectedItemColor: Colors.grey,
      backgroundColor: Colors.white,
      elevation: 12,
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle:
      const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
      onTap: (index) {
        if (index == 1) {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const QRScannerScreen()))
              .then((_) => _refresh());
        } else if (index == 2) {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const HistoryScreen()))
              .then((_) => _refresh());
        } else if (index == 3) {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ProfileScreen()))
              .then((_) => _refresh());
        }
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.qr_code_scanner_outlined),
            activeIcon: Icon(Icons.qr_code_scanner), label: 'Scan'),
        BottomNavigationBarItem(icon: Icon(Icons.history_outlined),
            activeIcon: Icon(Icons.history), label: 'History'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person), label: 'Profile'),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// QR SCANNER SCREEN
// ═════════════════════════════════════════════════════════════════════════════

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  MobileScannerController? _cameraController;
  bool _torchOn = false;
  bool _isProcessing = false;
  bool _hasPermission = false;
  String _scanMode = 'QR Code';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
    _requestCameraPermission();
  }

  Future<void> _requestCameraPermission() async {
    final status = await Permission.camera.request();
    if (mounted) {
      setState(() => _hasPermission = status.isGranted);
      if (status.isGranted) {
        _cameraController = MobileScannerController(
          detectionSpeed: DetectionSpeed.noDuplicates,
          facing: CameraFacing.back,
          torchEnabled: false,
        );
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  void _onQRDetected(String code) {
    if (_isProcessing || code.isEmpty) return;
    setState(() => _isProcessing = true);
    _cameraController?.stop();

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() => _isProcessing = false);

      // ✅ Pass a callback to ResultScreen to save history after product loads
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            barcode: code,
            onProductLoaded: (name, brand, isGenuine) async {
              await ScanHistory.add(ScanResult(
                productName: name,
                brand: brand,
                isGenuine: isGenuine,
                scannedAt: DateTime.now(),
                barcode: code,
              ));
            },
          ),
        ),
      ).then((_) => _cameraController?.start());
    });
  }

  void _toggleTorch() {
    setState(() => _torchOn = !_torchOn);
    _cameraController?.toggleTorch();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        _buildCameraView(),
        _buildTopBar(context),
        _buildScanOverlay(),
        _buildBottomControls(),
        if (_isProcessing) _buildProcessingOverlay(),
      ]),
    );
  }

  Widget _buildCameraView() {
    if (!_hasPermission) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.camera_alt_outlined,
                  color: Colors.white54, size: 64),
              const SizedBox(height: 20),
              const Text('Camera Permission Required',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 18,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text('Safe Scan needs camera access to scan product barcodes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.6), fontSize: 13)),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _requestCameraPermission,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Grant Permission'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => openAppSettings(),
                child: const Text('Open App Settings',
                    style: TextStyle(color: Colors.white54)),
              ),
            ]),
          ),
        ),
      );
    }
    if (_cameraController == null) {
      return const Center(child: CircularProgressIndicator(
          color: Color(0xFF4CAF50)));
    }
    return MobileScanner(
      controller: _cameraController!,
      onDetect: (capture) {
        final barcode = capture.barcodes.firstOrNull;
        if (barcode?.rawValue != null) _onQRDetected(barcode!.rawValue!);
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleIconButton(icon: Icons.arrow_back_ios_new,
                  onTap: () => Navigator.of(context).pop()),
              const Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Scan Product', style: TextStyle(color: Colors.white,
                    fontSize: 17, fontWeight: FontWeight.w700)),
                Text('Align QR code or barcode within the frame',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
              ]),
              _CircleIconButton(
                icon: _torchOn ? Icons.flash_on : Icons.flash_off,
                iconColor: _torchOn ? Colors.amber : Colors.white,
                onTap: _hasPermission ? _toggleTorch : () {},
              ),
            ]),
      ),
    );
  }

  Widget _buildScanOverlay() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 40),
        SizedBox(width: 260, height: 260,
          child: Stack(children: [
            Container(decoration: BoxDecoration(border: Border.all(
                color: Colors.white.withOpacity(0.08), width: 120))),
            ScaleTransition(scale: _pulseAnim,
                child: Stack(children: [
                  _Corner(position: CornerPosition.topLeft),
                  _Corner(position: CornerPosition.topRight),
                  _Corner(position: CornerPosition.bottomLeft),
                  _Corner(position: CornerPosition.bottomRight),
                ])),
            Center(child: Icon(Icons.qr_code_2,
                color: Colors.white.withOpacity(0.06), size: 100)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildBottomControls() {
    return Positioned(bottom: 0, left: 0, right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 48),
        decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.bottomCenter, end: Alignment.topCenter,
            colors: [Colors.black.withOpacity(0.95), Colors.transparent])),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisSize: MainAxisSize.min,
              children: ['QR Code', 'Barcode'].map((mode) {
                final selected = _scanMode == mode;
                return GestureDetector(
                  onTap: () => setState(() => _scanMode = mode),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 8),
                    decoration: BoxDecoration(
                        color: selected ? const Color(0xFF2E7D32)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8)),
                    child: Text(mode, style: TextStyle(
                        color: selected ? Colors.white : Colors.white54,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                        fontSize: 13)),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Text(_hasPermission
              ? 'Camera active — point at any barcode or QR code'
              : 'Camera permission required',
              style: TextStyle(color: Colors.white.withOpacity(0.5),
                  fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _buildProcessingOverlay() {
    return Container(color: Colors.black.withOpacity(0.7),
      child: Center(child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
        decoration: BoxDecoration(color: const Color(0xFF1B2A1C),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3))),
        child: const Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(color: Color(0xFF4CAF50), strokeWidth: 3),
          SizedBox(height: 18),
          Text('Barcode detected!', style: TextStyle(color: Colors.white,
              fontSize: 15, fontWeight: FontWeight.w600)),
          SizedBox(height: 6),
          Text('Fetching product info...',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
        ]),
      )),
    );
  }
}

// ── Corner Bracket ────────────────────────────────────────────────────────────

enum CornerPosition { topLeft, topRight, bottomLeft, bottomRight }

class _Corner extends StatelessWidget {
  final CornerPosition position;
  const _Corner({required this.position});

  @override
  Widget build(BuildContext context) {
    const size = 28.0; const thickness = 3.5;
    const color = Color(0xFF4CAF50);
    final isTop = position == CornerPosition.topLeft ||
        position == CornerPosition.topRight;
    final isLeft = position == CornerPosition.topLeft ||
        position == CornerPosition.bottomLeft;
    return Positioned(
      top: isTop ? 0 : null, bottom: isTop ? null : 0,
      left: isLeft ? 0 : null, right: isLeft ? null : 0,
      child: SizedBox(width: size, height: size,
          child: CustomPaint(painter: _CornerPainter(
              isTop: isTop, isLeft: isLeft,
              color: color, thickness: thickness))),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final bool isTop, isLeft;
  final Color color;
  final double thickness;
  const _CornerPainter({required this.isTop, required this.isLeft,
    required this.color, required this.thickness});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color..strokeWidth = thickness
      ..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    final w = size.width; final h = size.height;
    if (isTop && isLeft) {
      canvas.drawLine(Offset.zero, Offset(w, 0), p);
      canvas.drawLine(Offset.zero, Offset(0, h), p);
    } else if (isTop && !isLeft) {
      canvas.drawLine(const Offset(0, 0), Offset(w, 0), p);
      canvas.drawLine(Offset(w, 0), Offset(w, h), p);
    } else if (!isTop && isLeft) {
      canvas.drawLine(const Offset(0, 0), Offset(0, h), p);
      canvas.drawLine(Offset(0, h), Offset(w, h), p);
    } else {
      canvas.drawLine(Offset(w, 0), Offset(w, h), p);
      canvas.drawLine(Offset(0, h), Offset(w, h), p);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}

// ── Shared Widgets ────────────────────────────────────────────────────────────

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;
  const _CircleIconButton({required this.icon, required this.onTap,
    this.iconColor = Colors.white});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: onTap,
        child: Container(width: 42, height: 42,
            decoration: BoxDecoration(shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.12),
                border: Border.all(color: Colors.white.withOpacity(0.2))),
            child: Icon(icon, color: iconColor, size: 18)));
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value,
    required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: color.withOpacity(0.12),
              blurRadius: 12, offset: const Offset(0, 4))]),
      child: Column(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 20,
            fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10,
                color: Colors.grey, fontWeight: FontWeight.w600)),
      ]),
    ));
  }
}

class _ScanItemCard extends StatelessWidget {
  final ScanResult scan;
  const _ScanItemCard({required this.scan});

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final isGenuine = scan.isGenuine;
    final statusColor =
    isGenuine ? const Color(0xFF2E7D32) : const Color(0xFFD32F2F);
    final statusBg =
    isGenuine ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 8, offset: const Offset(0, 2))]),
      child: Row(children: [
        Container(width: 44, height: 44,
            decoration: BoxDecoration(color: statusBg,
                borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.inventory_2_outlined, color: statusColor, size: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(scan.productName,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700,
                      color: Color(0xFF1B2A1C)), overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text(scan.brand, style: const TextStyle(fontSize: 11.5,
                  color: Colors.grey, fontWeight: FontWeight.w500)),
            ])),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: statusBg,
                borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(isGenuine ? Icons.verified : Icons.cancel,
                  color: statusColor, size: 12),
              const SizedBox(width: 4),
              Text(isGenuine ? 'Genuine' : 'Fake',
                  style: TextStyle(color: statusColor,
                      fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 4),
          Text(_timeAgo(scan.scannedAt),
              style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ]),
      ]),
    );
  }
}