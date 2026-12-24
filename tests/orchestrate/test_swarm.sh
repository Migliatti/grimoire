#!/bin/sh
# Behaviour tests for swarm.sh. Usage: sh test.sh   (exit 0 = all passed)
S="$(cd "$(dirname "$0")/../../skills/orchestrate/scripts" && pwd)/swarm.sh"
BASE="${TMPDIR:-/tmp}"
BASE="${BASE%/}/swarm-test.$$" # macOS TMPDIR ends with a slash
export SWARM_WAIT=0 SWARM_POLL=1
PASS=0
FAIL=0
N=0

sw() { ${TESTSH:-sh} "$S" "$@" 2>&1; }

ok() { PASS=$((PASS + 1)); }
ko() { FAIL=$((FAIL + 1)); printf 'FAIL [%s] %s\n' "$T" "$1"; }
has() { case "$1" in *"$2"*) ok ;; *) ko "expected '$2' in: $(printf '%s' "$1" | tr '\n' '|')" ;; esac; }
hasnt() { case "$1" in *"$2"*) ko "did not expect '$2' in: $(printf '%s' "$1" | tr '\n' '|')" ;; *) ok ;; esac; }
rc0() { if [ "$1" -eq 0 ]; then ok; else ko "expected success: $2"; fi; }
rcn() { if [ "$1" -ne 0 ]; then ok; else ko "expected failure: $2"; fi; }

# fresh <name>: new run dir in $R with a spec file $SP
fresh() {
  T=$1
  N=$((N + 1))
  D="$BASE/$N"
  mkdir -p "$D"
  R="$D/run"
  sw init "$R" >/dev/null
  printf 'GOAL-TEXT\n' > "$R/goal.md"
  SP="$D/spec.md"
  printf '## Objective\nwrite it\n## Accept\n- SPEC-ITEM one line\n' > "$SP"
}
addt() { _i=$1; shift; sw add "$R" "$_i" "$D/$_i.out" --spec "$SP" "$@" "task $_i"; }

fresh "add needs a spec"
o=$(sw add "$R" a "$D/a.out" tarefa); rcn $? "$o"; has "$o" "--spec"

fresh "spec needs Objective and an Accept item"
printf 'just text\n' > "$D/bad.md"
o=$(sw add "$R" a "$D/a.out" --spec "$D/bad.md" t); rcn $? "$o"; has "$o" "## Accept"
printf '## Objective\nx\n## Accept\n' > "$D/bad.md"
o=$(sw add "$R" a "$D/a.out" --spec "$D/bad.md" t); rcn $? "$o"

fresh "first claim shows goal and card shows spec"
addt a >/dev/null
o=$(sw claim "$R" p1); has "$o" "GOAL-TEXT"; has "$o" "SPEC-ITEM"; has "$o" "ID: a"
o=$(sw claim "$R" p1); hasnt "$o" "GOAL-TEXT"; has "$o" "ID: a"

fresh "done runs the check"
addt a --check 'grep -q right "$OUT"' >/dev/null
sw claim "$R" p1 >/dev/null
echo wrong > "$D/a.out"
o=$(sw done "$R" p1 a); rcn $? "$o"; has "$o" "check failed"
echo right > "$D/a.out"
o=$(sw done "$R" p1 a); rc0 $? "$o"; has "$o" "review-a"

fresh "fix round must change OUT, or dispute"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo v1 > "$D/a.out"; sw done "$R" p1 a >/dev/null
sw claim "$R" p2 >/dev/null; sw reject "$R" p2 review-a "bad line" >/dev/null
sw claim "$R" p1 >/dev/null
o=$(sw done "$R" p1 a); rcn $? "$o"; has "$o" "unchanged"
o=$(sw done "$R" p1 a "DISPUTE: line is right"); rc0 $? "$o"
o=$(sw claim "$R" p2); has "$o" "DISPUTE: line is right"

fresh "no-review needs a check"
o=$(sw add "$R" a "$D/a.out" --spec "$SP" --no-review t); rcn $? "$o"; has "$o" "--check"

fresh "no-review finishes on a passing check"
addt a --check 'test -s "$OUT"' --no-review >/dev/null
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
o=$(sw done "$R" p1 a); rc0 $? "$o"; has "$o" "NEXT: EMPTY"
o=$(sw status "$R"); has "$o" "approved=1"; hasnt "$o" "review-a"

fresh "after: dependent waits for approval"
addt a >/dev/null
addt b --after a >/dev/null
o=$(sw claim "$R" p1); has "$o" "ID: a"
o=$(sw claim "$R" p2); has "$o" "WAIT"; hasnt "$o" "ID: b"
echo x > "$D/a.out"; o=$(sw done "$R" p1 a); hasnt "$o" "ID: b"
sw claim "$R" p2 >/dev/null
o=$(sw approve "$R" p2 review-a); has "$o" "ID: b"; has "$o" "DEPENDS"; has "$o" "$D/a.out"

fresh "after: unknown dependency refused"
o=$(addt b --after zzz); rcn $? "$o"

fresh "after: blocked dependency blocks dependents"
addt a >/dev/null
addt b --after a >/dev/null
sw claim "$R" p1 >/dev/null
for i in 1 2 3; do
  sw claim "$R" p1 >/dev/null; echo "v$i" > "$D/a.out"; sw done "$R" p1 a >/dev/null
  sw claim "$R" p2 >/dev/null; sw reject "$R" p2 review-a "no $i" >/dev/null
done
o=$(sw claim "$R" p2); has "$o" "EMPTY"
o=$(sw status "$R"); has "$o" "blocked=2"

fresh "stale claim is taken over"
addt a >/dev/null
sw claim "$R" ghost >/dev/null
o=$(sw claim "$R" p2); has "$o" "WAIT"
echo 0 > "$R/peers/ghost"
o=$(sw claim "$R" p2); has "$o" "ID: a"
echo x > "$D/a.out"
o=$(sw done "$R" ghost a); rcn $? "$o"

fresh "stale reservation is taken over"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"; sw done "$R" p1 a >/dev/null
sw claim "$R" p2 >/dev/null; sw reject "$R" p2 review-a "bad" >/dev/null
o=$(sw claim "$R" p3); has "$o" "WAIT"
echo 0 > "$R/peers/p1"
o=$(sw claim "$R" p3); has "$o" "ID: a"

fresh "beat keeps a claim alive"
addt a >/dev/null
sw claim "$R" p1 >/dev/null
echo 0 > "$R/peers/p1"
o=$(sw beat "$R" p1); rc0 $? "$o"
o=$(sw claim "$R" p2); has "$o" "WAIT"

fresh "done, approve and reject return the next task"
addt a >/dev/null
addt b >/dev/null
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
o=$(sw done "$R" p1 a); has "$o" "NEXT:"; has "$o" "ID: b"
o=$(sw claim "$R" p2); has "$o" "ID: review-a"
echo x > "$D/b.out"; sw done "$R" p1 b >/dev/null
o=$(sw reject "$R" p2 review-a "bad"); has "$o" "ID: review-b"
o=$(sw approve "$R" p2 review-b); has "$o" "NEXT:"

fresh "author never reviews own work"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
o=$(sw done "$R" p1 a); hasnt "$o" "ID: review-a"
o=$(sw claim "$R" p1); has "$o" "WAIT"

fresh "old guards still hold"
addt a >/dev/null
o=$(sw add "$R" b "$D/a.out" --spec "$SP" t); rcn $? "$o"
o=$(sw add "$R" b rel.out --spec "$SP" t); rcn $? "$o"
o=$(sw add "$R" review-x "$D/x.out" --spec "$SP" t); rcn $? "$o"
o=$(sw post "$R" p1 "$(printf '%0301d' 0)"); rcn $? "$o"
o=$(sw claim "$R" '../x'); rcn $? "$o"

fresh "parallel claims never share a task"
for i in 1 2 3 4 5 6; do addt "t$i" >/dev/null; done
for i in 1 2 3 4 5 6; do ${TESTSH:-sh} "$S" claim "$R" "q$i" > "$D/c$i" 2>&1 & done
wait
T="parallel claims never share a task"
u=$(grep -h '^ID:' "$D"/c? | sort -u | wc -l | tr -d ' ')
if [ "$u" = 6 ]; then ok; else ko "expected 6 distinct ids, got $u"; fi

T="default wait fits the 5 minute cache"
w=$(sed -n 's/^WAIT_SECS=${SWARM_WAIT:-\([0-9]*\)}$/\1/p' "$S")
if [ -n "$w" ] && [ "$w" -ge 180 ] && [ "$w" -lt 300 ]; then ok; else ko "WAIT_SECS=$w"; fi

fresh "evicted peer that wrote nothing can still review"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo 0 > "$R/peers/p1"
sw claim "$R" p2 >/dev/null; echo x > "$D/a.out"; sw done "$R" p2 a >/dev/null
o=$(sw claim "$R" p1); has "$o" "ID: review-a"

fresh "evicted peer that wrote to OUT cannot review"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo partial > "$D/a.out"; echo 0 > "$R/peers/p1"
sw claim "$R" p2 >/dev/null; echo full > "$D/a.out"; sw done "$R" p2 a >/dev/null
o=$(sw claim "$R" p1); hasnt "$o" "ID: review-a"

fresh "approve refuses a file changed after done"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo good > "$D/a.out"; sw done "$R" p1 a >/dev/null
sw claim "$R" p2 >/dev/null; echo BAD > "$D/a.out"
o=$(sw approve "$R" p2 review-a); rcn $? "$o"; has "$o" "changed"
o=$(sw reject "$R" p2 review-a "changed after done"); rc0 $? "$o"

fresh "status flags a file changed after approval"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo good > "$D/a.out"; sw done "$R" p1 a >/dev/null
sw claim "$R" p2 >/dev/null; sw approve "$R" p2 review-a >/dev/null
o=$(sw status "$R"); hasnt "$o" "CHANGED"
echo BAD > "$D/a.out"; o=$(sw status "$R"); has "$o" "CHANGED"

fresh "a check that edits OUT is refused"
addt a --check 'echo extra >> "$OUT"' >/dev/null
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
o=$(sw done "$R" p1 a); rcn $? "$o"; has "$o" "changed while"

fresh "empty heartbeat file is not stale"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; : > "$R/peers/p1"
o=$(sw claim "$R" p2); has "$o" "WAIT"

fresh "slow check keeps the claim"
addt a --check 'sleep 4' >/dev/null
SWARM_LEASE=2; export SWARM_LEASE
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
( sh "$S" done "$R" p1 a > "$D/done.out" 2>&1 ) &
sleep 3
o=$(sw claim "$R" p2); has "$o" "WAIT"
wait
unset SWARM_LEASE
T="slow check keeps the claim"; has "$(cat "$D/done.out")" "review-a"

fresh "fresh leftover lock is respected, old one is removed"
addt a >/dev/null
mkdir "$R/.lock"; date +%s > "$R/.lock/at"
( sleep 2; rm -rf "$R/.lock" ) &
o=$(sw claim "$R" p1); hasnt "$o" "stale lock"; has "$o" "ID: a"
wait
T="old lock is removed"; mkdir "$R/.lock"; echo 0 > "$R/.lock/at"
o=$(sw claim "$R" p2); has "$o" "stale lock"; has "$o" "WAIT"

fresh "repeated check failures block the task"
addt a --check 'false' >/dev/null
addt b --after a >/dev/null
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
for i in 1 2 3; do o=$(sw done "$R" p1 a); has "$o" "check failed"; done
o=$(sw done "$R" p1 a); has "$o" "BLOCKED"
o=$(sw status "$R"); has "$o" "blocked=2"

fresh "multi-line check refused"
o=$(sw add "$R" a "$D/a.out" --spec "$SP" --check "$(printf 'true\nfalse')" t); rcn $? "$o"; has "$o" "one line"

fresh "dispute is kept even when OUT changed"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo v1 > "$D/a.out"; sw done "$R" p1 a >/dev/null
sw claim "$R" p2 >/dev/null; sw reject "$R" p2 review-a "f1 and f2" >/dev/null
sw claim "$R" p1 >/dev/null; echo v2 > "$D/a.out"; sw done "$R" p1 a "DISPUTE: f2 is wrong" >/dev/null
o=$(sw claim "$R" p2); has "$o" "DISPUTE: f2 is wrong"

fresh "protected paths, any case"
for p in "$R/dossier.md" "$R/state.md" "$R/Board.log" "$R/specs/a.md" "$R/Queue/a.task"; do
  o=$(sw add "$R" a "$p" --spec "$SP" t); rcn $? "$p $o"
done
addt a >/dev/null
o=$(sw add "$R" b "$D/A.out" --spec "$SP" t); rcn $? "$o"

fresh "no-review and check are visible on the board"
addt a --check 'true' --no-review >/dev/null
o=$(sw board "$R"); has "$o" "no-review"

fresh "release, review lease, task cap"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; o=$(sw release "$R" a); has "$o" "released a"
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"; sw done "$R" p1 a >/dev/null
sw claim "$R" p2 >/dev/null; echo 0 > "$R/peers/p2"
o=$(sw claim "$R" p3); has "$o" "ID: review-a"
for i in 2 3 4 5 6 7 8 9 10 11 12; do addt "t$i" >/dev/null; done
o=$(addt t13); rcn $? "$o"; has "$o" "12"

fresh "triage and estimate"
o=$(sw triage 0 low); has "$o" "LEVEL=0"
o=$(sw triage 1 high); has "$o" "LEVEL=1"
o=$(sw triage 2 low); has "$o" "LEVEL=2 PEERS=2"; has "$o" "EXTRA_TOKENS_ESTIMATE=850000"
o=$(sw triage 6 low); has "$o" "LEVEL=3 PEERS=4"
o=$(sw estimate 3); has "$o" "total_tokens=1050000"

fresh "a check that keeps editing OUT ends up blocked"
addt a --check 'echo z >> "$OUT"' >/dev/null
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
for i in 1 2 3 4; do o=$(sw done "$R" p1 a); done
has "$o" "BLOCKED"

fresh "restoring the submitted file after an outside overwrite is accepted"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo good > "$D/a.out"; sw done "$R" p1 a >/dev/null
sw claim "$R" p2 >/dev/null; echo BAD > "$D/a.out"; sw reject "$R" p2 review-a "changed after done" >/dev/null
sw claim "$R" p1 >/dev/null; echo good > "$D/a.out"
o=$(sw done "$R" p1 a); rc0 $? "$o"

fresh "killed check cannot hold a claim for long"
g=$(sed -n 's/^CHECK_GRACE=\([0-9]*\)$/\1/p' "$S"); if [ "${g:-0}" -le 900 ]; then ok; else ko "CHECK_GRACE=$g"; fi

fresh "ask threshold is 2.5M"
if grep -q '"$_gx" -le 2500000 ' "$S"; then ok; else ko "$(grep -n '"$_gx" -le' "$S")"; fi

rm -rf "$BASE"
printf 'passed=%s failed=%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
