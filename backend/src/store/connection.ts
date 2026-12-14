import type { PoolConfig } from 'pg';

const localHosts = new Set(['localhost', '127.0.0.1', '::1']);

export function pgPoolConfig(connectionString: string): PoolConfig {
  const url = new URL(connectionString);
  const sslmode = url.searchParams.get('sslmode');
  url.searchParams.delete('sslmode');

  // pg 8.19+ treats sslmode=require as verify-full, and the connection string
  // overrides the explicit ssl option. Strip it and manage TLS here instead.
  const isLocal = localHosts.has(url.hostname);
  const useSsl = sslmode ? sslmode !== 'disable' : !isLocal;
  const ssl = useSsl
    ? { rejectUnauthorized: sslmode === 'verify-full' || sslmode === 'verify-ca' }
    : undefined;

  // Serverless instances are frozen between requests, so each one keeps its
  // pooler sessions alive; the Supabase session pooler (port 5432) allows only
  // 15 clients in total (pool_size), which gets exhausted. Transaction mode
  // (port 6543) releases the backend client after every transaction instead.
  const serverless = Boolean(process.env.VERCEL);
  if (
    serverless &&
    url.hostname.endsWith('.pooler.supabase.com') &&
    (url.port === '' || url.port === '5432')
  ) {
    url.port = '6543';
  }

  return serverless
    ? {
        connectionString: url.toString(),
        ssl,
        max: 1,
        idleTimeoutMillis: 2000,
        connectionTimeoutMillis: 15000,
      }
    : { connectionString: url.toString(), ssl };
}
