import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/authService.dart';

const _cashProfileInk = Color(0xFF252329);
const _cashProfileMuted = Color(0xFF89868B);
const _cashProfileLine = Color(0xFFECE9E6);
const _cashProfileMaroon = Color(0xFF941F36);

class CashierProfilePage extends StatefulWidget {
  const CashierProfilePage({super.key});

  @override
  State<CashierProfilePage> createState() => _CashierProfilePageState();
}

class _CashierProfilePageState extends State<CashierProfilePage> {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await AuthService.getProfile();

      if (!mounted) return;

      setState(() {
        _profile = result;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _getInitials(String name) {
    final words = name.trim().split(' ').where((e) => e.isNotEmpty).toList();

    if (words.isEmpty) return 'C';

    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }

    return words[0][0].toUpperCase();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Log Out',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _cashProfileInk,
          ),
        ),
        content: Text(
          'Are you sure you want to log out of your cashier account?',
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: _cashProfileMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: _cashProfileMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Log Out',
              style: GoogleFonts.poppins(
                color: _cashProfileMaroon,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await AuthService.logout();

      if (!mounted) return;

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/login',
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to log out. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showAccountInfo() {
    final username = _profile?['username']?.toString() ?? '-';
    final email = _profile?['email']?.toString() ?? '-';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Account Information',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _cashProfileInk,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _dialogInfo('Username', username),
            const SizedBox(height: 14),
            _dialogInfo('Email Address', email),
            const SizedBox(height: 14),
            _dialogInfo('Role', 'Cashier'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Close',
              style: GoogleFonts.poppins(
                color: _cashProfileMaroon,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dialogInfo(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: _cashProfileMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _cashProfileInk,
          ),
        ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 19, color: _cashProfileMaroon),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: _cashProfileMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _cashProfileInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingRow(
    IconData icon,
    String title,
    VoidCallback onTap, {
    Color color = _cashProfileInk,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _cashProfileMuted,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: _cashProfileMaroon,
        ),
      );
    }

    if (_errorMessage != null) {
      return RefreshIndicator(
        color: _cashProfileMaroon,
        onRefresh: _loadProfile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 150),
            const Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: _cashProfileMuted,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Failed to load profile',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _cashProfileInk,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: _cashProfileMuted,
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: _loadProfile,
                child: Text(
                  'Try Again',
                  style: GoogleFonts.poppins(
                    color: _cashProfileMaroon,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final username = _profile?['username']?.toString() ?? 'Cashier';
    final email = _profile?['email']?.toString() ?? '-';

    return RefreshIndicator(
      color: _cashProfileMaroon,
      onRefresh: _loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 58, 22, 30),
        children: [
          Text(
            'Profile',
            style: GoogleFonts.poppins(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              color: _cashProfileInk,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Manage your account information.',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: _cashProfileMuted,
            ),
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              CircleAvatar(
                radius: 31,
                backgroundColor: const Color(0xFFF0E4E7),
                child: Text(
                  _getInitials(username),
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _cashProfileMaroon,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _cashProfileInk,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Cashier',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: _cashProfileMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.point_of_sale_outlined,
                color: _cashProfileMaroon,
                size: 21,
              ),
            ],
          ),
          const SizedBox(height: 30),
          Text(
            'ACCOUNT INFORMATION',
            style: GoogleFonts.poppins(
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.w700,
              color: _cashProfileMuted,
            ),
          ),
          const SizedBox(height: 7),
          _infoRow(
            Icons.person_outline_rounded,
            'Username',
            username,
          ),
          const Divider(height: 1, color: _cashProfileLine),
          _infoRow(
            Icons.email_outlined,
            'Email Address',
            email,
          ),
          const Divider(height: 1, color: _cashProfileLine),
          _infoRow(
            Icons.point_of_sale_outlined,
            'Role',
            'Cashier',
          ),
          const SizedBox(height: 28),
          Text(
            'SETTINGS',
            style: GoogleFonts.poppins(
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.w700,
              color: _cashProfileMuted,
            ),
          ),
          const SizedBox(height: 7),
          _settingRow(
            Icons.manage_accounts_outlined,
            'Account Information',
            _showAccountInfo,
          ),
          const Divider(height: 1, color: _cashProfileLine),
          _settingRow(
            Icons.logout_rounded,
            'Log Out',
            _logout,
            color: _cashProfileMaroon,
          ),
          const SizedBox(height: 35),
          Center(
            child: Text(
              'MENKO NOODLE HOUSE',
              style: GoogleFonts.poppins(
                fontSize: 9,
                letterSpacing: 1.2,
                color: Colors.grey.shade400,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}