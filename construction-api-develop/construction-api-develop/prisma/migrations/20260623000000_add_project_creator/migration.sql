-- Persist project ownership independently from UserProject membership.
ALTER TABLE "Project"
ADD COLUMN "createdById" INTEGER,
ADD COLUMN "userId" INTEGER;

-- Preserve ownership for projects created before these columns existed.
UPDATE "Project" AS project
SET
  "createdById" = owner."userId",
  "userId" = owner."userId"
FROM (
  SELECT DISTINCT ON ("projectId") "projectId", "userId"
  FROM "UserProject"
  WHERE LOWER("role") IN ('owner', 'admin')
  ORDER BY "projectId", CASE WHEN LOWER("role") = 'owner' THEN 0 ELSE 1 END, "id"
) AS owner
WHERE project."id" = owner."projectId";

-- Normalize the former accepted state to the active state used by authorization.
UPDATE "UserProject"
SET "status" = 'active'
WHERE "status" = 'accepted';
