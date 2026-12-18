import assert from 'node:assert/strict';

// Firebase CLI runs this against the isolated demo-renttrack emulators.
const project = 'demo-renttrack';
const auth = 'http://127.0.0.1:9099';
const store = `http://127.0.0.1:8080/v1/projects/${project}/databases/(default)/documents`;
const password = 'Sample-DEMO-password-42';

async function authCall(method, data) {
  const response = await fetch(
    `${auth}/identitytoolkit.googleapis.com/v1/accounts:${method}?key=demo-key`,
    {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(data)},
  );
  const body = await response.json();
  assert.equal(response.status, 200, JSON.stringify(body));
  return body;
}

async function newAccount(role, verified = true) {
  const email = `${role}-${crypto.randomUUID()}@example.test`;
  const account = await authCall('signUp', {email, password, returnSecureToken: true});
  if (!verified) return {...account, email};
  await authCall('sendOobCode', {requestType: 'VERIFY_EMAIL', idToken: account.idToken});
  const codes = await fetch(`${auth}/emulator/v1/projects/${project}/oobCodes`).then((r) => r.json());
  const code = codes.oobCodes.find((entry) => entry.email === email);
  assert.ok(code, 'The verification code was issued');
  await authCall('update', {oobCode: code.oobCode});
  return authCall('signInWithPassword', {email, password, returnSecureToken: true});
}

async function request(path, account, options = {}) {
  const headers = {'Content-Type': 'application/json'};
  if (account) headers.Authorization = `Bearer ${account.idToken}`;
  const separator = path.startsWith(':') ? '' : '/';
  const response = await fetch(`${store}${separator}${path}`, {...options, headers});
  return response;
}

const landlord = await newAccount('landlord');
const boarder = await newAccount('boarder');
const stranger = await newAccount('stranger');
const unverified = await newAccount('unverified', false);
const house = `renttrackHouses/${landlord.localId}`;
const ledger = `${house}/state/ledger`;
const shared = `${house}/boarders/${boarder.email}`;
const other = `${house}/boarders/${stranger.email}`;
const pending = `${house}/boarders/${unverified.email}`;
const patch = (payload, revision) => ({
  method: 'PATCH',
  body: JSON.stringify({fields: {
    payload: {stringValue: JSON.stringify(payload)},
    ...(revision == null ? {} : {revision: {integerValue: String(revision)}}),
  }}),
});
const status = async (path, as, options) => {
  return (await request(path, as, options)).status;
};

assert.equal(await status(ledger, landlord, patch({bills: ['private', 'shared']}, 1)), 200);
assert.equal(await status(ledger, landlord), 200);
assert.equal(await status(ledger, landlord, patch({bills: []}, 1)), 403);
assert.equal(await status(ledger, landlord, patch({bills: ['shared']}, 2)), 200);
assert.equal(await status(ledger, boarder), 403);
assert.equal(await status(ledger, stranger, patch({bills: []}, 3)), 403);
assert.equal(await status(ledger, null), 403);

assert.equal(await status(shared, landlord, patch({bills: ['shared']})), 200);
assert.equal(await status(other, landlord, patch({bills: ['unrelated']})), 200);
assert.equal(await status(pending, landlord, patch({bills: []})), 200);
assert.equal(await status(shared, stranger), 403);
assert.equal(await status(other, boarder), 403);
assert.equal(await status(pending, unverified), 403);
assert.equal(await status(shared, boarder, patch({bills: []})), 403);
assert.equal(await status(`${house}/boarders`, boarder), 403);
const own = await request(shared, boarder);
assert.equal(own.status, 200);
assert.deepEqual(JSON.parse((await own.json()).fields.payload.stringValue).bills, ['shared']);

const report = `${house}/roomIssues/r1`;
const reportName = `projects/${project}/databases/(default)/documents/${report}`;
const textFields = (values) => Object.fromEntries(Object.entries(values)
  .map(([key, value]) => [key, {stringValue: value}]));
const commit = (write) => ({method: 'POST', body: JSON.stringify({writes: [write]})});
const createdIssue = (uid, email) => commit({
  update: {name: reportName, fields: textFields({
    reporterUid: uid, email, boarder: 'Ana Santos', houseId: 'main',
    house: 'Main Boarding House', room: '101', subject: 'Faucet',
    description: 'The faucet is leaking.', status: 'submitted', reply: '',
  })},
  currentDocument: {exists: false},
  updateTransforms: ['createdAt', 'updatedAt'].map((fieldPath) => ({
    fieldPath, setToServerValue: 'REQUEST_TIME',
  })),
});
const updateIssue = commit({
  update: {name: reportName, fields: textFields({status: 'inProgress', reply: 'I’ll check it.'})},
  updateMask: {fieldPaths: ['status', 'reply']},
  updateTransforms: [{fieldPath: 'updatedAt', setToServerValue: 'REQUEST_TIME'}],
});
assert.equal(await status(':commit', unverified, createdIssue(unverified.localId, unverified.email)), 403);
assert.equal(await status(':commit', stranger, createdIssue(boarder.localId, boarder.email)), 403);
assert.equal(await status(':commit', boarder, createdIssue(boarder.localId, boarder.email)), 200);
assert.equal(await status(report, boarder), 200);
assert.equal(await status(report, stranger), 403);
assert.equal(await status(report, landlord), 200);
assert.equal(await status(':commit', boarder, updateIssue), 403);
assert.equal(await status(':commit', landlord, updateIssue), 200);
const search = await request(`${house}:runQuery`, boarder, {
  method: 'POST', body: JSON.stringify({structuredQuery: {
    from: [{collectionId: 'roomIssues'}],
    where: {fieldFilter: {field: {fieldPath: 'reporterUid'}, op: 'EQUAL',
      value: {stringValue: boarder.localId}}},
  }}),
});
assert.equal(search.status, 200);
assert.equal((await search.json()).find((row) => row.document)?.document.fields.status.stringValue, 'inProgress');
assert.equal(await status(shared, landlord, {method: 'DELETE'}), 200);
assert.equal(await status(shared, boarder), 404);
assert.equal(await status(report, boarder), 403);
console.log('Firebase ledger privacy, report submission and replies, account isolation and revocation verified.');
