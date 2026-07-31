import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { PrismaClient } from '@prisma/client';

const DATABASE_PROTOCOLS = new Set(['postgres:', 'postgresql:']);

export function sanitizeDatabaseUrlForLog(databaseUrl?: string) {
  if (!databaseUrl) return 'missing';

  try {
    const url = new URL(databaseUrl);
    if (url.password) url.password = '***';
    return url.toString();
  } catch {
    return 'invalid-url';
  }
}

export function sanitizeLogValue(value: unknown) {
  let text: string;

  if (value instanceof Error) {
    text = value.stack || value.message;
  } else if (typeof value === 'string') {
    text = value;
  } else {
    try {
      text = JSON.stringify(value ?? '', null, 2) ?? String(value ?? '');
    } catch {
      text = String(value);
    }
  }

  return text
    .replace(
      /(postgres(?:ql)?:\/\/[^:\s/@]+:)[^@\s]+(@)/gi,
      '$1***$2',
    )
    .replace(
      /(["']?(?:password|DATABASE_URL|DIRECT_URL)["']?\s*[:=]\s*["']?)[^"',\s}]+/gi,
      '$1***',
    )
    .slice(0, 1000);
}

function validateDatabaseUrl(databaseUrl?: string) {
  if (!databaseUrl) {
    return { ok: false, reason: 'missing' };
  }

  try {
    const url = new URL(databaseUrl);
    if (!DATABASE_PROTOCOLS.has(url.protocol)) {
      return { ok: false, reason: `invalid protocol ${url.protocol}` };
    }

    if (!url.hostname) {
      return { ok: false, reason: 'missing host' };
    }

    return { ok: true, reason: 'loaded' };
  } catch {
    return { ok: false, reason: 'invalid URL format' };
  }
}

function withPoolerDefaults(databaseUrl?: string) {
  if (!databaseUrl) return databaseUrl;

  try {
    const url = new URL(databaseUrl);
    const isPoolerUrl =
      url.port === '6543' || url.searchParams.get('pgbouncer') === 'true';

    if (!isPoolerUrl) return databaseUrl;

    if (!url.searchParams.has('connection_limit')) {
      url.searchParams.set('connection_limit', '3');
    }

    if (!url.searchParams.has('pool_timeout')) {
      url.searchParams.set('pool_timeout', '10');
    }

    return url.toString();
  } catch {
    return databaseUrl;
  }
}

@Injectable()
export class PrismaService implements OnModuleInit, OnModuleDestroy {
  private _client: PrismaClient;
  private static instance: PrismaService;
  private readonly logger = new Logger(PrismaService.name);

  get prismaClient(): PrismaClient {
    return this._client;
  }

  constructor() {
    // Ensure singleton pattern
    if (PrismaService.instance) {
      this._client = PrismaService.instance.prismaClient;
      return;
    }

    const databaseUrl = process.env.DATABASE_URL?.trim();
    const databaseUrlStatus = validateDatabaseUrl(databaseUrl);

    if (databaseUrlStatus.ok) {
      this.logger.log(
        `DATABASE_URL loaded: ${sanitizeDatabaseUrlForLog(databaseUrl)}`,
      );
    } else {
      this.logger.error(`DATABASE_URL ${databaseUrlStatus.reason}`);
    }

    const datasourceUrl = withPoolerDefaults(databaseUrl);

    this._client = new PrismaClient({
      ...(datasourceUrl
        ? {
            datasources: {
              db: {
                url: datasourceUrl,
              },
            },
          }
        : {}),
      errorFormat: 'pretty',
      log: ['error', 'warn'],
    });
    PrismaService.instance = this;
  }

  async onModuleInit() {
    try {
      await this._client.$connect();
      this.logger.log('Database connection established');
    } catch (error) {
      this.logger.error(
        `Failed to connect to database: ${sanitizeLogValue(error)}`,
      );
      // Continue app startup even if DB fails initially
    }
  }

  async onModuleDestroy() {
    try {
      await this._client.$disconnect();
      this.logger.log('Database connection closed');
    } catch (error) {
      this.logger.error(
        `Failed to disconnect from database: ${sanitizeLogValue(error)}`,
      );
    }
  }
}
