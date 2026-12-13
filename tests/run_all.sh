#!/usr/bin/env bash
# Full headless regression (MASTER_PLAN_V2 P0-02, +TOOL-REGRESSION).
# Runs every tests/*_test.gd suite headless with dummy audio (no window, no sound), JOBS at a time,
# each with its own log under validation/regress/<time>/, then re-runs each failing suite once on its own
# (a suite that passes alone is marked FLAKY) and prints a summary table.
#
# Usage: tests/run_all.sh [-j JOBS] [-t TIMEOUT_SECONDS] [-g GODOT] [PATTERN]
#   PATTERN is a grep -E filter on the suite file name (default: every suite).
# Environment: GODOT (engine binary, default "godot"), JOBS (default 3), TIMEOUT (default 600).
# Exit code: 0 when no suite fails (flaky suites count as passing), 1 otherwise.
# On Windows run it from Git Bash with GODOT pointing at ..\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
JOBS="${JOBS:-3}"
TIMEOUT="${TIMEOUT:-600}"
while getopts "j:t:g:" opt; do
	case "$opt" in
		j) JOBS="$OPTARG" ;;
		t) TIMEOUT="$OPTARG" ;;
		g) GODOT="$OPTARG" ;;
		*) echo "usage: $0 [-j JOBS] [-t TIMEOUT] [-g GODOT] [PATTERN]"; exit 2 ;;
	esac
done
shift $((OPTIND - 1))
PATTERN="${1:-.}"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="validation/regress/$STAMP"
mkdir -p "$OUT"

run_one() {
	# $1 suite file name, $2 log path; prints "<exit> <checks> <failures> <script_errors> <seconds>"
	local suite="$1" log="$2" start end code checks fails errs
	start=$(date +%s)
	timeout "$TIMEOUT" "$GODOT" --headless --audio-driver Dummy --path . --script "res://tests/$suite" > "$log" 2>&1
	code=$?
	end=$(date +%s)
	# The suites print a last line like "NAME checks=12 failures=0" (some say "passed"/"failed").
	checks=$(grep -oE 'checks=[0-9]+' "$log" | tail -1 | cut -d= -f2)
	fails=$(grep -oE 'failures=[0-9]+' "$log" | tail -1 | cut -d= -f2)
	errs=$(grep -c 'SCRIPT ERROR' "$log")
	echo "$code ${checks:--} ${fails:--} $errs $((end - start))"
}
export -f run_one
export GODOT TIMEOUT

mapfile -t SUITES < <(ls tests/*_test.gd | xargs -n1 basename | grep -E "$PATTERN" | sort)
echo "Running ${#SUITES[@]} suites, $JOBS at a time, logs in $OUT"
printf '%s\n' "${SUITES[@]}" | xargs -P "$JOBS" -I{} bash -c 'r=$(run_one "{}" "'"$OUT"'/{}.log"); echo "{} $r" > "'"$OUT"'/{}.result"; echo "{} $r"' > /dev/null

FAILED=()
for suite in "${SUITES[@]}"; do
	read -r _ code checks fails errs secs < "$OUT/$suite.result"
	if [ "$code" != "0" ] || [ "$errs" != "0" ] || { [ "$fails" != "-" ] && [ "$fails" != "0" ]; }; then FAILED+=("$suite"); fi
done

declare -A STATUS
for suite in "${SUITES[@]}"; do STATUS[$suite]="pass"; done
for suite in "${FAILED[@]}"; do
	r=$(run_one "$suite" "$OUT/$suite.rerun.log")
	read -r code checks fails errs secs <<< "$r"
	if [ "$code" = "0" ] && [ "$errs" = "0" ] && { [ "$fails" = "-" ] || [ "$fails" = "0" ]; }; then STATUS[$suite]="FLAKY"; else STATUS[$suite]="FAIL"; fi
	echo "$suite $r" > "$OUT/$suite.rerun.result"
done

{
	printf '%-48s %-6s %8s %8s %6s %6s\n' "suite" "status" "checks" "failures" "errors" "secs"
	total_checks=0; total_fails=0; n_fail=0; n_flaky=0
	for suite in "${SUITES[@]}"; do
		read -r _ code checks fails errs secs < "$OUT/$suite.result"
		printf '%-48s %-6s %8s %8s %6s %6s\n' "$suite" "${STATUS[$suite]}" "$checks" "$fails" "$errs" "$secs"
		[ "$checks" != "-" ] && total_checks=$((total_checks + checks))
		[ "$fails" != "-" ] && total_fails=$((total_fails + fails))
		[ "${STATUS[$suite]}" = "FAIL" ] && n_fail=$((n_fail + 1))
		[ "${STATUS[$suite]}" = "FLAKY" ] && n_flaky=$((n_flaky + 1))
	done
	echo
	echo "suites=${#SUITES[@]} failed=$n_fail flaky=$n_flaky checks=$total_checks first-run-failures=$total_fails"
	if [ "$n_fail" -gt 0 ]; then echo "FAILED:"; for suite in "${SUITES[@]}"; do [ "${STATUS[$suite]}" = "FAIL" ] && echo "  $suite"; done; fi
	if [ "$n_flaky" -gt 0 ]; then echo "FLAKY (failed in parallel, passed alone):"; for suite in "${SUITES[@]}"; do [ "${STATUS[$suite]}" = "FLAKY" ] && echo "  $suite"; done; fi
} | tee "$OUT/summary.txt"
grep -q '^FAILED:' "$OUT/summary.txt" && exit 1
exit 0
