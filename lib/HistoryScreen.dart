import 'package:flutter/material.dart';
import 'HomeScreen.dart';
import 'ResultScreen.dart';

// ═════════════════════════════════════════════════════════════════════════════
// HISTORY SCREEN
// ═════════════════════════════════════════════════════════════════════════════

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _primaryGreen = Color(0xFF2E7D32);
  static const _bgColor = Color(0xFFF1F8E9);
  static const _dangerRed = Color(0xFFD32F2F);

  String _filter = 'All';

  List<ScanResult> get _filteredItems {
    if (_filter == 'Genuine') {
      return ScanHistory.items.where((s) => s.isGenuine).toList();
    } else if (_filter == 'Fake') {
      return ScanHistory.items.where((s) => !s.isGenuine).toList();
    }
    return List.from(ScanHistory.items);
  }

  void _clearAll() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Clear History',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text(
            'Are you sure you want to delete all scan history?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.grey))),
          ElevatedButton(
              onPressed: () async {
                await ScanHistory.clearAll(); // ✅ persistent clear
                if (mounted) setState(() {});
                if (mounted) Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: _dangerRed, foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8))),
              child: const Text('Clear All')),
        ],
      ),
    );
  }

  Future<void> _deleteItem(ScanResult scan) async {
    final index = ScanHistory.items.indexOf(scan);
    if (index != -1) {
      await ScanHistory.removeAt(index); // ✅ persistent delete
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;
    final total = ScanHistory.items.length;
    final genuine = ScanHistory.items.where((s) => s.isGenuine).length;
    final fake = total - genuine;

    return Scaffold(
      backgroundColor: _bgColor,
      body: CustomScrollView(
        slivers: [
          // ── App Bar ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 110,
            pinned: true,
            backgroundColor: _primaryGreen,
            leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                onPressed: () => Navigator.of(context).pop()),
            actions: [
              if (ScanHistory.items.isNotEmpty)
                IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.white),
                    onPressed: _clearAll,
                    tooltip: 'Clear all'),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              title: const Row(crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(Icons.history, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text('Scan History', style: TextStyle(color: Colors.white,
                        fontSize: 18, fontWeight: FontWeight.w800)),
                  ]),
              background: Container(
                  decoration: const BoxDecoration(gradient: LinearGradient(
                      colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight))),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([

                // ── Stats ───────────────────────────────────────────────────
                Row(children: [
                  _MiniStatCard(label: 'Total', value: '$total',
                      color: _primaryGreen),
                  const SizedBox(width: 10),
                  _MiniStatCard(label: 'Genuine', value: '$genuine',
                      color: const Color(0xFF4CAF50)),
                  const SizedBox(width: 10),
                  _MiniStatCard(label: 'Fake', value: '$fake',
                      color: _dangerRed),
                ]),

                const SizedBox(height: 20),

                // ── Filter Tabs ─────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8, offset: const Offset(0, 2))]),
                  child: Row(
                    children: ['All', 'Genuine', 'Fake'].map((f) {
                      final selected = _filter == f;
                      Color activeColor = _primaryGreen;
                      if (f == 'Fake') activeColor = _dangerRed;
                      return Expanded(
                          child: GestureDetector(
                              onTap: () => setState(() => _filter = f),
                              child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                      color: selected ? activeColor : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8)),
                                  child: Text(f, textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: selected ? Colors.white : Colors.grey,
                                          fontWeight: selected
                                              ? FontWeight.w700 : FontWeight.w500,
                                          fontSize: 13)))));
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 16),

                // ── List or Empty ───────────────────────────────────────────
                if (items.isEmpty)
                  _buildEmptyState()
                else
                  ...items.map((scan) => _HistoryItemCard(
                    scan: scan,
                    onDelete: () => _deleteItem(scan), // ✅ persistent
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          // ✅ No onProductLoaded — browsing history, don't re-save
                          builder: (_) => ResultScreen(barcode: scan.barcode),
                        )),
                  )),
              ]),
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pop(),
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
        label: const Text('Scan Now', style: TextStyle(color: Colors.white,
            fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildEmptyState() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(children: [
        Container(width: 80, height: 80,
            decoration: BoxDecoration(color: Colors.grey.shade100,
                shape: BoxShape.circle),
            child: Icon(Icons.history_outlined, size: 40,
                color: Colors.grey.shade400)),
        const SizedBox(height: 16),
        Text(
            _filter == 'All' ? 'No scans yet'
                : 'No ${_filter.toLowerCase()} products found',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
                color: Color(0xFF1B2A1C))),
        const SizedBox(height: 8),
        Text('Scan a product to see its history here.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
      ]));
}

// ── Mini Stat Card ────────────────────────────────────────────────────────────

class _MiniStatCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _MiniStatCard({required this.label, required this.value,
    required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
      child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: color.withOpacity(0.1),
                  blurRadius: 8, offset: const Offset(0, 2))]),
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: 22,
                fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11,
                color: Colors.grey, fontWeight: FontWeight.w500)),
          ])));
}

// ── History Item Card ─────────────────────────────────────────────────────────

class _HistoryItemCard extends StatelessWidget {
  final ScanResult scan;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const _HistoryItemCard({
    required this.scan,
    required this.onDelete,
    required this.onTap,
  });

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isGenuine = scan.isGenuine;
    final statusColor =
    isGenuine ? const Color(0xFF2E7D32) : const Color(0xFFD32F2F);
    final statusBg =
    isGenuine ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE);

    return Dismissible(
      key: Key('${scan.barcode}_${scan.scannedAt.millisecondsSinceEpoch}'),
      direction: DismissDirection.endToStart,
      background: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(color: const Color(0xFFD32F2F),
              borderRadius: BorderRadius.circular(16)),
          alignment: Alignment.centerRight,
          child: const Icon(Icons.delete_outline, color: Colors.white, size: 24)),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                  blurRadius: 8, offset: const Offset(0, 2))]),
          child: Row(children: [
            Container(width: 46, height: 46,
                decoration: BoxDecoration(color: statusBg,
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.inventory_2_outlined,
                    color: statusColor, size: 22)),
            const SizedBox(width: 12),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(scan.productName,
                  style: const TextStyle(fontSize: 13.5,
                      fontWeight: FontWeight.w700, color: Color(0xFF1B2A1C)),
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Row(children: [
                Text(scan.brand, style: const TextStyle(fontSize: 11.5,
                    color: Colors.grey, fontWeight: FontWeight.w500)),
                const SizedBox(width: 8),
                Flexible(child: Text('• ${scan.barcode}',
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                    overflow: TextOverflow.ellipsis)),
              ]),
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
                  ])),
              const SizedBox(height: 4),
              Row(children: [
                Text(_timeAgo(scan.scannedAt),
                    style: const TextStyle(fontSize: 10, color: Colors.grey)),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 14, color: Colors.grey),
              ]),
            ]),
          ]),
        ),
      ),
    );
  }
}