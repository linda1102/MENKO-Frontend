
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/app_colors.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  String _selectedPeriod = 'Today';
  String _selectedStatus = 'All';
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _orders = [
    {
      'id': 'ORD-001',
      'table': 'Table 01',
      'date': '30 Nov 2026',
      'time': '10:30',
      'status': 'Completed',
      'payment': 'QRIS',
      'total': 58000,
      'items': [
        {'name': 'Tori Paitan Ramen', 'qty': 2, 'price': 28000},
        {'name': 'Ocha', 'qty': 1, 'price': 2000},
      ],
    },
    {
      'id': 'ORD-002',
      'table': 'Table 03',
      'date': '30 Nov 2026',
      'time': '10:45',
      'status': 'Completed',
      'payment': 'Cash',
      'total': 45000,
      'items': [
        {'name': 'Shoyu Ramen', 'qty': 1, 'price': 25000},
        {'name': 'Gyoza', 'qty': 1, 'price': 15000},
        {'name': 'Ocha', 'qty': 1, 'price': 5000},
      ],
    },
    {
      'id': 'ORD-003',
      'table': 'Table 02',
      'date': '30 Nov 2026',
      'time': '11:00',
      'status': 'Completed',
      'payment': 'QRIS',
      'total': 57000,
      'items': [
        {'name': 'Miso Ramen', 'qty': 2, 'price': 27000},
        {'name': 'Ajitama Egg', 'qty': 1, 'price': 3000},
      ],
    },
    {
      'id': 'ORD-004',
      'table': 'Table 05',
      'date': '30 Nov 2026',
      'time': '11:15',
      'status': 'Preparing',
      'payment': 'Cash',
      'total': 35000,
      'items': [
        {'name': 'Tantanmen Ramen', 'qty': 1, 'price': 30000},
        {'name': 'Ocha', 'qty': 1, 'price': 5000},
      ],
    },
    {
      'id': 'ORD-005',
      'table': 'Table 04',
      'date': '30 Nov 2026',
      'time': '11:30',
      'status': 'Cancelled',
      'payment': 'QRIS',
      'total': 48000,
      'items': [
        {'name': 'Tori Paitan Ramen', 'qty': 1, 'price': 28000},
        {'name': 'Gyoza', 'qty': 1, 'price': 15000},
        {'name': 'Ocha', 'qty': 1, 'price': 5000},
      ],
    },
    {
      'id': 'ORD-006',
      'table': 'Table 02',
      'date': '30 Nov 2026',
      'time': '12:00',
      'status': 'Pending',
      'payment': 'QRIS',
      'total': 30000,
      'items': [
        {'name': 'Shoyu Ramen', 'qty': 1, 'price': 25000},
        {'name': 'Ocha', 'qty': 1, 'price': 5000},
      ],
    },
  ];

  int get _totalOrders => _orders.length;

  int get _completedOrders =>
      _orders.where((order) => order['status'] == 'Completed').length;

  int get _cancelledOrders =>
      _orders.where((order) => order['status'] == 'Cancelled').length;

  int get _pendingOrders =>
      _orders.where((order) => order['status'] == 'Pending').length;

  int get _totalRevenue {
    return _orders
        .where((order) => order['status'] == 'Completed')
        .fold<int>(0, (sum, order) => sum + (order['total'] as int));
  }

  int get _cashRevenue {
    return _orders
        .where((order) =>
            order['status'] == 'Completed' && order['payment'] == 'Cash')
        .fold<int>(0, (sum, order) => sum + (order['total'] as int));
  }

  int get _qrisRevenue {
    return _orders
        .where((order) =>
            order['status'] == 'Completed' && order['payment'] == 'QRIS')
        .fold<int>(0, (sum, order) => sum + (order['total'] as int));
  }

  List<Map<String, dynamic>> get _filteredOrders {
    return _orders.where((order) {
      final matchesStatus = _selectedStatus == 'All' ||
          order['status'] == _selectedStatus;

      final search = _searchController.text.toLowerCase();

      final matchesSearch = order['id'].toLowerCase().contains(search) ||
          order['table'].toLowerCase().contains(search);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  String _formatPrice(int price) {
    return 'Rp ${price.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    )}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return const Color(0xFFE4F5EA);
      case 'Preparing':
        return const Color(0xFFF9E7EB);
      case 'Pending':
        return const Color(0xFFFFF3D6);
      case 'Cancelled':
        return const Color(0xFFF1F1F1);
      default:
        return Colors.grey.shade100;
    }
  }

  Color _statusTextColor(String status) {
    switch (status) {
      case 'Completed':
        return const Color(0xFF27834A);
      case 'Preparing':
        return AppColors.primary;
      case 'Pending':
        return const Color(0xFFB7791F);
      case 'Cancelled':
        return Colors.grey.shade600;
      default:
        return Colors.grey;
    }
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: highlight
            ? null
            : Border.all(color: const Color(0xFFF0E9EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: highlight
                        ? Colors.white.withOpacity(0.8)
                        : Colors.grey.shade500,
                  ),
                ),
              ),
              Icon(
                icon,
                size: 18,
                color: highlight
                    ? Colors.white
                    : AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: highlight ? Colors.white : const Color(0xFF302826),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: highlight
                  ? Colors.white.withOpacity(0.75)
                  : Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodFilter() {
    final periods = ['Today', 'This Week', 'This Month'];

    return Row(
      children: periods.map((period) {
        final selected = _selectedPeriod == period;

        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedPeriod = period;
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : const Color(0xFFF0E9EA),
                ),
              ),
              child: Center(
                child: Text(
                  period,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: selected
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: selected
                        ? Colors.white
                        : Colors.grey.shade600,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPaymentSummary() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0E9EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Breakdown',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          _paymentRow(
            'Cash',
            _formatPrice(_cashRevenue),
            Icons.payments_outlined,
          ),
          const SizedBox(height: 14),
          _paymentRow(
            'QRIS',
            _formatPrice(_qrisRevenue),
            Icons.qr_code_rounded,
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.grey.shade100),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Revenue',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                _formatPrice(_totalRevenue),
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentRow(String title, String value, IconData icon) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFF9E7EB),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 18,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusFilter() {
    final statuses = ['All', 'Completed', 'Pending', 'Preparing', 'Cancelled'];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: statuses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final status = statuses[index];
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
                  : const Color(0xFFF0E9EA),
            ),
            showCheckmark: false,
            labelStyle: GoogleFonts.poppins(
              fontSize: 11,
              color: selected ? Colors.white : Colors.grey.shade600,
              fontWeight: selected
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    return GestureDetector(
      onTap: () => _showOrderDetail(order),
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF0E9EA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order['id'],
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(order['status']),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    order['status'],
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: _statusTextColor(order['status']),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.table_restaurant_rounded,
                  size: 15,
                  color: Colors.grey.shade500,
                ),
                const SizedBox(width: 5),
                Text(
                  order['table'],
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(width: 14),
                Icon(
                  Icons.access_time_rounded,
                  size: 15,
                  color: Colors.grey.shade500,
                ),
                const SizedBox(width: 5),
                Text(
                  order['time'],
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              (order['items'] as List)
                  .map((item) => '${item['qty']}x ${item['name']}')
                  .join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFF302826),
              ),
            ),
            const SizedBox(height: 14),
            Divider(color: Colors.grey.shade100, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    order['payment'],
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ),
                Text(
                  _formatPrice(order['total']),
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF302826),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 12,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showOrderDetail(Map<String, dynamic> order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(26),
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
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
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Order Details',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  Text(
                    order['id'],
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _statusColor(order['status']),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      order['status'],
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _statusTextColor(order['status']),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _detailRow('Table', order['table']),
                  _detailRow('Date', order['date']),
                  _detailRow('Time', order['time']),
                  _detailRow('Payment', order['payment']),
                  const SizedBox(height: 18),
                  Divider(color: Colors.grey.shade200),
                  const SizedBox(height: 12),
                  Text(
                    'Order Items',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...(order['items'] as List).map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item['qty']}x ${item['name']}',
                              style: GoogleFonts.poppins(fontSize: 12),
                            ),
                          ),
                          Text(
                            _formatPrice(item['qty'] * item['price']),
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  Divider(color: Colors.grey.shade200),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        _formatPrice(order['total']),
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'This page is for viewing order history only.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.grey.shade500,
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

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orders = _filteredOrders;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Sales & Orders',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF302826),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Monitor sales and order history',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 22),
            _buildPeriodFilter(),
            const SizedBox(height: 18),
            _summaryCard(
              title: 'Total Revenue',
              value: _formatPrice(_totalRevenue),
              subtitle: 'From completed orders',
              icon: Icons.payments_outlined,
              highlight: true,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _summaryCard(
                    title: 'Total Orders',
                    value: _totalOrders.toString(),
                    subtitle: 'All transactions',
                    icon: Icons.receipt_long_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _summaryCard(
                    title: 'Completed',
                    value: _completedOrders.toString(),
                    subtitle: 'Successful orders',
                    icon: Icons.check_circle_outline_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _summaryCard(
                    title: 'Cancelled',
                    value: _cancelledOrders.toString(),
                    subtitle: 'Cancelled orders',
                    icon: Icons.cancel_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _summaryCard(
                    title: 'Pending Payment',
                    value: _pendingOrders.toString(),
                    subtitle: 'Awaiting payment',
                    icon: Icons.schedule_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _buildPaymentSummary(),
            const SizedBox(height: 24),
            Text(
              'Order History',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.poppins(fontSize: 12),
              decoration: InputDecoration(
                hintText: 'Search order ID or table...',
                hintStyle: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey.shade400,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: Colors.grey.shade500,
                  size: 20,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFFF0E9EA),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFFF0E9EA),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _buildStatusFilter(),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Transactions',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${orders.length} orders',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (orders.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        size: 45,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No orders found',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...orders.map(_buildOrderCard),
          ],
        ),
      ),
    );
  }
}
