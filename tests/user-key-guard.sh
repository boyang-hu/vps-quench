#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d /tmp/quench-user-key-guard.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
export QUENCH_TEST_MODE=1
source "$ROOT/vps-quench.sh"
source "$ROOT/tests/lib/harness.sh"

setup_guard() {
    CASE="$TMP/$1"; mkdir -p "$CASE"
    LOG="$CASE/log"; : > "$LOG"
    TEST_AUTH_FILE="$CASE/authorized_keys"
    printf '%s\n' \
        'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKeyOne one@test' \
        'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKeyTwo two@test' > "$TEST_AUTH_FILE"
    READY_RC=0; READY_ADMIN_COUNT=1; PASSWORD_AUTH=no
    print_header() { :; }
    menu_pair() { :; }
    ui_prompt() { printf '%s' "$1"; }
    ui_pause() { :; }
    error() { echo "error:$1" >> "$LOG"; }
    warn() { echo "warn:$1" >> "$LOG"; }
    info() { echo "info:$1" >> "$LOG"; }
    ui_hint() { echo "hint:$1" >> "$LOG"; }
    audit_action() { :; }
    user_authorized_keys() { printf '%s\n' "$TEST_AUTH_FILE"; }
    user_ready_admin() { return "$READY_RC"; }
    user_ready_admin_count() { printf '%s\n' "$READY_ADMIN_COUNT"; }
    get_config() { printf '%s\n' "$PASSWORD_AUTH"; }
    user_fix_ssh_permissions() { :; }
    delete_key() { echo "delete-called" >> "$LOG"; }
}

t_guard() {
    local FORM="$1"
    setup_guard "$FORM"
    case "$FORM" in
        two_keys)        : ;;  # 2 keys, last admin, password auth off -> allow
        one_key)         head -n1 "$TEST_AUTH_FILE" > "$TEST_AUTH_FILE.tmp" && mv "$TEST_AUTH_FILE.tmp" "$TEST_AUTH_FILE" ;;
        one_key_other)   head -n1 "$TEST_AUTH_FILE" > "$TEST_AUTH_FILE.tmp" && mv "$TEST_AUTH_FILE.tmp" "$TEST_AUTH_FILE"; READY_ADMIN_COUNT=2 ;;
        one_key_pw_auth) head -n1 "$TEST_AUTH_FILE" > "$TEST_AUTH_FILE.tmp" && mv "$TEST_AUTH_FILE.tmp" "$TEST_AUTH_FILE"; PASSWORD_AUTH=yes ;;
        one_key_not_ready) head -n1 "$TEST_AUTH_FILE" > "$TEST_AUTH_FILE.tmp" && mv "$TEST_AUTH_FILE.tmp" "$TEST_AUTH_FILE"; READY_RC=1 ;;
    esac
    user_key_menu_for boyang <<< $'3\n0\n'
    case "$FORM" in
        two_keys|one_key_other|one_key_pw_auth|one_key_not_ready)
            assert_file_contains "$LOG" 'delete-called'
            ! grep -q 'error:' "$LOG" || fail 'guard blocked an allowed deletion' ;;
        one_key)
            ! grep -q 'delete-called' "$LOG" || fail 'guard allowed deleting the only key of the last admin'
            assert_file_contains "$LOG" '唯一公钥'
            assert_file_contains "$LOG" '先添加并验证新的公钥' ;;
    esac
}
for FORM in two_keys one_key one_key_other one_key_pw_auth one_key_not_ready; do
    run_test "SSH key deletion guard: $FORM" t_guard "$FORM"
done
test_summary 'SSH key deletion guard'
