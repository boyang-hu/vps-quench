#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d /tmp/quench-user-create.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
export QUENCH_TEST_MODE=1
source "$ROOT/vps-quench.sh"
source "$ROOT/tests/lib/harness.sh"

setup_create() {
    CASE="$TMP/$1"; mkdir -p "$CASE"
    LOG="$CASE/log"; : > "$LOG"
    FLAGFILE="$CASE/flags"; : > "$FLAGFILE"
    HAS_PASSWORD=no; NOPASSWD_RC=0; PASSWD_RC=0
    ANSWERS=()
    print_header() { :; }
    menu_item() { :; }
    info() { echo "info:$1" >> "$LOG"; }
    warn() { echo "warn:$1" >> "$LOG"; }
    error() { echo "error:$1" >> "$LOG"; }
    audit_action() { :; }
    user_valid_name() { return 0; }
    user_exists() { return 1; }
    user_create_account() { echo create-account >> "$FLAGFILE"; }
    user_grant_admin() { echo grant-admin >> "$FLAGFILE"; return 0; }
    user_nopasswd_enable() { echo nopasswd >> "$FLAGFILE"; return "$NOPASSWD_RC"; }
    user_has_password() { [ "$HAS_PASSWORD" = yes ]; }
    user_set_password() { echo set-password >> "$FLAGFILE"; return "$PASSWD_RC"; }
    user_authorized_keys() { printf '%s/authorized_keys\n' "$CASE"; }
    add_key() { echo add-key >> "$FLAGFILE"; }
    user_fix_ssh_permissions() { :; }
    ui_read_yes_no() {
        local target="$1" prompt="$2" default="${3:-n}"
        printf 'prompt[%s] default=%s\n' "$prompt" "$default" >> "$LOG"
        local answer="${ANSWERS[0]:-$default}"
        ANSWERS=("${ANSWERS[@]:1}")
        printf -v "$target" '%s' "$answer"
    }
}

run_create() {
    local FORM="$1" RC=0
    case "$FORM" in
        y_set)     ANSWERS=(y y y) ;;
        y_skip)    ANSWERS=(y n y) ;;
        n_force)   ANSWERS=(n y) ;;
        n_have)    HAS_PASSWORD=yes; ANSWERS=(n y) ;;
        y_have)    HAS_PASSWORD=yes; ANSWERS=(y y) ;;
        np_fail)   ANSWERS=(y y y); NOPASSWD_RC=1 ;;
        pw_fail)   ANSWERS=(y y y); PASSWD_RC=1 ;;
    esac
    user_create_locked yes <<< 'admin' || RC=$?
    echo "rc=$RC" >> "$LOG"
}

t_case() {
    local FORM="$1"
    setup_create "$FORM"
    run_create "$FORM"
    local FLAGS_CONTENT
    FLAGS_CONTENT=$(cat "$FLAGFILE")
    case "$FORM" in
        y_set)   assert_contains "$FLAGS_CONTENT" nopasswd; assert_contains "$FLAGS_CONTENT" set-password; assert_file_contains "$LOG" 'rc=0'; assert_file_contains "$LOG" '是否设置登录密码'; assert_file_contains "$LOG" 'default=y' ;;
        y_skip)  assert_contains "$FLAGS_CONTENT" nopasswd; assert_contains "$FLAGS_CONTENT" create-account; if grep -q set-password "$FLAGFILE"; then fail 'declined password still set'; fi; assert_file_contains "$LOG" 'rc=0'; assert_file_contains "$LOG" '将无密码' ;;
        n_force) if grep -q nopasswd "$FLAGFILE"; then fail 'NOPASSWD written for passwordless=no'; fi; assert_contains "$FLAGS_CONTENT" set-password; assert_file_contains "$LOG" 'rc=0'; assert_file_contains "$LOG" '必须现在设置' ;;
        n_have)  if grep -q nopasswd "$FLAGFILE"; then fail 'NOPASSWD written for passwordless=no'; fi; if grep -q set-password "$FLAGFILE"; then fail 'password reset despite existing password'; fi; assert_file_contains "$LOG" 'rc=0' ;;
        y_have)  assert_contains "$FLAGS_CONTENT" nopasswd; if grep -q set-password "$FLAGFILE"; then fail 'password reset despite existing password'; fi; assert_file_contains "$LOG" '已有可用密码' ;;
        np_fail) assert_file_contains "$LOG" 'rc=1'; if grep -q set-password "$FLAGFILE"; then fail 'flow continued after passwordless failure'; fi; assert_file_contains "$LOG" '免密 sudo 配置失败' ;;
        pw_fail) assert_file_contains "$LOG" 'rc=1'; assert_file_contains "$LOG" '密码设置未完成' ;;
    esac
    case "$FORM" in np_fail|pw_fail) if grep -q add-key "$FLAGFILE"; then fail 'key prompt reached after admin flow failure'; fi ;; *) assert_contains "$FLAGS_CONTENT" add-key ;; esac
}
for FORM in y_set y_skip n_force n_have y_have np_fail pw_fail; do
    run_test "Admin creation passwordless/password matrix: $FORM" t_case "$FORM"
done
test_summary 'Admin creation flow'
