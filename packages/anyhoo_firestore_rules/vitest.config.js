import { fileURLToPath } from "node:url";
import { defineConfig } from "vitest/config";

const here = (p) => fileURLToPath(new URL(p, import.meta.url));
const harness = here("./package.json");
const kitTests = /\/kits\/[a-z_]+\/models\/rules-tests\//;

/**
 * A kit's fragment tests live in that kit, outside this package, so they cannot see its node_modules. Resolve their
 * bare imports (vitest, firebase, @firebase/rules-unit-testing) as if the import was written in this package, so every
 * test file gets the same module instances.
 */
const resolveFromHarness = {
  name: "resolve-kit-test-imports-from-harness",
  enforce: "pre",
  async resolveId(source, importer, options) {
    const bare = !source.startsWith(".") && !source.startsWith("/") && !source.startsWith("\0");
    if (!bare || !importer || !kitTests.test(importer)) return null;
    return this.resolve(source, harness, { ...options, skipSelf: true });
  },
};

export default defineConfig({
  plugins: [resolveFromHarness],
  test: {
    // The auth and access_ids tests live here. A kit's fragment tests live in that kit, under `rules-tests/`.
    include: ["rules-tests/tests/**/*.test.js", "../kits/*/models/rules-tests/**/*.test.js"],
    fileParallelism: false,
    testTimeout: 15000,
  },
  server: { fs: { allow: [here("../..")] } },
});
