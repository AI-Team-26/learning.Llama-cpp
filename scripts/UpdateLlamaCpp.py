#!/usr/bin/env python3
"""
Download the latest llama.cpp Windows x64 CUDA 12 build and the matching CUDA
runtime (cudart) DLLs, then prepare the build folder and copy it into a
destination folder, keeping the versioned folder name.

The cudart DLLs are placed next to llama-server.exe, then the cudart folder and
the downloaded archives are deleted, leaving only the ready llama.cpp folder.
On Windows the LLAMACPP user environment variable is updated to point at the
copied versioned folder, so the shell scripts find the new build.

Archives downloaded (example for tag b11060):
  llama-b11060-bin-win-cuda-12.4-x64.zip
  cudart-llama-bin-win-cuda-12.4-x64.zip

Usage:
    python UpdateLlamaCpp.py <destination>        # copies llama-b.../ into <destination>
    python UpdateLlamaCpp.py --dest E:/Somewhere
    python UpdateLlamaCpp.py --dry-run            # only show what would be downloaded
"""
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
import zipfile
from pathlib import Path

REPO = "ggml-org/llama.cpp"
API_URL = f"https://api.github.com/repos/{REPO}/releases?per_page=30"
FEED_URL = f"https://github.com/{REPO}/releases.atom"
TAG_RE = re.compile(r"^b(\d+)$")  # llama.cpp build tags, e.g. b11060
DEFAULT_DEST = "D:/Downloads"
# CUDA major version only. The release filenames always carry the minor (e.g. "-bin-win-cuda-12.4-x64.zip"), so it can be matched but never built.
CUDA_VERSION = "12"
FEED_TAG_RETRIES = 5  # recent builds the no-API fallback inspects; the newest may still be uploading
LLAMACPP_ENV = "LLAMACPP"  # Windows user environment variable pointing at the active build folder


def http_open(url, accept="*/*", method="GET"):
    headers = {"User-Agent": "llama-cpp-downloader", "Accept": accept}
    return urllib.request.urlopen(urllib.request.Request(url, headers=headers, method=method))


def version_key(v):
    return tuple(int(x) for x in v.split("."))


def cuda_minor_version(name, prefix):
    """'llama-b11060-bin-win-cuda-12.4-x64.zip' -> '12.4'. None if not a Windows CUDA build."""
    marker = f"-bin-win-cuda-{CUDA_VERSION}"
    if name.startswith(prefix) and marker in name and name.endswith("-x64.zip"):
        return name.split("-bin-win-cuda-")[1].removesuffix("-x64.zip")


def pick_assets(assets):
    """Return (main_zip, cudart_zip), preferring the same, highest CUDA 12.x version."""
    mains = {v: a for a in assets if (v := cuda_minor_version(a["name"], "llama-"))}
    cudarts = {v: a for a in assets if (v := cuda_minor_version(a["name"], "cudart-"))}
    if not mains:
        sys.exit(f"No Windows CUDA {CUDA_VERSION} llama.cpp asset found in the latest release.")
    common = sorted(set(mains) & set(cudarts), key=version_key)
    if common:
        return mains[common[-1]], cudarts[common[-1]]
    print("Warning: no cudart build matches the main build's CUDA version.")
    main = mains[max(mains, key=version_key)]
    cudart = cudarts[max(cudarts, key=version_key)] if cudarts else None
    return main, cudart


def latest_release_via_api():
    """Newest bNNNNN release that has the Windows CUDA 12 assets.

    Note: GitHub's /releases/latest is NOT usable here - the bNNNNN builds are
    published as pre-releases, so 'latest' points at an unrelated release.
    """
    with http_open(API_URL, accept="application/vnd.github+json") as resp:
        releases = json.load(resp)
    # Look at several releases, not just the newest: it may be incomplete (still uploading),
    # and the list can contain non-build releases such as "v0.4.1".
    builds = [r for r in releases if TAG_RE.match(r["tag_name"]) and not r["draft"]]
    for rel in sorted(builds, key=lambda r: int(r["tag_name"][1:]), reverse=True):
        try:
            main, cudart = pick_assets(rel["assets"])
        except SystemExit:
            continue  # this build has no Windows CUDA 12 zip (e.g. still uploading)
        return rel["tag_name"], [a for a in (main, cudart) if a]
    sys.exit(f"No recent llama.cpp release with Windows CUDA {CUDA_VERSION} assets found.")


def recent_tags_via_feed(count):
    """No-API fallback: the newest bNNNNN tags from the releases Atom feed, newest first."""
    with http_open(FEED_URL) as resp:
        feed = resp.read().decode("utf-8", "replace")
    tags = sorted({int(m) for m in re.findall(r"/releases/tag/b(\d+)", feed)}, reverse=True)
    if not tags:
        sys.exit("Could not determine the latest tag from the releases feed.")
    return [f"b{t}" for t in tags[:count]]


def assets_from_release_page(tag):
    """Scrape a release page for its real asset names, which include the CUDA minor version."""
    url = f"https://github.com/{REPO}/releases/tag/{tag}"
    with http_open(url) as resp:
        html = resp.read().decode("utf-8", "replace")
    names = sorted(set(re.findall(rf"/releases/download/{re.escape(tag)}/([^\"'?]+\.zip)", html)))
    base = f"https://github.com/{REPO}/releases/download/{tag}"
    # The release page exposes neither size nor digest, so these assets are never
    # skipped as "already downloaded" and never checksum-verified.
    return [{"name": n, "size": None, "digest": None, "browser_download_url": f"{base}/{n}"} for n in names]


def latest_release_via_feed():
    for tag in recent_tags_via_feed(FEED_TAG_RETRIES):
        try:
            main, cudart = pick_assets(assets_from_release_page(tag))
        except SystemExit:
            continue  # this build has no Windows CUDA zip (e.g. still uploading)
        return tag, [a for a in (main, cudart) if a]
    sys.exit("No recent llama.cpp release with Windows CUDA assets found via the releases feed.")


def get_latest_release():
    try:
        return latest_release_via_api()
    except urllib.error.HTTPError as e:
        print(f"GitHub API unavailable (HTTP {e.code}); falling back to the releases feed.")
        return latest_release_via_feed()


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while chunk := f.read(1 << 20):
            h.update(chunk)
    return h.hexdigest()


def verify(path, digest):
    if digest and digest.startswith("sha256:"):
        if sha256_of(path) != digest.split(":", 1)[1]:
            path.unlink()
            sys.exit(f"Checksum mismatch for {path.name}; file removed.")
        print("  sha256 OK")


def download(asset, dest_dir):
    target = dest_dir / asset["name"]
    size = asset.get("size")
    if size and target.exists() and target.stat().st_size == size:
        print(f"Already downloaded: {target}")
        return target

    tmp = target.with_name(target.name + ".part")
    print(f"Downloading {asset['name']}")
    with http_open(asset["browser_download_url"]) as resp, open(tmp, "wb") as f:
        total = size or int(resp.headers.get("Content-Length") or 0)
        done = 0
        while chunk := resp.read(1 << 20):
            f.write(chunk)
            done += len(chunk)
            if total:
                print(f"\r  {done / total:6.1%}  ({done / 1e6:.0f}/{total / 1e6:.0f} MB)", end="", flush=True)
    print()
    tmp.replace(target)
    verify(target, asset.get("digest"))
    return target


def extract_zip(zip_path):
    """Extract a downloaded archive into a sibling folder named after it."""
    target = zip_path.with_suffix("")
    target.mkdir(parents=True, exist_ok=True)
    print(f"Extracting {zip_path.name} -> {target.name}/")
    with zipfile.ZipFile(zip_path) as zf:
        zf.extractall(target)
    return target


def copy_cuda_dlls(cudart_dir, llama_dir):
    """Copy the CUDA runtime DLLs next to llama-server.exe."""
    dlls = sorted(cudart_dir.glob("*.dll"))
    if not dlls:
        sys.exit(f"No CUDA runtime DLLs found in {cudart_dir}; cannot prepare the build.")
    print(f"Copying CUDA runtime DLLs -> {llama_dir.name}/")
    for dll in dlls:
        shutil.copy2(dll, llama_dir / dll.name)
        print(f"  {dll.name}")
    return len(dlls)


def remove_artifacts(zip_paths, cudart_dir):
    """Delete the now-merged cudart folder and the downloaded archives."""
    if cudart_dir is not None:
        shutil.rmtree(cudart_dir)
        print(f"Removed {cudart_dir.name}/")
    for zip_path in zip_paths:
        zip_path.unlink(missing_ok=True)
        print(f"Removed {zip_path.name}")


def copy_build(src, dst):
    """Copy the prepared build folder into the destination folder, keeping its versioned name."""
    dst.mkdir(parents=True, exist_ok=True)
    target = dst / src.name
    print(f"Copying build -> {target.resolve()}/")
    shutil.copytree(src, target, dirs_exist_ok=True)
    return target


def set_windows_env_var(name, value):
    """Persist the value to the Windows user environment and expose it now."""
    if os.name != "nt":
        print(f"⚠️ {name} was not set: this is not a Windows session.")
        return
    if len(value) > 1024:
        sys.exit(f"{name} value is longer than 1024 characters; setx cannot store it.")
    try:
        subprocess.run(["setx", name, value], check=True, capture_output=True, text=True)
    except FileNotFoundError:
        sys.exit("setx.exe was not found; cannot set the environment variable.")
    except subprocess.CalledProcessError as e:
        detail = (e.stderr or e.stdout or "").strip()
        sys.exit(f"Failed to set {name}={value}: {detail}")
    os.environ[name] = value
    print(f"✔️ {name}={value}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument(
        "install_dir",
        nargs="?",
        help="destination folder where the versioned llama.cpp build is copied (created if missing)",
    )
    ap.add_argument("--dest", default=DEFAULT_DEST, help=f"download folder (default: {DEFAULT_DEST})")
    ap.add_argument("--dry-run", action="store_true", help="show what would be downloaded and exit")
    args = ap.parse_args()

    tag, assets = get_latest_release()
    print(f"**Latest release:** {tag}")
    for a in assets:
        print(f"  {a['name']}\n    {a['browser_download_url']}")
    if args.dry_run:
        return

    dest = Path(args.dest)
    dest.mkdir(parents=True, exist_ok=True)
    print(f"**Downloading to:** {dest.resolve()}")
    main_dir = None
    cudart_dir = None
    zip_paths = []
    for a in assets:
        zip_path = download(a, dest)
        zip_paths.append(zip_path)
        folder = extract_zip(zip_path)
        if a["name"].startswith("cudart-"):
            cudart_dir = folder
        else:
            main_dir = folder

    if main_dir is None:
        sys.exit("No llama.cpp Windows build was downloaded.")
    if cudart_dir is not None:
        copy_cuda_dlls(cudart_dir, main_dir)
    else:
        print("Warning: no cudart archive found; CUDA runtime DLLs were not copied.")
    remove_artifacts(zip_paths, cudart_dir)

    print(f"✔️ Prepared {main_dir.name}/")

    if not args.install_dir:
        sys.exit("No destination folder given; run: python UpdateLlamaCpp.py <destination>")
    install_dir = Path(args.install_dir)
    installed_dir = copy_build(main_dir, install_dir)
    print(f"✔️ Installed to {installed_dir.resolve()}/")
    set_windows_env_var(LLAMACPP_ENV, str(installed_dir.resolve()))

if __name__ == "__main__":
    main()
