// Checks rules and functions against the local emulators only.
// firebase emulators:exec --project demo-vibzcheck "node test/emulator/verify.mjs"
import assert from "node:assert/strict";

const PROJECT = "demo-vibzcheck";
const BUCKET = `${PROJECT}.appspot.com`;
const AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1";
const ROOT = `projects/${PROJECT}/databases/(default)/documents`;
const DB = `http://127.0.0.1:8080/v1/${ROOT}`;
const FILES = `http://127.0.0.1:9199/v0/b/${BUCKET}/o`;

const results = [];
async function check(name, run) {
  try {
    await run();
    results.push([true, name]);
  } catch (error) {
    results.push([false, `${name}: ${error.message}`]);
  }
}

async function signUp(name) {
  const response = await fetch(`${AUTH}/accounts:signUp?key=demo`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      email: `${name}-${Date.now()}@example.com`,
      password: "demo-password",
      returnSecureToken: true,
    }),
  });
  const body = await response.json();
  return { uid: body.localId, token: body.idToken };
}

function value(v) {
  if (v === null) return { nullValue: null };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(value) } };
  if (typeof v === "boolean") return { booleanValue: v };
  if (typeof v === "number") return { integerValue: String(v) };
  return { stringValue: v };
}

const fields = (data) =>
  Object.fromEntries(Object.entries(data).map(([k, v]) => [k, value(v)]));

const bearer = (user) => ({
  Authorization: `Bearer ${user ? user.token : "owner"}`,
  "Content-Type": "application/json",
});

async function commit(user, write) {
  const response = await fetch(`${DB}:commit`, {
    method: "POST",
    headers: bearer(user),
    body: JSON.stringify({ writes: [write] }),
  });
  return response.status;
}

/** Writes a whole document, with server timestamps for [times]. */
const set = (user, path, data, times = []) =>
  commit(user, {
    update: { name: `${ROOT}/${path}`, fields: fields(data) },
    updateTransforms: times.map((fieldPath) => ({
      fieldPath,
      setToServerValue: "REQUEST_TIME",
    })),
  });

const patch = (user, path, data) =>
  commit(user, {
    update: { name: `${ROOT}/${path}`, fields: fields(data) },
    updateMask: { fieldPaths: Object.keys(data) },
    currentDocument: { exists: true },
  });

const remove = (user, path) => commit(user, { delete: `${ROOT}/${path}` });

async function read(user, path) {
  const response = await fetch(`${DB}/${path}`, { headers: bearer(user) });
  return { status: response.status, body: await response.json() };
}

async function waitFor(what, test) {
  for (let i = 0; i < 60; i++) {
    if (await test()) return;
    await new Promise((resolve) => setTimeout(resolve, 500));
  }
  throw new Error(`timed out waiting for ${what}`);
}

/** One second of a 440 Hz tone. */
function wav() {
  const rate = 8000;
  const buffer = Buffer.alloc(44 + rate * 2);
  buffer.write("RIFF", 0);
  buffer.writeUInt32LE(36 + rate * 2, 4);
  buffer.write("WAVEfmt ", 8);
  buffer.writeUInt32LE(16, 16);
  buffer.writeUInt16LE(1, 20);
  buffer.writeUInt16LE(1, 22);
  buffer.writeUInt32LE(rate, 24);
  buffer.writeUInt32LE(rate * 2, 28);
  buffer.writeUInt16LE(2, 32);
  buffer.writeUInt16LE(16, 34);
  buffer.write("data", 36);
  buffer.writeUInt32LE(rate * 2, 40);
  for (let i = 0; i < rate; i++) {
    const sample = Math.sin((2 * Math.PI * 440 * i) / rate) * 8000;
    buffer.writeInt16LE(Math.round(sample), 44 + i * 2);
  }
  return buffer;
}

async function upload(user, path, bytes, contentType) {
  const boundary = "vibz-boundary";
  const meta = {
    name: path,
    contentType,
    metadata: { uploadedBy: user.uid },
  };
  const body = Buffer.concat([
    Buffer.from(
      `--${boundary}\r\nContent-Type: application/json\r\n\r\n` +
        `${JSON.stringify(meta)}\r\n--${boundary}\r\n` +
        `Content-Type: ${contentType}\r\n\r\n`,
    ),
    bytes,
    Buffer.from(`\r\n--${boundary}--`),
  ]);
  const response = await fetch(`${FILES}?name=${encodeURIComponent(path)}`, {
    method: "POST",
    headers: {
      Authorization: `Firebase ${user.token}`,
      "X-Goog-Upload-Protocol": "multipart",
      "Content-Type": `multipart/related; boundary=${boundary}`,
    },
    body,
  });
  return response.status;
}

const download = (user, path) =>
  fetch(`${FILES}/${encodeURIComponent(path)}?alt=media`, {
    headers: { Authorization: `Firebase ${user.token}` },
  });

const [owner, member, outsider] = [
  await signUp("owner"),
  await signUp("member"),
  await signUp("outsider"),
];

const id = (letter) => letter.repeat(20);
const room = `rooms/${id("R")}`;
const trackId = id("T");
const track = `${room}/tracks/${trackId}`;
const audio = `${track}/audio`;
const bytes = wav();

const newTrack = (user, extra = {}) => ({
  title: "Demo tone",
  mediaPath: audio,
  addedBy: user.uid,
  tags: ["demo"],
  status: "queued",
  voteScore: 0,
  upvotes: 0,
  downvotes: 0,
  skipCount: 0,
  ...extra,
});

await check("owner creates a room", async () => {
  const data = {
    name: "Demo",
    ownerId: owner.uid,
    memberIds: [owner.uid],
    blockedIds: [],
    invitesEnabled: true,
    currentTrackId: null,
  };
  assert.equal(await set(owner, room, data, ["createdAt"]), 200);
});
await check("outsider cannot read the room", async () => {
  assert.equal((await read(outsider, room)).status, 403);
});
await check("member joins", async () => {
  const memberIds = [owner.uid, member.uid];
  assert.equal(await patch(member, room, { memberIds }), 200);
});
await check("user stores own token, not another's", async () => {
  const data = { platform: "android" };
  const path = `users/${owner.uid}/tokens/fake-token`;
  assert.equal(await set(owner, path, data, ["updatedAt"]), 200);
  assert.equal(await set(outsider, path, data, ["updatedAt"]), 403);
  assert.equal((await read(outsider, path)).status, 403);
});

await check("member uploads audio", async () => {
  assert.equal(await upload(member, audio, bytes, "audio/wav"), 200);
});
await check("outsider upload and wrong type are denied", async () => {
  const other = `${room}/tracks/${id("U")}/audio`;
  assert.equal(await upload(outsider, other, bytes, "audio/wav"), 403);
  assert.equal(await upload(member, other, bytes, "text/plain"), 403);
});
await check("existing audio cannot be overwritten", async () => {
  assert.equal(await upload(member, audio, bytes, "audio/wav"), 403);
});
await check("member downloads identical bytes, outsider cannot", async () => {
  const response = await download(owner, audio);
  assert.equal(response.status, 200);
  assert.ok(Buffer.from(await response.arrayBuffer()).equals(bytes));
  assert.equal((await download(outsider, audio)).status, 403);
});

await check("forged or outsider tracks are denied", async () => {
  const forged = newTrack(member, { voteScore: 5 });
  assert.equal(await set(member, track, forged, ["timestamp"]), 403);
  const theirs = newTrack(outsider);
  assert.equal(await set(outsider, track, theirs, ["timestamp"]), 403);
});
await check("member adds the track", async () => {
  assert.equal(
    await set(member, track, newTrack(member), ["timestamp"]),
    200,
  );
});
await check("onTrackAdded creates one alert and sends nothing", async () => {
  const path = `${room}/alerts/trackAdded_${trackId}`;
  await waitFor("alert", async () => {
    const { body } = await read(null, path);
    return body.fields?.delivery?.stringValue === "emulated";
  });
  const { body } = await read(null, path);
  assert.equal(body.fields.sentCount.integerValue, "0");
  assert.equal((await read(owner, path)).status, 403);
});

const vote = (user, v, as = user) =>
  set(
    user,
    `${room}/votes/${trackId}_${as.uid}`,
    { trackId, userId: as.uid, value: v },
    ["updatedAt"],
  );

async function totals(score, up, down) {
  await waitFor(`score ${score}`, async () => {
    const { body } = await read(null, track);
    const n = (key) => Number(body.fields[key].integerValue);
    return (
      n("voteScore") === score &&
      n("upvotes") === up &&
      n("downvotes") === down
    );
  });
}

await check("onVoteChanged counts two upvotes", async () => {
  assert.equal(await vote(owner, 1), 200);
  assert.equal(await vote(member, 1), 200);
  await totals(2, 2, 0);
});
await check("changed vote is recounted", async () => {
  assert.equal(await vote(member, -1), 200);
  await totals(0, 1, 1);
});
await check("removed vote is recounted", async () => {
  const path = `${room}/votes/${trackId}_${member.uid}`;
  assert.equal(await remove(member, path), 200);
  await totals(1, 1, 0);
});
await check("unauthorized votes and totals are denied", async () => {
  assert.equal(await vote(outsider, 1), 403);
  assert.equal(await vote(member, 1, owner), 403);
  assert.equal(await vote(member, 2), 403);
  assert.equal(await patch(member, track, { voteScore: 99 }), 403);
});

const message = (user, key, text, sender = user) =>
  set(
    user,
    `${room}/messages/${id(key)}`,
    { senderId: sender.uid, text },
    ["createdAt"],
  );

await check("chat accepts members and valid text only", async () => {
  assert.equal(await message(member, "a", "hello"), 200);
  assert.equal(await message(member, "b", "x".repeat(500)), 200);
  assert.equal(await message(member, "c", "x".repeat(501)), 403);
  assert.equal(await message(member, "d", "   "), 403);
  assert.equal(await message(member, "e", "hi", owner), 403);
  assert.equal(await message(outsider, "f", "hi"), 403);
});

await check("removed member loses access", async () => {
  const data = { memberIds: [owner.uid], blockedIds: [member.uid] };
  assert.equal(await patch(owner, room, data), 200);
  assert.equal((await read(member, room)).status, 403);
  assert.equal((await read(member, track)).status, 403);
  assert.equal(await vote(member, 1), 403);
  assert.equal(await message(member, "g", "hi"), 403);
  assert.equal((await download(member, audio)).status, 403);
});

for (const [ok, name] of results) console.log(`${ok ? "PASS" : "FAIL"} ${name}`);
const passed = results.filter(([ok]) => ok).length;
console.log(`${passed}/${results.length} passed`);
process.exit(passed === results.length ? 0 : 1);
