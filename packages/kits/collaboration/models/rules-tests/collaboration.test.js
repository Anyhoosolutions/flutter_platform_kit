import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { afterAll, beforeAll, beforeEach, describe, it } from "vitest";
import { createEnv, seed } from "../../../../anyhoo_firestore_rules/rules-tests/helpers.js";

let env;
beforeAll(async () => (env = await createEnv()));
afterAll(async () => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await seed(env, {
    "docs/d1": { ownerId: "alice", accessIds: ["alice"] },
    "docs/d1/collaboration/info": { isCollaborative: true, roles: { bob: "editor" }, grantedBy: { e1: ["dave"] } },
    "inviteCodes/c1": { createdById: "alice" },
    "inviteAcceptances/c1-bob": { userId: "bob" },
    "inviteAcceptances/c1-carol": { userId: "carol", itemId: "d1" },
  });
});

const info = "docs/d1/collaboration/info";

describe("fragment collaboration: info document helpers", () => {
  it("only the owner can read the collaboration info", async () => {
    await assertSucceeds(env.authenticatedContext("alice").firestore().doc(info).get());
    await assertFails(env.authenticatedContext("bob").firestore().doc(info).get());
  });

  it("the owner can change settings but not roles", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertSucceeds(db.doc(info).update({ isCollaborative: false }));
    await assertFails(db.doc(info).update({ roles: { bob: "owner" } }));
  });

  it("the owner cannot change grantedBy", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(db.doc(info).update({ grantedBy: { e1: ["mallory"] } }));
  });
});

describe("fragment collaboration: inviteCodes", () => {
  it("signed-in users can read and create codes, signed-out users cannot", async () => {
    await assertSucceeds(env.authenticatedContext("bob").firestore().doc("inviteCodes/c1").get());
    await assertSucceeds(env.authenticatedContext("bob").firestore().doc("inviteCodes/c2").set({ createdById: "bob" }));
    await assertFails(env.unauthenticatedContext().firestore().doc("inviteCodes/c1").get());
  });

  it("only the creator can change or delete a code", async () => {
    await assertSucceeds(env.authenticatedContext("alice").firestore().doc("inviteCodes/c1").update({ x: 1 }));
    await assertFails(env.authenticatedContext("bob").firestore().doc("inviteCodes/c1").delete());
  });
});

describe("fragment collaboration: inviteAcceptances", () => {
  it("a user can create an acceptance only for themselves", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertSucceeds(db.doc("inviteAcceptances/c2-bob").set({ userId: "bob" }));
    await assertFails(db.doc("inviteAcceptances/c2-eve").set({ userId: "eve" }));
  });

  it("only the joiner can read an acceptance, and signed-out users cannot", async () => {
    await assertSucceeds(env.authenticatedContext("bob").firestore().doc("inviteAcceptances/c1-bob").get());
    await assertFails(env.authenticatedContext("alice").firestore().doc("inviteAcceptances/c1-bob").get());
    await assertFails(env.authenticatedContext("bob").firestore().doc("inviteAcceptances/c1-carol").get());
    await assertFails(env.unauthenticatedContext().firestore().doc("inviteAcceptances/c1-bob").get());
  });

  it("a signed-in user can read an acceptance that does not exist yet, to clear an earlier attempt", async () => {
    await assertSucceeds(env.authenticatedContext("bob").firestore().doc("inviteAcceptances/c9-bob").get());
    await assertFails(env.unauthenticatedContext().firestore().doc("inviteAcceptances/c9-bob").get());
  });

  it("the joiner can delete an acceptance without itemId, not one with it", async () => {
    await assertSucceeds(env.authenticatedContext("bob").firestore().doc("inviteAcceptances/c1-bob").delete());
    await assertFails(env.authenticatedContext("carol").firestore().doc("inviteAcceptances/c1-carol").delete());
  });
});
