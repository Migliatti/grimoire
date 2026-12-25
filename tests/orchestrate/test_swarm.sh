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
addt a --check contains:right >/dev/null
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
addt a --check max-lines:9 --no-review >/dev/null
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

fresh "empty heartbeat file is not stale"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; : > "$R/peers/p1"
o=$(sw claim "$R" p2); has "$o" "WAIT"

fresh "fresh leftover lock is respected, old one is removed"
addt a >/dev/null
mkdir "$R/.lock"; date +%s > "$R/.lock/at"
( sleep 2; rm -rf "$R/.lock" ) &
o=$(sw claim "$R" p1); hasnt "$o" "stale lock"; has "$o" "ID: a"
wait
T="old lock is removed"; mkdir "$R/.lock"; echo 0 > "$R/.lock/at"
o=$(sw claim "$R" p2); has "$o" "stale lock"; has "$o" "WAIT"

fresh "repeated check failures block the task"
addt a --check contains:never >/dev/null
addt b --after a >/dev/null
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
for i in 1 2 3; do o=$(sw done "$R" p1 a); has "$o" "check failed"; done
o=$(sw done "$R" p1 a); has "$o" "BLOCKED"
o=$(sw status "$R"); has "$o" "blocked=2"

fresh "only listed checks are accepted"
for c in "touch $D/pwned" 'true' '' 'nonempty' 'max-lines:' 'max-lines:0' 'max-lines:00' 'max-lines:x' 'max-lines:1;true' 'max-lines:-1' 'contains:' 'max-lines:1 ' 'run:true'; do
  o=$(sw add "$R" a "$D/a.out" --spec "$SP" --check "$c" t); rcn $? "$c $o"; has "$o" "must be max-lines"
done

fresh "check text is never executed"
printf '%s\n' '$(touch pwned) `touch pwned`; touch pwned' > "$D/a.out"
addt a --check 'contains:$(touch pwned) `touch pwned`; touch pwned' >/dev/null
sw claim "$R" p1 >/dev/null
o=$(sw done "$R" p1 a); rc0 $? "$o"
[ ! -e "$R/pwned" ] && [ ! -e pwned ] && ok || ko "check text ran"

fresh "a command stored in an old or edited queue is not executed"
addt a --check max-lines:9 >/dev/null
sed "s|^check=.*|check=touch $D/pwned|" "$R/queue/a.task" > "$D/t" && mv "$D/t" "$R/queue/a.task"
sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
o=$(sw done "$R" p1 a); rcn $? "$o"; has "$o" "check failed"
[ ! -e "$D/pwned" ] && ok || ko "stored command ran"

fresh "a tampered number is not executed"
bad="a[\$(touch $D/pwned)]"
clean_run() { [ ! -e "$D/pwned" ] && ok || ko "tampered $1 ran in $s"; rm -f "$D/pwned"; }
for s in "${TESTSH:-sh}" ksh; do
  command -v "$s" >/dev/null || continue
  for k in rejections checkfails; do
    rm -rf "$R"; sw init "$R" >/dev/null
    addt a --check contains:never >/dev/null
    sw claim "$R" p1 >/dev/null; echo x > "$D/a.out"
    { grep -v "^$k=" "$R/queue/a.task"; printf '%s=%s\n' "$k" "$bad"; } > "$D/t" && mv "$D/t" "$R/queue/a.task"
    o=$("$s" "$S" done "$R" p1 a 2>&1); has "$o" "check failed"
    clean_run "$k"
  done
  for k in round rejections; do
    rm -rf "$R"; sw init "$R" >/dev/null; addt a >/dev/null
    sw claim "$R" p1 >/dev/null; sw done "$R" p1 a >/dev/null; sw claim "$R" p2 >/dev/null
    { grep -v "^$k=" "$R/queue/a.task"; printf '%s=%s\n' "$k" "$bad"; } > "$D/t" && mv "$D/t" "$R/queue/a.task"
    o=$("$s" "$S" reject "$R" p2 review-a why 2>&1); has "$o" "reopened"
    clean_run "$k on reject"
  done
  printf '%s\n' "$bad" > "$R/peers/p1"; "$s" "$S" claim "$R" p2 >/dev/null 2>&1
  clean_run heartbeat
  mkdir "$R/.lock"; printf '%s\n' "$bad" > "$R/.lock/at"; ( sleep 4; rm -rf "$R/.lock" ) &
  "$s" "$S" claim "$R" p1 >/dev/null 2>&1; wait
  clean_run "lock time"
done

fresh "max-lines counts an unterminated last line"
addt a --check max-lines:2 >/dev/null
sw claim "$R" p1 >/dev/null; printf '1\n2\n3' > "$D/a.out"
o=$(sw done "$R" p1 a); rcn $? "$o"; has "$o" "3 lines"
printf '1\n2' > "$D/a.out"; o=$(sw done "$R" p1 a); rc0 $? "$o"

fresh "contains matches literally"
addt a --check 'contains:-e a.*b' >/dev/null
sw claim "$R" p1 >/dev/null; echo '-e axxb' > "$D/a.out"
o=$(sw done "$R" p1 a); rcn $? "$o"
echo 'x -e a.*b' > "$D/a.out"; o=$(sw done "$R" p1 a); rc0 $? "$o"

fresh "multi-line check refused"
o=$(sw add "$R" a "$D/a.out" --spec "$SP" --check "$(printf 'contains:a\nb')" t); rcn $? "$o"; has "$o" "one line"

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
addt a --check max-lines:9 --no-review >/dev/null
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

fresh "restoring the submitted file after an outside overwrite is accepted"
addt a >/dev/null
sw claim "$R" p1 >/dev/null; echo good > "$D/a.out"; sw done "$R" p1 a >/dev/null
sw claim "$R" p2 >/dev/null; echo BAD > "$D/a.out"; sw reject "$R" p2 review-a "changed after done" >/dev/null
sw claim "$R" p1 >/dev/null; echo good > "$D/a.out"
o=$(sw done "$R" p1 a); rc0 $? "$o"

fresh "ask threshold is 2.5M"
if grep -q '"$_gx" -le 2500000 ' "$S"; then ok; else ko "$(grep -n '"$_gx" -le' "$S")"; fi

fresh "a line break in out_path or --after cannot change the task"
o=$(sw add "$R" a "$D/a.out
state=approved" --spec "$SP" t); rcn $? "$o"; has "$o" "one line"
addt b >/dev/null; addt c >/dev/null
addt d --after "b
c" >/dev/null
o=$(sw status "$R"); has "$o" "waiting for b c"

rm -rf "$BASE"
printf 'passed=%s failed=%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
