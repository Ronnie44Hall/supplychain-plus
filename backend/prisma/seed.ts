import bcrypt from "bcryptjs";
import {
  PrismaClient,
  ProductStatus,
  ScmAccountRole,
  ScmCashoutMethod,
  ScmCashoutStatus,
  ScmOrderStatus,
  ScmPartnerType,
  UserRole,
  VendorVerificationStatus
} from "@prisma/client";

const prisma = new PrismaClient();

async function main() {
  const passwordHash = await bcrypt.hash("ChangeMe123!", 12);
  const scmPasswordHash = await bcrypt.hash("SupplySync@2026", 10);

  const admin = await prisma.user.upsert({
    where: { email: "admin@example.com" },
    update: {},
    create: {
      name: "Platform Admin",
      email: "admin@example.com",
      passwordHash,
      role: UserRole.ADMIN,
      verified: true
    }
  });

  const vendorUser = await prisma.user.upsert({
    where: { email: "vendor@example.com" },
    update: {},
    create: {
      name: "Prime Vendor",
      email: "vendor@example.com",
      passwordHash,
      role: UserRole.VENDOR,
      verified: true
    }
  });

  const vendor = await prisma.vendor.upsert({
    where: { userId: vendorUser.id },
    update: {},
    create: {
      userId: vendorUser.id,
      storeName: "Prime Electronics",
      businessLicense: "BUS-12345",
      verificationStatus: VendorVerificationStatus.APPROVED,
      rating: 4.8
    }
  });

  const phones = await prisma.category.upsert({
    where: { slug: "phones-tablets" },
    update: {},
    create: { name: "Phones & Tablets", slug: "phones-tablets" }
  });

  await prisma.product.upsert({
    where: { sku: "SKU-JM-001" },
    update: {},
    create: {
      vendorId: vendor.id,
      createdById: vendorUser.id,
      categoryId: phones.id,
      name: "Flagship Smartphone X",
      slug: "smartphone-x",
      description: "High-end device with AMOLED display, NFC, and 5G support.",
      price: 799.99,
      discountPrice: 699.99,
      stock: 120,
      sku: "SKU-JM-001",
      status: ProductStatus.ACTIVE,
      images: ["https://cdn.example.com/products/smartphone-x-1.jpg"]
    }
  });

  await prisma.adminAuditLog.create({
    data: {
      userId: admin.id,
      action: "SEED_PLATFORM",
      targetType: "SYSTEM",
      targetId: "initial-seed",
      metadata: { source: "prisma/seed.ts" }
    }
  });

  const scmAdmin = await prisma.scmAccount.upsert({
    where: { email: "operations@supplysync.co.ke" },
    update: {},
    create: {
      name: "Amina Wanjiku",
      email: "operations@supplysync.co.ke",
      phone: "+254700100200",
      organization: "SupplyChain-Plus",
      role: ScmAccountRole.OPERATIONS_ADMIN,
      active: true,
      passwordHash: scmPasswordHash
    }
  });

  await prisma.scmAccount.upsert({
    where: { email: "supplier@supplysync.co.ke" },
    update: {},
    create: {
      name: "Daniel Mwangi",
      email: "supplier@supplysync.co.ke",
      phone: "+254711333444",
      organization: "Fresh Harvest Suppliers",
      role: ScmAccountRole.SUPPLIER,
      active: true,
      passwordHash: scmPasswordHash
    }
  });

  await prisma.scmAccount.upsert({
    where: { email: "retailer@supplysync.co.ke" },
    update: {},
    create: {
      name: "Grace Njeri",
      email: "retailer@supplysync.co.ke",
      phone: "+254722555666",
      organization: "Nairobi Retail Hub",
      role: ScmAccountRole.RETAILER,
      active: true,
      passwordHash: scmPasswordHash
    }
  });

  const inventory = [
    {
      sku: "SKU-COOK-5L",
      name: "Cooking Oil 5L",
      category: "Groceries",
      stockLevel: 24,
      reorderPoint: 30,
      priceKsh: 1320,
      location: "Warehouse A",
      imageUrl: "https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?auto=format&fit=crop&w=900&q=80"
    },
    {
      sku: "SKU-RICE-2KG",
      name: "Rice 2KG Pack",
      category: "Staples",
      stockLevel: 118,
      reorderPoint: 45,
      priceKsh: 340,
      location: "Warehouse B",
      imageUrl: "https://images.unsplash.com/photo-1586201375761-83865001e31c?auto=format&fit=crop&w=900&q=80"
    },
    {
      sku: "SKU-SODA-CRT",
      name: "Soda Crate 300ml",
      category: "Beverages",
      stockLevel: 12,
      reorderPoint: 20,
      priceKsh: 980,
      location: "Store Front",
      imageUrl: "https://images.unsplash.com/photo-1622483767028-3f66f32aef97?auto=format&fit=crop&w=900&q=80"
    }
  ];

  for (const item of inventory) {
    await prisma.scmInventoryItem.upsert({
      where: { sku: item.sku },
      update: {
        ...item,
        updatedById: scmAdmin.id
      },
      create: {
        ...item,
        updatedById: scmAdmin.id
      }
    });
  }

  const retailerPartner = await prisma.scmPartner.upsert({
    where: { id: "scm-partner-retailer-hub" },
    update: {
      name: "Nairobi Retail Hub",
      type: ScmPartnerType.RETAILER,
      region: "Nairobi",
      activeOrders: 1,
      contact: "+254 700 111 222",
      createdById: scmAdmin.id
    },
    create: {
      id: "scm-partner-retailer-hub",
      name: "Nairobi Retail Hub",
      type: ScmPartnerType.RETAILER,
      region: "Nairobi",
      activeOrders: 1,
      contact: "+254 700 111 222",
      createdById: scmAdmin.id
    }
  });

  const supplierPartner = await prisma.scmPartner.upsert({
    where: { id: "scm-partner-fresh-harvest" },
    update: {
      name: "Fresh Harvest Supplies",
      type: ScmPartnerType.SUPPLIER,
      region: "Kiambu",
      activeOrders: 1,
      contact: "+254 711 333 444",
      createdById: scmAdmin.id
    },
    create: {
      id: "scm-partner-fresh-harvest",
      name: "Fresh Harvest Supplies",
      type: ScmPartnerType.SUPPLIER,
      region: "Kiambu",
      activeOrders: 1,
      contact: "+254 711 333 444",
      createdById: scmAdmin.id
    }
  });

  await prisma.scmOrder.upsert({
    where: { orderNumber: "PO-1048" },
    update: {
      partnerId: retailerPartner.id,
      product: "Cooking Oil 5L",
      quantity: 14,
      status: ScmOrderStatus.PROCESSING,
      totalKsh: 48500,
      fulfillmentLocation: "Warehouse A",
      createdById: scmAdmin.id
    },
    create: {
      orderNumber: "PO-1048",
      partnerId: retailerPartner.id,
      product: "Cooking Oil 5L",
      quantity: 14,
      status: ScmOrderStatus.PROCESSING,
      totalKsh: 48500,
      fulfillmentLocation: "Warehouse A",
      createdById: scmAdmin.id
    }
  });

  await prisma.scmOrder.upsert({
    where: { orderNumber: "PO-1049" },
    update: {
      partnerId: supplierPartner.id,
      product: "Rice 2KG Pack",
      quantity: 21,
      status: ScmOrderStatus.AWAITING_DISPATCH,
      totalKsh: 72900,
      fulfillmentLocation: "Warehouse B",
      priorityDispatch: true,
      createdById: scmAdmin.id
    },
    create: {
      orderNumber: "PO-1049",
      partnerId: supplierPartner.id,
      product: "Rice 2KG Pack",
      quantity: 21,
      status: ScmOrderStatus.AWAITING_DISPATCH,
      totalKsh: 72900,
      fulfillmentLocation: "Warehouse B",
      priorityDispatch: true,
      createdById: scmAdmin.id
    }
  });

  await prisma.scmCashout.upsert({
    where: { reference: "SIM-CO-001" },
    update: {
      method: ScmCashoutMethod.MPESA_PAYBILL,
      amountKsh: 12000,
      accountName: "SupplyChain-Plus Operations",
      destination: "Paybill 522522 | Acc 1048",
      note: "Demo payout request",
      status: ScmCashoutStatus.COMPLETED,
      simulated: true,
      createdById: scmAdmin.id
    },
    create: {
      reference: "SIM-CO-001",
      method: ScmCashoutMethod.MPESA_PAYBILL,
      amountKsh: 12000,
      accountName: "SupplyChain-Plus Operations",
      destination: "Paybill 522522 | Acc 1048",
      note: "Demo payout request",
      status: ScmCashoutStatus.COMPLETED,
      simulated: true,
      createdById: scmAdmin.id
    }
  });

  await prisma.scmActivityLog.createMany({
    data: [
      {
        actorId: scmAdmin.id,
        action: "SEED_STAFF",
        entityType: "ScmAccount",
        entityId: scmAdmin.id,
        description: "Seeded operations admin account created."
      },
      {
        actorId: scmAdmin.id,
        action: "SEED_INVENTORY",
        entityType: "ScmInventoryItem",
        entityId: "seed-inventory",
        description: "Seed inventory loaded for lecturer demo."
      }
    ],
    skipDuplicates: true
  });
}

main()
  .then(async () => {
    await prisma.$disconnect();
  })
  .catch(async (error) => {
    console.error(error);
    await prisma.$disconnect();
    process.exit(1);
  });
