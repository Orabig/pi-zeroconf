#!/usr/bin/env bash
# Deploy pi-zeroconf from this PC to the Raspberry Pis (ansible, repo ../raspberry)
#
# Usage : ./deploy.sh [ansible-playbook options]
#   ./deploy.sh                       deploy to all Pis of the [pi_zeroconf] group
#   ./deploy.sh --check               dry run, shows the differences
#   ./deploy.sh --tags temperature    only the temperature service (or: reconnect, netdata, web)
#   ./deploy.sh --limit fire.home     only one Pi
#
# Files are copied from this working copy (no need to commit, nor git on the Pi).
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
ANSIBLE_DIR="${ANSIBLE_DIR:-$SRC/../raspberry}"
# ansible-core 2.16: fire runs Raspbian buster (python 3.7)
IMAGE="${IMAGE:-ansible-legacy}"

[ -f "$ANSIBLE_DIR/pi-zeroconf.yml" ] || { echo "Ansible repo not found: $ANSIBLE_DIR" >&2; exit 1; }
ANSIBLE_DIR="$(cd "$ANSIBLE_DIR" && pwd)"

TTY=(); [ -t 1 ] && TTY=(-t)

docker run --rm "${TTY[@]}" \
  -v "$ANSIBLE_DIR:/ansible" \
  -v "$SRC:/pi-zeroconf:ro" \
  -v "${HOME}/.ssh:/root/.ssh-host:ro" \
  -w /ansible \
  --network host \
  --entrypoint bash \
  "$IMAGE" -c 'source /ansible/ssh-setup.sh && ansible-playbook -i hosts.ini pi-zeroconf.yml -D "$@"' deploy "$@"
