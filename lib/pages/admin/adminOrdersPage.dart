
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_colors.dart';
import '../../services/api.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  String _selectedStatus = 'All';

  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _orders = [];

  bool _isLoading = true;
  String? _errorMessage;

  final Color textColor = const Color(0xFF302826);
  final Color secondaryColor = const Color(0xFF929292);
  final Color borderColor = const Color(0xFFF0EEEE);

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  // Mengambil data pesanan, detail pesanan, dan transaksi.
  Future<void> _loadOrders() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      // 1. Ambil seluruh pesanan.
      final response = await ApiService.get('/orders');

      if (response is! Map || response['data'] is! List) {
        throw Exception('Invalid order data format.');
      }

      final List<dynamic> orderData = response['data'];

      // 2. Ambil data transaksi.
      // Jika transaksi gagal dimuat, daftar pesanan tetap ditampilkan.
      List<dynamic> transactionData = [];

      try {
        final transactionResponse =
            await ApiService.get('/transactions');

        if (transactionResponse is Map &&
            transactionResponse['data'] is List) {
          transactionData = transactionResponse['data'];
        }
      } catch (_) {
        transactionData = [];
      }

      // 3. Buat pencocokan transaksi berdasarkan orderId.
      final Map<String, Map<String, dynamic>> transactionMap = {};

      for (final rawTransaction in transactionData) {
        if (rawTransaction is! Map) continue;

        final transaction =
            Map<String, dynamic>.from(rawTransaction);

        final orderId = transaction['orderId']?.toString();

        if (orderId != null) {
          transactionMap[orderId] = transaction;
        }
      }

      // 4. Ambil detail setiap pesanan.
      final detailedOrders = await Future.wait(
        orderData.map((rawOrder) async {
          final order = Map<String, dynamic>.from(rawOrder as Map);

          final orderId = order['id'];

          final detailResponse = await ApiService.get(
            '/orders/$orderId',
          );

          if (detailResponse is! Map ||
              detailResponse['data'] is! Map) {
            throw Exception('Invalid order details.');
          }

          final detail = Map<String, dynamic>.from(
            detailResponse['data'] as Map,
          );

          final createdAt = DateTime.tryParse(
            order['createdAt']?.toString() ?? '',
          );

          final rawItems = detail['items'] as List? ?? [];

          final items = rawItems.map((rawItem) {
            final item = Map<String, dynamic>.from(rawItem as Map);

            return {
              'name': item['productName']?.toString() ?? 'Product',
              'qty': (item['quantity'] as num?)?.toInt() ?? 0,
              'price': (item['unitPrice'] as num?)?.toInt() ?? 0,
              'subtotal': (item['subtotal'] as num?)?.toInt() ?? 0,
              'note': item['note']?.toString() ?? '',
            };
          }).toList();

          // Cocokkan transaksi dengan pesanan.
          final transaction =
              transactionMap[orderId.toString()];

          final rawPaymentMethod =
              transaction?['paymentMethod']?.toString() ?? '';

          final payment = _formatPaymentMethod(rawPaymentMethod);

          return {
            'id': order['orderCode']?.toString() ?? '-',
            'orderId': orderId,
            'table': 'Table ${order['tableNumber'] ?? '-'}',
            'date': createdAt != null ? _formatDate(createdAt) : '-',
            'time': createdAt != null ? _formatTime(createdAt) : '-',
            'status': _formatStatus(
              order['status']?.toString() ?? '',
            ),
            'payment': payment,
            'paymentStatus': transaction?['paymentStatus']?.toString() ?? '-',
            'total': (order['totalAmount'] as num?)?.toInt() ?? 0,
            'items': items,
          };
        }),
      );

      if (!mounted) return;

      setState(() {
        _orders = detailedOrders;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });
    }
  }

  String _formatPaymentMethod(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return 'Cash';
      case 'qris':
        return 'QRIS';
      default:
        return '-';
    }
  }

  String _formatStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'ready':
        return 'Ready';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatPrice(int price) {
    return 'Rp ${price.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    )}';
  }

  List<Map<String, dynamic>> get _filteredOrders {
    final search = _searchController.text.toLowerCase().trim();

    return _orders.where((order) {
      final matchesStatus = _selectedStatus == 'All' ||
          order['status'] == _selectedStatus;

      final matchesSearch =
          order['id'].toString().toLowerCase().contains(search) ||
          order['table'].toString().toLowerCase().contains(search);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
      case 'Ready':
        return const Color(0xFFEAF6EF);
      case 'Confirmed':
        return const Color(0xFFEDF3FC);
      case 'Preparing':
        return const Color(0xFFF9E9EC);
      case 'Pending':
        return const Color(0xFFFFF5E3);
      case 'Cancelled':
        return const Color(0xFFF2F2F2);
      default:
        return const Color(0xFFF5F5F5);
    }
  }

  Color _statusTextColor(String status) {
    switch (status) {
      case 'Completed':
      case 'Ready':
        return const Color(0xFF32865C);
      case 'Confirmed':
        return const Color(0xFF477DBB);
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

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Order History',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Monitor all restaurant orders',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: const Color(0xFFFBEDEF),
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: _isLoading ? null : _loadOrders,
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.refresh_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      style: GoogleFonts.poppins(
        fontSize: 12,
        color: textColor,
      ),
      decoration: InputDecoration(
        hintText: 'Search order code or table number...',
        hintStyle: GoogleFonts.poppins(
          fontSize: 11,
          color: Colors.grey.shade400,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 20,
          color: Colors.grey.shade500,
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
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: borderColor),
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

  Widget _buildStatusFilter() {
    final statuses = [
      'All',
      'Pending',
      'Confirmed',
      'Preparing',
      'Ready',
      'Completed',
      'Cancelled',
    ];

    return SizedBox(
      height: 37,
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
              color: selected ? AppColors.primary : borderColor,
            ),
            showCheckmark: false,
            labelStyle: GoogleFonts.poppins(
              fontSize: 10,
              color: selected ? Colors.white : textColor,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: _statusColor(status),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: _statusTextColor(status),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: secondaryColor,
        ),
        const SizedBox(width: 5),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: secondaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final items = order['items'] as List;
    final status = order['status'] as String;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _showOrderDetail(order),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBEDEF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order['id'],
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${order['date']} • ${order['time']}',
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            color: secondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(status),
                ],
              ),
              const SizedBox(height: 14),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildInfoItem(
                    Icons.table_restaurant_rounded,
                    order['table'],
                  ),
                  const SizedBox(width: 15),
                  _buildInfoItem(
                    Icons.shopping_bag_outlined,
                    '${items.length} products',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                items.map((item) {
                  return '${item['qty']}x ${item['name']}';
                }).join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  height: 1.5,
                  color: const Color(0xFF686868),
                ),
              ),
              const SizedBox(height: 13),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.payments_outlined,
                    size: 16,
                    color: secondaryColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    order['payment'],
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: secondaryColor,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatPrice(order['total'] as int),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: Colors.grey.shade400,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 40,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0xFFF8F8F8),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 27,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No Orders Found',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Try using a different search or filter.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: secondaryColor,
            ),
          ),
        ],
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
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 40,
            color: Colors.redAccent,
          ),
          const SizedBox(height: 12),
          Text(
            'Failed to Load Orders',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'An error occurred.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: secondaryColor,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _loadOrders,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailSection({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: secondaryColor,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  void _showOrderDetail(Map<String, dynamic> order) {
    final items = order['items'] as List;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
                children: [
                  Center(
                    child: Container(
                      width: 38,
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
                          'Order Details',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.pop(bottomSheetContext);
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  Text(
                    order['id'],
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 13),
                  _buildStatusBadge(order['status']),
                  const SizedBox(height: 18),
                  _detailSection(
                    child: Column(
                      children: [
                        _detailRow('Table Number', order['table']),
                        _detailRow('Date', order['date']),
                        _detailRow('Time', order['time']),
                        _detailRow('Payment Method', order['payment']),
                        _detailRow('Order Status', order['status']),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  _detailSection(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order Items',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Order item details',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 18),
                        ...items.map((item) {
                          final quantity = (item['qty'] as num).toInt();
                          final price = (item['price'] as num).toInt();

                          final subtotal =
                              (item['subtotal'] as num?)?.toInt() ??
                                  quantity * price;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 17),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFBEDEF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.restaurant_rounded,
                                    size: 17,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['name'],
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: textColor,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '$quantity x ${_formatPrice(price)}',
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          color: secondaryColor,
                                        ),
                                      ),
                                      if (item['note'] != null &&
                                          item['note'].toString().isNotEmpty)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 3),
                                          child: Text(
                                            'Note: ${item['note']}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 9,
                                              color: secondaryColor,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  _formatPrice(subtotal),
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        Divider(color: borderColor),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Payment',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                            Text(
                              _formatPrice(order['total'] as int),
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: Colors.white,
          onRefresh: _loadOrders,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
            children: [
              _buildHeader(),
              const SizedBox(height: 23),
              _buildSearchField(),
              const SizedBox(height: 17),
              _buildStatusFilter(),
              const SizedBox(height: 24),
              Row(
                children: [
                  Text(
                    'Order List',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${orders.length} orders',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: secondaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 85),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  ),
                )
              else if (_errorMessage != null)
                _buildErrorState()
              else if (orders.isEmpty)
                _buildEmptyState()
              else
                ...orders.map(
                  (order) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildOrderCard(order),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
