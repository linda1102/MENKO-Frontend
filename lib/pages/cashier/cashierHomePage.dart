
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_colors.dart';
import '../../services/api.dart';
import '../../widgets/cashierBottomNav.dart';
import 'cashierOrdersPage.dart';
import 'cashierTransactionsPage.dart';
import 'cashierProfilePage.dart';

const _cashierInk = Color(0xFF252329);
const _cashierMuted = Color(0xFF89868B);
const _cashierSurface = Color(0xFFF7F6F4);
const _cashierLine = Color(0xFFECE9E6);
const _cashierMaroon = Color(0xFF941F36);

class CashierHomePage extends StatefulWidget {
  const CashierHomePage({super.key});

  @override
  State<CashierHomePage> createState() => _CashierHomePageState();
}

class _CashierHomePageState extends State<CashierHomePage> {
  int _selectedIndex = 0;

  void _changeTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cashierSurface,
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _CashierDashboard(onNavigate: _changeTab),
            const CashierOrderPage(),
            const CashierTransactionPage(),
            const CashierProfilePage(),
          ],
        ),
      ),
      bottomNavigationBar: CashierBottomNav(
        selectedIndex: _selectedIndex,
        onTap: _changeTab,
      ),
    );
  }
}

class _CashierDashboard extends StatefulWidget {
  final Function(int) onNavigate;

  const _CashierDashboard({required this.onNavigate});

  @override
  State<_CashierDashboard> createState() => _CashierDashboardState();
}

class _CashierDashboardState extends State<_CashierDashboard> {
  bool _isLoading = true;
  String? _errorMessage;

  int _totalOrders = 0;
  int _successfulTransactions = 0;
  int _waitingOrders = 0;
  int _processingOrders = 0;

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
      final responses = await Future.wait([
        ApiService.get('/orders'),
        ApiService.get('/transactions'),
      ]);

      final orders = _extractList(responses[0]);
      final transactions = _extractList(responses[1]);
      final now = DateTime.now();

      final todayOrders = orders.where((order) {
        return _isToday(order['createdAt'], now);
      }).toList();

      final todayTransactions = transactions.where((transaction) {
        return _isToday(transaction['createdAt'], now);
      }).toList();

      final waiting = todayOrders.where((order) {
        return order['status'] == 'pending';
      }).length;

      final processing = todayOrders.where((order) {
        return order['status'] == 'confirmed' ||
            order['status'] == 'preparing';
      }).length;

      final successful = todayTransactions.where((transaction) {
        return transaction['paymentStatus'] == 'paid';
      }).length;

      if (!mounted) return;

      setState(() {
        _totalOrders = todayOrders.length;
        _successfulTransactions = successful;
        _waitingOrders = waiting;
        _processingOrders = processing;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to retrieve dashboard data.';
      });
    }
  }

  List<Map<String, dynamic>> _extractList(dynamic response) {
    if (response is Map && response['data'] is List) {
      return (response['data'] as List).map((item) {
        return Map<String, dynamic>.from(item as Map);
      }).toList();
    }

    return [];
  }

  bool _isToday(dynamic dateValue, DateTime now) {
    if (dateValue == null) return false;

    try {
      final date = DateTime.parse(dateValue.toString()).toLocal();

      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    } catch (_) {
      return false;
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;

    if (hour >= 5 && hour < 11) return 'Good morning';
    if (hour >= 11 && hour < 15) return 'Good afternoon';
    if (hour >= 15 && hour < 18) return 'Good evening';

    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _cashierMaroon,
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 58, 22, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_greeting()},',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: _cashierMuted,
                      ),
                    ),
                    Text(
                      'Hello, Cashier',
                      style: GoogleFonts.poppins(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: _cashierInk,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: _cashierLine),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: IconButton(
                  onPressed: _loadDashboard,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: _cashierMaroon,
                  ),
                  tooltip: 'Refresh',
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Monitor incoming orders and transactions today.',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: _cashierMuted,
            ),
          ),
          const SizedBox(height: 25),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 90),
              child: Center(
                child: CircularProgressIndicator(color: _cashierMaroon),
              ),
            )
          else if (_errorMessage != null)
            _errorState()
          else
            _dashboardContent(),
        ],
      ),
    );
  }

  Widget _dashboardContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            color: const Color(0xFFF0E6E8),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.point_of_sale_rounded,
                  color: _cashierMaroon,
                  size: 22,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Successful Transactions Today',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: _cashierMuted,
                      ),
                    ),
                    Text(
                      '$_successfulTransactions transactions',
                      style: GoogleFonts.poppins(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: _cashierInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 27),
        Text(
          "Today's Activity",
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _cashierInk,
          ),
        ),
        const SizedBox(height: 10),
        _summaryRow(
          Icons.receipt_long_outlined,
          'Total Orders',
          _totalOrders.toString(),
        ),
        _summaryRow(
          Icons.hourglass_empty_rounded,
          'Waiting for Confirmation',
          _waitingOrders.toString(),
        ),
        _summaryRow(
          Icons.sync_rounded,
          'Orders in Progress',
          _processingOrders.toString(),
          last: true,
        ),
        const SizedBox(height: 27),
        Text(
          'Quick Access',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _cashierInk,
          ),
        ),
        const SizedBox(height: 12),
        _actionButton(
          Icons.receipt_long_rounded,
          'Incoming Orders',
          'Review and update order statuses',
          () => widget.onNavigate(1),
        ),
        _actionButton(
          Icons.payments_outlined,
          'Transactions',
          'View customer payment history',
          () => widget.onNavigate(2),
          last: true,
        ),
      ],
    );
  }

  Widget _summaryRow(
    IconData icon,
    String title,
    String value, {
    bool last = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: _cashierLine)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _cashierMaroon),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: _cashierMuted,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _cashierInk,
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
    VoidCallback onTap, {
    bool last = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: _cashierLine)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF2E7E9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _cashierMaroon, size: 21),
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
                      color: _cashierInk,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: _cashierMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _cashierMuted,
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
            color: _cashierMuted,
          ),
          const SizedBox(height: 12),
          Text(
            'Failed to Load Dashboard',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _cashierInk,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: _cashierMuted,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _loadDashboard,
            icon: const Icon(
              Icons.refresh_rounded,
              color: _cashierMaroon,
            ),
            label: Text(
              'Try Again',
              style: GoogleFonts.poppins(color: _cashierMaroon),
            ),
          ),
        ],
      ),
    );
  }
}
