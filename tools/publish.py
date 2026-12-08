#!/usr/bin/env python3
"""Publish a Roblox place file (.rbxl/.rbxlx) via Open Cloud.

Usage: publish.py <universe_id> <place_id> <file>
The API key comes from the ROBLOX_API_KEY environment variable
(a GitHub Actions secret in this repo).
"""
import json, os, sys, urllib.request, urllib.error

def main():
    universe_id, place_id, path = sys.argv[1], sys.argv[2], sys.argv[3]
    key = os.environ["ROBLOX_API_KEY"]
    data = open(path, "rb").read()
    url = (f"https://apis.roblox.com/universes/v1/{universe_id}"
           f"/places/{place_id}/versions?versionType=Published")
    req = urllib.request.Request(url, data=data, method="POST")
    req.add_header("Content-Type", "application/octet-stream")
    req.add_header("x-api-key", key)
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            print(r.read().decode("utf-8", "replace"))
    except urllib.error.HTTPError as e:
        print(json.dumps({"http_status": e.code,
                          "body": e.read().decode("utf-8", "replace")[:1000]}))
        sys.exit(1)

if __name__ == "__main__":
    main()
