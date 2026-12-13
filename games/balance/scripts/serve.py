"""BALANCE v1.4.9 local server. Requires Python 3, no extra packages."""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from functools import partial
from pathlib import Path
import webbrowser
import sys
import os
import re
import shutil

ROOT = Path(__file__).resolve().parents[1]
HOST, PORT = '127.0.0.1', int(os.environ.get('PORT', '8131'))

class BalanceHandler(SimpleHTTPRequestHandler):
    """Serve MP3 and other static files with HTTP byte-range support."""

    def send_head(self):
        self._byte_range = None
        header = self.headers.get('Range')
        if not header:
            return super().send_head()
        file_path = Path(self.translate_path(self.path))
        if not file_path.is_file():
            return super().send_head()
        size = file_path.stat().st_size
        match = re.fullmatch(r'bytes=(\d*)-(\d*)', header.strip())
        if not match or not size or (not match[1] and not match[2]):
            self.send_error(416, 'Invalid byte range')
            return None
        if not match[1]:
            length = int(match[2])
            start, end = max(0, size-length), size-1
        else:
            start = int(match[1]); end = int(match[2]) if match[2] else size-1
        if start >= size or start < 0 or end < start:
            self.send_response(416)
            self.send_header('Content-Range', f'bytes */{size}')
            self.end_headers()
            return None
        end = min(end, size-1)
        try:
            f = open(file_path,'rb')
        except OSError:
            self.send_error(404, 'Missing file')
            return None
        self._byte_range = (start, end)
        self.send_response(206)
        self.send_header('Content-type', self.guess_type(str(file_path)))
        self.send_header('Content-Range', f'bytes {start}-{end}/{size}')
        self.send_header('Content-Length', str(end-start+1))
        self.send_header('Last-Modified', self.date_time_string(file_path.stat().st_mtime))
        self.end_headers()
        return f

    def copyfile(self, source, outputfile):
        if self._byte_range is None:
            return super().copyfile(source, outputfile)
        start, end = self._byte_range
        source.seek(start)
        remaining = end-start+1
        while remaining > 0:
            block = source.read(min(65536, remaining))
            if not block: break
            outputfile.write(block)
            remaining -= len(block)

    def end_headers(self):
        self.send_header('Cache-Control', 'no-store, max-age=0')
        self.send_header('Accept-Ranges', 'bytes')
        self.send_header('X-Balance-Version', '1.4.9')
        super().end_headers()

if __name__ == '__main__':
    try:
        httpd = ThreadingHTTPServer((HOST, PORT), partial(BalanceHandler, directory=str(ROOT)))
    except OSError as e:
        print('ERROR: Unable to start BALANCE v1.4.9 on port 8131:', e)
        print('Close other BALANCE launcher windows and try again.')
        sys.exit(1)
    url = f'http://{HOST}:{PORT}/devtools.html' if '--editor' in sys.argv else f'http://{HOST}:{PORT}/?version=1.4.9'
    print('BALANCE v1.4.9 [CHAPTER II + TABBED UI]')
    print('Game URL:', url)
    print('Press Ctrl+C to stop the server.')
    webbrowser.open(url)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        httpd.server_close()
