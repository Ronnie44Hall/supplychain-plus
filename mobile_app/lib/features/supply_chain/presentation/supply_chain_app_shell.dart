import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../auth/presentation/login_page.dart';
import '../../../core/network/api_client.dart';
import '../data/demo_data.dart';
import '../domain/models.dart';

class SupplyChainAppShell extends StatefulWidget {
  const SupplyChainAppShell({super.key});

  @override
  State<SupplyChainAppShell> createState() => _SupplyChainAppShellState();
}

class _SupplyChainAppShellState extends State<SupplyChainAppShell> {
  int _currentIndex = 0;
  final NumberFormat _money = NumberFormat.currency(
    locale: 'en_KE',
    symbol: 'KSh ',
    decimalDigits: 0,
  );

  late List<InventoryItem> _inventory;
  late List<SupplyOrder> _orders;
  late List<Partner> _partners;
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _inventory = List<InventoryItem>.from(inventoryItems);
    _orders = List<SupplyOrder>.from(supplyOrders);
    _partners = List<Partner>.from(partners);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBackendData();
    });
  }

  List<StockAlert> get _alerts => _inventory
      .where((item) => item.isLowStock)
      .map(
        (item) => StockAlert(
          itemName: item.name,
          currentStock: item.stockLevel,
          reorderPoint: item.reorderPoint,
          severity: item.stockLevel < item.reorderPoint / 2 ? 'critical' : 'warning',
        ),
      )
      .toList();

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF4F6F8),
        body: SafeArea(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.cloud_off, color: Colors.red, size: 44),
                  const SizedBox(height: 12),
                  Text(_loadError!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _loadBackendData,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final pages = [
      _buildDashboard(),
      _buildInventoryPage(),
      _buildOrdersPage(),
      _buildPartnersPage(),
      _buildAlertsPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: SafeArea(child: pages[_currentIndex]),
      bottomNavigationBar: NavigationBar(
        height: 74,
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Inventory'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.handshake_outlined), selectedIcon: Icon(Icons.handshake), label: 'Partners'),
          NavigationDestination(icon: Icon(Icons.notifications_active_outlined), selectedIcon: Icon(Icons.notifications_active), label: 'Alerts'),
        ],
      ),
      floatingActionButton: _currentIndex == 1
          ? FloatingActionButton.extended(
              onPressed: _showStockUpdateForm,
              backgroundColor: const Color(0xFFF68B1E),
              label: const Text('Update Stock'),
              icon: const Icon(Icons.edit_note),
            )
          : _currentIndex == 2
              ? FloatingActionButton.extended(
                  onPressed: _showOrderForm,
                  backgroundColor: const Color(0xFF0F766E),
                  label: const Text('New Order'),
                  icon: const Icon(Icons.add_shopping_cart),
                )
              : _currentIndex == 3
                  ? FloatingActionButton.extended(
                      onPressed: _showPartnerMessageForm,
                      backgroundColor: const Color(0xFF264653),
                      label: const Text('Message'),
                      icon: const Icon(Icons.forum_outlined),
                    )
                  : null,
    );
  }

  Future<void> _loadBackendData() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final api = context.read<ApiClient>();
      final inventoryResponse = await api.get('/scm/inventory');
      final ordersResponse = await api.get('/scm/orders');
      final partnersResponse = await api.get('/scm/partners');

      final inventory = (inventoryResponse.data['data'] as List<dynamic>)
          .map((item) => InventoryItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final orders = (ordersResponse.data['data'] as List<dynamic>)
          .map((item) => SupplyOrder.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final partners = (partnersResponse.data['data'] as List<dynamic>)
          .map((item) => Partner.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();

      if (!mounted) return;
      setState(() {
        _inventory = inventory;
        _orders = orders;
        _partners = partners;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Unable to connect to the SCM backend. Start the backend server and try again.';
      });
    }
  }

  Widget _buildDashboard() {
    final totalStock = _inventory.fold<int>(0, (sum, item) => sum + item.stockLevel);
    final inventoryValue = _inventory.fold<double>(
      0,
      (sum, item) => sum + (item.stockLevel * item.priceKsh),
    );
    return ListView(
      key: const ValueKey('dashboard'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFF68B1E), Color(0xFFF4A261), Color(0xFFFFD6A5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33F68B1E),
                blurRadius: 18,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SupplySync SCM', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              Text(
                'Retail supply chain operations on phone.',
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
              ),
              SizedBox(height: 10),
              Text(
                'Track inventory, update availability, process orders, and coordinate suppliers with retailers in real time.',
                style: TextStyle(color: Colors.white, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.02,
          children: [
            _MetricCard(title: 'Total Units', value: '$totalStock', subtitle: 'Across warehouses'),
            _MetricCard(title: 'Low Stock Alerts', value: '${_alerts.length}', subtitle: 'Need action'),
            _MetricCard(title: 'Open Orders', value: '${_orders.length}', subtitle: 'Supplier and retailer'),
            _MetricCard(title: 'Inventory Value', value: _money.format(inventoryValue), subtitle: 'Current stock'),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Quick Actions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _ActionCard(
              label: 'Login',
              icon: Icons.lock_outline,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LoginPage(),
                  ),
                );
              },
            ),
            _ActionCard(
              label: 'Register',
              icon: Icons.person_add_alt_1,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RegisterPage(),
                  ),
                );
              },
            ),
            _ActionCard(
              label: 'Update Stock',
              icon: Icons.sync_alt,
              onTap: _showStockUpdateForm,
            ),
            _ActionCard(
              label: 'Create Order',
              icon: Icons.add_shopping_cart,
              onTap: _showOrderForm,
            ),
            _ActionCard(
              label: 'Cashout',
              icon: Icons.account_balance_wallet_outlined,
              onTap: _showCashoutForm,
            ),
            _ActionCard(
              label: 'Add Partner',
              icon: Icons.groups_2_outlined,
              onTap: _showPartnerOnboardingForm,
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Recent Activity', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        ..._inventory.take(3).map(
          (item) => _ActivityTile(
            title: item.name,
            subtitle: '${item.location} | Updated ${item.lastUpdated}',
            status: item.isLowStock ? 'Low stock' : 'Healthy',
            statusColor: item.isLowStock ? Colors.red : const Color(0xFF0F766E),
          ),
        ),
        const SizedBox(height: 20),
        const Text('Low-Stock Alerts', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        ..._alerts.map(
          (alert) => Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: alert.severity == 'critical' ? const Color(0xFFFDE2E1) : const Color(0xFFFFF0E0),
                child: Icon(Icons.warning_amber_rounded, color: alert.severity == 'critical' ? Colors.red : const Color(0xFFF68B1E)),
              ),
              title: Text(alert.itemName),
              subtitle: Text('Stock ${alert.currentStock} | Reorder point ${alert.reorderPoint}'),
              trailing: Text(
                alert.severity.toUpperCase(),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: alert.severity == 'critical' ? Colors.red : const Color(0xFFF68B1E),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInventoryPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      children: [
        const Text('Inventory Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Track stock levels, update product availability, and respond to low-stock alerts in real time.'),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: const TextField(
            decoration: InputDecoration(
              hintText: 'Search inventory',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        const SizedBox(height: 16),
        ..._inventory.map(
          (item) => Card(
            margin: const EdgeInsets.only(bottom: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      item.imageUrl,
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('${item.sku} • ${item.category}'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Tag(label: 'Stock ${item.stockLevel}'),
                            _Tag(label: 'Reorder ${item.reorderPoint}'),
                            _Tag(label: item.location),
                            _Tag(label: _money.format(item.priceKsh)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: LinearProgressIndicator(
                            value: (item.stockLevel / (item.reorderPoint * 3)).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: const Color(0xFFE9ECEF),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              item.isLowStock ? Colors.red : const Color(0xFF0F766E),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.isLowStock ? 'Low stock alert active' : 'Available',
                          style: TextStyle(
                            color: item.isLowStock ? Colors.red : Colors.green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _showStockUpdateForm(prefill: item),
                                child: const Text('Update'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: item.isLowStock ? Colors.red : const Color(0xFF0F766E),
                                ),
                                onPressed: () => _showOrderForm(prefill: item),
                                child: Text(item.isLowStock ? 'Restock' : 'Reorder'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrdersPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      children: [
        const Text('Order Processing', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Create, approve, dispatch, and complete supplier-to-retailer orders from the phone app.'),
        const SizedBox(height: 16),
        ..._orders.map(
          (order) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: ListTile(
              onTap: () => _showCheckoutForm(order),
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFFF0E0),
                child: Text(order.items.toString(), style: const TextStyle(color: Color(0xFFF68B1E), fontWeight: FontWeight.w700)),
              ),
              title: Text('${order.id} • ${order.partnerName}'),
              subtitle: Text('${order.status} • ${order.requestedAt}'),
              trailing: Text(_money.format(order.totalKsh)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPartnersPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      children: [
        const Text('Supplier and Retailer Network', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Manage collaboration, contacts, regional assignments, and active replenishment relationships.'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showPartnerOnboardingForm,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Add Partner'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF264653)),
                onPressed: _showPartnerMessageForm,
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Message'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ..._partners.map(
          (partner) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: ListTile(
              onTap: _showPartnerMessageForm,
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFFF0E0),
                child: Icon(
                  partner.type == PartnerType.supplier ? Icons.factory_outlined : Icons.storefront,
                  color: const Color(0xFFF68B1E),
                ),
              ),
              title: Text(partner.name),
              subtitle: Text('${partner.region} • ${partner.contact}'),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${partner.activeOrders}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  const Text('orders'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlertsPage() {
    return ListView(
      key: const ValueKey('alerts'),
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Low-Stock Alerts', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Receive and act on stock risks before replenishment delays affect fulfillment.'),
        const SizedBox(height: 16),
        if (_alerts.isEmpty)
          const _InsightBanner(
            color: Color(0xFF0F766E),
            title: 'No active alerts',
            body: 'All tracked inventory is above reorder threshold.',
          ),
        ..._alerts.map(
          (alert) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: alert.severity == 'critical' ? const Color(0xFFFDE2E1) : const Color(0xFFFFF0E0),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: alert.severity == 'critical' ? Colors.red : const Color(0xFFF68B1E),
                ),
              ),
              title: Text(alert.itemName),
              subtitle: Text('Current stock ${alert.currentStock} | Reorder ${alert.reorderPoint}'),
              trailing: TextButton(
                onPressed: _showOrderForm,
                child: const Text('Restock'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showStockUpdateForm({InventoryItem? prefill}) {
    final quantityController = TextEditingController(
      text: prefill?.stockLevel.toString() ?? '',
    );
    final thresholdController = TextEditingController(
      text: prefill?.reorderPoint.toString() ?? '20',
    );
    String selectedItem = prefill?.id ?? _inventory.first.id;
    String status = 'Available';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Update Stock Availability', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedItem,
                      items: _inventory
                          .map((item) => DropdownMenuItem(value: item.id, child: Text(item.name)))
                          .toList(),
                      onChanged: (value) => setModalState(() => selectedItem = value ?? selectedItem),
                      decoration: const InputDecoration(labelText: 'Product'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'New stock level'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: thresholdController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Low-stock threshold'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      items: const [
                        DropdownMenuItem(value: 'Available', child: Text('Available')),
                        DropdownMenuItem(value: 'Low Stock', child: Text('Low Stock')),
                        DropdownMenuItem(value: 'Out of Stock', child: Text('Out of Stock')),
                      ],
                      onChanged: (value) => setModalState(() => status = value ?? status),
                      decoration: const InputDecoration(labelText: 'Availability'),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFF68B1E)),
                        onPressed: () async {
                          final stockLevel = int.tryParse(quantityController.text);
                          final reorderPoint = int.tryParse(thresholdController.text);

                          if (stockLevel == null || reorderPoint == null) {
                            _showSnackBar('Enter valid stock and threshold values.');
                            return;
                          }

                          Navigator.pop(context);
                          await _submitStockUpdate(
                            inventoryId: selectedItem,
                            stockLevel: stockLevel,
                            reorderPoint: reorderPoint,
                          );
                        },
                        child: const Text('Save Update'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showOrderForm({InventoryItem? prefill}) {
    final partnerController = TextEditingController(
      text: _partners.isEmpty ? '' : _partners.first.name,
    );
    final productController = TextEditingController(
      text: prefill?.name ?? '',
    );
    final quantityController = TextEditingController(
      text: prefill != null ? '${prefill.reorderPoint * 2}' : '',
    );
    final locationController = TextEditingController(
      text: prefill?.location ?? 'Warehouse A',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Create Supply Order', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: partnerController,
                  decoration: const InputDecoration(labelText: 'Supplier or retailer name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: productController,
                  decoration: const InputDecoration(labelText: 'Product'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: 'Fulfillment location'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                    onPressed: () async {
                      final quantity = int.tryParse(quantityController.text);
                      if (quantity == null || quantity < 1) {
                        _showSnackBar('Enter a valid quantity.');
                        return;
                      }

                      Navigator.pop(context);
                      await _submitOrder(
                        partnerName: partnerController.text.trim().isEmpty
                            ? 'Retail Partner'
                            : partnerController.text.trim(),
                        product: productController.text.trim().isEmpty
                            ? (prefill?.name ?? 'General Stock')
                            : productController.text.trim(),
                        quantity: quantity,
                        fulfillmentLocation: locationController.text.trim().isEmpty
                            ? 'Warehouse A'
                            : locationController.text.trim(),
                      );
                    },
                    child: const Text('Submit Order'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPartnerMessageForm() {
    final partnerController = TextEditingController(
      text: _partners.isEmpty ? '' : _partners.first.name,
    );
    final subjectController = TextEditingController(
      text: 'Replenishment coordination',
    );
    final messageController = TextEditingController(
      text: 'Please confirm available stock and dispatch timing for the pending order.',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Supplier / Retailer Interaction', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: partnerController,
                  decoration: const InputDecoration(labelText: 'Partner'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: subjectController,
                  decoration: const InputDecoration(labelText: 'Subject'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: messageController,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Message'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF264653)),
                    onPressed: () async {
                      if (partnerController.text.trim().isEmpty ||
                          subjectController.text.trim().isEmpty ||
                          messageController.text.trim().isEmpty) {
                        _showSnackBar('Complete the partner message form first.');
                        return;
                      }

                      Navigator.pop(context);
                      await _submitPartnerMessage(
                        partner: partnerController.text.trim(),
                        subject: subjectController.text.trim(),
                        message: messageController.text.trim(),
                      );
                    },
                    child: const Text('Send Message'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPartnerOnboardingForm() {
    final companyController = TextEditingController();
    final contactController = TextEditingController();
    final phoneController = TextEditingController();
    final regionController = TextEditingController(text: 'Nairobi');
    String partnerType = 'Retailer';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Partner Onboarding', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: companyController,
                      decoration: const InputDecoration(labelText: 'Business name'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: partnerType,
                      decoration: const InputDecoration(labelText: 'Partner type'),
                      items: const [
                        DropdownMenuItem(value: 'Retailer', child: Text('Retailer')),
                        DropdownMenuItem(value: 'Supplier', child: Text('Supplier')),
                      ],
                      onChanged: (value) => setModalState(() => partnerType = value ?? partnerType),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: contactController,
                      decoration: const InputDecoration(labelText: 'Contact person'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone number'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: regionController,
                      decoration: const InputDecoration(labelText: 'Region'),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF264653)),
                        onPressed: () async {
                          if (companyController.text.trim().isEmpty) {
                            _showSnackBar('Enter a business name.');
                            return;
                          }
                          Navigator.pop(context);
                          await _submitPartner(
                            name: companyController.text.trim(),
                            type: partnerType,
                            region: regionController.text.trim().isEmpty
                                ? 'Nairobi'
                                : regionController.text.trim(),
                            contact: phoneController.text.trim().isEmpty
                                ? '+254 700 000 000'
                                : phoneController.text.trim(),
                          );
                        },
                        child: const Text('Add Partner'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showCheckoutForm(SupplyOrder order) {
    final deliveryController = TextEditingController(text: 'Central Dispatch Hub');
    final contactController = TextEditingController(text: '+254 700 555 010');
    String paymentMethod = 'Bank Transfer';
    bool priorityDispatch = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Order Checkout & Approval', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text('${order.id} | ${order.partnerName}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text('Order value: ${_money.format(order.totalKsh)}'),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: deliveryController,
                      decoration: const InputDecoration(labelText: 'Delivery / dispatch location'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: contactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Receiving contact'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: paymentMethod,
                      decoration: const InputDecoration(labelText: 'Settlement method'),
                      items: const [
                        DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer')),
                        DropdownMenuItem(value: 'M-Pesa', child: Text('M-Pesa')),
                        DropdownMenuItem(value: 'Invoice Terms', child: Text('Invoice Terms')),
                      ],
                      onChanged: (value) => setModalState(() => paymentMethod = value ?? paymentMethod),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Priority dispatch'),
                      value: priorityDispatch,
                      onChanged: (value) => setModalState(() => priorityDispatch = value),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                        onPressed: () async {
                          if (deliveryController.text.trim().isEmpty ||
                              contactController.text.trim().isEmpty) {
                            _showSnackBar('Complete the checkout form first.');
                            return;
                          }

                          Navigator.pop(context);
                          await _submitCheckout(
                            orderId: order.id,
                            deliveryLocation: deliveryController.text.trim(),
                            receivingContact: contactController.text.trim(),
                            settlementMethod: paymentMethod,
                            priorityDispatch: priorityDispatch,
                          );
                        },
                        child: const Text('Approve Checkout'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showCashoutForm() {
    final amountController = TextEditingController(text: '15000');
    final phoneController = TextEditingController(text: '+254700123456');
    final accountNameController = TextEditingController(text: 'SupplySync Operations');
    final noteController = TextEditingController(text: 'Demo payout request');
    String payoutMethod = 'Dummy M-Pesa';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5F2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Available Balance', style: TextStyle(color: Colors.black54)),
                          const SizedBox(height: 6),
                          Text(_money.format(84250), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 6),
                          const Text('Demo-only payout flow. No real M-Pesa transaction will be made.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Cashout Request', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: payoutMethod,
                      decoration: const InputDecoration(labelText: 'Payout method'),
                      items: const [
                        DropdownMenuItem(value: 'Dummy M-Pesa', child: Text('Dummy M-Pesa')),
                        DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer')),
                      ],
                      onChanged: (value) => setModalState(() => payoutMethod = value ?? payoutMethod),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Amount (KSh)'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: accountNameController,
                      decoration: const InputDecoration(labelText: 'Account name'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: payoutMethod == 'Dummy M-Pesa' ? 'M-Pesa number' : 'Bank account / phone',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: noteController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Reference note'),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4E8),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text(
                        'Dummy M-Pesa simulation: submitting this form only shows a success message for the demo.',
                        style: TextStyle(color: Color(0xFF9A3412)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: () async {
                          final amount = double.tryParse(amountController.text);
                          if (amount == null || amount <= 0) {
                            _showSnackBar('Enter a valid cashout amount.');
                            return;
                          }

                          Navigator.pop(context);
                          await _submitCashout(
                            method: payoutMethod,
                            amountKsh: amount,
                            accountName: accountNameController.text.trim(),
                            destination: phoneController.text.trim(),
                            note: noteController.text.trim(),
                          );
                        },
                        child: const Text('Submit Cashout'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Recent Cashout History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    ...const [
                      _CashoutHistoryTile(
                        title: 'Dummy M-Pesa payout',
                        amount: 'KSh 12,000',
                        status: 'Completed',
                      ),
                      _CashoutHistoryTile(
                        title: 'Bank transfer request',
                        amount: 'KSh 25,500',
                        status: 'Pending',
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _submitStockUpdate({
    required String inventoryId,
    required int stockLevel,
    required int reorderPoint,
  }) async {
    try {
      final current = _inventory.firstWhere((item) => item.id == inventoryId);
      final response = await context.read<ApiClient>().patch(
        '/scm/inventory/$inventoryId',
        data: {
          'stockLevel': stockLevel,
          'reorderPoint': reorderPoint,
          'location': current.location,
        },
      );

      final updated = InventoryItem.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );

      if (!mounted) return;
      setState(() {
        final index = _inventory.indexWhere((item) => item.id == inventoryId);
        if (index != -1) {
          _inventory[index] = updated;
        }
      });
      _showSnackBar('Stock update saved successfully.');
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Stock update failed. Check backend connection and try again.');
    }
  }

  Future<void> _submitOrder({
    required String partnerName,
    required String product,
    required int quantity,
    required String fulfillmentLocation,
  }) async {
    try {
      final response = await context.read<ApiClient>().post(
        '/scm/orders',
        data: {
          'partnerName': partnerName,
          'product': product,
          'quantity': quantity,
          'fulfillmentLocation': fulfillmentLocation,
        },
      );

      final order = SupplyOrder.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );

      if (!mounted) return;
      setState(() {
        _orders.insert(0, order);
      });
      _showSnackBar('Order created and routed into processing.');
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Order creation failed. Check backend connection and try again.');
    }
  }

  Future<void> _submitPartnerMessage({
    required String partner,
    required String subject,
    required String message,
  }) async {
    try {
      await context.read<ApiClient>().post(
        '/scm/partners/message',
        data: {
          'partner': partner,
          'subject': subject,
          'message': message,
        },
      );

      if (!mounted) return;
      _showSnackBar('Partner message queued successfully.');
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Partner message failed. Check backend connection and try again.');
    }
  }

  Future<void> _submitPartner({
    required String name,
    required String type,
    required String region,
    required String contact,
  }) async {
    try {
      final response = await context.read<ApiClient>().post(
        '/scm/partners',
        data: {
          'name': name,
          'type': type,
          'region': region,
          'contact': contact,
        },
      );

      final partner = Partner.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );

      if (!mounted) return;
      setState(() {
        _partners.insert(0, partner);
      });
      _showSnackBar('Partner onboarding form submitted.');
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Partner creation failed. Check backend connection and try again.');
    }
  }

  Future<void> _submitCheckout({
    required String orderId,
    required String deliveryLocation,
    required String receivingContact,
    required String settlementMethod,
    required bool priorityDispatch,
  }) async {
    try {
      await context.read<ApiClient>().post(
        '/scm/orders/$orderId/checkout',
        data: {
          'deliveryLocation': deliveryLocation,
          'receivingContact': receivingContact,
          'settlementMethod': settlementMethod,
          'priorityDispatch': priorityDispatch,
        },
      );

      await _loadBackendData();
      if (!mounted) return;
      _showSnackBar('Checkout approved. Order ready for fulfillment.');
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Checkout failed. Check backend connection and try again.');
    }
  }

  Future<void> _submitCashout({
    required String method,
    required double amountKsh,
    required String accountName,
    required String destination,
    required String note,
  }) async {
    try {
      final response = await context.read<ApiClient>().post(
        '/scm/cashouts',
        data: {
          'method': method,
          'amountKsh': amountKsh,
          'accountName': accountName,
          'destination': destination,
          'note': note,
        },
      );

      final cashout = Map<String, dynamic>.from(response.data['data'] as Map);
      final simulation = cashout['mpesaSimulation'] as Map<String, dynamic>?;
      final message = simulation?['message'] as String? ??
          'Cashout request submitted via $method.';

      if (!mounted) return;
      _showSnackBar(message);
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Cashout failed. Check backend connection and try again.');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: Color(0xFFF68B1E),
              shape: BoxShape.circle,
            ),
          ),
          Text(title, style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600)),
          Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          Text(subtitle, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xFFF68B1E)),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.statusColor,
  });

  final String title;
  final String subtitle;
  final String status;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: statusColor.withValues(alpha: 0.12),
            child: Icon(Icons.inventory_2_outlined, color: statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: Colors.black54)),
              ],
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightBanner extends StatelessWidget {
  const _InsightBanner({
    required this.color,
    required this.title,
    required this.body,
  });

  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(color: Colors.white70, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0E0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFF68B1E),
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _CashoutHistoryTile extends StatelessWidget {
  const _CashoutHistoryTile({
    required this.title,
    required this.amount,
    required this.status,
  });

  final String title;
  final String amount;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFE8F5F2),
            child: Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF0F766E)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(amount, style: const TextStyle(color: Colors.black54)),
              ],
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: status == 'Completed' ? const Color(0xFF0F766E) : const Color(0xFFF68B1E),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
