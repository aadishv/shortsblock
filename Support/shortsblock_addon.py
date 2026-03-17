from mitmproxy import http
from urllib.parse import urlsplit


BLOCKED_HOSTS = {
    "youtube.com",
    "www.youtube.com",
    "m.youtube.com",
}

def request(flow: http.HTTPFlow) -> None:
    host = flow.request.pretty_host.lower()
    path = urlsplit(flow.request.url).path

    if host not in BLOCKED_HOSTS:
        return

    if path != "/shorts" and not path.startswith("/shorts/"):
        return

    flow.response = http.Response.make(
        451,
        b"<html><body><h1>Shorts blocked</h1><p>This Mac is configured to block YouTube Shorts.</p></body></html>",
        {"Content-Type": "text/html; charset=utf-8"},
    )
