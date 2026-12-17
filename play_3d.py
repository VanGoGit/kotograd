"""Use the same local origin every time so the browser can restore the island."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import sys
from urllib.request import ProxyHandler, build_opener
import webbrowser


ROOT = Path(__file__).resolve().parent / "build" / "3d"
ADDRESS = ("127.0.0.1", 8063)
URL = "http://%s:%d/" % ADDRESS


class GameServer(ThreadingHTTPServer):
    # В Windows SO_REUSEADDR разрешает второму серверу занять тот же порт.
    allow_reuse_address = sys.platform != "win32"


def main():
    if not (ROOT / "index.pck").is_file():
        raise SystemExit("Сначала соберите веб-версию в build/3d.")
    handler = partial(SimpleHTTPRequestHandler, directory=str(ROOT))
    try:
        server = GameServer(ADDRESS, handler)
    except OSError:
        # Не открываем чужой сервис, если порт уже занят.
        try:
            local = build_opener(ProxyHandler({}))
            with local.open(URL + "index.pck", timeout=3) as response:
                pack = (ROOT / "index.pck").read_bytes()
                if response.read(len(pack) + 1) == pack:
                    webbrowser.open(URL)
                    return
        except OSError:
            pass
        raise SystemExit("Порт 8063 занят. Закройте предыдущий сервер и повторите запуск.")
    with server:
        print(URL, "  Ctrl+C — остановить сервер")
        webbrowser.open(URL)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
