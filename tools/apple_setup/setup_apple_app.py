#!/usr/bin/env python3
"""Set up an anyhoo-template app for TestFlight / the App Store.

Reads bundle ids, team, display names, app groups and associated domains from
the Xcode project, so it works unchanged for any app built on the template.

  setup_apple_app.py status        read-only checklist (default)
  setup_apple_app.py register      create missing App IDs + capabilities
  setup_apple_app.py profiles      create App Store profiles, install them,
                                   write ios/export_options/*_appstore.plist
  setup_apple_app.py guide         print every manual step with links/values

Options: --flavors prod,staging   (default: prod)
         --root DIR               the app repo (default: current directory)

App Store Connect API credentials (create at
https://appstoreconnect.apple.com/access/integrations/api):
  ASC_KEY_ID, ASC_ISSUER_ID, and ASC_KEY_PATH (default ~/.private_keys/AuthKey_<id>.p8)

Without credentials the script still prints the full manual checklist.
Standard library + the system `openssl` only.
"""
import argparse, base64, glob, json, os, plistlib, re, subprocess, sys, time
import urllib.error, urllib.parse, urllib.request

ROOT = os.getcwd()  # the app repo; set by --root
API = "https://api.appstoreconnect.apple.com"
OK, TODO, WARN = "\033[32m✓\033[0m", "\033[31m✗\033[0m", "\033[33m!\033[0m"
LINKS = {
    "keys": "https://appstoreconnect.apple.com/access/integrations/api",
    "agreements": "https://appstoreconnect.apple.com/business",
    "certs": "https://developer.apple.com/account/resources/certificates/list",
    "ids": "https://developer.apple.com/account/resources/identifiers/list",
    "groups": "https://developer.apple.com/account/resources/identifiers/list/applicationGroup",
    "profiles": "https://developer.apple.com/account/resources/profiles/list",
    "apps": "https://appstoreconnect.apple.com/apps",
}


# ---------------------------------------------------------------- project info
def app_dir():
    try:
        text = open(os.path.join(ROOT, ".anyhoo/deploy.yaml")).read()
        m = re.search(r"^app_directory:\s*(\S+)", text, re.M)
        return os.path.join(ROOT, m.group(1)) if m else os.path.join(ROOT, "apps/app")
    except OSError:
        return os.path.join(ROOT, "apps/app")


def read_project():
    """Pull what we need from ios/Runner.xcodeproj without running Xcode."""
    ios = os.path.join(app_dir(), "ios")
    pbx = open(os.path.join(ios, "Runner.xcodeproj/project.pbxproj")).read()
    bundle_ids = sorted({b for b in re.findall(r"PRODUCT_BUNDLE_IDENTIFIER = ([\w.\-]+);", pbx)
                         if not b.endswith(".RunnerTests")})
    if not bundle_ids:
        sys.exit("No PRODUCT_BUNDLE_IDENTIFIER found in the Xcode project.")
    team = set(re.findall(r'"?DEVELOPMENT_TEAM(?:\[sdk=iphoneos\*\])?"? = "?([A-Z0-9]{10})"?;', pbx))
    names = set(re.findall(r'APP_DISPLAY_NAME = "?([^";]+)"?;', pbx))
    groups = set(re.findall(r"CUSTOM_GROUP_ID = ([\w.\-]+);", pbx))
    domains = []
    ent = os.path.join(ios, "Runner/Runner.entitlements")
    if os.path.exists(ent):
        domains = plistlib.load(open(ent, "rb")).get("com.apple.developer.associated-domains", [])
    info = plistlib.load(open(os.path.join(ios, "Runner/Info.plist"), "rb"))
    flavors = {}
    for b in bundle_ids:
        base = b[: -len(".ShareExtension")] if b.endswith(".ShareExtension") else b
        flavor = "staging" if ".staging" in base else "prod"
        f = flavors.setdefault(flavor, {"app": None, "ext": None})
        f["ext" if b.endswith(".ShareExtension") else "app"] = b
    for flavor, f in flavors.items():
        f["name"] = next((n for n in names if n.lower().endswith("staging") == (flavor == "staging")), None)
        f["group"] = next((g for g in groups if g.endswith(".staging") == (flavor == "staging")), None)
    base = flavors["prod"]["app"] if "prod" in flavors else bundle_ids[0]
    return dict(ios=ios, flavors=flavors, team=sorted(team), domains=domains, slug=base.split(".")[-1],
                encryption_declared="ITSAppUsesNonExemptEncryption" in info,
                version=None)


# ------------------------------------------------------------------------- API
def der_to_raw(der):
    assert der[0] == 0x30
    i = 2 if der[1] < 0x80 else 2 + (der[1] & 0x7F)
    out = b""
    for _ in range(2):
        assert der[i] == 0x02
        n = der[i + 1]
        out += der[i + 2: i + 2 + n].lstrip(b"\0").rjust(32, b"\0")
        i += 2 + n
    return out


def b64u(b):
    return base64.urlsafe_b64encode(b).rstrip(b"=").decode()


def make_jwt(key_id, issuer, key_path):
    head = b64u(json.dumps({"alg": "ES256", "kid": key_id, "typ": "JWT"}).encode())
    now = int(time.time())
    body = b64u(json.dumps({"iss": issuer, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"}).encode())
    sig = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path], input=f"{head}.{body}".encode(),
                         capture_output=True, check=True).stdout
    return f"{head}.{body}.{b64u(der_to_raw(sig))}"


class Api:
    def __init__(self):
        self.key_id, self.issuer = os.environ.get("ASC_KEY_ID"), os.environ.get("ASC_ISSUER_ID")
        self.key_path = os.environ.get("ASC_KEY_PATH") or (
            os.path.expanduser(f"~/.private_keys/AuthKey_{self.key_id}.p8") if self.key_id else None)
        self.enabled = bool(self.key_id and self.issuer and self.key_path and os.path.exists(self.key_path))
        self._jwt, self._jwt_at = None, 0

    def call(self, method, path, body=None):
        if time.time() - self._jwt_at > 600:
            self._jwt, self._jwt_at = make_jwt(self.key_id, self.issuer, self.key_path), time.time()
        req = urllib.request.Request(API + path, method=method,
                                     data=json.dumps(body).encode() if body else None,
                                     headers={"Authorization": f"Bearer {self._jwt}", "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req) as r:
                return json.loads(r.read() or b"{}")
        except urllib.error.HTTPError as e:
            detail = e.read().decode()[:600]
            sys.exit(f"\nApp Store Connect API {method} {path} -> {e.code}\n{detail}\n"
                     "(401/403: check the key's role; App Manager or Admin is needed.)")

    def find_bundle(self, identifier):
        q = urllib.parse.quote(identifier)
        for d in self.call("GET", f"/v1/bundleIds?filter[identifier]={q}&filter[platform]=IOS&limit=200")["data"]:
            if d["attributes"]["identifier"] == identifier:  # the filter is a prefix match
                return d
        return None


def capabilities_wanted(project, kind):
    caps = ["APP_GROUPS"]
    if kind == "app":
        if project["domains"]:
            caps.append("ASSOCIATED_DOMAINS")
        caps.append("PUSH_NOTIFICATIONS")
    return caps


def ids_for(project, flavors):
    for fl in flavors:
        f = project["flavors"][fl]
        for kind in ("app", "ext"):
            if f[kind]:
                yield fl, kind, f[kind], f


def profile_name(project, fl, kind):
    return f"{project['slug']}_{fl}_{'share_' if kind == 'ext' else ''}appstore"


# -------------------------------------------------------------------- commands
def need_api(api):
    if not api.enabled:
        sys.exit(f"{TODO} No API credentials. Create a key at {LINKS['keys']} (role: App Manager), then:\n"
                 "    export ASC_KEY_ID=… ASC_ISSUER_ID=…   # issuer id is shown above the key list\n"
                 "    mkdir -p ~/.private_keys && mv ~/Downloads/AuthKey_<id>.p8 ~/.private_keys/")


def cmd_status(project, flavors, api):
    print(f"Team ID in Xcode project: {', '.join(project['team']) or 'NOT SET'}")
    print(f"{OK if project['encryption_declared'] else WARN} ITSAppUsesNonExemptEncryption "
          f"{'declared' if project['encryption_declared'] else 'missing in Info.plist (every TestFlight build will ask about export compliance; add <false/> if you only use HTTPS)'}")
    if not api.enabled:
        print(f"{WARN} No API credentials, so Apple-side state can't be checked. Run `guide` for the manual steps.")
        return
    certs = api.call("GET", "/v1/certificates?limit=200")["data"]
    dist = [c for c in certs if "DISTRIBUTION" in c["attributes"]["certificateType"]]
    print(f"{OK if dist else TODO} Distribution certificate ({len(dist)} found)")
    for fl, kind, ident, f in ids_for(project, flavors):
        b = api.find_bundle(ident)
        print(f"{OK if b else TODO} App ID  {ident}")
        if b:
            have = {c["attributes"]["capabilityType"] for c in
                    api.call("GET", f"/v1/bundleIds/{b['id']}/bundleIdCapabilities")["data"]}
            for cap in capabilities_wanted(project, kind):
                print(f"    {OK if cap in have else TODO} {cap}")
            pn = profile_name(project, fl, kind)
            prof = api.call("GET", f"/v1/profiles?filter[name]={urllib.parse.quote(pn)}")["data"]
            print(f"    {OK if prof else TODO} profile {pn}")
        if kind == "app":
            apps = api.call("GET", f"/v1/apps?filter[bundleId]={urllib.parse.quote(ident)}")["data"]
            print(f"    {OK if apps else TODO} App Store Connect app record "
                  f"{'(' + apps[0]['attributes']['name'] + ')' if apps else '(create manually, see `guide`)'}")


def cmd_register(project, flavors, api):
    need_api(api)
    for fl, kind, ident, f in ids_for(project, flavors):
        b = api.find_bundle(ident)
        if b:
            print(f"{OK} App ID exists: {ident}")
        else:
            label = (f["name"] or project["slug"]) + (" Share Extension" if kind == "ext" else "")
            b = api.call("POST", "/v1/bundleIds", {"data": {"type": "bundleIds", "attributes": {
                "identifier": ident, "name": label, "platform": "IOS"}}})["data"]
            print(f"{OK} Created App ID: {ident}")
        have = {c["attributes"]["capabilityType"] for c in
                api.call("GET", f"/v1/bundleIds/{b['id']}/bundleIdCapabilities")["data"]}
        for cap in capabilities_wanted(project, kind):
            if cap not in have:
                api.call("POST", "/v1/bundleIdCapabilities", {"data": {
                    "type": "bundleIdCapabilities", "attributes": {"capabilityType": cap},
                    "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": b["id"]}}}}})
                print(f"    {OK} enabled {cap}")
    print("\nNext: App Groups can't be created or assigned through the API. Do that in the portal first, "
          "then run `profiles`:\n")
    print_groups_step(project, flavors)


def cmd_profiles(project, flavors, api):
    need_api(api)
    certs = [c for c in api.call("GET", "/v1/certificates?limit=200")["data"]
             if "DISTRIBUTION" in c["attributes"]["certificateType"]]
    if not certs:
        sys.exit(f"{TODO} No distribution certificate. Create one at {LINKS['certs']} (Apple Distribution).")
    dest = os.path.expanduser("~/Library/MobileDevice/Provisioning Profiles")
    os.makedirs(dest, exist_ok=True)
    for fl in flavors:
        profiles = {}
        for _, kind, ident, f in [x for x in ids_for(project, [fl])]:
            b = api.find_bundle(ident)
            if not b:
                sys.exit(f"{TODO} App ID {ident} missing. Run `register` first.")
            pn = profile_name(project, fl, kind)
            existing = api.call("GET", f"/v1/profiles?filter[name]={urllib.parse.quote(pn)}")["data"]
            if existing:
                p = existing[0]
                print(f"{OK} profile exists: {pn}")
            else:
                p = api.call("POST", "/v1/profiles", {"data": {
                    "type": "profiles", "attributes": {"name": pn, "profileType": "IOS_APP_STORE"},
                    "relationships": {
                        "bundleId": {"data": {"type": "bundleIds", "id": b["id"]}},
                        "certificates": {"data": [{"type": "certificates", "id": c["id"]} for c in certs]}}}})["data"]
                print(f"{OK} created profile: {pn}")
            if p["attributes"]["profileState"] != "ACTIVE":
                print(f"{WARN} {pn} is {p['attributes']['profileState']}: open {LINKS['profiles']}, edit it, save, and rerun.")
            path = os.path.join(dest, p["attributes"]["uuid"] + ".mobileprovision")
            open(path, "wb").write(base64.b64decode(p["attributes"]["profileContent"]))
            profiles[ident] = pn
        out = os.path.join(project["ios"], "export_options", f"export_options_{fl}_appstore.plist")
        plistlib.dump({"method": "app-store-connect", "signingStyle": "manual", "provisioningProfiles": profiles,
                       "uploadSymbols": True, "teamID": project["team"][0] if project["team"] else ""},
                      open(out, "wb"))
        print(f"{OK} wrote {os.path.relpath(out, ROOT)}")
    print("\nIf the portal shows the profile without the App Group, you assigned the group after creating it: "
          "delete the profile in the portal and rerun.")
    print_ship_step(project, flavors)


# ---------------------------------------------------------------- manual guide
def print_groups_step(project, flavors):
    print(f"APP GROUPS (portal only)\n  1. Create each group: {LINKS['groups']}  -> + -> App Groups")
    for fl in flavors:
        f = project["flavors"][fl]
        print(f"       Description: {f['name'] or fl} group    Identifier: {f['group']}")
    print(f"  2. Assign it: {LINKS['ids']} -> open each App ID below -> App Groups -> Configure -> tick the group -> Save")
    for fl, kind, ident, f in ids_for(project, flavors):
        print(f"       {ident}  ->  {f['group']}")


def print_ship_step(project, flavors):
    fl = flavors[0]
    print(f"\nBUILD AND UPLOAD (from the repo root; needs anyhoo_deploy >= 0.8.0 and a `testflight:` block "
          f"under flavors.{fl} in .anyhoo/deploy.yaml)\n"
          "  export ASC_KEY_ID=<key id>  ASC_ISSUER_ID=<issuer id>\n"
          f"  anyhoo_deploy release -t testflight -f {fl}\n"
          "  The build number is looked up in App Store Connect; --build-number N overrides it.\n"
          "  Not installed? dart pub global activate --source git "
          "https://github.com/Anyhoosolutions/flutter_platform_kit --git-path tools/anyhoo_deploy\n"
          "  The build shows under the app's TestFlight tab after ~5-15 min of processing.")


def cmd_guide(project, flavors, api):
    team = ", ".join(project["team"]) or "<your team id>"
    first = project["flavors"][flavors[0]]
    n = 0

    def step(title):
        nonlocal n
        n += 1
        print(f"\n[{n}] {title}")

    print(f"Apple setup for {project['slug']}  (team {team}, flavors: {', '.join(flavors)})")
    step("One-time per Apple account")
    print(f"  Accept any pending agreements: {LINKS['agreements']}\n"
          f"  Apple Distribution certificate present? {LINKS['certs']} (if not: + -> Apple Distribution; "
          "needs a CSR from Keychain Access)")
    step("API key (lets this script do the rest)")
    print(f"  {LINKS['keys']} -> Team Keys -> Generate API Key\n"
          "    Name: anyhoo-setup    Access: App Manager (use Admin if a call returns 403)\n"
          "  Download the .p8 once, then:\n"
          "    mkdir -p ~/.private_keys && mv ~/Downloads/AuthKey_<id>.p8 ~/.private_keys/\n"
          "    export ASC_KEY_ID=<key id>  ASC_ISSUER_ID=<issuer id shown above the key list>")
    step("Register App IDs + capabilities  ->  `setup_apple_app.py register`")
    for fl, kind, ident, f in ids_for(project, flavors):
        print(f"    {ident}   [{', '.join(capabilities_wanted(project, kind))}]")
    print("  (Manual fallback: " + LINKS["ids"] + " -> + -> App IDs -> App, Explicit bundle id)")
    step("App Groups")
    print_groups_step(project, flavors)
    step("Create the App Store Connect app record (API can't do this)")
    print(f"  {LINKS['apps']} -> + -> New App")
    print("    Platforms: iOS")
    print(f"    Name: {first['name'] or project['slug']}   (must be unique in the whole App Store; add a suffix if taken)")
    print("    Primary language: your choice")
    print(f"    Bundle ID: {first['app']}   (pick from the dropdown; appears after step 3)")
    print(f"    SKU: {project['slug']}   (any internal unique string)")
    print("    User access: Full Access")
    step("Create and install profiles  ->  `setup_apple_app.py profiles`")
    print("  Run after step 4. Writes export_options_<flavor>_appstore.plist.")
    step("Build, upload, and invite testers")
    print_ship_step(project, flavors)
    print(f"  TestFlight tab ({LINKS['apps']} -> app -> TestFlight):\n"
          "    Internal Testing -> + -> create group (e.g. 'Team'), add App Store Connect users, enable automatic distribution\n"
          "    External testers additionally need: Test Information (feedback email, what to test), a privacy "
          "policy URL, and a first Beta App Review (~1 day)")
    if not project["encryption_declared"]:
        print("    First build asks 'Export compliance': answer No if you only use HTTPS, or add "
              "ITSAppUsesNonExemptEncryption=false to ios/Runner/Info.plist and ShareExtension/Info.plist.")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("command", nargs="?", default="status", choices=["status", "register", "profiles", "guide"])
    p.add_argument("--flavors", default="prod")
    p.add_argument("--root", default=os.getcwd(), help="the app repo (default: current directory)")
    a = p.parse_args()
    global ROOT
    ROOT = os.path.abspath(a.root)
    project = read_project()
    flavors = [f for f in a.flavors.split(",") if f]
    for f in flavors:
        if f not in project["flavors"]:
            sys.exit(f"Unknown flavor {f}; project has {', '.join(project['flavors'])}")
    {"status": cmd_status, "register": cmd_register, "profiles": cmd_profiles, "guide": cmd_guide}[a.command](
        project, flavors, Api())


if __name__ == "__main__":
    main()
