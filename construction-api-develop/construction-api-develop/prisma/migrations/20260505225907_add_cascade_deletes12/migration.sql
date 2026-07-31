-- DropForeignKey
ALTER TABLE "ActivityTaskControlStatus" DROP CONSTRAINT "ActivityTaskControlStatus_taskControlId_fkey";

-- AddForeignKey
ALTER TABLE "ActivityTaskControlStatus" ADD CONSTRAINT "ActivityTaskControlStatus_taskControlId_fkey" FOREIGN KEY ("taskControlId") REFERENCES "TaskControl"("id") ON DELETE CASCADE ON UPDATE CASCADE;
