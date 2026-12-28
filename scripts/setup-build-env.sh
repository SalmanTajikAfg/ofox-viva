#!/usr/bin/env bash
#
# Prepare an Ubuntu 22.04/24.04 build environment and sync OrangeFox fox_12.1
# sources for Redmi Note 11 Pro 4G (viva, Android 13 / HyperOS 1.0).
#
# Disk: 45 GB+ free for the fox_12.1 source tree (source alone; more for ccache).
# RAM:  16 GB recommended (12 GB swap helps on smaller machines / CI runners).

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEFAULT_FOX_ROOT="$REPO_ROOT/fox_12.1"
SYNC_URL="https://gitlab.com/OrangeFox/sync.git"
FOX_BRANCH="12.1"
REPO_TOOL_URL="https://storage.googleapis.com/git-repo-downloads/repo"

DO_DEPS=1
DO_SYNC=1
FOX_ROOT="$DEFAULT_FOX_ROOT"

usage() {
    cat <<EOF
Usage: $(basename "${BASH_SOURCE[0]}") [options]

Options:
  --deps-only           Only install build dependencies / repo / ccache.
  --sync-only           Only sync the fox_12.1 sources.
  --skip-sync           Only install dependencies (same as --deps-only).
  --path DIR            Absolute path for the synced OrangeFox source tree
                        (default: $DEFAULT_FOX_ROOT)
  -h, --help            Show this help.

Requirements: Ubuntu 22.04 or 24.04, 45 GB+ free disk, 16 GB RAM recommended.
Do NOT run the sync as root.
EOF
}

log() { printf '[setup-build-env] %s\n' "$*"; }
die() { printf '[setup-build-env] ERROR: %s\n' "$*" >&2; exit 1; }

install_deps() {
    if ! command -v apt-get >/dev/null 2>&1; then
        die "apt-get not found; install dependencies manually for your distro."
    fi

    log "Checking available disk space and memory..."
    df -h "$REPO_ROOT" || true
    free -h || true

    log "Installing Ubuntu build dependencies..."
    export DEBIAN_FRONTEND=noninteractive
    sudo apt-get update -y
    sudo apt-get install -y --no-install-recommends \
        bc \
        bison \
        build-essential \
        ccache \
        curl \
        flex \
        fontconfig \
        git-core \
        gnupg \
        imagemagick \
        lib32ncurses5-dev \
        lib32z1-dev \
        libgl1-mesa-dev \
        libncurses5-dev \
        libxml2-utils \
        lz4 \
        lzma \
        openssh-client \
        python3 \
        python3-pip \
        rsync \
        schedtool \
        unzip \
        xsltproc \
        xz-utils \
        zip \
        zlib1g-dev

    if ! sudo apt-get install -y --no-install-recommends openjdk-11-jdk; then
        log "openjdk-11-jdk unavailable (Ubuntu 24.04); falling back to openjdk-17-jdk"
        sudo apt-get install -y --no-install-recommends openjdk-17-jdk
    fi

    if [ -x /usr/local/bin/repo ]; then
        log "repo tool already installed at /usr/local/bin/repo"
    else
        log "Installing repo tool from Google..."
        REPO_TMP="$(mktemp)"
        curl -fL --retry 3 "$REPO_TOOL_URL" -o "$REPO_TMP"
        sudo install -m 0755 "$REPO_TMP" /usr/local/bin/repo
        rm -f "$REPO_TMP"
    fi

    if [ -z "$(git config --global user.name || true)" ]; then
        git config --global user.name "OrangeFox Builder"
    fi
    if [ -z "$(git config --global user.email || true)" ]; then
        git config --global user.email "builder@localhost"
    fi

    ccache -M 20G >/dev/null 2>&1 || true
    log "Dependencies installed."
}

sync_sources() {
    [ -d "$FOX_ROOT/.repo" ] && { log "Already synced: $FOX_ROOT"; return 0; }

    case "$FOX_ROOT" in
        /*) ;;
        *) die "--path must be an absolute path: $FOX_ROOT" ;;
    esac

    [ "$(id -u)" -eq 0 ] && die "Do not run repo sync as root."

    local sync_dir
    sync_dir="$(dirname "$FOX_ROOT")/ofox-sync"
    if [ ! -d "$sync_dir/.git" ]; then
        log "Cloning OrangeFox sync tools -> $sync_dir"
        mkdir -p "$(dirname "$sync_dir")"
        git clone --depth 1 "$SYNC_URL" "$sync_dir"
    else
        git -C "$sync_dir" pull --ff-only
    fi

    log "Syncing OrangeFox fox_$FOX_BRANCH into $FOX_ROOT (this can take hours)..."
    mkdir -p "$FOX_ROOT"
    (cd "$sync_dir" && bash ./orangefox_sync.sh --branch "$FOX_BRANCH" --path "$FOX_ROOT")
    log "Sources synced into $FOX_ROOT"
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --deps-only|--skip-sync) DO_SYNC=0 ;;
        --sync-only) DO_DEPS=0 ;;
        --path)
            [ "$#" -ge 2 ] || die "--path requires a directory"
            FOX_ROOT="$2"
            shift
            ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $1" ;;
    esac
    shift
done

if [ "$DO_DEPS" -eq 1 ]; then
    install_deps
fi
if [ "$DO_SYNC" -eq 1 ]; then
    sync_sources
fi

log "Done. Next: ./scripts/build.sh --fox-root '$FOX_ROOT'"
