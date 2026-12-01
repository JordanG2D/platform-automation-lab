import { createServer } from 'node:http';
import { pathToFileURL } from 'node:url';
import { readFileSync } from 'node:fs';

export function responseFor(method, path, ready) {
  if (method !== 'GET') return [405, { error: 'method not allowed' }];
  if (path === '/healthz') return [200, { alive: true }];
  if (path === '/readyz') return [ready ? 200 : 503, { ready }];
  if (path === '/v1/policy/demo') {
    return [200, { policy: 'synthetic-demo', state: 'DOCUMENTS_DELIVERED' }];
  }
  return [404, { error: 'not found' }];
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const ready = readFileSync(new URL('./ready.txt', import.meta.url), 'utf8').trim() === 'yes';
  const server = createServer((request, response) => {
    const [status, body] = responseFor(request.method, request.url, ready);
    response.writeHead(status, { 'content-type': 'application/json' });
    response.end(JSON.stringify(body));
  });
  server.listen(8080, '0.0.0.0');
  process.on('SIGTERM', () => server.close());
}
