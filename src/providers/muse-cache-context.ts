import { createHash } from "node:crypto";

/**
 * Opaque SHA-256 of the answering source plus a one-way digest of the
 * credential it answered with. The credential never enters the cache or the
 * attempt ledger, is never rendered, and is never logged: only this digest is,
 * and it cannot be reversed to the credential.
 *
 * Interval replay and stale fallback require this identity to match, so a
 * token the Muse CLI has since refreshed is a cache miss, never a
 * cross-attribution between accounts. Muse is excluded from `--max-age`
 * fresh reuse, which cannot see a Keychain login switch.
 */
export function museCacheContextId(source: string, credential: string): string {
  const credentialDigest = createHash("sha256")
    .update(`muse-credential-v1\0${credential}`)
    .digest("hex");
  return createHash("sha256")
    .update(`muse\0${source}\0${credentialDigest}`)
    .digest("hex");
}
