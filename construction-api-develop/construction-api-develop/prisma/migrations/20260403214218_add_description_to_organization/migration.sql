/*
  Warnings:

  - A unique constraint covering the columns `[projectId,organizationId,jour,mois,annee]` on the table `JournalChantier` will be added. If there are existing duplicate values, this will fail.

*/
-- DropIndex
DROP INDEX "JournalChantier_projectId_jour_mois_annee_key";

-- AlterTable
ALTER TABLE "JournalChantier" ADD COLUMN     "approvisionnement" TEXT,
ADD COLUMN     "organismeType" TEXT,
ADD COLUMN     "organizationId" INTEGER,
ADD COLUMN     "reminderSentAt" TIMESTAMP(3),
ADD COLUMN     "ressources" TEXT,
ADD COLUMN     "status" TEXT NOT NULL DEFAULT 'DRAFT',
ADD COLUMN     "travaux" TEXT;

-- AlterTable
ALTER TABLE "Organization" ADD COLUMN     "description" TEXT;

-- CreateIndex
CREATE UNIQUE INDEX "JournalChantier_projectId_organizationId_jour_mois_annee_key" ON "JournalChantier"("projectId", "organizationId", "jour", "mois", "annee");

-- AddForeignKey
ALTER TABLE "JournalChantier" ADD CONSTRAINT "JournalChantier_organizationId_fkey" FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE SET NULL ON UPDATE CASCADE;
