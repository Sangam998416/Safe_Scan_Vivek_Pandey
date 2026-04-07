import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// ═════════════════════════════════════════════════════════════════════════════
// USER MODEL
// ═════════════════════════════════════════════════════════════════════════════

class UserModel {
  final String name;
  final String email;
  final String phone;
  final DateTime joinedAt;

  const UserModel({
    required this.name,
    required this.email,
    required this.phone,
    required this.joinedAt,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'phone': phone,
        'joinedAt': joinedAt.toIso8601String(),
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        phone: json['phone'] ?? '',
        joinedAt: DateTime.parse(json['joinedAt']),
      );
}

// ═════════════════════════════════════════════════════════════════════════════
// AUTH SERVICE — LOCAL STORAGE
// ═════════════════════════════════════════════════════════════════════════════

class AuthService {
  static const _usersKey = 'safe_scan_users';
  static const _loggedInKey = 'safe_scan_logged_in_email';

  // Get all registered users
  static Future<Map<String, dynamic>> _getUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw));
  }

  // Save all users
  static Future<void> _saveUsers(Map<String, dynamic> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, jsonEncode(users));
  }

  // Sign up
  static Future<String?> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (name.trim().isEmpty) return 'Name is required';
    if (email.trim().isEmpty || !email.contains('@')) return 'Enter a valid email';
    if (phone.trim().length < 10) return 'Enter a valid phone number';
    if (password.length < 6) return 'Password must be at least 6 characters';

    final users = await _getUsers();
    if (users.containsKey(email.toLowerCase())) {
      return 'An account with this email already exists';
    }

    users[email.toLowerCase()] = {
      'user': UserModel(
        name: name.trim(),
        email: email.trim().toLowerCase(),
        phone: phone.trim(),
        joinedAt: DateTime.now(),
      ).toJson(),
      'password': password,
    };
    await _saveUsers(users);
    await _setLoggedIn(email.toLowerCase());
    return null; // null = success
  }

  // Login
  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty) return 'Enter your email';
    if (password.isEmpty) return 'Enter your password';

    final users = await _getUsers();
    final key = email.trim().toLowerCase();
    if (!users.containsKey(key)) return 'No account found with this email';

    final stored = users[key];
    if (stored['password'] != password) return 'Incorrect password';

    await _setLoggedIn(key);
    return null; // success
  }

  // Get current logged in user
  static Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_loggedInKey);
    if (email == null) return null;

    final users = await _getUsers();
    if (!users.containsKey(email)) return null;
    return UserModel.fromJson(
        Map<String, dynamic>.from(users[email]['user']));
  }

  // Logout
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_loggedInKey);
  }

  static Future<void> _setLoggedIn(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_loggedInKey, email);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_loggedInKey) != null;
  }

  // Update profile
  static Future<String?> updateProfile({
    required String email,
    required String name,
    required String phone,
  }) async {
    if (name.trim().isEmpty) return 'Name is required';
    if (phone.trim().length < 10) return 'Enter a valid phone number';

    final users = await _getUsers();
    if (!users.containsKey(email)) return 'User not found';

    final existing = UserModel.fromJson(
        Map<String, dynamic>.from(users[email]['user']));
    users[email]['user'] = UserModel(
      name: name.trim(),
      email: existing.email,
      phone: phone.trim(),
      joinedAt: existing.joinedAt,
    ).toJson();
    await _saveUsers(users);
    return null;
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// PROFILE SCREEN
// ═════════════════════════════════════════════════════════════════════════════

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _primaryGreen = Color(0xFF2E7D32);
  static const _bgColor = Color(0xFFF1F8E9);

  UserModel? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await AuthService.getCurrentUser();
    if (mounted) setState(() { _user = user; _isLoading = false; });
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F), foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text('Logout')),
        ],
      ),
    );
    if (confirmed == true) {
      await AuthService.logout();
      if (mounted) setState(() => _user = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(backgroundColor: Color(0xFFF1F8E9),
          body: Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32))));
    }

    return Scaffold(
      backgroundColor: _bgColor,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 20),
                if (_user == null) ...[
                  _buildGuestCard(context),
                  const SizedBox(height: 24),
                ] else ...[
                  _buildProfileCard(context),
                  const SizedBox(height: 24),
                ],
                _buildAppInfoSection(),
                const SizedBox(height: 20),
                _buildFeaturesSection(),
                const SizedBox(height: 20),
                _buildAboutSection(),
                const SizedBox(height: 20),
                _buildContactSection(context),
                const SizedBox(height: 20),
                _buildLegalSection(context),
                const SizedBox(height: 28),
                if (_user != null) _buildLogoutButton(),
                const SizedBox(height: 20),
                _buildVersionTag(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ── App Bar ───────────────────────────────────────────────────────────────

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      backgroundColor: _primaryGreen,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(width: 28, height: 28,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.person, color: Colors.white, size: 18)),
          const SizedBox(width: 8),
          const Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Profile', style: TextStyle(color: Colors.white, fontSize: 18,
                fontWeight: FontWeight.w800)),
            Text('Account & Settings', style: TextStyle(color: Colors.white70,
                fontSize: 10, fontWeight: FontWeight.w500)),
          ]),
        ]),
        background: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(
            colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
            begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Stack(children: [
            Positioned(right: -30, top: -30, child: Container(width: 140, height: 140,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.06)))),
            Positioned(right: 30, bottom: 10, child: Container(width: 70, height: 70,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05)))),
          ]),
        ),
      ),
    );
  }

  // ── Guest Card (not logged in) ────────────────────────────────────────────

  Widget _buildGuestCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06),
            blurRadius: 12, offset: const Offset(0, 4))]),
      child: Column(children: [
        Container(width: 72, height: 72,
          decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9), shape: BoxShape.circle),
          child: const Icon(Icons.person_outline, size: 36,
              color: Color(0xFF2E7D32))),
        const SizedBox(height: 14),
        const Text('Welcome to Safe Scan',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800,
                color: Color(0xFF1B2A1C))),
        const SizedBox(height: 6),
        Text('Login or create an account to save\nyour preferences and scan history.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.5)),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: ElevatedButton(
            onPressed: () => _openLoginSheet(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryGreen, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
            child: const Text('Login', style: TextStyle(
                fontWeight: FontWeight.w700, fontSize: 15)))),
          const SizedBox(width: 12),
          Expanded(child: OutlinedButton(
            onPressed: () => _openSignupSheet(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primaryGreen,
              side: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
            child: const Text('Sign Up', style: TextStyle(
                fontWeight: FontWeight.w700, fontSize: 15)))),
        ]),
      ]),
    );
  }

  // ── Profile Card (logged in) ──────────────────────────────────────────────

  Widget _buildProfileCard(BuildContext context) {
    final u = _user!;
    final initials = u.name.trim().split(' ')
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .take(2).join();
    final joinDate = '${u.joinedAt.day}/${u.joinedAt.month}/${u.joinedAt.year}';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06),
            blurRadius: 12, offset: const Offset(0, 4))]),
      child: Column(children: [
        // Avatar
        Container(width: 80, height: 80,
          decoration: const BoxDecoration(
              color: Color(0xFF2E7D32), shape: BoxShape.circle),
          child: Center(child: Text(initials,
              style: const TextStyle(color: Colors.white, fontSize: 28,
                  fontWeight: FontWeight.w800)))),
        const SizedBox(height: 12),
        Text(u.name, style: const TextStyle(fontSize: 20,
            fontWeight: FontWeight.w800, color: Color(0xFF1B2A1C))),
        const SizedBox(height: 4),
        Text(u.email, style: TextStyle(fontSize: 13,
            color: Colors.grey.shade600)),
        const SizedBox(height: 16),

        // Info chips row
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _InfoChip(icon: Icons.phone_outlined, label: u.phone),
          const SizedBox(width: 10),
          _InfoChip(icon: Icons.calendar_today_outlined, label: 'Joined $joinDate'),
        ]),

        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 14),

        // Edit profile button
        SizedBox(width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _openEditProfileSheet(context),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit Profile'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primaryGreen,
              side: const BorderSide(color: Color(0xFF2E7D32)),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10))))),
      ]),
    );
  }

  // ── App Info Section ──────────────────────────────────────────────────────

  Widget _buildAppInfoSection() {
    return _SectionCard(
      title: 'Safe Scan',
      icon: Icons.qr_code_scanner,
      children: [
        _buildInfoTile(Icons.verified_outlined, 'Food Safety Checker',
            'Scan any product to get verified info'),
        _buildInfoTile(Icons.public_outlined, 'Powered by Open Food Facts',
            '3M+ food products worldwide'),
        _buildInfoTile(Icons.phone_android_outlined, 'Available on Android & iOS',
            'Built with Flutter'),
      ],
    );
  }

  // ── Features Section ──────────────────────────────────────────────────────

  Widget _buildFeaturesSection() {
    return _SectionCard(
      title: 'App Features',
      icon: Icons.star_outline,
      children: [
        _buildInfoTile(Icons.qr_code_2_outlined, 'QR & Barcode Scanner',
            'Real-time product detection'),
        _buildInfoTile(Icons.grade_outlined, 'Nutri-Score Rating',
            'EU nutritional quality A–E scale'),
        _buildInfoTile(Icons.history_outlined, 'Scan History',
            'Saved permanently on your device'),
        _buildInfoTile(Icons.no_photography_outlined, 'No Internet? No Problem',
            'History works fully offline'),
        _buildInfoTile(Icons.lock_outline, 'Privacy First',
            'All data stored locally on device'),
      ],
    );
  }

  // ── About Section ─────────────────────────────────────────────────────────

  Widget _buildAboutSection() {
    return _SectionCard(
      title: 'About Us',
      icon: Icons.info_outline,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text(
            'Safe Scan is a food safety application built to help consumers make '
            'informed decisions about the food they purchase. We believe every '
            'person deserves to know what is in their food — its ingredients, '
            'nutritional value, and safety rating.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.6)),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(
            'Our mission is to make food transparency accessible to everyone '
            'through simple, fast barcode scanning technology.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.6)),
        ),
        const SizedBox(height: 8),
        _buildInfoTile(Icons.emoji_food_beverage_outlined, 'Our Mission',
            'Make food transparency accessible to all'),
        _buildInfoTile(Icons.group_outlined, 'Our Team',
            'Built by passionate food safety advocates'),
        _buildInfoTile(Icons.location_on_outlined, 'Based in',
            'India — serving food lovers worldwide'),
      ],
    );
  }

  // ── Contact Section ───────────────────────────────────────────────────────

  Widget _buildContactSection(BuildContext context) {
    return _SectionCard(
      title: 'Contact Us',
      icon: Icons.contact_support_outlined,
      children: [
        _buildTappableTile(
          icon: Icons.email_outlined,
          iconColor: const Color(0xFF1976D2),
          title: 'Email Support',
          subtitle: 'support@safescan.app',
          onTap: () => _showContactDialog(context, 'Email',
              'Send us an email at support@safescan.app\nWe respond within 24 hours.'),
        ),
        _buildTappableTile(
          icon: Icons.chat_outlined,
          iconColor: const Color(0xFF2E7D32),
          title: 'Send Feedback',
          subtitle: 'Help us improve Safe Scan',
          onTap: () => _openFeedbackSheet(context),
        ),
        _buildTappableTile(
          icon: Icons.bug_report_outlined,
          iconColor: const Color(0xFFE65100),
          title: 'Report a Bug',
          subtitle: 'Found an issue? Let us know',
          onTap: () => _openBugReportSheet(context),
        ),
        _buildTappableTile(
          icon: Icons.language_outlined,
          iconColor: const Color(0xFF7B1FA2),
          title: 'Visit Website',
          subtitle: 'www.safescan.app',
          onTap: () => _showContactDialog(context, 'Website',
              'Visit us at www.safescan.app for more information.'),
        ),
        _buildTappableTile(
          icon: Icons.share_outlined,
          iconColor: const Color(0xFF0288D1),
          title: 'Share the App',
          subtitle: 'Spread food safety awareness',
          onTap: () => _showContactDialog(context, 'Share',
              'Share Safe Scan with your friends and family to promote food safety!'),
        ),
      ],
    );
  }

  // ── Legal Section ─────────────────────────────────────────────────────────

  Widget _buildLegalSection(BuildContext context) {
    return _SectionCard(
      title: 'Legal & Privacy',
      icon: Icons.gavel_outlined,
      children: [
        _buildTappableTile(
          icon: Icons.privacy_tip_outlined,
          iconColor: const Color(0xFF2E7D32),
          title: 'Privacy Policy',
          subtitle: 'How we handle your data',
          onTap: () => _showLegalSheet(context, 'Privacy Policy',
              'Safe Scan does not collect or share any personal data with third parties.\n\n'
              'All scan history and account information is stored locally on your device only.\n\n'
              'We do not track your location, usage patterns, or personal identity.\n\n'
              'Product data is fetched from the Open Food Facts public API, which is governed by their own privacy policy.\n\n'
              'You can delete all your data at any time from the History screen or by uninstalling the app.'),
        ),
        _buildTappableTile(
          icon: Icons.description_outlined,
          iconColor: const Color(0xFF1976D2),
          title: 'Terms of Service',
          subtitle: 'Rules for using Safe Scan',
          onTap: () => _showLegalSheet(context, 'Terms of Service',
              'By using Safe Scan, you agree to the following:\n\n'
              '1. Safe Scan provides product information for informational purposes only.\n\n'
              '2. We are not liable for any decisions made based on the information shown.\n\n'
              '3. Product data is sourced from Open Food Facts and may not always be complete or accurate.\n\n'
              '4. You may not misuse the app for any commercial or harmful purpose.\n\n'
              '5. We reserve the right to update these terms at any time.'),
        ),
        _buildTappableTile(
          icon: Icons.source_outlined,
          iconColor: const Color(0xFF388E3C),
          title: 'Open Source Credits',
          subtitle: 'Libraries and data sources we use',
          onTap: () => _showLegalSheet(context, 'Open Source Credits',
              'Safe Scan is built using the following open source libraries and data sources:\n\n'
              '• Flutter — UI framework by Google\n'
              '• mobile_scanner — QR/barcode scanning\n'
              '• permission_handler — Camera permissions\n'
              '• http — API requests\n'
              '• shared_preferences — Local data storage\n\n'
              'Product Data:\n'
              '• Open Food Facts (openfoodfacts.org)\n'
              '  Licensed under Open Database License (ODbL)'),
        ),
      ],
    );
  }

  // ── Logout Button ─────────────────────────────────────────────────────────

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity, height: 52,
      child: ElevatedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout),
        label: const Text('Logout', style: TextStyle(
            fontWeight: FontWeight.w700, fontSize: 15)),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFD32F2F),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 2)));
  }

  Widget _buildVersionTag() {
    return Center(child: Text('Safe Scan v1.0.0 • Made with ❤️ in India',
        style: TextStyle(fontSize: 11, color: Colors.grey.shade400)));
  }

  // ── Reusable Tile Builders ─────────────────────────────────────────────────

  Widget _buildInfoTile(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(width: 36, height: 36,
          decoration: BoxDecoration(color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18, color: const Color(0xFF2E7D32))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Text(title, style: const TextStyle(fontSize: 13,
              fontWeight: FontWeight.w600, color: Color(0xFF1B2A1C))),
          Text(subtitle, style: TextStyle(fontSize: 11,
              color: Colors.grey.shade500)),
        ])),
      ]));
  }

  Widget _buildTappableTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(children: [
          Container(width: 36, height: 36,
            decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: iconColor)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(title, style: const TextStyle(fontSize: 13,
                fontWeight: FontWeight.w600, color: Color(0xFF1B2A1C))),
            Text(subtitle, style: TextStyle(fontSize: 11,
                color: Colors.grey.shade500)),
          ])),
          Icon(Icons.chevron_right, size: 18, color: Colors.grey.shade400),
        ])));
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BOTTOM SHEETS
  // ═══════════════════════════════════════════════════════════════════════════

  void _openLoginSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LoginSheet(onSuccess: () {
        Navigator.pop(context);
        _loadUser();
      }));
  }

  void _openSignupSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SignupSheet(onSuccess: () {
        Navigator.pop(context);
        _loadUser();
      }));
  }

  void _openEditProfileSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(
        user: _user!,
        onSuccess: () {
          Navigator.pop(context);
          _loadUser();
        }));
  }

  void _openFeedbackSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _FeedbackSheet());
  }

  void _openBugReportSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _BugReportSheet());
  }

  void _showContactDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(message,
            style: const TextStyle(fontSize: 14, height: 1.6)),
        actions: [TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK', style: TextStyle(
              color: Color(0xFF2E7D32), fontWeight: FontWeight.w700)))],
      ));
  }

  void _showLegalSheet(BuildContext context, String title, String content) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LegalSheet(title: title, content: content));
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// LOGIN SHEET
// ═════════════════════════════════════════════════════════════════════════════

class _LoginSheet extends StatefulWidget {
  final VoidCallback onSuccess;
  const _LoginSheet({required this.onSuccess});

  @override
  State<_LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends State<_LoginSheet> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose(); _passCtrl.dispose(); super.dispose();
  }

  Future<void> _submit() async {
    setState(() { _loading = true; _error = null; });
    final err = await AuthService.login(
        email: _emailCtrl.text, password: _passCtrl.text);
    if (mounted) {
      setState(() { _loading = false; _error = err; });
      if (err == null) widget.onSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: 'Welcome Back',
      subtitle: 'Login to your Safe Scan account',
      icon: Icons.login,
      child: Column(children: [
        _AppTextField(controller: _emailCtrl, label: 'Email',
            icon: Icons.email_outlined, keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 14),
        _AppTextField(controller: _passCtrl, label: 'Password',
            icon: Icons.lock_outline, obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure)),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(message: _error!),
        ],
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, height: 50,
          child: ElevatedButton(
            onPressed: _loading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: _loading
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Login', style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 16)))),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text("Don't have an account? ",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              Future.delayed(const Duration(milliseconds: 200), () {
                if (context.mounted) {
                  showModalBottomSheet(context: context,
                    isScrollControlled: true, backgroundColor: Colors.transparent,
                    builder: (_) => _SignupSheet(onSuccess: widget.onSuccess));
                }
              });
            },
            child: const Text('Sign Up', style: TextStyle(
                color: Color(0xFF2E7D32), fontWeight: FontWeight.w700,
                fontSize: 13))),
        ]),
      ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SIGNUP SHEET
// ═════════════════════════════════════════════════════════════════════════════

class _SignupSheet extends StatefulWidget {
  final VoidCallback onSuccess;
  const _SignupSheet({required this.onSuccess});

  @override
  State<_SignupSheet> createState() => _SignupSheetState();
}

class _SignupSheetState extends State<_SignupSheet> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose(); _phoneCtrl.dispose();
    _passCtrl.dispose(); _confirmCtrl.dispose(); super.dispose();
  }

  Future<void> _submit() async {
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final err = await AuthService.signUp(
      name: _nameCtrl.text, email: _emailCtrl.text,
      phone: _phoneCtrl.text, password: _passCtrl.text);
    if (mounted) {
      setState(() { _loading = false; _error = err; });
      if (err == null) widget.onSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: 'Create Account',
      subtitle: 'Join Safe Scan for free',
      icon: Icons.person_add_outlined,
      child: Column(children: [
        _AppTextField(controller: _nameCtrl, label: 'Full Name',
            icon: Icons.person_outline),
        const SizedBox(height: 14),
        _AppTextField(controller: _emailCtrl, label: 'Email',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 14),
        _AppTextField(controller: _phoneCtrl, label: 'Phone Number',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone),
        const SizedBox(height: 14),
        _AppTextField(controller: _passCtrl, label: 'Password',
            icon: Icons.lock_outline, obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure)),
        const SizedBox(height: 14),
        _AppTextField(controller: _confirmCtrl, label: 'Confirm Password',
            icon: Icons.lock_outline, obscure: _obscure),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(message: _error!),
        ],
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, height: 50,
          child: ElevatedButton(
            onPressed: _loading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
            child: _loading
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text('Create Account', style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 16)))),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('Already have an account? ',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              Future.delayed(const Duration(milliseconds: 200), () {
                if (context.mounted) {
                  showModalBottomSheet(context: context,
                    isScrollControlled: true, backgroundColor: Colors.transparent,
                    builder: (_) => _LoginSheet(onSuccess: widget.onSuccess));
                }
              });
            },
            child: const Text('Login', style: TextStyle(
                color: Color(0xFF2E7D32), fontWeight: FontWeight.w700,
                fontSize: 13))),
        ]),
      ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// EDIT PROFILE SHEET
// ═════════════════════════════════════════════════════════════════════════════

class _EditProfileSheet extends StatefulWidget {
  final UserModel user;
  final VoidCallback onSuccess;
  const _EditProfileSheet({required this.user, required this.onSuccess});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _phoneCtrl = TextEditingController(text: widget.user.phone);
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); super.dispose();
  }

  Future<void> _save() async {
    setState(() { _loading = true; _error = null; });
    final err = await AuthService.updateProfile(
      email: widget.user.email,
      name: _nameCtrl.text,
      phone: _phoneCtrl.text);
    if (mounted) {
      setState(() { _loading = false; _error = err; });
      if (err == null) widget.onSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: 'Edit Profile',
      subtitle: 'Update your account information',
      icon: Icons.edit_outlined,
      child: Column(children: [
        _AppTextField(controller: _nameCtrl, label: 'Full Name',
            icon: Icons.person_outline),
        const SizedBox(height: 14),
        _AppTextField(controller: _phoneCtrl, label: 'Phone Number',
            icon: Icons.phone_outlined, keyboardType: TextInputType.phone),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(message: _error!),
        ],
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, height: 50,
          child: ElevatedButton(
            onPressed: _loading ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
            child: _loading
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text('Save Changes', style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 16)))),
      ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// FEEDBACK SHEET
// ═════════════════════════════════════════════════════════════════════════════

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet();

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  final _ctrl = TextEditingController();
  int _rating = 0;
  bool _submitted = false;

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: 'Send Feedback',
      subtitle: 'Help us make Safe Scan better',
      icon: Icons.chat_outlined,
      child: _submitted
          ? Column(children: [
              const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 56),
              const SizedBox(height: 16),
              const Text('Thank you for your feedback!',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Your feedback helps us improve Safe Scan.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 20),
              TextButton(onPressed: () => Navigator.pop(context),
                  child: const Text('Close')),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Rate your experience',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                      color: Color(0xFF1B2A1C))),
              const SizedBox(height: 10),
              Row(children: List.generate(5, (i) => GestureDetector(
                onTap: () => setState(() => _rating = i + 1),
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(i < _rating ? Icons.star : Icons.star_border,
                      color: const Color(0xFFFFC107), size: 32))))),
              const SizedBox(height: 16),
              TextField(
                controller: _ctrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Tell us what you think...',
                  filled: true, fillColor: const Color(0xFFF1F8E9),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.all(14))),
              const SizedBox(height: 20),
              SizedBox(width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: _rating == 0 ? null : () {
                    setState(() => _submitted = true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                  child: const Text('Submit Feedback', style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)))),
            ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// BUG REPORT SHEET
// ═════════════════════════════════════════════════════════════════════════════

class _BugReportSheet extends StatefulWidget {
  const _BugReportSheet();

  @override
  State<_BugReportSheet> createState() => _BugReportSheetState();
}

class _BugReportSheetState extends State<_BugReportSheet> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() { _titleCtrl.dispose(); _descCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: 'Report a Bug',
      subtitle: 'Help us fix issues faster',
      icon: Icons.bug_report_outlined,
      child: _submitted
          ? Column(children: [
              const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 56),
              const SizedBox(height: 16),
              const Text('Bug reported successfully!',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text("We'll look into it as soon as possible.",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 20),
              TextButton(onPressed: () => Navigator.pop(context),
                  child: const Text('Close')),
            ])
          : Column(children: [
              _AppTextField(controller: _titleCtrl, label: 'Bug Title',
                  icon: Icons.title_outlined),
              const SizedBox(height: 14),
              TextField(
                controller: _descCtrl, maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Describe the bug in detail...',
                  filled: true, fillColor: const Color(0xFFF1F8E9),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.all(14))),
              const SizedBox(height: 20),
              SizedBox(width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: _titleCtrl.text.isEmpty ? null : () {
                    setState(() => _submitted = true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE65100),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                  child: const Text('Submit Report', style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)))),
            ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// LEGAL SHEET
// ═════════════════════════════════════════════════════════════════════════════

class _LegalSheet extends StatelessWidget {
  final String title, content;
  const _LegalSheet({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: title,
      subtitle: 'Safe Scan Legal Information',
      icon: Icons.gavel_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(content, style: const TextStyle(
            fontSize: 13.5, height: 1.7, color: Color(0xFF444444))),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, height: 48,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
            child: const Text('Got it', style: TextStyle(
                fontWeight: FontWeight.w700, fontSize: 15)))),
      ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// REUSABLE WIDGETS
// ═════════════════════════════════════════════════════════════════════════════

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
            blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 32, height: 32,
            decoration: BoxDecoration(color: const Color(0xFF2E7D32),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 16, color: Colors.white)),
          const SizedBox(width: 10),
          Text(title, style: const TextStyle(fontSize: 15,
              fontWeight: FontWeight.w700, color: Color(0xFF1B2A1C))),
        ]),
        const SizedBox(height: 12),
        const Divider(height: 1, color: Color(0xFFF0F0F0)),
        const SizedBox(height: 8),
        ...children,
      ]),
    );
  }
}

class _BottomSheetWrapper extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Widget child;

  const _BottomSheetWrapper({
    required this.title, required this.subtitle,
    required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(
          24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          Row(children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: const Color(0xFF2E7D32), size: 22)),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 18,
                  fontWeight: FontWeight.w800, color: Color(0xFF1B2A1C))),
              Text(subtitle, style: TextStyle(fontSize: 12,
                  color: Colors.grey.shade500)),
            ]),
          ]),
          const SizedBox(height: 24),
          child,
        ],
      )),
    );
  }
}

class _AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;

  const _AppTextField({
    required this.controller, required this.label, required this.icon,
    this.obscure = false, this.onToggleObscure, this.keyboardType});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: onToggleObscure != null
            ? IconButton(
                icon: Icon(obscure ? Icons.visibility_off : Icons.visibility,
                    size: 20),
                onPressed: onToggleObscure)
            : null,
        filled: true, fillColor: const Color(0xFFF1F8E9),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14)));
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEF9A9A))),
      child: Row(children: [
        const Icon(Icons.error_outline, color: Color(0xFFD32F2F), size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: const TextStyle(
            fontSize: 12, color: Color(0xFFD32F2F)))),
      ]));
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F8E9),
        borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: const Color(0xFF2E7D32)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11,
            color: Color(0xFF2E7D32), fontWeight: FontWeight.w600)),
      ]));
  }
}
