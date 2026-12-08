import { createHash } from "node:crypto";
// A key, rather than its file or source name, identifies the account. The same
// key can answer through either store, while a rotated key cannot inherit quota.
export function zaiCacheContextId(credential: string): string {
  return createHash("sha256")
    .update(`zai-credential-v1\0${credential}`)
    .digest("hex");
}
