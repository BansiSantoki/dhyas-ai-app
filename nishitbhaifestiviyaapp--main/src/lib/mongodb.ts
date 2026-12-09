import dns from "node:dns";
import type { Mongoose } from "mongoose";
import { loadServerPackage } from "@/lib/server-require";

const mongooseModule = loadServerPackage<Mongoose>("mongoose");

function ensureWorkingDnsForSrv(mongoUri: string, force = false): void {
  if (!mongoUri.startsWith("mongodb+srv://")) return;
  const servers = dns.getServers();
  const onlyLoopback =
    servers.length === 0 ||
    servers.every((server) => server === "127.0.0.1" || server === "::1");
  if (force || onlyLoopback) {
    dns.setServers(["8.8.8.8", "1.1.1.1"]);
  }
}

interface MongooseCache {
  conn: Mongoose | null;
  promise: Promise<Mongoose> | null;
}

const globalForMongoose = globalThis as typeof globalThis & {
  __mongooseCache?: MongooseCache;
};

const cached: MongooseCache = globalForMongoose.__mongooseCache ?? {
  conn: null,
  promise: null,
};

globalForMongoose.__mongooseCache = cached;

/**
 * Returns a cached Mongoose connection using `process.env.MONGODB_URI`.
 * Reuses the connection across Next.js hot reloads and serverless invocations.
 */
export async function connectToDatabase(): Promise<Mongoose> {
  if (cached.conn && cached.conn.connection.readyState === 1) {
    return cached.conn;
  }
  if (cached.conn && cached.conn.connection.readyState !== 1) {
    cached.conn = null;
  }

  const mongoUri = process.env.MONGODB_URI;
  if (!mongoUri) {
    throw new Error(
      "Please define the MONGODB_URI environment variable inside .env.local"
    );
  }

  if (!cached.promise) {
    ensureWorkingDnsForSrv(mongoUri);
    const options = {
      bufferCommands: false,
      serverSelectionTimeoutMS: 10000,
    };
    cached.promise = mongooseModule
      .connect(mongoUri, options)
      .catch(async (error: unknown) => {
        const message = error instanceof Error ? error.message : String(error);
        if (
          mongoUri.startsWith("mongodb+srv://") &&
          /querySrv|ECONNREFUSED|ETIMEOUT|ENOTFOUND/i.test(message)
        ) {
          ensureWorkingDnsForSrv(mongoUri, true);
          return mongooseModule.connect(mongoUri, options);
        }
        throw error;
      })
      .catch((error: unknown) => {
        cached.promise = null;
        throw error;
      });
  }

  cached.conn = await cached.promise;
  return cached.conn;
}

export { mongooseModule as mongoose };
export default connectToDatabase;
