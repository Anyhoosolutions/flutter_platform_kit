import { initializeTestEnvironment } from "@firebase/rules-unit-testing";
import { readFileSync } from "node:fs";

export async function createEnv() {
  return initializeTestEnvironment({
    projectId: "demo-fragments",
    firestore: {
      host: "127.0.0.1",
      port: 8089,
      rules: readFileSync("rules-tests/.generated/firestore.rules", "utf8"),
    },
  });
}

/** Writes documents with rules disabled. `docs` is { "path": data }. */
export async function seed(env, docs) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    for (const [path, data] of Object.entries(docs)) {
      await ctx.firestore().doc(path).set(data);
    }
  });
}
