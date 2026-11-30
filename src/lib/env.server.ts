import "server-only";

import { z } from "zod";

/**
 * Server-only environment variables, validated with zod.
 * Importing this module from a Client Component fails the build
 * (enforced by the `server-only` package).
 */
const serverEnvSchema = z.object({
  AI_API_KEY: z.string().min(1),
});

export type ServerEnv = z.infer<typeof serverEnvSchema>;

let cached: ServerEnv | undefined;

/** Lazily parse so `next build` does not require secrets to be present. */
export function getServerEnv(): ServerEnv {
  cached ??= serverEnvSchema.parse({
    AI_API_KEY: process.env.AI_API_KEY,
  });
  return cached;
}
