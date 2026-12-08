import { createHash } from "node:crypto";

/**
 * Opaque SHA-256 of the winning source plus the current-account identity.
 * The hash input never enters the cache.
 */
export function commandCodeCacheContextId(
  source: string,
  accountIdentity: string,
): string {
  return createHash("sha256")
    .update(`commandcode\0${source}\0${accountIdentity}`)
    .digest("hex");
}
