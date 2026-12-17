#!/bin/bash
# runbanbot container entrypoint. Guarantees that user work survives container re-creation:
#  - refuses to run when /ban/strats or /ban/data is not a host mount (data would land in the container layer)
#  - seeds ./strats from the image only when it is empty
#  - recompiles ./strats into /ban/data/bin/bot on every start (go cache makes it quick), so edited
#    strategies are live after `docker compose restart banbot`; a failed build keeps the previous binary
set -uo pipefail
STRATS="${BanStratDir:-/ban/strats}"
DATA="${BanDataDir:-/ban/data}"
SEED="${RUNBANBOT_SEED:-/ban/strats_init}"
IMG_BOT="${RUNBANBOT_IMG_BOT:-/ban/bot}"
BIN="$DATA/bin/bot"
log() { echo "[runbanbot] $*" >&2; }

is_mount() { grep -qs " $(readlink -f "$1") " /proc/self/mountinfo; }
if [ "${BANBOT_ALLOW_UNMOUNTED:-0}" != 1 ]; then
  for d in "$STRATS" "$DATA"; do
    if ! is_mount "$d"; then
      log "ERROR: $d is not a host bind mount, so everything written there would be lost when the container is re-created."
      log "Restore the volumes of docker-compose.yml (./strats:/ban/strats and ./data:/ban/data), or set BANBOT_ALLOW_UNMOUNTED=1 to force."
      exit 1
    fi
  done
fi

git config --global --add safe.directory '*' 2>/dev/null || true
mkdir -p "$DATA/bin"

seeded=0
if [ -z "$(ls -A "$STRATS" 2>/dev/null)" ]; then
  if [ ! -d "$SEED" ]; then log "ERROR: $STRATS is empty and the image has no seed project at $SEED"; exit 1; fi
  log "strategy dir is empty: copying the default strategy project"
  cp -a "$SEED"/. "$STRATS"/ || exit 1
  seeded=1
fi

if [ "$seeded" = 1 ] && [ ! -x "$BIN" ] && [ -x "$IMG_BOT" ]; then
  cp "$IMG_BOT" "$BIN"   # identical source: skip the first compile
else
  log "building strategies (log: $DATA/bin/build.log)"
  if (cd "$STRATS" && go build -o "$BIN.new" . >"$DATA/bin/build.log" 2>&1); then
    mv -f "$BIN.new" "$BIN"
  else
    rm -f "$BIN.new"
    log "BUILD FAILED, output follows"; cat "$DATA/bin/build.log" >&2
    if [ -x "$BIN" ]; then
      log "keeping the previously built binary; fix the source in $STRATS and restart"
    elif [ -x "$IMG_BOT" ]; then
      log "no earlier build: falling back to the image's default binary (your strategies are NOT loaded)"
      cp "$IMG_BOT" "$BIN"
    else
      exit 1
    fi
  fi
fi

if [ ! -f "$DATA/config.yml" ] && [ ! -f "$DATA/config.local.yml" ]; then
  log "initializing configuration"
  "$BIN" init || exit 1
fi

if [ -n "${QDB_HOST:-}" ]; then
  for _ in $(seq 1 90); do
    (exec 3<>"/dev/tcp/$QDB_HOST/8812") 2>/dev/null && break
    sleep 1
  done
fi

exec "$BIN" "$@"
