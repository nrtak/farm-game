"""Check the registered app, then verify a delivered build and existing internal groups.

The API key stays in a temporary runner-only file. Tokens and key bytes are never logged.
"""
import argparse
import base64
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request


def b64(value):
    return base64.urlsafe_b64encode(value).rstrip(b"=").decode()


def raw_signature(der):
    # OpenSSL emits ASN.1 DER; ES256 JWTs require fixed-width R || S.
    if der[0] != 0x30:
        raise ValueError("Invalid signing response")
    offset = 2
    values = []
    for _ in range(2):
        if der[offset] != 0x02:
            raise ValueError("Invalid signing response")
        length = der[offset + 1]
        value = int.from_bytes(der[offset + 2:offset + 2 + length], "big")
        values.append(value.to_bytes(32, "big"))
        offset += 2 + length
    return b"".join(values)


class Connect:
    def __init__(self, key):
        self.key = key
        self.token = ""
        self.created = 0

    def request(self, path, method="GET", data=None):
        if time.time() - self.created > 600:
            self.created = int(time.time())
            header = {"alg": "ES256", "kid": os.environ["ASC_KEY_ID"], "typ": "JWT"}
            payload = {"iss": os.environ["ASC_ISSUER_ID"], "iat": self.created,
                       "exp": self.created + 900, "aud": "appstoreconnect-v1"}
            signing = (b64(json.dumps(header).encode()) + "." + b64(json.dumps(payload).encode())).encode()
            signature = subprocess.run(["openssl", "dgst", "-sha256", "-sign", str(self.key)],
                                       input=signing, capture_output=True, check=True).stdout
            self.token = signing.decode() + "." + b64(raw_signature(signature))
        request = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path,
            method=method, data=None if data is None else json.dumps(data).encode(),
            headers={"Authorization": "Bearer " + self.token, "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                body = response.read()
                return json.loads(body) if body else {}
        except urllib.error.HTTPError as error:
            response = json.loads(error.read())
            details = "; ".join(item.get("detail", item.get("title", "")) for item in response.get("errors", []))
            raise RuntimeError(f"App Store Connect HTTP {error.code}: {details}") from None


def build_for(api, app, version, number):
    query = urllib.parse.urlencode({"filter[app]": app, "filter[version]": number,
                                   "include": "preReleaseVersion", "limit": 200})
    response = api.request("builds?" + query)
    versions = {item["id"]: item["attributes"]["version"] for item in response.get("included", [])
                if item["type"] == "preReleaseVersions"}
    for build in response["data"]:
        related = build.get("relationships", {}).get("preReleaseVersion", {}).get("data")
        if related and versions.get(related["id"]) == version:
            return build
    return None


def run(api, mode, wait):
    app = os.environ["APP_STORE_APP_ID"]
    version = os.environ["APP_VERSION"]
    number = os.environ["BUILD_NUMBER"]
    registered = api.request("apps/" + app)["data"]
    if registered["attributes"]["bundleId"] != os.environ["IOS_BUNDLE_ID"]:
        raise RuntimeError("The registered App Store app does not match the signed bundle identifier")
    print(f"Confirmed registered app: {registered['attributes']['name']} ({app})", flush=True)
    build = build_for(api, app, version, number)
    if mode == "preflight":
        if build:
            raise RuntimeError(f"Build {version} ({number}) already exists; select a new build number")
        print(f"App access confirmed; build {version} ({number}) is available for a new upload", flush=True)
        return
    deadline = time.monotonic() + wait
    previous = None
    while True:
        state = build["attributes"]["processingState"] if build else "AWAITING_APPLE"
        if state != previous:
            print(f"TestFlight {version} ({number}): {state}", flush=True)
            previous = state
        if state == "VALID":
            break
        if state in ["FAILED", "INVALID"]:
            raise RuntimeError("Apple rejected processing of the uploaded build: " + state)
        if time.monotonic() >= deadline:
            raise RuntimeError("Upload completed, but Apple processing is still pending; check TestFlight")
        time.sleep(30)
        build = build_for(api, app, version, number)
    build_id = build["id"]
    notes = Path(f"docs/testflight-{number}.txt").read_text(encoding="utf-8")
    localizations = api.request(f"builds/{build_id}/betaBuildLocalizations")["data"]
    current = next((item for item in localizations if item["attributes"]["locale"] == "en-US"), None)
    if current:
        api.request("betaBuildLocalizations/" + current["id"], "PATCH", {"data": {
            "type": "betaBuildLocalizations", "id": current["id"], "attributes": {"whatsNew": notes}}})
    else:
        api.request("betaBuildLocalizations", "POST", {"data": {"type": "betaBuildLocalizations",
            "attributes": {"locale": "en-US", "whatsNew": notes},
            "relationships": {"build": {"data": {"type": "builds", "id": build_id}}}}})
    groups = api.request(f"apps/{app}/betaGroups?limit=200")["data"]
    assigned = []
    for group in groups:
        if not group["attributes"].get("isInternalGroup"):
            continue
        ids = api.request(f"betaGroups/{group['id']}/relationships/builds?limit=200")["data"]
        if not any(item["id"] == build_id for item in ids):
            api.request(f"betaGroups/{group['id']}/relationships/builds", "POST",
                        {"data": [{"type": "builds", "id": build_id}]})
        assigned.append(group["attributes"]["name"])
    detail = api.request(f"builds/{build_id}/buildBetaDetail")["data"]["attributes"]
    result = {"app": app, "version": version, "build": number, "id": build_id,
              "processing": "VALID", "internal_groups": assigned, "beta_state": detail}
    Path("export").mkdir(exist_ok=True)
    Path("export/testflight-status.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
    print(json.dumps(result, indent=2), flush=True)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
            summary.write(f"## TestFlight {version} ({number})\n\nApple processing: VALID.\n\n"
                          f"Existing internal groups: {', '.join(assigned) or 'none configured'}.\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=["preflight", "verify"])
    parser.add_argument("--wait", type=int, default=1200)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="asc-status-") as folder:
        key = Path(folder) / "signing.p8"
        key.write_bytes(base64.b64decode("".join(os.environ["ASC_PRIVATE_KEY_BASE64"].split()), validate=True))
        key.chmod(0o600)
        run(Connect(key), args.mode, args.wait)
