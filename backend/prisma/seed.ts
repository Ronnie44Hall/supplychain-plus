import bcrypt from "bcryptjs";
import { PrismaClient, ProductStatus, UserRole, VendorVerificationStatus } from "@prisma/client";

const prisma = new PrismaClient();

async function main() {
  const passwordHash = await bcrypt.hash("ChangeMe123!", 12);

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
