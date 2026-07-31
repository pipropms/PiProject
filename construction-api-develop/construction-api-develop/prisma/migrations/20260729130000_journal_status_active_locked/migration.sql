CREATE TYPE "JournalStatus" AS ENUM ('ACTIVE', 'LOCKED');

ALTER TABLE "JournalChantier"
ADD COLUMN "manualOverride" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN "overrideByUserId" INTEGER,
ADD COLUMN "overrideAt" TIMESTAMP(3),
ADD COLUMN "overrideReason" TEXT;

ALTER TABLE "JournalChantier"
ADD COLUMN "status_new" "JournalStatus" NOT NULL DEFAULT 'ACTIVE';

UPDATE "JournalChantier"
SET "status_new" = CASE
  WHEN UPPER(COALESCE("status", 'ACTIVE')) IN ('LOCKED', 'CLOSED', 'ARCHIVED', 'VALIDATED') THEN 'LOCKED'::"JournalStatus"
  ELSE 'ACTIVE'::"JournalStatus"
END;

ALTER TABLE "JournalChantier" DROP COLUMN "status";
ALTER TABLE "JournalChantier" RENAME COLUMN "status_new" TO "status";
ALTER TABLE "JournalChantier" ALTER COLUMN "status" SET DEFAULT 'ACTIVE';

CREATE INDEX "JournalChantier_projectId_jour_mois_annee_idx"
ON "JournalChantier"("projectId", "jour", "mois", "annee");
