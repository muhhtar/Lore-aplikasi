/**
 * Server statis sederhana untuk hasil `flutter build web`.
 *
 * Menyajikan file dari build/web di http://localhost:8080
 * dengan fallback SPA (semua path tanpa ekstensi → index.html).
 *
 * Pakai: node web_server.js
 */
const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = 8080;
const ROOT = path.join(__dirname, 'build', 'web');

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript',
  '.mjs': 'application/javascript',
  '.css': 'text/css',
  '.json': 'application/json',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.ttf': 'font/ttf',
  '.wasm': 'application/wasm',
  '.map': 'application/json',
};

const server = http.createServer((req, res) => {
  let urlPath = decodeURIComponent(req.url.split('?')[0]);
  if (urlPath === '/') urlPath = '/index.html';

  const filePath = path.join(ROOT, urlPath);

  // Cegah akses di luar folder build/web.
  if (!filePath.startsWith(ROOT)) {
    res.writeHead(403);
    return res.end('Forbidden');
  }

  fs.stat(filePath, (err, stat) => {
    let target = filePath;
    if (err || !stat.isFile()) {
      // SPA fallback: path tanpa ekstensi → index.html.
      if (!path.extname(urlPath)) {
        target = path.join(ROOT, 'index.html');
      } else {
        res.writeHead(404);
        return res.end('Not found');
      }
    }

    fs.readFile(target, (readErr, data) => {
      if (readErr) {
        res.writeHead(500);
        return res.end('Server error');
      }
      res.writeHead(200, {
        'Content-Type': MIME[path.extname(target).toLowerCase()] || 'application/octet-stream',
        'Cache-Control': 'no-cache',
      });
      res.end(data);
    });
  });
});

server.listen(PORT, () => {
  console.log(`✅ Lore web berjalan di http://localhost:${PORT}`);
  console.log(`   Folder: ${ROOT}`);
});
