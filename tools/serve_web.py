"""Локальный HTTP-сервер для web-сборки.

Godot-игра не запускается с file:// — браузер блокирует выборку .pck напрямую.
Python http.server по умолчанию отдаёт .wasm как octet-stream, из-за чего
WebAssembly не стартует, поэтому MIME-типы задаются явно.

Запуск: python tools/serve_web.py [порт] [папка]
"""
import functools
import os
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
ROOT = sys.argv[2] if len(sys.argv) > 2 else os.path.join('build', 'web')


class Handler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        '.wasm': 'application/wasm',
        '.pck': 'application/octet-stream',
        '.js': 'text/javascript',
        '.html': 'text/html; charset=utf-8',
        '.png': 'image/png',
        '.json': 'application/json',
    }

    def end_headers(self):
        # Свежая сборка не должна залипать в кэше браузера.
        self.send_header('Cache-Control', 'no-store, must-revalidate')
        super().end_headers()

    def log_message(self, fmt, *args):
        sys.stdout.write('%s - %s\n' % (self.address_string(), fmt % args))
        sys.stdout.flush()


if not os.path.isdir(ROOT):
    raise SystemExit('нет папки сборки: %s' % ROOT)

handler = functools.partial(Handler, directory=ROOT)
server = ThreadingHTTPServer(('127.0.0.1', PORT), handler)
print('Помёт (web): http://127.0.0.1:%d/' % PORT, flush=True)
print('папка: %s' % os.path.abspath(ROOT), flush=True)
server.serve_forever()
