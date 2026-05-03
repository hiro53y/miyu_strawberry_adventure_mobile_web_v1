from __future__ import annotations

import contextlib
import os
import re
import socket
import sys
import tempfile
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path


DEFAULT_PORT = 8808
HOST = "0.0.0.0"
LOG_FILE = Path("out") / "server.log"


class RangeFile:
    def __init__(self, source, length: int):
        self.source = source
        self.remaining = length

    def read(self, size: int = -1) -> bytes:
        if self.remaining <= 0:
            return b""
        if size < 0 or size > self.remaining:
            size = self.remaining
        data = self.source.read(size)
        self.remaining -= len(data)
        return data

    def close(self) -> None:
        self.source.close()


def setup_runtime_io(root: Path) -> None:
    """pythonw has no console streams; route output outside the package."""
    runtime_dir = Path(os.environ.get("MIYU_RUNTIME_DIR") or Path(tempfile.gettempdir()) / "miyu_strawberry_adventure_mobile_web_v1")
    runtime_dir.mkdir(exist_ok=True)
    log_path = runtime_dir / LOG_FILE.name
    log = open(log_path, "a", encoding="utf-8", buffering=1)
    sys.stdout = log
    sys.stderr = log


def log(message: str) -> None:
    with contextlib.suppress(Exception):
        print(message)


def port_available(port: int) -> bool:
    with contextlib.closing(socket.socket(socket.AF_INET, socket.SOCK_STREAM)) as sock:
        try:
            sock.bind((HOST, port))
        except OSError:
            return False
    return True


def parse_port() -> int:
    if len(sys.argv) >= 2:
        with contextlib.suppress(ValueError):
            port = int(sys.argv[1])
            if 1024 <= port <= 65535:
                return port
    return DEFAULT_PORT


def main() -> int:
    root = Path(__file__).resolve().parent
    os.chdir(root)
    setup_runtime_io(root)
    port = parse_port()

    if not port_available(port):
        log(f"Port {port} is already in use.")
        return 2

    log(f"Serving Miyu's Strawberry Adventure Mobile Web at http://127.0.0.1:{port}/")
    log(f"LAN devices can use http://<this-pc-ip>:{port}/ when the firewall allows Python.")
    log("Stop the server by ending the python/pythonw process if needed.")

    class QuietHandler(SimpleHTTPRequestHandler):
        def end_headers(self) -> None:
            self.send_header("Accept-Ranges", "bytes")
            super().end_headers()

        def log_message(self, format: str, *args: object) -> None:
            log(format % args)

        def send_head(self):
            range_header = self.headers.get("Range")
            if not range_header:
                return super().send_head()

            file_path = Path(self.translate_path(self.path))
            if not file_path.is_file():
                return super().send_head()

            match = re.match(r"bytes=(\d*)-(\d*)$", range_header.strip())
            if not match:
                self.send_error(416, "Invalid Range")
                return None

            file_size = file_path.stat().st_size
            start_text, end_text = match.groups()
            if start_text == "" and end_text == "":
                self.send_error(416, "Invalid Range")
                return None

            if start_text == "":
                suffix = int(end_text)
                if suffix <= 0:
                    self.send_error(416, "Invalid Range")
                    return None
                start = max(0, file_size - suffix)
                end = file_size - 1
            else:
                start = int(start_text)
                end = int(end_text) if end_text else file_size - 1

            if start >= file_size or start > end:
                self.send_response(416)
                self.send_header("Content-Range", f"bytes */{file_size}")
                self.end_headers()
                return None

            end = min(end, file_size - 1)
            length = end - start + 1
            source = open(file_path, "rb")
            source.seek(start)
            self.send_response(206)
            self.send_header("Content-type", self.guess_type(str(file_path)))
            self.send_header("Content-Range", f"bytes {start}-{end}/{file_size}")
            self.send_header("Content-Length", str(length))
            self.send_header("Last-Modified", self.date_time_string(file_path.stat().st_mtime))
            self.end_headers()
            return RangeFile(source, length)

    class LocalServer(ThreadingHTTPServer):
        allow_reuse_address = False

        def handle_error(self, request, client_address):
            exc = sys.exc_info()[1]
            if isinstance(exc, (BrokenPipeError, ConnectionAbortedError, ConnectionResetError)):
                log(f"Client disconnected: {client_address}")
                return
            super().handle_error(request, client_address)

    with LocalServer((HOST, port), QuietHandler) as server:
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            log("Server stopped.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
