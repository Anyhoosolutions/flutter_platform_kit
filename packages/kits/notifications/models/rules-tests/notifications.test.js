import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { Timestamp } from "firebase/firestore";
import { afterAll, beforeAll, beforeEach, describe, it } from "vitest";
import { createEnv, seed } from "../../../../anyhoo_firestore_rules/rules-tests/helpers.js";

let env;
beforeAll(async () => (env = await createEnv()));
afterAll(async () => env.cleanup());

const created = Timestamp.fromDate(new Date("2026-01-01T00:00:00Z"));
const device = (installId, extra = {}) => ({
  installId,
  token: "token-" + installId,
  platform: "android",
  appVersion: "1.0.0",
  locale: "sv-SE",
  createdAt: created,
  lastSeenAt: created,
  notificationsEnabled: true,
  ...extra,
});

beforeEach(async () => {
  await env.clearFirestore();
  await seed(env, {
    "users/alice/devices/i1": device("i1"),
    "users/bob/devices/i2": device("i2"),
    "users/alice/settings/notifications": { categories: { reminders: true } },
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();

describe("fragment notifications: devices", () => {
  it("a user can read their own registrations, not another user's", async () => {
    await assertSucceeds(as("alice").doc("users/alice/devices/i1").get());
    await assertFails(as("alice").doc("users/bob/devices/i2").get());
    await assertFails(env.unauthenticatedContext().firestore().doc("users/alice/devices/i1").get());
  });

  it("a user can register a device for themselves, not for someone else", async () => {
    await assertSucceeds(as("alice").doc("users/alice/devices/new").set(device("new")));
    await assertFails(as("alice").doc("users/bob/devices/new").set(device("new")));
  });

  it("the document id must match the install id", async () => {
    await assertFails(as("alice").doc("users/alice/devices/new").set(device("other")));
  });

  it("notificationsEnabled is optional but must be a bool", async () => {
    const { notificationsEnabled, ...withoutFlag } = device("new");
    await assertSucceeds(as("alice").doc("users/alice/devices/new").set(withoutFlag));
    await assertFails(as("alice").doc("users/alice/devices/new2").set(device("new2", { notificationsEnabled: "yes" })));
  });

  it("rejects missing fields, extra fields and bad values", async () => {
    const { token, ...withoutToken } = device("a");
    await assertFails(as("alice").doc("users/alice/devices/a").set(withoutToken));
    await assertFails(as("alice").doc("users/alice/devices/b").set(device("b", { isAdmin: true })));
    await assertFails(as("alice").doc("users/alice/devices/c").set(device("c", { platform: "windows" })));
    await assertFails(as("alice").doc("users/alice/devices/d").set(device("d", { token: "" })));
    await assertFails(as("alice").doc("users/alice/devices/e").set(device("e", { token: "x".repeat(5000) })));
    await assertFails(as("alice").doc("users/alice/devices/f").set(device("f", { lastSeenAt: "yesterday" })));
  });

  it("a token refresh and lastSeenAt can be updated, createdAt cannot", async () => {
    const ref = as("alice").doc("users/alice/devices/i1");
    const later = Timestamp.fromDate(new Date("2026-02-01T00:00:00Z"));
    await assertSucceeds(ref.set(device("i1", { token: "refreshed", lastSeenAt: later })));
    await assertFails(ref.set(device("i1", { createdAt: later })));
  });

  it("a user can delete their own registration, not another user's", async () => {
    await assertFails(as("alice").doc("users/bob/devices/i2").delete());
    await assertSucceeds(as("alice").doc("users/alice/devices/i1").delete());
  });
});

describe("fragment notifications: preferences", () => {
  const path = (uid) => `users/${uid}/settings/notifications`;

  it("a user can read and write their own preferences, not another user's", async () => {
    await assertSucceeds(as("alice").doc(path("alice")).get());
    await assertSucceeds(as("alice").doc(path("alice")).set({ categories: { reminders: false } }));
    await assertFails(as("alice").doc(path("bob")).get());
    await assertFails(as("alice").doc(path("bob")).set({ categories: {} }));
  });

  it("rejects fields other than categories and a non-map categories", async () => {
    await assertFails(as("alice").doc(path("alice")).set({ categories: {}, other: 1 }));
    await assertFails(as("alice").doc(path("alice")).set({ categories: "all" }));
  });

  it("does not open other documents under settings", async () => {
    await assertFails(as("alice").doc("users/alice/settings/theme").set({ mode: "dark" }));
  });
});
