#!/usr/bin/env bash
# Copyright The Zephyr Project Contributors
# SPDX-License-Identifier: Apache-2.0
#
# Layer 3 test run on a real CK-RA6M5. Builds, flashes and checks every
# hardware test with twister, one image at a time, over the J-Link OB and the
# console serial port.
#
# Usage (from anywhere, on Linux or Git Bash on Windows):
#   ./ck-ra6m5-zephyr/scripts/hw_test.sh -p /dev/ttyACM0
#   ./ck-ra6m5-zephyr/scripts/hw_test.sh -p COM5 --loopback   # PMOD2 pin 9 <-> pin 10 wired
#   ./ck-ra6m5-zephyr/scripts/hw_test.sh -p COM5 --only i2c   # one group

set -euo pipefail

PORT=""
ONLY="all"
LOOPBACK=0
JLINK_DIR=""

usage() {
	cat <<'EOF'
Usage: hw_test.sh -p <port> [-o <group>] [-l] [-j <jlink_dir>]

Options:
  -p, --port <port>       Console serial port (e.g. /dev/ttyACM0 or COM5)
  -o, --only <group>      Run one group: all, console, driver, i2c, ob1203,
                          flash, gpio, sample (default: all)
  -l, --loopback          Include the gpio loopback group (PMOD2 pin 9 <-> 10)
  -j, --jlink-dir <dir>   Directory containing JLinkExe / JLink.exe
  -h, --help              Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	-p|--port)
		PORT="${2:-}"
		shift 2
		;;
	-o|--only)
		ONLY="${2:-}"
		shift 2
		;;
	-l|--loopback)
		LOOPBACK=1
		shift
		;;
	-j|--jlink-dir)
		JLINK_DIR="${2:-}"
		shift 2
		;;
	-h|--help)
		usage
		exit 0
		;;
	*)
		echo "Unknown option: $1" >&2
		usage >&2
		exit 2
		;;
	esac
done

if [[ -z "$PORT" ]]; then
	echo "Error: serial port is required (-p /dev/ttyACM0 or -p COM5)" >&2
	usage >&2
	exit 2
fi

case "$ONLY" in
all|console|driver|i2c|ob1203|flash|gpio|sample) ;;
*)
	echo "Error: invalid group '$ONLY'" >&2
	usage >&2
	exit 2
	;;
esac

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOP="$(dirname "$REPO")"
ZEPHYR="$TOP/deps/zephyr"
OVERLAYS="$REPO/tests/boards/ck_ra6m5/overlays"
OUT_ROOT="$TOP/build/hw"
STAMP="$(date +%Y%m%d-%H%M%S)"

to_native_path() {
	if command -v cygpath >/dev/null 2>&1; then
		cygpath -m "$1"
	else
		printf '%s\n' "$1"
	fi
}

find_jlink() {
	if [[ -n "$JLINK_DIR" ]]; then
		if [[ -x "$JLINK_DIR/JLinkExe" || -f "$JLINK_DIR/JLink.exe" ]]; then
			export PATH="$JLINK_DIR:$PATH"
			return 0
		fi
		echo "Error: J-Link not found in $JLINK_DIR" >&2
		return 1
	fi

	if command -v JLinkExe >/dev/null 2>&1 || command -v JLink.exe >/dev/null 2>&1; then
		return 0
	fi

	local candidate
	for candidate in /opt/SEGGER/JLink* "/c/Program Files/SEGGER"/JLink*; do
		if [[ -d "$candidate" && ( -x "$candidate/JLinkExe" || -f "$candidate/JLink.exe" ) ]]; then
			export PATH="$candidate:$PATH"
			return 0
		fi
	done

	echo "Error: JLinkExe / JLink.exe not found in PATH or default SEGGER directories (pass -j)" >&2
	return 1
}

find_jlink

GROUPS=()
if [[ "$ONLY" != "all" ]]; then
	GROUPS=("$ONLY")
else
	GROUPS=(console driver i2c ob1203 flash sample)
	if [[ "$LOOPBACK" -eq 1 ]]; then
		GROUPS+=(gpio)
	else
		echo "gpio group skipped: wire PMOD2 (J5) pin 9 to pin 10 and pass --loopback"
	fi
fi

OVERLAY_GPIO="$(to_native_path "$OVERLAYS")/gpio_loopback.overlay"

declare -a SUMMARY_LINES=()
OVERALL_RC=0

run_group() {
	local name="$1"
	local out="$OUT_ROOT/$STAMP/$name"
	local -a tw_args=(
		twister -p ck_ra6m5 --device-testing --device-serial "$PORT"
		--device-flash-timeout 120 -O "$out" --inline-logs
	)

	case "$name" in
	console)
		tw_args+=(-T "$ZEPHYR/samples/hello_world")
		;;
	driver)
		tw_args+=(-T "$REPO/tests/unit/ob1203_conv" -T "$REPO/tests/drivers/sensor/ob1203")
		;;
	i2c)
		tw_args+=(-T "$REPO/tests/boards/ck_ra6m5/i2c_bus")
		;;
	ob1203)
		tw_args+=(-T "$REPO/tests/boards/ck_ra6m5/ob1203")
		;;
	flash)
		tw_args+=(-T "$ZEPHYR/tests/drivers/flash/common")
		;;
	gpio)
		tw_args+=(-T "$ZEPHYR/tests/drivers/gpio/gpio_basic_api"
			  -x "EXTRA_DTC_OVERLAY_FILE=$OVERLAY_GPIO"
			  --fixture gpio_loopback)
		;;
	sample)
		tw_args+=(-T "$REPO/samples/ob1203")
		;;
	esac

	printf '\n--- %s ---\n' "$name"
	local rc=0
	(cd "$TOP" && west "${tw_args[@]}") || rc=$?

	local status="PASS"
	if [[ "$rc" -ne 0 ]]; then
		status="FAIL"
		OVERALL_RC=1
	fi
	SUMMARY_LINES+=("$(printf '%-10s %-6s %s' "$name" "$status" "$out/twister.json")")
}

for group in "${GROUPS[@]}"; do
	run_group "$group"
done

printf '\nSummary (%s)\n' "$STAMP"
printf '%-10s %-6s %s\n' "Group" "Result" "Report"
printf '%-10s %-6s %s\n' "-----" "------" "------"
for line in "${SUMMARY_LINES[@]}"; do
	printf '%s\n' "$line"
done
printf 'Logs: %s/%s/<group>/ck_ra6m5_*/.../handler.log\n' "$OUT_ROOT" "$STAMP"

exit "$OVERALL_RC"
