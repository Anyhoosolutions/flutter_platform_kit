import { defineConfig } from "vitest/config";

export default defineConfig({
  test: { include: ["rules-tests/tests/**/*.test.js"], fileParallelism: false, testTimeout: 15000 },
});
