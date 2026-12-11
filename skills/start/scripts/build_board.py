import ipaddress, json, os, re, shutil, sys
from urllib.parse import urlparse

config_path, pages_path, findings_path = sys.argv[1:4]
config = json.load(open(config_path))
data = json.load(open(pages_path))
extra = json.load(open(findings_path)) if os.path.exists(findings_path) else {}


def local(url):
    host = urlparse(url).hostname or ""
    if host == "localhost" or host.endswith((".localhost", ".test", ".local", ".internal")):
        return True
    try:
        address = ipaddress.ip_address(host)
        return address.is_loopback or address.is_private
    except ValueError:
        return False


remote = [site["url"] for site in config["sites"] if not local(site["url"])]
if remote and not config.get("allow_remote"):
    sys.exit("refusing to build: %s is not a local address. The board holds test credentials and is meant for a development machine." % ", ".join(remote))

data["findings"] = extra.get("findings", {})
data["changed"] = extra.get("changed", [])
data["done"] = extra.get("done", {})
data["focus"] = extra.get("focus", [])
data["titleSelectors"] = config.get("title_selectors", ["main h1", "h1", "main h2"])
data["captureWidth"] = config.get("capture_width", 1440)
port = config.get("state_port", 4177)
data["stateUrl"] = "http://127.0.0.1:%s/" % port if port else None

serve_dir = config.get("serve_dir", "public/_review")
os.makedirs(serve_dir, exist_ok=True)
for site in data["sites"].values():
    folder = os.path.join(serve_dir, "before", site["key"])
    shots = set(os.listdir(folder)) if os.path.isdir(folder) else set()
    site["before"] = [page["key"] for page in site["pages"] if re.sub(r"[^a-zA-Z0-9]+", "_", page["key"]) + ".jpg" in shots]
shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "board.html"), os.path.join(serve_dir, "index.html"))
with open(os.path.join(serve_dir, "data.js"), "w") as out:
    out.write("window.REVIEW = " + json.dumps(data, ensure_ascii=False).replace("</", "<\\/") + ";\n")

pages = sum(len(t["pages"]) for t in data["sites"].values())
print("board: %s (%d pages, %d findings)" % (serve_dir, pages, sum(len(v) for v in data["findings"].values())))
for site in config["sites"]:
    address = config.get("serve_path", "_review").strip("/")
    print("open: %s/%s%s" % (site["url"].rstrip("/"), address, "" if address.endswith(".html") else "/"))
