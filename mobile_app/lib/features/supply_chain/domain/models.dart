enum PartnerType { supplier, retailer }

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.stockLevel,
    required this.reorderPoint,
    required this.priceKsh,
    required this.location,
    required this.imageUrl,
    required this.lastUpdated,
  });

  final String id;
  final String name;
  final String sku;
  final String category;
  final int stockLevel;
  final int reorderPoint;
  final double priceKsh;
  final String location;
  final String imageUrl;
  final String lastUpdated;

  bool get isLowStock => stockLevel <= reorderPoint;

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      sku: json['sku'] as String,
      category: json['category'] as String,
      stockLevel: (json['stockLevel'] as num).toInt(),
      reorderPoint: (json['reorderPoint'] as num).toInt(),
      priceKsh: (json['priceKsh'] as num).toDouble(),
      location: json['location'] as String,
      imageUrl: json['imageUrl'] as String,
      lastUpdated: json['lastUpdated'] as String,
    );
  }
}

class SupplyOrder {
  const SupplyOrder({
    required this.id,
    required this.orderNumber,
    required this.partnerName,
    required this.product,
    required this.status,
    required this.totalKsh,
    required this.requestedAt,
    required this.items,
    required this.fulfillmentLocation,
    required this.routeCode,
    required this.distributionStage,
    required this.assignedCourier,
    required this.estimatedDeliveryAt,
    required this.lastTrackedAt,
  });

  final String id;
  final String orderNumber;
  final String partnerName;
  final String product;
  final String status;
  final double totalKsh;
  final String requestedAt;
  final int items;
  final String fulfillmentLocation;
  final String? routeCode;
  final String distributionStage;
  final String? assignedCourier;
  final String? estimatedDeliveryAt;
  final String? lastTrackedAt;

  factory SupplyOrder.fromJson(Map<String, dynamic> json) {
    return SupplyOrder(
      id: json['id'] as String,
      orderNumber: (json['orderNumber'] as String?) ?? json['id'] as String,
      partnerName: json['partnerName'] as String,
      product: (json['product'] as String?) ?? 'Stock item',
      status: json['status'] as String,
      totalKsh: (json['totalKsh'] as num).toDouble(),
      requestedAt: json['requestedAt'] as String,
      items: (json['items'] as num).toInt(),
      fulfillmentLocation: (json['fulfillmentLocation'] as String?) ?? 'Warehouse',
      routeCode: json['routeCode'] as String?,
      distributionStage: (json['distributionStage'] as String?) ?? 'Order Received',
      assignedCourier: json['assignedCourier'] as String?,
      estimatedDeliveryAt: json['estimatedDeliveryAt'] as String?,
      lastTrackedAt: json['lastTrackedAt'] as String?,
    );
  }
}

class Partner {
  const Partner({
    required this.id,
    required this.name,
    required this.type,
    required this.region,
    required this.activeOrders,
    required this.contact,
  });

  final String id;
  final String name;
  final PartnerType type;
  final String region;
  final int activeOrders;
  final String contact;

  factory Partner.fromJson(Map<String, dynamic> json) {
    return Partner(
      id: json['id'] as String,
      name: json['name'] as String,
      type: (json['type'] as String) == 'Supplier' ? PartnerType.supplier : PartnerType.retailer,
      region: json['region'] as String,
      activeOrders: (json['activeOrders'] as num).toInt(),
      contact: json['contact'] as String,
    );
  }
}

class StockAlert {
  const StockAlert({
    required this.itemName,
    required this.currentStock,
    required this.reorderPoint,
    required this.severity,
  });

  final String itemName;
  final int currentStock;
  final int reorderPoint;
  final String severity;

  factory StockAlert.fromJson(Map<String, dynamic> json) {
    return StockAlert(
      itemName: json['itemName'] as String,
      currentStock: (json['currentStock'] as num).toInt(),
      reorderPoint: (json['reorderPoint'] as num).toInt(),
      severity: json['severity'] as String,
    );
  }
}

class CashoutOption {
  const CashoutOption({
    required this.value,
    required this.label,
    required this.channel,
    required this.destinationHint,
    required this.instructions,
    required this.simulated,
  });

  final String value;
  final String label;
  final String channel;
  final String destinationHint;
  final String instructions;
  final bool simulated;

  factory CashoutOption.fromJson(Map<String, dynamic> json) {
    return CashoutOption(
      value: json['value'] as String,
      label: json['label'] as String,
      channel: json['channel'] as String,
      destinationHint: json['destinationHint'] as String,
      instructions: json['instructions'] as String,
      simulated: json['simulated'] as bool? ?? true,
    );
  }
}

class CashoutRecord {
  const CashoutRecord({
    required this.id,
    required this.reference,
    required this.method,
    required this.amountKsh,
    required this.accountName,
    required this.destination,
    required this.note,
    required this.status,
    required this.createdAt,
    required this.simulated,
  });

  final String id;
  final String reference;
  final String method;
  final double amountKsh;
  final String accountName;
  final String destination;
  final String note;
  final String status;
  final String createdAt;
  final bool simulated;

  factory CashoutRecord.fromJson(Map<String, dynamic> json) {
    return CashoutRecord(
      id: json['id'] as String,
      reference: json['reference'] as String,
      method: json['method'] as String,
      amountKsh: (json['amountKsh'] as num).toDouble(),
      accountName: json['accountName'] as String,
      destination: json['destination'] as String,
      note: json['note'] as String,
      status: json['status'] as String,
      createdAt: json['createdAt'] as String,
      simulated: json['simulated'] as bool? ?? true,
    );
  }
}

class SupplyNotification {
  const SupplyNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.severity,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final String severity;
  final bool read;
  final String createdAt;

  factory SupplyNotification.fromJson(Map<String, dynamic> json) {
    return SupplyNotification(
      id: json['id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      type: json['type'] as String,
      severity: json['severity'] as String,
      read: json['read'] as bool? ?? false,
      createdAt: json['createdAt'] as String,
    );
  }
}
