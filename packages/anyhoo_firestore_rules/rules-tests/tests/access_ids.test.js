import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { afterAll, beforeAll, beforeEach, describe, it } from "vitest";
import { createEnv, seed } from "../helpers.js";

let env;
beforeAll(async () => (env = await createEnv()));
afterAll(async () => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await seed(env, { "docs/d1": { ownerId: "alice", accessIds: ["alice", "carol"], title: "t" } });
});

describe("fragment access_ids", () => {
  it("hasAccess lets a listed user get the document", async () => {
    await assertSucceeds(env.authenticatedContext("carol").firestore().doc("docs/d1").get());
  });

  it("hasAccess rejects a user whose id is not in accessIds", async () => {
    await assertFails(env.authenticatedContext("mallory").firestore().doc("docs/d1").get());
  });

  it("hasAccess rejects a signed-out user", async () => {
    await assertFails(env.unauthenticatedContext().firestore().doc("docs/d1").get());
  });

  it("accessIdsUnchanged allows an update that keeps accessIds", async () => {
    const db = env.authenticatedContext("carol").firestore();
    await assertSucceeds(db.doc("docs/d1").update({ title: "new" }));
  });

  it("accessIdsUnchanged rejects an update that adds an id", async () => {
    const db = env.authenticatedContext("carol").firestore();
    await assertFails(db.doc("docs/d1").update({ accessIds: ["alice", "carol", "mallory"] }));
  });

  it("accessIdsUnchanged rejects an update that removes accessIds", async () => {
    const db = env.authenticatedContext("carol").firestore();
    await assertFails(db.doc("docs/d1").update({ accessIds: ["carol"] }));
  });
});
