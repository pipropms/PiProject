/*
  Warnings:

  - A unique constraint covering the columns `[name,taskId]` on the table `TaskControl` will be added. If there are existing duplicate values, this will fail.

*/
-- DropIndex
DROP INDEX "TaskControl_name_key";

-- AlterTable
ALTER TABLE "TaskControl" ALTER COLUMN "referencePath" DROP NOT NULL;

-- CreateIndex
CREATE UNIQUE INDEX "TaskControl_name_taskId_key" ON "TaskControl"("name", "taskId");
