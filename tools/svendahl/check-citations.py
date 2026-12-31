#!/usr/bin/env python3
"""Citation check (svendahl core/01-planning.md section 3, rule 01-07).

Downloads each cited page's RAW text and searches it for the exact quote. A fetch tool's
summary never counts as evidence: summaries misreported quotes three times on 2026-12-04.

Usage:
  python -I check-citations.py --plan <plan.md> [--cache <dir>] [--out <dir>]
      Checks every "URL | exact quote" line in the plan (a leading "- " or "* " is allowed).
      When every line is FOUND (and there is at least one), writes the evidence file
      <out>/<sha256>.json that the planning gate (hooks/require-sources-checked.js) needs for
      "Citation check: pass". The hash is SHA-256 of the plan text normalised as in
      plan_hash() below; any later change to the plan needs a new run.
      Defaults: --out $SVENDAHL_CITATIONS_DIR or ~/.claude/svendahl/citations;
      --cache ~/.claude/svendahl/cite-cache.
  python -I check-citations.py <cache-dir> <list-file>
      The older form: one "URL | exact quote" per line; lines starting with # are skipped.
      Writes no evidence file.
  python -I check-citations.py --hash <plan.md>
      Prints the plan hash (used by the hook's tests).

Output: FOUND / MISSING / COULD NOT LOAD / REJECTED per line, with the HTTP status or reason.
FOUND needs a final 2xx response: a quote on an error page never counts. COULD NOT LOAD (status
000, 3xx without a usable redirect, 4xx/5xx, or a refused fetch) means unverified: remove the
line or mark the claim unverified; never retry with browser-like headers. REJECTED (counted as
missing) means the quote is shorter than 20 characters or appears in the URL itself, including
its percent-decoded form, so a page that echoes its URL can't prove it.

Fetch safety (SSRF): only https, on every hop, with the host in a plain form (split_url) and curl's
URL globbing off (--globoff). Redirects are followed by this tool, at most 5,
and each hop's host must resolve only to public addresses (no loopback, private, link-local,
reserved or multicast); curl is pinned to the checked address and never follows redirects
itself (--proto =https --proto-redir =https --max-redirs 0 --resolve). The user's curl config file
and proxy variables are ignored (-q, --noproxy), because a proxy would look the host up itself and
skip the pin; on a network that allows only a proxy, pages report COULD NOT LOAD. NAT64 addresses
(64:ff9b::/96) are judged by the IPv4 address inside. Any other IPv6 address must be in global
unicast (2000::/3) and not 6to4 or Teredo. A network's own NAT64 prefix can't be detected.

curl and pdftotext are run by absolute path, taken only from absolute PATH folders outside the
current folder and every repository around it (program), so a copy planted there never runs.

Text is normalised before matching (HTML tags and entities stripped, PDFs via pdftotext, curly
quotes and dashes folded, whitespace collapsed, case ignored). PDF text laid out in columns can
split a sentence; search a shorter part and read the context before calling it missing.

The evidence file shows that the tool ran on this plan text and found every quote. It is not
proof against someone who writes the file by hand; see hooks/README.md.

Needs: curl, and pdftotext for PDFs. Author: Steven Lindahl, 2026-12-04; --plan mode 2026-12-08;
status, URL-echo and SSRF fixes 2026-12-17; URL globbing and host-form fix 2026-12-23; program
path, curl config, proxy and IPv6 fixes 2026-12-31.
"""

import datetime
import hashlib
import html
import ipaddress
import json
import os
import re
import socket
import subprocess
import sys
import unicodedata
import urllib.parse

MIN_QUOTE = 20  # normalised characters; shorter quotes match too many pages by chance
MAX_REDIRECTS = 5
NAT64 = ipaddress.ip_network("64:ff9b::/96")  # RFC 6052: the last 32 bits are an IPv4 address
GLOBAL_UNICAST = ipaddress.ip_network("2000::/3")  # RFC 4291: what IANA assigns from
RELAY_6TO4 = ipaddress.ip_network("192.88.99.0/24")  # deprecated by RFC 7526

FOLD = {
    "’": "'", "‘": "'", "“": '"', "”": '"',
    "–": "-", "—": "-", " ": " ",
}
CITE_LINE = re.compile(r"^\s*(?:[-*]\s+)?(https?://\S+) \| (.+?)\s*$")


def norm(s: str) -> str:
    s = unicodedata.normalize("NFKC", html.unescape(s))
    for a, b in FOLD.items():
        s = s.replace(a, b)
    s = re.sub(r"-\s*\n\s*", "-", s)
    return re.sub(r"\s+", " ", s).lower()


def plan_hash(text: str) -> str:
    """SHA-256 of the plan, normalised exactly as the hook does: no byte-order mark, LF line
    ends, no trailing spaces or tabs on any line, no leading or trailing newlines."""
    text = text.lstrip("﻿").replace("\r\n", "\n").replace("\r", "\n")
    text = "\n".join(re.sub(r"[ \t]+$", "", line) for line in text.split("\n")).strip("\n")
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


class Refused(Exception):
    """A URL or redirect hop the checker will not fetch (not https, or not a public address)."""


# The only authority forms fetched: a plain ASCII host name or a bracketed IPv6 address, and an
# optional port. Anything else (userinfo, braces, percent codes, non-ASCII, a trailing dot) is a
# form Python and curl can read as different hosts.
# No label starts with "-": curl reads "-host:port" in --resolve as "remove this entry".
LABEL = r"[a-z0-9_][a-z0-9_-]*"
AUTHORITY = re.compile(rf"(?:\[[0-9a-f:.]+\]|{LABEL}(?:\.{LABEL})*)(?::[0-9]{{1,5}})?", re.I | re.A)
NUMERIC_LABEL = re.compile(r"0x[0-9a-f]*|[0-9]+", re.I | re.A)


def inside(path: str, folder: str) -> bool:
    path, folder = os.path.normcase(path), os.path.normcase(folder)
    return path == folder or path.startswith(os.path.join(folder, ""))


def untrusted_folders() -> list[str]:
    """The current folder, and every repository around it or around this file."""
    found = [os.path.realpath(os.getcwd())]
    for start in (found[0], os.path.dirname(os.path.realpath(__file__))):
        folder = start
        while True:  # to the top: a submodule or nested worktree sits inside another one
            if os.path.exists(os.path.join(folder, ".git")):
                found.append(folder)
            if os.path.dirname(folder) == folder:
                break
            folder = os.path.dirname(folder)
    return found


def program(name: str) -> str:
    """The absolute path of a program on PATH, never one from an untrusted folder (CWE-427: a bare
    name lets Windows run a copy in the current folder). Exits when there is none.

    The home folder and a drive root are matched exactly, not with everything under them, so a
    run from there (or a home folder that is a repository) still finds programs under them. Any
    other current folder excludes all it holds, except Windows' System32: only an administrator
    can put a file there, and an elevated prompt opens in it."""
    home = os.path.realpath(os.path.expanduser("~"))
    folders = untrusted_folders()
    system32 = ""
    if os.name == "nt":
        system32 = os.path.realpath(os.path.join(os.environ.get("SystemRoot", r"C:\Windows"), "System32"))

    def untrusted(path: str) -> bool:
        path = os.path.realpath(path)
        if os.path.normcase(path) == os.path.normcase(system32):
            return False
        for folder in folders:
            exact = os.path.dirname(folder) == folder or os.path.normcase(folder) == os.path.normcase(home)
            if inside(path, folder) and (not exact or inside(folder, path)):
                return True
        return False

    # Only .exe on Windows: a .bat or .cmd would hand the URL to cmd.exe.
    filename = name + ".exe" if os.name == "nt" else name
    for entry in os.environ.get("PATH", "").split(os.pathsep):
        if not os.path.isabs(entry) or (os.name == "nt" and not os.path.splitdrive(entry)[0]):
            continue
        path = os.path.join(entry, filename)
        if (os.path.isfile(path) and os.access(path, os.X_OK)
                and not untrusted(entry) and not untrusted(os.path.dirname(os.path.realpath(path)))):
            return path
    sys.exit(f"{name} not found: it must be in an absolute PATH folder outside the current folder "
             "and repository")


def split_url(url: str) -> urllib.parse.SplitResult:
    """Split an https URL, or raise Refused when curl could take it to a host other than the one
    Python reads from it."""
    if "\\" in url or any(c <= " " or c == "\x7f" for c in url):
        raise Refused(f"backslash, space or control character in URL: {url!r}")
    try:
        parts = urllib.parse.urlsplit(url)
    except ValueError as e:
        raise Refused(f"cannot parse {url}") from e
    if parts.scheme != "https" or not parts.hostname:
        raise Refused(f"not an https URL: {url}")
    if not AUTHORITY.fullmatch(parts.netloc):
        raise Refused(f"host part not in a plain form: {url}")
    if NUMERIC_LABEL.fullmatch(parts.hostname.rsplit(".", 1)[-1]):
        # curl reads 0177.0.0.1, 2130706433 and 0x7f.1 as 127.0.0.1; take only the usual form.
        try:
            ipaddress.ip_address(parts.hostname)
        except ValueError as e:
            raise Refused(f"not a plain IP address: {url}") from e
    return parts


def public_address(host: str, port: int) -> str:
    """Resolve host and return one address to pin, or raise Refused when any address it
    resolves to is not globally routable (loopback, private, link-local, reserved, ...)."""
    try:
        infos = socket.getaddrinfo(host, port, proto=socket.IPPROTO_TCP)
    except (socket.gaierror, UnicodeError) as e:
        raise Refused(f"cannot resolve {host}") from e
    addrs = [info[4][0] for info in infos]
    if not addrs:
        raise Refused(f"cannot resolve {host}")
    for a in addrs:
        ip = ipaddress.ip_address(a.split("%", 1)[0])
        special = False
        if isinstance(ip, ipaddress.IPv6Address):
            if ip.ipv4_mapped:
                ip = ip.ipv4_mapped
            elif ip in NAT64:
                ip = ipaddress.IPv4Address(int(ip) & 0xFFFFFFFF)
            else:
                # An allow-list: site-local, IPv4-compatible and IPv4-translated addresses all
                # pass is_global, which also differs between Python versions.
                special = ip not in GLOBAL_UNICAST or bool(ip.sixtofour or ip.teredo)
        if special or ip in RELAY_6TO4 or not ip.is_global or ip.is_multicast:
            raise Refused(f"{host} resolves to a non-public address")
    return addrs[0]


def fetch(url: str, raw: str) -> str:
    """Fetch url into raw, one hop at a time, and return the final HTTP status.

    Every hop must be https, name its host in a plain form (split_url) and resolve only to public
    addresses; curl is pinned to the checked address (--resolve) so a second DNS answer can't swap
    it, never follows a redirect itself and never expands braces or brackets (--globoff). Raises Refused for a hop it will not fetch."""
    for _ in range(MAX_REDIRECTS + 1):
        parts = split_url(url)
        try:
            port = parts.port or 443
        except ValueError as e:
            raise Refused(f"bad port in {url}") from e
        addr = public_address(parts.hostname, port)
        pin = f"[{addr}]" if ":" in addr else addr
        r = subprocess.run(
            # -q must stay first: curl reads its config file unless it is.
            [program("curl"), "-q", "--noproxy", "*", "-s", "--globoff",
             "--proto", "=https", "--proto-redir", "=https", "--max-redirs", "0",
             "--max-time", "40", "--resolve", f"{parts.hostname}:{port}:{pin}",
             "-o", raw, "-w", "%{http_code} %{redirect_url}", url],
            capture_output=True, text=True, check=False,
        )
        code, _, location = r.stdout.strip().partition(" ")
        if not (code.startswith("3") and location):
            return code or "000"
        url = location.strip()
    raise Refused(f"more than {MAX_REDIRECTS} redirects")


def page_text(cache: str, url: str) -> tuple[str, str]:
    # The version prefix keeps pages cached by an older, less safe fetcher from being trusted.
    key = hashlib.md5(("v3 " + url).encode()).hexdigest()[:10]
    raw, txt = os.path.join(cache, key + ".raw"), os.path.join(cache, key + ".txt")
    if not os.path.exists(txt):
        if os.path.exists(raw):
            os.remove(raw)
        try:
            code = fetch(url, raw)
        except Refused as e:
            code = f"refused: {e}"
            if os.path.exists(raw):
                os.remove(raw)
        data = b""
        if os.path.exists(raw):
            with open(raw, "rb") as f:
                data = f.read()
        if data[:4] == b"%PDF":
            subprocess.run([program("pdftotext"), raw, txt], check=False)
            if not os.path.exists(txt):
                open(txt, "w", encoding="utf-8").close()
        else:
            t = data.decode("utf-8", "replace")
            t = re.sub(r"(?is)<(script|style)[^>]*>.*?</\1>", " ", t)
            t = re.sub(r"<[^>]+>", " ", t)
            with open(txt, "w", encoding="utf-8") as f:
                f.write(t)
        with open(txt + ".code", "w", encoding="utf-8") as f:
            f.write(code)
    with open(txt, encoding="utf-8", errors="replace") as f, open(txt + ".code", encoding="utf-8") as c:
        return f.read(), c.read()


def rejection(url: str, quote: str) -> str:
    """Why a quote can't count as evidence before any fetch, or "" when it can."""
    q = norm(quote).strip()
    if len(q) < MIN_QUOTE:
        return f"quote shorter than {MIN_QUOTE} characters"
    # A page that echoes its own URL (search pages, error pages) would "contain" such a quote.
    forms = {url, urllib.parse.unquote(url), urllib.parse.unquote_plus(url)}
    if any(q in norm(f) for f in forms):
        return "quote appears in the URL itself"
    return ""


def check(cache: str, cites: list[tuple[str, str]]) -> dict:
    os.makedirs(cache, exist_ok=True)
    counts = {"checked": 0, "found": 0, "missing": 0, "could_not_load": 0}
    for url, quote in cites:
        counts["checked"] += 1
        reason = rejection(url, quote)
        if reason:
            # Counted as missing so the evidence file keeps its keys (the hook reads them).
            counts["missing"] += 1
            print(f"{'REJECTED':<14} [{reason}] {url} :: {quote}")
            continue
        text, code = page_text(cache, url)
        if not code.startswith("2"):
            verdict = "COULD NOT LOAD"
            counts["could_not_load"] += 1
        elif norm(quote) in norm(text):
            verdict = "FOUND"
            counts["found"] += 1
        else:
            verdict = "MISSING"
            counts["missing"] += 1
        print(f"{verdict:<14} [{code}] {url} :: {quote}")
    return counts


def arg(name: str, default: str = "") -> str:
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 < len(sys.argv):
            return sys.argv[i + 1]
        sys.exit(f"{name} needs a value")
    return default


def read_text(path: str) -> str:
    with open(path, encoding="utf-8-sig") as f:
        return f.read()


def main() -> int:
    home = os.path.join(os.path.expanduser("~"), ".claude", "svendahl")
    if "--hash" in sys.argv:
        print(plan_hash(read_text(arg("--hash"))))
        return 0
    if "--plan" in sys.argv:
        plan_file = arg("--plan")
        out = arg("--out", os.environ.get("SVENDAHL_CITATIONS_DIR") or os.path.join(home, "citations"))
        cache = arg("--cache", os.path.join(home, "cite-cache"))
        text = read_text(plan_file)
        cites = [(m.group(1), m.group(2)) for m in map(CITE_LINE.match, text.splitlines()) if m]
        if not cites:
            print("no 'URL | exact quote' lines in the plan; nothing to check, no evidence written")
            return 1
        counts = check(cache, cites)
        print(f"checked {counts['checked']}, found {counts['found']}, missing {counts['missing']}, "
              f"could not load {counts['could_not_load']}")
        if counts["found"] != counts["checked"]:
            print("not every quote was found: no evidence written")
            return 1
        h = plan_hash(text)
        os.makedirs(out, exist_ok=True)
        evidence = {
            "tool": "svendahl check-citations", "version": 2, "plan_sha256": h,
            "plan_file": os.path.abspath(plan_file),
            "date": datetime.date.today().isoformat(), "result": "pass", **counts,
        }
        target = os.path.join(out, h + ".json")
        with open(target, "w", encoding="utf-8") as f:
            json.dump(evidence, f, indent=2)
        print(f"evidence written: {target}")
        return 0
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    cache, listfile = sys.argv[1], sys.argv[2]
    cites = []
    for line in read_text(listfile).splitlines():
        if not line or line.startswith("#"):
            continue
        url, quote = line.split(" | ", 1)
        cites.append((url.strip(), quote))
    counts = check(cache, cites)
    return 0 if counts["found"] == counts["checked"] else 1


if __name__ == "__main__":
    sys.exit(main())
