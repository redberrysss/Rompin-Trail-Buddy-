// Run with node --test tool/account_cleanup_test.cjs. No Firebase/network access.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');
const source = fs.readFileSync(path.join(__dirname, '../../functions/index.js'), 'utf8');

function fixture({failDelete = false, failQuery = false} = {}) {
  let policy, callback, deleted = 0, logged = 0;
  const reference = {path: 'participants/test'};
  const db = {
    collection: () => ({doc: () => reference}),
    recursiveDelete: async () => {},
    collectionGroup: () => ({where: () => ({get: async () => {
      if (failQuery) throw Error('index unavailable');
      return {docs: [{ref: reference}]};
    }})}),
    bulkWriter: () => ({
      delete: async () => { deleted++; if (failDelete) throw Error('write failed'); },
      close: async () => {},
    }),
  };
  const functions = {
    runWith: (options) => { policy = options; return functions; },
    auth: {user: () => ({onDelete: (fn) => {callback = fn; return fn;}})},
    logger: {info: () => logged++},
  };
  vm.runInNewContext(source, {
    exports: {},
    require: (name) => name === 'firebase-functions/v1' ? functions : {
      initializeApp() {}, firestore: () => db,
      storage: () => ({bucket: () => ({deleteFiles: async () => {}})}),
    },
    Promise, Map, Array, AggregateError,
  });
  return {run: () => callback({uid: 'test'}), policy,
    counts: () => ({deleted, logged})};
}

test('successful cleanup deduplicates references and enables retries', async () => {
  const f = fixture();
  assert.equal(f.policy.failurePolicy, true);
  await f.run();
  assert.deepEqual(f.counts(), {deleted: 1, logged: 1});
});
test('individual delete failure rejects even when bulk close succeeds', async () => {
  const f = fixture({failDelete: true});
  await assert.rejects(f.run(), /failed document deletions/);
  assert.equal(f.counts().logged, 0);
});
test('missing index rejects cleanup instead of reporting success', async () => {
  const f = fixture({failQuery: true});
  await assert.rejects(f.run(), /index unavailable/);
  assert.equal(f.counts().logged, 0);
});
