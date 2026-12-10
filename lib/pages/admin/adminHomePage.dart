
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api.dart';
import '../../widgets/adminBottomNav.dart';
import 'adminReportsPage.dart';
import 'adminMenuPage.dart';
import 'adminOrdersPage.dart';
import 'adminProfilePage.dart';

const _ink = Color(0xFF252329);
const _muted = Color(0xFF89868B);
const _white = Colors.white;
const _line = Color(0xFFF0EEEE);
const _maroon = Color(0xFFB51F3A);
const _lightMaroon = Color(0xFFF9E9ED);

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  int _selectedIndex = 0;

  void _changePage(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _white,
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _AdminDashboard(onNavigate: _changePage),
            const AdminMenuPage(),
            const AdminOrdersPage(),
            const ReportsPage(),
            const AdminProfilePage(),
          ],
        ),
      ),
      bottomNavigationBar: AdminBottomNav(
        selectedIndex: _selectedIndex,
        onTap: _changePage,
      ),
    );
  }
}

class _AdminDashboard extends StatefulWidget {
  final Function(int) onNavigate;

  const _AdminDashboard({required this.onNavigate});

  @override
  State<_AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<_AdminDashboard> {
  bool _isLoading = true;
  String? _errorMessage;

  int _totalOrders = 0;
  int _totalProducts = 0;
  int _totalCategories = 0;
  int _totalTransactions = 0;
  num _totalRevenue = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        ApiService.get('/reports/dashboard'),
        ApiService.get('/products'),
        ApiService.get('/categories'),
      ]);

      final dashboard = results[0] is Map ? results[0]['data'] : null;
      final products = results[1] is Map ? results[1]['data'] : null;
      final categories = results[2] is Map ? results[2]['data'] : null;

      if (dashboard is! Map || products is! List || categories is! List) {
        throw Exception('Invalid dashboard data format.');
      }

      if (!mounted) return;

      setState(() {
        _totalRevenue = dashboard['totalRevenue'] is num
            ? dashboard['totalRevenue']
            : num.tryParse('${dashboard['totalRevenue']}') ?? 0;

        _totalTransactions = _toInt(dashboard['totalTransactions']);
        _totalOrders = _toInt(dashboard['totalOrders']);
        _totalProducts = products.length;
        _totalCategories = categories.length;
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

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  String _formatRupiah(num amount) {
    final value = amount.round().toString();

    final formatted = value.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return 'Rp $formatted';
  }

  String _greeting() {
    final hour = DateTime.now().hour;

    if (hour >= 5 && hour < 11) return 'Good Morning';
    if (hour >= 11 && hour < 15) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _maroon,
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          _header(),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 90),
                    child: Center(
                      child: CircularProgressIndicator(color: _maroon),
                    ),
                  )
                else if (_errorMessage != null)
                  _errorState()
                else
                  _dashboardContent(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      height: 175 + topPadding,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF9D102D),
            Color(0xFFC51F3D),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(35),
          bottomRight: Radius.circular(35),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -85,
            right: 15,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.035),
              ),
            ),
          ),
          Positioned(
            top: 65,
            right: 90,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.025),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, topPadding + 20, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: IconButton(
                      onPressed: _loadDashboard,
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: _maroon,
                        size: 23,
                      ),
                      tooltip: 'Refresh dashboard',
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.only(left: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: Colors.white70,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greeting()},',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Text(
                        'Admin',
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Here is your restaurant activity summary today.',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _revenueCard(),
        const SizedBox(height: 30),
        _sectionTitle('Business Overview'),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 13,
          mainAxisSpacing: 13,
          childAspectRatio: 0.95,
          children: [
            _statCard(
              icon: Icons.receipt_long_rounded,
              title: 'Total Orders',
              value: _totalOrders.toString(),
              subtitle: 'All orders',
            ),
            _statCard(
              icon: Icons.restaurant_menu_rounded,
              title: 'Products',
              value: _totalProducts.toString(),
              subtitle: 'Total products',
            ),
            _statCard(
              icon: Icons.category_rounded,
              title: 'Categories',
              value: _totalCategories.toString(),
              subtitle: 'Menu categories',
            ),
            _statCard(
              icon: Icons.payments_rounded,
              title: 'Transactions',
              value: _totalTransactions.toString(),
              subtitle: 'Successful payments',
            ),
          ],
        ),
        const SizedBox(height: 30),
        _sectionTitle('Quick Actions'),
        const SizedBox(height: 8),
        _actionButton(
          Icons.restaurant_menu_rounded,
          'Manage Menu',
          'Manage products and menu availability',
          () => widget.onNavigate(1),
        ),
        _actionButton(
          Icons.receipt_long_rounded,
          'Manage Orders',
          'View and manage customer orders',
          () => widget.onNavigate(2),
        ),
        _actionButton(
          Icons.bar_chart_rounded,
          'Sales Reports',
          'View sales performance and reports',
          () => widget.onNavigate(3),
        ),
      ],
    );
  }

  Widget _revenueCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Revenue',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _formatRupiah(_totalRevenue),
                    style: GoogleFonts.poppins(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      color: _maroon,
                      size: 17,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Revenue from paid payments',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: _muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 82,
            height: 82,
            decoration: const BoxDecoration(
              color: _lightMaroon,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.bar_chart_rounded,
              color: _maroon,
              size: 37,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 51,
            height: 51,
            decoration: BoxDecoration(
              color: _lightMaroon,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              color: _maroon,
              size: 24,
            ),
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: _muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 9,
              color: const Color(0xFFB0ADB1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: _lightMaroon,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: _maroon, size: 21),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _muted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 55),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 42,
            color: _muted,
          ),
          const SizedBox(height: 12),
          Text(
            'Unable to Load Dashboard',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: _muted,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _loadDashboard,
            icon: const Icon(
              Icons.refresh_rounded,
              color: _maroon,
            ),
            label: Text(
              'Try Again',
              style: GoogleFonts.poppins(color: _maroon),
            ),
          ),
        ],
      ),
    );
  }
}
