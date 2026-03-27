CREATE TYPE "ScmAccountRole" AS ENUM (
  'OPERATIONS_ADMIN',
  'SUPPLIER',
  'RETAILER',
  'WAREHOUSE_OFFICER'
);

CREATE TABLE "ScmAccount" (
  "id" TEXT NOT NULL,
  "name" TEXT NOT NULL,
  "email" TEXT NOT NULL,
  "phone" TEXT,
  "organization" TEXT NOT NULL,
  "role" "ScmAccountRole" NOT NULL,
  "passwordHash" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "ScmAccount_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "ScmAccount_email_key" ON "ScmAccount"("email");
CREATE INDEX "ScmAccount_email_role_idx" ON "ScmAccount"("email", "role");
