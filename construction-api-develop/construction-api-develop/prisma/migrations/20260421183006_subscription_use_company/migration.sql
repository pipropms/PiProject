/*
  Warnings:

  - You are about to drop the column `description` on the `Organization` table. All the data in the column will be lost.
  - You are about to drop the column `organismeType` on the `Organization` table. All the data in the column will be lost.
  - Made the column `name` on table `Organization` required. This step will fail if there are existing NULL values in that column.

*/
-- DropIndex
DROP INDEX "Organization_name_key";

-- AlterTable
ALTER TABLE "Company" ALTER COLUMN "subscriptionStatus" DROP DEFAULT;

-- AlterTable
ALTER TABLE "Organization" DROP COLUMN "description",
DROP COLUMN "organismeType",
ADD COLUMN     "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
ALTER COLUMN "name" SET NOT NULL;

-- AlterTable
ALTER TABLE "Subscription" ADD COLUMN     "organizationId" INTEGER;

-- AddForeignKey
ALTER TABLE "Subscription" ADD CONSTRAINT "Subscription_organizationId_fkey" FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE SET NULL ON UPDATE CASCADE;
