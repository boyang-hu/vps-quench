# ── Interactive sudo handoff; never enable root SSH or change sudo policy ──
quench_elevate_terminal() { [ -t 0 ] && [ -t 1 ]; }

quench_elevate() (
    local SOURCE WORK="" STREAM=no VERSION RC=0
    umask 077
    quench_elevate_terminal || {
        error "需要 root 权限；自动 sudo 仅用于交互终端。请先 sudo -i，再运行 Quench。" >&2
        return 1
    }
    command -v sudo >/dev/null 2>&1 || {
        error "当前账号不是 root，且系统没有 sudo；请使用 root 控制台或 su - 后运行 Quench。" >&2
        return 1
    }
    trap '[ -z "$WORK" ] || rm -rf -- "$WORK"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    SOURCE=$(self_resolve_script_source "$0" 2>/dev/null || true)
    if [ -z "$SOURCE" ]; then
        STREAM=yes
        info "检测到在线/流式启动；正在下载并校验完整脚本，再通过 sudo 继续"
        WORK=$(mktemp -d /tmp/quench-elevate.XXXXXX) || return 1
        # Keep downloader temporaries under this private directory for cleanup.
        SOURCE="$WORK/vps-quench.sh"
        TMPDIR="$WORK" self_fetch_script "$SOURCE" || { error "提权副本下载或校验失败，未启动 root 脚本" >&2; return 1; }
        VERSION=$(awk -F'"' '/^APP_VERSION="/ {print $2; exit}' "$SOURCE")
        if [ "$VERSION" != "$APP_VERSION" ]; then
            confirm_change_preview "提权副本版本发生变化" \
                "当前运行 ${APP_VERSION}，校验后的仓库版本为 ${VERSION}；确认后使用该版本继续" || return 1
        fi
    fi
    info "将通过 sudo 以 root 权限继续；如有提示，请输入当前账号密码（输入时不回显）"
    # Arguments are positional, never interpolated into shell code. sudo sets
    # SUDO_USER itself; preserve only session context needed by SSH/tmux guards.
    # -p ignores user Bash startup files/functions. Do not use sudo -E or -S.
    sudo -H -u root -- bash -p -c '
        [ "$EUID" -eq 0 ] || { echo "sudo 未取得 root 权限" >&2; exit 1; }
        export SSH_CONNECTION="$1" SSH_TTY="$2" TMUX="$3" STY="$4"
        unset BASH_ENV ENV
        export QUENCH_TEST_MODE=0
        stream=$5; source_file=$6; shift 6
        if [ "$stream" = yes ]; then
            # Open after sudo closes inherited fds. Keep stdin on the terminal.
            # A stream identity also prevents tmux/self-install from retaining
            # a path that the unprivileged parent will clean up on exit.
            exec bash /dev/fd/3 "$@" 3<"$source_file"
        fi
        exec bash -- "$source_file" "$@"
    ' quench-sudo "${SSH_CONNECTION:-}" "${SSH_TTY:-}" "${TMUX:-}" "${STY:-}" "$STREAM" "$SOURCE" "$@" || RC=$?
    if [ "$RC" -ne 0 ]; then
        error "sudo 或 Quench 未完成（退出码 ${RC}）；若 sudo 被拒绝，请核对账号权限。" >&2
    fi
    return "$RC"
)
