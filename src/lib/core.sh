#!/bin/bash
# 由 build.sh 从 src/ 生成；请修改模块源码后重新构建发行脚本。

# ============================================================
#  Quench V0.1.22 — VPS 初始化与管理工具
#  作者：Boyang
#
#  项目说明：
#  - 为新 VPS 提供可重复执行的首次开荒与安全基线向导
#  - 管理用户、SSH、Fail2ban 与防火墙，并在高风险变更中验证和回滚
#  - 提供 BBR/tc、DNS、网络、系统、容器及服务管理工具
#  - 支持配置备份、操作审计、离线安装、完整性校验和脚本自更新
#  - 提供受控的系统/软件包更新与独立 Debian 大版本升级向导（不自动重启）
#
#  发布版本：
#  V0.1.22: 用户改名时核对 cloud-init 禁用标记与运行状态，单独确认后保留实例缓存；执行前复核状态与缓存，其他配置仍严格检查。
#  V0.1.21: 修复删除公钥保护范围过宽，仍有多把公钥时允许逐把删除，仅在会删掉最后一把且是最后一个可接管管理员、密码登录关闭时拦截；补充 5 项公钥删除保护测试。
#  V0.1.20: 创建 sudo/wheel 管理员默认询问免密 sudo（默认 Y）；登录密码作为独立 VNC/控制台应急通道单独处理，普通 sudo 下无密码强制设置，免密下可选设置并明确警告；新增 7 项创建流程矩阵测试。
#  V0.1.19: 新增只读 TCP 参数演练与 sysctl 配置来源/冲突报告；常用软件安装逐包核验，APT 健康检查通过后可确认仅重试未安装项一次；保留现有实测调优与 TCP 参数。
#  V0.1.18: 交互启动自动通过 sudo 提权并保留原登录身份；在线入口完整加载后下载校验副本再续接，避免无效 /dev/fd 提示与提前退出导致的 curl 写入错误；补充提权与真实终端集成测试。
#  V0.1.17: 用户改名支持 cloud-init chpasswd.users[].name，同步用户名并保留密码与原格式；支持标准实例目录链接且复核真实目标；补充脱敏、冲突、外部修改与失败恢复测试。
#  V0.1.16: 自动安全更新兼容禁用模板中的 Unattended-Upgrade 根节点零值，确认后按原流程备份接管；单独根节点赋值及混合策略仍保留；补充识别、恢复与真实 APT 候选配置测试。
#  V0.1.15: 修复用户改名将 cloud-init LVM 扩容设备路径误判为旧用户名的问题，保留磁盘配置；公钥缺失、为空或校验失败时给出明确修复入口；补充真实公钥解析及改名回归测试。
#  V0.1.14: Debian 12→13 向导自动准备 bookworm：识别并补齐匹配内核元包、确认后执行完整更新；核对目标内核与运行状态，等待手动重启后复检继续；更新后再检查剩余包来源，保留分阶段日志及备份。
#  V0.1.13: TCP 调优结束显示并保存结果报告，汇总吞吐、重传、扫描结论和运行参数；开荒性能步骤按 Enter 后继续，失败/未验证明确标记，补充报告与暂停流程回归测试。
#  V0.1.12: 日常及开荒更新对比更新前后 systemd 失败单元，已有故障保留警告但不误判本次升级失败；新增故障和状态读取异常仍阻止继续，保留 APT/dpkg 与 SSH 检查；补充 20 项服务状态回归测试。
#  V0.1.11: 开荒软件更新直接在当前终端执行，取消强制 tmux 跳转；精简 Debian 镜像在流程内补齐 Python 后继续；独立更新中心保留会话保护，支持在线启动时校验下载续接脚本；补充无 Python 的全新 Debian 与会话回归测试。
#  V0.1.10: 首次开荒新增系统与软件更新步骤，默认刷新索引并执行不删包升级，可选完整依赖更新；复用更新中心预检与 tmux 保护，更新失败或会话分离时阻止继续配置，补充向导与跨发行版测试。
#  V0.1.9: 一键网络调优统一完整 TCP 参数、公共节点并行筛选与端口重试、粗细扫描和自动整形；首次开荒与独立线路校准共用扫描引擎；增加小内存机器的可选 Swap 建议，保留独立 BBR/FQ 入口和外部 QoS 保护，扩展失败恢复与参数一致性测试。
#  V0.1.8: 自动安全更新按内容识别不同厂商的禁用配置，确认后逐文件备份接管并支持失败恢复；y/n 确认输入错误时重新询问；SSH/UFW 回滚按变更范围恢复，补充逐步骤日志和失败状态检查；新增 UFW SSH 的 1Panel 兼容 ALLOW 模式及已有规则迁移。
#  V0.1.7: 新增实测网络调优与独立 BBR/FQ、tc 操作，首次开荒接入性能方案选择；Fail2ban 与 1Panel 共享基础配置；新增系统与软件更新中心、Debian 12 → 13 受控升级、云镜像源预检及自动安全更新冲突处理；升级支持 tmux 安装与会话接续；系统概览显示发行版与内核；Debian 12/13 用户改名保留 UID/GID，提供临时维护账号、清理及失败恢复入口。
#  V0.1.6: 回滚脚本按快照时的 DNS 后端刷新运行态（resolvconf -u / 重启 systemd-resolved / 重启 NetworkManager，失败计入回滚结果），并用与 DNS 模块相同的读取逻辑核对实际生效的上游；safety_arm 新增 --sysctl-runtime=FILE，首次开荒内核安全基线把旧运行值随事务保存，延迟回滚逐项 sysctl -w 恢复并回读核对。
#  V0.1.5: 回滚中心接管遗留记录改为在事务锁内进行，并在锁内重新核对记录状态，原会话仍在运行或持锁时拒绝接管；事务记录新增 SNAPSHOT 字段，备份轮换跳过未完成事务依赖的快照；initcwnd 设置/移除接入事务锁（默认路由会被出口源地址回滚整条替换），盘点脚本识别 ip route 等运行时写入；配置导入拒绝目录与非目录之间的类型变化（校验与解包各查一次），回滚在目标已变成目录时也能把文件换回来。
#  V0.1.4: 三个回滚脚本生成器（通用配置、IPv6、出口源地址）共用一套状态协议：.restoring/.failed 标记、恢复阶段忽略 TERM/INT、EXIT 兜底让快照损坏等提前退出也记为失败而不是永远“正在恢复”；取消时恢复进程已死而标记仍在直接判失败，不再等满超时；NFT 启停/重新应用、BBR 基线恢复/快照还原接入事务锁；新增 tests/txn-inventory.py 调用图盘点并纳入 smoke，菜单可达的快照范围写入必须受事务保护。
#  V0.1.3: 回滚事务状态明确化：回滚脚本进入恢复阶段后留下 .restoring 标记并忽略 TERM/INT，取消与停止在恢复阶段只等待不打断，systemd 计时器单元设 SendSIGKILL=no；恢复执行失败留下 .failed 标记，确认时不再当作“已取消”删掉材料；普通文件回滚改为单次 rename 覆盖，快照外的根删除失败计入回滚结果；BBR 内核参数、端口转发规则与服务、hostname、自动安全更新、Fail2ban 编辑、Caddy 安装接入事务锁；SSH 策略与首次开荒基线的基准哈希改为取自未改动的候选副本，算不出即拒绝。
#  V0.1.2: 安全回滚收口：自动回滚改为与配置导入一致的精确恢复（事务新增的文件回滚时删除）；Caddy 写入接入事务锁；SSH 策略与首次开荒基线在取锁后核对原文件未被改动；确认输入前计时器已到期时如实报告已回滚而非“已取消”；BBR 子菜单入口不再自动应用保存的限速。
#  V0.1.1: 安全回滚与事务修复：回滚计时器改用 system 级 transient unit，取消/回滚前确认计时器已停，恢复未验证时保留安全网；事务锁覆盖全部写入路径并在无 flock 时退回 mkdir 锁，遗留事务落盘并阻断新变更；配置恢复改为原子替换与精确目录恢复；兼容 busybox（flock 无 -w、构建 SIGPIPE）；中文列宽在 bash 4+ 上修正；测试改为具名用例。
#  V0.1.0: 首个完整版本，提供 VPS 初始化、安全接管、网络调优与日常服务管理
# ============================================================

# ── 解释器守卫：本脚本依赖 bash（数组 / [[ ]] / here-string 等）──
# 仅用 POSIX 语法编写，确保在 ash/dash 下也能解析并 fail-fast。
if [ -z "$BASH_VERSION" ]; then
    if command -v bash >/dev/null 2>&1; then
        exec bash "$0" "$@"
    fi
    echo "本脚本需要 bash 运行，当前 shell 不是 bash 且系统未安装 bash。"
    echo "请先安装 bash 后重试："
    echo "  Alpine:   apk add bash"
    echo "  OpenWrt:  opkg update && opkg install bash"
    echo "  Debian:   apt-get install -y bash"
    echo "  CentOS:   yum install -y bash"
    exit 1
fi

SSHD_CONFIG="/etc/ssh/sshd_config"
SSHD_MANAGED_BEGIN="# BEGIN QUENCH SSH SETTINGS"
SSHD_MANAGED_END="# END QUENCH SSH SETTINGS"
# 优先使用 /root/.ssh/authorized_keys，兼容系统预装公钥路径
AUTH_KEYS="${HOME}/.ssh/authorized_keys"
[ "$(id -u)" = "0" ] && AUTH_KEYS="/root/.ssh/authorized_keys"
QUENCH_DATA_DIR="/var/lib/quench"
# shellcheck disable=SC2034 # used by management modules in the concatenated release script
QUENCH_BACKUP_DIR="$QUENCH_DATA_DIR/backups"
# shellcheck disable=SC2034 # used by management modules in the concatenated release script
QUENCH_VERSION_DIR="$QUENCH_DATA_DIR/versions"
QUENCH_AUDIT_LOG="/var/log/quench-audit.log"
QUENCH_BACKUP_KEEP="${QUENCH_BACKUP_KEEP:-20}"
case "$QUENCH_BACKUP_KEEP" in ''|*[!0-9]*) QUENCH_BACKUP_KEEP=20 ;; esac
[ "$QUENCH_BACKUP_KEEP" -ge 1 ] || QUENCH_BACKUP_KEEP=20

if [ -n "${NO_COLOR:-}" ] || [ "${TERM:-}" = "dumb" ] || [ ! -t 1 ]; then
    RED="" GREEN="" YELLOW="" BLUE="" CYAN="" BOLD="" DIM="" NC=""
else
    RED=$'\033[0;31m'
    GREEN=$'\033[0;32m'
    YELLOW=$'\033[1;33m'
    BLUE=$'\033[0;34m'
    CYAN=$'\033[0;36m'
    BOLD=$'\033[1m'
    DIM=$'\033[2m'
    NC=$'\033[0m'
fi

info()  { echo -e "  ${GREEN}✓${NC}  $1"; }
warn()  { echo -e "  ${YELLOW}!${NC}  $1"; }
error() { echo -e "  ${RED}×${NC}  $1"; }

# 统一的二选一输入：返回 0 表示得到合法答案（目标变量为 y / n），
# 返回 1 表示 EOF / 读取失败；不能把读取失败当作按 Enter 接受默认值。
# 不启动、延长或取消任何回滚计时器，最终是否保留变更仍由原调用方验证。
ui_read_yes_no() {
    local QUENCH_YN_TARGET="$1" QUENCH_YN_PROMPT="$2" QUENCH_YN_DEFAULT="${3:-n}" QUENCH_YN_REPLY
    [[ "$QUENCH_YN_TARGET" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]] || return 1
    case "$QUENCH_YN_TARGET" in QUENCH_YN_*) return 1 ;; esac
    printf -v "$QUENCH_YN_TARGET" '%s' ''
    case "$QUENCH_YN_DEFAULT" in y|n) ;; *) error "确认提示的默认值必须是 y 或 n" >&2; return 1 ;; esac
    while true; do
        if ! IFS= read -r -p "$QUENCH_YN_PROMPT" QUENCH_YN_REPLY; then
            warn "输入已结束或中断，本次确认未完成；不会自动接受默认值。" >&2
            return 1
        fi
        # 与普通 read 一样接受首尾空白，但不接受 yy / y n / 任意前缀。
        QUENCH_YN_REPLY="${QUENCH_YN_REPLY#"${QUENCH_YN_REPLY%%[![:space:]]*}"}"
        QUENCH_YN_REPLY="${QUENCH_YN_REPLY%"${QUENCH_YN_REPLY##*[![:space:]]}"}"
        case "${QUENCH_YN_REPLY:-$QUENCH_YN_DEFAULT}" in
            [yY]|[yY][eE][sS]) printf -v "$QUENCH_YN_TARGET" '%s' y; return 0 ;;
            [nN]|[nN][oO]) printf -v "$QUENCH_YN_TARGET" '%s' n; return 0 ;;
            *) error "输入无效，请输入 y 或 n（也支持 yes / no），或按 Enter 使用提示中的默认值。" >&2 ;;
        esac
    done
}

audit_action() {
    local ACTION="$1" RESULT="${2:-INFO}" SOURCE_IP="local"
    [ -n "${SSH_CONNECTION:-}" ] && SOURCE_IP=$(echo "$SSH_CONNECTION" | awk '{print $1}')
    mkdir -p "$(dirname "$QUENCH_AUDIT_LOG")" 2>/dev/null || true
    printf '%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$RESULT" "$SOURCE_IP" "$ACTION" \
        2>/dev/null >> "$QUENCH_AUDIT_LOG" || true
    chmod 600 "$QUENCH_AUDIT_LOG" 2>/dev/null || true
}

# 兼容 dumb 终端（OpenWrt / tmux 等不支持 clear 的环境）
safe_clear() {
    if [ -n "${TERM:-}" ] && [ "$TERM" != "dumb" ]; then
        clear 2>/dev/null || true
    fi
}

systemd_available() {
    command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]
}

# ── 临时资源登记表与信号处理 ──────────────────────────────
# 主程序原来没有 EXIT trap：Ctrl+C 会把 mktemp 出来的中间文件留在 /tmp，
# 其中包括 sshd_config 的完整副本。这里登记，退出时兜底清理。
# 各处原有的显式 rm 一律保留，重复删除无害。
#
# 登记表必须落在文件里，不能放变量：调用方几乎都是 X=$(mktemp ...) 这种命令
# 替换，子 shell 里对变量的追加出了子 shell 就没了；追加到文件则父进程可见。
QUENCH_TMP_REGISTRY=""

quench_tmp_registry_init() {
    [ -z "$QUENCH_TMP_REGISTRY" ] || return 0
    # 登记表自身用裸 mktemp：它就是登记的载体，不能反过来登记自己。
    QUENCH_TMP_REGISTRY=$(mktemp "${TMPDIR:-/tmp}/.quench-registry.XXXXXX" 2>/dev/null) || {
        QUENCH_TMP_REGISTRY=""
        return 1
    }
    chmod 600 "$QUENCH_TMP_REGISTRY" 2>/dev/null || true
}

quench_tmp_register() {
    [ -n "$QUENCH_TMP_REGISTRY" ] || return 0
    local ENTRY
    for ENTRY in "$@"; do
        [ -n "$ENTRY" ] || continue
        printf '%s\n' "$ENTRY" >> "$QUENCH_TMP_REGISTRY" 2>/dev/null || true
    done
}

# 只清理确实位于临时目录下的路径，绝不按登记表盲删：
# 登记表里可能混入同目录暂存文件（/etc、/var/lib 下），那些由各自的显式 rm 负责。
quench_tmp_cleanup() {
    local ENTRY BASE REGISTRY="$QUENCH_TMP_REGISTRY"
    [ -n "$REGISTRY" ] && [ -f "$REGISTRY" ] || return 0
    BASE="${TMPDIR:-/tmp}"; BASE="${BASE%/}"
    QUENCH_TMP_REGISTRY=""
    while IFS= read -r ENTRY; do
        [ -n "$ENTRY" ] || continue
        case "$ENTRY" in
            *'..'*) continue ;;
            "$BASE"/*|/tmp/*|/var/tmp/*) ;;
            *) continue ;;
        esac
        rm -rf -- "$ENTRY" 2>/dev/null || true
    done < "$REGISTRY"
    rm -f "$REGISTRY" 2>/dev/null || true
}

# mktemp 包装：创建并登记。参数与 mktemp 一致。
quench_mktemp() {
    local PATH_VALUE
    # 省略模板时给一个带 quench 前缀的默认值：/tmp 里出现残留时能一眼看出
    # 是谁留下的，也便于登记表的临时目录守卫做前缀核对。
    [ "$#" -gt 0 ] || set -- "${TMPDIR:-/tmp}/quench.XXXXXX"
    PATH_VALUE=$(mktemp "$@") || return 1
    quench_tmp_register "$PATH_VALUE"
    printf '%s\n' "$PATH_VALUE"
}

quench_mktemp_d() {
    local PATH_VALUE
    [ "$#" -gt 0 ] || set -- "${TMPDIR:-/tmp}/quench.XXXXXX"
    PATH_VALUE=$(mktemp -d "$@") || return 1
    quench_tmp_register "$PATH_VALUE"
    printf '%s\n' "$PATH_VALUE"
}

# 信号处理。安装一次，模块临时接管 INT 后必须用 quench_restore_signal_traps
# 恢复，而不是 `trap - INT`——后者会重置成默认动作，把兜底清理一起丢掉。
QUENCH_TRAPS_INSTALLED=0

quench_signal_cleanup() {
    quench_tmp_cleanup
    exit 130
}

quench_install_signal_traps() {
    quench_tmp_registry_init || return 0
    trap quench_tmp_cleanup EXIT
    trap quench_signal_cleanup INT TERM HUP
    QUENCH_TRAPS_INSTALLED=1
}

quench_restore_signal_traps() {
    if [ "$QUENCH_TRAPS_INSTALLED" = 1 ]; then
        trap quench_signal_cleanup INT TERM HUP
    else
        trap - INT TERM HUP
    fi
}

# ── 防断联回滚计时器：启动与句柄 ──────────────────────────
# 计时器必须活过“当前登录会话消失”，那正是它存在的唯一理由。
# nohup 只让进程忽略 SIGHUP；systemd-logind 在 KillUserProcesses=yes 时
# 是按会话 cgroup 整片回收的，非 root 用户 sudo 进来时连 root 进程一起带走
# （KillExcludeUsers 默认只排除 root 自己登录的会话）。
# setsid 只改 POSIX 会话、不改 cgroup 归属，挡不住这种回收，因此不作为修复手段；
# 且 `setsid cmd &` 的 $! 可能是 setsid 自身的 PID，会破坏取消逻辑。
# 所以：systemd 环境交给 system 级 transient unit（落在 system.slice 自己的
# cgroup 里，与登录会话无关）；非 systemd 环境没有 logind，nohup 已经足够。
SAFETY_PID=""
SAFETY_SCRIPT=""
SAFETY_UNIT=""

# ── 配置变更事务锁 ────────────────────────────────────────
# 两个 Quench 会话同时改 sshd_config / 防火墙会互相覆盖，而且各自的防断联
# 计时器会回滚掉对方的快照。所有走 safety_arm 的高危变更共用这一把锁。
# 只在“变更事务”期间持有：只读菜单、状态刷新、后台版本检测都不受影响。
# 用固定 fd：bash 3.2 不支持 exec {VAR}>（实测报 exec: {FD}: not found），
# 而本脚本的解释器守卫允许在老 bash 上运行。全脚本的 fd 分配集中记在这里，
# 因为这几把锁可能同时持有，编号不能撞车：
#   7 = BBR 线路校准锁（bbr.sh）
#   8 = nft 转发锁（nft.sh）
#   9 = 配置变更事务锁（本文件）
# 同一进程重复进入直接复用（Quench 同时只维护一笔事务，不存在真正的嵌套）。
QUENCH_TXN_LOCK_FILE="${QUENCH_TXN_LOCK_FILE:-/run/lock/quench-config.lock}"
QUENCH_TXN_LOCK_HELD=0
QUENCH_TXN_LOCK_MODE=""

# 带超时地拿 flock。不能用 `flock -w N`：busybox 的 flock 只认 -sxnu，没有 -w，
# 在 Alpine / OpenWrt 上会直接报参数错误，于是所有加锁的写入全部被拒绝。
# 用 -n 轮询实现等待，util-linux 与 busybox 都支持。
flock_wait() {
    local FD="$1" WAIT="${2:-10}" I=0
    while :; do
        flock -n "$FD" 2>/dev/null && return 0
        I=$((I + 1))
        [ "$I" -lt "$WAIT" ] || return 1
        sleep 1
    done
}

txn_lock_acquire() {
    [ "$QUENCH_TXN_LOCK_HELD" = 1 ] && return 0
    mkdir -p "$(dirname "$QUENCH_TXN_LOCK_FILE")" 2>/dev/null || true
    # 注意不能写 `exec 9>file 2>/dev/null`：exec 不带命令时，重定向作用于当前
    # shell，那一句会把整个进程的 stderr 永久指向 /dev/null，之后所有报错全部消失。
    # 用花括号把 2>/dev/null 限定在打开锁文件这一步。
    if command -v flock >/dev/null 2>&1 && { exec 9>"$QUENCH_TXN_LOCK_FILE"; } 2>/dev/null; then
        if flock_wait 9 "${QUENCH_TXN_LOCK_WAIT:-10}"; then
            QUENCH_TXN_LOCK_HELD=1
            QUENCH_TXN_LOCK_MODE="flock"
            return 0
        fi
        exec 9>&-
        error "另一个 Quench 会话正在修改配置，请等它结束后重试"
        return 1
    fi
    # 缺少 flock、或锁文件打不开时，退回原子 mkdir 锁，而不是直接放行。
    # 高危变更不能因为少一个工具就失去互斥——那正是两个会话互相覆盖的入口。
    txn_lock_mkdir_acquire
}

txn_lock_mkdir_acquire() {
    local DIR="${QUENCH_TXN_LOCK_FILE}.d" OWNER I
    for I in 1 2; do
        if mkdir "$DIR" 2>/dev/null; then
            # mkdir 成功后立刻写 pid。写不进去就放弃锁：一个没有 pid 的锁目录
            # 无法与“正在取锁”区分，会让后来者永远等待。
            if ! printf '%s\n' "$$" > "$DIR/pid" 2>/dev/null; then
                rmdir "$DIR" 2>/dev/null || true
                error "无法写入事务锁持有者信息：$DIR"
                return 1
            fi
            QUENCH_TXN_LOCK_HELD=1
            QUENCH_TXN_LOCK_MODE="mkdir"
            return 0
        fi
        OWNER=$(cat "$DIR/pid" 2>/dev/null || true)
        if printf '%s\n' "$OWNER" | grep -qE '^[0-9]+$'; then
            # 有 pid：持有者还活着就是真的有人在改；已消失才是陈旧锁
            kill -0 "$OWNER" 2>/dev/null && break
            rm -f "$DIR/pid" 2>/dev/null || true
            rmdir "$DIR" 2>/dev/null || break
            continue
        fi
        # 没有 pid 文件：另一个进程刚 mkdir 完、还没来得及写 pid。这不是陈旧锁，
        # 不能删——删了它就会两个进程同时持锁。只有目录已经空着放了很久
        # （持有者在 mkdir 和写 pid 之间就崩了）才当作遗骸清理。
        if [ -n "$(find "$DIR" -maxdepth 0 -mmin +1 2>/dev/null)" ]; then
            rmdir "$DIR" 2>/dev/null || break
            continue
        fi
        break
    done
    if [ ! -d "$DIR" ]; then
        error "无法创建事务锁目录：$DIR"
        error "拒绝在没有互斥保护的情况下修改配置"
        return 1
    fi
    error "另一个 Quench 会话正在修改配置，请等它结束后重试"
    return 1
}

txn_lock_release() {
    [ "$QUENCH_TXN_LOCK_HELD" = 1 ] || return 0
    case "$QUENCH_TXN_LOCK_MODE" in
        flock)
            flock -u 9 2>/dev/null || true
            exec 9>&-
            ;;
        mkdir)
            rm -f "${QUENCH_TXN_LOCK_FILE}.d/pid" 2>/dev/null || true
            rmdir "${QUENCH_TXN_LOCK_FILE}.d" 2>/dev/null || true
            ;;
    esac
    QUENCH_TXN_LOCK_HELD=0
    QUENCH_TXN_LOCK_MODE=""
}

# ── 不走 safety_arm 的配置写入：统一入口 ─────────────────
# 事务锁原来只保护 safety_arm 一族；SSH 端口迁移、用户、公钥、Fail2ban、换源
# 这些写入在锁外进行。而回滚快照是整套配置（含 sshd_config 等），一笔未确认的
# DNS 变更还在倒计时时，这里写下去的东西会被那笔回滚到期时原样覆盖回去。
# 所以这些写入必须：取锁（跨会话互斥）、核对遗留事务（别的会话有 armed 回滚
# 就拒绝）、并拒绝在本会话自己还有未确认回滚时进行。深度计数允许嵌套调用。
QUENCH_TXN_WRITE_DEPTH=0

txn_write_begin() {
    local LABEL="$1"
    if [ "$QUENCH_TXN_WRITE_DEPTH" -gt 0 ]; then
        QUENCH_TXN_WRITE_DEPTH=$((QUENCH_TXN_WRITE_DEPTH + 1))
        return 0
    fi
    txn_lock_acquire || return 1
    if ! txn_reconcile_stale; then
        txn_lock_release
        return 1
    fi
    if safety_timer_pending; then
        txn_lock_release
        error "本会话还有一笔未确认的变更，自动回滚仍在计时；它到期会覆盖掉这次修改"
        error "请先确认或回滚那笔变更，再进行：${LABEL}"
        return 1
    fi
    QUENCH_TXN_WRITE_DEPTH=1
}

txn_write_end() {
    [ "$QUENCH_TXN_WRITE_DEPTH" -gt 0 ] || return 0
    QUENCH_TXN_WRITE_DEPTH=$((QUENCH_TXN_WRITE_DEPTH - 1))
    [ "$QUENCH_TXN_WRITE_DEPTH" -gt 0 ] || txn_lock_release
    return 0
}

# ── 事务记录（只写盘，不打扰）──────────────────────────────
# 崩溃或断线的会话不会留下任何进程内线索，新进程也就看不见它布下的回滚计时器。
# 这里把事务落到磁盘，供“回滚中心 → 检查未完成的变更”事后查看。
# 启动时不扫描、不提示、不自动删除任何回滚脚本：那些脚本可能仍会正常触发。
# 记录一旦成为遗留事务检查的依据，就不再只是诊断信息：写不进去，下一个会话
# 就看不到这笔未确认的变更，也就挡不住它的回滚覆盖新配置。因此写入失败必须
# 让整笔事务失败。
QUENCH_TXN_DIR="${QUENCH_TXN_DIR:-$QUENCH_DATA_DIR/transactions}"
QUENCH_TXN_FILE=""

# $3 可选：该事务依赖的配置快照。备份轮换据此跳过它——待确认、恢复中、恢复失败的
# 事务都还要靠这份快照回滚，按数量清理会把它删掉，回滚就直接失败。
txn_record_begin() {
    local LABEL="$1" SCRIPT="$2" SNAPSHOT="${3:-}"
    mkdir -p "$QUENCH_TXN_DIR" 2>/dev/null || {
        error "无法创建事务记录目录：$QUENCH_TXN_DIR"
        return 1
    }
    chmod 700 "$QUENCH_TXN_DIR" 2>/dev/null || true
    QUENCH_TXN_FILE="$QUENCH_TXN_DIR/$$-$(date +%s)-${RANDOM}.txn"
    {
        printf 'LABEL=%s\n' "$LABEL"
        printf 'SCRIPT=%s\n' "$SCRIPT"
        printf 'UNIT=%s\n' "${SAFETY_UNIT:-}"
        printf 'TIMER_PID=%s\n' "${SAFETY_PID:-}"
        printf 'QUENCH_PID=%s\n' "$$"
        printf 'STARTED=%s\n' "$(date '+%Y-%m-%d %H:%M:%S')"
        printf 'SNAPSHOT=%s\n' "$SNAPSHOT"
    } > "$QUENCH_TXN_FILE" 2>/dev/null || {
        rm -f "$QUENCH_TXN_FILE" 2>/dev/null || true
        QUENCH_TXN_FILE=""
        error "无法写入事务记录，拒绝在无法追踪的状态下开始变更"
        return 1
    }
    chmod 600 "$QUENCH_TXN_FILE" 2>/dev/null || true
}

txn_record_end() {
    [ -n "${QUENCH_TXN_FILE:-}" ] || return 0
    rm -f "$QUENCH_TXN_FILE" 2>/dev/null || true
    QUENCH_TXN_FILE=""
}

txn_record_field() {
    sed -n "s/^$2=//p" "$1" 2>/dev/null | head -1
}

# 三个回滚脚本生成器（通用配置、IPv6、出口源地址）共用的状态与信号协议：
#   倒计时阶段：TERM/INT = 取消，退出 0。
#   恢复阶段：写 <脚本>.restoring，忽略 TERM/INT；任何退出都经 rollback_finish 收尾——
#   成功删掉标记和脚本自身，失败删掉标记、写 <脚本>.failed、保留脚本。EXIT 兜底保证
#   mktemp/解压之类的提前退出也算失败，而不是留下一个永远“正在恢复”的标记。
# $1 脚本路径，$2 倒计时秒数；输出脚本开头，生成器接着写恢复正文，并以 rollback_finish "\$RC" 结束。
safety_script_prologue() {
    local SCRIPT_Q DELAY="$2"
    printf -v SCRIPT_Q '%q' "$1"
    case "$DELAY" in ''|*[!0-9]*) return 1 ;; esac
    cat <<EOF
#!/bin/bash
SELF=$SCRIPT_Q
MARKER="\$SELF.restoring"
FAILED="\$SELF.failed"
LOG="\$SELF.log"
ROLLBACK_STEP="初始化恢复"
ROLLBACK_SLEEP_PID=""
rollback_note() { printf '%s %s\n' "\$(date '+%Y-%m-%d %H:%M:%S')" "\$*"; }
rollback_step() { ROLLBACK_STEP="\$*"; rollback_note "STEP: \$*"; }
rollback_fail() { RC=1; rollback_note "FAILED: \${*:-\$ROLLBACK_STEP}"; }
rollback_cancel_wait() {
    [ -z "\$ROLLBACK_SLEEP_PID" ] || kill "\$ROLLBACK_SLEEP_PID" 2>/dev/null || true
    exit 0
}
rollback_finish() {
    trap - EXIT
    rm -f "\$MARKER"
    if [ "\$1" -eq 0 ]; then
        rollback_note "RESULT: SUCCESS"
        rm -f "\$SELF" "\$FAILED"
    else
        rollback_note "RESULT: FAILED (last step: \$ROLLBACK_STEP)"
        : > "\$FAILED"
    fi
    logger -t quench "回滚结束：\${SELF}，退出码 \${1}，日志：\$LOG" >/dev/null 2>&1 || true
    exit "\$1"
}
trap rollback_cancel_wait TERM INT
if [ "\${1:-}" != --now ]; then
    sleep $DELAY &
    ROLLBACK_SLEEP_PID=\$!
    wait "\$ROLLBACK_SLEEP_PID" || exit 0
fi
trap '' TERM INT
: > "\$MARKER"
trap 'rollback_finish 1' EXIT
# 自动和手动执行都由脚本自己记录；外层重定向不再吞掉恢复现场。
if (umask 077; : >> "\$LOG") && chmod 600 "\$LOG"; then
    exec >> "\$LOG" 2>&1
else
    printf '无法写入回滚日志：%s；继续恢复，错误输出保留到终端 / 服务日志。\n' "\$LOG" >&2
fi
rm -f "\$FAILED"
rollback_note "BEGIN: \$SELF"
EOF
}

safety_launch_timer() {
    local SCRIPT="$1" UNIT
    SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
    [ -f "$SCRIPT" ] || return 1
    if systemd_available && command -v systemd-run >/dev/null 2>&1; then
        UNIT="quench-rollback-$$-$(date +%s)-${RANDOM}"
        # --collect 需要 systemd 236+，不支持时退回不带该参数的写法。
        # SendSIGKILL=no + 足够长的 TimeoutStopSec：脚本进入恢复阶段后会忽略 TERM，
        # systemctl stop 必须等它自己跑完，而不是超时后 SIGKILL 打断恢复。
        if systemd-run --quiet --collect --unit="$UNIT" \
                --property=SendSIGKILL=no --property=TimeoutStopSec=300 /bin/bash "$SCRIPT" >/dev/null 2>&1 \
            || systemd-run --quiet --unit="$UNIT" \
                --property=SendSIGKILL=no --property=TimeoutStopSec=300 /bin/bash "$SCRIPT" >/dev/null 2>&1; then
            SAFETY_UNIT="$UNIT"
            SAFETY_SCRIPT="$SCRIPT"
            return 0
        fi
        warn "systemd-run 启动失败，回退到 nohup；若登录会话被 logind 回收，自动回滚可能不会执行"
    fi
    nohup bash "$SCRIPT" >/dev/null 2>&1 &
    SAFETY_PID=$!
    SAFETY_SCRIPT="$SCRIPT"
}

# 主菜单品牌字幅
quench_art_banner() {
    ui_refresh_dimensions
    printf '%s' "${RED}${BOLD}"
    if [ "$BOX_W" -ge 56 ]; then
        cat << 'BANNER_WIDE_EOF'
 ██████╗ ██╗   ██╗███████╗███╗   ██╗ ██████╗██╗  ██╗
██╔═══██╗██║   ██║██╔════╝████╗  ██║██╔════╝██║  ██║
██║   ██║██║   ██║█████╗  ██╔██╗ ██║██║     ███████║
██║▄▄ ██║██║   ██║██╔══╝  ██║╚██╗██║██║     ██╔══██║
╚██████╔╝╚██████╔╝███████╗██║ ╚████║╚██████╗██║  ██║
 ╚══▀▀═╝  ╚═════╝ ╚══════╝╚═╝  ╚═══╝ ╚═════╝╚═╝  ╚═╝
BANNER_WIDE_EOF
    else
        local TITLE="QUENCH" PAD=$(( (BOX_W - 6) / 2 ))
        [ "$PAD" -lt 0 ] && PAD=0
        printf '%*s%s\n' "$PAD" '' "$TITLE"
    fi
    printf '%s' "${NC}"
}

# ── 可见宽度计算（纯 bash，中文=2，ASCII=1）────────────────
# 原来每次调用起一个 python3；一屏菜单调 14 次，低配 VPS 上要一两秒。
# 而 Alpine / OpenWrt 常常没有 python3，早期的退化分支把中文按 1 列算，
# 整个界面会错位 —— 恰恰是本脚本主打支持的系统。
#
# 关键坑：printf '%d' "'字" 的返回值随 bash 版本和 locale 而变——
#   bash 4.2+ 且 UTF-8 locale：返回码点（用 = 30056）
#   bash 3.2 或单字节 locale ：返回该字符 UTF-8 编码的首字节（用 = 0xE7）
# 两种都必须支持：只按其中一种写，另一种上所有中文宽度都是错的。
# 启动时探测一次，之后走对应的判宽表。
QUENCH_VIS_MODE=""

vis_probe_mode() {
    local V
    printf -v V '%d' "'用" 2>/dev/null || V=0
    [ "$V" -ge 0 ] || V=$(( -V ))
    if [ "$V" -gt 255 ]; then printf 'codepoint\n'; else printf 'byte\n'; fi
}

# 码点判宽：East Asian Width 为 W/F 的区段返回 0（宽 2 列）。
# 有意不含 0x2500-0x25FF（制表符、● ◆ 等几何图形）与 0x2713（✓）这类
# ambiguous 字符——终端按 1 列渲染，本脚本界面正是这么用的。
vis_codepoint_is_wide() {
    local V="$1"
    [ "$V" -ge 4352 ] || return 1
    if   [ "$V" -le 4447 ];  then return 0   # 1100-115F 谚文字母
    elif [ "$V" -lt 11904 ]; then return 1
    elif [ "$V" -le 12350 ]; then return 0   # 2E80-303E CJK 部首/康熙/中文标点
    elif [ "$V" -lt 12353 ]; then return 1
    elif [ "$V" -le 19903 ]; then return 0   # 3041-4DBF 假名/CJK 扩展 A
    elif [ "$V" -lt 19968 ]; then return 1
    elif [ "$V" -le 40959 ]; then return 0   # 4E00-9FFF CJK 统一表意
    elif [ "$V" -le 42191 ]; then return 0   # A000-A4CF 彝文
    elif [ "$V" -lt 44032 ]; then return 1
    elif [ "$V" -le 55203 ]; then return 0   # AC00-D7A3 谚文音节
    elif [ "$V" -lt 63744 ]; then return 1
    elif [ "$V" -le 64255 ]; then return 0   # F900-FAFF CJK 兼容表意
    elif [ "$V" -lt 65040 ]; then return 1
    elif [ "$V" -le 65049 ]; then return 0   # FE10-FE19 竖排标点
    elif [ "$V" -lt 65072 ]; then return 1
    elif [ "$V" -le 65135 ]; then return 0   # FE30-FE6F CJK 兼容形式
    elif [ "$V" -lt 65280 ]; then return 1
    elif [ "$V" -le 65376 ]; then return 0   # FF00-FF60 全角标点（，：（）等）
    elif [ "$V" -lt 65504 ]; then return 1
    elif [ "$V" -le 65510 ]; then return 0   # FFE0-FFE6 全角符号
    elif [ "$V" -lt 127744 ]; then return 1
    elif [ "$V" -le 128591 ]; then return 0  # 1F300-1F64F emoji
    elif [ "$V" -lt 129280 ]; then return 1
    elif [ "$V" -le 129791 ]; then return 0  # 1F900-1F9FF 补充 emoji
    elif [ "$V" -lt 131072 ]; then return 1
    elif [ "$V" -le 262141 ]; then return 0  # 20000-3FFFD CJK 扩展 B 及以上
    fi
    return 1
}

# 首字节判宽（非 UTF-8 locale 下按字节遍历时使用）：
#   <0x80        ASCII                                   宽 1
#   0x80-0xBF    UTF-8 续字节                             宽 0
#   0xC2-0xE2    拉丁/希腊/西里尔、符号、制表、几何图形    宽 1
#   0xE3-0xED    CJK 标点、假名、汉字、谚文                宽 2
#   0xEE         私用区                                   宽 1
#   0xEF         全角标点                                 宽 2
#   >=0xF0       四字节（emoji 等）                        宽 2
vis_leadbyte_width() {
    local B="$1"
    if   [ "$B" -lt 128 ]; then printf '1\n'
    elif [ "$B" -le 191 ]; then printf '0\n'
    elif [ "$B" -le 226 ]; then printf '1\n'
    elif [ "$B" -le 237 ]; then printf '2\n'
    elif [ "$B" -eq 238 ]; then printf '1\n'
    elif [ "$B" -eq 239 ]; then printf '2\n'
    else printf '2\n'
    fi
}

vis_len() {
    local TEXT="$1" LEN=0 I CH V
    [ -n "$QUENCH_VIS_MODE" ] || QUENCH_VIS_MODE=$(vis_probe_mode)
    for ((I=0; I<${#TEXT}; I++)); do
        CH="${TEXT:I:1}"
        printf -v V '%d' "'$CH" 2>/dev/null || V=63
        if [ "$QUENCH_VIS_MODE" = codepoint ]; then
            if vis_codepoint_is_wide "$V"; then LEN=$((LEN + 2)); else LEN=$((LEN + 1)); fi
        else
            V=$(( V & 255 ))
            if   [ "$V" -lt 128 ]; then LEN=$((LEN + 1))
            elif [ "$V" -le 191 ]; then :
            elif [ "$V" -le 226 ]; then LEN=$((LEN + 1))
            elif [ "$V" -le 237 ]; then LEN=$((LEN + 2))
            elif [ "$V" -eq 238 ]; then LEN=$((LEN + 1))
            elif [ "$V" -eq 239 ]; then LEN=$((LEN + 2))
            else LEN=$((LEN + 2))
            fi
        fi
    done
    printf '%s\n' "$LEN"
}

# ── 响应式终端布局 ────────────────────────────────────────
BOX_W=64
UI_COMPACT=0
APP_UI_TITLE="VPS INIT/MANAGEMENT TOOLS"
APP_VERSION="V0.1.22"
APP_AUTHOR="Boyang"

# 一屏菜单会调用本函数约 20 次。原来每次都 fork 一个 grep 判断格式、
# 再 fork 一个 tput 取宽度。宽度在两次 SIGWINCH 之间不会变，缓存即可。
QUENCH_COLS_CACHE=""

ui_invalidate_dimensions() { QUENCH_COLS_CACHE=""; }

ui_refresh_dimensions() {
    local COLS="${COLUMNS:-}"
    # COLUMNS 可用就直接用：读变量不 fork，而且调用方（含测试）可以逐次改它。
    # 只有 COLUMNS 不可用时才退回 tput，并把那次结果缓存到下一个 SIGWINCH。
    case "$COLS" in
        ''|*[!0-9]*)
            if [ -z "$QUENCH_COLS_CACHE" ]; then
                QUENCH_COLS_CACHE=$(tput cols 2>/dev/null || echo 80)
                case "$QUENCH_COLS_CACHE" in ''|*[!0-9]*) QUENCH_COLS_CACHE=80 ;; esac
            fi
            COLS="$QUENCH_COLS_CACHE"
            ;;
    esac
    [ "$COLS" -gt 76 ] && COLS=76
    [ "$COLS" -lt 36 ] && COLS=36
    BOX_W=$COLS
    UI_COMPACT=0
    if [ "$BOX_W" -lt 66 ]; then UI_COMPACT=1; fi
}

ui_repeat() {
    local CHAR="$1" COUNT="$2" i
    for ((i=0; i<COUNT; i++)); do printf '%s' "$CHAR"; done
}

box_top() { ui_refresh_dimensions; printf '%s' "${BOLD}${CYAN}"; ui_repeat "━" "$BOX_W"; printf '%s\n' "$NC"; }
box_bot() { printf '%s' "${BOLD}${CYAN}"; ui_repeat "━" "$BOX_W"; printf '%s\n' "$NC"; }
box_sep() { printf '%s' "${DIM}${CYAN}"; ui_repeat "─" "$BOX_W"; printf '%s\n' "$NC"; }

# 普通内容行：PLAIN=纯文本(算宽度)  COLORED=带色码(显示用)
# 用法: box_line "纯文本" "带色码文本"
box_line() {
    local COLORED="${2:-$1}"
    echo -e "$COLORED"
}

# ── 内层分隔线（与主框线同宽对齐，dim 青，统一替代各处 seq 1 38）──
menu_div() { ui_refresh_dimensions; printf '%s' "${DIM}${CYAN}"; ui_repeat "─" "$BOX_W"; printf '%s\n' "$NC"; }

app_header_line() {
    echo -e "  ${DIM}${APP_UI_TITLE}  ·  ${APP_VERSION}  ·  ${APP_AUTHOR}${NC}"
}

# ── 段标题（❯ 前缀，统一替代 [xxx] 方括号风格）──
menu_group() { echo -e "  ${CYAN}${BOLD}◆ ${1}${NC}"; }

# ── 菜单项（统一缩进与配色）。用法: menu_item "1" "用户管理" [颜色]──
menu_item() {
    local KEY="$1" LABEL="$2" COL="${3:-$GREEN}"
    echo -e "    ${COL}${BOLD}${KEY}${NC}  ${LABEL}"
}

menu_pair() {
    local K1="$1" L1="$2" K2="${3:-}" L2="${4:-}" COL1="${5:-$GREEN}" COL2="${6:-$GREEN}"
    ui_refresh_dimensions
    if [ "$UI_COMPACT" = "1" ] || [ -z "$K2" ]; then
        menu_item "$K1" "$L1" "$COL1"
        [ -n "$K2" ] && menu_item "$K2" "$L2" "$COL2"
        return
    fi
    local LEFT="${K1}  ${L1}" TARGET=$((BOX_W / 2 - 3)) LEN PAD
    LEN=$(vis_len "$LEFT"); PAD=$((TARGET - LEN)); [ "$PAD" -lt 2 ] && PAD=2
    printf '    %s%s%s' "$COL1$BOLD" "$K1" "$NC"
    printf '  %s' "$L1"
    printf '%*s' "$PAD" ''
    printf '%s%s%s  %s\n' "$COL2$BOLD" "$K2" "$NC" "$L2"
}

status_pair() {
    local L1="$1" V1="$2" S1="$3" L2="${4:-}" V2="${5:-}" S2="${6:-}" D1 D2 C1 C2
    case "$S1" in active|running|yes|on|已启用|运行中) C1="$GREEN" ;; inactive|stopped|no|off|已停止) C1="$RED" ;; *) C1="$YELLOW" ;; esac
    case "$S2" in active|running|yes|on|已启用|运行中) C2="$GREEN" ;; inactive|stopped|no|off|已停止) C2="$RED" ;; *) C2="$YELLOW" ;; esac
    D1="${C1}●${NC}"; D2="${C2}●${NC}"
    ui_refresh_dimensions
    if [ "$UI_COMPACT" = "1" ] || [ -z "$L2" ]; then
        echo -e "  $D1  ${DIM}${L1}${NC}  ${BOLD}${V1}${NC}"
        [ -n "$L2" ] && echo -e "  $D2  ${DIM}${L2}${NC}  ${BOLD}${V2}${NC}"
        return
    fi
    local PLAIN="●  ${L1}  ${V1}" TARGET=$((BOX_W / 2)) LEN PAD
    LEN=$(vis_len "$PLAIN"); PAD=$((TARGET - LEN)); [ "$PAD" -lt 2 ] && PAD=2
    echo -en "  $D1  ${DIM}${L1}${NC}  ${BOLD}${V1}${NC}"
    printf '%*s' "$PAD" ''
    echo -e "$D2  ${DIM}${L2}${NC}  ${BOLD}${V2}${NC}"
}

ui_hint() { echo -e "  ${DIM}› $1${NC}"; }
ui_prompt() { printf '  %s›%s %s' "$CYAN$BOLD" "$NC" "$1"; }
ui_pause() { echo ""; read -rp "$(ui_prompt "${1:-按 Enter 返回}")" _; }
ui_continue() { echo ""; read -rp "$(ui_prompt '按 Enter 继续')" _; }


# ── 通用编辑器（兼容 Alpine/OpenWrt 等精简系统）────────────
get_editor() {
    for ed in nano vi vim; do
        command -v "$ed" &>/dev/null && echo "$ed" && return
    done
    echo "vi"  # 最后兜底，几乎所有系统都有 vi
}

open_editor() {
    local FILE="$1"
    local ED; ED=$(get_editor)
    if ! command -v "$ED" &>/dev/null; then
        # vi 也没有，尝试安装 nano
        warn "未找到编辑器，尝试安装 nano..."
        pkg_install nano &>/dev/null || pkg_install vim &>/dev/null || true
        ED=$(get_editor)
    fi
    "$ED" "$FILE"
}

# ── 确保 sysctl 可用（Alpine 需要 procps 或 sysctl 包）────
# 加载 nf_conntrack 模块（中转/落地机需要）
ensure_conntrack_module() {
    lsmod 2>/dev/null | grep -q "^nf_conntrack" && return 0
    modprobe nf_conntrack 2>/dev/null
}

ensure_sysctl() {
    command -v sysctl &>/dev/null && return 0
    warn "sysctl 未找到，正在安装..."
    if command -v apk &>/dev/null; then
        apk add --no-cache procps 2>/dev/null || apk add --no-cache sysctl 2>/dev/null || true
    else
        pkg_install procps 2>/dev/null || true
    fi
    command -v sysctl &>/dev/null && return 0
    error "sysctl 安装失败，请手动执行：apk add procps"
    return 1
}


# 统一标题栏
print_header() {
    safe_clear
    echo ""
    box_top
    app_header_line
    echo -e "  ${BOLD}${CYAN}$1${NC}"
    box_bot
    echo ""
}


# ── 兼容工具函数（支持 BusyBox / Alpine）─────────────────

# 替代 grep -oP '(?:maxrate|rate) \K\S+'
# 替代 grep -oE 'initcwnd [0-9]+' | awk '{print $2}'
# 检测服务管理器并重启 SSH
restart_ssh() {
    sshd_effective_reset
    if systemd_available; then
        systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null
    elif command -v rc-service &>/dev/null; then
        rc-service sshd restart 2>/dev/null || rc-service ssh restart 2>/dev/null
    elif command -v service &>/dev/null; then
        service ssh restart 2>/dev/null || service sshd restart 2>/dev/null
    else
        return 1
    fi
}

# 检测服务管理器并重启 fail2ban
restart_fail2ban() {
    if systemd_available; then
        systemctl restart fail2ban 2>/dev/null && return 0
    fi
    if command -v rc-service &>/dev/null; then
        rc-service fail2ban restart 2>/dev/null && return 0
    fi
    if command -v service &>/dev/null; then
        service fail2ban restart 2>/dev/null && return 0
    fi
    [ -x /etc/init.d/fail2ban ] && /etc/init.d/fail2ban restart 2>/dev/null
}

# 检测服务管理器并启动/停止 fail2ban
start_fail2ban() {
    # 确保 socket 目录存在（tmpfs 重启后会消失）
    mkdir -p /var/run/fail2ban 2>/dev/null
    chmod 755 /var/run/fail2ban 2>/dev/null

    # 写入 tmpfiles.d 确保重启后自动创建目录
    if command -v systemd-tmpfiles &>/dev/null; then
        echo "d /var/run/fail2ban 0755 root root -" > /etc/tmpfiles.d/fail2ban.conf 2>/dev/null
        systemd-tmpfiles --create /etc/tmpfiles.d/fail2ban.conf 2>/dev/null || true
    fi

    # 优先尝试 systemctl，失败则回退 service / rc-service
    if systemd_available; then
        systemctl start fail2ban 2>/dev/null && return 0
    fi
    if command -v rc-service &>/dev/null; then
        rc-service fail2ban start 2>/dev/null && return 0
    fi
    if command -v service &>/dev/null; then
        service fail2ban start 2>/dev/null && return 0
    fi
    # 最后回退：直接调用 init.d 脚本
    [ -x /etc/init.d/fail2ban ] && /etc/init.d/fail2ban start 2>/dev/null
}
stop_fail2ban() {
    if systemd_available; then
        systemctl stop fail2ban 2>/dev/null && return 0
    fi
    if command -v rc-service &>/dev/null; then
        rc-service fail2ban stop 2>/dev/null && return 0
    fi
    if command -v service &>/dev/null; then
        service fail2ban stop 2>/dev/null && return 0
    fi
    [ -x /etc/init.d/fail2ban ] && /etc/init.d/fail2ban stop 2>/dev/null
}

# ── 系统检测工具 ──────────────────────────────────────────

# 检测包管理器
pkg_install() {
    local PKG="$1"
    if command -v apt-get &>/dev/null; then
        apt-get update -qq 2>/dev/null
        apt-get install -y "$PKG" 2>/dev/null
    elif command -v apk &>/dev/null; then
        apk add --no-cache "$PKG" 2>/dev/null
    elif command -v yum &>/dev/null; then
        yum install -y "$PKG" 2>/dev/null
    elif command -v dnf &>/dev/null; then
        dnf install -y "$PKG" 2>/dev/null
    elif command -v pacman &>/dev/null; then
        pacman -Syu --needed --noconfirm "$PKG" 2>/dev/null
    else
        return 1
    fi
}

pkg_remove() {
    local PKG="$1"
    if command -v apt-get &>/dev/null; then
        apt-get remove -y "$PKG" 2>/dev/null
    elif command -v apk &>/dev/null; then
        apk del "$PKG" 2>/dev/null
    elif command -v yum &>/dev/null; then
        yum remove -y "$PKG" 2>/dev/null
    elif command -v dnf &>/dev/null; then
        dnf remove -y "$PKG" 2>/dev/null
    else
        return 1
    fi
}

# 通用服务启用（开机自启）
# 返回真实状态。systemd 分支原来把 enable 的失败 || true 吞掉，于是
# “当前能跑但重启后不会自启”的服务被当成安装成功。
svc_enable() {
    local SVC="$1"
    if systemd_available; then
        systemctl unmask "$SVC" 2>/dev/null || true
        systemctl enable "$SVC" --quiet 2>/dev/null || return 1
        return 0
    elif command -v rc-update &>/dev/null; then
        rc-update add "$SVC" default 2>/dev/null || return 1
        return 0
    elif command -v update-rc.d &>/dev/null; then
        update-rc.d "$SVC" enable 2>/dev/null || return 1
        return 0
    fi
    # 没有任何服务管理器：调用方自行决定要不要在意
    return 1
}

svc_disable() {
    local SVC="$1"
    if command -v systemctl &>/dev/null; then
        systemctl disable "$SVC" --quiet 2>/dev/null
    elif command -v rc-update &>/dev/null; then
        rc-update del "$SVC" 2>/dev/null
    fi
}

# 通用服务 start/stop/restart 封装（systemd / OpenRC / sysvinit）
# OpenRC 服务名常带不同后缀，systemd 用 .service；调用方传裸名即可。
# 获取默认出口网卡：ip route get 比 awk '/^default/' 更准
# （多默认路由 / 策略路由 / IPv6-only 时不易取错），失败回退旧法
default_iface() {
    local DEV
    DEV=$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
    [ -z "$DEV" ] && DEV=$(ip -6 route get 2606:4700:4700::1111 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
    [ -z "$DEV" ] && DEV=$(ip route 2>/dev/null | awk '/^default/{print $5; exit}')
    echo "$DEV"
}

svc_start() {
    local SVC="$1"
    if systemd_available; then
        systemctl start "$SVC" 2>/dev/null
    elif command -v rc-service &>/dev/null; then
        rc-service "$SVC" start 2>/dev/null
    elif command -v service &>/dev/null; then
        service "$SVC" start 2>/dev/null
    else
        return 1
    fi
}

svc_stop() {
    local SVC="$1"
    if systemd_available; then
        systemctl stop "$SVC" 2>/dev/null
    elif command -v rc-service &>/dev/null; then
        rc-service "$SVC" stop 2>/dev/null
    elif command -v service &>/dev/null; then
        service "$SVC" stop 2>/dev/null
    else
        return 1
    fi
}

svc_restart() {
    local SVC="$1"
    if systemd_available; then
        systemctl restart "$SVC" 2>/dev/null
    elif command -v rc-service &>/dev/null; then
        rc-service "$SVC" restart 2>/dev/null
    elif command -v service &>/dev/null; then
        service "$SVC" restart 2>/dev/null
    else
        return 1
    fi
}

# 通用服务 is-active 检测
svc_is_active() {
    local SVC="$1"
    if command -v systemctl &>/dev/null; then
        systemctl is-active --quiet "$SVC" 2>/dev/null
    elif command -v rc-service &>/dev/null; then
        rc-service "$SVC" status &>/dev/null
    elif command -v service &>/dev/null; then
        service "$SVC" status &>/dev/null
    else
        return 1
    fi
}

# systemctl daemon-reload 兼容（OpenRC 不需要）
svc_daemon_reload() {
    command -v systemctl &>/dev/null && systemctl daemon-reload 2>/dev/null || true
}

# Privilege handling runs after the complete script has loaded (main.sh).
# Exiting here truncates process-substitution downloads and produces curl (23).

# ── 通用工具函数 ──────────────────────────────────────────
# sshd -T 每次都要解析整份配置，是主菜单最贵的一次 fork，而一屏要问三次
# （Port / PasswordAuthentication / PubkeyAuthentication）。缓存整份输出，
# 在改写 sshd_config（restart_ssh）和每轮主菜单开头失效即可。
QUENCH_SSHD_EFFECTIVE_CACHE=""
QUENCH_SSHD_CACHE_LOADED=0

sshd_effective_reset() {
    QUENCH_SSHD_EFFECTIVE_CACHE=""
    QUENCH_SSHD_CACHE_LOADED=0
}

# 调用方几乎都是 VALUE=$(get_config X) 这种命令替换，子 shell 里填好的缓存
# 出了子 shell 就没了。所以热路径必须在父 shell 里先装载一次，之后的子 shell
# 才能继承到已填好的变量、直接命中。
sshd_effective_reload() {
    QUENCH_SSHD_EFFECTIVE_CACHE=""
    QUENCH_SSHD_CACHE_LOADED=1
    command -v sshd >/dev/null 2>&1 || return 0
    QUENCH_SSHD_EFFECTIVE_CACHE=$(sshd -T 2>/dev/null || true)
}

sshd_effective_value() {
    local KEY="$1" VALUE
    command -v sshd >/dev/null 2>&1 || return 1
    if [ "$QUENCH_SSHD_CACHE_LOADED" != 1 ]; then
        QUENCH_SSHD_EFFECTIVE_CACHE=$(sshd -T 2>/dev/null || true)
        QUENCH_SSHD_CACHE_LOADED=1
    fi
    [ -n "$QUENCH_SSHD_EFFECTIVE_CACHE" ] || return 1
    VALUE=$(printf '%s\n' "$QUENCH_SSHD_EFFECTIVE_CACHE" \
        | awk -v k="$KEY" 'tolower($1) == tolower(k) {print $2; exit}')
    [ -n "$VALUE" ] || return 1
    printf '%s\n' "$VALUE"
}

get_config() {
    local VALUE
    VALUE=$(sshd_effective_value "$1" 2>/dev/null || true)
    [ -n "$VALUE" ] && { printf '%s\n' "$VALUE"; return 0; }
    grep -E "^[[:space:]]*$1[[:space:]]" "$SSHD_CONFIG" 2>/dev/null \
        | tail -1 | awk '{print $2}'
}

# 返回 sshd 当前应当对外开放的端口，每行一个。未完成迁移时优先返回新旧双端口。
ssh_effective_ports() {
    local STATE_FILE="${SSH_PORT_STATE_FILE:-$QUENCH_DATA_DIR/ssh-port-migration.state}"
    local OLD="" NEW="" PORTS=""
    if [ -r "$STATE_FILE" ]; then
        OLD=$(awk -F= '$1 == "OLD_PORT" && $2 ~ /^[0-9]+$/ {print $2; exit}' "$STATE_FILE")
        NEW=$(awk -F= '$1 == "NEW_PORT" && $2 ~ /^[0-9]+$/ {print $2; exit}' "$STATE_FILE")
        if [ -n "$OLD" ] && [ -n "$NEW" ]; then
            printf '%s\n%s\n' "$OLD" "$NEW"
            return 0
        fi
    fi
    if command -v sshd >/dev/null 2>&1; then
        PORTS=$(sshd -T 2>/dev/null | awk '$1 == "port" && $2 ~ /^[0-9]+$/ && !seen[$2]++ {print $2}')
    fi
    if [ -z "$PORTS" ]; then
        OLD=$(get_config Port 2>/dev/null || true)
        [ -n "$OLD" ] && PORTS="$OLD"
    fi
    if [ -z "$PORTS" ] && [ -n "${SSH_CONNECTION:-}" ]; then
        OLD=$(printf '%s\n' "$SSH_CONNECTION" | awk '{print $4}')
        [[ "$OLD" =~ ^[0-9]+$ ]] && PORTS="$OLD"
    fi
    printf '%s\n' "${PORTS:-22}"
}

ssh_effective_ports_csv() {
    ssh_effective_ports | awk 'NF && !seen[$1]++ {if (out != "") out=out ","; out=out $1} END {print out}'
}

# 目标 authorized_keys 一律显式传入；省略时才回落到全局 AUTH_KEYS。
# 以前这些函数只读全局变量，调用方靠 `local AUTH_KEYS` 的动态作用域来“换用户”，
# 谁改动一下调用顺序，公钥就会被写到 root 头上。
ssh_key_count() {
    local AUTH_FILE="${1:-$AUTH_KEYS}" COUNT
    COUNT=$(grep -cE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2|sk-ssh|sk-ecdsa|ssh-dss) ' "$AUTH_FILE" 2>/dev/null || true)
    case "$COUNT" in
        ''|*[!0-9]*) printf '0\n' ;;
        *) printf '%s\n' "$COUNT" ;;
    esac
}

set_config_file() {
    local FILE="$1" KEY="$2" VALUE="$3"
    local BODY BLOCK TMP
    [ -f "$FILE" ] || : > "$FILE"
    BODY=$(quench_mktemp) || return 1
    BLOCK=$(quench_mktemp) || { rm -f "$BODY"; return 1; }
    TMP=$(quench_mktemp) || { rm -f "$BODY" "$BLOCK"; return 1; }

    awk -v begin="$SSHD_MANAGED_BEGIN" -v end="$SSHD_MANAGED_END" '
        $0 == begin {in_block=1; next}
        $0 == end {in_block=0; next}
        !in_block {print}
    ' "$FILE" > "$BODY"

    awk -v begin="$SSHD_MANAGED_BEGIN" -v end="$SSHD_MANAGED_END" -v key="$KEY" '
        $0 == begin {in_block=1; next}
        $0 == end {in_block=0; next}
        in_block {
            line=$0
            sub(/^[[:space:]]+/, "", line)
            split(line, fields, /[[:space:]]+/)
            if (line != "" && fields[1] != key) print line
        }
    ' "$FILE" > "$BLOCK"

    {
        echo "$SSHD_MANAGED_BEGIN"
        cat "$BLOCK"
        echo "${KEY} ${VALUE}"
        echo "$SSHD_MANAGED_END"
        echo ""
        cat "$BODY"
    } > "$TMP"
    mv "$TMP" "$FILE"
    rm -f "$BODY" "$BLOCK"
}

# 回滚被 Quench 覆盖的配置文件，并接管备份文件的生命周期。
# EXISTED != yes 表示改动前本就没有该文件，删掉新写入的内容即可。
# 恢复失败时保留备份并明确告警，绝不因为 cp 失败而删掉用户原有配置。
restore_backup_or_remove() {
    local BACKUP="$1" TARGET="$2" EXISTED="$3"
    if [ "$EXISTED" != yes ]; then
        rm -f "$TARGET" "$BACKUP"
        return 0
    fi
    # 原子替换而不是 cp：cp 覆盖活配置时写到一半失败会留下截断文件，
    # 而这里正是“出错之后”的恢复路径，再截断一次就没有退路了。
    if atomic_replace_file "$BACKUP" "$TARGET"; then
        rm -f "$BACKUP"
        return 0
    fi
    error "无法恢复 ${TARGET}，已保留备份：${BACKUP}"
    error "请立即手动执行：cp ${BACKUP} ${TARGET}"
    return 1
}

# 用同目录临时文件 + rename 原子替换目标文件。
# 直接 cp 覆盖活配置时，写到一半失败会留下被截断的文件（把 sshd_config 写坏 = 断联）；
# rename(2) 保证目标在任何时刻要么是旧内容、要么是新内容。
# 临时文件必须与目标同目录：跨文件系统的 mv 会退化成 copy+unlink，重新引入非原子窗口。
# rename 会换掉 inode，所以显式沿用目标原有权限与属主；目标不存在时用 DEFAULT_MODE。
# 已知不保留：ACL 与 xattr；SELinux 上下文靠 restorecon 尽力恢复。
atomic_replace_file() {
    local SOURCE="$1" TARGET="$2" DEFAULT_MODE="${3:-0644}" DIR TMP MODE OWNER
    [ -f "$SOURCE" ] || return 1
    DIR=$(dirname "$TARGET")
    mkdir -p "$DIR" || return 1
    TMP=$(mktemp "$DIR/.quench-stage.XXXXXX") || return 1
    if ! cat "$SOURCE" > "$TMP"; then
        rm -f "$TMP"
        return 1
    fi
    if [ -e "$TARGET" ]; then
        MODE=$(stat -c '%a' "$TARGET" 2>/dev/null || stat -f '%Lp' "$TARGET" 2>/dev/null || true)
        OWNER=$(stat -c '%u:%g' "$TARGET" 2>/dev/null || stat -f '%u:%g' "$TARGET" 2>/dev/null || true)
    fi
    chmod "${MODE:-$DEFAULT_MODE}" "$TMP" 2>/dev/null || true
    if [ -n "${OWNER:-}" ]; then
        chown "$OWNER" "$TMP" 2>/dev/null || true
    fi
    if ! mv "$TMP" "$TARGET"; then
        rm -f "$TMP"
        return 1
    fi
    if command -v restorecon >/dev/null 2>&1; then
        restorecon "$TARGET" >/dev/null 2>&1 || true
    fi
    return 0
}

# 用备份原子恢复目标。与 atomic_replace_file 的属性来源相反：
# 备份是 cp -p 从原文件复制的，带着原权限；而此刻目标往往已被删除或改坏，
# 拿它当属性来源会把权限改成默认值。
atomic_restore_file() {
    local SOURCE="$1" TARGET="$2" MODE OWNER
    [ -f "$SOURCE" ] || return 1
    MODE=$(stat -c '%a' "$SOURCE" 2>/dev/null || stat -f '%Lp' "$SOURCE" 2>/dev/null || true)
    OWNER=$(stat -c '%u:%g' "$SOURCE" 2>/dev/null || stat -f '%u:%g' "$SOURCE" 2>/dev/null || true)
    atomic_replace_file "$SOURCE" "$TARGET" "${MODE:-0644}" || return 1
    if [ -n "$MODE" ]; then chmod "$MODE" "$TARGET" 2>/dev/null || true; fi
    if [ -n "$OWNER" ]; then chown "$OWNER" "$TARGET" 2>/dev/null || true; fi
}

backup_config() {
    local BACKUP
    BACKUP="$SSHD_CONFIG.bak.$(date +%Y%m%d_%H%M%S)"
    # cp 失败时绝不能仍然记下备份路径并报告成功：apply_and_restart 会以为
    # 有回滚点，真回滚时读到的却是不存在或残缺的文件。
    if ! cp "$SSHD_CONFIG" "$BACKUP"; then
        LAST_SSHD_BACKUP=""
        error "SSH 配置备份失败：$BACKUP"
        return 1
    fi
    LAST_SSHD_BACKUP="$BACKUP"   # 供 apply_and_restart 失败时回滚
    info "配置已备份：$BACKUP"
}

apply_and_restart() {
    # 失败时自动回滚到最近备份，避免把自己锁在外面
    # 返回 0 = 已回滚并验证通过；非 0 = 恢复未确认。
    _ssh_rollback() {
        if [ -z "${LAST_SSHD_BACKUP:-}" ] || [ ! -f "$LAST_SSHD_BACKUP" ]; then
            error "未找到可回滚的备份，请立即手动检查 SSH 配置！"
            return 1
        fi
        if ! atomic_replace_file "$LAST_SSHD_BACKUP" "$SSHD_CONFIG"; then
            error "回滚写入失败，sshd_config 保持原样，请立即手动恢复备份：$LAST_SSHD_BACKUP"
            return 1
        fi
        warn "已回滚 sshd_config 到备份：$LAST_SSHD_BACKUP"
        if sshd -t 2>/dev/null && restart_ssh; then
            info "已用备份配置恢复 SSH 服务 ✓"
            return 0
        fi
        error "回滚后仍异常，请立即手动检查 sshd_config 与 SSH 服务！"
        return 1
    }
    # 三态返回，调用方据此决定安全网去留：
    #   0 = 已生效
    #   1 = 失败，但已确认恢复到变更前状态（可以取消计时器）
    #   2 = 失败且恢复未确认（必须保留计时器、快照与事务记录）
    if ! sshd -t 2>/dev/null; then
        error "配置文件语法错误，自动回滚中..."
        _ssh_rollback || return 2
        return 1
    fi
    if restart_ssh; then
        info "SSH 服务已重启 ✓"
        return 0
    fi
    error "SSH 服务重启失败，自动回滚中..."
    _ssh_rollback || return 2
    return 1
}

list_keys() {
    local AUTH_FILE="${1:-$AUTH_KEYS}"
    if [ ! -f "$AUTH_FILE" ] || ! grep -qE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2|sk-ssh|sk-ecdsa|ssh-dss) ' "$AUTH_FILE" 2>/dev/null; then
        echo -e "  ${YELLOW}（暂无公钥）${NC}"
        return 1
    fi
    local i=1
    while IFS= read -r line; do
        if echo "$line" | grep -qE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2|sk-ssh|sk-ecdsa|ssh-dss) '; then
            local TYPE COMMENT FINGER
            TYPE=$(echo "$line" | awk '{print $1}')
            COMMENT=$(echo "$line" | awk '{print $3}')
            FINGER=$(echo "$line" | ssh-keygen -lf /dev/stdin 2>/dev/null | awk '{print $2}' || echo "N/A")
            echo -e "  ${GREEN}[$i]${NC} ${BOLD}$TYPE${NC}"
            echo -e "      ${DIM}指纹：${NC}${BLUE}$FINGER${NC}"
            echo -e "      ${DIM}备注：${NC}${YELLOW}${COMMENT:-（无备注）}${NC}"
            echo ""
            i=$((i+1))
        fi
    done < "$AUTH_FILE"
    return 0
}

ufw_port_rule_present() {
    local PORT="$1" ACTIONS="${2:-ALLOW|LIMIT}" SCOPE="${3:-any}"
    LC_ALL=C ufw status 2>/dev/null | awk -v spec="${PORT}/tcp" -v actions="$ACTIONS" -v scope="$SCOPE" '
        $1 == spec {
            action_pos=0
            for (i=2; i<=NF; i++) {
                if ($i ~ "^(" actions ")$") {action_pos=i; break}
            }
            broad=(action_pos && ($(action_pos + 1) == "Anywhere" || ($(action_pos + 1) == "IN" && $(action_pos + 2) == "Anywhere")))
            if (action_pos && (scope != "broad" || broad)) found=1
        }
        END {exit !found}
    '
}

firewall_port_ready() {
    local PORT="$1" CHECKED=false FAILED=false FIREWALLD_ZONE=""
    if command -v ufw >/dev/null 2>&1 && LC_ALL=C ufw status 2>/dev/null | grep -q 'Status: active'; then
        CHECKED=true
        if ! ufw_port_rule_present "$PORT" \
            || ufw_port_rule_present "$PORT" 'DENY|REJECT' broad; then
            FAILED=true
        fi
    fi
    if command -v firewall-cmd >/dev/null 2>&1 && svc_is_active firewalld; then
        CHECKED=true
        declare -F fw_firewalld_zone >/dev/null 2>&1 && FIREWALLD_ZONE=$(fw_firewalld_zone)
        FIREWALLD_ZONE="${FIREWALLD_ZONE:-public}"
        firewall-cmd --zone="$FIREWALLD_ZONE" --query-port="${PORT}/tcp" >/dev/null 2>&1 || FAILED=true
    fi
    if [ "$CHECKED" = false ] && command -v iptables >/dev/null 2>&1; then
        local RULES
        RULES=$(iptables -L INPUT --line-numbers 2>/dev/null \
            | grep -vc "^Chain\|^num\|^$\|ACCEPT.*all.*anywhere.*anywhere")
        if [ "$RULES" -gt 0 ]; then
            CHECKED=true
            iptables -C INPUT -p tcp --dport "$PORT" -j ACCEPT >/dev/null 2>&1 \
                || iptables -C INPUT -p tcp --dport "$PORT" -m comment --comment vps-quench-ssh -j ACCEPT >/dev/null 2>&1 \
                || FAILED=true
        fi
    fi
    [ "$FAILED" = false ]
}

firewall_allow_port() {
    local PORT="$1"
    local UFW_ACTIVE=false FIREWALLD_ACTIVE=false IPTABLES_ACTIVE=false FAILED=false FIREWALLD_ZONE="" SSH_FW_MODE

    command -v ufw &>/dev/null && LC_ALL=C ufw status 2>/dev/null | grep -q "Status: active" && UFW_ACTIVE=true
    command -v firewall-cmd &>/dev/null && svc_is_active firewalld && FIREWALLD_ACTIVE=true
    # UFW 与 firewalld 最终也会生成 iptables/nftables 规则；已有上层后端时，
    # 不再把这些规则误判成需要单独维护的“原生 iptables”。
    if [ "$UFW_ACTIVE" = false ] && [ "$FIREWALLD_ACTIVE" = false ] \
        && command -v iptables &>/dev/null; then
        local RULES
        RULES=$(iptables -L INPUT --line-numbers 2>/dev/null \
            | grep -vc "^Chain\|^num\|^$\|ACCEPT.*all.*anywhere.*anywhere")
        [ "$RULES" -gt 0 ] && IPTABLES_ACTIVE=true
    fi

    if [ "$UFW_ACTIVE" = false ] && [ "$FIREWALLD_ACTIVE" = false ] && [ "$IPTABLES_ACTIVE" = false ]; then
        info "未检测到活跃防火墙，跳过端口放行"
        return 0
    fi

    echo ""
    warn "检测到活跃防火墙，是否自动放行新端口 ${PORT}/tcp？"
    ui_read_yes_no FW_CONFIRM "  自动放行？(Y/n，默认Y): " y || return 1
    FW_CONFIRM="${FW_CONFIRM:-y}"
    if ! echo "$FW_CONFIRM" | grep -qiE '^y(es)?$'; then
        if firewall_port_ready "$PORT"; then
            info "端口 ${PORT}/tcp 已有有效防火墙放行规则"
            return 0
        fi
        error "未检测到 ${PORT}/tcp 的有效放行规则，拒绝继续修改 SSH"
        return 1
    fi

    if [ "$UFW_ACTIVE" = true ]; then
        SSH_FW_MODE=$(fw_ssh_mode_get) || return 1
        if fw_ufw_set_ssh_port "$PORT" "$SSH_FW_MODE" \
            && fw_ufw_ssh_rule_ready "$PORT" "$SSH_FW_MODE"; then
            info "ufw 已放行 ${PORT}/tcp（$(fw_ssh_mode_label)）✓"
        else
            error "ufw 的 ${PORT}/tcp 规则未通过 $SSH_FW_MODE 模式验证"
            FAILED=true
        fi
    fi
    if [ "$FIREWALLD_ACTIVE" = true ]; then
        declare -F fw_firewalld_zone >/dev/null 2>&1 && FIREWALLD_ZONE=$(fw_firewalld_zone)
        FIREWALLD_ZONE="${FIREWALLD_ZONE:-public}"
        if firewall-cmd --permanent --zone="$FIREWALLD_ZONE" --add-port="${PORT}/tcp" 2>/dev/null \
            && firewall-cmd --reload 2>/dev/null \
            && firewall-cmd --zone="$FIREWALLD_ZONE" --query-port="${PORT}/tcp" >/dev/null 2>&1; then
            info "firewalld 已放行 ${PORT}/tcp ✓"
        else
            error "firewalld 放行 ${PORT}/tcp 失败"
            FAILED=true
        fi
    fi
    if [ "$IPTABLES_ACTIVE" = true ]; then
        if [ ! -f /etc/iptables/rules.v4 ]; then
            error "检测到原生 iptables 规则，但未找到 /etc/iptables/rules.v4 持久化文件"
            warn "请先手动持久放行 ${PORT}/tcp，否则重启后可能无法 SSH"
            FAILED=true
        elif iptables -I INPUT -p tcp --dport "$PORT" -m comment --comment vps-quench-ssh -j ACCEPT 2>/dev/null \
            && iptables-save > /etc/iptables/rules.v4; then
            info "iptables 已放行并持久化 ${PORT}/tcp ✓"
        else
            error "iptables 放行 ${PORT}/tcp 失败"
            FAILED=true
        fi
    fi
    [ "$FAILED" = false ] && firewall_port_ready "$PORT"
}
