// Minimal web server. No outside calls: it only serves files from this repo.
import http from 'node:http';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const PORT = Number(process.env.PORT) || 3000;

const routes = {
  '/': ['public/index.html', 'text/html; charset=utf-8'],
  '/app.js': ['public/app.js', 'text/javascript; charset=utf-8'],
  '/cart.js': ['src/cart.js', 'text/javascript; charset=utf-8']
};

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, `http://${req.headers.host}`);
  if (url.pathname === '/health') {
    res.writeHead(200, { 'content-type': 'application/json' });
    res.end(JSON.stringify({ status: 'ok', host: 'localhost', port: PORT }));
    return;
  }
  const route = routes[url.pathname];
  if (!route) {
    res.writeHead(404, { 'content-type': 'text/plain' });
    res.end('Not found');
    return;
  }
  const body = await readFile(path.join(root, route[0]));
  res.writeHead(200, { 'content-type': route[1] });
  res.end(body);
});

server.listen(PORT, () => {
  console.log(`Brewly local is running on http://localhost:${PORT}`);
});
