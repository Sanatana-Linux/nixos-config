#!/usr/bin/env bash
# tails — throwaway Tails VM on Incus.
#
# The instance is created --ephemeral, so Incus destroys it the moment it
# stops: there is no disk left to boot from next time, and the next `up`
# builds a clean machine from the ISO again. Nothing autostarts.
#
# Config comes from the Nix module (TAILS_ISO / TAILS_NAME / TAILS_CPUS /
# TAILS_MEMORY / TAILS_PROFILE), so editing this file is never necessary.

set -euo pipefail

name=${TAILS_NAME:-tails}
iso=${TAILS_ISO:-/var/lib/incus/iso/tails.iso}
cpus=${TAILS_CPUS:-2}
memory=${TAILS_MEMORY:-4GiB}
profile=${TAILS_PROFILE:-default}

die() {
	printf 'tails: %s\n' "$*" >&2
	exit 1
}

exists() { incus info "$name" >/dev/null 2>&1; }

create() {
	[[ -r $iso ]] || die "no ISO at $iso
Download a Tails image and put it there, e.g.
  ax https://tails.net/install/download/ --outline      # find the current .img
  sudo install -o root -g root -m 0644 tails.img '$iso'
Verify its signature before booting it."
	incus init "$name" --vm --empty --ephemeral -p "$profile"
	incus config set "$name" limits.cpu "$cpus"
	incus config set "$name" limits.memory "$memory"
	incus config device add "$name" iso disk source="$iso" boot.priority=10
}

up() {
	local console=0 arg
	for arg in "$@"; do
		case $arg in
		--console | -c) console=1 ;;
		-*)
			usage
			exit 2
			;;
		*) iso=$arg ;;
		esac
	done

	if exists; then
		incus start "$name" 2>/dev/null || true
	else
		create
		incus start "$name"
	fi
	printf 'tails: running from %s (ephemeral — stopping it wipes the machine)\n' "$iso"
	if [[ $console == 1 ]]; then
		incus console --type=vga "$name"
	fi
}

down() {
	if ! exists; then
		printf 'tails: nothing to stop\n'
		return 0
	fi
	incus stop "$name" --force
	# Incus removes ephemeral instances on stop; wait for the name to free up
	# so an immediate `tails up` does not race the deletion.
	for _ in $(seq 1 30); do
		exists || break
		sleep 1
	done
	printf 'tails: destroyed\n'
}

status() {
	if exists; then
		incus info "$name" | sed -n '1,6p'
	else
		printf 'tails: not running\n'
	fi
}

usage() {
	cat <<'EOF'
usage: tails <command>

  up [ISO] [--console|-c]
                    create if needed, start, optionally attach the VGA
                    console. ISO overrides the configured image path, so a
                    freshly downloaded Tails can be used without regenerating
                    the system.
  down              force-stop; the ephemeral instance is destroyed
  console           attach to the running VM's VGA console
  status            show the instance state
  iso               print the configured ISO path

Tails never persists and never autostarts. `down` is a wipe.
EOF
}

case ${1:-up} in
up)
	shift || true
	up "$@"
	;;
down) down ;;
console) incus console --type=vga "$name" ;;
status) status ;;
iso) printf '%s\n' "$iso" ;;
help | -h | --help) usage ;;
*)
	usage
	exit 2
	;;
esac
