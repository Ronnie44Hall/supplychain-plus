CREATE TYPE "ScmPartnerType" AS ENUM ('SUPPLIER', 'RETAILER');
CREATE TYPE "ScmOrderStatus" AS ENUM ('PROCESSING', 'AWAITING_DISPATCH', 'DISPATCHED', 'DELIVERED');
CREATE TYPE "ScmCashoutMethod" AS ENUM (
  'MPESA_PAYBILL',
  'MPESA_TILL',
  'BANK_KCB',
  'BANK_EQUITY',
  'BANK_FAMILY'
);
CREATE TYPE "ScmCashoutStatus" AS ENUM ('PENDING', 'COMPLETED', 'REJECTED');

CREATE TABLE "ScmInventoryItem" (
  "id" TEXT NOT NULL,
  "name" TEXT NOT NULL,
  "sku" TEXT NOT NULL,
  "category" TEXT NOT NULL,
  "stockLevel" INTEGER NOT NULL,
  "reorderPoint" INTEGER NOT NULL,
  "priceKsh" DECIMAL(12,2) NOT NULL,
  "location" TEXT NOT NULL,
  "imageUrl" TEXT NOT NULL,
  "lastUpdated" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedById" TEXT,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "ScmInventoryItem_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "ScmPartner" (
  "id" TEXT NOT NULL,
  "name" TEXT NOT NULL,
  "type" "ScmPartnerType" NOT NULL,
  "region" TEXT NOT NULL,
  "activeOrders" INTEGER NOT NULL DEFAULT 0,
  "contact" TEXT NOT NULL,
  "createdById" TEXT,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "ScmPartner_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "ScmOrder" (
  "id" TEXT NOT NULL,
  "orderNumber" TEXT NOT NULL,
  "partnerId" TEXT NOT NULL,
  "product" TEXT NOT NULL,
  "quantity" INTEGER NOT NULL,
  "status" "ScmOrderStatus" NOT NULL DEFAULT 'PROCESSING',
  "totalKsh" DECIMAL(12,2) NOT NULL,
  "requestedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "fulfillmentLocation" TEXT NOT NULL,
  "deliveryLocation" TEXT,
  "receivingContact" TEXT,
  "settlementMethod" TEXT,
  "priorityDispatch" BOOLEAN NOT NULL DEFAULT false,
  "createdById" TEXT,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "ScmOrder_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "ScmCashout" (
  "id" TEXT NOT NULL,
  "reference" TEXT NOT NULL,
  "method" "ScmCashoutMethod" NOT NULL,
  "amountKsh" DECIMAL(12,2) NOT NULL,
  "accountName" TEXT NOT NULL,
  "destination" TEXT NOT NULL,
  "note" TEXT NOT NULL,
  "status" "ScmCashoutStatus" NOT NULL DEFAULT 'COMPLETED',
  "simulated" BOOLEAN NOT NULL DEFAULT true,
  "createdById" TEXT,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "ScmCashout_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "ScmInventoryItem_sku_key" ON "ScmInventoryItem"("sku");
CREATE INDEX "ScmInventoryItem_stockLevel_reorderPoint_idx" ON "ScmInventoryItem"("stockLevel", "reorderPoint");
CREATE INDEX "ScmPartner_type_region_idx" ON "ScmPartner"("type", "region");
CREATE UNIQUE INDEX "ScmOrder_orderNumber_key" ON "ScmOrder"("orderNumber");
CREATE INDEX "ScmOrder_status_requestedAt_idx" ON "ScmOrder"("status", "requestedAt");
CREATE UNIQUE INDEX "ScmCashout_reference_key" ON "ScmCashout"("reference");
CREATE INDEX "ScmCashout_method_createdAt_idx" ON "ScmCashout"("method", "createdAt");

ALTER TABLE "ScmInventoryItem"
ADD CONSTRAINT "ScmInventoryItem_updatedById_fkey"
FOREIGN KEY ("updatedById") REFERENCES "ScmAccount"("id") ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE "ScmPartner"
ADD CONSTRAINT "ScmPartner_createdById_fkey"
FOREIGN KEY ("createdById") REFERENCES "ScmAccount"("id") ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE "ScmOrder"
ADD CONSTRAINT "ScmOrder_partnerId_fkey"
FOREIGN KEY ("partnerId") REFERENCES "ScmPartner"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "ScmOrder"
ADD CONSTRAINT "ScmOrder_createdById_fkey"
FOREIGN KEY ("createdById") REFERENCES "ScmAccount"("id") ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE "ScmCashout"
ADD CONSTRAINT "ScmCashout_createdById_fkey"
FOREIGN KEY ("createdById") REFERENCES "ScmAccount"("id") ON DELETE SET NULL ON UPDATE CASCADE;
