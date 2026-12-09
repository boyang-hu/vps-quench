#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
QUENCH_TEST_PREVIEW_DIR=$(mktemp -d /tmp/quench-preview-test.XXXXXX)
trap 'rm -rf "$QUENCH_TEST_PREVIEW_DIR"' EXIT
export QUENCH_TEST_MODE=1
source "$ROOT/vps-quench.sh"
source "$ROOT/tests/lib/harness.sh"

t_preview() {
    SYSCTL_FILE="$QUENCH_TEST_PREVIEW_DIR/absent"
    sysctl() { [ "$1" = -n ] || fail 'preview writes sysctl'; echo 1; }
    bbr_apply_sysctl() { fail 'preview applied config'; }
    bbr_measure_probe() { fail 'preview measured network'; }
    txn_write_begin() { fail 'preview started write transaction'; }
    quench_mktemp() { fail 'preview creates files'; }
    local OUT
    OUT=$(bbr_plan_render 600 150 512 proxy) || fail 'preview failed'
    assert_contains "$OUT" '计划：4096 1048576 16777216'
    assert_contains "$OUT" '[相同] net.ipv4.tcp_window_scaling'
    assert_contains "$OUT" '[将变更] net.core.rmem_max'
    assert_contains "$OUT" '本次不测速'
    assert_fail bbr_plan_render bad 150 512 proxy
}
run_test 'Read-only TCP plan uses existing math and prints changes' t_preview

t_conflicts() {
    local BASE="$QUENCH_TEST_PREVIEW_DIR/conflicts-$1" FORM="$1" OUT RC=0
    mkdir -p "$BASE/etc/sysctl.d" "$BASE/usr/lib/sysctl.d" "$BASE/run/sysctl.d"
    printf 'net.core.rmem_max = 10\n' > "$BASE/usr/lib/sysctl.d/99-same.conf"
    printf 'net/core/rmem_max = 20\n' > "$BASE/etc/sysctl.d/99-same.conf"
    printf 'net.core.rmem_max = 30\n' > "$BASE/run/sysctl.d/99-zz.conf"
    printf 'net.core.rmem_max = 40\n' > "$BASE/etc/sysctl.conf"
    if [ "$FORM" = masked ]; then
        rm "$BASE/etc/sysctl.d/99-same.conf"
        ln -s /dev/null "$BASE/etc/sysctl.d/99-same.conf"
    elif [ "$FORM" = glob ]; then echo 'net.core.* = 50' >> "$BASE/run/sysctl.d/99-zz.conf"
    elif [ "$FORM" = bad ]; then echo 'not a setting' >> "$BASE/run/sysctl.d/99-zz.conf"; fi
    bbr_managed_keys() { echo net.core.rmem_max; }
    OUT=$(QUENCH_SYSCTL_ROOT="$BASE" bbr_sysctl_conflicts 2>&1) || RC=$?
    if [ "$FORM" = bad ]; then assert_ne "$RC" 0; assert_contains "$OUT" '结论不完整'
    else assert_eq "$RC" 0; fi
    assert_contains "$OUT" '存在不同值'
    assert_contains "$OUT" '同名文件被高优先级文件遮蔽'
    [[ "$OUT" != *'= 10'* ]] || fail 'shadowed file supplied effective value'
    if [ "$FORM" = glob ]; then assert_contains "$OUT" '不断言最终值'
    else assert_contains "$OUT" 'sysctl.d 候选：30'; assert_contains "$OUT" 'procps --system 候选：40'; fi
}
for FORM in plain masked glob bad; do run_test "Sysctl source precedence: $FORM" t_conflicts "$FORM"; done

t_package() {
    local FORM="$1" CALLS="$QUENCH_TEST_PREVIEW_DIR/pkg-$1" COUNT=0 RETRY=0 RC=0 OUT
    : > "$CALLS"
    audit_action() { echo "$2" >> "$CALLS"; }
    software_refresh_index() { echo refresh >> "$CALLS"; [ "$FORM" != refresh-fail ]; }
    software_install_transaction() { COUNT=$((COUNT+1)); echo "install $2" >> "$CALLS"; [ "$FORM" = success ]; }
    software_package_state() {
        if [ "$2" = curl ]; then echo installed
        elif [ "$COUNT" = 0 ]; then echo missing
        elif [ "$FORM" = unknown ]; then echo unknown
        elif [ "$FORM" = success ] || [ "$FORM" = installed-but-failed ] || [ "$RETRY" = 1 ]; then echo installed
        else echo missing; fi
    }
    software_retry_terminal() { [ "$FORM" != noninteractive ]; }
    dpkg() { [ "$FORM" != broken ] || echo 'unconfigured package'; }
    apt-get() {
        echo "apt $*" >> "$CALLS"
        if [[ " $* " == *' check '* ]]; then [ "$FORM" != health-fail ]; return $?; fi
        if [[ " $* " == *' -s '* ]]; then [ "$FORM" != sim-fail ]; return $?; fi
        [[ " $* " == *' --no-remove install -y jq '* ]] || fail 'retry included installed packages or removed guard'
        [ "$FORM" != retry-fail ] || return 100
        RETRY=1
    }
    if [ "$FORM" = decline ]; then OUT=$(software_install_packages apt 'curl jq' <<< n) || RC=$?
    else OUT=$(software_install_packages apt 'curl jq' <<< y) || RC=$?; fi
    if [ "$FORM" = success ] || [ "$FORM" = retry ]; then assert_eq "$RC" 0; assert_file_contains "$CALLS" SUCCESS
    else assert_ne "$RC" 0; ! grep -q SUCCESS "$CALLS" || fail 'failure audited success'; fi
    if [ "$FORM" != refresh-fail ]; then assert_contains "$OUT" '原已安装，现仍就绪'; fi
    case "$FORM" in retry|retry-fail) assert_file_contains "$CALLS" '--no-remove install -y jq' ;;
        *) ! grep -q 'install -y' "$CALLS" || fail 'unexpected retry' ;; esac
}
for FORM in success retry retry-fail decline broken health-fail sim-fail noninteractive unknown refresh-fail installed-but-failed; do
    run_test "Package results and bounded retry: $FORM" t_package "$FORM"
done

t_state() {
    local FORM="$1" OUT
    dpkg-query() {
        case "$FORM" in
            installed) printf 'install ok installed' ;;
            missing) echo 'dpkg-query: no packages found matching jq' >&2; return 1 ;;
            partial) printf 'install ok unpacked' ;;
            db-error) echo 'dpkg-query: error: cannot open database' >&2; return 2 ;;
        esac
    }
    OUT=$(software_package_state apt jq)
    case "$FORM" in installed|missing) assert_eq "$OUT" "$FORM" ;; *) assert_eq "$OUT" unknown ;; esac
}
for FORM in installed missing partial db-error; do run_test "APT package status: $FORM" t_state "$FORM"; done

t_other_state() {
    local PM="$1" MODE=installed
    rpm() { case "$MODE" in installed) echo jq ;; missing) echo 'package jq is not installed'; return 1 ;; *) echo 'rpm database error'; return 2 ;; esac; }
    apk() { case "$MODE" in installed) echo jq ;; missing) return 1 ;; *) echo 'database error'; return 1 ;; esac; }
    opkg() { case "$MODE" in installed) echo 'Status: install ok installed' ;; missing) : ;; *) echo 'broken status'; return 1 ;; esac; }
    pacman() { case "$MODE" in installed) echo 'jq 1.0' ;; missing) echo "error: package 'jq' was not found"; return 1 ;; *) echo 'database error'; return 2 ;; esac; }
    for MODE in installed missing unknown; do
        assert_eq "$(software_package_state "$PM" jq)" "$MODE"
    done
}
for PM in dnf yum apk opkg pacman; do run_test "Package database adapter: $PM" t_other_state "$PM"; done

t_invalid_pkg() {
    software_package_state() { fail 'invalid names reached the package manager'; }
    software_install_transaction() { fail 'invalid package installation'; }
    assert_fail software_install_packages apt '--allow-unauthenticated'
    assert_fail software_install_packages apt 'curl-'
    assert_fail software_install_packages apt '   '
}
run_test 'Reject option-like/removal/empty package inputs' t_invalid_pkg

t_readonly_entry() {
    ensure_sysctl() { fail 'menu installed dependency'; }
    has_sysctl_write() { fail 'menu probed a sysctl write'; }
    print_header() { :; }; bbr_print_status() { :; }
    TC_STATE_FILE="$QUENCH_TEST_PREVIEW_DIR/absent"
    assert_ok bbr_menu <<< 0
}
run_test 'Network menu does not install or write before selecting an action' t_readonly_entry
test_summary 'Parameter preview and package results'
