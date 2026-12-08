#!/usr/bin/env python3
"""Publish a Roblox place file (.rbxl/.rbxlx) via Open Cloud.

Usage: publish.py <universe_id> <place_id> <file>
The API key comes from the ROBLOX_API_KEY environment variable
(a GitHub Actions secret in this repo).
"""
import json, os, sys, urllib.request, urllib.error

def main():
    universe_id, place_id, path = sys.argv[1], sys.argv[2], sys.argv[3]
    key = os.environ.get("ROBLOX_API_KEY", "").strip()
    if not key:
        print("ROBLOX_API_KEY is empty"); sys.exit(1)
    data = open(path, "rb").read()
    # Open Cloud needs the right type: XML place files are application/xml,
    # binary .rbxl files are application/octet-stream.
    ctype = "application/xml" if path.lower().endswith(".rbxlx") else "application/octet-stream"
    url = (f"https://apis.roblox.com/universes/v1/{universe_id}"
           f"/places/{place_id}/versions?versionType=Published")
    req = urllib.request.Request(url, data=data, method="POST")
    req.add_header("Content-Type", ctype)
    req.add_header("x-api-key", key)
    print(f"Uploading {path} ({len(data)} bytes, {ctype}) to place {place_id}...")
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            print(r.read().decode("utf-8", "replace"))
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")[:1000]
        print(json.dumps({"http_status": e.code, "body": body}))
        hints = {401: "API key invalid/expired or IP not allowed.",
                 403: "API key lacks universe-places:write for this universe.",
                 404: "Universe/place id not found for this key.",
                 409: "Place is being edited in Team Create; try again."}
        if e.code in hints:
            print("::error::" + hints[e.code])
        sys.exit(1)

if __name__ == "__main__":
    main()
