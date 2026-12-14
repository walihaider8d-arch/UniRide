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
  // pooler sessions alive; the Supabase session pooler allows only 15 clients
  // in total (pool_size), which a default pool of 10 per instance exhausts.
  return isLocal
    ? { connectionString: url.toString(), ssl }
    : {
        connectionString: url.toString(),
        ssl,
        max: 1,
        idleTimeoutMillis: 2000,
        connectionTimeoutMillis: 15000,
      };
}
