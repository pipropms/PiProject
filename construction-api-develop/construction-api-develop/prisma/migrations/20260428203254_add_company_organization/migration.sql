-- CreateTable
CREATE TABLE "CompanyOrganization" (
    "id" SERIAL NOT NULL,
    "companyId" INTEGER NOT NULL,
    "organizationId" INTEGER NOT NULL,
    "addedByUserId" INTEGER NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "CompanyOrganization_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "CompanyOrganization_companyId_idx" ON "CompanyOrganization"("companyId");

-- CreateIndex
CREATE INDEX "CompanyOrganization_organizationId_idx" ON "CompanyOrganization"("organizationId");

-- CreateIndex
CREATE UNIQUE INDEX "CompanyOrganization_companyId_organizationId_key" ON "CompanyOrganization"("companyId", "organizationId");

-- AddForeignKey
ALTER TABLE "CompanyOrganization" ADD CONSTRAINT "CompanyOrganization_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "CompanyOrganization" ADD CONSTRAINT "CompanyOrganization_organizationId_fkey" FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "CompanyOrganization" ADD CONSTRAINT "CompanyOrganization_addedByUserId_fkey" FOREIGN KEY ("addedByUserId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
