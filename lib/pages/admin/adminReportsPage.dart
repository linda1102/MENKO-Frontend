
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/app_colors.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  int _selectedPeriod = 0;

  final List<String> _periods = [
    'Today',
    'This Week',
    'This Month',
  ];

  final List<Map<String, dynamic>> _transactions = [
    {
      'id': 'ORD-001',
      'time': '10:30 AM',
      'payment': 'QRIS',
      'amount': 58000,
      'status': 'Completed',
    },
    {
      'id': 'ORD-002',
      'time': '11:15 AM',
      'payment': 'Cash',
      'amount': 35000,
      'status': 'Completed',
    },
    {
      'id': 'ORD-003',
      'time': '12:20 PM',
      'payment': 'QRIS',
      'amount': 42000,
      'status': 'Completed',
    },
    {
      'id': 'ORD-004',
      'time': '01:05 PM',
      'payment': 'Cash',
      'amount': 28000,
      'status': 'Cancelled',
    },
  ];

  List<double> get _chartData {
    if (_selectedPeriod == 0) {
      return [20, 35, 28, 55, 42, 75];
    } else if (_selectedPeriod == 1) {
      return [35, 60, 45, 80, 55, 90, 65];
    }

    return [45, 65, 50, 85, 70, 100];
  }

  List<String> get _chartLabels {
    if (_selectedPeriod == 0) {
      return ['8 AM', '10 AM', '12 PM', '2 PM', '4 PM', '6 PM'];
    } else if (_selectedPeriod == 1) {
      return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    }

    return ['Week 1', 'Week 2', 'Week 3', 'Week 4', 'Week 5', 'Week 6'];
  }

  String get _revenue {
    if (_selectedPeriod == 0) return 'Rp 385.000';
    if (_selectedPeriod == 1) return 'Rp 2.450.000';
    return 'Rp 8.750.000';
  }

  String get _orders {
    if (_selectedPeriod == 0) return '18';
    if (_selectedPeriod == 1) return '124';
    return '436';
  }

  String get _completed {
    if (_selectedPeriod == 0) return '15';
    if (_selectedPeriod == 1) return '108';
    return '389';
  }

  String get _cancelled {
    if (_selectedPeriod == 0) return '3';
    if (_selectedPeriod == 1) return '16';
    return '47';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildPeriodFilter(),
              const SizedBox(height: 20),
              _buildRevenueCard(),
              const SizedBox(height: 16),
              _buildOrderOverview(),
              const SizedBox(height: 24),
              _buildSalesChart(),
              const SizedBox(height: 24),
              _buildPaymentBreakdown(),
              const SizedBox(height: 24),
              _buildBestSellingProducts(),
              const SizedBox(height: 24),
              _buildRecentTransactions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sales Report',
                style: GoogleFonts.poppins(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF302826),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Monitor your business performance',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFF0E9EA),
            ),
          ),
          child: const Icon(
            Icons.bar_chart_rounded,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodFilter() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFF0E9EA),
        ),
      ),
      child: Row(
        children: List.generate(
          _periods.length,
          (index) {
            final isSelected = _selectedPeriod == index;

            return Expanded(
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedPeriod = index;
                  });
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _periods[index],
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : Colors.grey.shade600,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRevenueCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF8B0018),
            Color(0xFFAC102A),
            Color(0xFFC51F2B),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Revenue',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.trending_up_rounded,
                color: Colors.white.withValues(alpha: 0.9),
                size: 22,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _revenue,
            style: GoogleFonts.poppins(
              fontSize: 29,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.receipt_long_rounded,
                size: 17,
                color: Colors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 7),
              Text(
                '$_orders transactions',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderOverview() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            title: 'Completed',
            value: _completed,
            icon: Icons.check_circle_outline_rounded,
            iconColor: const Color(0xFF25865A),
            iconBg: const Color(0xFFE5F5EC),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard(
            title: 'Cancelled',
            value: _cancelled,
            icon: Icons.cancel_outlined,
            iconColor: const Color(0xFFD04B4B),
            iconBg: const Color(0xFFFCE9E9),
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF0E9EA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 20,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF302826),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalesChart() {
    final data = _chartData;
    final labels = _chartLabels;

    final maxValue = data.reduce(
      (a, b) => a > b ? a : b,
    );

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Sales Overview',
            subtitle: 'Revenue performance',
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 170,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(
                data.length,
                (index) {
                  final height = (data[index] / maxValue) * 125;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: height,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(
                                alpha: index == data.length - 1
                                    ? 1
                                    : 0.35 + (index / data.length) * 0.4,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            labels[index],
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 8,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentBreakdown() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Payment Methods',
            subtitle: 'Transaction distribution',
          ),
          const SizedBox(height: 22),
          _paymentRow(
            icon: Icons.money_rounded,
            title: 'Cash',
            amount: 'Rp 1.125.000',
            percentage: '45%',
            progress: 0.45,
            color: const Color(0xFF25865A),
          ),
          const SizedBox(height: 20),
          _paymentRow(
            icon: Icons.qr_code_rounded,
            title: 'QRIS',
            amount: 'Rp 1.325.000',
            percentage: '55%',
            progress: 0.55,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _paymentRow({
    required IconData icon,
    required String title,
    required String amount,
    required String percentage,
    required double progress,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF302826),
                    ),
                  ),
                  Text(
                    amount,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              percentage,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 7,
            backgroundColor: const Color(0xFFF0E9EA),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildBestSellingProducts() {
    final products = [
      {
        'name': 'Tori Paitan Ramen',
        'sold': '86 sold',
        'revenue': 'Rp 2.408.000',
      },
      {
        'name': 'Shoyu Ramen',
        'sold': '64 sold',
        'revenue': 'Rp 1.600.000',
      },
      {
        'name': 'Miso Ramen',
        'sold': '52 sold',
        'revenue': 'Rp 1.404.000',
      },
      {
        'name': 'Gyoza',
        'sold': '38 sold',
        'revenue': 'Rp 570.000',
      },
    ];

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Best Selling Products',
            subtitle: 'Top menu items',
          ),
          const SizedBox(height: 18),
          ...List.generate(
            products.length,
            (index) {
              final product = products[index];

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == products.length - 1 ? 0 : 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9E7EB),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product['name']!,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF302826),
                            ),
                          ),
                          Text(
                            product['sold']!,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      product['revenue']!,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF302826),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Recent Transactions',
            subtitle: 'Latest orders',
          ),
          const SizedBox(height: 16),
          ...List.generate(
            _transactions.length,
            (index) {
              final transaction = _transactions[index];
              final isCancelled =
                  transaction['status'] == 'Cancelled';

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == _transactions.length - 1
                      ? 0
                      : 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isCancelled
                            ? const Color(0xFFFCE9E9)
                            : const Color(0xFFE5F5EC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isCancelled
                            ? Icons.close_rounded
                            : Icons.check_rounded,
                        color: isCancelled
                            ? const Color(0xFFD04B4B)
                            : const Color(0xFF25865A),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transaction['id'],
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF302826),
                            ),
                          ),
                          Text(
                            '${transaction['time']} • ${transaction['payment']}',
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          Text(
                            transaction['status'],
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: isCancelled
                                  ? const Color(0xFFD04B4B)
                                  : const Color(0xFF25865A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _formatCurrency(transaction['amount']),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF302826),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF0E9EA),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionHeader({
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF302826),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  String _formatCurrency(int amount) {
    final value = amount.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < value.length; i++) {
      if (i > 0 && (value.length - i) % 3 == 0) {
        buffer.write('.');
      }

      buffer.write(value[i]);
    }

    return 'Rp $buffer';
  }
}
