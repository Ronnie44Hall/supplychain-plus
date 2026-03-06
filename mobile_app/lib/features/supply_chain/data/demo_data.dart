import '../domain/models.dart';

final List<InventoryItem> inventoryItems = [
  InventoryItem(
    id: 'inv-001',
    name: 'Cooking Oil 5L',
    sku: 'SKU-COOK-5L',
    category: 'Groceries',
    stockLevel: 24,
    reorderPoint: 30,
    priceKsh: 1320,
    location: 'Warehouse A',
    imageUrl: 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?auto=format&fit=crop&w=900&q=80',
    lastUpdated: 'Today, 08:14',
  ),
  InventoryItem(
    id: 'inv-002',
    name: 'Rice 2KG Pack',
    sku: 'SKU-RICE-2KG',
    category: 'Staples',
    stockLevel: 118,
    reorderPoint: 45,
    priceKsh: 340,
    location: 'Warehouse B',
    imageUrl: 'https://images.unsplash.com/photo-1586201375761-83865001e31c?auto=format&fit=crop&w=900&q=80',
    lastUpdated: 'Today, 09:05',
  ),
  InventoryItem(
    id: 'inv-003',
    name: 'Soda Crate 300ml',
    sku: 'SKU-SODA-CRT',
    category: 'Beverages',
    stockLevel: 12,
    reorderPoint: 20,
    priceKsh: 980,
    location: 'Store Front',
    imageUrl: 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?auto=format&fit=crop&w=900&q=80',
    lastUpdated: 'Today, 10:42',
  ),
  InventoryItem(
    id: 'inv-004',
    name: 'Bath Soap Carton',
    sku: 'SKU-SOAP-CTN',
    category: 'Personal Care',
    stockLevel: 66,
    reorderPoint: 25,
    priceKsh: 2210,
    location: 'Warehouse A',
    imageUrl: 'https://images.unsplash.com/photo-1600857544200-b2f666a9a2ec?auto=format&fit=crop&w=900&q=80',
    lastUpdated: 'Today, 07:40',
  ),
  InventoryItem(
    id: 'inv-005',
    name: 'Baby Diapers Jumbo',
    sku: 'SKU-DIAPER-J',
    category: 'Baby',
    stockLevel: 9,
    reorderPoint: 18,
    priceKsh: 1499,
    location: 'Warehouse C',
    imageUrl: 'https://images.unsplash.com/photo-1515488042361-ee00e0ddd4e4?auto=format&fit=crop&w=900&q=80',
    lastUpdated: 'Today, 11:20',
  ),
];

final List<SupplyOrder> supplyOrders = [
  SupplyOrder(
    id: 'PO-1048',
    partnerName: 'Nairobi Retail Hub',
    status: 'Processing',
    totalKsh: 48500,
    requestedAt: 'Mar 6, 2026',
    items: 14,
  ),
  SupplyOrder(
    id: 'PO-1049',
    partnerName: 'Metro Wholesalers',
    status: 'Awaiting Dispatch',
    totalKsh: 72900,
    requestedAt: 'Mar 6, 2026',
    items: 21,
  ),
  SupplyOrder(
    id: 'PO-1050',
    partnerName: 'Westlands Mini Mart',
    status: 'Delivered',
    totalKsh: 12600,
    requestedAt: 'Mar 5, 2026',
    items: 6,
  ),
];

final List<Partner> partners = [
  Partner(
    id: 'pt-001',
    name: 'Nairobi Retail Hub',
    type: PartnerType.retailer,
    region: 'Nairobi',
    activeOrders: 4,
    contact: '+254 700 111 222',
  ),
  Partner(
    id: 'pt-002',
    name: 'Fresh Farm Supplies',
    type: PartnerType.supplier,
    region: 'Kiambu',
    activeOrders: 2,
    contact: '+254 711 333 444',
  ),
  Partner(
    id: 'pt-003',
    name: 'Metro Wholesalers',
    type: PartnerType.retailer,
    region: 'Mombasa',
    activeOrders: 3,
    contact: '+254 722 888 100',
  ),
];

final List<StockAlert> stockAlerts = inventoryItems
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

