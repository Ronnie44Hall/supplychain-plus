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
    required this.partnerName,
    required this.status,
    required this.totalKsh,
    required this.requestedAt,
    required this.items,
  });

  final String id;
  final String partnerName;
  final String status;
  final double totalKsh;
  final String requestedAt;
  final int items;

  factory SupplyOrder.fromJson(Map<String, dynamic> json) {
    return SupplyOrder(
      id: json['id'] as String,
      partnerName: json['partnerName'] as String,
      status: json['status'] as String,
      totalKsh: (json['totalKsh'] as num).toDouble(),
      requestedAt: json['requestedAt'] as String,
      items: (json['items'] as num).toInt(),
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
