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

import { UsersService } from './users.service';

describe('UsersService.findAll', () => {
  const makeService = () => {
    const prisma = {
      prismaClient: {
        user: {
          findUnique: jest.fn().mockResolvedValue({ organizationId: 12 }),
          findMany: jest.fn().mockResolvedValue([
            { id: 10, email: 'owner@example.com' },
            { id: 21, email: 'member@example.com' },
          ]),
        },
        userCompany: {
          findMany: jest
            .fn()
            .mockResolvedValue([{ companyId: 7, role: 'owner' }]),
        },
        project: {
          findUnique: jest.fn().mockResolvedValue({
            organizationId: 12,
            organization: {
              companyOrganizations: [{ companyId: 7 }],
            },
          }),
        },
        companyOrganization: {
          findMany: jest
            .fn()
            .mockResolvedValue([
              { organizationId: 12 },
              { organizationId: 13 },
            ]),
        },
      },
    };

    const service = new UsersService(prisma as any, {} as any);
    service.logger = {
      info: jest.fn(),
      warn: jest.fn(),
      error: jest.fn(),
    } as any;

    return { prisma, service };
  };

  let consoleLogSpy: jest.SpyInstance;

  beforeEach(() => {
    consoleLogSpy = jest
      .spyOn(console, 'log')
      .mockImplementation(() => undefined);
  });

  afterEach(() => {
    consoleLogSpy.mockRestore();
  });

  it('returns users from the requester company and linked legacy organizations', async () => {
    const { prisma, service } = makeService();

    const users = await service.findAll(
      10,
      { projectId: 5, companyId: 7, organizationId: 12 },
      { includeRequester: true },
    );

    expect(users).toHaveLength(2);
    expect(prisma.prismaClient.project.findUnique).toHaveBeenCalledWith({
      where: { id: 5 },
      select: {
        organizationId: true,
        organization: {
          select: {
            companyOrganizations: {
              select: {
                companyId: true,
              },
            },
          },
        },
      },
    });

    const findManyArgs = prisma.prismaClient.user.findMany.mock.calls[0][0];
    expect(findManyArgs.where.id).toBeUndefined();
    expect(findManyArgs.where.OR).toContainEqual({
      userCompanies: {
        some: {
          companyId: { in: [7] },
          status: { in: ['active', 'pending'] },
        },
      },
    });
    expect(findManyArgs.where.OR).toContainEqual({
      organizationId: { in: [12, 13] },
    });
  });

  it('excludes the requester by default for the generic users endpoint', async () => {
    const { prisma, service } = makeService();

    await service.findAll(10);

    const findManyArgs = prisma.prismaClient.user.findMany.mock.calls[0][0];
    expect(findManyArgs.where.id).toEqual({ not: 10 });
  });

  it('falls back to organizationId when no userCompany membership exists', async () => {
    const { prisma, service } = makeService();
    prisma.prismaClient.userCompany.findMany.mockResolvedValueOnce([]);
    prisma.prismaClient.project.findUnique.mockResolvedValueOnce(null);
    prisma.prismaClient.companyOrganization.findMany.mockResolvedValueOnce([]);

    await service.findAll(
      10,
      { organizationId: 12 },
      { includeRequester: true },
    );

    const findManyArgs = prisma.prismaClient.user.findMany.mock.calls[0][0];
    expect(findManyArgs.where).toEqual({
      OR: [{ organizationId: { in: [12] } }],
    });
  });
});
