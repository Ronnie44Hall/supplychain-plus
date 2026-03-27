import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../auth/presentation/login_page.dart';
import '../../../core/network/api_client.dart';
import '../domain/models.dart';

class SupplyChainAppShell extends StatefulWidget {
  const SupplyChainAppShell({
    super.key,
    required this.role,
    required this.userName,
    required this.organization,
  });

  final String role;
  final String userName;
  final String organization;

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
  late List<CashoutRecord> _cashouts;
  late List<CashoutOption> _cashoutOptions;
  late List<SupplyNotification> _notifications;
  Timer? _liveRefreshTimer;
  bool _loading = true;
  bool _liveSyncing = false;
  String? _loadError;
  DateTime? _lastSyncAt;

  bool get _isAdmin => widget.role == 'Operations Admin';
  bool get _isSupplier => widget.role == 'Supplier';
  bool get _isRetailer => widget.role == 'Retailer';
  bool get _isWarehouseOfficer => widget.role == 'Warehouse Officer';

  bool get _canViewInventory => _isAdmin || _isSupplier || _isWarehouseOfficer;
  bool get _canViewPartners => _isAdmin || _isRetailer;
  bool get _canManageCashout => _isAdmin || _isSupplier;
  bool get _canRegisterUsers => _isAdmin;

  String get _roleHeadline => switch (widget.role) {
        'Operations Admin' => 'Operations command center',
        'Supplier' => 'Supplier fulfillment workspace',
        'Retailer' => 'Retailer replenishment workspace',
        'Warehouse Officer' => 'Warehouse control workspace',
        _ => 'Supply chain workspace',
      };

  String get _roleBody => switch (widget.role) {
        'Operations Admin' =>
          'Monitor the full supply chain, approve stock actions, coordinate partners, and review alerts across the network.',
        'Supplier' =>
          'Track supplied stock, manage outgoing replenishment orders, and coordinate dispatch commitments with retail partners.',
        'Retailer' =>
          'Create replenishment requests, follow order progress, and coordinate supplier relationships for store continuity.',
        'Warehouse Officer' =>
          'Update stock movement, confirm receiving and dispatch, and respond to low-stock alerts from the warehouse floor.',
        _ =>
          'Track inventory, orders, and operational alerts from one mobile workspace.',
      };

  List<Color> get _heroGradient => switch (widget.role) {
        'Operations Admin' => const [Color(0xFF0F172A), Color(0xFF1D4ED8), Color(0xFF38BDF8)],
        'Supplier' => const [Color(0xFF14532D), Color(0xFF0F766E), Color(0xFF6EE7B7)],
        'Retailer' => const [Color(0xFF7C2D12), Color(0xFFF97316), Color(0xFFFDE68A)],
        'Warehouse Officer' => const [Color(0xFF3F3F46), Color(0xFF52525B), Color(0xFFA1A1AA)],
        _ => const [Color(0xFFF68B1E), Color(0xFFF4A261), Color(0xFFFFD6A5)],
      };

  Color get _roleAccent => switch (widget.role) {
        'Operations Admin' => const Color(0xFF1D4ED8),
        'Supplier' => const Color(0xFF0F766E),
        'Retailer' => const Color(0xFFF97316),
        'Warehouse Officer' => const Color(0xFF52525B),
        _ => const Color(0xFFF68B1E),
      };

  List<_MetricItem> get _roleMetrics {
    final totalStock = _inventory.fold<int>(0, (sum, item) => sum + item.stockLevel);
    final inventoryValue = _inventory.fold<double>(
      0,
      (sum, item) => sum + (item.stockLevel * item.priceKsh),
    );

    if (_isAdmin) {
      return [
        _MetricItem(title: 'Active Staff Role', value: widget.role, subtitle: widget.userName),
        _MetricItem(title: 'Network Alerts', value: '${_notifications.where((n) => !n.read).length}', subtitle: 'Across operations'),
        _MetricItem(title: 'Open Orders', value: '${_orders.length}', subtitle: 'Awaiting decisions'),
        _MetricItem(title: 'Stock Value', value: _money.format(inventoryValue), subtitle: 'System-wide'),
      ];
    }

    if (_isSupplier) {
      return [
        _MetricItem(title: 'Supplier Stock', value: '$totalStock', subtitle: widget.organization),
        _MetricItem(title: 'Dispatch Queue', value: '${_orders.length}', subtitle: 'Orders to fulfill'),
        _MetricItem(
          title: 'Simulated Cashouts',
          value: '${_cashouts.length}',
          subtitle: 'Recorded payout requests',
        ),
        _MetricItem(title: 'Low Stock', value: '${_alerts.length}', subtitle: 'Items to replenish'),
      ];
    }

    if (_isRetailer) {
      return [
        _MetricItem(title: 'Requested Orders', value: '${_orders.length}', subtitle: widget.organization),
        _MetricItem(title: 'Critical Alerts', value: '${_alerts.where((a) => a.severity == 'critical').length}', subtitle: 'Store risk'),
        _MetricItem(title: 'Partner Links', value: '${_partners.length}', subtitle: 'Active suppliers'),
        _MetricItem(title: 'Restock Budget', value: _money.format(153000), subtitle: 'Planned cycle'),
      ];
    }

    return [
      _MetricItem(title: 'Warehouse Units', value: '$totalStock', subtitle: widget.organization),
      _MetricItem(title: 'Receiving Tasks', value: '${_orders.length}', subtitle: 'Pending handling'),
      _MetricItem(title: 'Alerted Bins', value: '${_alerts.length}', subtitle: 'Need floor action'),
      _MetricItem(title: 'Tracked Value', value: _money.format(inventoryValue), subtitle: 'Physical stock'),
    ];
  }

  _InsightBanner get _priorityBanner {
    if (_isAdmin) {
      return const _InsightBanner(
        color: Color(0xFF1D4ED8),
        title: 'Admin Priority',
        body: 'Review partner performance, approve replenishment actions, and keep low-stock incidents below service risk level.',
      );
    }
    if (_isSupplier) {
      return const _InsightBanner(
        color: Color(0xFF0F766E),
        title: 'Supplier Priority',
        body: 'Focus on dispatch readiness, partner confirmations, and outgoing stock commitments for retailer continuity.',
      );
    }
    if (_isRetailer) {
      return const _InsightBanner(
        color: Color(0xFFF97316),
        title: 'Retailer Priority',
        body: 'Raise replenishment orders early, follow supplier responses, and prevent shelf gaps from low-stock items.',
      );
    }
    return const _InsightBanner(
      color: Color(0xFF52525B),
      title: 'Warehouse Priority',
      body: 'Keep warehouse counts accurate, move urgent stock first, and clear receiving and dispatch bottlenecks.',
    );
  }

  List<_ActivityData> get _roleActivities {
    if (_isAdmin) {
      return [
        _ActivityData(title: 'Operations Review', subtitle: 'Multi-role coordination in progress', status: 'Admin', statusColor: _roleAccent),
        ..._inventory.take(2).map((item) => _ActivityData(
              title: item.name,
              subtitle: '${item.location} | Updated ${item.lastUpdated}',
              status: item.isLowStock ? 'Escalate' : 'Stable',
              statusColor: item.isLowStock ? Colors.red : _roleAccent,
            )),
      ];
    }
    if (_isSupplier) {
      return _orders.take(3).map((order) => _ActivityData(
            title: order.partnerName,
            subtitle: '${order.orderNumber} | Requested ${order.requestedAt}',
            status: order.status,
            statusColor: _roleAccent,
          )).toList();
    }
    if (_isRetailer) {
      return _partners.take(3).map((partner) => _ActivityData(
            title: partner.name,
            subtitle: '${partner.region} | Contact ${partner.contact}',
            status: partner.type.name,
            statusColor: _roleAccent,
          )).toList();
    }
    return _inventory.take(3).map((item) => _ActivityData(
          title: item.name,
          subtitle: '${item.location} | SKU ${item.sku}',
          status: item.stockLevel <= item.reorderPoint ? 'Check Bin' : 'Counted',
          statusColor: item.stockLevel <= item.reorderPoint ? Colors.red : _roleAccent,
        )).toList();
  }

  List<_RoleAction> get _quickActions {
    final actions = <_RoleAction>[
      if (_canRegisterUsers)
        _RoleAction(
          label: 'Register User',
          icon: Icons.person_add_alt_1,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RegisterPage(),
              ),
            );
          },
        ),
      if (_canViewInventory)
        _RoleAction(
          label: 'Update Stock',
          icon: Icons.sync_alt,
          onTap: _showStockUpdateForm,
        ),
      _RoleAction(
        label: 'Create Order',
        icon: Icons.add_shopping_cart,
        onTap: _showOrderForm,
      ),
      if (_canManageCashout)
        _RoleAction(
          label: 'Cashout',
          icon: Icons.account_balance_wallet_outlined,
          onTap: _showCashoutForm,
        ),
      if (_canViewPartners)
        _RoleAction(
          label: 'Add Partner',
          icon: Icons.groups_2_outlined,
          onTap: _showPartnerOnboardingForm,
        ),
      _RoleAction(
        label: 'Sign Out',
        icon: Icons.logout,
        onTap: _signOut,
      ),
    ];

    return actions;
  }

  List<NavigationDestination> get _destinations => [
        const NavigationDestination(
          icon: Icon(Icons.space_dashboard_outlined),
          selectedIcon: Icon(Icons.space_dashboard),
          label: 'Dashboard',
        ),
        if (_canViewInventory)
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Inventory',
          ),
        const NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long),
          label: 'Orders',
        ),
        if (_canViewPartners)
          const NavigationDestination(
            icon: Icon(Icons.handshake_outlined),
            selectedIcon: Icon(Icons.handshake),
            label: 'Partners',
          ),
        const NavigationDestination(
          icon: Icon(Icons.notifications_active_outlined),
          selectedIcon: Icon(Icons.notifications_active),
          label: 'Alerts',
        ),
      ];

  List<String> get _pageKeys => [
        'dashboard',
        if (_canViewInventory) 'inventory',
        'orders',
        if (_canViewPartners) 'partners',
        'alerts',
      ];

  List<Widget> get _pages => [
        _buildDashboard(),
        if (_canViewInventory) _buildInventoryPage(),
        _buildOrdersPage(),
        if (_canViewPartners) _buildPartnersPage(),
        _buildAlertsPage(),
      ];

  @override
  void initState() {
    super.initState();
    _inventory = <InventoryItem>[];
    _orders = <SupplyOrder>[];
    _partners = <Partner>[];
    _cashouts = <CashoutRecord>[];
    _cashoutOptions = <CashoutOption>[];
    _notifications = <SupplyNotification>[];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBackendData();
    });
    _liveRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _refreshLiveData();
    });
  }

  @override
  void dispose() {
    _liveRefreshTimer?.cancel();
    super.dispose();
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

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: Text(widget.role),
        actions: [
          if (_lastSyncAt != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  _liveSyncing ? 'Syncing...' : 'Live ${DateFormat.Hm().format(_lastSyncAt!)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          IconButton(
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
          ),
        ],
      ),
      body: SafeArea(child: _pages[_currentIndex]),
      bottomNavigationBar: NavigationBar(
        height: 74,
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: _destinations,
      ),
      floatingActionButton: _pageKeys[_currentIndex] == 'inventory' && _canViewInventory
          ? FloatingActionButton.extended(
              onPressed: _showStockUpdateForm,
              backgroundColor: const Color(0xFFF68B1E),
              label: const Text('Update Stock'),
              icon: const Icon(Icons.edit_note),
            )
          : _pageKeys[_currentIndex] == 'orders'
              ? FloatingActionButton.extended(
                  onPressed: _showOrderForm,
                  backgroundColor: const Color(0xFF0F766E),
                  label: const Text('New Order'),
                  icon: const Icon(Icons.add_shopping_cart),
                )
              : _pageKeys[_currentIndex] == 'partners' && _canViewPartners
                  ? FloatingActionButton.extended(
                      onPressed: _showPartnerMessageForm,
                      backgroundColor: const Color(0xFF264653),
                      label: const Text('Message'),
                      icon: const Icon(Icons.forum_outlined),
                    )
                  : null,
    );
  }

  Future<void> _loadBackendData({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    } else if (mounted) {
      setState(() {
        _liveSyncing = true;
      });
    }

    try {
      final api = context.read<ApiClient>();
      final inventoryResponse = await api.get('/scm/inventory');
      final ordersResponse = await api.get('/scm/orders');
      final partnersResponse = await api.get('/scm/partners');
      final cashoutsResponse = await api.get('/scm/cashouts');
      final cashoutOptionsResponse = await api.get('/scm/cashout-options');
      final notificationsResponse = await api.get('/scm/notifications');

      final inventory = (inventoryResponse.data['data'] as List<dynamic>)
          .map((item) => InventoryItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final orders = (ordersResponse.data['data'] as List<dynamic>)
          .map((item) => SupplyOrder.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final partners = (partnersResponse.data['data'] as List<dynamic>)
          .map((item) => Partner.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final cashouts = (cashoutsResponse.data['data'] as List<dynamic>)
          .map((item) => CashoutRecord.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final cashoutOptions = (cashoutOptionsResponse.data['data'] as List<dynamic>)
          .map((item) => CashoutOption.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final notifications = (notificationsResponse.data['data'] as List<dynamic>)
          .map((item) => SupplyNotification.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();

      if (!mounted) return;
      setState(() {
        _inventory = inventory;
        _orders = orders;
        _partners = partners;
        _cashouts = cashouts;
        _cashoutOptions = cashoutOptions;
        _notifications = notifications;
        _loading = false;
        _liveSyncing = false;
        _lastSyncAt = DateTime.now();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _liveSyncing = false;
        _loadError = 'Unable to connect to the SCM backend. Start the backend server and try again.';
      });
    }
  }

  Future<void> _refreshLiveData() async {
    if (!mounted) return;
    await _loadBackendData(showLoading: false);
  }

  Widget _buildDashboard() {
    return ListView(
      key: const ValueKey('dashboard'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _heroGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: _roleAccent.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.organization} | ${widget.role}',
                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                _roleHeadline,
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              Text(
                _roleBody,
                style: const TextStyle(color: Colors.white, height: 1.4),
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
          children: _roleMetrics
              .map(
                (metric) => _MetricCard(
                  title: metric.title,
                  value: metric.value,
                  subtitle: metric.subtitle,
                  accentColor: _roleAccent,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 20),
        const Text('Quick Actions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _quickActions
              .map(
                (action) => _ActionCard(
                  label: action.label,
                  icon: action.icon,
                  onTap: action.onTap,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 20),
        _priorityBanner,
        const SizedBox(height: 20),
        Text(
          _isRetailer ? 'Supplier Activity' : _isSupplier ? 'Dispatch Activity' : _isWarehouseOfficer ? 'Warehouse Activity' : 'Recent Activity',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        ..._roleActivities.map(
          (item) => _ActivityTile(
            title: item.title,
            subtitle: item.subtitle,
            status: item.status,
            statusColor: item.statusColor,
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
        const Text('Automated Order Routing', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Monitor routed orders, distribution stages, courier assignment, and delivery progress in near real time.'),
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
              title: Text('${order.orderNumber} • ${order.partnerName}'),
              subtitle: Text('${order.status} • ${order.requestedAt}'),
              trailing: Text(_money.format(order.totalKsh)),
              isThreeLine: true,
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
        const Text('Automated Alerts', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Receive automated reorder alerts and live order-status updates without manual refresh.'),
        const SizedBox(height: 16),
        if (_notifications.isNotEmpty) ...[
          const Text('Live Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ..._notifications.take(6).map(
            (notification) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: notification.severity == 'critical'
                      ? const Color(0xFFFDE2E1)
                      : notification.severity == 'success'
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFEAF2FF),
                  child: Icon(
                    notification.type == 'inventory' ? Icons.inventory_2_outlined : Icons.local_shipping_outlined,
                    color: notification.severity == 'critical'
                        ? Colors.red
                        : notification.severity == 'success'
                            ? const Color(0xFF0F766E)
                            : const Color(0xFF1D4ED8),
                  ),
                ),
                title: Text(notification.title),
                subtitle: Text('${notification.message}\n${notification.createdAt}'),
                isThreeLine: true,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('Reorder Risk', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
        ],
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
    final formKey = GlobalKey<FormState>();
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
                child: Form(
                  key: formKey,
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
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Enter a valid stock level';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: thresholdController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Low-stock threshold'),
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid threshold';
                        }
                        return null;
                      },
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
                          if (!formKey.currentState!.validate()) return;

                          Navigator.pop(context);
                          await _submitStockUpdate(
                            inventoryId: selectedItem,
                            stockLevel: int.parse(quantityController.text),
                            reorderPoint: int.parse(thresholdController.text),
                          );
                        },
                        child: const Text('Save Update'),
                      ),
                    ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showOrderForm({InventoryItem? prefill}) {
    final formKey = GlobalKey<FormState>();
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
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                const Text('Create Supply Order', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: partnerController,
                  decoration: const InputDecoration(labelText: 'Supplier or retailer name'),
                  validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a partner name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: productController,
                  decoration: const InputDecoration(labelText: 'Product'),
                  validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a product name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  validator: (value) {
                    final parsed = int.tryParse(value ?? '');
                    if (parsed == null || parsed < 1) {
                      return 'Enter a valid quantity';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: 'Fulfillment location'),
                  validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a fulfillment location' : null,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;

                      Navigator.pop(context);
                      await _submitOrder(
                        partnerName: partnerController.text.trim(),
                        product: productController.text.trim(),
                        quantity: int.parse(quantityController.text),
                        fulfillmentLocation: locationController.text.trim(),
                      );
                    },
                    child: const Text('Submit Order'),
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

  void _showPartnerMessageForm() {
    final formKey = GlobalKey<FormState>();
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
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                const Text('Supplier / Retailer Interaction', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: partnerController,
                  decoration: const InputDecoration(labelText: 'Partner'),
                  validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a partner name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: subjectController,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a subject' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: messageController,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Message'),
                  validator: (value) => (value == null || value.trim().length < 5) ? 'Enter a complete message' : null,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF264653)),
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;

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
          ),
        );
      },
    );
  }

  void _showPartnerOnboardingForm() {
    final formKey = GlobalKey<FormState>();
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
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                    const Text('Partner Onboarding', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: companyController,
                      decoration: const InputDecoration(labelText: 'Business name'),
                      validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a business name' : null,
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
                      validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a contact person' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone number'),
                      validator: (value) => (value == null || value.trim().length < 10) ? 'Enter a valid phone number' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: regionController,
                      decoration: const InputDecoration(labelText: 'Region'),
                      validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a region' : null,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF264653)),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          Navigator.pop(context);
                          await _submitPartner(
                            name: companyController.text.trim(),
                            type: partnerType,
                            region: regionController.text.trim(),
                            contact: phoneController.text.trim(),
                          );
                        },
                        child: const Text('Add Partner'),
                      ),
                    ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showCheckoutForm(SupplyOrder order) {
    final formKey = GlobalKey<FormState>();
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
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                    const Text('Order Checkout & Approval', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text('${order.orderNumber} | ${order.partnerName}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text('Order value: ${_money.format(order.totalKsh)}'),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: deliveryController,
                      decoration: const InputDecoration(labelText: 'Delivery / dispatch location'),
                      validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a delivery location' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: contactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Receiving contact'),
                      validator: (value) => (value == null || value.trim().length < 5) ? 'Enter a valid contact' : null,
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
                          if (!formKey.currentState!.validate()) return;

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
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showCashoutForm() {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(text: '15000');
    final destinationController = TextEditingController(text: '522522 / ACC1048');
    final accountNameController = TextEditingController(text: 'SupplyChain-Plus');
    final noteController = TextEditingController(text: 'Lecturer demo payout request');
    final options = _cashoutOptions.isNotEmpty
        ? _cashoutOptions
        : const [
            CashoutOption(
              value: 'MPESA_PAYBILL',
              label: 'M-Pesa Paybill',
              channel: 'M-Pesa',
              destinationHint: 'Paybill number + account number',
              instructions: 'Simulation only.',
              simulated: true,
            ),
          ];
    CashoutOption selectedOption = options.first;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SingleChildScrollView(
                child: Form(
                  key: formKey,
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
                          const Text('All payout channels below are simulated only. No real payment will be made.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Cashout Request', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedOption.value,
                      decoration: const InputDecoration(labelText: 'Payout method'),
                      items: options
                          .map(
                            (option) => DropdownMenuItem(
                              value: option.value,
                              child: Text(option.label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setModalState(() {
                        selectedOption = options.firstWhere(
                          (option) => option.value == value,
                          orElse: () => selectedOption,
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${selectedOption.label} | ${selectedOption.channel}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          Text(selectedOption.instructions),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Amount (KSh)'),
                      validator: (value) {
                        final parsed = double.tryParse(value ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid amount';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: accountNameController,
                      decoration: const InputDecoration(labelText: 'Account name'),
                      validator: (value) => (value == null || value.trim().length < 2) ? 'Enter an account name' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: destinationController,
                      decoration: InputDecoration(
                        labelText: selectedOption.destinationHint,
                      ),
                      validator: (value) => (value == null || value.trim().length < 5) ? 'Enter a valid destination' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: noteController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Reference note'),
                      validator: (value) => (value == null || value.trim().length < 2) ? 'Enter a reference note' : null,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4E8),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        '${selectedOption.label} simulation: submitting this form stores a demo payout record only.',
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
                          if (!formKey.currentState!.validate()) return;

                          Navigator.pop(context);
                          await _submitCashout(
                            method: selectedOption.label,
                            amountKsh: double.parse(amountController.text),
                            accountName: accountNameController.text.trim(),
                            destination: destinationController.text.trim(),
                            note: noteController.text.trim(),
                          );
                        },
                        child: const Text('Submit Cashout'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Recent Cashout History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    if (_cashouts.isEmpty)
                      const Text('No simulated cashouts yet.')
                    else
                      ..._cashouts.take(4).map(
                        (cashout) => _CashoutHistoryTile(
                          title: '${cashout.method} | ${cashout.reference}',
                          amount: _money.format(cashout.amountKsh),
                          status: cashout.status,
                        ),
                      ),
                    ],
                  ),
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
      final simulation = cashout['simulation'] as Map<String, dynamic>?;
      final message = simulation?['message'] as String? ??
          'Cashout request submitted via $method.';

      await _loadBackendData();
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

  Future<void> _signOut() async {
    await context.read<ApiClient>().clearSession();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const LoginPage(),
      ),
      (route) => false,
    );
  }
}

class _RoleAction {
  const _RoleAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

class _MetricItem {
  const _MetricItem({
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final String title;
  final String value;
  final String subtitle;
}

class _ActivityData {
  const _ActivityData({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.statusColor,
  });

  final String title;
  final String subtitle;
  final String status;
  final Color statusColor;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accentColor,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color accentColor;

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
            decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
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
