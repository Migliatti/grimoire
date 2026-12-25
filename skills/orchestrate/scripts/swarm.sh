#!/bin/sh
# swarm.sh - shared-queue coordination for a passive agent swarm (POSIX sh; macOS and Linux).
#
# Usage: sh swarm.sh <command> <run_dir> [args]
#   init    <run>                              create the run layout (safe to repeat)
#   add     <run> <id> <out_path> --spec <file> [--check <check>] [--after <id,id>] [--no-review] <title...>
#   claim   <run> <peer>                       print your task (or your unfinished one), WAIT or EMPTY
#   done    <run> <peer> <id> [note...]        run the check, finish your work task, print NEXT
#   approve <run> <peer> <review-id> [note...] approve a review you claimed, print NEXT
#   reject  <run> <peer> <review-id> <why...>  reject a review you claimed, print NEXT
#   beat    <run> <peer>                       say you are still working (before a long step)
#   post    <run> <peer> <text...>             append one line to board.log (max 300 bytes)
#   board   <run>                              last 30 lines of board.log
#   status  <run>                              one line per task plus a summary line
#   release <run> <id>                         parent only: free the claim or reservation of a dead peer
#
# --spec is required: a file with "## Objective" and "## Accept" followed by "- " items.
# --check is max-lines:<n> (n > 0) or contains:<text>. done refuses an OUT that fails it.
# The text is only compared, never executed: this script must not run anything stored in the run dir.
# --no-review (needs --check) approves the task as soon as the check passes.
# --after keeps a task closed until those tasks are approved; a blocked one blocks it too.
# A peer silent for LEASE_SECS loses its claims and reservations to whoever claims next.
# A fix round is reserved for its last author, so other peers stay eligible to review it.
# A fix round must change OUT, unless the note starts with "DISPUTE:".
# done refuses an out_path that is missing or empty (use absolute out paths).
# post counts its limit in bytes (LC_ALL=C), so the limit is the same in every locale.
#
#   estimate <peers> [input_file...]           rough token estimate before spawning (no run dir)
#   triage <deliverables> <low|high> [file...] level, peers and estimate for a request (no run dir)
#
# Every state change runs under one lock (mkdir), so two claims never get the same task.
# Test-only env: SWARM_WAIT (seconds a claim waits, default 240, under the 5 minute prompt cache),
# SWARM_POLL (poll step, default 5), SWARM_LEASE (default 900).

MAX_WORK=12
MAX_REJECT=3
WAIT_SECS=${SWARM_WAIT:-240}
POLL_SECS=${SWARM_POLL:-5}
LEASE_SECS=${SWARM_LEASE:-900}
LOCK_STALE=30
MAX_CHECK_FAILS=4
RUN=""
LOCKED=0

die() {
  if [ "$LOCKED" = 1 ]; then
    rm -rf "$RUN/.lock" 2>/dev/null
    LOCKED=0
  fi
  printf 'swarm: %s\n' "$*" >&2
  exit 1
}

usage() {
  printf 'usage: sh swarm.sh init|add|claim|done|approve|reject|beat|post|board|status|release <run_dir> [args]\n       sh swarm.sh estimate <peers> [input_file...]\n' >&2
  exit 2
}

# A lock is held for milliseconds and stamped with its time. A lock older than
# LOCK_STALE seconds belongs to a dead holder; one stealer at a time removes it,
# re-reading the stamp so a live lock taken meanwhile is left alone. Signals
# (including SIGPIPE when a caller stops reading the output) release the lock.
lock() {
  _tries=0
  while ! mkdir "$RUN/.lock" 2>/dev/null; do
    _tries=$((_tries + 1))
    if [ $((_tries % 10)) -eq 0 ] && mkdir "$RUN/.lock.steal" 2>/dev/null; then
      _at=$(cat "$RUN/.lock/at" 2>/dev/null)
      _age=0
      [ -z "$_at" ] || _age=$(($(date +%s) - $(int "$_at")))
      if [ "$_age" -gt "$LOCK_STALE" ] || { [ -z "$_at" ] && [ "$_tries" -ge 150 ]; }; then
        rm -rf "$RUN/.lock"
        printf 'swarm: removed a stale lock\n' >&2
        _tries=0
      fi
      rmdir "$RUN/.lock.steal"
    elif [ "$_tries" -ge 300 ]; then
      rmdir "$RUN/.lock.steal" 2>/dev/null
      _tries=0
    fi
    sleep 0.2 2>/dev/null || sleep 1
  done
  date +%s > "$RUN/.lock/at"
  LOCKED=1
  trap 'unlock; exit 1' HUP INT TERM PIPE
}

unlock() {
  if [ "$LOCKED" = 1 ]; then
    rm -rf "$RUN/.lock" 2>/dev/null
    LOCKED=0
  fi
  trap - HUP INT TERM PIPE
}

# clean <text...>: one line, no tabs, trimmed
clean() {
  printf '%s' "$*" | tr '\r\n\t' '   ' | sed 's/^ *//; s/ *$//'
}

# getf <file> <key>: value of key=value line (empty if missing)
getf() {
  [ -f "$1" ] || return 0
  K="$2" awk 'index($0, ENVIRON["K"] "=") == 1 { print substr($0, length(ENVIRON["K"]) + 2); exit }' "$1"
}

# int <text>: the text if it is a plain number, else 0. Shell arithmetic can execute
# other text, so every number read from a file goes through here.
int() {
  case "$1" in
    ""|*[!0-9]*|??????????????*) echo 0 ;;
    *) printf '%s\n' "$1" | sed 's/^0*\(.\)/\1/' ;;
  esac
}

# valid_check <check>: 0 if it is on the closed list
valid_check() {
  case "$1" in
    contains:?*) return 0 ;;
    max-lines:*)
      case "${1#max-lines:}" in
        *[!0-9]*|??????????*) return 1 ;;
        *[1-9]*) return 0 ;;
        *) return 1 ;;
      esac ;;
    *) return 1 ;;
  esac
}

# run_check <check> <file>: 0 if the file passes, else says why
run_check() {
  valid_check "$1" || { printf 'unknown check'; return 1; }
  case "$1" in
    max-lines:*)
      _rlines=$(awk 'END { print NR }' < "$2")
      [ "$_rlines" -le "${1#max-lines:}" ] || { printf 'OUT has %s lines' "$_rlines"; return 1; } ;;
    contains:*)
      LC_ALL=C grep -qF -e "${1#contains:}" < "$2" || { printf 'OUT does not contain the text'; return 1; } ;;
  esac
}

# setf <file> <key> <value>: replace or add key=value (atomic rename)
setf() {
  _tmpf="$1.tmp.$$"
  K="$2" V="$3" awk '
    BEGIN { found = 0 }
    index($0, ENVIRON["K"] "=") == 1 { print ENVIRON["K"] "=" ENVIRON["V"]; found = 1; next }
    { print }
    END { if (!found) print ENVIRON["K"] "=" ENVIRON["V"] }
  ' "$1" > "$_tmpf" && mv "$_tmpf" "$1"
}

log() {
  printf '%s %s: %s\n' "$(date '+%H:%M:%S')" "$1" "$2" >> "$RUN/board.log"
}

check_peer() {
  case "$1" in
    ""|*[!A-Za-z0-9_-]*) die "invalid peer name '$1' (letters, digits, - and _ only)" ;;
  esac
}

check_chars() {
  case "$1" in
    ""|*[!a-z0-9-]*) die "invalid id '$1' (a-z, 0-9 and - only)" ;;
  esac
}

check_id() {
  check_chars "$1"
  case "$1" in
    review-*) die "ids starting with review- are reserved for review tasks" ;;
  esac
}

need_run() {
  [ -n "${1:-}" ] || usage
  [ -d "$1/queue" ] || die "not an initialised run dir: $1 (run init first)"
  RUN=$(cd "$1" && pwd)
}

# seen <peer>: heartbeat
seen() {
  mkdir -p "$RUN/peers"
  # write then rename, so a reader never sees an empty file
  date +%s > "$RUN/peers/.$1.$$" && mv "$RUN/peers/.$1.$$" "$RUN/peers/$1"
}

# is_stale <peer>: 0 if the peer has been silent longer than the lease
is_stale() {
  [ -f "$RUN/peers/$1" ] || return 0
  _last=$(cat "$RUN/peers/$1" 2>/dev/null)
  [ -n "$_last" ] || return 1
  [ $(($(date +%s) - $(int "$_last"))) -gt "$LEASE_SECS" ]
}

# expire: drop claims and reservations of silent peers (lock held)
expire() {
  for _xc in "$RUN"/claims/*; do
    [ -d "$_xc" ] || continue
    _xo=$(cat "$_xc/owner" 2>/dev/null)
    if is_stale "$_xo"; then
      drop_claim "$(basename "$_xc")"
      log swarm "lease expired: $(basename "$_xc") (was $_xo)"
    fi
  done
  for _xt in "$RUN"/queue/*.task; do
    [ -f "$_xt" ] || continue
    _xr=$(getf "$_xt" reserved)
    [ -n "$_xr" ] || continue
    [ "$(getf "$_xt" state)" = open ] || continue
    if is_stale "$_xr"; then
      setf "$_xt" reserved ""
      log swarm "reservation expired on $(basename "$_xt" .task) (was $_xr)"
    fi
  done
}

# deps <id>: dependency ids, space separated
deps() {
  getf "$RUN/queue/$1.task" after | tr ',' ' '
}

# block_dependents: a task whose dependency is blocked can never run (lock held)
block_dependents() {
  _changed=1
  while [ "$_changed" = 1 ]; do
    _changed=0
    for _bt in "$RUN"/queue/*.task; do
      [ -f "$_bt" ] || continue
      [ "$(getf "$_bt" state)" = open ] || continue
      _bid=$(basename "$_bt" .task)
      for _bd in $(deps "$_bid"); do
        if [ "$(getf "$RUN/queue/$_bd.task" state)" = blocked ]; then
          setf "$_bt" state blocked
          log swarm "$_bid BLOCKED: dependency $_bd is blocked"
          _changed=1
          break
        fi
      done
    done
  done
}

# ready <id>: 0 if every dependency is approved
ready() {
  for _rd in $(deps "$1"); do
    [ "$(getf "$RUN/queue/$_rd.task" state)" = approved ] || return 1
  done
  return 0
}

# claim_of <id>: owner peer of a claim, empty if unclaimed
claim_of() {
  if [ -d "$RUN/claims/$1" ]; then
    cat "$RUN/claims/$1/owner" 2>/dev/null
  fi
  return 0
}

owner_is() {
  [ "$(claim_of "$1")" = "$2" ]
}

# show_task <id>: the card a peer needs to work on the task
show_task() {
  _sid=$1
  _sf="$RUN/queue/$_sid.task"
  _stype=$(getf "$_sf" type)
  _sitem=$_sid
  printf 'ID: %s\n' "$_sid"
  printf 'TYPE: %s\n' "$_stype"
  if [ "$_stype" = review ]; then
    _sitem=$(getf "$_sf" item)
    printf 'ITEM: %s\n' "$_sitem"
  fi
  printf 'OUT: %s\n' "$(getf "$_sf" out)"
  printf 'ROUND: %s\n' "$(getf "$_sf" round)"
  printf 'TITLE: %s\n' "$(getf "$_sf" title)"
  _schk=$(getf "$RUN/queue/$_sitem.task" check)
  [ -z "$_schk" ] || printf 'CHECK: %s\n' "$_schk"
  for _sd in $(deps "$_sitem"); do
    printf 'DEPENDS: %s %s\n' "$_sd" "$(getf "$RUN/queue/$_sd.task" out)"
  done
  if [ -s "$RUN/queue/$_sitem.spec" ]; then
    printf 'SPEC:\n'
    sed 's/^/  /' "$RUN/queue/$_sitem.spec"
  fi
  if [ -s "$RUN/queue/$_sitem.findings" ]; then
    printf 'FINDINGS:\n'
    sed 's/^/- /' "$RUN/queue/$_sitem.findings"
  fi
}

# claim_it <id> <peer>: atomic claim (mkdir); a work claim adds the peer to its authors
# add_author <task id> <peer>
add_author() {
  _cauth=$(getf "$RUN/queue/$1.task" authors)
  case " $_cauth " in
    *" $2 "*) ;;
    *) setf "$RUN/queue/$1.task" authors "${_cauth:+$_cauth }$2" ;;
  esac
}

# sum_of <file>: content fingerprint, "none" if missing
sum_of() {
  if [ -f "$1" ]; then cksum < "$1"; else printf 'none'; fi
}

# drop_claim <id>: free a claim; a work claim whose OUT changed makes its owner an author
drop_claim() {
  _own=$(claim_of "$1")
  case "$1" in
    review-*) ;;
    *)
      _was=$(cat "$RUN/claims/$1/sum" 2>/dev/null)
      [ -z "$_own" ] || [ "$_was" = "$(sum_of "$(getf "$RUN/queue/$1.task" out)")" ] || add_author "$1" "$_own"
      ;;
  esac
  rm -rf "$RUN/claims/$1"
}

claim_it() {
  _cid=$1
  _cpeer=$2
  mkdir "$RUN/claims/$_cid" || die "could not create claim for $_cid"
  printf '%s\n' "$_cpeer" > "$RUN/claims/$_cid/owner"
  case "$_cid" in
    review-*) ;;
    *) sum_of "$(getf "$RUN/queue/$_cid.task" out)" > "$RUN/claims/$_cid/sum" ;;
  esac
  log "$_cpeer" "claimed $_cid"
}

# try_claim <peer>: prints the task card and returns 0 if the peer got one (lock held)
try_claim() {
  _tpeer=$1
  for _tc in "$RUN"/claims/*; do
    [ -d "$_tc" ] || continue
    if [ "$(cat "$_tc/owner" 2>/dev/null)" = "$_tpeer" ]; then
      show_task "$(basename "$_tc")"
      return 0
    fi
  done
  for _tt in "$RUN"/queue/review-*.task; do
    [ -f "$_tt" ] || continue
    _trid=$(basename "$_tt" .task)
    [ "$(getf "$_tt" state)" = open ] || continue
    [ -d "$RUN/claims/$_trid" ] && continue
    case " $(getf "$_tt" authors) " in
      *" $_tpeer "*) continue ;;
    esac
    claim_it "$_trid" "$_tpeer"
    show_task "$_trid"
    return 0
  done
  for _tt in "$RUN"/queue/*.task; do
    [ -f "$_tt" ] || continue
    _tid=$(basename "$_tt" .task)
    case "$_tid" in
      review-*) continue ;;
    esac
    [ "$(getf "$_tt" type)" = work ] || continue
    [ "$(getf "$_tt" state)" = open ] || continue
    [ -d "$RUN/claims/$_tid" ] && continue
    _tres=$(getf "$_tt" reserved)
    [ -z "$_tres" ] || [ "$_tres" = "$_tpeer" ] || continue
    ready "$_tid" || continue
    claim_it "$_tid" "$_tpeer"
    show_task "$_tid"
    return 0
  done
  return 1
}

# has_unfinished: 0 if any work task is open or awaiting review
has_unfinished() {
  for _hf in "$RUN"/queue/*.task; do
    [ -f "$_hf" ] || continue
    [ "$(getf "$_hf" type)" = work ] || continue
    case "$(getf "$_hf" state)" in
      open|awaiting) return 0 ;;
    esac
  done
  return 1
}

# next_task <peer>: claim the follow-up at once, so the peer saves a turn (lock held)
next_task() {
  expire
  block_dependents
  if ! has_unfinished; then
    printf 'NEXT: EMPTY\n'
    return 0
  fi
  printf 'NEXT:\n'
  try_claim "$1" || printf 'none, run claim to wait\n'
}

# valid_spec <file>: has "## Objective" and "## Accept" with at least one "- " item
valid_spec() {
  awk '
    /^## / { sec = $2 }
    /^## Objective/ { obj = 1 }
    sec == "Accept" && /^- ./ { acc = 1 }
    END { exit !(obj && acc) }
  ' "$1"
}

cmd_init() {
  [ $# -eq 1 ] || usage
  mkdir -p "$1/queue" "$1/claims" "$1/done" "$1/peers" || die "cannot create $1"
  RUN=$(cd "$1" && pwd)
  [ -f "$RUN/board.log" ] || : > "$RUN/board.log"
  [ -f "$RUN/goal.md" ] || : > "$RUN/goal.md"
  printf 'initialised %s\n' "$RUN"
}

cmd_add() {
  [ $# -ge 4 ] || usage
  need_run "$1"
  _aid=$2
  _aout=$3
  shift 3
  _aspec=""
  _acheck=""
  _aafter=""
  _anorev=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --spec) [ $# -ge 2 ] || die "--spec needs a file"; _aspec=$2; shift 2 ;;
      --check) [ $# -ge 2 ] || die "--check needs max-lines:<n> or contains:<text>"
        [ "$(printf '%s' "$2" | tr -d '\r\n')" = "$2" ] || die "--check must be one line"
        valid_check "$2" || die "--check must be max-lines:<n> (n > 0) or contains:<text>, not '$2'"
        _acheck=$2; shift 2 ;;
      --after) [ $# -ge 2 ] || die "--after needs ids"; _aafter=$(clean "$2"); shift 2 ;;
      --no-review) _anorev=1; shift ;;
      --*) die "unknown option: $1" ;;
      *) break ;;
    esac
  done
  _atitle=$(clean "$*")
  check_id "$_aid"
  [ -n "$_aout" ] || die "add needs an out_path"
  # a second line would be read as another field of the task file, such as state=approved
  [ "$(printf '%s' "$_aout" | tr -d '\r\n')" = "$_aout" ] || die "out_path must be one line"
  case "$_aout" in
    */) die "out_path must be a file, not a directory: $_aout" ;;
    /*) ;;
    *) die "out_path must be absolute: $_aout" ;;
  esac
  case "$_aout" in
    */../*|*/..|*/./*|*//*) die "out_path must not contain . .. or //: $_aout" ;;
  esac
  # macOS paths are case-insensitive, so compare in lower case
  _alow=$(printf '%s' "$_aout" | tr 'A-Z' 'a-z')
  _arun=$(printf '%s' "$RUN" | tr 'A-Z' 'a-z')
  case "$_alow" in
    "$_arun"/queue|"$_arun"/queue/*|"$_arun"/claims|"$_arun"/claims/*|"$_arun"/done|"$_arun"/done/*|"$_arun"/peers|"$_arun"/peers/*|"$_arun"/specs|"$_arun"/specs/*|"$_arun"/board.log|"$_arun"/goal.md|"$_arun"/dossier.md|"$_arun"/state.md|"$_arun"/.lock|"$_arun"/.lock/*)
      die "out_path is a file managed by the swarm: $_aout" ;;
  esac
  [ -n "$_atitle" ] || die "add needs a title"
  [ -n "$_aspec" ] || die "add needs --spec <file>"
  [ -f "$_aspec" ] || die "no such spec file: $_aspec"
  valid_spec "$_aspec" || die "spec needs '## Objective' and '## Accept' with at least one '- ' item: $_aspec"
  [ -z "$_anorev" ] || [ -n "$_acheck" ] || die "--no-review needs --check"
  lock
  for _ad in $(printf '%s' "$_aafter" | tr ',' ' '); do
    check_id "$_ad"
    [ -f "$RUN/queue/$_ad.task" ] || die "unknown dependency: $_ad (add it first)"
  done
  [ ! -f "$RUN/queue/$_aid.task" ] || die "duplicate id: $_aid"
  _acount=0
  for _af in "$RUN"/queue/*.task; do
    [ -f "$_af" ] || continue
    [ "$(getf "$_af" type)" = work ] || continue
    _acount=$((_acount + 1))
    if [ "$(getf "$_af" out | tr 'A-Z' 'a-z')" = "$_alow" ]; then
      die "out_path already owned by work task $(basename "$_af" .task)"
    fi
  done
  [ "$_acount" -lt "$MAX_WORK" ] || die "run already has $MAX_WORK work tasks"
  cp "$_aspec" "$RUN/queue/$_aid.spec" || die "cannot copy spec"
  {
    printf 'id=%s\n' "$_aid"
    printf 'type=work\n'
    printf 'out=%s\n' "$_aout"
    printf 'title=%s\n' "$_atitle"
    printf 'state=open\n'
    printf 'round=1\n'
    printf 'rejections=0\n'
    printf 'authors=\n'
    printf 'check=%s\n' "$_acheck"
    printf 'after=%s\n' "$_aafter"
    printf 'noreview=%s\n' "$_anorev"
  } > "$RUN/queue/$_aid.task"
  log swarm "added $_aid${_acheck:+ [check]}${_anorev:+ [no-review]}: $_atitle"
  unlock
  printf 'added %s\n' "$_aid"
}

cmd_claim() {
  [ $# -eq 2 ] || usage
  need_run "$1"
  check_peer "$2"
  _cpeer=$2
  _cwaited=0
  if [ ! -f "$RUN/peers/$_cpeer" ]; then
    printf 'GOAL:\n'
    cat "$RUN/goal.md"
    printf '\nBOARD:\n'
    tail -n 15 "$RUN/board.log"
    printf '\n'
  fi
  while :; do
    lock
    seen "$_cpeer"
    expire
    block_dependents
    if try_claim "$_cpeer"; then
      unlock
      exit 0
    fi
    if ! has_unfinished; then
      printf 'EMPTY\n'
      unlock
      exit 0
    fi
    if [ "$_cwaited" -ge "$WAIT_SECS" ]; then
      printf 'WAIT\n'
      unlock
      exit 0
    fi
    unlock
    sleep "$POLL_SECS"
    _cwaited=$((_cwaited + POLL_SECS))
  done
}

# check_failed <id> <peer> <check> <output>: count it; block the task after MAX_CHECK_FAILS
check_failed() {
  lock
  owner_is "$1" "$2" || die "$2 does not hold the claim on $1"
  _ff="$RUN/queue/$1.task"
  _fn=$(($(int "$(getf "$_ff" checkfails)") + 1))
  setf "$_ff" checkfails "$_fn"
  if [ "$_fn" -lt "$MAX_CHECK_FAILS" ]; then
    log "$2" "check failed on $1 ($_fn of $MAX_CHECK_FAILS)"
    die "check failed ($3): $(printf '%s' "$4" | tail -n 5)"
  fi
  setf "$_ff" state blocked
  rm -rf "$RUN/claims/$1"
  log "$2" "check failed on $1 $_fn times: BLOCKED (check: $3)"
  printf 'check failed %s times: %s is BLOCKED; the parent will look at the check\n' "$_fn" "$1"
  next_task "$2"
  unlock
}

cmd_done() {
  [ $# -ge 3 ] || usage
  need_run "$1"
  _dpeer=$2
  _did=$3
  check_peer "$_dpeer"
  check_id "$_did"
  shift 3
  _dnote=$(clean "$*")
  [ -n "$_dnote" ] || _dnote="(no note)"
  _df="$RUN/queue/$_did.task"
  [ -f "$_df" ] || die "unknown task: $_did"
  [ "$(getf "$_df" type)" = work ] || die "$_did is a review; finish it with approve or reject"
  [ "$(getf "$_df" state)" = open ] || die "$_did is not open (state: $(getf "$_df" state))"
  owner_is "$_did" "$_dpeer" || die "$_dpeer does not hold the claim on $_did"
  seen "$_dpeer"
  _dout=$(getf "$_df" out)
  [ -f "$_dout" ] && [ -s "$_dout" ] || die "out_path is missing or empty, write it first: $_dout"
  _dsum=$(sum_of "$_dout")
  _ddispute=""
  case "$_dnote" in DISPUTE:*) _ddispute=$_dnote ;; esac
  if [ -z "$_ddispute" ] && [ "$(int "$(getf "$_df" rejections)")" -gt 0 ] && [ "$_dsum" = "$(getf "$_df" sum)" ]; then
    die "OUT is unchanged since the rejection: fix it, or use a note starting with DISPUTE: <why the finding is wrong>"
  fi
  _dchk=$(getf "$_df" check)
  if [ -n "$_dchk" ] && ! _dlog=$(run_check "$_dchk" "$_dout"); then
    check_failed "$_did" "$_dpeer" "$_dchk" "$_dlog"
    return 0
  fi
  lock
  owner_is "$_did" "$_dpeer" || die "$_dpeer does not hold the claim on $_did"
  _dround=$(getf "$_df" round)
  add_author "$_did" "$_dpeer"
  setf "$_df" sum "$_dsum"
  setf "$_df" last_author "$_dpeer"
  [ -z "$_ddispute" ] || printf 'round %s %s\n' "$_dround" "$_ddispute" >> "$RUN/queue/$_did.findings"
  printf 'round %s done by %s: %s\n' "$_dround" "$_dpeer" "$_dnote" >> "$RUN/done/$_did"
  rm -rf "$RUN/claims/$_did"
  if [ -n "$(getf "$_df" noreview)" ]; then
    setf "$_df" state approved
    log "$_dpeer" "done $_did; check passed, no review"
    printf 'done %s; check passed, approved without review\n' "$_did"
  else
    {
      printf 'id=review-%s\n' "$_did"
      printf 'type=review\n'
      printf 'item=%s\n' "$_did"
      printf 'out=%s\n' "$_dout"
      printf 'title=review of %s: %s\n' "$_did" "$(getf "$_df" title)"
      printf 'state=open\n'
      printf 'round=%s\n' "$_dround"
      printf 'authors=%s\n' "$(getf "$_df" authors)"
    } > "$RUN/queue/review-$_did.task"
    setf "$_df" state awaiting
    log "$_dpeer" "done $_did (round $_dround); review-$_did is open"
    printf 'done %s; review-%s is open for a peer who did not author it\n' "$_did" "$_did"
  fi
  next_task "$_dpeer"
  unlock
}

# review_target: sets _id, _wf, _rf from _rid; checks the peer owns the review claim (lock held)
review_target() {
  case "$_rid" in
    review-*) ;;
    *) die "expected a review id (review-<id>), got '$_rid'" ;;
  esac
  _id=${_rid#review-}
  check_id "$_id"
  _rf="$RUN/queue/$_rid.task"
  _wf="$RUN/queue/$_id.task"
  [ -f "$_rf" ] || die "unknown review: $_rid"
  [ "$(getf "$_rf" state)" = open ] || die "$_rid is already closed"
  owner_is "$_rid" "$_peer" || die "$_peer does not hold the claim on $_rid"
}

cmd_approve() {
  [ $# -ge 3 ] || usage
  need_run "$1"
  _peer=$2
  _rid=$3
  check_peer "$_peer"
  shift 3
  _note=$(clean "$*")
  [ -n "$_note" ] || _note="(no note)"
  lock
  review_target
  seen "$_peer"
  [ "$(sum_of "$(getf "$_wf" out)")" = "$(getf "$_wf" sum)" ] ||
    die "OUT changed after it was submitted; reject it so the author resubmits"
  setf "$_rf" state closed
  setf "$_wf" state approved
  rm -rf "$RUN/claims/$_rid"
  printf 'approved by %s: %s\n' "$_peer" "$_note" >> "$RUN/done/$_id"
  log "$_peer" "approved $_id; item finished"
  printf 'approved %s\n' "$_id"
  next_task "$_peer"
  unlock
}

cmd_reject() {
  [ $# -ge 4 ] || usage
  need_run "$1"
  _peer=$2
  _rid=$3
  check_peer "$_peer"
  shift 3
  _why=$(clean "$*")
  [ -n "$_why" ] || die "reject needs findings"
  lock
  review_target
  seen "$_peer"
  _round=$(int "$(getf "$_wf" round)")
  _rej=$(($(int "$(getf "$_wf" rejections)") + 1))
  setf "$_rf" state closed
  rm -rf "$RUN/claims/$_rid"
  setf "$_wf" rejections "$_rej"
  printf 'round %s rejected by %s: %s\n' "$_round" "$_peer" "$_why" >> "$RUN/queue/$_id.findings"
  printf 'round %s rejected by %s: %s\n' "$_round" "$_peer" "$_why" >> "$RUN/done/$_id"
  if [ "$_rej" -ge "$MAX_REJECT" ]; then
    setf "$_wf" state blocked
    log "$_peer" "rejected $_id ($_rej times): BLOCKED"
    _msg="blocked after $_rej rejections"
  else
    setf "$_wf" checkfails 0
    # a fix is compared with the file as it was rejected
    setf "$_wf" sum "$(sum_of "$(getf "$_wf" out)")"
    setf "$_wf" round "$((_round + 1))"
    setf "$_wf" state open
    setf "$_wf" reserved "$(getf "$_wf" last_author)"
    log "$_peer" "rejected $_id: reopened as round $((_round + 1))"
    _msg="reopened as round $((_round + 1))"
  fi
  printf 'rejected %s: %s\n' "$_id" "$_msg"
  next_task "$_peer"
  unlock
}

cmd_post() {
  [ $# -ge 3 ] || usage
  need_run "$1"
  _peer=$2
  check_peer "$_peer"
  shift 2
  _text=$(clean "$*")
  [ -n "$_text" ] || die "post needs text"
  _tbytes=$(printf '%s' "$_text" | LC_ALL=C wc -c | tr -d ' ')
  [ "$_tbytes" -le 300 ] || die "post text is $_tbytes bytes; max 300 bytes"
  lock
  seen "$_peer"
  log "$_peer" "$_text"
  unlock
  printf 'posted\n'
}

cmd_beat() {
  [ $# -eq 2 ] || usage
  need_run "$1"
  check_peer "$2"
  seen "$2"
  printf 'ok\n'
}

cmd_board() {
  [ $# -eq 1 ] || usage
  need_run "$1"
  tail -n 30 "$RUN/board.log"
}

cmd_status() {
  [ $# -eq 1 ] || usage
  need_run "$1"
  lock
  _swork=0
  _sopen=0
  _sawait=0
  _sappr=0
  _sblk=0
  for _sf in "$RUN"/queue/*.task; do
    [ -f "$_sf" ] || continue
    _sid=$(basename "$_sf" .task)
    _stype=$(getf "$_sf" type)
    _sstate=$(getf "$_sf" state)
    _sround=$(getf "$_sf" round)
    _sowner=$(claim_of "$_sid")
    if [ "$_stype" = work ]; then
      _swork=$((_swork + 1))
      case "$_sstate" in
        open)
          _sopen=$((_sopen + 1))
          if [ -n "$_sowner" ]; then _stxt="claimed by $_sowner"
          elif ready "$_sid"; then _stxt="open"
          else _stxt="waiting for $(getf "$_sf" after)"; fi
          _sres=$(getf "$_sf" reserved)
          [ -z "$_sres" ] || _stxt="$_stxt (reserved for $_sres)"
          ;;
        awaiting)
          _sawait=$((_sawait + 1))
          _srown=$(claim_of "review-$_sid")
          if [ -n "$_srown" ]; then
            _stxt="awaiting review (review claimed by $_srown)"
          else
            _stxt="awaiting review"
          fi
          ;;
        approved)
          _sappr=$((_sappr + 1))
          _stxt="approved"
          ;;
        blocked)
          _sblk=$((_sblk + 1))
          _stxt="blocked"
          ;;
        *) _stxt="unknown state $_sstate" ;;
      esac
    else
      if [ "$_sstate" = open ]; then
        if [ -n "$_sowner" ]; then _stxt="review claimed by $_sowner"; else _stxt="review open"; fi
      else
        _stxt="review closed"
      fi
    fi
    [ "$_stype" != work ] || [ -z "$(getf "$_sf" noreview)" ] || _stxt="$_stxt [no-review]"
    if [ "$_stype" = work ] && [ "$_sstate" = approved ]; then
      [ "$(sum_of "$(getf "$_sf" out)")" = "$(getf "$_sf" sum)" ] || _stxt="$_stxt CHANGED after approval"
    fi
    printf '%-22s %-7s %s (round %s)\n' "$_sid" "$_stype" "$_stxt" "$_sround"
  done
  printf 'SUMMARY work=%s open=%s awaiting_review=%s approved=%s blocked=%s\n' \
    "$_swork" "$_sopen" "$_sawait" "$_sappr" "$_sblk"
  unlock
}

# estimate <peers> [input_file...]: rough tokens for a run, before spawning.
# Baseline: 211k to 341k raw per Haiku peer on tiny tasks (2026-12-24, mostly cache reads).
# Each input is assumed re-read on about 12 turns by every peer; 4 bytes = 1 token.
cmd_estimate() {
  [ $# -ge 1 ] || usage
  case "$1" in
    ""|*[!0-9]*) die "peers must be a number" ;;
  esac
  _epeers=$1
  shift
  _ebytes=0
  for _ef in "$@"; do
    [ -f "$_ef" ] || die "no such input file: $_ef"
    _ebytes=$((_ebytes + $(wc -c < "$_ef")))
  done
  _ein=$((_ebytes / 4))
  _etotal=$((_epeers * (350000 + 12 * _ein)))
  printf 'ESTIMATE (rough) peers=%s input_tokens=%s total_tokens=%s\n' "$_epeers" "$_ein" "$_etotal"
}

# triage <deliverables> <low|high> [input_file...]: level of a request, before delegating.
# deliverables = things that must be written or judged (mechanical copies do not count).
# risk high = costly to undo, published or sent. Sizes come from wc; nothing is read into context.
cmd_triage() {
  [ $# -ge 2 ] || usage
  case "$1" in
    ""|*[!0-9]*) die "deliverables must be a number" ;;
  esac
  case "$2" in
    low|high) ;;
    *) die "risk must be low or high" ;;
  esac
  _gd=$1
  _gr=$2
  shift 2
  _gbytes=0
  for _gf in "$@"; do
    [ -f "$_gf" ] || die "no such input file: $_gf"
    _gbytes=$((_gbytes + $(wc -c < "$_gf")))
  done
  _gin=$((_gbytes / 4))
  _gp=0
  if [ "$_gd" -eq 0 ]; then _gl=0
  elif [ "$_gd" -ge 6 ]; then _gl=3; _gp=4
  elif [ "$_gd" -ge 3 ]; then _gl=3; _gp=3
  elif [ "$_gd" -eq 2 ] || [ "$_gin" -gt 30000 ]; then _gl=2; _gp=2
  elif [ "$_gr" = high ]; then _gl=1
  else _gl=0
  fi
  case "$_gl" in
    0) _gx=0 ;;
    1) _gx=150000 ;;
    *) _gx=$((_gp * (350000 + 12 * _gin) + 150000)) ;;
  esac
  _gask=no
  [ "$_gx" -le 2500000 ] || _gask=yes
  printf 'LEVEL=%s PEERS=%s INPUT_TOKENS=%s EXTRA_TOKENS_ESTIMATE=%s ASK_USER=%s INPUT_EQUIV_ESTIMATE=%s\n' "$_gl" "$_gp" "$_gin" "$_gx" "$_gask" "$((_gx / 4))"
}

cmd_release() {
  [ $# -eq 2 ] || usage
  need_run "$1"
  _rlid=$2
  check_chars "$_rlid"
  lock
  [ -f "$RUN/queue/$_rlid.task" ] || die "unknown task: $_rlid"
  if [ -n "$(getf "$RUN/queue/$_rlid.task" reserved)" ]; then
    setf "$RUN/queue/$_rlid.task" reserved ""
    log swarm "reservation on $_rlid cleared"
    printf 'reservation on %s cleared\n' "$_rlid"
  fi
  if [ -d "$RUN/claims/$_rlid" ]; then
    _rlwho=$(claim_of "$_rlid")
    drop_claim "$_rlid"
    log swarm "released $_rlid (was claimed by $_rlwho)"
    printf 'released %s (was claimed by %s)\n' "$_rlid" "$_rlwho"
  else
    printf '%s is not claimed\n' "$_rlid"
  fi
  unlock
}

[ $# -ge 1 ] || usage
_cmd=$1
shift
case "$_cmd" in
  init) cmd_init "$@" ;;
  add) cmd_add "$@" ;;
  claim) cmd_claim "$@" ;;
  done) cmd_done "$@" ;;
  approve) cmd_approve "$@" ;;
  reject) cmd_reject "$@" ;;
  beat) cmd_beat "$@" ;;
  post) cmd_post "$@" ;;
  board) cmd_board "$@" ;;
  status) cmd_status "$@" ;;
  release) cmd_release "$@" ;;
  estimate) cmd_estimate "$@" ;;
  triage) cmd_triage "$@" ;;
  *) usage ;;
esac
