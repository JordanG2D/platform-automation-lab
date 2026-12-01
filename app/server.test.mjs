import assert from 'node:assert/strict';
import { test } from 'node:test';
import { responseFor } from './server.mjs';

test('returns the synthetic policy fixture', () => {
  assert.deepEqual(responseFor('GET', '/v1/policy/demo', true), [
    200, { policy: 'synthetic-demo', state: 'DOCUMENTS_DELIVERED' },
  ]);
});
test('a deliberately unhealthy image is alive and stays unready', () => {
  assert.deepEqual(responseFor('GET', '/healthz', false), [200, { alive: true }]);
  assert.deepEqual(responseFor('GET', '/readyz', false), [503, { ready: false }]);
  assert.deepEqual(responseFor('GET', '/readyz', true), [200, { ready: true }]);
});
test('rejects writes and unrecognized paths', () => {
  assert.equal(responseFor('POST', '/v1/policy/demo', true)[0], 405);
  assert.equal(responseFor('GET', '/unknown', true)[0], 404);
});
