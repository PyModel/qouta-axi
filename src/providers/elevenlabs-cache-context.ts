import { createHash } from "node:crypto";

/**
 * Opaque SHA-256 of the answering source plus a one-way digest of the key it
 * answered with. The key never enters the cache, is never rendered, and is
 * never logged: only this digest is, and it cannot be reversed to the key.
 *
 * Rotating the key produces a different identity, so the previous account's
 * windows are never served for the new one. Two keys belonging to the same
 * account get separate slots too - a cache miss, never a cross-attribution.
 */
export function elevenLabsCacheContextId(
  source: string,
  credential: string,
): string {
  const keyDigest = createHash("sha256")
    .update(`elevenlabs-key-v1\0${credential}`)
    .digest("hex");
  return createHash("sha256")
    .update(`elevenlabs\0${source}\0${keyDigest}`)
    .digest("hex");
}
