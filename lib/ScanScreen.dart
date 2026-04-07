import 'package:flutter/material.dart';
import 'dart:async';

// ── To use real QR scanning, add to pubspec.yaml: ────────────────────────────
//   dependencies:
//     mobile_scanner: ^5.1.1
//
// Then replace the demo simulation with:
//   import 'package:mobile_scanner/mobile_scanner.dart';
//
//   MobileScanner(
//     controller: MobileScannerController(),
//     onDetect: (capture) {
//       final barcode = capture.barcodes.first;
//       final code = barcode.rawValue ?? '';
//       _onQRDetected(code);
//     },
//   )
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  runApp(const SafeScanApp());
}

class SafeScanApp extends StatelessWidget {
  const SafeScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Safe Scan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const QRScannerScreen(),
    );
  }
}

// ── QR SCANNER SCREEN ─────────────────────────────────────────────────────────

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen>
    with TickerProviderStateMixin {
  // Scan line animation
  late AnimationController _scanLineController;
  late Animation<double> _scanLineAnim;

  // Pulse animation for corners
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  bool _torchOn = false;
  bool _isScanning = true;
  bool _isProcessing = false;
  String _scanMode = 'QR Code'; // or 'Barcode'

  @override
  void initState() {
    super.initState();

    // Scan line moves top to bottom repeatedly
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _scanLineAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scanLineController, curve: Curves.easeInOut),
    );

    // Pulse for corner brackets
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // Simulate a QR code detection (replace with real scanner callback)
  void _simulateScan() {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    // Simulate processing delay
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() => _isProcessing = false);

      // Navigate to result screen with demo data
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const _ResultPreviewSheet(),
          transitionsBuilder: (_, anim, __, child) =>
              SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
                child: child,
              ),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Camera view (black bg simulates camera) ──────────────────────
          _buildCameraView(),

          // ── Top bar ───────────────────────────────────────────────────────
          _buildTopBar(context),

          // ── Scan frame overlay ────────────────────────────────────────────
          _buildScanOverlay(),

          // ── Bottom controls ───────────────────────────────────────────────
          _buildBottomControls(),

          // ── Processing indicator ──────────────────────────────────────────
          if (_isProcessing) _buildProcessingOverlay(),
        ],
      ),
    );
  }

  // ── Camera View ────────────────────────────────────────────────────────────

  Widget _buildCameraView() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: const Color(0xFF0A0A0A),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 20,
        ),
        itemCount: 600,
        itemBuilder: (_, index) => Container(
          margin: const EdgeInsets.all(0.3),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.015),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ),
    );
  }

  // ── Top Bar ────────────────────────────────────────────────────────────────

  Widget _buildTopBar(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Back button
            _CircleIconButton(
              icon: Icons.arrow_back_ios_new,
              onTap: () => Navigator.of(context).pop(),
            ),

            // Title
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Scan Product',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Align QR code within the frame',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
              ],
            ),

            // Torch button
            _CircleIconButton(
              icon: _torchOn ? Icons.flash_on : Icons.flash_off,
              iconColor: _torchOn ? Colors.amber : Colors.white,
              onTap: () => setState(() => _torchOn = !_torchOn),
            ),
          ],
        ),
      ),
    );
  }

  // ── Scan Overlay ───────────────────────────────────────────────────────────

  Widget _buildScanOverlay() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 40),
          // Scan frame
          SizedBox(
            width: 260,
            height: 260,
            child: Stack(
              children: [
                // Dark overlay cut-out effect (semi-transparent border)
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white.withOpacity(0.08),
                      width: 120,
                    ),
                  ),
                ),

                // Animated corner brackets
                ScaleTransition(
                  scale: _pulseAnim,
                  child: Stack(
                    children: [
                      _Corner(position: CornerPosition.topLeft),
                      _Corner(position: CornerPosition.topRight),
                      _Corner(position: CornerPosition.bottomLeft),
                      _Corner(position: CornerPosition.bottomRight),
                    ],
                  ),
                ),

                // Animated scan line
                AnimatedBuilder(
                  animation: _scanLineAnim,
                  builder: (_, __) {
                    return Positioned(
                      top: _scanLineAnim.value * 248,
                      left: 10,
                      right: 10,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              const Color(0xFF4CAF50).withOpacity(0.8),
                              const Color(0xFF66BB6A),
                              const Color(0xFF4CAF50).withOpacity(0.8),
                              Colors.transparent,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4CAF50).withOpacity(0.6),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // Center QR placeholder icon
                Center(
                  child: Icon(
                    Icons.qr_code_2,
                    color: Colors.white.withOpacity(0.08),
                    size: 100,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom Controls ────────────────────────────────────────────────────────

  Widget _buildBottomControls() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 48),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withOpacity(0.95),
              Colors.transparent,
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Mode toggle (QR Code / Barcode)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: ['QR Code', 'Barcode'].map((mode) {
                  final selected = _scanMode == mode;
                  return GestureDetector(
                    onTap: () => setState(() => _scanMode = mode),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF2E7D32)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        mode,
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.white54,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 28),

            // Scan button
            GestureDetector(
              onTap: _simulateScan,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2E7D32),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2E7D32).withOpacity(0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.qr_code_scanner,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Text(
              'Tap to scan or hold camera steady',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Processing Overlay ─────────────────────────────────────────────────────

  Widget _buildProcessingOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
          decoration: BoxDecoration(
            color: const Color(0xFF1B2A1C),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF4CAF50).withOpacity(0.3),
            ),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: Color(0xFF4CAF50),
                strokeWidth: 3,
              ),
              SizedBox(height: 18),
              Text(
                'Verifying product...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Checking safety database',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Corner Bracket Widget ─────────────────────────────────────────────────────

enum CornerPosition { topLeft, topRight, bottomLeft, bottomRight }

class _Corner extends StatelessWidget {
  final CornerPosition position;
  const _Corner({required this.position});

  @override
  Widget build(BuildContext context) {
    const size = 28.0;
    const thickness = 3.5;
    const color = Color(0xFF4CAF50);

    final isTop = position == CornerPosition.topLeft ||
        position == CornerPosition.topRight;
    final isLeft = position == CornerPosition.topLeft ||
        position == CornerPosition.bottomLeft;

    return Positioned(
      top: isTop ? 0 : null,
      bottom: isTop ? null : 0,
      left: isLeft ? 0 : null,
      right: isLeft ? null : 0,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _CornerPainter(
            isTop: isTop,
            isLeft: isLeft,
            color: color,
            thickness: thickness,
          ),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final bool isTop;
  final bool isLeft;
  final Color color;
  final double thickness;

  const _CornerPainter({
    required this.isTop,
    required this.isLeft,
    required this.color,
    required this.thickness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    if (isTop && isLeft) {
      canvas.drawLine(Offset.zero, Offset(w, 0), paint);
      canvas.drawLine(Offset.zero, Offset(0, h), paint);
    } else if (isTop && !isLeft) {
      canvas.drawLine(Offset(0, 0), Offset(w, 0), paint);
      canvas.drawLine(Offset(w, 0), Offset(w, h), paint);
    } else if (!isTop && isLeft) {
      canvas.drawLine(Offset(0, 0), Offset(0, h), paint);
      canvas.drawLine(Offset(0, h), Offset(w, h), paint);
    } else {
      canvas.drawLine(Offset(w, 0), Offset(w, h), paint);
      canvas.drawLine(Offset(0, h), Offset(w, h), paint);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}

// ── Circle Icon Button ────────────────────────────────────────────────────────

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;

  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.12),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
    );
  }
}

// ── Result Preview Sheet (demo — replace with your ResultScreen) ──────────────

class _ResultPreviewSheet extends StatelessWidget {
  const _ResultPreviewSheet();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Container(
          color: Colors.black54,
          alignment: Alignment.bottomCenter,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified,
                    color: Color(0xFF2E7D32),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Product is Genuine!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B2A1C),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Organic Tomato Sauce — Del Monte',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'View Full Details',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}