import 'package:flutter/material.dart';
import 'dart:convert' show jsonDecode;
import 'package:http/http.dart' as http;

// ═════════════════════════════════════════════════════════════════════════════
// PRODUCT MODEL
// ═════════════════════════════════════════════════════════════════════════════

class ProductInfo {
  final String name;
  final String brand;
  final String imageUrl;
  final String ingredients;
  final String nutriScore;
  final String quantity;
  final String categories;
  final String countries;
  final String barcode;
  final Map<String, dynamic> nutriments;

  const ProductInfo({
    required this.name,
    required this.brand,
    required this.imageUrl,
    required this.ingredients,
    required this.nutriScore,
    required this.quantity,
    required this.categories,
    required this.countries,
    required this.barcode,
    required this.nutriments,
  });

  factory ProductInfo.fromJson(Map<String, dynamic> json) {
    final p = json['product'] ?? {};
    return ProductInfo(
      name: p['product_name'] ?? p['product_name_en'] ?? 'Unknown Product',
      brand: p['brands'] ?? 'Unknown Brand',
      imageUrl: p['image_front_url'] ?? p['image_url'] ?? '',
      ingredients: p['ingredients_text'] ??
          p['ingredients_text_en'] ?? 'Not available',
      nutriScore: (p['nutriscore_grade'] ?? 'unknown').toUpperCase(),
      quantity: p['quantity'] ?? 'N/A',
      categories: p['categories'] ?? 'N/A',
      countries: p['countries'] ?? 'N/A',
      barcode: p['code'] ?? '',
      nutriments: Map<String, dynamic>.from(p['nutriments'] ?? {}),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// API SERVICE
// ═════════════════════════════════════════════════════════════════════════════

class FoodApiService {
  static const _baseUrl = 'https://world.openfoodfacts.org/api/v0/product';

  static Future<ProductInfo?> fetchProduct(String barcode) async {
    try {
      final uri = Uri.parse('$_baseUrl/$barcode.json');
      final response = await http.get(uri,
          headers: {'User-Agent': 'SafeScan-App/1.0 (flutter)'})
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 1) return ProductInfo.fromJson(data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// RESULT SCREEN
// ═════════════════════════════════════════════════════════════════════════════

// ✅ onProductLoaded callback: called once product is fetched successfully
// It receives (productName, brand, isGenuine) so the caller can save history
typedef OnProductLoaded = Future<void> Function(
    String name, String brand, bool isGenuine);

class ResultScreen extends StatefulWidget {
  final String barcode;
  final OnProductLoaded? onProductLoaded; // optional — not needed when browsing history

  const ResultScreen({
    super.key,
    required this.barcode,
    this.onProductLoaded,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  static const _primaryGreen = Color(0xFF2E7D32);
  static const _bgColor = Color(0xFFF1F8E9);

  ProductInfo? _product;
  bool _isLoading = true;
  bool _hasError = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _loadProduct();
  }

  Future<void> _loadProduct() async {
    setState(() { _isLoading = true; _hasError = false; });
    final product = await FoodApiService.fetchProduct(widget.barcode);
    if (mounted) {
      setState(() {
        _product = product;
        _isLoading = false;
        _hasError = product == null;
      });
      if (product != null) {
        _animController.forward();
        // ✅ Save to history via callback (only when coming from scanner)
        if (widget.onProductLoaded != null) {
          await widget.onProductLoaded!(
            product.name,
            product.brand,
            true, // found in database = genuine
          );
        }
      } else {
        // Product not found — still save as unknown if callback provided
        if (widget.onProductLoaded != null) {
          await widget.onProductLoaded!(
            'Unknown Product',
            'Unknown Brand',
            false,
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: _isLoading
          ? _buildLoading()
          : _hasError
          ? _buildError()
          : _buildResult(),
    );
  }

  // ── Loading ───────────────────────────────────────────────────────────────

  Widget _buildLoading() {
    return Container(color: _bgColor,
        child: const Center(child: Column(mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: _primaryGreen, strokeWidth: 3),
              SizedBox(height: 20),
              Text('Fetching product info...',
                  style: TextStyle(fontSize: 15, color: _primaryGreen,
                      fontWeight: FontWeight.w600)),
              SizedBox(height: 6),
              Text('Checking Open Food Facts database',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ])));
  }

  // ── Error ─────────────────────────────────────────────────────────────────

  Widget _buildError() {
    return SafeArea(
      child: Column(children: [
        _buildTopBar(),
        Expanded(child: Center(child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 90, height: 90,
                decoration: const BoxDecoration(
                    color: Color(0xFFFFEBEE), shape: BoxShape.circle),
                child: const Icon(Icons.search_off_rounded,
                    color: Color(0xFFD32F2F), size: 44)),
            const SizedBox(height: 24),
            const Text('Product Not Found',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800,
                    color: Color(0xFF1B2A1C))),
            const SizedBox(height: 10),
            Text(
                'This product is not in the Open Food Facts database. '
                    'It may be unregistered or a local product.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14,
                    color: Colors.grey.shade600, height: 1.6)),
            const SizedBox(height: 12),
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFCC02))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: Color(0xFFF57F17), size: 16),
                  const SizedBox(width: 6),
                  Text('Barcode: ${widget.barcode}',
                      style: const TextStyle(fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFF57F17))),
                ])),
            const SizedBox(height: 32),
            SizedBox(width: double.infinity, height: 50,
                child: ElevatedButton.icon(
                    onPressed: _loadProduct,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryGreen, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))))),
            const SizedBox(height: 12),
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Scan Another Product',
                    style: TextStyle(color: _primaryGreen,
                        fontWeight: FontWeight.w600))),
          ]),
        ))),
      ]),
    );
  }

  // ── Result ────────────────────────────────────────────────────────────────

  Widget _buildResult() {
    final p = _product!;
    return FadeTransition(opacity: _fadeAnim,
      child: SlideTransition(position: _slideAnim,
          child: CustomScrollView(slivers: [
            _buildSliverAppBar(p),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList(delegate: SliverChildListDelegate([
                const SizedBox(height: 16),
                _buildStatusBanner(),
                const SizedBox(height: 16),
                _buildProductHeader(p),
                const SizedBox(height: 16),
                _buildNutriScoreCard(p),
                const SizedBox(height: 16),
                _buildNutritionCard(p),
                const SizedBox(height: 16),
                _buildInfoCard(p),
                const SizedBox(height: 16),
                _buildIngredientsCard(p),
                const SizedBox(height: 16),
                _buildScanAgainButton(),
              ])),
            ),
          ])),
    );
  }

  SliverAppBar _buildSliverAppBar(ProductInfo p) {
    return SliverAppBar(
      expandedHeight: 260, pinned: true,
      backgroundColor: _primaryGreen,
      leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.of(context).pop()),
      actions: [IconButton(icon: const Icon(Icons.share_outlined,
          color: Colors.white), onPressed: () {})],
      flexibleSpace: FlexibleSpaceBar(
          background: p.imageUrl.isNotEmpty
              ? Stack(fit: StackFit.expand, children: [
            Image.network(p.imageUrl, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildImagePlaceholder()),
            Container(decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black.withOpacity(0.5)]))),
          ])
              : _buildImagePlaceholder()),
    );
  }

  Widget _buildImagePlaceholder() => Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
          begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: const Center(child: Icon(Icons.inventory_2_outlined,
          color: Colors.white54, size: 80)));

  Widget _buildStatusBanner() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFA5D6A7))),
      child: Row(children: [
        Container(width: 40, height: 40,
            decoration: const BoxDecoration(color: _primaryGreen, shape: BoxShape.circle),
            child: const Icon(Icons.check_circle, color: Colors.white, size: 22)),
        const SizedBox(width: 12),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Found in Database', style: TextStyle(fontWeight: FontWeight.w700,
                  fontSize: 14, color: Color(0xFF1B5E20))),
              Text('Product info verified via Open Food Facts',
                  style: TextStyle(fontSize: 11, color: Color(0xFF388E3C))),
            ])),
      ]));

  Widget _buildProductHeader(ProductInfo p) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p.name, style: const TextStyle(fontSize: 20,
            fontWeight: FontWeight.w800, color: Color(0xFF1B2A1C), height: 1.3)),
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.store_outlined, size: 14, color: Color(0xFF2E7D32)),
          const SizedBox(width: 4),
          Text(p.brand, style: const TextStyle(fontSize: 13,
              color: Color(0xFF2E7D32), fontWeight: FontWeight.w600)),
          if (p.quantity != 'N/A') ...[
            const SizedBox(width: 12),
            const Icon(Icons.straighten_outlined, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text(p.quantity, style: const TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        ]),
        const SizedBox(height: 10),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: const Color(0xFFF1F8E9),
                borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.qr_code, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(widget.barcode, style: const TextStyle(fontSize: 12,
                  color: Colors.grey, fontWeight: FontWeight.w500, letterSpacing: 1)),
            ])),
      ]));

  Widget _buildNutriScoreCard(ProductInfo p) {
    final score = p.nutriScore;
    final scoreColor = _nutriScoreColor(score);
    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                blurRadius: 8, offset: const Offset(0, 2))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _SectionTitle(icon: Icons.grade_outlined, label: 'Nutri-Score'),
          const SizedBox(height: 12),
          Row(children: [
            Container(width: 60, height: 60,
                decoration: BoxDecoration(color: scoreColor,
                    borderRadius: BorderRadius.circular(14)),
                child: Center(child: Text(score == 'UNKNOWN' ? '?' : score,
                    style: const TextStyle(color: Colors.white,
                        fontSize: 26, fontWeight: FontWeight.w900)))),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_nutriScoreLabel(score), style: TextStyle(fontSize: 16,
                      fontWeight: FontWeight.w700, color: scoreColor)),
                  const SizedBox(height: 4),
                  Text('Nutritional quality rating based on EU standards',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ])),
          ]),
          const SizedBox(height: 14),
          Row(children: ['A', 'B', 'C', 'D', 'E'].map((s) {
            final isActive = score == s;
            return Expanded(child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: isActive ? 32 : 24,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                    color: isActive ? _nutriScoreColor(s)
                        : _nutriScoreColor(s).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(6)),
                child: Center(child: Text(s, style: TextStyle(color: Colors.white,
                    fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                    fontSize: isActive ? 14 : 12)))));
          }).toList()),
        ]));
  }

  Color _nutriScoreColor(String score) {
    switch (score) {
      case 'A': return const Color(0xFF2E7D32);
      case 'B': return const Color(0xFF8BC34A);
      case 'C': return const Color(0xFFFFC107);
      case 'D': return const Color(0xFFFF7043);
      case 'E': return const Color(0xFFD32F2F);
      default: return Colors.grey;
    }
  }

  String _nutriScoreLabel(String score) {
    switch (score) {
      case 'A': return 'Excellent nutrition';
      case 'B': return 'Good nutrition';
      case 'C': return 'Average nutrition';
      case 'D': return 'Poor nutrition';
      case 'E': return 'Bad nutrition';
      default: return 'Score not available';
    }
  }

  Widget _buildNutritionCard(ProductInfo p) {
    final n = p.nutriments;
    final nutrients = [
      _Nutrient('Energy', '${(n['energy-kcal_100g'] ?? 0).toStringAsFixed(0)} kcal',
          Icons.local_fire_department_outlined, const Color(0xFFE64A19)),
      _Nutrient('Fat', '${(n['fat_100g'] ?? 0).toStringAsFixed(1)} g',
          Icons.opacity_outlined, const Color(0xFFFF8F00)),
      _Nutrient('Saturates', '${(n['saturated-fat_100g'] ?? 0).toStringAsFixed(1)} g',
          Icons.water_drop_outlined, const Color(0xFFFFB300)),
      _Nutrient('Carbs', '${(n['carbohydrates_100g'] ?? 0).toStringAsFixed(1)} g',
          Icons.grain_outlined, const Color(0xFF1976D2)),
      _Nutrient('Sugars', '${(n['sugars_100g'] ?? 0).toStringAsFixed(1)} g',
          Icons.cookie_outlined, const Color(0xFF7B1FA2)),
      _Nutrient('Fiber', '${(n['fiber_100g'] ?? 0).toStringAsFixed(1)} g',
          Icons.eco_outlined, const Color(0xFF388E3C)),
      _Nutrient('Protein', '${(n['proteins_100g'] ?? 0).toStringAsFixed(1)} g',
          Icons.fitness_center_outlined, const Color(0xFF0288D1)),
      _Nutrient('Salt', '${(n['salt_100g'] ?? 0).toStringAsFixed(2)} g',
          Icons.set_meal_outlined, Colors.grey),
    ];
    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                blurRadius: 8, offset: const Offset(0, 2))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _SectionTitle(icon: Icons.bar_chart_outlined,
              label: 'Nutrition per 100g'),
          const SizedBox(height: 12),
          GridView.count(crossAxisCount: 2, shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 2.8,
              children: nutrients.map((n) => _NutrientTile(nutrient: n)).toList()),
        ]));
  }

  Widget _buildInfoCard(ProductInfo p) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionTitle(icon: Icons.info_outline, label: 'Product Details'),
        const SizedBox(height: 12),
        _InfoRow(label: 'Brand', value: p.brand),
        _InfoRow(label: 'Quantity', value: p.quantity),
        _InfoRow(label: 'Categories', value: p.categories),
        _InfoRow(label: 'Origin', value: p.countries),
        _InfoRow(label: 'Barcode', value: widget.barcode, isLast: true),
      ]));

  Widget _buildIngredientsCard(ProductInfo p) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionTitle(icon: Icons.list_alt_outlined, label: 'Ingredients'),
        const SizedBox(height: 12),
        Text(p.ingredients, style: TextStyle(fontSize: 13,
            color: Colors.grey.shade700, height: 1.6)),
      ]));

  Widget _buildScanAgainButton() => SizedBox(
      width: double.infinity, height: 54,
      child: ElevatedButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Scan Another Product',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          style: ElevatedButton.styleFrom(
              backgroundColor: _primaryGreen, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4, shadowColor: _primaryGreen.withOpacity(0.4))));

  Widget _buildTopBar() => Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(children: [
        IconButton(icon: const Icon(Icons.arrow_back_ios_new),
            onPressed: () => Navigator.of(context).pop()),
        const Text('Scan Result',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ]));
}

// ── Helper Widgets ────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionTitle({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 18, color: const Color(0xFF2E7D32)),
    const SizedBox(width: 6),
    Text(label, style: const TextStyle(fontSize: 15,
        fontWeight: FontWeight.w700, color: Color(0xFF1B2A1C))),
  ]);
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  final bool isLast;
  const _InfoRow({required this.label, required this.value,
    this.isLast = false});

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 90, child: Text(label, style: const TextStyle(
              fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13,
              fontWeight: FontWeight.w600, color: Color(0xFF1B2A1C)))),
        ])),
    if (!isLast) Divider(height: 1, color: Colors.grey.shade100),
  ]);
}

class _Nutrient {
  final String name, value;
  final IconData icon;
  final Color color;
  const _Nutrient(this.name, this.value, this.icon, this.color);
}

class _NutrientTile extends StatelessWidget {
  final _Nutrient nutrient;
  const _NutrientTile({required this.nutrient});

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: nutrient.color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Icon(nutrient.icon, size: 16, color: nutrient.color),
        const SizedBox(width: 6),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(nutrient.name, style: TextStyle(fontSize: 10,
                  color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
              Text(nutrient.value, style: TextStyle(fontSize: 12,
                  fontWeight: FontWeight.w700, color: nutrient.color)),
            ])),
      ]));
}