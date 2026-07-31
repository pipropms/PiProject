/*
  Warnings:

  - You are about to drop the column `updatedAt` on the `Organization` table. All the data in the column will be lost.
  - You are about to drop the column `companyId` on the `Subscription` table. All the data in the column will be lost.
  - A unique constraint covering the columns `[name]` on the table `Organization` will be added. If there are existing duplicate values, this will fail.

*/
-- DropForeignKey
ALTER TABLE "Subscription" DROP CONSTRAINT "Subscription_companyId_fkey";

-- AlterTable
ALTER TABLE "Company" ALTER COLUMN "subscriptionStatus" SET DEFAULT 'pending';

-- AlterTable
ALTER TABLE "Organization" DROP COLUMN "updatedAt",
ADD COLUMN     "description" TEXT,
ADD COLUMN     "organismeType" TEXT,
ALTER COLUMN "name" DROP NOT NULL;

-- AlterTable
ALTER TABLE "Subscription" DROP COLUMN "companyId";

-- CreateIndex
CREATE UNIQUE INDEX "Organization_name_key" ON "Organization"("name");
