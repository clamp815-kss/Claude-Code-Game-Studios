"""DEAD ZONE 웹 빌드(build/web)를 로컬 HTTP 서버로 띄우고 브라우저를 연다.

브라우저는 file:// 로 연 index.html 에서 .wasm/.pck 를 불러오지 못하므로
반드시 http://localhost 로 열어야 한다.
사용법: python tools/serve_web.py [포트]   (기본 8060)
"""
import http.server
import os
import sys
import threading
import webbrowser

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "web")
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8060


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
        ".js": "application/javascript",
    }

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def end_headers(self):
        # 스레드 빌드로 바꿔도 동작하도록 교차 출처 격리 헤더를 붙인다.
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, fmt, *args):
        pass


def main() -> None:
    if not os.path.isfile(os.path.join(ROOT, "index.html")):
        sys.exit("build/web/index.html 이 없습니다. 먼저 build_web.bat 으로 빌드하세요.")
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    url = f"http://localhost:{PORT}/index.html"
    print(f"DEAD ZONE 웹 버전: {url}  (종료: Ctrl+C)")
    threading.Timer(0.8, lambda: webbrowser.open(url)).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
