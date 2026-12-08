import { createHash } from "node:crypto";

/**
 * Opaque SHA-256 of the answering source, the first-party host it was sent to,
 * and a one-way digest of the key. The key never enters the cache, is never
 * rendered, and is never logged.
 *
 * A new login gets a new token, which is a cache miss rather than serving the
 * previous account's windows. Two keys, or the same key aimed at a different
 * host, get separate identities too.
 */
export function devinCacheContextId(
  source: string,
  origin: string,
  credential: string,
): string {
  const keyDigest = createHash("sha256")
    .update(`devin-key-v1\0${credential}`)
    .digest("hex");
  return createHash("sha256")
    .update(`devin\0${source}\0${origin}\0${keyDigest}`)
    .digest("hex");
}
