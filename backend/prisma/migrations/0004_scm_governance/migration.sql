ALTER TYPE "ScmCashoutStatus" RENAME TO "ScmCashoutStatus_old";

CREATE TYPE "ScmCashoutStatus" AS ENUM ('SUBMITTED', 'REVIEWED', 'COMPLETED', 'REJECTED');

ALTER TABLE "ScmCashout"
ALTER COLUMN "status" DROP DEFAULT,
ALTER COLUMN "status" TYPE "ScmCashoutStatus"
USING (
  CASE
    WHEN "status"::text = 'PENDING' THEN 'SUBMITTED'::"ScmCashoutStatus"
    ELSE "status"::text::"ScmCashoutStatus"
  END
);

ALTER TABLE "ScmCashout"
ALTER COLUMN "status" SET DEFAULT 'COMPLETED';

DROP TYPE "ScmCashoutStatus_old";

ALTER TABLE "ScmAccount"
ADD COLUMN "active" BOOLEAN NOT NULL DEFAULT true;

CREATE TABLE "ScmActivityLog" (
  "id" TEXT NOT NULL,
  "actorId" TEXT,
  "action" TEXT NOT NULL,
  "entityType" TEXT NOT NULL,
  "entityId" TEXT NOT NULL,
  "description" TEXT NOT NULL,
  "metadata" JSONB,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "ScmActivityLog_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "ScmActivityLog_entityType_createdAt_idx" ON "ScmActivityLog"("entityType", "createdAt");
CREATE INDEX "ScmActivityLog_actorId_createdAt_idx" ON "ScmActivityLog"("actorId", "createdAt");

ALTER TABLE "ScmActivityLog"
ADD CONSTRAINT "ScmActivityLog_actorId_fkey"
FOREIGN KEY ("actorId") REFERENCES "ScmAccount"("id") ON DELETE SET NULL ON UPDATE CASCADE;
