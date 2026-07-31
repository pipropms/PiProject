-- CreateTable
CREATE TABLE "ProjectLot" (
    "id" SERIAL NOT NULL,
    "projectId" INTEGER NOT NULL,
    "lotId" INTEGER NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ProjectLot_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "ProjectLot_projectId_lotId_key" ON "ProjectLot"("projectId", "lotId");

-- AddForeignKey
ALTER TABLE "ProjectLot" ADD CONSTRAINT "ProjectLot_projectId_fkey" FOREIGN KEY ("projectId") REFERENCES "Project"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ProjectLot" ADD CONSTRAINT "ProjectLot_lotId_fkey" FOREIGN KEY ("lotId") REFERENCES "Lot"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
