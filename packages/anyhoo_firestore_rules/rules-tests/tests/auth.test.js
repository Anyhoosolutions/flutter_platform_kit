import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { afterAll, beforeAll, beforeEach, describe, it } from "vitest";
import { createEnv } from "../helpers.js";

let env;
beforeAll(async () => (env = await createEnv()));
afterAll(async () => env.cleanup());
beforeEach(async () => env.clearFirestore());

describe("fragment auth", () => {
  it("isOwner lets a user read and write their own document", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertSucceeds(db.doc("me/alice").set({ a: 1 }));
    await assertSucceeds(db.doc("me/alice").get());
  });

  it("isOwner rejects another signed-in user", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertFails(db.doc("me/alice").get());
    await assertFails(db.doc("me/alice").set({ a: 1 }));
  });

  it("isOwner rejects a signed-out user", async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(db.doc("me/alice").get());
  });
});
