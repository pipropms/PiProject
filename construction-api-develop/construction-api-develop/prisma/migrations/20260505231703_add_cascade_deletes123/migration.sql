-- DropForeignKey
ALTER TABLE "ProjectLot" DROP CONSTRAINT "ProjectLot_lotId_fkey";

-- DropForeignKey
ALTER TABLE "ProjectLot" DROP CONSTRAINT "ProjectLot_projectId_fkey";

-- AddForeignKey
ALTER TABLE "ProjectLot" ADD CONSTRAINT "ProjectLot_lotId_fkey" FOREIGN KEY ("lotId") REFERENCES "Lot"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ProjectLot" ADD CONSTRAINT "ProjectLot_projectId_fkey" FOREIGN KEY ("projectId") REFERENCES "Project"("id") ON DELETE CASCADE ON UPDATE CASCADE;
