-- DropForeignKey
ALTER TABLE "Task" DROP CONSTRAINT "Task_lotId_fkey";

-- DropForeignKey
ALTER TABLE "TaskControl" DROP CONSTRAINT "TaskControl_taskId_fkey";

-- AddForeignKey
ALTER TABLE "Task" ADD CONSTRAINT "Task_lotId_fkey" FOREIGN KEY ("lotId") REFERENCES "Lot"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "TaskControl" ADD CONSTRAINT "TaskControl_taskId_fkey" FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE ON UPDATE CASCADE;
