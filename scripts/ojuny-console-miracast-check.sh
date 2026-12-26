#!/usr/bin/env bash
set -euo pipefail

interface="${1:-${OJUNY_MIRACAST_INTERFACE:-}}"
if [ -z "$interface" ]; then
  echo "miracast: no interface configured" >&2
  exit 1
fi
if [ ! -d "/sys/class/net/$interface" ]; then
  echo "miracast: interface $interface does not exist" >&2
  exit 1
fi
if ! iw dev "$interface" info >/dev/null 2>&1; then
  echo "miracast: interface $interface is not a wireless interface" >&2
  exit 1
fi
if ! iw list 2>/dev/null | grep -qE 'P2P-(client|GO)'; then
  echo "miracast: adapter for $interface does not advertise Wi-Fi Direct P2P" >&2
  exit 1
fi
