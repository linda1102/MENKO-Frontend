
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_colors.dart';
import '../../services/api.dart';

class CashierTransactionPage extends StatefulWidget {
  const CashierTransactionPage({super.key});

  @override
  State<CashierTransactionPage> createState() =>
      _CashierTransactionPageState();
}

class _CashierTransactionPageState extends State<CashierTransactionPage> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedStatus = 'All';

  List<Map<String, dynamic>> _transactions = [];

  bool _isLoading = true;
  bool _isFetchingTransactions = false;
  String? _errorMessage;
  Timer? _refreshTimer;

  final List<String> _statuses = [
    'All',
    'Paid',
    'Pending',
    'Failed',
  ];

  @override
  void initState() {
    super.initState();

    _loadTransactions();

    // Automatically checks for new transactions every 5 seconds.
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        _loadTransactions(showLoading: false);
      }
    });
  }

  Future<void> _loadTransactions({bool showLoading = true}) async {
    if (!mounted || _isFetchingTransactions) return;

    _isFetchingTransactions = true;

    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final response = await ApiService.get('/transactions');

      if (response is! Map || response['data'] is! List) {
        throw Exception('Invalid transaction data format from server.');
      }

      final List<dynamic> data = response['data'];

      final transactions = data.map<Map<String, dynamic>>((item) {
        final transaction = Map<String, dynamic>.from(item as Map);

        final status = _mapStatus(
          transaction['paymentStatus']?.toString() ?? '',
        );

        final method = _mapMethod(
          transaction['paymentMethod']?.toString() ?? '',
        );

        final createdAt = DateTime.tryParse(
          transaction['createdAt']?.toString() ?? '',
        )?.toLocal();

        final amountValue = transaction['amount'];
        final amount = amountValue is num
            ? amountValue.toInt()
            : int.tryParse(amountValue?.toString() ?? '') ?? 0;

        final reference = transaction['paymentReference']?.toString();

        return {
          'id': transaction['id'],
          'code': reference != null && reference.isNotEmpty
              ? reference
              : 'TRX-${transaction['id']}',
          'order': transaction['orderId']?.toString() ?? '-',
          'status': status,
          'method': method,
          'amount': amount,
          'date': createdAt != null ? _formatDate(createdAt) : '-',
          'time': createdAt != null ? _formatTime(createdAt) : '-',
          'paymentReference': transaction['paymentReference'],
          'paidAt': transaction['paidAt'],
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        _transactions = transactions;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;

        // Keep previously loaded data if an automatic refresh fails.
        if (showLoading || _transactions.isEmpty) {
          _errorMessage = error.toString().replaceFirst('Exception: ', '');
        }
      });
    } finally {
      _isFetchingTransactions = false;
    }
  }

  String _mapStatus(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
      case 'settlement':
      case 'capture':
        return 'Paid';
      case 'pending':
        return 'Pending';
      case 'failed':
      case 'deny':
      case 'cancel':
      case 'expire':
        return 'Failed';
      default:
        return 'Unknown';
    }
  }

  String _mapMethod(String method) {
    switch (method.toLowerCase()) {
      case 'qris':
        return 'QRIS';
      case 'cash':
        return 'Cash';
      default:
        return method.isEmpty ? '-' : method;
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return '$day-$month-$year';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  List<Map<String, dynamic>> get _filteredTransactions {
    final search = _searchController.text.toLowerCase().trim();

    return _transactions.where((transaction) {
      final matchesStatus = _selectedStatus == 'All' ||
          transaction['status'] == _selectedStatus;

      final matchesSearch =
          transaction['code'].toString().toLowerCase().contains(search) ||
          transaction['order'].toString().toLowerCase().contains(search);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  int get _totalTransactions {
    return _transactions
        .where((item) => item['status'] == 'Paid')
        .length;
  }

  int get _totalRevenue {
    return _transactions
        .where((item) => item['status'] == 'Paid')
        .fold<int>(
          0,
          (total, item) => total + (item['amount'] as int),
        );
  }

  String _formatPrice(int price) {
    return 'Rp ${price.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    )}';
  }

  Color _statusBackground(String status) {
    switch (status) {
      case 'Paid':
        return const Color(0xFFE5F5EC);
      case 'Pending':
        return const Color(0xFFFFF3D6);
      case 'Failed':
        return const Color(0xFFFCE8E8);
      default:
        return Colors.grey.shade100;
    }
  }

  Color _statusForeground(String status) {
    switch (status) {
      case 'Paid':
        return const Color(0xFF25865A);
      case 'Pending':
        return const Color(0xFFB7791F);
      case 'Failed':
        return const Color(0xFFC44545);
      default:
        return Colors.grey;
    }
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Transactions',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF302826),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Monitor and review customer payments',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFF9E7EB),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.receipt_long_rounded,
            color: AppColors.primary,
            size: 22,
          ),
        ),
      ],
    );
  }

  Widget _buildSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE5E6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFF9E7EB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Total Successful Payments',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _formatPrice(_totalRevenue),
            style: GoogleFonts.poppins(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF302826),
            ),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: Colors.grey.shade100),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: Color(0xFF25865A),
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                '$_totalTransactions successful transactions',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      style: GoogleFonts.poppins(fontSize: 12),
      decoration: InputDecoration(
        hintText: 'Search transaction or order code...',
        hintStyle: GoogleFonts.poppins(
          fontSize: 11,
          color: Colors.grey.shade400,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: Colors.grey.shade500,
          size: 20,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Colors.grey.shade500,
                ),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFEDE5E6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFEDE5E6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildFilter() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _statuses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final status = _statuses[index];
          final selected = _selectedStatus == status;

          return ChoiceChip(
            label: Text(status),
            selected: selected,
            onSelected: (_) {
              setState(() {
                _selectedStatus = status;
              });
            },
            selectedColor: AppColors.primary,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected
                  ? AppColors.primary
                  : const Color(0xFFEDE5E6),
            ),
            showCheckmark: false,
            labelStyle: GoogleFonts.poppins(
              fontSize: 11,
              color: selected ? Colors.white : Colors.grey.shade600,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _statusBackground(status),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: _statusForeground(status),
        ),
      ),
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> transaction) {
    final isQris = transaction['method'] == 'QRIS';

    return InkWell(
      onTap: () => _showTransactionDetail(transaction),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEDE5E6)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9E7EB),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    isQris
                        ? Icons.qr_code_rounded
                        : Icons.payments_outlined,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction['code'].toString(),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF302826),
                        ),
                      ),
                      Text(
                        'Order ${transaction['order']}',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(transaction['status'].toString()),
              ],
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: Colors.grey.shade100),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Payment Method',
                        style: GoogleFonts.poppins(
                          fontSize: 9,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        transaction['method'].toString(),
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF302826),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Total Amount',
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatPrice(transaction['amount'] as int),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF302826),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 13,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(width: 5),
                Text(
                  '${transaction['date']} • ${transaction['time']}',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: Colors.grey.shade500,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 10,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetail(Map<String, dynamic> transaction) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
              decoration: const BoxDecoration(
                color: Color(0xFFF8F9FB),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Transaction Details',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF302826),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(bottomSheetContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEDE5E6)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Total Amount',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _formatPrice(transaction['amount'] as int),
                          style: GoogleFonts.poppins(
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildStatusBadge(transaction['status'].toString()),
                        const SizedBox(height: 20),
                        _detailRow(
                          'Transaction Code',
                          transaction['code'].toString(),
                        ),
                        _detailRow(
                          'Order ID',
                          transaction['order'].toString(),
                        ),
                        _detailRow(
                          'Date',
                          transaction['date'].toString(),
                        ),
                        _detailRow(
                          'Time',
                          transaction['time'].toString(),
                        ),
                        _detailRow(
                          'Payment Method',
                          transaction['method'].toString(),
                        ),
                        if (transaction['paidAt'] != null)
                          _detailRow(
                            'Paid At',
                            DateTime.tryParse(
                                  transaction['paidAt'].toString(),
                                )
                                ?.toLocal()
                                .toString() ??
                                '-',
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.grey.shade500,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF302826),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 35),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE5E6)),
      ),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: const Color(0xFFF9E7EB),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 30,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No Transactions Yet',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF302826),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Customer payment transactions will appear here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 45),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE5E6)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 38,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'Failed to Load Transactions',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF302826),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'An error occurred while fetching data.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _loadTransactions(),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: Text(
              'Try Again',
              style: GoogleFonts.poppins(fontSize: 11),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transactions = _filteredTransactions;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _loadTransactions(showLoading: false),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
            children: [
              _buildHeader(),
              const SizedBox(height: 22),
              _buildSummary(),
              const SizedBox(height: 24),
              Text(
                'Search Transactions',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF302826),
                ),
              ),
              const SizedBox(height: 9),
              _buildSearchField(),
              const SizedBox(height: 20),
              Text(
                'Payment Status',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF302826),
                ),
              ),
              const SizedBox(height: 9),
              _buildFilter(),
              const SizedBox(height: 23),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Transaction List',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF302826),
                    ),
                  ),
                  Text(
                    _isLoading
                        ? 'Loading...'
                        : '${transactions.length} transactions',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_isLoading)
                _buildLoadingState()
              else if (_errorMessage != null)
                _buildErrorState()
              else if (transactions.isEmpty)
                _buildEmptyState()
              else
                ...transactions.map(
                  (transaction) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildTransactionCard(transaction),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
