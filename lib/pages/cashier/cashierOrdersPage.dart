import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_colors.dart';
import '../../services/api.dart';

class CashierOrderPage extends StatefulWidget {
  const CashierOrderPage({super.key});

  @override
  State<CashierOrderPage> createState() => _CashierOrderPageState();
}

class _CashierOrderPageState extends State<CashierOrderPage> {
  String _selectedStatus = 'All';

  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _orders = [];

  bool _isLoading = true;
  bool _isFetchingOrders = false;

  String? _errorMessage;
  Timer? _refreshTimer;
  String? _updatingOrderId;

  final List<String> _statuses = [
    'All',
    'Pending',
    'Confirmed',
    'Preparing',
    'Ready',
    'Completed',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();

    _loadOrders();

    // Refresh pesanan dan transaksi setiap 5 detik.
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        if (mounted) {
          _loadOrders(showLoading: false);
        }
      },
    );
  }

  // =========================================================
  // LOAD ORDERS & TRANSACTIONS
  // =========================================================

  Future<void> _loadOrders({bool showLoading = true}) async {
    if (!mounted || _isFetchingOrders) return;

    _isFetchingOrders = true;

    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final responses = await Future.wait([
        ApiService.get('/orders'),
        ApiService.get('/transactions'),
      ]);

      final orderResponse = responses[0];
      final transactionResponse = responses[1];

      if (orderResponse is! Map || orderResponse['data'] is! List) {
        throw Exception('Invalid order response.');
      }

      final orderList = orderResponse['data'] as List;

      // GET /transactions mengembalikan:
      // { success, message, data: [...] }
      //
      // Setiap transaksi memiliki:
      // orderId, paymentMethod, paymentStatus, amount,
      // paidAt, createdAt.

      final transactions = <Map<String, dynamic>>[];

      if (transactionResponse is Map &&
          transactionResponse['data'] is List) {
        for (final item in transactionResponse['data']) {
          if (item is Map) {
            transactions.add(Map<String, dynamic>.from(item));
          }
        }
      }

      final transactionMap = <int, Map<String, dynamic>>{};

      for (final transaction in transactions) {
        final orderId = _toInt(transaction['orderId']);

        if (orderId != null) {
          transactionMap[orderId] = transaction;
        }
      }

      final results = await Future.wait(
        orderList.map((order) async {
          final orderData = Map<String, dynamic>.from(order);

          final backendId = _toInt(orderData['id']);

          final transaction = backendId != null
              ? transactionMap[backendId]
              : null;

          try {
            final detailResponse = await ApiService.get(
              '/orders/${orderData['id']}',
            );

            final detailData =
                detailResponse is Map ? detailResponse['data'] : null;

            if (detailData is Map) {
              return _mapOrder(
                orderData,
                Map<String, dynamic>.from(detailData),
                transaction,
              );
            }

            return _mapOrder(orderData, orderData, transaction);
          } catch (_) {
            return _mapOrder(orderData, orderData, transaction);
          }
        }),
      );

      if (!mounted) return;

      setState(() {
        _orders = results;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;

        if (showLoading || _orders.isEmpty) {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        }
      });
    } finally {
      _isFetchingOrders = false;
    }
  }

  // =========================================================
  // DATA MAPPING
  // =========================================================

  int? _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '');
  }

  Map<String, dynamic> _mapOrder(
    Map<String, dynamic> order,
    Map<String, dynamic> detail,
    Map<String, dynamic>? transaction,
  ) {
    final createdAt = DateTime.tryParse(
      (order['createdAt'] ?? detail['createdAt'] ?? '').toString(),
    )?.toLocal();

    final rawItems = detail['items'] ?? order['items'] ?? [];

    final items = rawItems is List
        ? rawItems.whereType<Map>().map((item) {
            final data = Map<String, dynamic>.from(item);

            final quantity = _toInt(data['quantity']) ?? 0;
            final price = _toInt(data['unitPrice']) ?? 0;

            return {
              'name': data['productName'] ?? '-',
              'qty': quantity,
              'price': price,
              'subtotal':
                  _toInt(data['subtotal']) ?? quantity * price,
              'note': data['note'] ?? '',
            };
          }).toList()
        : <Map<String, dynamic>>[];

    final paymentMethod =
        transaction?['paymentMethod']?.toString().toLowerCase();

    final paymentStatus =
        transaction?['paymentStatus']?.toString().toLowerCase();

    final paymentAmount = _toInt(transaction?['amount']);

    return {
      'backendId': order['id'],
      'id': order['orderCode'] ?? 'ORD-${order['id']}',
      'table': 'Table ${order['tableNumber'] ?? '-'}',
      'date': createdAt != null ? _formatDate(createdAt) : '-',
      'time': createdAt != null ? _formatTime(createdAt) : '-',
      'status': _translateStatus(
        order['status']?.toString() ?? 'pending',
      ),
      'statusCode': order['status'] ?? 'pending',

      // Data pembayaran diambil dari tabel transactions.
      'payment': _translatePaymentMethod(paymentMethod),
      'paymentCode': paymentMethod ?? '',
      'paymentStatus': _translatePaymentStatus(paymentStatus),
      'paymentStatusCode': paymentStatus ?? '',
      'paymentAmount': paymentAmount,

      'total': _toInt(order['totalAmount']) ?? 0,
      'items': items,
    };
  }

  String _translateStatus(String status) {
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

  String _translatePaymentMethod(String? method) {
    switch (method) {
      case 'cash':
        return 'Cash';
      case 'qris':
        return 'QRIS';
      default:
        return '-';
    }
  }

  String _translatePaymentStatus(String? status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'paid':
        return 'Paid';
      case 'failed':
        return 'Failed';
      default:
        return 'Unavailable';
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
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

  // =========================================================
  // FILTER & SEARCH
  // =========================================================

  List<Map<String, dynamic>> get _filteredOrders {
    final search = _searchController.text.toLowerCase().trim();

    return _orders.where((order) {
      final matchesStatus =
          _selectedStatus == 'All' ||
          order['status'] == _selectedStatus;

      final matchesSearch =
          order['id'].toString().toLowerCase().contains(search) ||
          order['table'].toString().toLowerCase().contains(search);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  // =========================================================
  // UPDATE ORDER STATUS
  // =========================================================

  Future<void> _updateOrderStatus(
    Map<String, dynamic> order,
    String newStatus,
  ) async {
    final backendId = order['backendId'];

    if (backendId == null) {
      _showMessage('Order ID not found.');
      return;
    }

    final orderId = backendId.toString();

    if (_updatingOrderId != null) return;

    setState(() {
      _updatingOrderId = orderId;
    });

    try {
      await ApiService.patch('/orders/$orderId/status', {
        'status': newStatus,
      });

      if (!mounted) return;

      _showMessage('Order status updated successfully.');

      await _loadOrders(showLoading: false);
    } catch (e) {
      if (!mounted) return;

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _updatingOrderId = null;
        });
      }
    }
  }

  // =========================================================
  // CONFIRM CASH PAYMENT
  // =========================================================

  Future<void> _confirmCashPayment(
    Map<String, dynamic> order,
  ) async {
    final backendId = order['backendId'];

    if (backendId == null) {
      _showMessage('Order ID not found.');
      return;
    }

    final orderId = backendId.toString();

    if (_updatingOrderId != null) return;

    setState(() {
      _updatingOrderId = orderId;
    });

    try {
      await ApiService.post(
        '/transactions/$orderId/cash/confirm',
        {},
      );

      if (!mounted) return;

      _showMessage('Cash payment confirmed successfully.');

      await _loadOrders(showLoading: false);
    } catch (e) {
      if (!mounted) return;

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _updatingOrderId = null;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF302826),
      ),
    );
  }

  // =========================================================
  // COLORS
  // =========================================================

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
      case 'Ready':
        return const Color(0xFFE5F5EC);
      case 'Confirmed':
        return const Color(0xFFE5F0FF);
      case 'Preparing':
        return const Color(0xFFFCE8EC);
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
      case 'Ready':
        return const Color(0xFF25865A);
      case 'Confirmed':
        return const Color(0xFF3478C7);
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

  Color _paymentStatusColor(String status) {
    switch (status) {
      case 'Paid':
        return const Color(0xFFE5F5EC);
      case 'Pending':
        return const Color(0xFFFFF3D6);
      case 'Failed':
        return const Color(0xFFFCE8EC);
      default:
        return Colors.grey.shade100;
    }
  }

  Color _paymentStatusTextColor(String status) {
    switch (status) {
      case 'Paid':
        return const Color(0xFF25865A);
      case 'Pending':
        return const Color(0xFFB7791F);
      case 'Failed':
        return const Color(0xFFC03945);
      default:
        return Colors.grey.shade600;
    }
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Orders',
                style: GoogleFonts.poppins(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF302826),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'View and manage customer orders',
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
            border: Border.all(color: const Color(0xFFEDE5E6)),
          ),
          child: const Icon(
            Icons.receipt_long_rounded,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // SEARCH
  // =========================================================

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      style: GoogleFonts.poppins(fontSize: 12),
      decoration: InputDecoration(
        hintText: 'Search order code or table...',
        hintStyle: GoogleFonts.poppins(
          fontSize: 12,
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
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEDE5E6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEDE5E6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.2,
          ),
        ),
      ),
    );
  }

  // =========================================================
  // STATUS FILTER
  // =========================================================

  Widget _buildStatusFilter() {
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
            selectedColor: const Color(0xFFC91F2D),
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected
                  ? const Color(0xFFC91F2D)
                  : const Color(0xFFEDE5E6),
            ),
            showCheckmark: false,
            labelStyle: GoogleFonts.poppins(
              fontSize: 11,
              color: selected ? Colors.white : Colors.grey.shade600,
              fontWeight:
                  selected ? FontWeight.w600 : FontWeight.w400,
            ),
          );
        },
      ),
    );
  }

  // =========================================================
  // BADGES
  // =========================================================

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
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

  Widget _buildPaymentBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: _paymentStatusColor(status),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: _paymentStatusTextColor(status),
        ),
      ),
    );
  }

  // =========================================================
  // ORDER ACTIONS
  // =========================================================

  Widget _buildOrderActions(Map<String, dynamic> order) {
    final status = order['statusCode'].toString();
    final paymentMethod = order['paymentCode'].toString();
    final paymentStatus = order['paymentStatusCode'].toString();

    final orderId = order['backendId'].toString();
    final isUpdating = _updatingOrderId == orderId;

    if (status == 'completed' || status == 'cancelled') {
      return const SizedBox.shrink();
    }

    // Pesanan pending hanya boleh dikonfirmasi setelah pembayaran.
    if (status == 'pending') {
      // Cash: kasir mengonfirmasi pembayaran melalui endpoint khusus.
      if (paymentMethod == 'cash' && paymentStatus == 'pending') {
        return SizedBox(
          width: double.infinity,
          height: 40,
          child: ElevatedButton(
            onPressed: isUpdating
                ? null
                : () => _confirmCashPayment(order),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: isUpdating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Confirm Cash Payment',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        );
      }

      // QRIS harus menunggu webhook Midtrans.
      if (paymentStatus == 'pending') {
        return _waitingPaymentMessage(
          'Waiting for customer payment',
        );
      }

      if (paymentStatus == 'failed') {
        return _waitingPaymentMessage(
          'Payment failed. Waiting for customer',
        );
      }

      // Pembayaran sudah berhasil, pesanan bisa dikonfirmasi.
      if (paymentStatus == 'paid') {
        return SizedBox(
          width: double.infinity,
          height: 40,
          child: ElevatedButton(
            onPressed: isUpdating
                ? null
                : () => _updateOrderStatus(order, 'confirmed'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: isUpdating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Confirm Order',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        );
      }

      return const SizedBox.shrink();
    }

    String nextStatus = '';
    String buttonText = '';

    switch (status) {
      case 'confirmed':
        nextStatus = 'preparing';
        buttonText = 'Start Preparing';
        break;
      case 'preparing':
        nextStatus = 'ready';
        buttonText = 'Mark as Ready';
        break;
      case 'ready':
        nextStatus = 'completed';
        buttonText = 'Complete Order';
        break;
    }

    if (nextStatus.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: double.infinity,
      height: 40,
      child: ElevatedButton(
        onPressed: isUpdating
            ? null
            : () => _updateOrderStatus(order, nextStatus),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: isUpdating
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                buttonText,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  Widget _waitingPaymentMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.hourglass_top_rounded,
            size: 15,
            color: Color(0xFFB7791F),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: const Color(0xFF946313),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // ORDER CARD
  // =========================================================

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final items = order['items'] as List;
    final status = order['status'] as String;

    return InkWell(
      onTap: () => _showOrderDetail(order),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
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
                Expanded(
                  child: Text(
                    order['id'].toString(),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                _buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.table_restaurant_rounded,
                  size: 15,
                  color: Colors.grey.shade500,
                ),
                const SizedBox(width: 5),
                Text(
                  order['table'].toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(width: 14),
                Icon(
                  Icons.calendar_today_rounded,
                  size: 13,
                  color: Colors.grey.shade500,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    order['date'].toString(),
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                Icon(
                  Icons.access_time_rounded,
                  size: 14,
                  color: Colors.grey.shade500,
                ),
                const SizedBox(width: 5),
                Text(
                  order['time'].toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              items.isEmpty
                  ? 'Order details are not available'
                  : items.map((item) {
                      return '${item['qty']}x ${item['name']}';
                    }).join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFF302826),
              ),
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: Colors.grey.shade100),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        size: 15,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        order['payment'].toString(),
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(width: 7),
                      _buildPaymentBadge(
                        order['paymentStatus'].toString(),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formatPrice(order['total'] as int),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF302826),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 11,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
            if (status != 'Completed' && status != 'Cancelled') ...[
              const SizedBox(height: 14),
              _buildOrderActions(order),
            ],
          ],
        ),
      ),
    );
  }

  // =========================================================
  // ORDER DETAIL
  // =========================================================

  Widget _detailSection({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE5E6)),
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
                color: Colors.grey.shade500,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF302826),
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
                color: Color(0xFFF8F9FB),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF302826),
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
                    order['id'].toString(),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildStatusBadge(order['status']),
                  const SizedBox(height: 20),

                  // Order information.
                  _detailSection(
                    child: Column(
                      children: [
                        _detailRow('Table Number', order['table'].toString()),
                        _detailRow('Date', order['date'].toString()),
                        _detailRow('Time', order['time'].toString()),
                        _detailRow(
                          'Payment Method',
                          order['payment'].toString(),
                        ),
                        _detailRow(
                          'Payment Status',
                          order['paymentStatus'].toString(),
                        ),
                        _detailRow(
                          'Order Status',
                          order['status'].toString(),
                        ),
                        _detailRow(
                          'Transaction Amount',
                          order['paymentAmount'] != null
                              ? _formatPrice(order['paymentAmount'] as int)
                              : '-',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Product information.
                  _detailSection(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order Items',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF302826),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Products included in this order',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (items.isEmpty)
                          Text(
                            'Order details are not available.',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ...items.map((item) {
                          final quantity =
                              (item['qty'] as num?)?.toInt() ?? 0;
                          final price =
                              (item['price'] as num?)?.toInt() ?? 0;
                          final subtotal =
                              (item['subtotal'] as num?)?.toInt() ??
                                  quantity * price;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9E7EB),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.restaurant_rounded,
                                    size: 16,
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
                                        item['name'].toString(),
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF302826),
                                        ),
                                      ),
                                      Text(
                                        '$quantity x ${_formatPrice(price)}',
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                      if (item['note'] != null &&
                                          item['note'].toString().isNotEmpty)
                                        Text(
                                          'Note: ${item['note']}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 9,
                                            color: Colors.grey.shade500,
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
                                    color: const Color(0xFF302826),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        Divider(color: Colors.grey.shade200),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Payment',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF302826),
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
                  Center(
                    child: Text(
                      'Order Information',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // =========================================================
  // EMPTY & ERROR STATES
  // =========================================================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE5E6)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 42,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            'No orders found',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF302826),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Try another search keyword or filter.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE5E6)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 40,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'Failed to Load Orders',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF302826),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _loadOrders(),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: Text(
              'Try Again',
              style: GoogleFonts.poppins(fontSize: 11),
            ),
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

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final orders = _filteredOrders;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _loadOrders(showLoading: false),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildSearchField(),
              const SizedBox(height: 18),
              _buildStatusFilter(),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order List',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF302826),
                    ),
                  ),
                  Text(
                    '${orders.length} orders',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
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