ALTER TABLE "ScmOrder"
ADD COLUMN "routeCode" TEXT,
ADD COLUMN "distributionStage" TEXT NOT NULL DEFAULT 'Order Received',
ADD COLUMN "assignedCourier" TEXT,
ADD COLUMN "estimatedDeliveryAt" TIMESTAMP(3),
ADD COLUMN "lastTrackedAt" TIMESTAMP(3);

CREATE TABLE "ScmNotification" (
  "id" TEXT NOT NULL,
  "accountId" TEXT,
  "title" TEXT NOT NULL,
  "message" TEXT NOT NULL,
  "type" TEXT NOT NULL,
  "severity" TEXT NOT NULL,
  "read" BOOLEAN NOT NULL DEFAULT false,
  "metadata" JSONB,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "ScmNotification_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "ScmNotification_type_createdAt_idx" ON "ScmNotification"("type", "createdAt");
CREATE INDEX "ScmNotification_accountId_createdAt_idx" ON "ScmNotification"("accountId", "createdAt");

ALTER TABLE "ScmNotification"
ADD CONSTRAINT "ScmNotification_accountId_fkey"
FOREIGN KEY ("accountId") REFERENCES "ScmAccount"("id") ON DELETE SET NULL ON UPDATE CASCADE;
