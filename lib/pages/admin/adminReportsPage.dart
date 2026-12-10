
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_colors.dart';
import '../../services/api.dart';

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

  List<Map<String, dynamic>> _salesData = [];
  List<Map<String, dynamic>> _ordersData = [];
  List<Map<String, dynamic>> _productsData = [];
  List<Map<String, dynamic>> _transactionsData = [];

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  // LOAD REPORT DATA
  Future<void> _loadReport() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final now = DateTime.now();

      DateTime startDate;

      if (_selectedPeriod == 0) {
        startDate = DateTime(now.year, now.month, now.day);
      } else if (_selectedPeriod == 1) {
        startDate = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: now.weekday - 1));
      } else {
        startDate = DateTime(now.year, now.month, 1);
      }

      final start = _formatDateForApi(startDate);
      final end = _formatDateForApi(now);

      // Main report endpoints
      final results = await Future.wait([
        ApiService.get(
          '/reports/sales?startDate=$start&endDate=$end&period=daily',
        ),
        ApiService.get('/reports/best-selling'),
        ApiService.get('/orders'),
      ]);

      final salesResponse = results[0];
      final productsResponse = results[1];
      final ordersResponse = results[2];

      if (salesResponse is! Map ||
          productsResponse is! Map ||
          ordersResponse is! Map) {
        throw Exception('Invalid data format received from server');
      }

      final sales = salesResponse['data'];
      final products = productsResponse['data'];
      final orders = ordersResponse['data'];

      if (sales is! List) {
        throw Exception('Sales report data not found');
      }

      if (products is! List) {
        throw Exception('Best-selling product data not found');
      }

      if (orders is! List) {
        throw Exception('Order data not found');
      }

      final parsedSales = sales
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      final parsedProducts = products
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      final parsedOrders = orders
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      // Transactions are optional so the main report can still load.
      List<Map<String, dynamic>> parsedTransactions = [];

      try {
        final transactionResponse = await ApiService.get('/transactions');

        if (transactionResponse is Map &&
            transactionResponse['data'] is List) {
          parsedTransactions = (transactionResponse['data'] as List)
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
      } catch (error) {
        debugPrint('Could not load transactions: $error');
      }

      if (!mounted) return;

      setState(() {
        _salesData = parsedSales;
        _productsData = parsedProducts;
        _ordersData = parsedOrders;
        _transactionsData = parsedTransactions;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString();
      });
    }
  }

  String _formatDateForApi(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    return DateTime.tryParse(value.toString())?.toLocal();
  }

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _normalize(dynamic value) {
    return value?.toString().trim().toLowerCase() ?? '';
  }

  // FILTER DATA BY SELECTED PERIOD
  DateTime get _periodStart {
    final now = DateTime.now();

    if (_selectedPeriod == 0) {
      return DateTime(now.year, now.month, now.day);
    }

    if (_selectedPeriod == 1) {
      return DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - 1));
    }

    return DateTime(now.year, now.month, 1);
  }

  List<Map<String, dynamic>> _filterByPeriod(
    List<Map<String, dynamic>> data,
    String dateField,
  ) {
    final now = DateTime.now();

    return data.where((item) {
      final date = _parseDate(item[dateField]);

      if (date == null) return false;

      return !date.isBefore(_periodStart) && !date.isAfter(now);
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredOrders {
    return _filterByPeriod(_ordersData, 'createdAt');
  }

  List<Map<String, dynamic>> get _filteredTransactions {
    return _transactionsData.where((transaction) {
      final date = _parseDate(transaction['createdAt']);

      if (date == null) return false;

      return !date.isBefore(_periodStart) &&
          !date.isAfter(DateTime.now());
    }).toList();
  }

  // REVENUE AND TRANSACTION SUMMARY
  int get _revenue {
    return _salesData.fold<int>(
      0,
      (total, item) => total + _toInt(item['totalRevenue']),
    );
  }

  int get _totalTransactions {
    return _salesData.fold<int>(
      0,
      (total, item) => total + _toInt(item['totalTransactions']),
    );
  }

  int get _completed {
    return _filteredOrders.where((order) {
      return _normalize(order['status']) == 'completed';
    }).length;
  }

  int get _cancelled {
    return _filteredOrders.where((order) {
      return _normalize(order['status']) == 'cancelled';
    }).length;
  }

  // PAYMENT METHODS
  List<Map<String, dynamic>> get _paidTransactions {
    return _filteredTransactions.where((transaction) {
      return _normalize(transaction['paymentStatus']) == 'paid';
    }).toList();
  }

  List<Map<String, dynamic>> _transactionsByMethod(String method) {
    return _paidTransactions.where((transaction) {
      return _normalize(transaction['paymentMethod']) == method;
    }).toList();
  }

  int _paymentTotal(String method) {
    return _transactionsByMethod(method).fold<int>(
      0,
      (total, transaction) => total + _toInt(transaction['amount']),
    );
  }

  // RECENT ORDERS
  List<Map<String, dynamic>> get _recentOrders {
    final orders = [..._filteredOrders];

    orders.sort((a, b) {
      final dateA = _parseDate(a['createdAt']);
      final dateB = _parseDate(b['createdAt']);

      if (dateA == null || dateB == null) return 0;

      return dateB.compareTo(dateA);
    });

    return orders.take(5).toList();
  }

  Map<String, dynamic>? _transactionForOrder(dynamic orderId) {
    for (final transaction in _transactionsData) {
      if (transaction['orderId']?.toString() == orderId?.toString()) {
        return transaction;
      }
    }

    return null;
  }

  String _paymentLabel(dynamic method) {
    switch (_normalize(method)) {
      case 'cash':
        return 'Cash';
      case 'qris':
        return 'QRIS';
      default:
        return '-';
    }
  }

  // FORMATTERS
  String _formatCurrency(dynamic amount) {
    final value = _toInt(amount).toString();
    final buffer = StringBuffer();

    for (int i = 0; i < value.length; i++) {
      if (i > 0 && (value.length - i) % 3 == 0) {
        buffer.write('.');
      }

      buffer.write(value[i]);
    }

    return 'Rp $buffer';
  }

  String _formatTime(dynamic value) {
    final date = _parseDate(value);

    if (date == null) return '-';

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  String _formatChartDate(String date) {
    try {
      final parsed = DateTime.parse(date);

      if (_selectedPeriod == 0) {
        return 'Today';
      }

      return '${parsed.day}/${parsed.month}';
    } catch (_) {
      return date;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return const Color(0xFF25865A);
      case 'cancelled':
        return const Color(0xFFD04B4B);
      default:
        return const Color(0xFFB7791F);
    }
  }

  String _statusText(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'ready':
        return 'Ready to Serve';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              )
            : _errorMessage != null
                ? _buildErrorState()
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _loadReport,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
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
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 50,
              color: Color(0xFFD04B4B),
            ),
            const SizedBox(height: 12),
            Text(
              'Failed to Load Report',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _errorMessage ?? 'An error occurred',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadReport,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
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
            border: Border.all(color: const Color(0xFFF0E9EA)),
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
        border: Border.all(color: const Color(0xFFF0E9EA)),
      ),
      child: Row(
        children: List.generate(_periods.length, (index) {
          final isSelected = _selectedPeriod == index;

          return Expanded(
            child: InkWell(
              onTap: () async {
                if (_selectedPeriod == index) return;

                setState(() {
                  _selectedPeriod = index;
                });

                await _loadReport();
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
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
        }),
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
            _formatCurrency(_revenue),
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
                '$_totalTransactions transactions',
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
            value: '$_completed',
            icon: Icons.check_circle_outline_rounded,
            iconColor: const Color(0xFF25865A),
            iconBg: const Color(0xFFE5F5EC),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard(
            title: 'Cancelled',
            value: '$_cancelled',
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
        border: Border.all(color: const Color(0xFFF0E9EA)),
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
            child: Icon(icon, color: iconColor, size: 20),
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
    final data = [..._salesData];

    data.sort((a, b) {
      return a['date'].toString().compareTo(b['date'].toString());
    });

    final values = data
        .map((item) => _toInt(item['totalRevenue']))
        .toList();

    final maxValue = values.isEmpty
        ? 1
        : values.reduce((a, b) => a > b ? a : b);

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Sales Overview',
            subtitle: 'Revenue performance',
          ),
          const SizedBox(height: 24),
          if (data.isEmpty)
            _emptyMessage('No sales data available yet')
          else
            SizedBox(
              height: 170,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(data.length, (index) {
                  final height = maxValue == 0
                      ? 0.0
                      : (values[index] / maxValue) * 125;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: height < 3 ? 3 : height,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(
                                alpha: index == data.length - 1 ? 1 : 0.4,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatChartDate(
                              data[index]['date'].toString(),
                            ),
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
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentBreakdown() {
    final cashTransactions = _transactionsByMethod('cash');
    final qrisTransactions = _transactionsByMethod('qris');

    final cashTotal = _paymentTotal('cash');
    final qrisTotal = _paymentTotal('qris');

    if (_paidTransactions.isEmpty) {
      return _sectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              title: 'Payment Methods',
              subtitle: 'Payment distribution',
            ),
            const SizedBox(height: 16),
            _emptyMessage(
              _transactionsData.isEmpty
                  ? 'Transaction data is not available.'
                  : 'No paid transactions for this period.',
            ),
          ],
        ),
      );
    }

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Payment Methods',
            subtitle: 'Paid transaction distribution',
          ),
          const SizedBox(height: 18),
          _paymentRow(
            title: 'Cash',
            icon: Icons.payments_outlined,
            count: cashTransactions.length,
            amount: cashTotal,
            color: const Color(0xFF25865A),
          ),
          const SizedBox(height: 16),
          _paymentRow(
            title: 'QRIS',
            icon: Icons.qr_code_rounded,
            count: qrisTransactions.length,
            amount: qrisTotal,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _paymentRow({
    required String title,
    required IconData icon,
    required int count,
    required int amount,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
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
                '$count transactions',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
        Text(
          _formatCurrency(amount),
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF302826),
          ),
        ),
      ],
    );
  }

  Widget _buildBestSellingProducts() {
    final products = _productsData.take(5).toList();

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Best-Selling Products',
            subtitle: 'Top-selling menu items',
          ),
          const SizedBox(height: 18),
          if (products.isEmpty)
            _emptyMessage('No products have been sold yet')
          else
            ...List.generate(products.length, (index) {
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
                            product['productName']?.toString() ?? '-',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF302826),
                            ),
                          ),
                          Text(
                            '${_toInt(product['totalSold'])} sold',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _formatCurrency(product['totalRevenue']),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF302826),
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 10),
          Text(
            'Best-selling product data is calculated from all paid transactions.',
            style: GoogleFonts.poppins(
              fontSize: 9,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions() {
    final orders = _recentOrders;

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Recent Transactions',
            subtitle: 'Latest orders',
          ),
          const SizedBox(height: 16),
          if (orders.isEmpty)
            _emptyMessage('No orders available for this period')
          else
            ...List.generate(orders.length, (index) {
              final order = orders[index];

              final status = order['status']?.toString() ?? 'pending';
              final statusColor = _statusColor(status);

              final transaction = _transactionForOrder(order['id']);
              final paymentMethod = _paymentLabel(
                transaction?['paymentMethod'],
              );

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == orders.length - 1 ? 0 : 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        status.toLowerCase() == 'completed'
                            ? Icons.check_rounded
                            : status.toLowerCase() == 'cancelled'
                                ? Icons.close_rounded
                                : Icons.receipt_long_rounded,
                        color: statusColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order['orderCode']?.toString() ?? '-',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF302826),
                            ),
                          ),
                          Text(
                            '${_formatTime(order['createdAt'])} • Payment: $paymentMethod',
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          Text(
                            _statusText(status),
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _formatCurrency(order['totalAmount']),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF302826),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _emptyMessage(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: Colors.grey.shade500,
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0E9EA)),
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
}
