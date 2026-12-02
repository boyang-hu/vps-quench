#!/usr/bin/env bash
# Unit fixtures never invoke host sudo or make privileged changes.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d /tmp/quench-test-privilege.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
export QUENCH_TEST_MODE=1
source "$ROOT/vps-quench.sh"
source "$ROOT/tests/lib/harness.sh"

t_handoff() {
    local FORM="$1" TEST_DIR="$TMP/$1" RC=0
    mkdir -p "$TEST_DIR"
    cp "$ROOT/vps-quench.sh" "$TEST_DIR/local script.sh"
    quench_elevate_terminal() { [ "$FORM" != noninteractive ]; }
    self_resolve_script_source() { [ "$FORM" = local ] || return 1; printf '%s\n' "$TEST_DIR/local script.sh"; }
    confirm_change_preview() { [ "$FORM" != version-denied ]; }
    self_fetch_script() {
        echo "$1" > "$TEST_DIR/staged"
        if [ "$FORM" = download-failed ]; then return 1; fi
        cp "$ROOT/vps-quench.sh" "$1"
        if [ "$FORM" = version-denied ]; then
            printf '\nAPP_VERSION="V99.0.0"\n' > "$1"
        fi
    }
    sudo() {
        echo invoked > "$TEST_DIR/sudo"
        assert_eq "$1 $2 $3 $4 $5 $6 $7" '-H -u root -- bash -p -c'
        assert_contains "$8" 'EUID'
        assert_contains "$8" 'unset BASH_ENV ENV'
        shift 8
        assert_eq "$1" quench-sudo
        shift
        assert_eq "$1" '192.0.2.1 1234 192.0.2.2 22'
        assert_eq "$3" 'tmux-context'
        [ -f "$6" ] || fail 'sudo was handed an unreadable script'
        if [ "$FORM" = local ]; then assert_eq "$5" no
        else assert_eq "$5" yes; [ ! -r "$TEST_DIR/staged" ] || assert_eq "$6" "$(cat "$TEST_DIR/staged")"; fi
        shift 6
        assert_eq "$#" 3
        assert_eq "$1" --user-menu
        assert_eq "$2" 'argument with spaces'
        assert_eq "$3" '$(touch never-execute)'
        [ "$FORM" != denied ] || return 7
    }
    SSH_CONNECTION='192.0.2.1 1234 192.0.2.2 22'; TMUX=tmux-context
    quench_elevate --user-menu 'argument with spaces' '$(touch never-execute)' || RC=$?
    case "$FORM" in
        local|stream) assert_eq "$RC" 0; test -f "$TEST_DIR/sudo" || fail 'sudo was not invoked' ;;
        denied) assert_eq "$RC" 7 ;;
        *) assert_ne "$RC" 0; test ! -f "$TEST_DIR/sudo" || fail 'sudo reached after failed guard' ;;
    esac
    if [ -f "$TEST_DIR/staged" ]; then
        test ! -e "$(dirname "$(cat "$TEST_DIR/staged")")" || fail 'bootstrap files leaked'
    fi
}
for FORM in local stream denied download-failed version-denied noninteractive; do
    run_test "Privilege handoff: $FORM" t_handoff "$FORM"
done

t_no_sudo() {
    quench_elevate_terminal() { return 0; }
    command() { [ "${2:-}" != sudo ] || return 1; builtin command "$@"; }
    assert_fail quench_elevate --user-menu
}
run_test 'Missing sudo gives a manual root-console path' t_no_sudo

t_help() {
    sudo() { fail 'help/version tried to invoke sudo'; }
    QUENCH_TEST_MODE=0 bash "$ROOT/vps-quench.sh" --help || fail 'help failed'
    QUENCH_TEST_MODE=0 bash "$ROOT/vps-quench.sh" --version || fail 'version failed'
}
run_test 'Help and version remain unprivileged' t_help
test_summary 'Privilege bootstrap'
