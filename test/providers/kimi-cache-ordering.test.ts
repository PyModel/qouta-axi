import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { expect, it, vi } from "vitest";
import {
  readCachedProvider,
  readReusableProviders,
  stampReadingInputs,
  writeCachedProviders,
} from "../../src/cache.js";
import { withInputTrace } from "../../src/lib/input-trace.js";
import { createKimiAdapter } from "../../src/providers/kimi.js";

const baseUrl = "https://api.kimi.com/coding/v1";
const options = { allowKeychainPrompt: false, refreshCredentials: false };

it.each([
  { source: "Pi", cliStatus: 503, retained: true, reusable: true },
  { source: "Pi", cliStatus: 200, retained: true, reusable: false },
  { source: "CLI", cliStatus: 200, retained: false, reusable: false },
])(
  "orders an intervening $source snapshot against each authenticated empty (CLI $cliStatus)",
  async ({ source, cliStatus, retained, reusable }) => {
    const home = mkdtempSync(join(tmpdir(), "quota-axi-kimi-order-"));
    vi.stubEnv("XDG_CACHE_HOME", home);
    let now = Date.parse("2026-09-22T00:00:00Z");
    const read = (pi: boolean, fetch: typeof globalThis.fetch) =>
      createKimiAdapter({
        broker: {
          resolve: async () =>
            pi
              ? {
                  status: "available",
                  kind: "api_key",
                  credential: "fixture-pi",
                }
              : { status: "missing" },
          inspect: async () => (pi ? "available" : "missing"),
        },
        cliCredentialSource: {
          select: async () => ({
            codeHome: home,
            environment: {
              status: "resolved",
              credentialFileName: "cli",
              baseUrl,
              confirmed: true,
            },
            contextId: "a".repeat(64),
          }),
          resolve: async () => ({
            status: "available",
            baseUrl,
            accessToken: "fixture-cli",
          }),
          inspect: async () => "available",
        },
        now: () => now,
        fetch,
      }).fetchQuota(options);

    const started = Promise.withResolvers<void>();
    const cliReply = Promise.withResolvers<Response>();
    const transport = vi
      .fn<typeof fetch>()
      .mockResolvedValueOnce(Response.json({}))
      .mockImplementationOnce(() => {
        started.resolve();
        return cliReply.promise;
      });
    const pending = read(true, transport);
    try {
      await Promise.race([
        started.promise,
        pending.then(() => {
          throw new Error("Expected a CLI request after the Pi empty");
        }),
      ]);
      now += 1000;
      const { value: measured, inputs } = await withInputTrace(() =>
        read(source === "Pi", async () =>
          Response.json({ usages: { limit_5h: { used_ratio: 0.42 } } }),
        ),
      );
      stampReadingInputs(measured, inputs);
      writeCachedProviders([measured]);
      expect(
        readReusableProviders("kimi", 90, now)?.[0]?.windows[0]?.percentUsed,
      ).toBe(42);

      now += 1000;
      cliReply.resolve(Response.json({}, { status: cliStatus }));
      const empty = await pending;
      expect(empty.state.status).toBe("fresh");
      expect(empty.windows).toEqual([]);
      expect(empty.state.refreshedAt).toBe(
        new Date(cliStatus === 200 ? now : now - 2000).toISOString(),
      );
      writeCachedProviders([{ ...empty }]);
      expect(readCachedProvider("kimi")?.windows[0]?.percentUsed).toBe(
        retained ? 42 : undefined,
      );
      expect(
        readReusableProviders("kimi", 90, now)?.[0]?.windows[0]?.percentUsed,
      ).toBe(reusable ? 42 : undefined);
    } finally {
      cliReply.resolve(new Response(null, { status: 503 }));
      await pending;
      vi.unstubAllEnvs();
      rmSync(home, { recursive: true, force: true });
    }
  },
);
