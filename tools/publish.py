#!/usr/bin/env python3
"""Publish a Roblox place file (.rbxl/.rbxlx) via Open Cloud.

Usage: publish.py <universe_id> <place_id> <file>
The API key comes from the ROBLOX_API_KEY environment variable
(a GitHub Actions secret in this repo).

Network hiccups (connection reset, timeouts, 5xx, 429, 409 while another
publish is still finishing) are retried with back-off instead of failing.
"""
import json, os, sys, time, urllib.request, urllib.error

RETRY_STATUS = {409, 429, 500, 502, 503, 504}
ATTEMPTS = 6

def main():
    universe_id, place_id, path = sys.argv[1], sys.argv[2], sys.argv[3]
    key = os.environ.get("ROBLOX_API_KEY", "").strip()
    if not key:
        print("ROBLOX_API_KEY is empty"); sys.exit(1)
    data = open(path, "rb").read()
    ctype = "application/xml" if path.lower().endswith(".rbxlx") else "application/octet-stream"
    url = (f"https://apis.roblox.com/universes/v1/{universe_id}"
           f"/places/{place_id}/versions?versionType=Published")
    hints = {401: "API key invalid/expired or IP not allowed.",
             403: "API key lacks universe-places:write for this universe.",
             404: "Universe/place id not found for this key."}

    for attempt in range(1, ATTEMPTS + 1):
        req = urllib.request.Request(url, data=data, method="POST")
        req.add_header("Content-Type", ctype)
        req.add_header("x-api-key", key)
        print(f"[{attempt}/{ATTEMPTS}] Uploading {path} ({len(data)} bytes) to place {place_id}...", flush=True)
        try:
            with urllib.request.urlopen(req, timeout=180) as r:
                print(r.read().decode("utf-8", "replace"))
                return
        except urllib.error.HTTPError as e:
            body = e.read().decode("utf-8", "replace")[:1000]
            print(json.dumps({"http_status": e.code, "body": body}), flush=True)
            if e.code not in RETRY_STATUS:
                if e.code in hints:
                    print("::error::" + hints[e.code])
                sys.exit(1)
        except (urllib.error.URLError, ConnectionError, TimeoutError, OSError) as e:
            print(f"Network error: {e}", flush=True)
        if attempt < ATTEMPTS:
            wait = min(60, 5 * 2 ** (attempt - 1))
            print(f"Retrying in {wait}s...", flush=True)
            time.sleep(wait)
    print("::error::Publish failed after retries (Roblox API unreachable).")
    sys.exit(1)

if __name__ == "__main__":
    main()
