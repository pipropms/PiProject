jest.mock(
  'src/winston-logger.config',
  () => ({
    WinstonLogger: jest.fn().mockImplementation(() => ({
      info: jest.fn(),
      warn: jest.fn(),
      error: jest.fn(),
    })),
  }),
  { virtual: true },
);

jest.mock(
  'src/notification/notification.service',
  () => ({
    NotificationService: class NotificationService {},
  }),
  { virtual: true },
);

jest.mock('../folder/folder.service', () => ({
  FolderService: class FolderService {},
}));

import { ProjectsService } from './projects.service';

describe('ProjectsService.findAll', () => {
  const makeService = () => {
    const prisma = {
      prismaClient: {
        user: {
          findUnique: jest.fn().mockResolvedValue({
            id: 42,
            organizationId: null,
            isAdmin: false,
            userCompanies: [],
          }),
        },
        project: {
          findMany: jest.fn().mockResolvedValue([
            {
              id: 7,
              name: 'Invited project',
              organizationId: 99,
              createdById: 42,
              userId: 42,
              userProjects: [
                {
                  id: 10,
                  userId: 42,
                  projectId: 7,
                  role: 'owner',
                  status: 'active',
                  user: { id: 42, firstname: 'Project', lastname: 'Owner' },
                },
              ],
              userProjectPermissions: [
                { projectId: 7, userId: 42, permissionSlug: 'lot_read' },
                { projectId: 7, userId: 42, permissionSlug: 'lot_update' },
              ],
            },
          ]),
        },
      },
    };

    const service = new ProjectsService(
      prisma as any,
      {} as any,
      {} as any,
      {} as any,
      {} as any,
    );
    service.logger = {
      info: jest.fn(),
      warn: jest.fn(),
      error: jest.fn(),
    } as any;

    return { prisma, service };
  };

  let consoleLogSpy: jest.SpyInstance;

  beforeEach(() => {
    consoleLogSpy = jest.spyOn(console, 'log').mockImplementation(() => undefined);
  });

  afterEach(() => {
    consoleLogSpy.mockRestore();
  });

  it('returns projects linked to the JWT user through UserProject regardless of organization/company', async () => {
    const { prisma, service } = makeService();

    const projects = await service.findAll(42);

    expect(projects).toHaveLength(1);

    const findManyArgs = prisma.prismaClient.project.findMany.mock.calls[0][0];
    const visibilityFilters = findManyArgs.where.AND[1].OR;

    expect(visibilityFilters).toContainEqual({
      userProjects: {
        some: {
          userId: 42,
          OR: [
            { status: null },
            { status: { not: 'rejected' } },
          ],
        },
      },
    });
    expect(visibilityFilters).toContainEqual({ createdById: 42 });
    expect(visibilityFilters).toContainEqual({ userId: 42 });
    expect(findManyArgs.take).toBe(30);
    expect(findManyArgs.skip).toBe(0);
    expect(findManyArgs.select.userProjects.include.user.include).toEqual({
      image: true,
      organization: true,
    });
    expect(findManyArgs.select.userProjectPermissions.select).toEqual({
      projectId: true,
      userId: true,
      permissionSlug: true,
    });
    expect(findManyArgs.select.projectLots.include).toEqual({ lot: true });
    expect(findManyArgs.select.lots).toBe(true);
    expect(projects[0].userProjects).toEqual([
      {
        id: 10,
        userId: 42,
        projectId: 7,
        role: 'owner',
        status: 'active',
        user: { id: 42, firstname: 'Project', lastname: 'Owner' },
      },
    ]);
    expect(projects[0].userProjectPermissions).toEqual([
      {
        projectId: 7,
        userId: 42,
        permissionSlugs: ['lot_read', 'lot_update'],
      },
    ]);
    expect(consoleLogSpy).toHaveBeenCalledWith(
      '[PROJECTS] findAll jwtUserId=42 organizationId=none returnedProjectCount=1',
    );
  });
});

describe('ProjectsService.create', () => {
  let consoleLogSpy: jest.SpyInstance;

  beforeEach(() => {
    consoleLogSpy = jest.spyOn(console, 'log').mockImplementation(() => undefined);
  });

  afterEach(() => {
    consoleLogSpy.mockRestore();
  });

  it('automatically inserts the project creator as an active owner UserProject', async () => {
    const prisma = {
      prismaClient: {
        project: {
          create: jest.fn().mockResolvedValue({ id: 7, name: 'New project' }),
        },
        activityProject: {
          createMany: jest.fn().mockResolvedValue({ count: 0 }),
        },
        userProjectPermission: {
          createMany: jest.fn(),
        },
        userProject: {
          createMany: jest.fn().mockResolvedValue({ count: 1 }),
        },
        planning: {
          updateMany: jest.fn(),
        },
        projectLot: {
          createMany: jest.fn(),
        },
      },
    };
    const folderService = {
      createFolder: jest.fn().mockResolvedValue({}),
    };
    const service = new ProjectsService(
      prisma as any,
      {} as any,
      {} as any,
      {} as any,
      folderService as any,
    );
    service.logger = {
      info: jest.fn(),
      warn: jest.fn(),
      error: jest.fn(),
    } as any;

    await service.create(
      {
        name: 'New project',
        userProjects: [],
        userProjectPermissions: [],
        activityProjects: [],
        listIdPlanning: [],
      } as any,
      42,
    );

    expect(prisma.prismaClient.project.create).toHaveBeenCalledWith({
      data: expect.objectContaining({
        createdById: 42,
        userId: 42,
        isActive: true,
      }),
    });
    expect(prisma.prismaClient.userProject.createMany).toHaveBeenCalledWith({
      data: [
        {
          projectId: 7,
          role: 'owner',
          userId: 42,
          status: 'active',
        },
      ],
    });
  });
});
