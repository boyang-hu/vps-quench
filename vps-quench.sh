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
# ══════════════════════════════════════════════════════════
#  功能模块
# ══════════════════════════════════════════════════════════

show_keys() {
    local AUTH_FILE="${1:-}"
    [ -n "$AUTH_FILE" ] || { error "内部错误：show_keys 未收到目标 authorized_keys 路径"; return 1; }
    print_header "查看已有公钥"
    list_keys "$AUTH_FILE"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
add_key() {
    local RC
    txn_write_begin "添加 SSH 公钥" || return 1
    add_key_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

add_key_locked() {
    local AUTH_FILE="${1:-}"
    [ -n "$AUTH_FILE" ] || { error "内部错误：add_key 未收到目标 authorized_keys 路径"; return 1; }
    print_header "添加 SSH 公钥"
    echo -e "  请粘贴公钥内容（以 ssh-ed25519 / ssh-rsa 等开头）"
    echo -e "  粘贴完成后按 ${BOLD}Enter${NC}，再按 ${BOLD}Ctrl+D${NC} 结束输入："
    echo ""
    menu_div
    local PUBKEY_INPUT
    PUBKEY_INPUT=$(cat)
    menu_div
    echo ""

    PUBKEY_INPUT=${PUBKEY_INPUT%$'\r'}
    if [ -z "$PUBKEY_INPUT" ]; then
        warn "未输入任何内容，已取消。"
        return
    fi
    if [ "$(printf '%s\n' "$PUBKEY_INPUT" | wc -l | tr -d ' ')" -ne 1 ] \
        || ! printf '%s\n' "$PUBKEY_INPUT" | grep -qE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp(256|384|521)|sk-ssh-ed25519@openssh.com|sk-ecdsa-sha2-nistp256@openssh.com) [A-Za-z0-9+/=]+([[:space:]].*)?$'; then
        error "公钥格式不正确；每次只能添加一把 Ed25519/RSA/ECDSA/FIDO 公钥。"
        return
    fi

    mkdir -p "$(dirname "$AUTH_FILE")"
    chmod 700 "$(dirname "$AUTH_FILE")"

    # 检查是否已存在相同公钥（取类型+主体比较，忽略备注差异）
    local KEY_BODY
    KEY_BODY=$(echo "$PUBKEY_INPUT" | awk '{print $1, $2}')
    if grep -qF "$KEY_BODY" "$AUTH_FILE" 2>/dev/null; then
        warn "该公钥已存在，跳过添加（避免重复）"
        return
    fi

    echo "$PUBKEY_INPUT" >> "$AUTH_FILE"
    chmod 600 "$AUTH_FILE"

    local TOTAL
    TOTAL=$(ssh_key_count "$AUTH_FILE")
    info "公钥已添加！当前共 $TOTAL 个公钥 ✓"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
delete_key() {
    local RC
    txn_write_begin "删除 SSH 公钥" || return 1
    delete_key_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

delete_key_locked() {
    local AUTH_FILE="${1:-}"
    [ -n "$AUTH_FILE" ] || { error "内部错误：delete_key 未收到目标 authorized_keys 路径"; return 1; }
    print_header "删除 SSH 公钥"

    if ! list_keys "$AUTH_FILE"; then
        return
    fi

    menu_div
    read -rp "  请输入要删除的编号（直接回车取消）: " DEL_NUM
    [ -z "$DEL_NUM" ] && { warn "已取消。"; return; }

    if ! echo "$DEL_NUM" | grep -qE '^[0-9]+$'; then
        error "无效编号。"; return
    fi

    local i=1 TARGET_LINE=""
    while IFS= read -r line; do
        if echo "$line" | grep -qE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2|sk-ssh|sk-ecdsa|ssh-dss) '; then
            if [ "$i" -eq "$DEL_NUM" ]; then TARGET_LINE="$line"; break; fi
            i=$((i+1))
        fi
    done < "$AUTH_FILE"

    if [ -z "$TARGET_LINE" ]; then
        error "编号 $DEL_NUM 不存在。"; return
    fi

    echo ""
    warn "即将删除以下公钥："
    echo -e "  ${RED}$(echo "$TARGET_LINE" | awk '{print $1, $3}')${NC}"
    echo ""
    ui_read_yes_no CONFIRM "  确认删除？(Y/n，默认Y): " y || return 1
    [ -z "${CONFIRM}" ] && CONFIRM="y"
    if ! echo "${CONFIRM}" | grep -qiE '^y(es)?$'; then warn "已取消"; return; fi

    # 取公钥主体（类型+base64）作为匹配依据，避免尾部空格/备注差异导致删除失败
    local KEY_BODY
    KEY_BODY=$(echo "$TARGET_LINE" | awk '{print $1, $2}')
    grep -vF "$KEY_BODY" "$AUTH_FILE" > "${AUTH_FILE}.tmp" || true
    mv "${AUTH_FILE}.tmp" "$AUTH_FILE"
    chmod 600 "$AUTH_FILE"
    info "公钥已删除 ✓"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
generate_key() {
    local RC
    txn_write_begin "生成 SSH 密钥对" || return 1
    generate_key_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

generate_key_locked() {
    local AUTH_FILE="${1:-}"
    [ -n "$AUTH_FILE" ] || { error "内部错误：generate_key 未收到目标 authorized_keys 路径"; return 1; }
    print_header "生成 SSH 密钥对"

    echo -e "  选择密钥类型："
    menu_item "1" "Ed25519  ${DIM}推荐，更安全更短${NC}"
    menu_item "2" "RSA 4096"
    menu_item "0" "返回上级" "$RED"
    echo ""
    read -rp "$(ui_prompt '选择密钥类型 [0-2]: ')" KEY_TYPE_CHOICE

    case "$KEY_TYPE_CHOICE" in
        0) return ;;
        1) KEY_TYPE="ed25519"; KEY_BITS="" ;;
        2) KEY_TYPE="rsa";     KEY_BITS="-b 4096" ;;
        *) warn "无效选项，已取消。"; return ;;
    esac

    echo ""
    read -rp "  输入密钥备注（如 mypc@home，直接回车跳过）: " KEY_COMMENT
    KEY_COMMENT="${KEY_COMMENT:-ssh-key-$(date +%Y%m%d)}"

    local TMP_DIR KEY_FILE OLD_UMASK
    # 私钥只允许落在 mktemp -d 创建的 0700 目录里。
    # 可预测的 /tmp/quench_tmp_$$ 兜底会让本机攻击者预建目录并读走私钥，故不再保留。
    OLD_UMASK=$(umask)
    umask 077
    if ! TMP_DIR=$(quench_mktemp_d "${TMPDIR:-/tmp}/quench-keygen.XXXXXX"); then
        umask "$OLD_UMASK"
        error "无法创建安全的临时目录，已中止密钥生成。"
        return 1
    fi
    KEY_FILE="$TMP_DIR/id_${KEY_TYPE}"

    echo ""
    info "正在生成 $KEY_TYPE 密钥对..."

    # shellcheck disable=SC2086 # KEY_BITS intentionally expands to "-b 4096" for RSA only.
    if ! ssh-keygen -t "$KEY_TYPE" $KEY_BITS -C "$KEY_COMMENT" -f "$KEY_FILE" -N "" -q 2>/dev/null; then
        error "密钥生成失败。"; rm -rf "$TMP_DIR"; umask "$OLD_UMASK"; return 1
    fi

    local PUBKEY PRIVKEY FINGER
    PUBKEY=$(cat "${KEY_FILE}.pub")
    PRIVKEY=$(cat "$KEY_FILE")
    FINGER=$(ssh-keygen -lf "${KEY_FILE}.pub" 2>/dev/null | awk '{print $2}')

    print_header "密钥生成完成 — 请复制保存"

    echo -e "  ${DIM}类型：${NC}${BOLD}$KEY_TYPE${NC}   ${DIM}备注：${NC}${YELLOW}$KEY_COMMENT${NC}"
    echo -e "  ${DIM}指纹：${NC}${BLUE}$FINGER${NC}"
    echo ""
    echo -e "  ${BOLD}${RED}┌─── 私钥（仅显示一次，请立即复制！）───┐${NC}"
    echo ""
    echo "$PRIVKEY"
    echo ""
    echo -e "  ${BOLD}${RED}└────────────────────────────────────────┘${NC}"
    echo ""
    echo -e "  ${BOLD}${GREEN}┌─── 公钥（可添加到服务器）─────────────┐${NC}"
    echo ""
    echo "$PUBKEY"
    echo ""
    echo -e "  ${BOLD}${GREEN}└────────────────────────────────────────┘${NC}"
    echo ""
    menu_div
    warn "私钥请立即复制到本地保存，关闭后无法找回！"
    menu_div
    echo ""

    ui_read_yes_no ADD_CONFIRM "  是否将公钥添加到本服务器？(Y/n，默认Y): " y || {
        rm -rf "$TMP_DIR"
        umask "$OLD_UMASK"
        return 1
    }
    [ -z "${ADD_CONFIRM}" ] && ADD_CONFIRM="y"
    if echo "${ADD_CONFIRM}" | grep -qiE '^y(es)?$'; then
        mkdir -p "$(dirname "$AUTH_FILE")"; chmod 700 "$(dirname "$AUTH_FILE")"
        local KEY_BODY
        KEY_BODY=$(echo "$PUBKEY" | awk '{print $1, $2}')
        if grep -qF "$KEY_BODY" "$AUTH_FILE" 2>/dev/null; then
            warn "该公钥已存在于服务器，跳过添加"
        else
            echo "$PUBKEY" >> "$AUTH_FILE"; chmod 600 "$AUTH_FILE"
            local TOTAL
            TOTAL=$(ssh_key_count "$AUTH_FILE")
            echo ""
            info "公钥已添加到服务器！当前共 $TOTAL 个公钥 ✓"
        fi
    else
        warn "已跳过，公钥未添加到服务器。"
    fi

    rm -rf "$TMP_DIR"
    umask "$OLD_UMASK"
}

# 返回 0 只代表“已恢复且服务验证通过”。原来 restart 的结果被 || true 吞掉，
# 于是恢复其实没成功也报成功，调用方据此取消了安全网。
ssh_restore_last_backup() {
    [ -n "${LAST_SSHD_BACKUP:-}" ] && [ -f "$LAST_SSHD_BACKUP" ] || return 1
    atomic_replace_file "$LAST_SSHD_BACKUP" "$SSHD_CONFIG" || return 1
    sshd -t 2>/dev/null || return 1
    restart_ssh >/dev/null 2>&1 || return 1
}

ssh_apply_policy() {
    local LABEL="$1" PASSWORD="$2" KEYBOARD="$3" PUBKEY="$4" ROOT_LOGIN="$5" CANDIDATE APPLY_RC BASE_SUM
    CANDIDATE=$(quench_mktemp) || return 1
    cp "$SSHD_CONFIG" "$CANDIDATE" || { rm -f "$CANDIDATE"; return 1; }
    # 基准必须来自这份尚未改动的候选副本：对实时原文件算哈希，在“复制”和“算哈希”
    # 之间完成的另一笔写入会让基准等于新内容，核对就形同虚设。
    BASE_SUM=$(file_sha256 "$CANDIDATE" 2>/dev/null || true)
    [ -n "$BASE_SUM" ] || { rm -f "$CANDIDATE"; error "无法计算配置基准哈希，拒绝应用"; return 1; }
    set_config_file "$CANDIDATE" PasswordAuthentication "$PASSWORD"
    set_config_file "$CANDIDATE" KbdInteractiveAuthentication "$KEYBOARD"
    set_config_file "$CANDIDATE" PubkeyAuthentication "$PUBKEY"
    set_config_file "$CANDIDATE" PermitRootLogin "$ROOT_LOGIN"
    set_config_file "$CANDIDATE" PermitEmptyPasswords no
    if ! confirm_file_diff "$SSHD_CONFIG" "$CANDIDATE" "$LABEL"; then
        rm -f "$CANDIDATE"; warn "已取消，配置未修改"; return 1
    fi
    backup_config || { rm -f "$CANDIDATE"; return 1; }
    safety_arm ssh_login || { rm -f "$CANDIDATE"; return 1; }
    # 候选是在“等用户确认差异”之前从原文件派生的，那段时间没有持锁；
    # 另一会话完成的端口迁移等修改会被这份旧候选原样覆盖回去。取锁后核对原文件。
    if [ "$(file_sha256 "$SSHD_CONFIG" 2>/dev/null || true)" != "$BASE_SUM" ]; then
        rm -f "$CANDIDATE"; cancel_safety_timer
        error "sshd_config 在确认期间被其他操作修改，已放弃本次应用；请重新进入并确认新的差异"
        return 1
    fi
    if ! atomic_replace_file "$CANDIDATE" "$SSHD_CONFIG"; then
        rm -f "$CANDIDATE"; cancel_safety_timer; error "SSH 配置写入失败"; return 1
    fi
    rm -f "$CANDIDATE"
    apply_and_restart
    APPLY_RC=$?
    if [ "$APPLY_RC" -ne 0 ]; then
        if [ "$APPLY_RC" -eq 2 ]; then
            safety_release_after_failure unverified
        else
            safety_release_after_failure restored
        fi
        return 1
    fi
    local EFFECTIVE_ROOT
    EFFECTIVE_ROOT=$(get_config PermitRootLogin)
    [ "$ROOT_LOGIN" != prohibit-password ] || [ "$EFFECTIVE_ROOT" != without-password ] || EFFECTIVE_ROOT=prohibit-password
    if [ "$(get_config PasswordAuthentication)" != "$PASSWORD" ] \
        || [ "$(get_config KbdInteractiveAuthentication)" != "$KEYBOARD" ] \
        || [ "$(get_config PubkeyAuthentication)" != "$PUBKEY" ] \
        || [ "$EFFECTIVE_ROOT" != "$ROOT_LOGIN" ]; then
        error "sshd 最终生效值与目标策略不一致，正在恢复"
        if ssh_restore_last_backup; then
            safety_release_after_failure restored
        else
            safety_release_after_failure unverified
        fi
        return 1
    fi
    audit_action "$LABEL" SUCCESS
    info "$LABEL 已生效 ✓"
    safety_confirm
}

ssh_apply_recommended_policy() {
    local ADMIN="$1"
    user_ready_admin "$ADMIN" || { error "$ADMIN 不是已配置公钥的非 root 管理员"; return 1; }
    ssh_apply_policy "SSH 仅密钥并禁止 root 登录" no no yes no
}

set_login_mode() {
    print_header "SSH 登录策略"
    local CURRENT_PWD CURRENT_PUBKEY CURRENT_ROOT MODE ADMIN TOKEN
    CURRENT_PWD=$(get_config PasswordAuthentication)
    CURRENT_PUBKEY=$(get_config PubkeyAuthentication)
    CURRENT_ROOT=$(get_config PermitRootLogin)
    echo -e "  PasswordAuthentication : ${BOLD}${CURRENT_PWD:-未设置}${NC}"
    echo -e "  PubkeyAuthentication   : ${BOLD}${CURRENT_PUBKEY:-未设置}${NC}"
    echo -e "  PermitRootLogin        : ${BOLD}${CURRENT_ROOT:-未设置}${NC}"
    echo -e "  可接管管理员           : ${BOLD}$(user_ready_admin_count)${NC}"
    echo ""
    menu_div
    menu_item "1" "仅密钥 + 禁止 root SSH  ${DIM}推荐${NC}"
    menu_item "2" "密码 + 密钥，root 仅允许密钥"
    menu_item "3" "仅密钥，允许 root 使用密钥"
    menu_item "4" "密码 + 密钥并允许 root  ${RED}高风险${NC}" "$YELLOW"
    menu_item "0" "返回上级" "$RED"
    menu_div
    read -rp "$(ui_prompt '选择策略 [0-4]: ')" MODE
    case "$MODE" in
        1)
            ADMIN=$(user_select_ready_admin) || return
            warn "请先在另一个终端用 $ADMIN 的密钥登录，并成功执行 sudo -v。"
            read -rp "  测试完成后输入管理员用户名 $ADMIN: " TOKEN
            [ "$TOKEN" = "$ADMIN" ] || { warn "未确认，配置未修改"; return; }
            ssh_apply_recommended_policy "$ADMIN"
            ;;
        2) ssh_apply_policy "SSH 密码和密钥登录（root 仅密钥）" yes yes yes prohibit-password ;;
        3)
            ADMIN=$(user_select_ready_admin) || return
            ssh_apply_policy "SSH 仅密钥登录（允许 root 密钥）" no no yes prohibit-password
            ;;
        4)
            warn "该策略会允许 root 使用密码直接登录，暴力破解风险显著增加。"
            read -rp "  输入 ALLOW-ROOT 继续: " TOKEN
            [ "$TOKEN" = ALLOW-ROOT ] || { warn "已取消"; return; }
            ssh_apply_policy "SSH 密码和密钥登录（允许 root）" yes yes yes yes
            ;;
        0) return ;;
        *) warn "无效选项" ;;
    esac
}

SSH_PORT_STATE_FILE="${SSH_PORT_STATE_FILE:-$QUENCH_DATA_DIR/ssh-port-migration.state}"

ssh_port_valid() {
    [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge 1024 ] && [ "$1" -le 65535 ]
}

ssh_port_number_valid() {
    [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge 1 ] && [ "$1" -le 65535 ]
}

ssh_port_listening() {
    local PORT="$1"
    if command -v ss >/dev/null 2>&1; then
        ss -lnt 2>/dev/null | awk -v port=":$PORT" '$4 ~ port "$" {found=1} END {exit !found}'
    elif command -v netstat >/dev/null 2>&1; then
        netstat -lnt 2>/dev/null | awk -v port=":$PORT" '$4 ~ port "$" {found=1} END {exit !found}'
    else
        return 1
    fi
}

ssh_set_ports_file() {
    local FILE="$1" FIRST BODY SETTINGS PORT
    shift
    FIRST="$1"; shift
    BODY=$(quench_mktemp) || return 1
    SETTINGS=$(quench_mktemp) || { rm -f "$BODY"; return 1; }
    awk -v begin="$SSHD_MANAGED_BEGIN" -v end="$SSHD_MANAGED_END" '
        $0 == begin {managed=1; next}
        $0 == end {managed=0; next}
        managed && $0 !~ /^[[:space:]]*Port[[:space:]]+/ {print}
    ' "$FILE" > "$SETTINGS" || { rm -f "$BODY" "$SETTINGS"; return 1; }
    awk -v begin="$SSHD_MANAGED_BEGIN" -v end="$SSHD_MANAGED_END" '
        $0 == begin {managed=1; next}
        $0 == end {managed=0; next}
        managed {next}
        /^[[:space:]]*Port[[:space:]]+[0-9]+([[:space:]]*(#.*)?)?$/ {
            print "# Disabled by Quench SSH port migration: " $0
            next
        }
        {print}
    ' "$FILE" > "$BODY" || { rm -f "$BODY" "$SETTINGS"; return 1; }
    {
        echo "$SSHD_MANAGED_BEGIN"
        echo "Port $FIRST"
        for PORT in "$@"; do echo "Port $PORT"; done
        cat "$SETTINGS"
        echo "$SSHD_MANAGED_END"
        echo ""
        cat "$BODY"
    } > "$FILE"
    rm -f "$BODY" "$SETTINGS"
    return 0
}

ssh_apply_ports() {
    local LABEL="$1" CANDIDATE
    shift
    CANDIDATE=$(quench_mktemp) || return 1
    cp "$SSHD_CONFIG" "$CANDIDATE" || { rm -f "$CANDIDATE"; return 1; }
    ssh_set_ports_file "$CANDIDATE" "$@" || { rm -f "$CANDIDATE"; return 1; }
    if ! confirm_file_diff "$SSHD_CONFIG" "$CANDIDATE" "$LABEL"; then
        rm -f "$CANDIDATE"; warn "已取消，配置未修改"; return 1
    fi
    backup_config || { rm -f "$CANDIDATE"; return 1; }
    if ! atomic_replace_file "$CANDIDATE" "$SSHD_CONFIG"; then
        rm -f "$CANDIDATE"; error "SSH 配置写入失败"; return 1
    fi
    rm -f "$CANDIDATE"
    apply_and_restart || return 1
    audit_action "$LABEL" SUCCESS
}

ssh_write_port_state() {
    local OLD_PORT="$1" NEW_PORT="$2"
    mkdir -p "$(dirname "$SSH_PORT_STATE_FILE")" || return 1
    printf 'OLD_PORT=%s\nNEW_PORT=%s\n' "$OLD_PORT" "$NEW_PORT" > "$SSH_PORT_STATE_FILE"
    chmod 600 "$SSH_PORT_STATE_FILE"
}

ssh_read_port_state() {
    [ -r "$SSH_PORT_STATE_FILE" ] || return 1
    OLD_PORT=$(awk -F= '$1 == "OLD_PORT" && $2 ~ /^[0-9]+$/ {print $2; exit}' "$SSH_PORT_STATE_FILE")
    NEW_PORT=$(awk -F= '$1 == "NEW_PORT" && $2 ~ /^[0-9]+$/ {print $2; exit}' "$SSH_PORT_STATE_FILE")
    ssh_port_number_valid "$OLD_PORT" && ssh_port_valid "$NEW_PORT"
}

ssh_sync_fail2ban_ports() {
    local PORTS="$1"
    declare -F f2b_config_file >/dev/null 2>&1 || return 0
    # 保留配置但已卸载 Fail2ban 时，新装流程会按实时 SSH 端口重建配置；
    # 此处不能让一份休眠配置阻断 SSH 端口迁移。
    command -v fail2ban-client >/dev/null 2>&1 || return 0
    declare -F f2b_configure_shared >/dev/null 2>&1 || return 1
    f2b_ports_valid "$PORTS" || { warn "Fail2ban 端口列表无效"; return 1; }
    # 双端口、完成切换、回滚都走同一份共享配置及三文件恢复事务。
    f2b_configure_shared "$PORTS" "" preserve
}

ssh_firewall_close_port() {
    local PORT="$1" FAILED=false FIREWALLD_ZONE=""
    if command -v ufw >/dev/null 2>&1 && LC_ALL=C ufw status 2>/dev/null | grep -q 'Status: active'; then
        ufw --force delete allow "$PORT/tcp" >/dev/null 2>&1 || true
        ufw --force delete limit "$PORT/tcp" >/dev/null 2>&1 || true
        if ufw_port_rule_present "$PORT" 'ALLOW|LIMIT' broad; then
            error "ufw 的 $PORT/tcp 宽泛放行规则仍然存在"
            FAILED=true
        else
            info "ufw 已清理 $PORT/tcp 的 Quench 宽泛放行规则"
        fi
    fi
    if command -v firewall-cmd >/dev/null 2>&1 && svc_is_active firewalld; then
        FIREWALLD_ZONE=$(fw_firewalld_zone)
        firewall-cmd --permanent --zone="$FIREWALLD_ZONE" --remove-port="$PORT/tcp" >/dev/null 2>&1 || true
        if ! firewall-cmd --reload >/dev/null 2>&1 \
            || firewall-cmd --zone="$FIREWALLD_ZONE" --query-port="$PORT/tcp" >/dev/null 2>&1; then
            error "firewalld 的 $PORT/tcp 放行规则清理失败"
            FAILED=true
        else
            info "firewalld 已清理 $PORT/tcp 放行规则"
        fi
    fi
    if command -v iptables >/dev/null 2>&1; then
        while iptables -C INPUT -p tcp --dport "$PORT" -m comment --comment vps-quench-ssh -j ACCEPT 2>/dev/null; do
            iptables -D INPUT -p tcp --dport "$PORT" -m comment --comment vps-quench-ssh -j ACCEPT 2>/dev/null || break
        done
        [ -f /etc/iptables/rules.v4 ] && iptables-save > /etc/iptables/rules.v4 2>/dev/null || true
        if iptables -C INPUT -p tcp --dport "$PORT" -m comment --comment vps-quench-ssh -j ACCEPT 2>/dev/null; then
            error "Quench 标记的 iptables $PORT/tcp 规则仍然存在"
            FAILED=true
        fi
    fi
    [ "$FAILED" = false ]
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
ssh_port_finalize() {
    local RC
    txn_write_begin "完成 SSH 端口迁移" || return 1
    ssh_port_finalize_locked
    RC=$?
    txn_write_end
    return "$RC"
}

ssh_port_finalize_locked() {
    local TOKEN CLOSE_OLD OLD_PORT NEW_PORT
    ssh_read_port_state || { warn "没有待完成的 SSH 端口迁移"; return 1; }
    warn "必须已在另一个终端通过端口 $NEW_PORT 成功登录。"
    read -rp "  确认测试成功请输入 TESTED: " TOKEN
    [ "$TOKEN" = TESTED ] || { warn "未确认，继续同时保留 $OLD_PORT 和 $NEW_PORT"; return; }
    ssh_port_listening "$NEW_PORT" || { error "没有检测到端口 $NEW_PORT 正在监听"; return 1; }
    firewall_port_ready "$NEW_PORT" || { error "新端口 $NEW_PORT 的防火墙放行规则验证失败"; return 1; }
    ssh_apply_ports "SSH 端口完成迁移 $OLD_PORT → $NEW_PORT" "$NEW_PORT" || return 1
    ssh_port_listening "$NEW_PORT" || { error "切换后新端口 $NEW_PORT 未监听，正在恢复双端口"; ssh_restore_last_backup; return 1; }
    if ssh_port_listening "$OLD_PORT"; then
        error "旧端口 $OLD_PORT 仍被监听，可能有其他 sshd 配置声明 Port；暂不关闭防火墙"
        return 1
    fi
    if ! ssh_sync_fail2ban_ports "$NEW_PORT"; then
        error "Fail2ban 未能切换到新端口，正在恢复 SSH 双端口"
        ssh_restore_last_backup || true
        ssh_sync_fail2ban_ports "$OLD_PORT,$NEW_PORT" || true
        return 1
    fi
    ui_read_yes_no CLOSE_OLD "  关闭旧端口 $OLD_PORT 的防火墙放行？(Y/n): " y || return 1
    CLOSE_OLD="${CLOSE_OLD:-y}"
    if echo "$CLOSE_OLD" | grep -qiE '^y(es)?$' && ! ssh_firewall_close_port "$OLD_PORT"; then
        error "旧端口防火墙规则未完全清理，迁移状态已保留以便重试"
        return 1
    fi
    rm -f "$SSH_PORT_STATE_FILE"
    info "SSH 已仅监听新端口 $NEW_PORT ✓"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
ssh_port_rollback() {
    local RC
    txn_write_begin "回滚 SSH 端口迁移" || return 1
    ssh_port_rollback_locked
    RC=$?
    txn_write_end
    return "$RC"
}

ssh_port_rollback_locked() {
    local CLOSE_NEW OLD_PORT NEW_PORT
    ssh_read_port_state || { warn "没有待回滚的 SSH 端口迁移"; return 1; }
    if ! firewall_port_ready "$OLD_PORT"; then
        warn "旧 SSH 端口缺少有效防火墙规则，正在补齐"
        firewall_allow_port "$OLD_PORT" || return 1
    fi
    ssh_apply_ports "回滚 SSH 端口迁移到 $OLD_PORT" "$OLD_PORT" || return 1
    ssh_port_listening "$OLD_PORT" || { error "回滚后旧端口 $OLD_PORT 未恢复监听"; ssh_restore_last_backup; return 1; }
    if ! ssh_sync_fail2ban_ports "$OLD_PORT"; then
        error "Fail2ban 未能恢复旧端口保护，正在恢复 SSH 双端口"
        ssh_restore_last_backup || true
        return 1
    fi
    ui_read_yes_no CLOSE_NEW "  清理新端口 $NEW_PORT 的防火墙放行？(y/N): " n || return 1
    if echo "$CLOSE_NEW" | grep -qiE '^y(es)?$' && ! ssh_firewall_close_port "$NEW_PORT"; then
        error "新端口防火墙规则未完全清理，迁移状态已保留以便重试"
        return 1
    fi
    rm -f "$SSH_PORT_STATE_FILE"
    info "SSH 端口迁移已回滚 ✓"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
change_port() {
    local RC
    txn_write_begin "修改 SSH 端口" || return 1
    change_port_locked
    RC=$?
    txn_write_end
    return "$RC"
}

change_port_locked() {
    print_header "SSH 端口双端口迁移"
    local CURRENT_PORT INPUT_PORT CHOICE OLD_PORT NEW_PORT TEST_NOW
    if ssh_read_port_state; then
        warn "检测到未完成迁移：$OLD_PORT → $NEW_PORT"
        menu_item "1" "已测试新端口，完成切换"
        menu_item "2" "回滚到旧端口"
        menu_item "0" "暂不处理，继续保留双端口" "$RED"
        read -rp "$(ui_prompt '选择操作 [0-2]: ')" CHOICE
        case "$CHOICE" in 1) ssh_port_finalize ;; 2) ssh_port_rollback ;; esac
        return
    fi
    CURRENT_PORT=$(get_config Port); CURRENT_PORT="${CURRENT_PORT:-22}"
    echo -e "  当前端口：${BOLD}$CURRENT_PORT${NC}"
    read -rp "  新端口（1024-65535，回车取消）: " INPUT_PORT
    [ -n "$INPUT_PORT" ] || return
    ssh_port_valid "$INPUT_PORT" || { error "端口必须在 1024-65535 之间"; return 1; }
    [ "$INPUT_PORT" != "$CURRENT_PORT" ] || { warn "端口没有变化"; return; }
    ssh_port_listening "$INPUT_PORT" && { error "端口 $INPUT_PORT 已被其他服务监听"; return 1; }
    warn "请先在云厂商安全组放行 TCP ${INPUT_PORT}；旧端口 ${CURRENT_PORT} 暂时不会关闭。"
    ui_read_yes_no CHOICE "  已放行并继续？(y/N): " n || return 1
    echo "$CHOICE" | grep -qiE '^y(es)?$' || return
    firewall_allow_port "$INPUT_PORT" || return 1
    if ! ssh_apply_ports "SSH 双端口迁移 $CURRENT_PORT + $INPUT_PORT" "$CURRENT_PORT" "$INPUT_PORT"; then
        ssh_firewall_close_port "$INPUT_PORT" || true
        return 1
    fi
    if ! ssh_port_listening "$CURRENT_PORT" || ! ssh_port_listening "$INPUT_PORT"; then
        error "双端口监听验证失败，正在恢复旧端口"
        ssh_restore_last_backup || true
        ssh_firewall_close_port "$INPUT_PORT" || true
        return 1
    fi
    if ! firewall_port_ready "$INPUT_PORT"; then
        error "新端口防火墙规则生效验证失败，正在恢复旧端口"
        ssh_restore_last_backup || true
        ssh_firewall_close_port "$INPUT_PORT" || true
        return 1
    fi
    if ! ssh_write_port_state "$CURRENT_PORT" "$INPUT_PORT"; then
        error "迁移状态保存失败，正在恢复旧端口"
        ssh_restore_last_backup || true
        ssh_firewall_close_port "$INPUT_PORT" || true
        return 1
    fi
    if ! ssh_sync_fail2ban_ports "$CURRENT_PORT,$INPUT_PORT"; then
        error "Fail2ban 新旧端口同步失败，正在回滚 SSH 配置与防火墙"
        ssh_restore_last_backup || true
        ssh_sync_fail2ban_ports "$CURRENT_PORT" || true
        ssh_firewall_close_port "$INPUT_PORT"
        rm -f "$SSH_PORT_STATE_FILE"
        return 1
    fi
    info "SSH 现同时监听 $CURRENT_PORT 和 $INPUT_PORT ✓"
    echo -e "  请保持当前连接，并新开终端测试：${BOLD}ssh -p $INPUT_PORT 用户名@服务器IP${NC}"
    ui_read_yes_no TEST_NOW "  已测试成功，现在完成切换？(y/N): " n || return 1
    echo "$TEST_NOW" | grep -qiE '^y(es)?$' && ssh_port_finalize
}

ssh_security_status() {
    print_header "SSH 状态与安全检查"
    local VALUE WARNINGS=0
    for KEY in Port PermitRootLogin PasswordAuthentication KbdInteractiveAuthentication PubkeyAuthentication MaxAuthTries LoginGraceTime; do
        VALUE=$(get_config "$KEY")
        printf '  %-34s %s\n' "$KEY" "${VALUE:-未确认}"
    done
    echo ""
    echo -e "  非 root 管理员：${BOLD}$(user_admin_count)${NC}"
    echo -e "  可安全接管管理员：${BOLD}$(user_ready_admin_count)${NC}"
    [ "$(user_ready_admin_count)" -gt 0 ] || { warn "没有同时具备管理员权限和 SSH 公钥的非 root 用户"; WARNINGS=$((WARNINGS + 1)); }
    [ "$(get_config PermitRootLogin)" = no ] || { warn "root SSH 尚未完全禁止"; WARNINGS=$((WARNINGS + 1)); }
    [ "$(get_config PasswordAuthentication)" = no ] || { warn "SSH 密码认证仍允许"; WARNINGS=$((WARNINGS + 1)); }
    if command -v ss >/dev/null 2>&1; then
        echo ""
        echo "  SSH 监听："
        ss -lntp 2>/dev/null | awk '/sshd/ {print "  " $0}' || true
    fi
    if ssh_read_port_state; then warn "存在未完成端口迁移：$OLD_PORT → $NEW_PORT"; WARNINGS=$((WARNINGS + 1)); fi
    echo ""
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    [ "$WARNINGS" -eq 0 ] && info "SSH 访问链路检查通过" || warn "发现 $WARNINGS 项需要确认"
}
# ══════════════════════════════════════════════════════════
#  用户生命周期与权限管理
# ══════════════════════════════════════════════════════════

USER_PASSWD_FILE="${USER_PASSWD_FILE:-/etc/passwd}"
USER_GROUP_FILE="${USER_GROUP_FILE:-/etc/group}"
USER_SUDOERS_DIR="${USER_SUDOERS_DIR:-/etc/sudoers.d}"
USER_ADMIN_SUDOERS_FILE="${USER_ADMIN_SUDOERS_FILE:-$USER_SUDOERS_DIR/90-quench-admins}"
USER_NOPASSWD_MARKER="# Managed by Quench: passwordless sudo"

user_passwd_entries() {
    if [ "$USER_PASSWD_FILE" != /etc/passwd ] && [ -r "$USER_PASSWD_FILE" ]; then
        cat "$USER_PASSWD_FILE"
    elif command -v getent >/dev/null 2>&1; then
        getent passwd
    else
        cat /etc/passwd
    fi
}

user_group_entries() {
    if [ "$USER_GROUP_FILE" != /etc/group ] && [ -r "$USER_GROUP_FILE" ]; then
        cat "$USER_GROUP_FILE"
    elif command -v getent >/dev/null 2>&1; then
        getent group
    else
        cat /etc/group
    fi
}

user_uid_min() {
    local VALUE
    VALUE=$(awk '$1 == "UID_MIN" && $2 ~ /^[0-9]+$/ {print $2; exit}' /etc/login.defs 2>/dev/null || true)
    case "$VALUE" in ''|*[!0-9]*) echo 1000 ;; *) echo "$VALUE" ;; esac
}

user_valid_name() {
    [[ "$1" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]
}

user_exists() {
    local USERNAME="$1"
    user_passwd_entries | awk -F: -v user="$USERNAME" '$1 == user {found=1} END {exit !found}'
}

user_home() {
    local USERNAME="$1"
    user_passwd_entries | awk -F: -v user="$USERNAME" '$1 == user {print $6; exit}'
}

user_uid() {
    local USERNAME="$1"
    user_passwd_entries | awk -F: -v user="$USERNAME" '$1 == user {print $3; exit}'
}

user_shell() {
    local USERNAME="$1"
    user_passwd_entries | awk -F: -v user="$USERNAME" '$1 == user {print $7; exit}'
}

user_list_names() {
    local UID_MIN
    UID_MIN=$(user_uid_min)
    user_passwd_entries | awk -F: -v min="$UID_MIN" '
        $1 == "root" {print $1; next}
        $3 >= min && $7 !~ /(nologin|false|sync|shutdown|halt)$/ {print $1}
    '
}

user_count() {
    local COUNT
    COUNT=$(user_list_names | awk 'NF {count++} END {print count+0}')
    printf '%s\n' "$COUNT"
}

user_group_exists() {
    local GROUP="$1"
    user_group_entries | awk -F: -v group="$GROUP" '$1 == group {found=1} END {exit !found}'
}

user_groups() {
    local USERNAME="$1" USER_GROUP_LIST=""
    if command -v id >/dev/null 2>&1 && id "$USERNAME" >/dev/null 2>&1; then
        id -nG "$USERNAME" 2>/dev/null || true
        return
    fi
    USER_GROUP_LIST=$(user_group_entries | awk -F: -v user="$USERNAME" '
        $4 != "" {
            count=split($4, members, ",")
            for (i=1; i<=count; i++) if (members[i] == user) {printf "%s%s", sep, $1; sep=" "; break}
        }
        END {if (sep != "") print ""}
    ')
    printf '%s\n' "$USER_GROUP_LIST"
}

user_is_admin() {
    local USERNAME="$1" USER_GROUP_LIST
    [ "$USERNAME" = root ] && return 0
    USER_GROUP_LIST=" $(user_groups "$USERNAME") "
    [[ "$USER_GROUP_LIST" == *" sudo "* || "$USER_GROUP_LIST" == *" wheel "* ]]
}

user_admin_count() {
    local USERNAME COUNT=0
    while IFS= read -r USERNAME; do
        [ -n "$USERNAME" ] || continue
        [ "$USERNAME" = root ] && continue
        user_is_admin "$USERNAME" && COUNT=$((COUNT + 1))
    done < <(user_list_names)
    printf '%s\n' "$COUNT"
}

user_authorized_keys() {
    local USERNAME="$1" HOME_DIR
    HOME_DIR=$(user_home "$USERNAME")
    [ -n "$HOME_DIR" ] || HOME_DIR="/home/$USERNAME"
    [ "$USERNAME" = root ] && [ -z "$(user_home root)" ] && HOME_DIR=/root
    printf '%s/.ssh/authorized_keys\n' "$HOME_DIR"
}

user_key_count() {
    local USERNAME="$1" KEY_FILE COUNT
    KEY_FILE=$(user_authorized_keys "$USERNAME")
    COUNT=$(grep -cE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2|sk-ssh|sk-ecdsa|ssh-dss) ' "$KEY_FILE" 2>/dev/null || true)
    case "$COUNT" in ''|*[!0-9]*) echo 0 ;; *) echo "$COUNT" ;; esac
}

user_has_ssh_key() {
    [ "$(user_key_count "$1")" -gt 0 ]
}

user_ready_admin() {
    local USERNAME="$1"
    [ "$USERNAME" != root ] && user_exists "$USERNAME" && user_is_admin "$USERNAME" && user_has_ssh_key "$USERNAME"
}

user_ready_admin_count() {
    local USERNAME COUNT=0
    while IFS= read -r USERNAME; do
        [ -n "$USERNAME" ] || continue
        user_ready_admin "$USERNAME" && COUNT=$((COUNT + 1))
    done < <(user_list_names)
    printf '%s\n' "$COUNT"
}

user_current_actor() {
    local CANDIDATE
    for CANDIDATE in "${SUDO_USER:-}" "${LOGNAME:-}" "${USER:-}"; do
        [ -n "$CANDIDATE" ] && [ "$CANDIDATE" != root ] && user_exists "$CANDIDATE" && { echo "$CANDIDATE"; return; }
    done
    CANDIDATE=$(who -m 2>/dev/null | awk 'NR == 1 {print $1}')
    [ -n "$CANDIDATE" ] && user_exists "$CANDIDATE" && { echo "$CANDIDATE"; return; }
    echo root
}

user_password_state() {
    local USERNAME="$1" STATE
    STATE=$(passwd -S "$USERNAME" 2>/dev/null | awk 'NR == 1 {print $2}' || true)
    case "$STATE" in
        L|LK) echo "已锁定" ;;
        P|PS) echo "已设置" ;;
        NP) echo "无密码" ;;
        *) echo "未知" ;;
    esac
}

user_has_password() {
    [ "$(user_password_state "$1")" = 已设置 ]
}

user_primary_group() {
    local USERNAME="$1" GROUP
    GROUP=$(id -gn "$USERNAME" 2>/dev/null || true)
    [ -n "$GROUP" ] && { echo "$GROUP"; return; }
    echo "$USERNAME"
}

user_fix_ssh_permissions() {
    local USERNAME="$1" HOME_DIR KEY_FILE GROUP
    HOME_DIR=$(user_home "$USERNAME")
    KEY_FILE=$(user_authorized_keys "$USERNAME")
    GROUP=$(user_primary_group "$USERNAME")
    [ -d "$HOME_DIR/.ssh" ] || return 0
    chmod 700 "$HOME_DIR/.ssh" 2>/dev/null || return 1
    chown "$USERNAME:$GROUP" "$HOME_DIR/.ssh" 2>/dev/null || return 1
    if [ -f "$KEY_FILE" ]; then
        chmod 600 "$KEY_FILE" 2>/dev/null || return 1
        chown "$USERNAME:$GROUP" "$KEY_FILE" 2>/dev/null || return 1
    fi
}

user_admin_group() {
    if user_group_exists sudo; then echo sudo
    elif user_group_exists wheel; then echo wheel
    elif command -v apt-get >/dev/null 2>&1; then echo sudo
    else echo wheel
    fi
}

user_ensure_admin_backend() {
    local GROUP SUDOERS_FILE TMP
    GROUP=$(user_admin_group)
    if ! user_group_exists "$GROUP"; then
        if command -v groupadd >/dev/null 2>&1; then groupadd "$GROUP"
        elif command -v addgroup >/dev/null 2>&1; then addgroup "$GROUP"
        else error "无法创建管理员组 $GROUP"; return 1
        fi
    fi
    command -v sudo >/dev/null 2>&1 || pkg_install sudo || { error "sudo 安装失败"; return 1; }
    mkdir -p "$USER_SUDOERS_DIR" || return 1
    SUDOERS_FILE="$USER_ADMIN_SUDOERS_FILE"
    # 暂存文件建在 sudoers.d 内，mv 才是同文件系统的原子 rename；
    # 名字带点号，sudo 会忽略它，不会在替换前被当成一条生效规则读入。
    TMP=$(mktemp "$USER_SUDOERS_DIR/.90-quench-admins.XXXXXX") || return 1
    printf '%%%s ALL=(ALL:ALL) ALL\n' "$GROUP" > "$TMP"
    chmod 440 "$TMP"
    if command -v visudo >/dev/null 2>&1 && ! visudo -cf "$TMP" >/dev/null 2>&1; then
        rm -f "$TMP"
        error "sudoers 语法校验失败"
        return 1
    fi
    if ! mv "$TMP" "$SUDOERS_FILE"; then
        rm -f "$TMP"
        error "sudoers 写入失败"
        return 1
    fi
    chmod 440 "$SUDOERS_FILE"
    printf '%s\n' "$GROUP"
}

user_nopasswd_file() {
    local USERNAME="$1"
    user_valid_name "$USERNAME" || return 1
    printf '%s/91-quench-nopasswd-%s\n' "$USER_SUDOERS_DIR" "$USERNAME"
}

user_file_mode() {
    local FILE="$1" MODE
    MODE=$(stat -c '%a' "$FILE" 2>/dev/null || stat -f '%Lp' "$FILE" 2>/dev/null || true)
    printf '%s\n' "$MODE"
}

user_nopasswd_file_valid() {
    local USERNAME="$1" FILE="${2:-}" EXPECTED COUNT
    [ -n "$FILE" ] || FILE=$(user_nopasswd_file "$USERNAME") || return 1
    [ -f "$FILE" ] && [ ! -L "$FILE" ] || return 1
    EXPECTED="$USERNAME ALL=(ALL:ALL) NOPASSWD: ALL"
    [ "$(sed -n '1p' "$FILE" 2>/dev/null)" = "$USER_NOPASSWD_MARKER" ] \
        && [ "$(sed -n '2p' "$FILE" 2>/dev/null)" = "$EXPECTED" ] || return 1
    COUNT=$(wc -l < "$FILE" 2>/dev/null | tr -d '[:space:]')
    [ "$COUNT" = 2 ] && [ "$(user_file_mode "$FILE")" = 440 ]
}

user_nopasswd_enabled() {
    local FILE
    FILE=$(user_nopasswd_file "$1") || return 1
    user_nopasswd_file_valid "$1" "$FILE"
}

user_nopasswd_path_exists() {
    local FILE
    FILE=$(user_nopasswd_file "$1") || return 1
    [ -e "$FILE" ] || [ -L "$FILE" ]
}

user_nopasswd_runtime_valid() {
    local USERNAME="$1"
    command -v sudo >/dev/null 2>&1 || return 1
    if command -v runuser >/dev/null 2>&1; then
        runuser -u "$USERNAME" -- sudo -n true >/dev/null 2>&1
    else
        sudo -n -u "$USERNAME" -- sudo -n true >/dev/null 2>&1
    fi
}

user_nopasswd_status() {
    local USERNAME="$1"
    if user_nopasswd_enabled "$USERNAME"; then
        echo "已开启（Quench）"
    elif user_nopasswd_runtime_valid "$USERNAME"; then
        echo "已开启（其他规则）"
    else
        echo "未开启"
    fi
}

user_nopasswd_enable() {
    local USERNAME="$1" TARGET TMP
    [ "$USERNAME" != root ] || { error "root 不需要免密 sudo"; return 1; }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    user_valid_name "$USERNAME" && user_exists "$USERNAME" \
        || { error "用户名无效或用户不存在"; return 1; }
    user_is_admin "$USERNAME" \
        || { error "请先授予 $USERNAME sudo/wheel 管理员权限"; return 1; }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    command -v sudo >/dev/null 2>&1 && command -v visudo >/dev/null 2>&1 \
        || { error "系统缺少 sudo 或 visudo"; return 1; }
    TARGET=$(user_nopasswd_file "$USERNAME") || return 1
    mkdir -p "$USER_SUDOERS_DIR" || return 1
    if [ -e "$TARGET" ] || [ -L "$TARGET" ]; then
        user_nopasswd_file_valid "$USERNAME" "$TARGET" \
            || { error "$TARGET 已存在且不属于 Quench，拒绝覆盖"; return 1; }
        if user_nopasswd_runtime_valid "$USERNAME"; then
            info "$USERNAME 的 Quench 免密 sudo 已经生效"
            return 0
        fi
        error "Quench 免密 sudo 文件存在但未实际生效，请查看最终 sudo 权限"
        return 1
    fi
    TMP=$(mktemp "${TARGET}.tmp.XXXXXX") || return 1
    {
        printf '%s\n' "$USER_NOPASSWD_MARKER"
        printf '%s ALL=(ALL:ALL) NOPASSWD: ALL\n' "$USERNAME"
    } > "$TMP"
    chmod 440 "$TMP"
    if ! user_nopasswd_file_valid "$USERNAME" "$TMP" \
        || ! visudo -cf "$TMP" >/dev/null 2>&1 \
        || ! mv "$TMP" "$TARGET"; then
        rm -f "$TMP"
        error "免密 sudo 配置校验或写入失败"
        return 1
    fi
    if ! chmod 440 "$TARGET" \
        || ! user_nopasswd_file_valid "$USERNAME" "$TARGET" \
        || ! user_nopasswd_runtime_valid "$USERNAME"; then
        rm -f "$TARGET"
        error "免密 sudo 运行验证失败，已恢复原配置"
        return 1
    fi
    audit_action "为用户 $USERNAME 开启免密 sudo" SUCCESS
    info "$USERNAME 已获得免密 sudo 权限 ✓"
    warn "该权限等同完整 root 控制；安装任务结束后可从本菜单关闭"
}

user_nopasswd_disable() {
    local USERNAME="$1" TARGET
    TARGET=$(user_nopasswd_file "$USERNAME") \
        || { error "用户名不适用于 Quench sudoers 文件"; return 1; }
    if [ ! -e "$TARGET" ] && [ ! -L "$TARGET" ]; then
        info "$USERNAME 没有 Quench 管理的免密 sudo 配置"
        user_nopasswd_runtime_valid "$USERNAME" \
            && warn "其他 sudoers 规则仍然允许该用户免密提权" || true
        return 0
    fi
    user_nopasswd_file_valid "$USERNAME" "$TARGET" \
        || { error "$TARGET 不属于 Quench，拒绝删除"; return 1; }
    rm -f "$TARGET" || { error "无法删除免密 sudo 配置"; return 1; }
    [ ! -e "$TARGET" ] && [ ! -L "$TARGET" ] \
        || { error "免密 sudo 配置仍然存在"; return 1; }
    audit_action "为用户 $USERNAME 关闭免密 sudo" SUCCESS
    info "$USERNAME 的 Quench 免密 sudo 权限已关闭 ✓"
    user_nopasswd_runtime_valid "$USERNAME" \
        && warn "其他 sudoers 规则仍然允许该用户免密提权，请运行权限查看确认来源" || true
}

user_sudo_permissions_show() {
    local USERNAME="$1"
    print_header "$USERNAME · sudo 权限"
    echo -e "  管理员组：${BOLD}$(user_is_admin "$USERNAME" && echo 是 || echo 否)${NC}"
    echo -e "  免密 sudo：${BOLD}$(user_nopasswd_status "$USERNAME")${NC}"
    echo ""
    if command -v sudo >/dev/null 2>&1; then
        sudo -l -U "$USERNAME" 2>&1 | sed 's/^/  /' \
            || warn "无法读取 sudo 的最终权限列表"
    else
        warn "sudo 尚未安装"
    fi
}

user_grant_admin() {
    local USERNAME="$1" GROUP
    GROUP=$(user_ensure_admin_backend) || return 1
    if command -v usermod >/dev/null 2>&1; then
        usermod -aG "$GROUP" "$USERNAME" || return 1
    elif command -v adduser >/dev/null 2>&1; then
        adduser "$USERNAME" "$GROUP" || return 1
    else
        error "系统缺少 usermod/adduser"
        return 1
    fi
    user_is_admin "$USERNAME" || { error "管理员权限验证失败"; return 1; }
    audit_action "授予用户 $USERNAME 管理员权限" SUCCESS
    info "$USERNAME 已加入 $GROUP 管理员组 ✓"
}

user_remove_from_group() {
    local USERNAME="$1" GROUP="$2"
    user_group_exists "$GROUP" || return 0
    case " $(user_groups "$USERNAME") " in *" $GROUP "*) ;; *) return 0 ;; esac
    if command -v gpasswd >/dev/null 2>&1; then gpasswd -d "$USERNAME" "$GROUP" >/dev/null 2>&1
    elif command -v delgroup >/dev/null 2>&1; then delgroup "$USERNAME" "$GROUP" >/dev/null 2>&1
    elif command -v deluser >/dev/null 2>&1; then deluser "$USERNAME" "$GROUP" >/dev/null 2>&1
    else return 1
    fi
}

user_revoke_admin() {
    local USERNAME="$1" ACTOR
    if user_nopasswd_path_exists "$USERNAME"; then
        if user_nopasswd_enabled "$USERNAME"; then
            error "请先关闭 $USERNAME 的免密 sudo，再移除管理员权限"
        else
            error "检测到未通过所有权或权限校验的免密 sudo 文件，请先人工检查"
        fi
        return 1
    fi
    if user_nopasswd_runtime_valid "$USERNAME"; then
        error "$USERNAME 仍通过其他 sudoers 规则拥有免密 sudo，请先清理该授权"
        return 1
    fi
    ACTOR=$(user_current_actor)
    [ "$USERNAME" != "$ACTOR" ] || { error "不能移除当前登录用户 $USERNAME 的管理员权限"; return 1; }
    [ "$(user_admin_count)" -gt 1 ] || { error "不能移除最后一个非 root 管理员"; return 1; }
    if user_ready_admin "$USERNAME" && [ "$(user_ready_admin_count)" -le 1 ]; then
        error "不能移除最后一个可通过 SSH 公钥接管的管理员"
        return 1
    fi
    user_remove_from_group "$USERNAME" sudo || return 1
    user_remove_from_group "$USERNAME" wheel || return 1
    user_is_admin "$USERNAME" && { error "管理员权限仍然存在，请人工检查用户组"; return 1; }
    audit_action "移除用户 $USERNAME 管理员权限" SUCCESS
    info "$USERNAME 的管理员权限已移除 ✓"
}

user_select() {
    local ALLOW_ROOT="${1:-yes}" PROMPT="${2:-选择用户}" USERNAME INDEX=1 INPUT
    local -a USERS=()
    while IFS= read -r USERNAME; do
        [ -n "$USERNAME" ] || continue
        [ "$ALLOW_ROOT" = yes ] || [ "$USERNAME" != root ] || continue
        USERS+=("$USERNAME")
        printf '  %s[%d]%s %-18s UID %-6s %s\n' "$GREEN" "$INDEX" "$NC" "$USERNAME" "$(user_uid "$USERNAME")" "$(user_is_admin "$USERNAME" && echo 管理员 || echo 普通用户)" >&2
        INDEX=$((INDEX + 1))
    done < <(user_list_names)
    [ "${#USERS[@]}" -gt 0 ] || { warn "没有可选择的用户"; return 1; }
    read -rp "  ${PROMPT}（回车取消）: " INPUT
    [ -n "$INPUT" ] || return 1
    [[ "$INPUT" =~ ^[0-9]+$ ]] || { error "无效编号"; return 1; }
    [ "$INPUT" -ge 1 ] && [ "$INPUT" -le "${#USERS[@]}" ] || { error "编号不存在"; return 1; }
    printf '%s\n' "${USERS[$((INPUT - 1))]}"
}

user_show_list() {
    print_header "用户与权限"
    local USERNAME ROLE STATE KEYS HOME_DIR LOGIN_SHELL
    printf '  %-18s %-7s %-9s %-8s %s\n' "用户" "UID" "权限" "密码" "公钥"
    menu_div
    while IFS= read -r USERNAME; do
        [ -n "$USERNAME" ] || continue
        user_is_admin "$USERNAME" && ROLE=管理员 || ROLE=普通用户
        STATE=$(user_password_state "$USERNAME")
        KEYS=$(user_key_count "$USERNAME")
        printf '  %-18s %-7s %-9s %-8s %s\n' "$USERNAME" "$(user_uid "$USERNAME")" "$ROLE" "$STATE" "$KEYS"
        HOME_DIR=$(user_home "$USERNAME"); LOGIN_SHELL=$(user_shell "$USERNAME")
        echo -e "  ${DIM}  ${HOME_DIR:-未知} · ${LOGIN_SHELL:-未知}${NC}"
    done < <(user_list_names)
    menu_div
    ui_hint "当前登录身份：$(user_current_actor)"
}

user_default_shell() {
    local CANDIDATE_SHELL
    for CANDIDATE_SHELL in /bin/bash /bin/ash /bin/sh; do
        [ -x "$CANDIDATE_SHELL" ] && { echo "$CANDIDATE_SHELL"; return; }
    done
    echo /bin/sh
}

user_create_account() {
    local USERNAME="$1" LOGIN_SHELL
    LOGIN_SHELL=$(user_default_shell)
    if command -v useradd >/dev/null 2>&1; then
        useradd -m -s "$LOGIN_SHELL" "$USERNAME"
    elif command -v adduser >/dev/null 2>&1; then
        if adduser --help 2>&1 | grep -q -- '--disabled-password'; then
            adduser --disabled-password --gecos "" --shell "$LOGIN_SHELL" "$USERNAME"
        else
            adduser -D -s "$LOGIN_SHELL" "$USERNAME"
        fi
    else
        error "系统缺少 useradd/adduser"
        return 1
    fi
}

user_set_password() {
    local USERNAME="$1"
    info "正在调用系统 passwd，为 $USERNAME 设置密码"
    passwd "$USERNAME" || { error "密码设置失败"; return 1; }
    audit_action "修改用户 $USERNAME 密码" SUCCESS
}

user_key_menu_for() {
    local USERNAME="$1" CHOICE AUTH_FILE KEY_COUNT
    while true; do
        AUTH_FILE=$(user_authorized_keys "$USERNAME")
        print_header "$USERNAME · SSH 公钥"
        echo -e "  路径：${DIM}${AUTH_FILE}${NC}"
        echo -e "  公钥：${BOLD}$(user_key_count "$USERNAME")${NC}"
        echo ""
        menu_pair "1" "查看公钥" "2" "添加公钥"
        menu_pair "3" "删除公钥" "4" "生成密钥对"
        menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
        read -rp "$(ui_prompt '选择操作 [0-4]: ')" CHOICE
        case "$CHOICE" in
            1) show_keys "$AUTH_FILE"; ui_pause ;;
            2) add_key "$AUTH_FILE"; user_fix_ssh_permissions "$USERNAME"; audit_action "为用户 $USERNAME 添加 SSH 公钥" SUCCESS; ui_pause ;;
            3)
                KEY_COUNT=$(user_key_count "$USERNAME")
                if [ "$KEY_COUNT" -le 1 ] && user_ready_admin "$USERNAME" \
                    && [ "$(user_ready_admin_count)" -le 1 ] \
                    && [ "$(get_config PasswordAuthentication)" = no ]; then
                    error "不能删除最后一个可接管管理员的唯一公钥"
                    ui_hint "请先添加并验证新的公钥，或开启密码登录，再删除旧公钥"
                else
                    delete_key "$AUTH_FILE"
                    user_fix_ssh_permissions "$USERNAME"
                    audit_action "删除用户 $USERNAME 的 SSH 公钥" SUCCESS
                fi
                ui_pause
                ;;
            4) generate_key "$AUTH_FILE"; user_fix_ssh_permissions "$USERNAME"; audit_action "为用户 $USERNAME 生成 SSH 密钥" SUCCESS; ui_pause ;;
            0) return ;;
            00) safe_clear; exit 0 ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
user_create() {
    local RC
    txn_write_begin "创建用户" || return 1
    user_create_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

user_create_locked() {
    local FORCE_ADMIN="${1:-no}" USERNAME TYPE SET_PASSWORD ADD_KEY NOPASSWD
    print_header "创建用户"
    read -rp "  新用户名（回车取消）: " USERNAME
    [ -n "$USERNAME" ] || { warn "已取消"; return 1; }
    user_valid_name "$USERNAME" || { error "用户名只能使用小写字母、数字、下划线和短横线，且不能以数字开头"; return 1; }
    [ "$USERNAME" != root ] || { error "不能创建 root"; return 1; }
    ! user_exists "$USERNAME" || { error "用户 $USERNAME 已存在"; return 1; }
    if [ "$FORCE_ADMIN" = yes ]; then TYPE=2
    else
        menu_item "1" "普通用户"
        menu_item "2" "sudo/wheel 管理员"
        read -rp "$(ui_prompt '用户类型 [1-2，默认 1]: ')" TYPE
        TYPE="${TYPE:-1}"
        [[ "$TYPE" =~ ^[12]$ ]] || { error "无效用户类型"; return 1; }
    fi
    user_create_account "$USERNAME" || { error "用户创建失败"; return 1; }
    if [ "$TYPE" = 2 ]; then
        if ! user_grant_admin "$USERNAME"; then
            warn "用户已创建，但管理员授权失败"
            return 1
        fi
        # 先决定是否免密，再按决定写 sudoers；不在写后删除来回切换。
        ui_read_yes_no NOPASSWD "  是否免密 sudo？(Y/n，默认 Y；免密后私钥泄露即等于 root): " y || return 1
        NOPASSWD="${NOPASSWD:-y}"
        if [ "$NOPASSWD" = y ]; then
            user_nopasswd_enable "$USERNAME" || { error "免密 sudo 配置失败，请稍后从「管理 sudo 权限」重试"; return 1; }
        fi
        # 登录密码是独立的 VNC/控制台应急通道，免密 sudo 不能替代它。
        if user_has_password "$USERNAME"; then
            info "$USERNAME 已有可用密码，保留"
        else
            if [ "$NOPASSWD" = y ]; then
                ui_read_yes_no SET_PASSWORD "  是否设置登录密码？(Y/n，默认 Y；VNC/控制台应急登录建议设置): " y || return 1
                SET_PASSWORD="${SET_PASSWORD:-y}"
            else
                warn "普通 sudo 需要账号密码；$USERNAME 当前没有可用密码，必须现在设置"
                SET_PASSWORD=y
            fi
            if [ "$SET_PASSWORD" = y ]; then
                user_set_password "$USERNAME" || { error "密码设置未完成，$USERNAME 无法使用带密码的 sudo 或控制台登录"; return 1; }
            else
                warn "$USERNAME 将无密码；VNC/控制台应急登录依赖面板或其他通道，请自行确认"
            fi
        fi
    else
        ui_read_yes_no SET_PASSWORD "  现在设置密码？(y/N): " n || return 1
        echo "$SET_PASSWORD" | grep -qiE '^y(es)?$' && user_set_password "$USERNAME"
    fi
    ui_read_yes_no ADD_KEY "  现在添加 SSH 公钥？(Y/n): " y || return 1
    ADD_KEY="${ADD_KEY:-y}"
    if echo "$ADD_KEY" | grep -qiE '^y(es)?$'; then
        local AUTH_FILE
        AUTH_FILE=$(user_authorized_keys "$USERNAME")
        add_key "$AUTH_FILE"
        user_fix_ssh_permissions "$USERNAME"
    fi
    audit_action "创建用户 $USERNAME" SUCCESS
    info "用户 $USERNAME 已创建 ✓"
    [ "$TYPE" = 2 ] && warn "请在另一个终端测试：ssh $USERNAME@服务器地址，然后执行 sudo -v"
    CREATED_USER="$USERNAME"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
user_admin_manage() {
    local RC
    txn_write_begin "管理员权限" || return 1
    user_admin_manage_locked
    RC=$?
    txn_write_end
    return "$RC"
}

user_admin_manage_locked() {
    print_header "管理员权限"
    local USERNAME CHOICE TOKEN CONFIRM
    USERNAME=$(user_select no "选择要管理的用户") || return
    if user_is_admin "$USERNAME"; then
        echo -e "  ${BOLD}$USERNAME${NC} 当前是管理员。"
        echo -e "  免密 sudo：${BOLD}$(user_nopasswd_status "$USERNAME")${NC}"
        menu_pair "1" "开启免密 sudo" "2" "关闭免密 sudo" "$YELLOW" "$GREEN"
        menu_pair "3" "查看实际 sudo 权限" "4" "移除管理员权限" "$CYAN" "$YELLOW"
        menu_item "0" "取消" "$RED"
        read -rp "$(ui_prompt '选择操作 [0-4]: ')" CHOICE
        case "$CHOICE" in
            1)
                warn "免密 sudo 允许 $USERNAME 无需密码执行任意 root 命令"
                read -rp "  输入用户名 $USERNAME 确认开启: " TOKEN
                if [ "$TOKEN" = "$USERNAME" ]; then
                    user_nopasswd_enable "$USERNAME"
                else
                    warn "确认不匹配，已取消"
                fi
                ;;
            2)
                ui_read_yes_no CONFIRM "  关闭 $USERNAME 的 Quench 免密 sudo？(Y/n): " y || return 1
                CONFIRM="${CONFIRM:-y}"
                echo "$CONFIRM" | grep -qiE '^y(es)?$' && user_nopasswd_disable "$USERNAME"
                ;;
            3) user_sudo_permissions_show "$USERNAME" ;;
            4) user_revoke_admin "$USERNAME" ;;
        esac
    else
        echo -e "  ${BOLD}$USERNAME${NC} 当前是普通用户。"
        menu_item "1" "授予 sudo/wheel 管理员权限"
        menu_item "2" "查看实际 sudo 权限" "$CYAN"
        menu_item "0" "取消" "$RED"
        read -rp "$(ui_prompt '选择操作 [0-2]: ')" CHOICE
        case "$CHOICE" in
            1) user_grant_admin "$USERNAME" ;;
            2) user_sudo_permissions_show "$USERNAME" ;;
        esac
    fi
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
user_password_manage() {
    local RC
    txn_write_begin "密码与账户锁定" || return 1
    user_password_manage_locked
    RC=$?
    txn_write_end
    return "$RC"
}

user_password_manage_locked() {
    print_header "密码与账户锁定"
    local USERNAME CHOICE TOKEN ACTOR
    USERNAME=$(user_select yes "选择用户") || return
    ACTOR=$(user_current_actor)
    echo -e "  当前状态：${BOLD}$(user_password_state "$USERNAME")${NC}"
    menu_item "1" "设置/修改密码"
    menu_item "2" "锁定密码登录" "$YELLOW"
    menu_item "3" "解除密码锁定"
    menu_item "0" "取消" "$RED"
    read -rp "$(ui_prompt '选择操作 [0-3]: ')" CHOICE
    case "$CHOICE" in
        1) user_set_password "$USERNAME" ;;
        2)
            [ "$USERNAME" != "$ACTOR" ] || { error "不能锁定当前登录用户 $USERNAME"; return 1; }
            if user_ready_admin "$USERNAME" && [ "$(user_ready_admin_count)" -le 1 ]; then
                error "不能锁定最后一个可通过 SSH 公钥接管的管理员"
                return 1
            fi
            read -rp "  输入用户名 $USERNAME 确认锁定: " TOKEN
            [ "$TOKEN" = "$USERNAME" ] || { warn "确认不匹配，已取消"; return; }
            passwd -l "$USERNAME" && audit_action "锁定用户 $USERNAME" SUCCESS && info "$USERNAME 已锁定 ✓"
            ;;
        3) passwd -u "$USERNAME" && audit_action "解锁用户 $USERNAME" SUCCESS && info "$USERNAME 已解锁 ✓" ;;
    esac
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
user_delete() {
    local RC
    txn_write_begin "删除用户" || return 1
    user_delete_locked
    RC=$?
    txn_write_end
    return "$RC"
}

user_delete_locked() {
    print_header "删除用户"
    local USERNAME USER_ID ACTOR TOKEN REMOVE_HOME
    USERNAME=$(user_select no "选择要删除的用户") || return
    USER_ID=$(user_uid "$USERNAME"); ACTOR=$(user_current_actor)
    [ "$USERNAME" != "$ACTOR" ] || { error "不能删除当前登录用户 $USERNAME"; return 1; }
    [ "$USER_ID" -ge "$(user_uid_min)" ] || { error "拒绝删除系统账户 $USERNAME"; return 1; }
    if user_is_admin "$USERNAME" && [ "$(user_admin_count)" -le 1 ]; then
        error "不能删除最后一个非 root 管理员"
        return 1
    fi
    if user_ready_admin "$USERNAME" && [ "$(user_ready_admin_count)" -le 1 ]; then
        error "不能删除最后一个可通过 SSH 公钥接管的管理员"
        return 1
    fi
    pgrep -u "$USERNAME" >/dev/null 2>&1 && warn "该用户仍有运行中的进程，删除可能失败"
    read -rp "  输入用户名 $USERNAME 确认删除: " TOKEN
    [ "$TOKEN" = "$USERNAME" ] || { warn "确认不匹配，已取消"; return; }
    ui_read_yes_no REMOVE_HOME "  同时删除家目录 $(user_home "$USERNAME")？(y/N): " n || return 1
    if command -v userdel >/dev/null 2>&1; then
        if echo "$REMOVE_HOME" | grep -qiE '^y(es)?$'; then userdel -r "$USERNAME"; else userdel "$USERNAME"; fi
    elif command -v deluser >/dev/null 2>&1; then
        if echo "$REMOVE_HOME" | grep -qiE '^y(es)?$'; then deluser --remove-home "$USERNAME"; else deluser "$USERNAME"; fi
    else
        error "系统缺少 userdel/deluser"
        return 1
    fi
    if user_nopasswd_path_exists "$USERNAME"; then
        if user_nopasswd_enabled "$USERNAME"; then
            user_nopasswd_disable "$USERNAME" || {
                error "用户已删除，但其免密 sudo 文件清理失败，请立即人工检查"
                return 1
            }
        else
            warn "用户已删除，但同名 sudoers 文件不属于 Quench，已保留并需要人工检查"
        fi
    fi
    audit_action "删除用户 $USERNAME" SUCCESS
    info "用户 $USERNAME 已删除 ✓"
}

user_ssh_keys_manage() {
    print_header "用户 SSH 公钥"
    local USERNAME
    USERNAME=$(user_select yes "选择用户") || return
    user_key_menu_for "$USERNAME"
}

user_select_ready_admin() {
    local USERNAME INDEX=1 INPUT
    local -a USERS=()
    while IFS= read -r USERNAME; do
        user_ready_admin "$USERNAME" || continue
        USERS+=("$USERNAME")
        printf '  %s[%d]%s %s · %s 个公钥\n' "$GREEN" "$INDEX" "$NC" "$USERNAME" "$(user_key_count "$USERNAME")" >&2
        INDEX=$((INDEX + 1))
    done < <(user_list_names)
    [ "${#USERS[@]}" -gt 0 ] || { error "没有同时满足非 root、管理员、有公钥这三个条件的用户"; return 1; }
    read -rp "  选择已测试登录的管理员（回车取消）: " INPUT
    [[ "$INPUT" =~ ^[0-9]+$ ]] && [ "$INPUT" -ge 1 ] && [ "$INPUT" -le "${#USERS[@]}" ] || return 1
    printf '%s\n' "${USERS[$((INPUT - 1))]}"
}

user_recommended_wizard() {
    print_header "推荐安全配置向导"
    local ADMIN="" CONFIRM
    echo "  1. 创建 sudo/wheel 管理员"
    echo "  2. 为管理员安装 SSH 公钥"
    echo "  3. 在另一个终端验证登录和 sudo"
    echo "  4. 可选迁移 SSH 端口"
    echo "  5. 禁止 root SSH 和密码认证"
    echo ""
    ui_read_yes_no CONFIRM "  开始向导？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$' || return
    CREATED_USER=""
    user_create yes || return
    ADMIN="$CREATED_USER"
    user_ready_admin "$ADMIN" || { warn "$ADMIN 尚未配置可用公钥，向导停止以避免锁死"; return; }
    warn "请保持当前窗口，并在另一个终端以 $ADMIN 登录后执行 sudo -v"
    read -rp "  测试成功后输入管理员用户名 $ADMIN: " CONFIRM
    [ "$CONFIRM" = "$ADMIN" ] || { warn "未确认，未修改 SSH 策略"; return; }
    ui_read_yes_no CONFIRM "  是否迁移 SSH 端口？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$' && change_port
    ssh_apply_recommended_policy "$ADMIN"
}
# ── Debian 用户改名：独立维护会话、持久记录、保留 UID/GID ──
# Python is embedded to keep the distributed script self-contained. Never eval
# journal contents or restore the entire account database over concurrent edits.
quench_rename_engine() {
    python3 - "$@" <<'QUENCH_RENAME_PY'
import base64, contextlib, datetime, hashlib, json, os, pathlib, re, shutil, signal, stat, subprocess, sys, tempfile, uuid

class RenameError(Exception):
    pass

class Rename:
    def __init__(self, root='/'):
        self.root = pathlib.Path(root).resolve()
        self.state = self.p('/var/lib/quench/user-rename')
        self.owner = os.geteuid()

    def p(self, name):
        return self.root / name.lstrip('/')

    def run(self, *args, missing=False):
        result = subprocess.run(args, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=60)
        if missing and result.returncode == 2:
            return ''
        if result.returncode:
            raise RenameError('%s 失败：%s' % (args[0], result.stderr.strip() or result.returncode))
        return result.stdout

    def plain(self, path, directory=False, owned=False):
        path = pathlib.Path(path)
        if not path.is_relative_to(self.root):
            raise RenameError('路径超出范围：' + str(path))
        for part in [path, *path.parents]:
            if part == self.root:
                break
            if part.is_symlink():
                raise RenameError('不接管符号链接：' + str(part))
        s = path.stat()
        if not (stat.S_ISDIR(s.st_mode) if directory else stat.S_ISREG(s.st_mode)):
            raise RenameError('不是预期的普通文件/目录：' + str(path))
        if owned and (s.st_uid != self.owner or s.st_mode & 0o022):
            raise RenameError('属主或写入权限不安全：' + str(path))
        return s

    def setup(self):
        for name in ('/var/lib/quench', '/var/lib/quench/user-rename'):
            path = self.p(name)
            path.mkdir(mode=0o700, parents=True, exist_ok=True)
            self.plain(path, directory=True, owned=True)
        os.chmod(self.state, 0o700)

    def atomic(self, path, data, mode=0o600, uid=None, gid=None):
        path = pathlib.Path(path)
        self.plain(path.parent, directory=True, owned=True)
        if path.exists() or path.is_symlink():
            self.plain(path, owned=True)
        fd, tmp = tempfile.mkstemp(prefix='.quench-rename.', dir=path.parent)
        try:
            with os.fdopen(fd, 'wb') as f:
                f.write(data)
                f.flush()
                os.fchmod(f.fileno(), mode)
                if uid is not None:
                    os.fchown(f.fileno(), uid, gid)
                os.fsync(f.fileno())
            os.replace(tmp, path)
            directory = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY)
            try:
                os.fsync(directory)
            finally:
                os.close(directory)
        finally:
            if os.path.exists(tmp):
                os.unlink(tmp)

    def save(self, rec):
        self.atomic(self.state / (rec['id'] + '.json'), json.dumps(rec, ensure_ascii=False, indent=2).encode())

    def load(self, ident):
        if not re.fullmatch(r'(rename|maint)-[0-9a-f]{12}', ident):
            raise RenameError('记录编号无效')
        path = self.state / (ident + '.json')
        self.plain(path, owned=True)
        rec = json.loads(path.read_text())
        if rec['id'] != ident:
            raise RenameError('记录身份不一致')
        return rec

    def records(self):
        return [self.load(p.stem) for p in sorted(self.state.glob('*.json'))]

    def pending(self, own=None):
        for rec in self.records():
            if rec['id'] != own and rec['status'] in ('applying', 'recovery-required'):
                raise RenameError('先在改名菜单恢复未完成记录：' + rec['id'])

    def name(self, value):
        if not re.fullmatch(r'[a-z_][a-z0-9_-]{0,31}', value) or value == 'root':
            raise RenameError('拒绝 root 或无效用户名')
        return value

    def entry(self, name, db='passwd'):
        text = self.run('getent', db, name, missing=True).strip()
        if not text:
            return None
        rows = text.splitlines()
        if len(rows) != 1:
            raise RenameError('账户数据库返回不唯一：' + name)
        return rows[0].split(':')

    def account(self, name):
        self.name(name)
        entry = self.entry(name)
        local = [l.split(':') for l in self.p('/etc/passwd').read_text().splitlines() if l.split(':')[0] == name]
        if not entry or local != [entry]:
            raise RenameError('只接管本机 /etc/passwd 账户：' + name)
        limits = dict(re.findall(r'^\s*(UID_MIN|UID_MAX)\s+(\d+)', self.p('/etc/login.defs').read_text(), re.M))
        uid = int(entry[2])
        if not int(limits.get('UID_MIN', 1000)) <= uid <= int(limits.get('UID_MAX', 60000)):
            raise RenameError('拒绝系统账户/保留 UID')
        if len([l for l in self.run('getent', 'passwd').splitlines() if l.split(':')[2] == str(uid)]) != 1:
            raise RenameError('存在共享 UID，不支持改名')
        shadow = self.entry(name, 'shadow')
        if not shadow or len(shadow) != 9:
            raise RenameError('无法读取本地密码与过期策略')
        return {'name': name, 'uid': uid, 'gid': int(entry[3]), 'home': entry[5],
                'shell': entry[6], 'comment': entry[4], 'shadow': shadow[1:],
                'groups': sorted(int(x) for x in self.run('id', '-G', name).split())}

    def idle(self, uid):
        # Both real and effective UIDs matter, including login shells and tmux.
        text = self.run('ps', '-eo', 'pid=,ruid=,euid=,comm=')
        busy = [l for l in text.splitlines() if str(uid) in l.split()[1:3]]
        if busy:
            raise RenameError('用户仍有进程；请退出其全部 SSH/tmux/screen 会话，不会自动杀进程：\n' + '\n'.join(busy[:12]))

    def keys(self, account):
        home = self.p(account['home'])
        self.plain(home, directory=True)
        sshdir = home / '.ssh'
        key = home / '.ssh/authorized_keys'
        hint = ('本改名向导要求目标账号已有可用公钥。请返回“用户管理 → 5 管理用户公钥”，'
                '为 %s 添加你自己的公钥，用该账号另开 SSH 会话验证登录后退出，再从独立维护账号重试；'
                '不会自动复制 root/临时账号的公钥或开启密码登录。' % account['name'])
        if (not sshdir.exists() and not sshdir.is_symlink()) or (not key.exists() and not key.is_symlink()):
            raise RenameError('目标账号 %s 缺少公钥文件 %s。%s' % (account['name'], key, hint))
        self.plain(sshdir, directory=True)
        self.plain(key)
        data = key.read_bytes()
        if not any(line.strip() and not line.lstrip().startswith(b'#') for line in data.splitlines()):
            raise RenameError('目标账号 %s 的公钥文件为空或只有注释：%s。%s' % (account['name'], key, hint))
        try:
            self.run('ssh-keygen', '-l', '-f', str(key))
        except RenameError:
            raise RenameError('无法校验目标账号 %s 的有效 SSH 公钥：%s；请检查公钥是否完整、格式是否正确以及文件是否可读。%s'
                              % (account['name'], key, hint)) from None
        if key.read_bytes() != data:
            raise RenameError('校验期间公钥文件发生变化，请重新检查后重试：' + str(key))
        return hashlib.sha256(data).hexdigest()

    def home_owner(self, home, uid):
        s = self.plain(self.p(home), directory=True)
        if s.st_uid != uid or s.st_mode & 0o022:
            raise RenameError('家目录属主/写入权限不安全：' + home)

    def ssh_guard(self, name):
        self.run('sshd', '-t')
        cfg = dict(line.split(' ', 1) for line in self.run('sshd', '-T', '-C',
                   'user=%s,host=localhost,addr=127.0.0.1' % name).splitlines() if ' ' in line)
        for key in ('allowusers', 'denyusers', 'allowgroups', 'denygroups'):
            if cfg.get(key):
                raise RenameError('存在 SSH 用户/组访问限制，需先人工迁移：' + key)
        if cfg.get('usepam') != 'yes' or cfg.get('pubkeyauthentication') != 'yes':
            raise RenameError('向导需要 UsePAM yes 和公钥认证；不会修改 SSH 策略')
        if cfg.get('authorizedkeyscommand', 'none') != 'none' or cfg.get('authorizedkeysfile') not in (
                '.ssh/authorized_keys', '.ssh/authorized_keys .ssh/authorized_keys2'):
            raise RenameError('自定义 SSH 公钥来源需要人工迁移')
        if cfg.get('authenticationmethods', 'any') not in ('any', 'publickey'):
            raise RenameError('多因素/定制认证策略需要人工处理')

    def fingerprint(self):
        out = {}
        for name in ('passwd', 'shadow', 'group', 'gshadow', 'subuid', 'subgid', 'login.defs'):
            path = self.p('/etc/' + name)
            if path.exists() or path.is_symlink():
                self.plain(path, owned=True)
                out[name] = hashlib.sha256(path.read_bytes()).hexdigest()
        return out

    def mailbox(self, old, new, uid):
        config = self.p('/etc/login.defs').read_text()
        layout = re.findall(r'^\s*MAIL_(DIR|FILE)\s+(\S+)', config, re.M)
        if any(kind == 'FILE' or value != '/var/mail' for kind, value in layout):
            raise RenameError('自定义邮箱布局需人工迁移')
        source, target = self.p('/var/mail/' + old), self.p('/var/mail/' + new)
        if target.exists() or target.is_symlink():
            raise RenameError('目标邮箱已存在')
        if not source.exists() and not source.is_symlink():
            return None
        s = self.plain(source)
        if s.st_uid != uid or s.st_size or s.st_nlink != 1:
            raise RenameError('仅自动迁移归属正确的空邮箱；非空/共享邮箱请人工处理')
        return {'uid': s.st_uid, 'gid': s.st_gid, 'mode': stat.S_IMODE(s.st_mode)}

    def move_mail(self, rec, restore=False):
        source = self.p('/var/mail/' + (rec['new'] if restore else rec['old']))
        target = self.p('/var/mail/' + (rec['old'] if restore else rec['new']))
        paths = [p for p in (source, target) if p.exists() or p.is_symlink()]
        expected = rec.get('mail')
        if not expected:
            if paths:
                raise RenameError('迁移期间意外出现邮箱，请人工确认')
            return
        if len(paths) != 1:
            raise RenameError('邮箱迁移状态异常')
        s = self.plain(paths[0])
        if s.st_size or s.st_nlink != 1 or {'uid': s.st_uid, 'gid': s.st_gid, 'mode': stat.S_IMODE(s.st_mode)} != expected:
            raise RenameError('邮箱发生变化，请人工处理，不会覆盖邮件')
        if paths[0] == source:
            os.rename(source, target)

    @staticmethod
    def cloud_storage_command(line):
        # Recognize only an argv-style LVM expansion. Do not exempt arbitrary
        # lines containing /dev/<old>/..., shell commands or additional argv.
        match = re.fullmatch(r'\s*-\s*\[([^\[\]\r\n]*)\]\s*(?:#.*)?', line.rstrip('\r\n'))
        if not match:
            return False
        args = []
        for field in match[1].split(','):
            value = field.strip()
            if len(value) >= 2 and value[0] in "\"'" and value[-1] == value[0]:
                value = value[1:-1]
            # No YAML escapes, shell expansion, tags or nested structures.
            if not re.fullmatch(r'[A-Za-z0-9_./+%=-]+', value):
                return False
            args.append(value)
        return (len(args) == 4 and args[0] in ('lvextend', '/sbin/lvextend', '/usr/sbin/lvextend')
                and args[1:3] == ['-l', '+100%FREE']
                and bool(re.fullmatch(r'/dev/[A-Za-z0-9_+.-]+/[A-Za-z0-9_+.-]+', args[3]))
                and all(part not in ('.', '..') for part in args[3].split('/')[2:]))

    def cloud_cache_path(self, path):
        """Allow only cloud-init's instance -> instances/<id> directory alias."""
        instance = self.p('/var/lib/cloud/instance')
        if not instance.is_symlink():
            self.plain(instance, directory=True, owned=True)
            self.plain(path, owned=True)
            return path
        self.plain(instance.parent, directory=True, owned=True)
        if instance.lstat().st_uid != self.owner:
            raise RenameError('cloud-init 实例链接属主不安全')
        target = instance.resolve(strict=True)
        if target.parent != self.p('/var/lib/cloud/instances'):
            raise RenameError('cloud-init 实例链接不在标准 instances 目录内')
        self.plain(target.parent, directory=True, owned=True)
        self.plain(target, directory=True, owned=True)
        resolved = target / path.name
        self.plain(resolved, owned=True)
        return resolved

    @staticmethod
    def cloud_chpasswd_names(text, old, new, rel):
        # Parse only files that might need this migration. PyYAML normally comes
        # with cloud-init; ordinary renames do not acquire a new dependency.
        if not re.search(r'\bchpasswd\s*:', text) or old not in text:
            return {}
        try:
            import yaml
        except ImportError:
            raise RenameError('解析 cloud-init chpasswd 需要 python3-yaml；请安装后重试') from None
        try:
            # Aliases/merges can make one scalar affect multiple consumers.
            # Never emit YAML exception text: it can contain password lines.
            if any(isinstance(t, (yaml.tokens.AnchorToken, yaml.tokens.AliasToken)) for t in yaml.scan(text)):
                raise ValueError()
            root = yaml.compose(text, Loader=yaml.SafeLoader)
            def mapping(node):
                if not isinstance(node, yaml.MappingNode) or node.tag != 'tag:yaml.org,2002:map':
                    raise ValueError()
                values = {}
                for key, value in node.value:
                    if not isinstance(key, yaml.ScalarNode) or key.tag != 'tag:yaml.org,2002:str' or key.value in values or key.value == '<<':
                        raise ValueError()
                    values[key.value] = value
                return values
            top = mapping(root)
            if 'chpasswd' not in top:
                return {}
            passwd = mapping(top['chpasswd'])
            if 'users' not in passwd:
                return {}
            users = passwd['users']
            if not isinstance(users, yaml.SequenceNode) or users.tag != 'tag:yaml.org,2002:seq':
                raise ValueError()
            changes, names = {}, set()
            for entry in users.value:
                fields = mapping(entry)
                name = fields.get('name')
                if not isinstance(name, yaml.ScalarNode) or name.tag != 'tag:yaml.org,2002:str':
                    raise ValueError()
                if name.value in names or (old != new and name.value == new):
                    raise ValueError()
                names.add(name.value)
                if name.value != old:
                    continue
                if set(fields) - {'name', 'password', 'type'} or name.style not in (None, "'", '"'):
                    raise ValueError()
                if name.start_mark.line != name.end_mark.line:
                    raise ValueError()
                quote = name.style or ''
                # Edits use the original scalar marks; no password is decoded,
                # rewritten, printed or passed to chpasswd.
                changes.setdefault(name.start_mark.line + 1, []).append(
                    (name.start_mark.column, name.end_mark.column, quote + new + quote))
            return changes
        except (yaml.YAMLError, ValueError, RecursionError):
            raise RenameError('无法安全迁移 cloud-init chpasswd.users：%s；请检查 YAML 结构、重复字段、锚点/别名或目标账号冲突（不输出敏感内容）' % rel) from None

    def cloud_disabled(self):
        # A persistent, trusted marker and the current boot must agree. Never
        # interpret a missing CLI, an error or a transient state as disabled.
        marker = self.p('/etc/cloud/cloud-init.disabled')
        if not marker.exists() and not marker.is_symlink():
            return False
        self.plain(marker.parent.parent, directory=True, owned=True)
        self.plain(marker.parent, directory=True, owned=True)
        self.plain(marker, owned=True)
        try:
            status = self.run('cloud-init', 'status', '--long')
        except (RenameError, OSError, subprocess.SubprocessError, UnicodeError):
            raise RenameError('无法核实 cloud-init 禁用状态，请检查 cloud-init status --long') from None
        states = [s.partition(':')[2].strip() for s in status.splitlines() if s.startswith('status:')]
        codes = [s.partition(':')[2].strip() for s in status.splitlines() if s.startswith('boot_status_code:')]
        if states != ['disabled'] or (codes and codes != ['disabled-by-marker-file']):
            raise RenameError('cloud-init 状态与禁用标记不一致，请核对后重试')
        return True

    def references(self, old, new, group=False, skip=None):
        """Simple ALL sudo rules, default_user.name and chpasswd.users[].name migrate.
        Disabled instance caches require acknowledgement. Other unknown references block.
        This is deliberately not a promise to discover arbitrary app databases.
        """
        token = re.compile(r'(?<![\w-])' + re.escape(old) + r'(?![\w-])')
        patches, inventory, blocked = [], {}, []
        disabled = None
        roots = ['/etc/sudoers', '/etc/sudoers.d', '/etc/ssh/sshd_config', '/etc/ssh/sshd_config.d',
                 '/etc/subuid', '/etc/subgid',
                 '/etc/cloud/cloud.cfg', '/etc/cloud/cloud.cfg.d', '/etc/systemd/system',
                 '/usr/lib/systemd/system', '/etc/crontab', '/etc/cron.d', '/etc/cron.daily',
                 '/etc/cron.hourly', '/etc/cron.weekly', '/etc/cron.monthly', '/etc/security',
                 '/var/lib/cloud/instance/user-data.txt', '/var/lib/cloud/instance/vendor-data.txt']
        paths = set()
        for name in roots:
            path = self.p(name)
            if path.is_dir():
                paths.update(p for p in path.rglob('*') if not p.is_dir())
            elif path.exists() or path.is_symlink():
                paths.add(path)
        for path in sorted(paths):
            rel = '/' + str(path.relative_to(self.root))
            if rel == skip:
                continue
            # A systemd mask is a unit symlink to /dev/null, not a config to
            # read. Track it so unmasking during confirmation still invalidates
            # the plan; other special files remain unsupported.
            if (rel.startswith(('/etc/systemd/system/', '/usr/lib/systemd/system/')) and
                    path.is_symlink() and path.resolve() == pathlib.Path('/dev/null')):
                inventory[rel] = 'systemd-mask:/dev/null'
                continue
            if not path.exists():
                if path.is_symlink():
                    continue  # disabled/dangling systemd aliases
                raise RenameError('引用扫描期间文件消失：' + rel)
            cloud_cache = rel in ('/var/lib/cloud/instance/user-data.txt', '/var/lib/cloud/instance/vendor-data.txt')
            if cloud_cache:
                path = self.cloud_cache_path(path)
                inventory['cloud-target:' + rel] = '/' + str(path.relative_to(self.root))
            if not path.is_file():
                raise RenameError('无法扫描非普通配置：' + rel)
            if path.stat().st_size > 2 * 1024 * 1024:
                raise RenameError('配置过大，需人工检查：' + rel)
            data = path.read_bytes()
            inventory[rel] = hashlib.sha256(data).hexdigest()
            text = data.decode('utf-8', errors='replace')
            # Keep both cache files byte-for-byte, even chpasswd entries.
            # Their resolved targets and hashes above are still checked at apply.
            if cloud_cache and old != new and old in text:
                if disabled is None:
                    disabled = self.cloud_disabled()
                if disabled:
                    hits = sum(1 for line in text.splitlines() if not line.lstrip().startswith('#')
                               and token.search(line) and not self.cloud_storage_command(line))
                    if hits:
                        inventory.setdefault('retained-cache', {})[rel] = hits
                    continue
            cloud_file = rel.startswith('/etc/cloud/') or cloud_cache
            name_changes = self.cloud_chpasswd_names(text, old, new, rel) if cloud_file else {}
            if rel in ('/etc/subuid', '/etc/subgid') and old != new and any(l.split(':')[0] == new for l in text.splitlines()):
                raise RenameError('目标名字已有 subordinate ID 分配：' + rel)
            output, cloud_indent = [], None
            for number, line in enumerate(text.splitlines(keepends=True), 1):
                stripped = line.strip()
                active = stripped and not stripped.startswith('#')
                # sudo includes starting with # are real directives.
                if rel.startswith('/etc/sudoers') and re.match(r'^[#@]include', stripped):
                    if stripped not in ('@includedir /etc/sudoers.d', '#includedir /etc/sudoers.d'):
                        blocked.append('%s:%s 自定义 sudo include' % (rel, number))
                    active = False
                if rel.startswith('/etc/ssh/') and active:
                    if re.match(r'(?i)^match\s', stripped) and stripped.lower() != 'match all':
                        blocked.append('%s:%s SSH Match 条件需人工确认' % (rel, number))
                    if re.match(r'(?i)^include\s', stripped) and stripped.lower() != 'include /etc/ssh/sshd_config.d/*.conf':
                        blocked.append('%s:%s 自定义 SSH Include' % (rel, number))
                changed = line
                for start, end, replacement in sorted(name_changes.get(number, []), reverse=True):
                    changed = changed[:start] + replacement + changed[end:]
                if rel in ('/etc/subuid', '/etc/subgid') and re.fullmatch(re.escape(old) + r':\d+:\d+\n?', line):
                    changed = new + line[len(old):]
                if rel.startswith('/etc/cloud/') and active:
                    indent = len(line) - len(line.lstrip(' '))
                    if cloud_indent is not None and indent <= cloud_indent:
                        cloud_indent = None
                    if re.fullmatch(r'default_user:\s*(?:#.*)?', stripped):
                        cloud_indent = indent
                    match = re.fullmatch(r'(\s*name:\s*)([\'\"]?)' + re.escape(old) + r'\2(\s*(?:#.*)?)(\r?\n)?', line)
                    if match and cloud_indent is not None:
                        changed = match[1] + match[2] + new + match[2] + match[3] + (match[4] or '')
                if rel.startswith('/etc/sudoers') and active:
                    match = re.fullmatch(r'(\s*)(%?)' + re.escape(old) + r'(\s+ALL\s*=\s*\(ALL(?::ALL)?\)\s*(?:NOPASSWD:\s*)?ALL\s*(?:#.*)?)(\r?\n)?', line)
                    if match and (not match[2] or group):
                        changed = match[1] + match[2] + new + match[3] + (match[4] or '')
                # The cloud image's default login is often literally 'debian'.
                # Its distro field / official archive URI are not user references.
                distro_value = rel.startswith('/etc/cloud/') and old == 'debian' and (
                    re.fullmatch(r'distro:\s*[\'\"]?debian[\'\"]?\s*(?:#.*)?', stripped) or
                    re.fullmatch(r'(?:-\s*)?(?:uri|primary|security):\s*[\'\"]?https?://(?:deb|security|archive)\.debian\.org/debian(?:-security)?/?[\'\"]?\s*(?:#.*)?', stripped))
                storage_command = cloud_file and self.cloud_storage_command(line)
                if number in name_changes and old != new and token.search(changed):
                    # A flow-style line may also contain another real reference.
                    blocked.append('%s:%s 用户名字段之外仍有旧名引用' % (rel, number))
                if active and token.search(line) and changed == line and not distro_value and not storage_command:
                    blocked.append('%s:%s 引用了旧用户名' % (rel, number))
                output.append(changed)
            candidate = ''.join(output).encode()
            if candidate != data:
                try:
                    data.decode('utf-8')
                except UnicodeError:
                    raise RenameError('待迁移配置不是有效 UTF-8，保留原件：' + rel) from None
                s = self.plain(path, owned=True)
                target = rel
                if rel == '/etc/sudoers.d/91-quench-nopasswd-' + old:
                    target = '/etc/sudoers.d/91-quench-nopasswd-' + new
                    if self.p(target).exists() or self.p(target).is_symlink():
                        raise RenameError('目标 sudoers 文件已存在：' + target)
                patches.append({'path': rel, 'target': target, 'before': base64.b64encode(data).decode(),
                                'after': base64.b64encode(candidate).decode(), 'mode': stat.S_IMODE(s.st_mode),
                                'uid': s.st_uid, 'gid': s.st_gid})
                if cloud_cache:
                    patches[-1]['cloud_path'] = '/' + str(path.relative_to(self.root))
        for name in ('/var/spool/cron/crontabs/', '/var/lib/systemd/linger/'):
            if self.p(name + old).exists() or self.p(name + old).is_symlink():
                blocked.append(name + old + ' 需要先人工迁移/清理')
        if blocked:
            raise RenameError('检测到不支持自动迁移的引用：\n' + '\n'.join(blocked[:30]))
        return patches, inventory

    def home_guard(self, home, target=None):
        if not re.fullmatch(r'/home/[a-z_][a-z0-9_-]{0,31}', home):
            raise RenameError('自动处理仅支持 /home/<用户名> 普通家目录')
        path = self.p(home)
        self.plain(path, directory=True)
        self.plain(path.parent, directory=True, owned=True)
        # Moving/removing mounted home directories could lose unrelated data.
        if path.stat().st_dev != path.parent.stat().st_dev or path.is_mount():
            raise RenameError('家目录是独立挂载点，需人工迁移')
        mountinfo = self.p('/proc/self/mountinfo')
        if mountinfo.exists():
            for line in mountinfo.read_text().splitlines():
                point = line.split()[4].replace('\\040', ' ')
                if point == home or point.startswith(home + '/'):
                    raise RenameError('家目录含挂载点，需先卸载：' + point)
        if target and (self.p(target).exists() or self.p(target).is_symlink()):
            raise RenameError('目标家目录已存在：' + target)

    def plan(self, old, new, move, actor):
        self.pending()
        self.name(new)
        if old == new or old == actor or old.startswith('quench-maint-'):
            raise RenameError('不能改名当前登录用户/临时维护账号，或使用相同名字')
        account = self.account(old)
        if account['shell'].endswith(('nologin', '/false')):
            raise RenameError('拒绝服务账户')
        if self.entry(new) or self.entry(new, 'group'):
            raise RenameError('目标用户或组已存在')
        self.idle(account['uid'])
        keys = self.keys(account)
        self.ssh_guard(old)
        self.ssh_guard(new)
        self.run('visudo', '-c')
        home = '/home/' + new if move else account['home']
        if move and account['home'] != '/home/' + old:
            raise RenameError('自定义家目录请选“不移动家目录”或人工迁移')
        self.home_guard(account['home'], home if move else None)
        self.home_owner(account['home'], account['uid'])
        mail = self.mailbox(old, new, account['uid'])
        primary = self.entry(old, 'group')
        local_group = [l.split(':') for l in self.p('/etc/group').read_text().splitlines() if l.split(':')[0] == old]
        private = bool(primary and local_group == [primary] and int(primary[2]) == account['gid'] and
                       set(filter(None, primary[3].split(','))) <= {old} and
                       all(l.split(':')[0] == old or int(l.split(':')[3]) != account['gid']
                           for l in self.run('getent', 'passwd').splitlines()))
        patches, inventory = self.references(old, new, private)
        rec = {'id': 'rename-' + uuid.uuid4().hex[:12], 'status': 'prepared', 'old': old, 'new': new,
               'account': account, 'new_home': home, 'group': private, 'keys': keys, 'mail': mail,
               'patches': patches, 'inventory': inventory, 'database': self.fingerprint()}
        self.save(rec)
        print('保持 UID %s / GID %s，家目录 %s → %s，同名私有组改名：%s' %
              (account['uid'], account['gid'], account['home'], home, '是' if private else '否'))
        for patch in patches:
            print('迁移配置：%s → %s' % (patch['path'], patch['target']))
        if any('cloud_path' in patch for patch in patches):
            print('仅同步本机 cloud-init 缓存；供应商原始模板/seed 不会随之改动，重新初始化前需同步核对。')
        if 'retained-cache' in inventory:
            print('警告：cloud-init 已禁用，以下实例缓存将保留旧用户名，不会改写。')
            for rel, hits in inventory['retained-cache'].items():
                print('保留缓存：%s（%d 行引用）' % (rel, hits))
            print('请核对厂商初始化脚本和业务配置。重新启用 cloud-init 或重建前，需核对原始模板和缓存。')
        print('记录：' + rec['id'])
        return rec['id']

    @contextlib.contextmanager
    def subid_lock(self, path):
        # shadow-utils uses a PID-bearing .lock file. O_EXCL respects its
        # exclusion protocol; never guess at or delete someone else's lock.
        if path.name not in ('subuid', 'subgid') or path.parent != self.p('/etc'):
            yield
            return
        lock = pathlib.Path(str(path) + '.lock')
        fd = os.open(lock, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        inode = os.fstat(fd).st_ino
        try:
            os.write(fd, (str(os.getpid()) + '\0').encode())
            os.close(fd)
            fd = None
            yield
        finally:
            if fd is not None:
                os.close(fd)
            if lock.exists() and lock.lstat().st_ino == inode:
                lock.unlink()

    def write_patches(self, rec, restore=False):
        for patch in (reversed(rec['patches']) if restore else rec['patches']):
            with self.subid_lock(self.p(patch['path'])):
                self.write_patch(patch, restore)

    def patch_paths(self, patch):
        src, dst = self.p(patch['path']), self.p(patch['target'])
        if 'cloud_path' in patch:
            if patch['path'] not in ('/var/lib/cloud/instance/user-data.txt', '/var/lib/cloud/instance/vendor-data.txt') or src != dst:
                raise RenameError('cloud-init 配置记录路径不合法')
            resolved = self.cloud_cache_path(src)
            if resolved != self.p(patch['cloud_path']):
                raise RenameError('cloud-init 实例目标已变化，保留现场')
            src = dst = resolved
        return src, dst

    def write_patch(self, patch, restore=False):
        src, dst = self.patch_paths(patch)
        before, after = (base64.b64decode(patch[k]) for k in ('before', 'after'))
        for path in {src, dst}:
            if path.exists() or path.is_symlink():
                self.plain(path, owned=True)
                if path.read_bytes() not in (before, after):
                    raise RenameError('配置已被其他程序修改，保留现场：' + str(path))
        if not restore and (not src.exists() or src.read_bytes() not in (before, after)):
            raise RenameError('原配置已变化：' + str(src))
        self.atomic(src if restore else dst, before if restore else after,
                    patch['mode'], patch['uid'], patch['gid'])
        extra = dst if restore else src
        if src != dst and extra.exists():
            extra.unlink()

    def verify(self, rec, restored=False):
        expected = dict(rec['account'])
        if not restored:
            expected.update(name=rec['new'], home=rec['new_home'])
        if self.account(expected['name']) != expected:
            raise RenameError('UID/GID、组成员、密码策略、shell 或家目录验证失败')
        if self.entry(rec['new'] if restored else rec['old']):
            raise RenameError('旧/新账户意外同时存在')
        if self.keys(expected) != rec['keys']:
            raise RenameError('SSH 公钥内容发生变化')
        self.home_owner(expected['home'], expected['uid'])
        other = rec['new'] if restored else rec['old']
        if self.mailbox(expected['name'], other, expected['uid']) != rec.get('mail'):
            raise RenameError('邮箱状态验证失败')
        for patch in rec['patches']:
            src, dst = self.patch_paths(patch)
            path = src if restored else dst
            wanted = base64.b64decode(patch['before'] if restored else patch['after'])
            if not path.is_file() or path.read_bytes() != wanted:
                raise RenameError('迁移配置验证失败：' + str(path))
        if rec['group']:
            group = self.entry(expected['name'], 'group')
            if not group or int(group[2]) != expected['gid']:
                raise RenameError('私有组 GID 验证失败')
        self.run('visudo', '-c')
        self.ssh_guard(expected['name'])

    def restore(self, rec):
        old, new, account = rec['old'], rec['new'], rec['account']
        self.idle(account['uid'])
        current = self.entry(new) or self.entry(old)
        if not current or int(current[2]) != account['uid'] or int(current[3]) != account['gid']:
            raise RenameError('账户身份变化，拒绝自动恢复')
        if self.entry(new) and self.entry(old):
            raise RenameError('两个账户同时存在，拒绝覆盖')
        self.run('usermod', '-e', '1', current[0])
        if current[0] == new:
            self.run('usermod', '-l', old, '-d', account['home'], new)
        self.move_mail(rec, restore=True)
        if rec['group'] and self.entry(new, 'group'):
            if self.entry(old, 'group') or int(self.entry(new, 'group')[2]) != account['gid']:
                raise RenameError('组身份变化，拒绝恢复')
            self.run('groupmod', '-n', old, new)
        if rec['new_home'] != account['home'] and self.p(rec['new_home']).exists():
            self.home_guard(rec['new_home'], account['home'])
            os.rename(self.p(rec['new_home']), self.p(account['home']))
        self.write_patches(rec, restore=True)
        self.run('usermod', '-e', account['shadow'][6], old)
        self.verify(rec, restored=True)
        rec['status'] = 'rolled-back'
        self.save(rec)

    def apply(self, ident, actor, keep_cache='n'):
        rec = self.load(ident)
        self.pending(ident)
        if rec['status'] != 'prepared' or actor in (rec['old'], rec['new']):
            raise RenameError('记录状态或当前会话不允许执行')
        if 'retained-cache' in rec['inventory'] and keep_cache != 'y':
            raise RenameError('尚未确认保留已禁用的 cloud-init 实例缓存')
        if self.account(rec['old']) != rec['account'] or self.fingerprint() != rec['database']:
            raise RenameError('确认期间账户数据库变化，请重新生成计划')
        if self.entry(rec['new']) or self.entry(rec['new'], 'group') or self.keys(rec['account']) != rec['keys']:
            raise RenameError('确认期间目标身份或公钥变化，请重新生成计划')
        if self.mailbox(rec['old'], rec['new'], rec['account']['uid']) != rec.get('mail'):
            raise RenameError('确认期间邮箱发生变化，请重新生成计划')
        if self.references(rec['old'], rec['new'], rec['group']) != (rec['patches'], rec['inventory']):
            raise RenameError('确认期间配置变化，请重新生成计划')
        self.idle(rec['account']['uid'])
        self.home_guard(rec['account']['home'], rec['new_home'] if rec['new_home'] != rec['account']['home'] else None)
        self.home_owner(rec['account']['home'], rec['account']['uid'])
        backup = self.state / (ident + '-backup')
        backup.mkdir(mode=0o700)
        for name in rec['database']:
            shutil.copy2(self.p('/etc/' + name), backup / name)
            os.chmod(backup / name, 0o600)
        rec['status'] = 'applying'
        self.save(rec)
        try:
            # Account expiration blocks new PAM logins, including keys. Do not
            # kill existing sessions or weaken SSH authentication to get around it.
            self.run('usermod', '-e', '1', rec['old'])
            self.idle(rec['account']['uid'])
            if rec['new_home'] != rec['account']['home']:
                os.rename(self.p(rec['account']['home']), self.p(rec['new_home']))
            self.run('usermod', '-l', rec['new'], '-d', rec['new_home'], rec['old'])
            self.move_mail(rec)
            if rec['group']:
                self.run('groupmod', '-n', rec['new'], rec['old'])
            self.write_patches(rec)
            self.run('visudo', '-c')
            self.run('usermod', '-e', rec['account']['shadow'][6], rec['new'])
            self.verify(rec)
            rec['status'] = 'renamed'
            self.save(rec)
        except BaseException as exc:
            for sig in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
                signal.signal(sig, signal.SIG_IGN)
            try:
                self.restore(rec)
                detail = '已验证恢复原账户'
            except BaseException as recovery:
                rec['status'] = 'recovery-required'
                self.save(rec)
                detail = '恢复未确认，请保留维护会话并使用恢复入口：%s (%s)' % (ident, recovery)
            raise RenameError('%s；%s' % (exc, detail))
        print('改名完成，UID/GID 未变。请另开终端用新名字登录并测试 sudo，再清理临时账号。')

    def temp_create(self, source, key):
        self.pending()
        account = self.account(source)
        for rec in self.records():
            if rec['id'].startswith('maint-') and rec.get('source_uid') == account['uid'] and rec['status'] != 'deleted':
                raise RenameError('已有临时账号记录，请先查看/清理：' + rec['id'])
        if not self.entry('sudo', 'group'):
            raise RenameError('缺少 Debian sudo 管理员组')
        if not re.fullmatch(r'(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(?:256|384|521)|sk-ssh-ed25519@openssh.com|sk-ecdsa-sha2-nistp256@openssh.com) [A-Za-z0-9+/=]+(?: [^\r\n]*)?', key):
            raise RenameError('只接受单行、无附加选项的 SSH 公钥')
        ident = 'maint-' + uuid.uuid4().hex[:12]
        name = 'quench-' + ident
        home = '/home/' + name
        rule = '/etc/sudoers.d/92-' + name
        comment = 'Quench temporary maintenance ' + ident
        if self.entry(name) or self.entry(name, 'group') or self.p(home).exists() or self.p(home).is_symlink() or self.p(rule).exists() or self.p('/var/mail/' + name).exists() or self.p('/var/mail/' + name).is_symlink():
            raise RenameError('临时账号目标冲突，请重试')
        self.ssh_guard(name)
        self.references(name, name, skip=rule)
        self.run('visudo', '-c')
        keyfile = self.state / (ident + '.pub')
        self.atomic(keyfile, (key + '\n').encode())
        self.run('ssh-keygen', '-l', '-f', str(keyfile))
        rec = {'id': ident, 'status': 'creating', 'name': name, 'source_uid': account['uid'],
               'home': home, 'rule': rule, 'comment': comment}
        self.save(rec)  # Before useradd, so interruption cannot hide the account.
        try:
            skeleton = self.state / 'empty-skel'
            skeleton.mkdir(mode=0o700, exist_ok=True)
            self.plain(skeleton, directory=True, owned=True)
            if any(skeleton.iterdir()):
                raise RenameError('临时账号专用 skeleton 目录不是空目录')
            expiry = str(datetime.date.today() + datetime.timedelta(days=3))
            self.run('useradd', '-m', '-U', '-s', '/bin/bash', '-G', 'sudo', '-c', comment,
                     '-k', str(skeleton), '-e', expiry, '-K', 'SUB_UID_COUNT=0', '-K', 'SUB_GID_COUNT=0', name)
            entry = self.account(name)
            rec.update(uid=entry['uid'], gid=entry['gid'])
            self.save(rec)
            sshdir = self.p(home + '/.ssh')
            sshdir.mkdir(mode=0o700)
            auth = sshdir / 'authorized_keys'
            self.atomic(auth, (key + '\n').encode(), 0o600)
            os.chown(auth, entry['uid'], entry['gid'])
            os.chown(sshdir, entry['uid'], entry['gid'])
            rule_data = ('# Managed by Quench: temporary maintenance %s\n%s ALL=(ALL:ALL) NOPASSWD: ALL\n' % (ident, name)).encode()
            self.atomic(self.p(rule), rule_data, 0o440)
            self.run('visudo', '-c')
            self.run('runuser', '-u', name, '--', 'sudo', '-n', 'true')
            rec['status'] = 'temporary'
            self.save(rec)
        except BaseException:
            rec['status'] = 'creation-incomplete'
            self.save(rec)
            raise RenameError('临时账号创建未完成，未执行改名。请从清理入口处理记录：' + ident)
        print('临时账号：%s（UID %s，%s 到期；无密码，仅公钥，免密 sudo）' % (name, rec['uid'], expiry))
        print('另开终端登录该账号，执行 sudo -n true，再用 sudo v → 1 → r → 1 改名。')
        print('请退出原账号的所有 SSH/tmux/screen 会话；不会自动关闭你的连接。')
        print('记录：' + ident)

    def residue(self, rec):
        # Scan each mounted local filesystem, not just /home. Never delete by
        # numeric UID: the user reviews unexpected files instead of losing data.
        mounts = {'/'}
        info = self.p('/proc/self/mountinfo')
        if info.exists():
            for line in info.read_text().splitlines():
                left, right = line.split(' - ', 1)
                if right.split()[0] in ('ext2', 'ext3', 'ext4', 'xfs', 'btrfs', 'zfs', 'overlay', 'f2fs', 'tmpfs'):
                    mounts.add(left.split()[4].replace('\\040', ' '))
        unexpected = []
        for mount in sorted(mounts):
            found = self.run('find', str(self.p(mount)), '-xdev', '(', '-uid', str(rec['uid']), '-o',
                             '-gid', str(rec['gid']), ')', '-print')
            for name in found.splitlines():
                path = pathlib.Path(name)
                home = self.p(rec['home'])
                if path != home and not path.is_relative_to(home) and path != self.p('/var/mail/' + rec['name']):
                    unexpected.append(name)
        if unexpected:
            raise RenameError('临时 UID/GID 在家目录外仍拥有文件，请先人工处理（不会按 UID 全盘删除）：\n' + '\n'.join(unexpected[:30]))

    def temp_clean(self, ident, actor):
        self.pending()
        rec = self.load(ident)
        if not ident.startswith('maint-') or rec['status'] == 'deleted' or actor == rec['name']:
            raise RenameError('不是待清理临时账号，或仍在使用它登录')
        keeper = self.account(actor)  # Must actually be back in the retained UID.
        if keeper['uid'] != rec['source_uid']:
            raise RenameError('请先用原账号/改名后的账号登录并通过 sudo 进入 Quench，再清理临时账号')
        self.keys(keeper)
        self.ssh_guard(actor)
        self.run('sudo', '-l', '-U', actor)
        entry = self.entry(rec['name'])
        if entry:
            account = self.account(rec['name'])
            if account['comment'] != rec['comment'] or account['home'] != rec['home']:
                raise RenameError('临时账号身份或家目录变化，拒绝删除')
            if 'uid' in rec and (account['uid'], account['gid']) != (rec['uid'], rec['gid']):
                raise RenameError('临时 UID/GID 已变化，拒绝删除')
            rec.update(uid=account['uid'], gid=account['gid'])
            self.save(rec)
            self.idle(rec['uid'])
            self.home_guard(rec['home'])
            self.home_owner(rec['home'], rec['uid'])
            mail = self.p('/var/mail/' + rec['name'])
            if mail.exists() or mail.is_symlink():
                s = self.plain(mail)
                if s.st_uid != rec['uid'] or s.st_nlink != 1:
                    raise RenameError('临时邮箱属主或链接异常，拒绝清理')
            self.references(rec['name'], rec['name'], skip=rec['rule'])
            self.residue(rec)
        elif 'uid' not in rec:
            if self.p(rec['home']).exists() or self.entry(rec['name'], 'group'):
                raise RenameError('创建中断且身份无法确认，请人工清理')
        rule = self.p(rec['rule'])
        expected = ('# Managed by Quench: temporary maintenance %s\n%s ALL=(ALL:ALL) NOPASSWD: ALL\n' % (ident, rec['name'])).encode()
        if rule.exists() or rule.is_symlink():
            self.plain(rule, owned=True)
            if rule.read_bytes() != expected:
                raise RenameError('临时 sudo 授权被改动，拒绝删除')
        if entry:
            self.run('usermod', '-e', '1', rec['name'])
            self.idle(rec['uid'])
        # Revoke our grant before userdel, so a partial userdel failure cannot
        # leave a passwordless grant for a future account reusing the name.
        if rule.exists():
            rule.unlink()
        self.run('visudo', '-c')
        if entry:
            self.run('userdel', '-r', rec['name'])
        if self.entry(rec['name']):
            raise RenameError('账户仍存在，清理未完成')
        if self.p(rec['home']).exists() or self.p(rec['home']).is_symlink():
            raise RenameError('家目录仍存在，清理未完成；请人工核对，不会递归强删')
        if self.p('/var/mail/' + rec['name']).exists() or self.p('/var/mail/' + rec['name']).is_symlink():
            raise RenameError('临时邮箱仍存在，清理未完成')
        group = self.entry(rec['name'], 'group')
        if group:
            if int(group[2]) != rec.get('gid') or group[3] or any(int(l.split(':')[3]) == rec['gid'] for l in self.run('getent', 'passwd').splitlines()):
                raise RenameError('同名组仍被使用，拒绝删除')
            self.run('groupdel', rec['name'])
        if rule.exists():
            rule.unlink()
        self.run('visudo', '-c')
        if 'uid' in rec:
            self.residue(rec)
        pub = self.state / (ident + '.pub')
        if pub.exists():
            pub.unlink()
        rec['status'] = 'deleted'
        self.save(rec)
        print('临时账号、专属组、家目录和 sudo 授权已清理；保留审计记录，不占用 UID。')

    def recover(self, ident, actor):
        rec = self.load(ident)
        self.pending(ident)
        if rec['status'] not in ('applying', 'recovery-required') or actor in (rec['old'], rec['new']):
            raise RenameError('没有可恢复改名，或当前会话不是独立维护账号')
        try:
            self.restore(rec)
        except BaseException:
            rec['status'] = 'recovery-required'
            self.save(rec)
            raise
        print('已验证恢复原账户；保留历史记录和备份。')

    def main(self, args):
        self.setup()
        mode, *values = args
        if mode == 'list':
            for rec in self.records():
                print('%s  %s  %s' % (rec['id'], rec['status'], rec.get('name') or rec['old'] + ' → ' + rec['new']))
        elif mode == 'plan':
            old, new, move, actor = values
            self.plan(old, new, move == 'yes', actor)
        elif mode == 'apply':
            self.apply(*values)
        elif mode == 'temp-create':
            # Public key arrives via an inherited file descriptor, not argv.
            self.temp_create(values[0], os.fdopen(3).read().strip())
        elif mode == 'temp-clean':
            self.temp_clean(*values)
        elif mode == 'recover':
            self.recover(*values)
        else:
            raise RenameError('未知操作')

if __name__ == '__main__':
    def interrupted(sig, frame):
        raise RenameError('操作被信号中断')
    for sig in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
        signal.signal(sig, interrupted)
    try:
        Rename().main(sys.argv[1:])
    except (Exception, KeyboardInterrupt) as exc:
        print('用户改名向导：' + str(exc), file=sys.stderr)
        sys.exit(1)
QUENCH_RENAME_PY
}

quench_rename_supported() {
    local TOOL
    [ "$(system_update_os_value ID)" = debian ] || { error "用户改名向导目前仅支持 Debian 12/13"; return 1; }
    case "$(system_update_os_value VERSION_ID)" in 12|13) ;; *) error "需要 Debian 12/13"; return 1 ;; esac
    for TOOL in python3 useradd usermod userdel groupmod groupdel getent id ps find sshd ssh-keygen sudo visudo runuser; do
        command -v "$TOOL" >/dev/null 2>&1 || { error "缺少 ${TOOL}，请先安装相关系统工具"; return 1; }
    done
}

quench_rename_change() (
    local ACTION="$1" ACTOR OLD NEW MOVE PLAN IDENT KEY TOKEN RC=0 KEEP_CACHE=n
    quench_rename_supported || return 1
    ACTOR=$(user_current_actor)
    txn_write_begin "用户改名向导：$ACTION" || return 1
    trap 'txn_write_end' EXIT
    case "$ACTION" in
        rename)
            OLD=$(user_select no "选择要改名的用户") || return 0
            [ "$OLD" != "$ACTOR" ] || { error "请先创建临时维护账号并切换登录；不能给当前登录账号改名"; return 1; }
            read -rp "新用户名（回车取消）: " NEW || return 0
            [ -n "$NEW" ] || return 0
            ui_read_yes_no MOVE "同时将标准家目录 /home/$OLD 改为 /home/${NEW}？(Y/n): " y || return 0
            case "$MOVE" in ''|y|Y) MOVE=yes ;; n|N) MOVE=no ;; *) error "无效选择"; return 1 ;; esac
            PLAN=$(quench_rename_engine plan "$OLD" "$NEW" "$MOVE" "$ACTOR") || return 1
            printf '%s\n' "$PLAN"
            IDENT=$(printf '%s\n' "$PLAN" | sed -n 's/^记录：//p')
            if [[ "$PLAN" == *"保留缓存："* ]]; then
                ui_read_yes_no KEEP_CACHE "已核对相关脚本，保留上述缓存并继续改名？(y/N): " n || return 0
                [ "$KEEP_CACHE" = y ] || { info "已取消"; return 0; }
            fi
            warn "请确认这是新机器或已核对业务配置；无法扫描应用数据库、远程配置或任意自定义脚本中的用户名引用"
            read -rp "已从独立维护账号操作；输入 RENAME $OLD TO $NEW 确认: " TOKEN || return 0
            [ "$TOKEN" = "RENAME $OLD TO $NEW" ] || { info "已取消"; return 0; }
            quench_rename_engine apply "$IDENT" "$ACTOR" "$KEEP_CACHE" || RC=$?
            ;;
        prepare)
            OLD=$(user_select no "选择需要保留/改名的原账号") || return 0
            read -rp "粘贴用于临时账号登录的一行 SSH 公钥（不会生成私钥）: " KEY || return 0
            [ -n "$KEY" ] || return 0
            confirm_change_preview "创建临时维护管理员" "仅公钥登录，免密 sudo 等同完整 root 权限；账号 3 天后到期但不会自动删除" \
                "测试临时账号登录后再退出原账号；改名后必须返回此菜单清理临时账号" || return 0
            quench_rename_engine temp-create "$OLD" 3<<< "$KEY" || RC=$?
            ;;
        cleanup|recover)
            quench_rename_engine list || return 1
            read -rp "输入要处理的完整记录编号（回车取消）: " IDENT || return 0
            [ -n "$IDENT" ] || return 0
            if [ "$ACTION" = cleanup ]; then
                confirm_change_preview "删除本向导的临时账号" "确认已用保留的账号登录并通过 sudo 进入 Quench，且已退出临时账号的全部会话" \
                    "删除临时账号、独占组、家目录（含公钥）、邮箱及专属 sudo 授权；不会抹除审计日志" || return 0
                quench_rename_engine temp-clean "$IDENT" "$ACTOR" || RC=$?
            else
                confirm_change_preview "恢复未完成的改名" "保持当前独立维护会话；尝试恢复原名字、家目录及本次变更的配置" \
                    "身份或配置被外部改动时停止，不覆盖整个 passwd/shadow 数据库" || return 0
                quench_rename_engine recover "$IDENT" "$ACTOR" || RC=$?
            fi
            ;;
        *) return 2 ;;
    esac
    if [ "$RC" -eq 0 ]; then audit_action "用户改名向导：$ACTION" SUCCESS
    else audit_action "用户改名向导未完成：$ACTION" FAILED; fi
    return "$RC"
)

quench_user_rename_menu() {
    local CH
    quench_rename_supported || return 1
    while true; do
        print_header "用户改名向导 · 保留 UID/GID"
        ui_hint "无 root SSH：2 准备临时账号 → 切换登录 → 1 改名 → 用新名字登录 → 3 清理"
        ui_hint "被改名账号须先有可用 SSH 公钥；可在用户管理 → 5 管理用户公钥中添加并验证登录"
        ui_hint "不修改 root，不强杀进程，不开启 root SSH 或密码登录；备份/记录：/var/lib/quench/user-rename"
        menu_item 1 "修改用户名（独立维护会话）"
        menu_item 2 "准备临时维护账号"
        menu_item 3 "清理临时维护账号"
        menu_item 4 "查看记录"
        menu_item 5 "恢复未完成的改名"
        menu_item 0 "返回"
        read -rp "$(ui_prompt '选择 [0-5]: ')" CH || return 0
        case "$CH" in
            1) quench_rename_change rename ;;
            2) quench_rename_change prepare ;;
            3) quench_rename_change cleanup ;;
            4) quench_rename_engine list ;;
            5) quench_rename_change recover ;;
            0) return 0 ;;
            *) continue ;;
        esac
        ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  Fail2ban 模块
# ══════════════════════════════════════════════════════════

f2b_config_file() {
    printf '%s\n' "${QUENCH_F2B_JAIL_LOCAL:-${F2B_JAIL_LOCAL:-/etc/fail2ban/jail.local}}"
}

f2b_advanced_file() { printf '%s/jail.d/90-quench-sshd.local\n' "$(dirname "$(f2b_config_file)")"; }
f2b_legacy_file() { printf '%s/jail.d/zz-vps-quench.local\n' "$(dirname "$(f2b_config_file)")"; }

f2b_validate_config() {
    if command -v fail2ban-client >/dev/null 2>&1; then
        fail2ban-client -t >/dev/null 2>&1
    else
        fail2ban-server -t >/dev/null 2>&1
    fi
}

f2b_ports_valid() {
    local INPUT="$1" ITEM
    local -a ITEMS=()
    [[ "$INPUT" =~ ^[0-9]+(,[0-9]+)*$ ]] || return 1
    IFS=',' read -r -a ITEMS <<< "$INPUT"
    for ITEM in "${ITEMS[@]}"; do
        [[ "$ITEM" =~ ^[0-9]+$ ]] && [ "$ITEM" -ge 1 ] && [ "$ITEM" -le 65535 ] || return 1
    done
}

f2b_get_section_param() {
    local SECTION="$1" KEY="$2" FILE="${3:-$(f2b_config_file)}"
    awk -v section="$SECTION" -v key="$KEY" '
        /^\[[^]]+\][[:space:]]*$/ {
            current=$0
            gsub(/^[[:space:]]*\[/, "", current)
            gsub(/\][[:space:]]*$/, "", current)
            in_section=(current == section)
            next
        }
        in_section {
            line=$0
            sub(/^[[:space:]]*/, "", line)
            if (line ~ "^" key "[[:space:]]*=") {
                sub("^" key "[[:space:]]*=[[:space:]]*", "", line)
                sub(/[[:space:]]*#.*$/, "", line)
                value=line
            }
        }
        END {if (value != "") print value}
    ' "$FILE" 2>/dev/null
}

f2b_backend_detect() {
    if python3 -c 'import systemd.journal' >/dev/null 2>&1; then
        echo systemd
    else
        echo auto
    fi
}

f2b_ensure_managed_config() {
    f2b_configure_shared "$1" "" preserve
}

# 只对候选副本做合并。保留 jail.local 中其他段落的原文；旧 Quench 文件只在
# 确认来源和结构后迁移。高级 bantime.* 独立存放，避免 1Panel v2.2.5 的
# HasPrefix("bantime") 把它们当作 bantime 编辑。第三方高优先级覆盖不擅自删除。
f2b_merge_shared_candidate() {
    local WORK="$1" PORTS="$2" BACKEND="$3"
    python3 - "$WORK" "$(dirname "$(f2b_config_file)")" "$PORTS" "$BACKEND" <<'PY'
import configparser, pathlib, re, sys
work, root = map(pathlib.Path, sys.argv[1:3])
ports, backend = sys.argv[3:]
basic = {'enabled', 'port', 'bantime', 'findtime', 'maxretry', 'banaction', 'logpath', 'ignoreip'}
marker = '# Managed by Quench: SSH advanced settings; base settings live in jail.local.'
def read(path):
    return path.read_text() if path.exists() else ''
def parse(text):
    cfg = configparser.ConfigParser(interpolation=None, strict=True, inline_comment_prefixes=(';', '#'))
    cfg.read_string(text)
    return cfg
def own(cfg, section):
    return dict(cfg.defaults() if section == 'DEFAULT' else cfg._sections.get(section, {}))
def advanced(key):
    return key.startswith('bantime.') or key.startswith('banaction_')
def section_parts(text):
    # Preserve all non-sshd blocks verbatim, including comments and INCLUDES.
    chunks = re.split(r'(?m)(?=^[ \t]*\[)', text)
    other, ssh = [], []
    for chunk in chunks:
        m = re.match(r'^[ \t]*\[([^]]+)\]', chunk)
        (ssh if m and m[1] == 'sshd' else other).append(chunk)
    return ''.join(other), ''.join(ssh)
try:
    base_text, old_text, adv_text = (read(work / x) for x in ('base', 'legacy', 'advanced'))
    base, old, adv = map(parse, (base_text, old_text, adv_text))
    if old_text:
        if '# Managed by Quench.' not in old_text.splitlines()[:1][0]:
            raise ValueError('旧 drop-in 没有 Quench 标记，拒绝接管')
        if set(old.sections()) - {'sshd'} or set(old.defaults()) - {'allowipv6'}:
            raise ValueError('旧 drop-in 包含额外 jail/全局配置，请人工迁移，原文件未改动')
    if adv_text and (not adv_text.startswith(marker + '\n') or set(adv.sections()) - {'sshd'} or adv.defaults()
                     or any(not advanced(k) for k in own(adv, 'sshd'))):
        raise ValueError('高级配置文件并非纯 Quench 高级参数，拒绝覆盖')
    for path in sorted((root / 'jail.d').glob('*.local')):
        if path.name in ('zz-vps-quench.local', '90-quench-sshd.local'):
            continue
        cfg = parse(path.read_text())
        conflicts = basic & (set(own(cfg, 'sshd')) | set(cfg.defaults()))
        if conflicts or cfg.has_section('INCLUDES'):
            raise ValueError('后加载配置可能覆盖面板参数：%s (%s)，请先人工合并' % (path, ','.join(sorted(conflicts))))
    if base.has_section('INCLUDES') and own(base, 'INCLUDES').get('after', '').strip():
        raise ValueError('jail.local 使用 INCLUDES after，需先核对后加载覆盖，拒绝自动迁移')
    values = own(base, 'sshd')
    values.update(own(adv, 'sshd'))
    values.update(own(old, 'sshd'))  # legacy was loaded after jail.local
    # Keep the distribution's existing action when no .local explicitly sets it.
    # In particular, merely having an inactive UFW installed must not select ufw.
    prior = configparser.ConfigParser(inline_comment_prefixes=(';', '#'))
    prior.read([str(root / 'jail.conf')] + [str(p) for p in sorted((root / 'jail.d').glob('*.conf'))])
    action = prior.get('sshd', 'banaction', fallback=prior.defaults().get('banaction', 'iptables-multiport'))
    for key, value in {'bantime': '3600', 'findtime': '600', 'maxretry': '5', 'backend': backend,
                       'mode': 'aggressive', 'banaction': action,
                       'bantime.increment': 'true', 'bantime.maxtime': '1w'}.items():
        values.setdefault(key, base.defaults().get(key, value))
    values.update(enabled='true', port=ports)
    if values['backend'] == 'systemd':
        values.setdefault('journalmatch', '_SYSTEMD_UNIT=ssh.service + _SYSTEMD_UNIT=sshd.service + _COMM=sshd')
        values['logpath'] = ''  # journal backend: do not display an unused auth.log
    else:
        values.setdefault('logpath', base.defaults().get('logpath', '%(sshd_log)s'))
    for key in ('bantime', 'findtime'):
        value = values[key]
        if re.fullmatch(r'-?\d+', value):
            continue
        m = re.fullmatch(r'(\d+)([smhdw])', value)
        if not m:
            raise ValueError('%s=%s 无法安全转成面板所需秒数，请先改成整数秒' % (key, value))
        values[key] = str(int(m[1]) * dict(s=1, m=60, h=3600, d=86400, w=604800)[m[2]])
    if not re.fullmatch(r'[1-9]\d*', values['maxretry']):
        raise ValueError('maxretry 必须是正整数')
    for key in basic:
        if key in values and ('\n' in values[key] or '%(' in values[key] and key != 'logpath'):
            raise ValueError('%s 使用多行/插值，需先人工转换为面板可编辑值' % key)
    # Keep unknown sshd settings/comments, normalize only the keys being managed.
    other, ssh = section_parts(base_text)
    lines, skipping = [], False
    for line in ssh.splitlines(keepends=True):
        if re.match(r'^\s*\[sshd\]', line):
            continue
        m = re.match(r'^\s*([^#;\s][^=:\s]*)\s*[=:]', line)
        if m:
            skipping = m[1].lower() in values
        elif skipping and line[:1].isspace() and line.strip() and not line.lstrip().startswith(('#', ';')):
            continue
        else:
            skipping = False
        if not skipping:
            lines.append(line)
    base_out = other.rstrip('\n') + '\n\n[sshd]\n' + ''.join(lines)
    if not base_out.endswith('\n'):
        base_out += '\n'
    for key, value in values.items():
        if not advanced(key):
            base_out += '%s = %s\n' % (key, value.replace('\n', '\n    '))
    adv_out = marker + '\n[sshd]\n'
    for key, value in values.items():
        if advanced(key):
            adv_out += '%s = %s\n' % (key, value.replace('\n', '\n    '))
    (work / 'base.new').write_text(base_out.lstrip('\n'))
    (work / 'advanced.new').write_text(adv_out)
except (OSError, ValueError, configparser.Error) as exc:
    print('Fail2ban 配置合并失败：%s' % exc, file=sys.stderr)
    sys.exit(1)
PY
}

# 不只检查配置文件里的一行：通过 Fail2ban 的合并配置确认高优先级文件没有
# 改写参数，再从运行中的 sshd jail/action 回读。此过程不执行封禁测试。
f2b_shared_effective_check() {
    local RUNNING="${1:-no}" TARGET DUMP PLAN KEY VALUE ACTUAL ACTION PORTS RC=0
    TARGET=$(f2b_config_file)
    DUMP=$(quench_mktemp) || return 1
    PLAN=$(quench_mktemp) || { rm -f "$DUMP"; return 1; }
    fail2ban-client -d > "$DUMP" 2>/dev/null || { rm -f "$DUMP" "$PLAN"; return 1; }
    if ! python3 - "$TARGET" "$DUMP" > "$PLAN" <<'PY'
import ast, configparser, sys
try:
    cfg = configparser.ConfigParser(interpolation=None)
    cfg.read(sys.argv[1])
    wanted = cfg['sshd']
    commands = [ast.literal_eval(x) for x in open(sys.argv[2]) if x.startswith('[')]
    settings, actions = {}, {}
    for c in commands:
        if len(c) >= 4 and c[:2] == ['set', 'sshd']:
            settings[c[2]] = c[3]
            if c[2] == 'addaction':
                actions.setdefault(c[3], {})
        if len(c) >= 5 and c[:3] == ['multi-set', 'sshd', 'action']:
            actions.setdefault(c[3], {}).update(dict(c[4]))
        if len(c) >= 6 and c[:3] == ['set', 'sshd', 'action']:
            actions.setdefault(c[3], {})[c[4]] = c[5]
    for key in ('bantime', 'findtime', 'maxretry'):
        if str(settings.get(key)) != wanted[key]:
            raise ValueError('合并后的 %s 与 jail.local 不一致' % key)
        print(key + '|' + wanted[key])
    ports = lambda p: set(str(p).replace(' ', '').split(','))
    if not actions:
        raise ValueError('sshd 没有封禁 action')
    for name, props in actions.items():
        # Standard command actions carry the jail port even for ufw/allports.
        # Custom Python/notification actions without port are not proof of SSH protection.
        if 'port' not in props:
            continue
        if ports(props['port']) != ports(wanted['port']):
            raise ValueError('action %s 的端口与 jail.local 不一致' % name)
        print('action|' + name)
    if not any('port' in props for props in actions.values()):
        raise ValueError('没有可核验端口的 action，需人工检查自定义封禁配置')
except (OSError, ValueError, KeyError, configparser.Error, SyntaxError) as exc:
    print('Fail2ban 生效检查失败：%s' % exc, file=sys.stderr)
    sys.exit(1)
PY
    then
        rm -f "$DUMP" "$PLAN"; return 1
    fi
    if [ "$RUNNING" = yes ]; then
        f2b_runtime_healthy || { rm -f "$DUMP" "$PLAN"; return 1; }
        PORTS=$(f2b_get_section_param sshd port "$TARGET" | tr -d '[:space:]')
        while IFS='|' read -r KEY VALUE; do
            if [ "$KEY" = action ]; then
                ACTION="$VALUE"
                ACTUAL=$(fail2ban-client get sshd action "$ACTION" port 2>/dev/null) \
                    || { RC=1; break; }
                [ "$(printf '%s' "$ACTUAL" | tr -d '[:space:]')" = "$PORTS" ] \
                    || { error "运行中 action $ACTION 的端口不一致"; RC=1; break; }
            else
                ACTUAL=$(fail2ban-client get sshd "$KEY" 2>/dev/null) \
                    || { RC=1; break; }
                [ "$ACTUAL" = "$VALUE" ] \
                    || { error "运行中 sshd jail 的 $KEY 不一致"; RC=1; break; }
            fi
        done < "$PLAN"
    fi
    rm -f "$DUMP" "$PLAN"
    return "$RC"
}

f2b_shared_restore() {
    local WORK="$1" TARGET="$2" ADVANCED="$3" LEGACY="$4" WAS_RUNNING="$5" NAME FILE RC=0
    for NAME in base advanced legacy; do
        case "$NAME" in base) FILE="$TARGET" ;; advanced) FILE="$ADVANCED" ;; legacy) FILE="$LEGACY" ;; esac
        if [ -f "$WORK/$NAME" ]; then
            atomic_restore_file "$WORK/$NAME" "$FILE" || RC=1
        else
            rm -f "$FILE" || RC=1
        fi
    done
    if [ "$RC" = 0 ] && [ -f "$WORK/service-attempted" ]; then
        if [ "$WAS_RUNNING" = running ]; then
            restart_fail2ban >/dev/null 2>&1 && f2b_runtime_healthy || RC=1
        else
            stop_fail2ban >/dev/null 2>&1 || RC=1
        fi
    fi
    [ "$RC" = 0 ] || error "恢复未确认，请保留并人工检查备份：$WORK"
    return "$RC"
}

f2b_configure_shared() {
    local RC
    txn_write_begin "同步 Fail2ban 共享 SSH 配置" || return 1
    f2b_configure_shared_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

f2b_configure_shared_locked() {
    local PORTS="$1" BACKEND="${2:-}" MODE="${3:-preserve}" TARGET ADVANCED LEGACY STATE WORK
    local NAME FILE WAS_RUNNING RESTORE_CMD
    f2b_ports_valid "$PORTS" || { error "无效 SSH 端口列表"; return 1; }
    command -v python3 >/dev/null 2>&1 || { error "Fail2ban 配置迁移/合并需要 python3，请先安装"; return 1; }
    TARGET=$(f2b_config_file); ADVANCED=$(f2b_advanced_file); LEGACY=$(f2b_legacy_file)
    STATE="${QUENCH_F2B_STATE_DIR:-$QUENCH_DATA_DIR/fail2ban}"
    f2b_require_no_pending || return 1
    for FILE in "$TARGET" "$ADVANCED" "$LEGACY"; do
        if [ -L "$FILE" ] || { [ -e "$FILE" ] && [ ! -f "$FILE" ]; }; then
            error "拒绝覆盖非普通配置文件：$FILE"; return 1
        fi
    done
    mkdir -p "$STATE" "$(dirname "$ADVANCED")" || return 1
    chmod 700 "$STATE" || return 1
    WORK=$(mktemp -d "$STATE/quench-config.XXXXXX") || return 1
    for NAME in base advanced legacy; do
        case "$NAME" in base) FILE="$TARGET" ;; advanced) FILE="$ADVANCED" ;; legacy) FILE="$LEGACY" ;; esac
        [ ! -f "$FILE" ] || cp -p "$FILE" "$WORK/$NAME" || return 1
    done
    [ -n "$BACKEND" ] || BACKEND=$(f2b_backend_detect)
    f2b_merge_shared_candidate "$WORK" "$PORTS" "$BACKEND" || return 1
    # 1Panel 不遵守 Quench 的锁；至少在落盘前发现确认/合并期间的外部修改。
    for NAME in base advanced legacy; do
        case "$NAME" in base) FILE="$TARGET" ;; advanced) FILE="$ADVANCED" ;; legacy) FILE="$LEGACY" ;; esac
        if [ -f "$WORK/$NAME" ]; then
            cmp -s "$WORK/$NAME" "$FILE" || { error "配置被外部修改，请重试：$FILE"; return 1; }
        else
            [ ! -e "$FILE" ] || { error "出现新的外部配置，请重试：$FILE"; return 1; }
        fi
    done
    WAS_RUNNING=$(f2b_status)
    printf '%s\n' "$WORK" > "$STATE/pending" || return 1
    printf -v RESTORE_CMD 'if f2b_shared_restore %q %q %q %q %q; then rm -f %q; fi' \
        "$WORK" "$TARGET" "$ADVANCED" "$LEGACY" "$WAS_RUNNING" "$STATE/pending"
    # 不登记为临时文件：失败、断电或被 kill -9 后，恢复材料必须跨会话保留。
    (
        # shellcheck disable=SC2064 # %q 已安全引用路径；立即固化参数，不能在函数局部变量失效后再展开。
        trap "$RESTORE_CMD" EXIT
        trap 'exit 1' INT TERM HUP
        atomic_replace_file "$WORK/base.new" "$TARGET" 0640 || exit 1
        atomic_replace_file "$WORK/advanced.new" "$ADVANCED" 0640 || exit 1
        rm -f "$LEGACY" || exit 1
        f2b_validate_config && f2b_shared_effective_check no || exit 1
        if [ "$WAS_RUNNING" = running ]; then
            : > "$WORK/service-attempted" || exit 1
            restart_fail2ban >/dev/null 2>&1 || exit 1
            f2b_shared_effective_check yes || exit 1
        elif [ "$MODE" = start ]; then
            : > "$WORK/service-attempted" || exit 1
            start_fail2ban >/dev/null 2>&1 || exit 1
            f2b_shared_effective_check yes || exit 1
        fi
        rm -f "$STATE/pending" || exit 1
        trap - EXIT INT TERM HUP
    ) || { error "Fail2ban 同步未完成；原配置备份：$WORK"; return 1; }
    info "Fail2ban 共享配置已验证：端口 ${PORTS}；备份：$WORK"
    [[ "$PORTS" != *,* ]] || warn "双端口保护已保留；1Panel 单整数端口框无法完整显示，请完成 SSH 迁移后刷新"
    return 0
}

f2b_panel_migrate() {
    local PORTS
    PORTS=$(ssh_effective_ports_csv)
    confirm_change_preview "同步 Fail2ban / 1Panel 配置" \
        "基础参数合并到 jail.local [sshd]，保留其他 jail/白名单" \
        "SSH 端口：${PORTS}；旧 Quench drop-in 将备份迁移" \
        "正在运行的 Fail2ban 会重启；请勿同时在 1Panel 编辑配置" || return 0
    f2b_configure_shared "$PORTS" "" preserve
}

f2b_require_no_pending() {
    local STATE="${QUENCH_F2B_STATE_DIR:-$QUENCH_DATA_DIR/fail2ban}"
    [ ! -e "$STATE/pending" ] || {
        error "存在未完成的 Fail2ban 配置事务，请先检查：$STATE/pending"
        return 1
    }
}

f2b_managed_ports_match() {
    local EXPECTED="$1" ACTUAL
    ACTUAL=$(f2b_get_section_param sshd port "$(f2b_config_file)" | tr -d '[:space:]')
    [ "$ACTUAL" = "$(printf '%s' "$EXPECTED" | tr -d '[:space:]')" ]
}

f2b_runtime_healthy() {
    f2b_ping && fail2ban-client status sshd >/dev/null 2>&1
}

# 把 Fail2ban 时间格式转为秒（支持 3600、1h、1d、-1 等）。
f2b_to_seconds() {
    local VAL="$1" NUM UNIT
    if echo "$VAL" | grep -qE '^-?[0-9]+$'; then
        echo "$VAL"
        return
    fi
    NUM=$(echo "$VAL" | grep -oE '[0-9]+' | head -1)
    UNIT=$(echo "$VAL" | grep -oE '[smhdw]' | tail -1)
    case "$UNIT" in
        s) echo "$NUM" ;;
        m) echo $((NUM * 60)) ;;
        h) echo $((NUM * 3600)) ;;
        d) echo $((NUM * 86400)) ;;
        w) echo $((NUM * 604800)) ;;
        *) echo "${NUM:-0}" ;;
    esac
}

f2b_seconds_to_human() {
    local SEC="$1"
    [ "$SEC" = -1 ] && { echo "永久"; return; }
    [ "$SEC" -ge 86400 ] && { echo "$((SEC / 86400))天"; return; }
    [ "$SEC" -ge 3600 ] && { echo "$((SEC / 3600))小时"; return; }
    [ "$SEC" -ge 60 ] && { echo "$((SEC / 60))分钟"; return; }
    echo "${SEC}秒"
}

f2b_ping() {
    local SOCK
    for SOCK in /run/fail2ban/fail2ban.sock /var/run/fail2ban/fail2ban.sock /tmp/fail2ban.sock; do
        [ -S "$SOCK" ] && fail2ban-client -s "$SOCK" ping >/dev/null 2>&1 && return 0
    done
    fail2ban-client ping >/dev/null 2>&1
}

f2b_status() {
    if ! command -v fail2ban-client >/dev/null 2>&1; then
        echo not_installed
    elif f2b_ping || svc_is_active fail2ban 2>/dev/null; then
        echo running
    else
        echo stopped
    fi
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
f2b_install() {
    local RC
    txn_write_begin "安装 Fail2ban" || return 1
    f2b_install_locked
    RC=$?
    txn_write_end
    return "$RC"
}

f2b_install_locked() {
    f2b_require_no_pending || return 1
    print_header "安装 Fail2ban"
    info "正在安装 fail2ban..."
    if ! pkg_install fail2ban; then
        error "安装失败，请检查网络或手动安装 fail2ban"
        return 1
    fi

    local BACKEND=auto
    if python3 -c "import systemd.journal" >/dev/null 2>&1; then
        BACKEND=systemd
        info "检测到 python3-systemd，使用 systemd backend ✓"
    elif pkg_install python3-systemd >/dev/null 2>&1 \
        && python3 -c "import systemd.journal" >/dev/null 2>&1; then
        BACKEND=systemd
        info "python3-systemd 安装成功，使用 systemd backend ✓"
    else
        warn "python3-systemd 不可用，使用 auto backend"
        if [ ! -f /var/log/auth.log ] && [ ! -f /var/log/secure ]; then
            info "安装 rsyslog 以生成 SSH 认证日志..."
            pkg_install rsyslog >/dev/null 2>&1 || true
            svc_enable rsyslog >/dev/null 2>&1 || true
            svc_start rsyslog >/dev/null 2>&1 || true
        fi
    fi

    local PORTS
    PORTS=$(ssh_effective_ports_csv)
    f2b_ports_valid "$PORTS" || { error "无法确定有效的 SSH 端口"; return 1; }
    f2b_configure_shared "$PORTS" "$BACKEND" start || return 1
    svc_enable fail2ban >/dev/null 2>&1 || true
    info "Fail2ban 安装并启动成功 ✓"
}

f2b_write_section_param() {
    local SECTION="$1" KEY="$2" VAL="$3" JAIL_FILE TMP
    JAIL_FILE=$(f2b_config_file)
    mkdir -p "$(dirname "$JAIL_FILE")" || return 1
    TMP=$(mktemp "${JAIL_FILE}.tmp.XXXXXX") || return 1
    [ -f "$JAIL_FILE" ] || : > "$JAIL_FILE"
    awk -v section="$SECTION" -v key="$KEY" -v value="$VAL" '
        function section_line(name) { return "[" name "]" }
        /^\[[^]]+\][[:space:]]*$/ {
            if (in_target && !written) print key " = " value
            current=$0
            gsub(/[[:space:]]+$/, "", current)
            in_target=(current == section_line(section))
            if (in_target) found_section=1
            written=0
            print
            next
        }
        in_target && $0 ~ "^[[:space:]]*" key "[[:space:]]*=" {
            if (!written) print key " = " value
            written=1
            next
        }
        {print}
        END {
            if (in_target && !written) print key " = " value
            if (!found_section) {
                if (NR > 0) print ""
                print section_line(section)
                print key " = " value
            }
        }
    ' "$JAIL_FILE" > "$TMP" || { rm -f "$TMP"; return 1; }
    mv "$TMP" "$JAIL_FILE" || { rm -f "$TMP"; return 1; }
}

f2b_set_section_param() {
    local SECTION="$1" KEY="$2" VAL="$3" JAIL_FILE BACKUP EXISTED=no
    JAIL_FILE=$(f2b_config_file)
    mkdir -p "$(dirname "$JAIL_FILE")" || return 1
    # 恢复失败时不能被全局临时文件清理删掉；成功时由本函数显式删除。
    BACKUP=$(mktemp "$(dirname "$JAIL_FILE")/.quench-fail2ban-backup.XXXXXX") || return 1
    if [ -f "$JAIL_FILE" ]; then
        cp -p "$JAIL_FILE" "$BACKUP" || { rm -f "$BACKUP"; return 1; }
        EXISTED=yes
    fi
    if ! f2b_write_section_param "$SECTION" "$KEY" "$VAL" || ! f2b_validate_config; then
        restore_backup_or_remove "$BACKUP" "$JAIL_FILE" "$EXISTED" || return 1
        error "Fail2ban 配置验证失败，已恢复原配置"
        return 1
    fi
    rm -f "$BACKUP"
}

# 参数只作用于 Quench 管理的 sshd jail，不改变用户的其他 jail。
f2b_set_param() {
    local KEY="$1" VAL="$2"
    f2b_set_section_param sshd "$KEY" "$VAL" || return 1
    info "[sshd] ${KEY} 已设置为 ${VAL} ✓"
}

f2b_set_param_jail() {
    local KEY="$1" VAL="$2" JAIL_FILE BACKUP EXISTED=no
    JAIL_FILE=$(f2b_config_file)
    mkdir -p "$(dirname "$JAIL_FILE")" || return 1
    BACKUP=$(mktemp "$(dirname "$JAIL_FILE")/.quench-fail2ban-backup.XXXXXX") || return 1
    if [ -f "$JAIL_FILE" ]; then
        cp -p "$JAIL_FILE" "$BACKUP" || { rm -f "$BACKUP"; return 1; }
        EXISTED=yes
    fi
    if ! f2b_write_section_param sshd enabled true \
        || ! f2b_write_section_param sshd "$KEY" "$VAL" \
        || ! f2b_validate_config; then
        restore_backup_or_remove "$BACKUP" "$JAIL_FILE" "$EXISTED" || return 1
        error "Fail2ban 配置验证失败，已恢复原配置"
        return 1
    fi
    rm -f "$BACKUP"
    info "[sshd] ${KEY} 已设置为 ${VAL} ✓"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
f2b_config_params() {
    local RC
    txn_write_begin "Fail2ban 参数" || return 1
    f2b_config_params_locked
    RC=$?
    txn_write_end
    return "$RC"
}

f2b_config_params_locked() {
    f2b_require_no_pending || return 1
    print_header "Fail2ban SSH 防护参数"
    if [ -f "$(f2b_legacy_file)" ]; then
        f2b_ensure_managed_config "$(ssh_effective_ports_csv)" || return 1
    fi
    local JAIL_FILE CUR_BAN CUR_FIND CUR_MAX CUR_PORT BAN_SEC FIND_SEC CH VAL PRESET
    local APPLY_BAN="" APPLY_FIND="" APPLY_MAX="" APPLY_PORT="" BACKUP WAS_RUNNING
    JAIL_FILE=$(f2b_config_file)
    CUR_BAN=$(f2b_get_section_param sshd bantime "$JAIL_FILE"); CUR_BAN="${CUR_BAN:-1h}"
    CUR_FIND=$(f2b_get_section_param sshd findtime "$JAIL_FILE"); CUR_FIND="${CUR_FIND:-10m}"
    CUR_MAX=$(f2b_get_section_param sshd maxretry "$JAIL_FILE"); CUR_MAX="${CUR_MAX:-5}"
    CUR_PORT=$(f2b_get_section_param sshd port "$JAIL_FILE"); CUR_PORT="${CUR_PORT:-$(ssh_effective_ports_csv)}"
    BAN_SEC=$(f2b_to_seconds "$CUR_BAN")
    FIND_SEC=$(f2b_to_seconds "$CUR_FIND")
    echo -e "  封禁时长  : ${BOLD}${CUR_BAN}${NC}  （$(f2b_seconds_to_human "$BAN_SEC")）"
    echo -e "  时间窗口  : ${BOLD}${CUR_FIND}${NC}  （$(f2b_seconds_to_human "$FIND_SEC")）"
    echo -e "  最大重试  : ${BOLD}${CUR_MAX}${NC} 次"
    echo -e "  SSH 端口  : ${BOLD}${CUR_PORT}${NC}"
    echo ""
    menu_div
    menu_pair "1" "封禁时长" "2" "时间窗口"
    menu_pair "3" "最大重试次数" "4" "SSH 端口"
    menu_item "5" "快速预设"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    menu_div
    read -rp "$(ui_prompt '选择参数 [0-5]: ')" CH
    case "$CH" in
        1)
            read -rp "  新 bantime（秒，-1=永久）: " VAL
            echo "$VAL" | grep -qE '^-?[0-9]+$' || { error "无效数值"; return; }
            APPLY_BAN="$VAL"
            ;;
        2)
            read -rp "  新 findtime（秒）: " VAL
            echo "$VAL" | grep -qE '^[0-9]+$' || { error "无效数值"; return; }
            APPLY_FIND="$VAL"
            ;;
        3)
            read -rp "  新 maxretry（次）: " VAL
            echo "$VAL" | grep -qE '^[1-9][0-9]*$' || { error "无效数值"; return; }
            APPLY_MAX="$VAL"
            ;;
        4)
            VAL=$(ssh_effective_ports_csv)
            echo -e "  当前 sshd 端口：${BOLD}${VAL}${NC}"
            read -rp "  输入逗号分隔的数字端口（回车使用当前值）: " CUR_PORT
            CUR_PORT="${CUR_PORT:-$VAL}"
            f2b_ports_valid "$CUR_PORT" || { error "端口必须为 1-65535 的数字，多个用逗号分隔"; return; }
            APPLY_PORT="$CUR_PORT"
            ;;
        5)
            menu_item "1" "严格 · 1天 / 10分钟 / 3次"
            menu_item "2" "标准 · 1小时 / 10分钟 / 5次"
            menu_item "3" "宽松 · 30分钟 / 5分钟 / 10次"
            menu_item "4" "永久 · 永久 / 10分钟 / 3次" "$YELLOW"
            read -rp "$(ui_prompt '选择预设 [1-4]: ')" PRESET
            case "$PRESET" in
                1) VAL="86400 600 3" ;;
                2) VAL="3600 600 5" ;;
                3) VAL="1800 300 10" ;;
                4) VAL="-1 600 3" ;;
                *) warn "无效选项"; return ;;
            esac
            read -r APPLY_BAN APPLY_FIND APPLY_MAX <<< "$VAL"
            ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return ;;
    esac

    [ -f "$JAIL_FILE" ] || { error "Quench Fail2ban 配置不存在，请先安装/修复"; return 1; }
    BACKUP=$(mktemp "$(dirname "$JAIL_FILE")/.quench-fail2ban-backup.XXXXXX") || return 1
    cp -p "$JAIL_FILE" "$BACKUP" || { rm -f "$BACKUP"; return 1; }
    WAS_RUNNING=$(f2b_status)
    if { [ -z "$APPLY_BAN" ] || f2b_set_param bantime "$APPLY_BAN"; } \
        && { [ -z "$APPLY_FIND" ] || f2b_set_param findtime "$APPLY_FIND"; } \
        && { [ -z "$APPLY_MAX" ] || f2b_set_param maxretry "$APPLY_MAX"; } \
        && { [ -z "$APPLY_PORT" ] || f2b_set_param_jail port "$APPLY_PORT"; } \
        && f2b_shared_effective_check no; then
        :
    else
        if atomic_replace_file "$BACKUP" "$JAIL_FILE"; then
            rm -f "$BACKUP"
            error "参数写入失败，已恢复修改前配置"
        else
            error "参数写入失败，且恢复修改前配置也失败，备份已保留：$BACKUP"
            error "请立即手动执行：cp $BACKUP $JAIL_FILE"
        fi
        return 1
    fi

    if [ "$WAS_RUNNING" != running ]; then
        rm -f "$BACKUP"
        info "配置已保存；Fail2ban 当前未运行，因此未自动启动"
    elif restart_fail2ban && f2b_shared_effective_check yes; then
        rm -f "$BACKUP"
        info "Fail2ban 已重启 ✓"
    else
        if atomic_restore_file "$BACKUP" "$JAIL_FILE"; then
            if ! restart_fail2ban >/dev/null 2>&1 || ! f2b_runtime_healthy; then
                error "原配置已恢复，但服务恢复未确认；备份：$BACKUP"
                return 1
            fi
            rm -f "$BACKUP"
            error "Fail2ban 无法使用新参数运行，已恢复修改前配置"
        else
            error "恢复失败，请保留并人工检查备份：$BACKUP"
        fi
        return 1
    fi
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
f2b_edit_config() {
    local RC
    txn_write_begin "编辑 Fail2ban 配置" || return 1
    f2b_edit_config_locked
    RC=$?
    txn_write_end
    return "$RC"
}

f2b_edit_config_locked() {
    f2b_require_no_pending || return 1
    print_header "编辑共享 Fail2ban 配置"
    if [ -f "$(f2b_legacy_file)" ]; then
        f2b_ensure_managed_config "$(ssh_effective_ports_csv)" || return 1
    fi
    local JAIL_FILE BACKUP RESTART
    JAIL_FILE=$(f2b_config_file)
    mkdir -p "$(dirname "$JAIL_FILE")"
    [ -f "$JAIL_FILE" ] || { warn "请先执行 Fail2ban 安装/修复"; return 1; }
    BACKUP=$(mktemp "$(dirname "$JAIL_FILE")/.quench-fail2ban-backup.XXXXXX") || return 1
    cp -p "$JAIL_FILE" "$BACKUP" || { rm -f "$BACKUP"; return 1; }
    warn "即将编辑 ${JAIL_FILE}；保存后会先验证，失败自动恢复"
    ui_continue
    open_editor "$JAIL_FILE"
    if ! f2b_validate_config || ! f2b_shared_effective_check no; then
        if atomic_restore_file "$BACKUP" "$JAIL_FILE"; then
            rm -f "$BACKUP"
            error "配置验证失败，已恢复编辑前版本"
        else
            error "恢复失败，请保留并人工检查备份：$BACKUP"
        fi
        return 1
    fi
    ui_read_yes_no RESTART "  验证通过，是否重启 Fail2ban？(Y/n): " y || return 1
    RESTART="${RESTART:-y}"
    if echo "$RESTART" | grep -qiE '^y(es)?$'; then
        if ! restart_fail2ban || ! f2b_shared_effective_check yes; then
            if atomic_restore_file "$BACKUP" "$JAIL_FILE"; then
                if ! restart_fail2ban >/dev/null 2>&1 || ! f2b_runtime_healthy; then
                    error "原配置已恢复，但服务恢复未确认；备份：$BACKUP"
                    return 1
                fi
                rm -f "$BACKUP"
                error "新配置无法启动服务，已恢复原配置"
            else
                error "恢复失败，请保留并人工检查备份：$BACKUP"
            fi
            return 1
        fi
        info "Fail2ban 已重启 ✓"
    fi
    rm -f "$BACKUP"
}

f2b_uninstall() {
    print_header "卸载 Fail2ban"
    local CONFIRM
    warn "卸载会停止动态封禁；默认保留所有配置，方便恢复"
    ui_read_yes_no CONFIRM "  确认卸载？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
    stop_fail2ban >/dev/null 2>&1 || true
    svc_disable fail2ban >/dev/null 2>&1 || true
    pkg_remove fail2ban || { error "卸载失败"; return 1; }
    info "Fail2ban 已卸载，配置已保留 ✓"
    # jail.local 与面板/用户共享，卸载绝不能按旧的独占 drop-in 语义删除整份文件。
}

f2b_jail_name() {
    local JAIL
    JAIL=$(fail2ban-client status 2>/dev/null | sed -n 's/.*Jail list:[[:space:]]*//p' \
        | tr ',' '\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | grep -m1 -E '^sshd?$' || true)
    printf '%s\n' "${JAIL:-sshd}"
}

f2b_banned_ips() {
    local JAIL="$1"
    fail2ban-client status "$JAIL" 2>/dev/null \
        | sed -n 's/.*Banned IP list:[[:space:]]*//p'
}

f2b_banned_list() {
    local JAIL="${1:-sshd}" RAW IP i=1
    print_header "封禁 IP 列表 — $JAIL"
    RAW=$(f2b_banned_ips "$JAIL")
    [ -n "$RAW" ] || { echo -e "  ${GREEN}当前没有封禁的 IP${NC}"; return; }
    for IP in $RAW; do
        echo -e "  ${RED}[$i]${NC} $IP"
        i=$((i + 1))
    done
    echo -e "\n  ${DIM}共 $((i - 1)) 个封禁 IP${NC}"
}

f2b_unban() {
    local JAIL="${1:-sshd}" RAW UNBAN_IP
    while true; do
        print_header "手动解封 IP — $JAIL"
        RAW=$(f2b_banned_ips "$JAIL")
        [ -n "$RAW" ] || { echo -e "  ${GREEN}当前没有封禁的 IP${NC}"; return; }
        for UNBAN_IP in $RAW; do
            printf '  %s\n' "$UNBAN_IP"
        done
        read -rp "  输入要解封的 IP（回车返回）: " UNBAN_IP
        [ -n "$UNBAN_IP" ] || return
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        fail2ban-client set "$JAIL" unbanip "$UNBAN_IP" >/dev/null 2>&1 \
            && info "IP $UNBAN_IP 已解封 ✓" || error "解封失败"
        sleep 1
    done
}

f2b_logs() {
    print_header "Fail2ban 实时日志"
    echo -e "  ${DIM}显示最近 30 条，按 Ctrl+C 退出实时模式${NC}"
    if [ -f /var/log/fail2ban.log ]; then
        tail -n 30 /var/log/fail2ban.log
        read -r -p "  按 Enter 开始实时跟踪..." _
        tail -f /var/log/fail2ban.log
    elif command -v journalctl >/dev/null 2>&1; then
        journalctl -u fail2ban -n 30 --no-pager 2>/dev/null
        read -r -p "  按 Enter 开始实时跟踪..." _
        journalctl -u fail2ban -f
    else
        warn "未找到 Fail2ban 日志"
    fi
}

fail2ban_menu() {
    while true; do
        local F2B_ST F2B_COLOR BANNED_COUNT TOTAL_FAIL JAIL_NAME JAIL_FILE
        local CUR_BAN CUR_FIND CUR_MAX CUR_PORT BAN_SEC FIND_SEC CHOICE
        F2B_ST=$(f2b_status)
        if [ "$F2B_ST" = not_installed ]; then
            print_header "Fail2ban 管理"
            warn "Fail2ban 未安装"
            menu_item "1" "立即安装 Fail2ban"
            menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
            read -rp "$(ui_prompt '选择操作 [0-1]: ')" CHOICE
            case "$CHOICE" in
                1) f2b_install; ui_continue ;;
                0) return ;;
                00) safe_clear; exit 0 ;;
                *) warn "无效选项" ;;
            esac
            continue
        fi

        [ "$F2B_ST" = running ] && F2B_COLOR="$GREEN" || F2B_COLOR="$RED"
        JAIL_NAME=$(f2b_jail_name)
        if [ "$F2B_ST" = running ]; then
            BANNED_COUNT=$(fail2ban-client status "$JAIL_NAME" 2>/dev/null \
                | sed -n 's/.*Currently banned:[[:space:]]*\([0-9][0-9]*\).*/\1/p')
            TOTAL_FAIL=$(fail2ban-client status "$JAIL_NAME" 2>/dev/null \
                | sed -n 's/.*Total failed:[[:space:]]*\([0-9][0-9]*\).*/\1/p')
            BANNED_COUNT="${BANNED_COUNT:-0}"; TOTAL_FAIL="${TOTAL_FAIL:-0}"
        else
            BANNED_COUNT="-"; TOTAL_FAIL="-"
        fi
        JAIL_FILE=$(f2b_config_file)
        [ ! -f "$(f2b_legacy_file)" ] || JAIL_FILE=$(f2b_legacy_file)
        CUR_BAN=$(f2b_get_section_param sshd bantime "$JAIL_FILE"); CUR_BAN="${CUR_BAN:-1h}"
        CUR_FIND=$(f2b_get_section_param sshd findtime "$JAIL_FILE"); CUR_FIND="${CUR_FIND:-10m}"
        CUR_MAX=$(f2b_get_section_param sshd maxretry "$JAIL_FILE"); CUR_MAX="${CUR_MAX:-5}"
        CUR_PORT=$(f2b_get_section_param sshd port "$JAIL_FILE"); CUR_PORT="${CUR_PORT:-未托管}"
        BAN_SEC=$(f2b_to_seconds "$CUR_BAN"); FIND_SEC=$(f2b_to_seconds "$CUR_FIND")

        safe_clear
        echo ""
        box_top
        app_header_line
        echo -e "  ${BOLD}${CYAN}Fail2ban 管理${NC}"
        box_sep
        box_line "  服务: ${F2B_ST}  jail: ${JAIL_NAME}" "  服务: ${F2B_COLOR}${BOLD}${F2B_ST}${NC}  jail: ${BOLD}${JAIL_NAME}${NC}"
        box_line "  封禁IP: ${BANNED_COUNT}  总失败: ${TOTAL_FAIL}  端口: ${CUR_PORT}" "  封禁IP: ${RED}${BOLD}${BANNED_COUNT}${NC}  总失败: ${YELLOW}${BOLD}${TOTAL_FAIL}${NC}  端口: ${BOLD}${CUR_PORT}${NC}"
        box_line "  封禁: $(f2b_seconds_to_human "$BAN_SEC")  窗口: $(f2b_seconds_to_human "$FIND_SEC")  重试: ${CUR_MAX}次" "  封禁: ${BOLD}$(f2b_seconds_to_human "$BAN_SEC")${NC}  窗口: ${BOLD}$(f2b_seconds_to_human "$FIND_SEC")${NC}  重试: ${BOLD}${CUR_MAX}${NC}次"
        box_sep
        menu_pair "1" "查看封禁 IP" "2" "手动解封"
        menu_pair "3" "实时日志" "4" "SSH 防护参数"
        menu_pair "5" "编辑共享配置" "6" "卸载 Fail2ban" "$GREEN" "$YELLOW"
        menu_item "u" "安装 / 修复 / 更新 Fail2ban" "$CYAN"
        menu_item "p" "同步 / 迁移 1Panel 共享配置" "$CYAN"
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        [ "$F2B_ST" = running ] && menu_item "7" "停止服务" "$YELLOW" || menu_item "7" "启动服务"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        box_bot
        read -rp "$(ui_prompt '选择操作 [0-7 / u / p]: ')" CHOICE
        case "$CHOICE" in
            1) f2b_banned_list "$JAIL_NAME" ;;
            2) f2b_unban "$JAIL_NAME" ;;
            3) f2b_logs ;;
            4) f2b_config_params ;;
            5) f2b_edit_config ;;
            6) f2b_uninstall ;;
            u|U) f2b_install ;;
            p|P) f2b_panel_migrate ;;
            7)
                if [ "$F2B_ST" = running ]; then
                    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
                    stop_fail2ban && info "Fail2ban 已停止" || error "停止失败"
                else
                    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
                    f2b_validate_config && start_fail2ban && f2b_ping \
                        && info "Fail2ban 已启动 ✓" || error "启动失败，请检查配置和日志"
                fi
                ;;
            0) return ;;
            00) safe_clear; exit 0 ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac
        [ "$CHOICE" != 0 ] && ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  网络性能调优模块
# ══════════════════════════════════════════════════════════

SERVICE_TC="/etc/systemd/system/quench-tc-fq.service"
SERVICE_TC_INIT="/etc/init.d/quench-tc-fq"
TC_HELPER="/usr/local/libexec/quench-tc-fq"
TC_STATE_FILE="/var/lib/quench/tc-fq.state"
TC_BACKUP_DIR="/var/lib/quench/tc-backups"
SERVICE_CWND="/etc/systemd/system/quench-initcwnd.service"
SERVICE_CWND_INIT="/etc/init.d/quench-initcwnd"
CWND_HELPER="/usr/local/libexec/quench-initcwnd"
CWND_STATE_FILE="/var/lib/quench/initcwnd.state"
SYSCTL_FILE="/etc/sysctl.d/99-quench-bbr.conf"
BBR_BASELINE_FILE="/var/lib/quench/bbr-sysctl-baseline.conf"
BBR_CALIBRATION_RESULT_FILE="/var/lib/quench/tc-calibration.state"
BBR_CALIBRATION_LOCK_FILE="/run/lock/quench-tc-calibration.lock"

bbr_default_ipv6_iface() {
    local DEV
    DEV=$(ip -6 route get 2606:4700:4700::1111 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
    [ -n "$DEV" ] || DEV=$(ip -6 route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
    echo "$DEV" | grep -qE '^[[:alnum:]_.-]{1,15}$' || DEV=""
    printf '%s\n' "$DEV"
}

bbr_scene_keys() {
    local IPV6_IFACE
    IPV6_IFACE=$(bbr_default_ipv6_iface)
    printf '%s\n' \
        net.ipv4.ip_forward \
        net.ipv6.conf.all.forwarding \
        net.core.somaxconn \
        net.core.netdev_max_backlog \
        net.ipv4.tcp_max_syn_backlog \
        net.netfilter.nf_conntrack_max \
        net.netfilter.nf_conntrack_tcp_timeout_established \
        net.netfilter.nf_conntrack_tcp_timeout_time_wait \
        net.ipv4.ip_local_port_range \
        net.ipv4.tcp_max_tw_buckets \
        net.ipv6.conf.default.accept_ra \
        fs.file-max
    [ -n "$IPV6_IFACE" ] && printf 'net.ipv6.conf.%s.accept_ra\n' "$IPV6_IFACE"
    return 0
}

bbr_managed_keys() {
    printf '%s\n' \
        net.core.default_qdisc \
        net.ipv4.tcp_congestion_control \
        net.core.rmem_max \
        net.core.wmem_max \
        net.core.rmem_default \
        net.core.wmem_default \
        net.core.netdev_budget \
        net.core.optmem_max \
        net.ipv4.tcp_rmem \
        net.ipv4.tcp_wmem \
        net.ipv4.tcp_mem \
        net.ipv4.tcp_adv_win_scale \
        net.ipv4.tcp_no_metrics_save \
        net.ipv4.tcp_sack \
        net.ipv4.tcp_dsack \
        net.ipv4.tcp_timestamps \
        net.ipv4.tcp_syncookies \
        net.ipv4.tcp_tw_reuse \
        net.ipv4.tcp_fin_timeout \
        net.ipv4.tcp_keepalive_time \
        vm.min_free_kbytes \
        net.ipv4.tcp_notsent_lowat \
        net.ipv4.tcp_fastopen \
        net.ipv4.tcp_mtu_probing \
        net.ipv4.tcp_window_scaling \
        net.ipv4.tcp_moderate_rcvbuf \
        net.ipv4.tcp_slow_start_after_idle \
        net.ipv4.udp_rmem_min
    bbr_scene_keys
}

bbr_kernel_at_least() {
    local WANT_MAJOR="$1" WANT_MINOR="$2" KVER KMAJOR KMINOR
    KVER=$(uname -r 2>/dev/null | grep -oE '^[0-9]+\.[0-9]+' || true)
    KMAJOR=${KVER%%.*}
    KMINOR=${KVER#*.}
    case "$KMAJOR" in ''|*[!0-9]*) return 1 ;; esac
    case "$KMINOR" in ''|*[!0-9]*) return 1 ;; esac
    [ "$KMAJOR" -gt "$WANT_MAJOR" ] \
        || { [ "$KMAJOR" -eq "$WANT_MAJOR" ] && [ "$KMINOR" -ge "$WANT_MINOR" ]; }
}

bbr_initial_or_current_value() {
    local KEY="$1" VALUE
    VALUE=$(bbr_baseline_value "$KEY" 2>/dev/null || true)
    [ -n "$VALUE" ] || VALUE=$(sysctl -n "$KEY" 2>/dev/null || true)
    printf '%s\n' "$VALUE"
}

bbr_capacity_floor() {
    local KEY="$1" TARGET="$2" INITIAL
    INITIAL=$(bbr_initial_or_current_value "$KEY")
    case "$INITIAL" in ''|*[!0-9]*) INITIAL=0 ;; esac
    if [ "$INITIAL" -gt "$TARGET" ]; then
        printf '%s\n' "$INITIAL"
    else
        printf '%s\n' "$TARGET"
    fi
}

bbr_port_range_union() {
    local TARGET_LOW="$1" TARGET_HIGH="$2" INITIAL LOW HIGH
    INITIAL=$(bbr_initial_or_current_value net.ipv4.ip_local_port_range)
    LOW=$(printf '%s\n' "$INITIAL" | awk '{print $1}')
    HIGH=$(printf '%s\n' "$INITIAL" | awk '{print $2}')
    case "$LOW" in ''|*[!0-9]*) LOW="$TARGET_LOW" ;; esac
    case "$HIGH" in ''|*[!0-9]*) HIGH="$TARGET_HIGH" ;; esac
    [ "$LOW" -le "$TARGET_LOW" ] || LOW="$TARGET_LOW"
    [ "$HIGH" -ge "$TARGET_HIGH" ] || HIGH="$TARGET_HIGH"
    printf '%s %s\n' "$LOW" "$HIGH"
}

bbr_tcp_fastopen_value() {
    local INITIAL CURRENT
    INITIAL=$(bbr_baseline_value net.ipv4.tcp_fastopen 2>/dev/null || true)
    CURRENT=$(sysctl -n net.ipv4.tcp_fastopen 2>/dev/null || true)
    case "$INITIAL" in ''|*[!0-9]*) INITIAL=0 ;; esac
    case "$CURRENT" in ''|*[!0-9]*) CURRENT=0 ;; esac
    printf '%s\n' $(( INITIAL | CURRENT | 3 ))
}

bbr_runtime_snapshot() {
    local DEST="$1" EXTRA_CONFIG="${2:-}" DIR TMP KEY VALUE CAPTURED=0
    DIR=$(dirname "$DEST")
    mkdir -p "$DIR" 2>/dev/null || return 1
    TMP=$(mktemp "${DEST}.tmp.XXXXXX") || return 1
    {
        echo "# Quench BBR sysctl runtime snapshot"
        echo "# captured: $(date '+%Y-%m-%d %H:%M:%S')"
        while IFS= read -r KEY; do
            [ -n "$KEY" ] || continue
            if VALUE=$(sysctl -n "$KEY" 2>/dev/null); then
                printf '%s = %s\n' "$KEY" "$VALUE"
                CAPTURED=$(( CAPTURED + 1 ))
            fi
        done < <({ bbr_managed_keys; bbr_config_keys "$EXTRA_CONFIG"; } | awk '!seen[$0]++')
    } > "$TMP"
    if [ "$CAPTURED" -eq 0 ]; then
        rm -f "$TMP"
        return 1
    fi
    chmod 600 "$TMP" 2>/dev/null || true
    mv "$TMP" "$DEST" || { rm -f "$TMP"; return 1; }
}

bbr_ensure_baseline() {
    if [ ! -s "$BBR_BASELINE_FILE" ]; then
        bbr_runtime_snapshot "$BBR_BASELINE_FILE" || {
            error "无法保存 BBR 应用前运行参数基线"
            return 1
        }
        return 0
    fi

    local TMP KEY VALUE ADDED=0
    TMP=$(mktemp "${BBR_BASELINE_FILE}.tmp.XXXXXX") || return 1
    cp "$BBR_BASELINE_FILE" "$TMP" || { rm -f "$TMP"; return 1; }
    while IFS= read -r KEY; do
        [ -n "$KEY" ] || continue
        if ! bbr_baseline_value "$KEY" >/dev/null 2>&1 && VALUE=$(sysctl -n "$KEY" 2>/dev/null); then
            printf '%s = %s\n' "$KEY" "$VALUE" >> "$TMP"
            ADDED=$(( ADDED + 1 ))
        fi
    done < <(bbr_managed_keys)
    if [ "$ADDED" -eq 0 ]; then
        rm -f "$TMP"
        return 0
    fi
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 600 "$TMP" && mv "$TMP" "$BBR_BASELINE_FILE" || {
        rm -f "$TMP"
        error "无法保存 BBR 应用前运行参数基线"
        return 1
    }
}

bbr_baseline_value() {
    local KEY="$1"
    [ -f "$BBR_BASELINE_FILE" ] || return 1
    awk -F= -v key="$KEY" '
        {
            lhs=$1
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", lhs)
        }
        lhs == key {
            sub(/^[^=]*=[[:space:]]*/, "")
            print
            found=1
            exit
        }
        END { if (!found) exit 1 }
    ' "$BBR_BASELINE_FILE"
}

bbr_restore_baseline_key() {
    local KEY="$1" VALUE
    VALUE=$(bbr_baseline_value "$KEY" 2>/dev/null || true)
    [ -n "$VALUE" ] || { warn "基线中没有 ${KEY}，保持当前运行值"; return 1; }
    sysctl -w "${KEY}=${VALUE}" >/dev/null 2>&1 || {
        warn "无法恢复基线参数：${KEY}"
        return 1
    }
}

bbr_restore_runtime_snapshot() {
    local SNAPSHOT="$1" RESPECT_NFT="${2:-no}" KEY VALUE FAILED=0 NFT_SKIPPED=0
    [ -f "$SNAPSHOT" ] || return 1
    while IFS='=' read -r KEY VALUE; do
        KEY=$(printf '%s' "$KEY" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        VALUE=$(printf '%s' "$VALUE" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        case "$KEY" in ""|\#*) continue ;; esac
        if [ "$RESPECT_NFT" = respect_nft ] && bbr_scene_key_owned_by_nft "$KEY"; then
            NFT_SKIPPED=1
            continue
        fi
        sysctl -w "${KEY}=${VALUE}" >/dev/null 2>&1 || FAILED=1
    done < "$SNAPSHOT"
    [ "$NFT_SKIPPED" -eq 0 ] \
        || warn "线路转发仍在使用 forwarding/IPv6 RA；恢复 BBR 基线时已保留这些参数"
    return "$FAILED"
}

bbr_config_has_key() {
    local CONFIG="$1" KEY="$2"
    printf '%s\n' "$CONFIG" | awk -F= -v key="$KEY" '
        {
            lhs=$1
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", lhs)
            if (lhs == key) found=1
        }
        END { exit !found }
    '
}

bbr_config_value() {
    local CONFIG="$1" KEY="$2"
    printf '%s\n' "$CONFIG" | awk -F= -v key="$KEY" '
        {
            lhs=$1
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", lhs)
        }
        lhs == key {
            sub(/^[^=]*=[[:space:]]*/, "")
            gsub(/[[:space:]]+$/, "")
            print
            found=1
            exit
        }
        END { if (!found) exit 1 }
    '
}

bbr_config_keys() {
    printf '%s\n' "$1" | awk -F= '
        {
            lhs=$1
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", lhs)
            if (lhs ~ /^[[:alnum:]_.-]+$/) print lhs
        }
    '
}

bbr_config_dynamic_scene_keys() {
    bbr_config_keys "$1" | awk '/^net\.ipv6\.conf\..+\.accept_ra$/ { print }'
}

# ── 状态显示 ──────────────────────────────────────────────
bbr_print_status() {
    local DEV TC_BIN RATE
    DEV=$(default_iface)
    TC_BIN=$(command -v tc 2>/dev/null || true)
    RATE="未设置"
    [ -z "$TC_BIN" ] || RATE=$(bbr_tc_rate_display "$DEV" "$TC_BIN")
    local BBR; BBR=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "未知")
    local CWND
    CWND=$(ip -4 route show default 2>/dev/null | grep -oE 'initcwnd [0-9]+' | head -1 | awk '{print $2}')
    [ -n "$CWND" ] || CWND=$(ip -6 route show default 2>/dev/null | grep -oE 'initcwnd [0-9]+' | head -1 | awk '{print $2}')
    [ -z "$CWND" ] && CWND="10（默认）"

    # 读取缓冲区大小
    local RMEM_MAX WMEM_MAX RMEM_MB WMEM_MB
    RMEM_MAX=$(sysctl -n net.core.rmem_max 2>/dev/null || echo 0)
    WMEM_MAX=$(sysctl -n net.core.wmem_max 2>/dev/null || echo 0)
    RMEM_MB=$(( RMEM_MAX / 1048576 ))
    WMEM_MB=$(( WMEM_MAX / 1048576 ))

    # tcp_rmem / tcp_wmem 的 max 字段
    local TCP_RMEM_MAX TCP_WMEM_MAX TCP_RMEM_MB TCP_WMEM_MB
    TCP_RMEM_MAX=$(sysctl -n net.ipv4.tcp_rmem 2>/dev/null | awk '{print $3}')
    TCP_WMEM_MAX=$(sysctl -n net.ipv4.tcp_wmem 2>/dev/null | awk '{print $3}')
    TCP_RMEM_MB=$(( ${TCP_RMEM_MAX:-0} / 1048576 ))
    TCP_WMEM_MB=$(( ${TCP_WMEM_MAX:-0} / 1048576 ))

    echo -e "  ${CYAN}网卡${NC} ${BOLD}$DEV${NC}  ${CYAN}CC${NC} ${BOLD}$BBR${NC}  ${CYAN}cwnd${NC} ${BOLD}$CWND${NC}  ${CYAN}限速${NC} ${BOLD}$RATE${NC}"
    # 检测缓冲区是否超过物理内存四分之一（显示警告）
    local MEM_TOTAL_MB
    MEM_TOTAL_MB=$(bbr_physical_memory_mb)
    local RMEM_COLOR WMEM_COLOR
    RMEM_COLOR="$BOLD"
    WMEM_COLOR="$BOLD"
    if [ "${MEM_TOTAL_MB:-0}" -gt 0 ]; then
        [ "$RMEM_MB" -gt $(( MEM_TOTAL_MB / 4 )) ] && RMEM_COLOR="${YELLOW}${BOLD}"
        [ "$WMEM_MB" -gt $(( MEM_TOTAL_MB / 4 )) ] && WMEM_COLOR="${YELLOW}${BOLD}"
    fi
    echo -e "  ${CYAN}缓冲${NC} rmem ${RMEM_COLOR}${RMEM_MB}MB${NC}  wmem ${WMEM_COLOR}${WMEM_MB}MB${NC}  tcp_r ${BOLD}${TCP_RMEM_MB}MB${NC}  tcp_w ${BOLD}${TCP_WMEM_MB}MB${NC}  ${DIM}物理内存 ${MEM_TOTAL_MB}MB${NC}"
}

# ── 备份 sysctl ───────────────────────────────────────────
bbr_backup_sysctl() {
    local BAK CURRENT_CONFIG=""
    BAK="${SYSCTL_FILE}.bak.$(date +%Y%m%d_%H%M%S)"
    [ -e "$BAK" ] && BAK="${BAK}.$$"
    [ ! -f "$SYSCTL_FILE" ] || CURRENT_CONFIG=$(cat "$SYSCTL_FILE")
    if bbr_runtime_snapshot "$BAK" "$CURRENT_CONFIG"; then
        info "已备份当前运行参数至：$BAK"
    else
        error "BBR 运行参数备份失败"
        return 1
    fi
}

# ── 还原 sysctl ───────────────────────────────────────────
# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
bbr_restore_sysctl() {
    local RC
    txn_write_begin "恢复 BBR 内核参数快照" || return 1
    bbr_restore_sysctl_locked
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_restore_sysctl_locked() {
    print_header "还原 TCP sysctl 配置"

    local LIST_FILE
    LIST_FILE=$(quench_mktemp "${TMPDIR:-/tmp}/quench_bbr_backup.XXXXXX") || { error "无法创建备份列表"; return 1; }
    ls -t "${SYSCTL_FILE}.bak."* 2>/dev/null > "$LIST_FILE"

    if [ ! -s "$LIST_FILE" ]; then
        rm -f "$LIST_FILE"
        warn "未找到任何备份文件"
        return
    fi

    local i=1
    while IFS= read -r f; do
        # stat 兼容：BusyBox stat 用 -c '%y'，但格式有差异，改用 ls -l 更通用
        local FDATE
        # shellcheck disable=SC2012 # 同上：这里要的正是 ls -l 的列，且文件名由本脚本生成
        FDATE=$(ls -l "$f" 2>/dev/null | awk '{print $6, $7}')
        echo -e "  ${GREEN}[$i]${NC} $(basename "$f")  ${DIM}${FDATE}${NC}"
        i=$(( i + 1 ))
    done < "$LIST_FILE"

    local TOTAL=$(( i - 1 ))
    echo -e "  ${YELLOW}[d]${NC} 清除全部备份"
    echo -e "  ${RED}[0]${NC} 返回"
    echo ""
    read -rp "$(ui_prompt '选择备份编号: ')" CH

    case "$CH" in
        0) rm -f "$LIST_FILE"; return ;;
        00) rm -f "$LIST_FILE"; safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        d|D)
            ui_read_yes_no C "  确认清除全部 ${TOTAL} 个备份？(Y/n，默认Y): " y || return 1
            [ -z "$C" ] && C="y"
            if echo "$C" | grep -qiE '^y(es)?$'; then
                rm -f "${SYSCTL_FILE}.bak."*
                info "已清除全部备份 ✓"
            else
                warn "已取消"
            fi
            ;;
        *)
            # 纯数字且在范围内
            if echo "$CH" | grep -qE '^[0-9]+$' && [ "$CH" -ge 1 ] && [ "$CH" -le "$TOTAL" ]; then
                local T CONFIG
                T=$(sed -n "${CH}p" "$LIST_FILE")
                CONFIG=$(cat "$T")
                if bbr_apply_sysctl "$CONFIG" baseline; then
                    info "已还原运行参数：$(basename "$T") ✓"
                else
                    error "还原未完全成功，请查看上方失败参数"
                fi
            else
                error "无效选项"
            fi
            ;;
    esac
    rm -f "$LIST_FILE"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
bbr_restore_initial_baseline() {
    local RC
    txn_write_begin "恢复首次调优前状态" || return 1
    bbr_restore_initial_baseline_locked
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_restore_initial_baseline_locked() {
    print_header "恢复首次调优前状态"
    [ -s "$BBR_BASELINE_FILE" ] || {
        warn "未找到首次调优前基线：${BBR_BASELINE_FILE}"
        return 1
    }

    echo -e "  将恢复首次运行本模块前保存的 sysctl，并移除本工具的持久化配置。"
    echo -e "  ${YELLOW}注意：这会覆盖其他工具后来对同名 sysctl 的修改。${NC}"
    local ANSWER FAILED=0
    ui_read_yes_no ANSWER "  确认继续？(y/N，默认N): " n || return 1
    [ -n "$ANSWER" ] || ANSWER=n
    echo "$ANSWER" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }

    bbr_backup_sysctl || {
        error "无法保存当前运行快照，已取消恢复"
        return 1
    }
    if bbr_restore_runtime_snapshot "$BBR_BASELINE_FILE" respect_nft; then
        rm -f "$SYSCTL_FILE"
        info "sysctl 已恢复到首次调优前基线"
    else
        error "部分 sysctl 无法恢复；已保留基线文件供重试"
        FAILED=1
    fi

    if [ -s "$TC_STATE_FILE" ] || [ -e "$TC_HELPER" ] || [ -e "$SERVICE_TC" ] || [ -e "$SERVICE_TC_INIT" ]; then
        ui_read_yes_no ANSWER "  同时取消本工具的 tc 出口整形？(Y/n，默认Y): " y || return 1
        [ -n "$ANSWER" ] || ANSWER=y
        echo "$ANSWER" | grep -qiE '^y(es)?$' && bbr_remove_tc || true
    fi
    if [ -s "$CWND_STATE_FILE" ] || [ -e "$CWND_HELPER" ] || [ -e "$SERVICE_CWND" ] || [ -e "$SERVICE_CWND_INIT" ]; then
        ui_read_yes_no ANSWER "  同时恢复 initcwnd/initrwnd 内核默认？(Y/n，默认Y): " y || return 1
        [ -n "$ANSWER" ] || ANSWER=y
        echo "$ANSWER" | grep -qiE '^y(es)?$' && bbr_remove_initcwnd || true
    fi

    if [ "$FAILED" -eq 0 ]; then
        rm -f "$BBR_BASELINE_FILE"
        info "首次基线恢复完成；下次调优会重新采集基线 ✓"
    fi
    return "$FAILED"
}

# ── 应用 sysctl ───────────────────────────────────────────
# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
bbr_apply_sysctl() {
    local RC
    txn_write_begin "应用 BBR 内核参数" || return 1
    bbr_apply_sysctl_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_apply_sysctl_locked() {
    local CONFIG="$1" STALE_MODE="${2:-ask}" TX_SNAPSHOT SNAPSHOT_CONFIG="$1"
    # core 只更新 BBR/FQ；tuning 只更新参数。共用持久化文件但不互相重写运行值。
    case "$STALE_MODE" in ask|baseline|core|tuning|measured) : ;; *) return 1 ;; esac
    ensure_sysctl || return 1
    bbr_ensure_baseline || return 1
    mkdir -p "$(dirname "$SYSCTL_FILE")" 2>/dev/null || return 1
    TX_SNAPSHOT=$(quench_mktemp "${TMPDIR:-/tmp}/quench-bbr-transaction.XXXXXX") || {
        error "无法创建 BBR 回滚快照"
        return 1
    }
    [ ! -f "$SYSCTL_FILE" ] || SNAPSHOT_CONFIG="${SNAPSHOT_CONFIG}"$'\n'"$(cat "$SYSCTL_FILE")"
    if ! bbr_runtime_snapshot "$TX_SNAPSHOT" "$SNAPSHOT_CONFIG"; then
        rm -f "$TX_SNAPSHOT"
        error "无法保存 BBR 应用前快照"
        return 1
    fi

    # ── 切换预设时复位「当前配置写过、但新配置不再包含」的场景专有键 ──
    # 否则从中转/落地降级回普通预设后，ip_forward / conntrack 等会一直残留在内核里。
    # 仅复位本脚本场景预设管理的键，且新配置确实不含该键时才动；ip_forward 谨慎处理。
    if [ "$STALE_MODE" != core ] && [ "$STALE_MODE" != measured ] && [ -f "$SYSCTL_FILE" ]; then
        local SCENE_KEYS
        SCENE_KEYS=$({ bbr_scene_keys; bbr_config_dynamic_scene_keys "$(cat "$SYSCTL_FILE")"; } | awk '!seen[$0]++')
        local k STALE=""
        for k in $SCENE_KEYS; do
            # 当前文件里有该键，但新配置里没有 → 视为需要清理的残留
            if bbr_config_has_key "$(cat "$SYSCTL_FILE")" "$k" && ! bbr_config_has_key "$CONFIG" "$k"; then
                STALE="$STALE $k"
            fi
        done
        if [ -n "$STALE" ]; then
            local FILTERED_STALE="" NFT_OWNED=0
            for k in $STALE; do
                if bbr_scene_key_owned_by_nft "$k"; then
                    NFT_OWNED=1
                    continue
                fi
                FILTERED_STALE="$FILTERED_STALE $k"
            done
            STALE="$FILTERED_STALE"
            [ "$NFT_OWNED" -eq 0 ] \
                || warn "Quench 线路转发正在使用 forwarding/IPv6 RA，相关参数由转发模块继续管理"
        fi
        if [ -n "$STALE" ]; then
            warn "检测到上次场景预设遗留参数，新预设不再需要："
            for k in $STALE; do echo -e "    ${DIM}${k}${NC}"; done
            # ip_forward 如被关闭可能影响 NFT/iptables 转发，单独警告
            if echo "$STALE" | grep -q 'ip_forward'; then
                warn "其中 ip_forward 复位后将关闭内核转发，若本机仍在做端口转发/中转请勿复位"
            fi
            local DORST="n"
            if [ "$STALE_MODE" = baseline ]; then
                DORST="y"
            else
                ui_read_yes_no DORST "  是否恢复这些残留参数到首次调优前基线？(y/N，默认N): " n || return 1
                [ -z "$DORST" ] && DORST="n"
            fi
            if echo "$DORST" | grep -qiE '^y(es)?$'; then
                local RESTORE_FAILED=0
                for k in $STALE; do
                    bbr_restore_baseline_key "$k" || RESTORE_FAILED=1
                done
                if [ "$RESTORE_FAILED" -eq 0 ]; then
                    info "残留场景参数已恢复到首次调优前基线"
                else
                    warn "部分残留参数缺少基线或恢复失败，已保持原值"
                fi
            else
                warn "保留残留参数（仍生效于当前内核）"
            fi
        fi
    fi

    # 逐行应用并生成持久化文件；不支持的参数写成注释，避免重启时 sysctl 报错。
    local SKIPPED=0 CORE_FAILED=0 QDISC_FAILED=0 TMP_FILE
    TMP_FILE=$(mktemp "${SYSCTL_FILE}.tmp.XXXXXX") || {
        rm -f "$TX_SNAPSHOT"
        error "无法创建 sysctl 临时配置"
        return 1
    }
    if [ -f "$SYSCTL_FILE" ] && { [ "$STALE_MODE" = core ] || [ "$STALE_MODE" = tuning ] || [ "$STALE_MODE" = measured ]; }; then
        if ! awk -F= -v mode="$STALE_MODE" '
            FILENAME==ARGV[1] {
                key=$1; gsub(/^[[:space:]]+|[[:space:]]+$/, "", key)
                replaced[key]=1; next
            }
            {
                key=$1; gsub(/^[[:space:]]+|[[:space:]]+$/, "", key)
                core=(key=="net.core.default_qdisc" || key=="net.ipv4.tcp_congestion_control")
                if ((mode=="core" && !core) || (mode=="tuning" && core) || (mode=="measured" && !replaced[key])) print
            }
        ' <(printf '%s\n' "$CONFIG") "$SYSCTL_FILE" > "$TMP_FILE"; then
            rm -f "$TMP_FILE" "$TX_SNAPSHOT"
            return 1
        fi
    fi
    while IFS= read -r line; do
        if echo "$line" | grep -qE '^[[:space:]]*#|^[[:space:]]*$'; then
            echo "$line" >> "$TMP_FILE"
            continue
        fi
        local KEY VAL
        KEY=$(printf '%s' "$line" | cut -d= -f1 | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        VAL=$(printf '%s' "$line" | cut -d= -f2- | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        if sysctl -w "${KEY}=${VAL}" > /dev/null 2>&1; then
            echo "$line" >> "$TMP_FILE"
            if [ "$STALE_MODE" = measured ]; then
                local READBACK
                READBACK=$(sysctl -n "$KEY" 2>/dev/null | awk '{$1=$1; print}')
                if [ "$READBACK" != "$(printf '%s\n' "$VAL" | awk '{$1=$1; print}')" ]; then
                    error "实测方案参数回读不一致：${KEY}"
                    CORE_FAILED=1
                fi
            fi
        else
            warn "跳过不支持的参数：${KEY}"
            echo "# skipped unsupported: $line" >> "$TMP_FILE"
            SKIPPED=$(( SKIPPED + 1 ))
            # 完整方案包含不同内核上已废弃/不可写的可选项。记录跳过，
            # 但缓冲核心项写入失败仍必须回滚，不能把权限错误当优化成功。
            if [ "$STALE_MODE" = measured ]; then
                case "$KEY" in
                    net.core.rmem_max|net.core.wmem_max|net.ipv4.tcp_rmem|net.ipv4.tcp_wmem) CORE_FAILED=1 ;;
                esac
            fi
            case "$KEY" in
                net.ipv4.tcp_congestion_control) CORE_FAILED=1 ;;
                net.core.default_qdisc) QDISC_FAILED=1 ;;
            esac
        fi
    done <<< "$CONFIG"

    if [ "$CORE_FAILED" -eq 0 ]; then
        local EXPECTED_CC EXPECTED_QDISC ACTIVE_CC ACTIVE_QDISC
        EXPECTED_CC=$(bbr_config_value "$CONFIG" net.ipv4.tcp_congestion_control 2>/dev/null || true)
        EXPECTED_QDISC=$(bbr_config_value "$CONFIG" net.core.default_qdisc 2>/dev/null || true)
        if [ -n "$EXPECTED_CC" ]; then
            ACTIVE_CC=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || true)
            [ "$ACTIVE_CC" = "$EXPECTED_CC" ] || CORE_FAILED=1
        fi
        if [ -n "$EXPECTED_QDISC" ]; then
            ACTIVE_QDISC=$(sysctl -n net.core.default_qdisc 2>/dev/null || true)
            [ "$ACTIVE_QDISC" = "$EXPECTED_QDISC" ] || QDISC_FAILED=1
        fi
        if [ "$CORE_FAILED" -ne 0 ]; then
            error "BBR 拥塞控制写入后回读不一致：cc=${ACTIVE_CC:-未校验}/${EXPECTED_CC:-未设置}"
        fi
    fi

    if [ "$QDISC_FAILED" -ne 0 ]; then
        if [ "$STALE_MODE" != core ] && bbr_kernel_at_least 4 20; then
            warn "fq 默认队列未能启用；Linux 4.20+ 的 BBR 仍有内部 pacing，将继续应用其余参数"
        else
            CORE_FAILED=1
            error "fq 默认队列未能启用，无法确认本次 BBR＋FQ 设置"
        fi
    fi

    if [ "$CORE_FAILED" -eq 1 ]; then
        rm -f "$TMP_FILE"
        bbr_restore_runtime_snapshot "$TX_SNAPSHOT" || warn "部分运行参数自动回滚失败"
        rm -f "$TX_SNAPSHOT"
        error "BBR 核心参数未能安全启用，已回滚本次参数修改"
        return 1
    fi
    if ! mv "$TMP_FILE" "$SYSCTL_FILE"; then
        rm -f "$TMP_FILE"
        bbr_restore_runtime_snapshot "$TX_SNAPSHOT" || warn "部分运行参数自动回滚失败"
        rm -f "$TX_SNAPSHOT"
        error "无法更新 ${SYSCTL_FILE}，已回滚本次参数修改"
        return 1
    fi
    rm -f "$TX_SNAPSHOT"

    if [ "$SKIPPED" -gt 0 ]; then
        warn "共跳过 ${SKIPPED} 个不支持的参数（已在配置文件中注释，重启后不报错）"
    fi
    info "sysctl 配置已应用到 ${SYSCTL_FILE} ✓"
    return 0
}

bbr_nft_forwarding_family_active() {
    local family="$1" rules="${NFT_RULES_FILE:-/etc/quench/nft-forward/rules.db}"
    [ -s "$rules" ] || return 1
    awk -F'|' -v family="$family" \
        '$1 ~ /^[0-9]+$/ && $2 == family && $15 == "yes" {found=1} END {exit !found}' "$rules"
}

bbr_scene_key_owned_by_nft() {
    local key="$1"
    case "$key" in
        net.ipv4.ip_forward)
            bbr_nft_forwarding_family_active ipv4
            ;;
        net.ipv6.conf.all.forwarding|net.ipv6.conf.default.accept_ra|net.ipv6.conf.*.accept_ra)
            bbr_nft_forwarding_family_active ipv6
            ;;
        *) return 1 ;;
    esac
}

# ── 应用 tc 限速 ──────────────────────────────────────────
bbr_tc_qdisc_type() {
    awk 'NR==1 { print $2 }' <<< "$1"
}

bbr_tc_qdisc_handle() {
    awk 'NR==1 { print $3 }' <<< "$1"
}

bbr_tc_root_line() {
    awk '
        $1 == "qdisc" {
            for (i = 4; i <= NF; i++) {
                if ($i == "root") { print; exit }
            }
        }
    ' <<< "$1"
}

bbr_tc_qdisc_safe_to_replace() {
    case "$1" in
        ""|mq|fq|fq_codel|noqueue|pfifo_fast) return 0 ;;
        *) return 1 ;;
    esac
}

bbr_tc_current_rate() {
    local DEV="$1" TC_BIN="$2" RATE
    RATE=$("$TC_BIN" class show dev "$DEV" 2>/dev/null | grep -oE 'rate [^ ]+' | head -1 | awk '{print $2}')
    [ -z "$RATE" ] && RATE=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null | grep -oE 'rate [^ ]+' | head -1 | awk '{print $2}')
    [ -z "$RATE" ] && RATE=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null | grep -oE 'maxrate [^ ]+' | head -1 | awk '{print $2}')
    printf '%s\n' "$RATE"
}

bbr_tc_owned_rate() {
    local DEV="$1" TC_BIN="$2" RATE QDISCS CLASSES
    CLASSES=$("$TC_BIN" class show dev "$DEV" 2>/dev/null || true)
    RATE=$(printf '%s\n' "$CLASSES" | awk '
        $1 == "class" && $2 == "htb" && $3 == "1:10" {
            for (i = 1; i < NF; i++) if ($i == "rate") { print $(i + 1); exit }
        }
    ')
    if [ -z "$RATE" ]; then
        QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null || true)
        RATE=$(printf '%s\n' "$QDISCS" | awk '
            $1 == "qdisc" && $2 == "fq" && $3 == "100:" {
                for (i = 1; i < NF; i++) if ($i == "maxrate") { print $(i + 1); exit }
            }
        ')
    fi
    printf '%s\n' "$RATE"
}

bbr_tc_rate_token_mbps() {
    local RAW
    RAW=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
    awk -v raw="$RAW" 'BEGIN {
        if (raw !~ /^[0-9]+([.][0-9]+)?(kbit|mbit|gbit|tbit|bit)$/) exit 1
        value = raw
        sub(/(kbit|mbit|gbit|tbit|bit)$/, "", value)
        unit = raw
        sub(/^[0-9]+([.][0-9]+)?/, "", unit)
        multiplier = 1
        if (unit == "bit") multiplier = 0.000001
        else if (unit == "kbit") multiplier = 0.001
        else if (unit == "gbit") multiplier = 1000
        else if (unit == "tbit") multiplier = 1000000
        printf "%.6f\n", value * multiplier
    }'
}

bbr_tc_rate_mbps_from_output() {
    local OUTPUT="$1" TOKEN
    TOKEN=$(printf '%s\n' "$OUTPUT" | awk '
        $1 == "class" && $2 == "htb" && $3 == "1:10" {
            for (i = 1; i < NF; i++) if ($i == "rate") { print $(i + 1); exit }
        }
    ')
    [ -n "$TOKEN" ] || return 1
    bbr_tc_rate_token_mbps "$TOKEN"
}

bbr_tc_rate_matches() {
    local DEV="$1" TC_BIN="$2" EXPECTED="$3" OUTPUT ACTUAL
    OUTPUT=$("$TC_BIN" class show dev "$DEV" 2>/dev/null) || return 1
    ACTUAL=$(bbr_tc_rate_mbps_from_output "$OUTPUT") || return 1
    awk -v actual="$ACTUAL" -v expected="$EXPECTED" 'BEGIN {
        tolerance = expected * 0.01
        if (tolerance < 1) tolerance = 1
        delta = actual - expected
        if (delta < 0) delta = -delta
        exit !(delta <= tolerance)
    }'
}

bbr_tc_burst_kb() {
    local RATE="$1"
    case "$RATE" in ''|*[!0-9]*) return 1 ;; esac
    [ "$RATE" -gt 0 ] || return 1
    # 约 4ms 线速数据量；tc 的 kb 单位向上取整，低速保留 32KB 下限。
    local BURST_KB=$(( (RATE * 500 + 1023) / 1024 ))
    [ "$BURST_KB" -ge 32 ] || BURST_KB=32
    printf '%s\n' "$BURST_KB"
}

bbr_tc_burst_bytes() {
    local RATE="$1" SAVED_KB="${2:-}" BYTES
    # 旧快照的自定义桶大小仍原样恢复；新计算值用字节精度的 4ms，不向上凑整 KiB。
    if [ -n "$SAVED_KB" ] && [ "$SAVED_KB" != "$(bbr_tc_burst_kb "$RATE")" ]; then
        echo "$((SAVED_KB*1024))"; return 0
    fi
    BYTES=$((RATE*500)); [ "$BYTES" -ge 32768 ] || BYTES=32768
    printf '%s\n' "$BYTES"
}

bbr_tc_saved_values() {
    local DEV RATE BURST_KB FORCE
    DEV=$(bbr_state_value "$TC_STATE_FILE" DEV 2>/dev/null || true)
    RATE=$(bbr_state_value "$TC_STATE_FILE" RATE 2>/dev/null || true)
    BURST_KB=$(bbr_state_value "$TC_STATE_FILE" BURST_KB 2>/dev/null || true)
    FORCE=$(bbr_state_value "$TC_STATE_FILE" FORCE 2>/dev/null || true)
    echo "$DEV" | grep -qE '^[[:alnum:]_.-]{1,15}$' || return 1
    echo "$RATE" | grep -qE '^[0-9]+$' || return 1
    echo "$BURST_KB" | grep -qE '^[0-9]+$' || return 1
    [ "$RATE" -gt 0 ] && [ "$BURST_KB" -gt 0 ] || return 1
    case "$FORCE" in 0|1) : ;; *) FORCE=0 ;; esac
    printf '%s %s %s %s\n' "$DEV" "$RATE" "$BURST_KB" "$FORCE"
}

bbr_tc_saved_rate_display() {
    local CURRENT_DEV="$1" SAVED_VALUES SAVED_DEV SAVED_RATE
    SAVED_VALUES=$(bbr_tc_saved_values) || return 1
    SAVED_DEV=${SAVED_VALUES%% *}
    SAVED_RATE=${SAVED_VALUES#* }
    SAVED_RATE=${SAVED_RATE%% *}
    if [ "$SAVED_DEV" = "$CURRENT_DEV" ]; then
        printf '%sMbit（已保存，未生效）\n' "$SAVED_RATE"
    else
        printf '%sMbit（保存于 %s，当前未生效）\n' "$SAVED_RATE" "$SAVED_DEV"
    fi
}

bbr_tc_rate_display() {
    local DEV="$1" TC_BIN="$2" RATE QDISCS LINE TYPE SAVED_RATE
    if bbr_tc_is_owned "$DEV" "$TC_BIN"; then
        RATE=$(bbr_tc_owned_rate "$DEV" "$TC_BIN")
        if [ -n "$RATE" ]; then
            printf '%s\n' "$RATE"
        else
            SAVED_RATE=$(bbr_tc_saved_rate_display "$DEV" 2>/dev/null || true)
            if [ -n "$SAVED_RATE" ]; then
                SAVED_RATE=${SAVED_RATE%%（*}
                printf '%s（已生效，速率读取异常）\n' "$SAVED_RATE"
            else
                printf '已生效（速率读取异常）\n'
            fi
        fi
        return
    fi
    RATE=$(bbr_tc_current_rate "$DEV" "$TC_BIN")
    if [ -z "$RATE" ]; then
        SAVED_RATE=$(bbr_tc_saved_rate_display "$DEV" 2>/dev/null || true)
        [ -z "$SAVED_RATE" ] && echo "未设置" || echo "$SAVED_RATE"
        return
    fi
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null || true)
    LINE=$(bbr_tc_root_line "$QDISCS")
    TYPE=$(bbr_tc_qdisc_type "$LINE")
    if ! bbr_tc_is_owned "$DEV" "$TC_BIN" \
        && ! bbr_tc_qdisc_safe_to_replace "$TYPE"; then
        printf '%s（外部 %s）\n' "$RATE" "${TYPE:-未知}"
    else
        printf '%s\n' "$RATE"
    fi
}

bbr_tc_snapshot_foreign() {
    local DEV="$1" TC_BIN="$2" TMP SNAPSHOT STAMP
    echo "$DEV" | grep -qE '^[[:alnum:]_.-]{1,15}$' || return 1
    mkdir -p "$TC_BACKUP_DIR" 2>/dev/null || return 1
    chmod 700 "$TC_BACKUP_DIR" 2>/dev/null || true
    STAMP=$(date '+%Y%m%d_%H%M%S')
    SNAPSHOT="$TC_BACKUP_DIR/${DEV}_${STAMP}_$$.txt"
    TMP="${SNAPSHOT}.tmp"
    {
        printf 'Quench foreign tc snapshot\n'
        printf 'Captured: %s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
        printf 'Device: %s\n\n' "$DEV"
        printf '[qdisc]\n'
        "$TC_BIN" qdisc show dev "$DEV" 2>&1 || true
        printf '\n[class]\n'
        "$TC_BIN" class show dev "$DEV" 2>&1 || true
        printf '\n[filter]\n'
        "$TC_BIN" filter show dev "$DEV" 2>&1 || true
        printf '\n[qdisc-json]\n'
        "$TC_BIN" -j qdisc show dev "$DEV" 2>&1 || true
        printf '\n[class-json]\n'
        "$TC_BIN" -j class show dev "$DEV" 2>&1 || true
        printf '\n[filter-json]\n'
        "$TC_BIN" -j filter show dev "$DEV" 2>&1 || true
    } > "$TMP" || { rm -f "$TMP"; return 1; }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 600 "$TMP" && mv "$TMP" "$SNAPSHOT" || { rm -f "$TMP"; return 1; }
    printf '%s\n' "$SNAPSHOT"
}

bbr_tc_force_confirm() {
    local DEV="$1" RATE="$2" TC_BIN="$3" QDISCS CLASSES FILTERS CONFIRM
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null || true)
    CLASSES=$("$TC_BIN" class show dev "$DEV" 2>/dev/null || true)
    FILTERS=$("$TC_BIN" filter show dev "$DEV" 2>/dev/null || true)
    echo ""
    menu_div
    warn "强制接管会删除 ${DEV} 的全部 root qdisc、子 class 和 filter"
    warn "现有 QoS 无法通用自动恢复；重启后本工具仍会覆盖外部 qdisc"
    echo -e "  ${DIM}目标限速：${RATE} Mbps${NC}"
    echo -e "  ${DIM}当前 qdisc：${NC}"
    printf '%s\n' "$QDISCS" | sed 's/^/    /'
    [ -z "$CLASSES" ] || { echo -e "  ${DIM}当前 class：${NC}"; printf '%s\n' "$CLASSES" | sed 's/^/    /'; }
    [ -z "$FILTERS" ] || { echo -e "  ${DIM}当前 filter：${NC}"; printf '%s\n' "$FILTERS" | sed 's/^/    /'; }
    menu_div
    echo ""
    read -rp "  输入 FORCE ${DEV} 确认强制覆盖: " CONFIRM
    if [ "$CONFIRM" != "FORCE ${DEV}" ]; then
        warn "确认词不匹配，已取消强制覆盖"
        return 1
    fi
    return 0
}

bbr_tc_remove_confirm() {
    local DEV="$1" TC_BIN="$2" QDISCS CLASSES FILTERS CONFIRM
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null || true)
    CLASSES=$("$TC_BIN" class show dev "$DEV" 2>/dev/null || true)
    FILTERS=$("$TC_BIN" filter show dev "$DEV" 2>/dev/null || true)
    echo ""
    menu_div
    warn "检测到 ${DEV} 仍有非本工具管理的 root qdisc"
    warn "删除会清除该 root qdisc 的全部子 class 和 filter；clsact 不受影响"
    echo -e "  ${DIM}当前 qdisc：${NC}"
    printf '%s\n' "$QDISCS" | sed 's/^/    /'
    [ -z "$CLASSES" ] || { echo -e "  ${DIM}当前 class：${NC}"; printf '%s\n' "$CLASSES" | sed 's/^/    /'; }
    [ -z "$FILTERS" ] || { echo -e "  ${DIM}当前 filter：${NC}"; printf '%s\n' "$FILTERS" | sed 's/^/    /'; }
    menu_div
    echo ""
    read -rp "  输入 DELETE ${DEV} 确认删除外部限速: " CONFIRM
    if [ "$CONFIRM" != "DELETE ${DEV}" ]; then
        warn "确认词不匹配，外部 qdisc 已保留"
        return 1
    fi
    return 0
}

bbr_state_value() {
    local FILE="$1" KEY="$2"
    [ -f "$FILE" ] || return 1
    awk -F= -v key="$KEY" '$1 == key { sub(/^[^=]*=/, ""); print; exit }' "$FILE"
}

bbr_tc_topology_matches() {
    local DEV="$1" TC_BIN="$2" QDISCS CLASSES
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
    CLASSES=$("$TC_BIN" class show dev "$DEV" 2>/dev/null) || return 1
    printf '%s\n' "$QDISCS" | awk '
        $1 == "qdisc" && $2 == "htb" && $3 == "1:" {
            for (i = 4; i <= NF; i++) if ($i == "root") root = 1
        }
        $1 == "qdisc" && $2 == "fq" && $3 == "100:" {
            for (i = 4; i < NF; i++) if ($i == "parent" && $(i + 1) == "1:10") leaf = 1
        }
        END { exit !(root && leaf) }
    ' || return 1
    printf '%s\n' "$CLASSES" | awk '
        $1 == "class" && $2 == "htb" && $3 == "1:10" { found = 1 }
        END { exit !found }
    '
}

bbr_tc_is_owned() {
    local DEV="$1" TC_BIN="$2" STATE_DEV
    STATE_DEV=$(bbr_state_value "$TC_STATE_FILE" DEV 2>/dev/null || true)
    [ "$STATE_DEV" = "$DEV" ] || return 1
    bbr_tc_topology_matches "$DEV" "$TC_BIN"
}

bbr_tc_restore_owned() {
    if [ -x "$TC_HELPER" ] && "$TC_HELPER" apply >/dev/null 2>&1; then
        return 0
    fi
    if systemd_available && [ -f "$SERVICE_TC" ]; then
        systemctl restart quench-tc-fq >/dev/null 2>&1 && return 0
    elif command -v rc-service >/dev/null 2>&1 && [ -f "$SERVICE_TC_INIT" ]; then
        rc-service quench-tc-fq restart >/dev/null 2>&1 && return 0
    elif command -v service >/dev/null 2>&1 && [ -f "$SERVICE_TC_INIT" ]; then
        service quench-tc-fq restart >/dev/null 2>&1 && return 0
    fi
    return 1
}

bbr_tc_persistence_current() {
    [ -x "$TC_HELPER" ] \
        && grep -qxF '# QUENCH_TC_HELPER_VERSION=4' "$TC_HELPER" 2>/dev/null
}

# 只比较、不动系统，供主菜单刷新使用。返回 0 = 无保存值或运行值与保存值一致。
# 主菜单原来每次刷新都直接调 bbr_tc_reconcile_saved 并隐藏输出：用户临时调过
# 速率，仅仅回到菜单就会被改回保存值。恢复必须由用户明确触发。
bbr_tc_saved_matches_runtime() {
    local SAVED_VALUES SAVED_DEV SAVED_RATE TC_BIN
    SAVED_VALUES=$(bbr_tc_saved_values) || return 0
    SAVED_DEV=${SAVED_VALUES%% *}
    SAVED_RATE=${SAVED_VALUES#* }; SAVED_RATE=${SAVED_RATE%% *}
    TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
    [ -x "$TC_BIN" ] || return 1
    bbr_tc_is_owned "$SAVED_DEV" "$TC_BIN" && bbr_tc_rate_matches "$SAVED_DEV" "$TC_BIN" "$SAVED_RATE"
}

bbr_tc_reconcile_saved() {
    local RC
    txn_write_begin "显式恢复已保存的 tc 限速" || return 1
    bbr_tc_reconcile_saved_locked
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_tc_reconcile_saved_locked() {
    local CURRENT_DEV SAVED_VALUES SAVED_REST SAVED_DEV SAVED_RATE SAVED_BURST SAVED_FORCE TC_BIN
    [ "${QUENCH_TEST_MODE:-0}" != 1 ] || return 2
    [ "${BBR_TUNE_TEST_MODE:-0}" != 1 ] || return 2
    SAVED_VALUES=$(bbr_tc_saved_values) || return 2
    SAVED_DEV=${SAVED_VALUES%% *}
    SAVED_REST=${SAVED_VALUES#* }
    SAVED_RATE=${SAVED_REST%% *}
    SAVED_REST=${SAVED_REST#* }
    SAVED_BURST=${SAVED_REST%% *}
    SAVED_FORCE=${SAVED_REST##* }
    CURRENT_DEV=$(default_iface)
    if [ "$SAVED_DEV" != "$CURRENT_DEV" ]; then
        warn "已保存 ${SAVED_DEV} 的 ${SAVED_RATE}Mbps 限速，但当前默认网卡为 ${CURRENT_DEV:-未知}，未自动迁移"
        return 1
    fi
    TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
    [ -x "$TC_BIN" ] || { warn "已保存 ${SAVED_RATE}Mbps 限速，但 tc 命令不可用"; return 1; }
    if bbr_tc_is_owned "$SAVED_DEV" "$TC_BIN" \
        && bbr_tc_rate_matches "$SAVED_DEV" "$TC_BIN" "$SAVED_RATE"; then
        bbr_tc_persistence_current && return 0
        if bbr_tc_write_persistence "$SAVED_DEV" "$SAVED_RATE" "$SAVED_BURST" "$SAVED_FORCE" \
            && bbr_tc_is_owned "$SAVED_DEV" "$TC_BIN" \
            && bbr_tc_rate_matches "$SAVED_DEV" "$TC_BIN" "$SAVED_RATE"; then
            info "tc 持久化配置已刷新 ✓"
            return 0
        fi
        warn "tc 限速当前有效，但持久化配置刷新失败"
        return 1
    fi
    if bbr_tc_is_owned "$SAVED_DEV" "$TC_BIN"; then
        warn "tc 拓扑存在，但实际 HTB 速率与已保存的 ${SAVED_RATE}Mbps 不一致，正在修复"
    fi
    if bbr_tc_persistence_current \
        && bbr_tc_restore_owned \
        && bbr_tc_is_owned "$SAVED_DEV" "$TC_BIN" \
        && bbr_tc_rate_matches "$SAVED_DEV" "$TC_BIN" "$SAVED_RATE"; then
        info "已按确认恢复保存的 ${SAVED_RATE}Mbps 限速 ✓"
        return 0
    fi
    if bbr_tc_apply_runtime "$SAVED_DEV" "$SAVED_RATE" "$SAVED_BURST" "$TC_BIN" "$SAVED_FORCE"; then
        if bbr_tc_write_persistence "$SAVED_DEV" "$SAVED_RATE" "$SAVED_BURST" "$SAVED_FORCE" \
            && bbr_tc_is_owned "$SAVED_DEV" "$TC_BIN" \
            && bbr_tc_rate_matches "$SAVED_DEV" "$TC_BIN" "$SAVED_RATE"; then
            info "已按确认恢复 ${SAVED_RATE}Mbps 限速并刷新持久化配置 ✓"
            return 0
        fi
        warn "tc 限速已恢复运行，但持久化配置更新失败"
        return 1
    fi
    warn "已保存 ${SAVED_RATE}Mbps 限速，但自动恢复失败"
    echo -e "  ${DIM}可检查：${TC_HELPER} apply && tc -s qdisc show dev ${SAVED_DEV}${NC}"
    return 1
}

bbr_tc_apply_runtime() {
    local DEV="$1" RATE="$2" BURST_KB="$3" TC_BIN="$4" FORCE="${5:-0}"
    local BURST_BYTES
    BURST_BYTES=$(bbr_tc_burst_bytes "$RATE" "$BURST_KB") || return 1
    local QDISCS LINE TYPE WAS_OWNED=0 FORCED_FOREIGN=0 SNAPSHOT="" ROOT_ACTION=add
    if ! QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null); then
        error "无法读取 ${DEV} 的当前 tc 配置，已拒绝修改"
        return 1
    fi
    LINE=$(bbr_tc_root_line "$QDISCS")
    TYPE=$(bbr_tc_qdisc_type "$LINE")
    if bbr_tc_is_owned "$DEV" "$TC_BIN"; then
        WAS_OWNED=1
    fi
    if [ "$WAS_OWNED" -eq 0 ] && ! bbr_tc_qdisc_safe_to_replace "$TYPE"; then
        if [ "$FORCE" != 1 ]; then
            error "检测到非本工具管理的 root qdisc：${TYPE:-未知}，需要强制确认"
            echo -e "  ${DIM}默认不会覆盖；确认后可由本工具强制接管${NC}"
            return 2
        fi
        SNAPSHOT=$(bbr_tc_snapshot_foreign "$DEV" "$TC_BIN") || {
            error "无法保存现有 tc 诊断快照，已拒绝强制覆盖"
            return 1
        }
        FORCED_FOREIGN=1
        warn "已保存现有 tc 诊断快照：${SNAPSHOT}"
    fi

    if [ -n "$LINE" ]; then
        if [ "$WAS_OWNED" -eq 0 ] && [ "$FORCED_FOREIGN" -eq 0 ]; then
            # mq/noqueue 等内核默认 qdisc 不能可靠 del，replace 可原子接管 root。
            ROOT_ACTION=replace
        elif ! "$TC_BIN" qdisc del dev "$DEV" root 2>/dev/null; then
            error "无法删除 ${DEV} 的现有 root qdisc"
            return 1
        fi
    fi

    if ! "$TC_BIN" qdisc "$ROOT_ACTION" dev "$DEV" root handle 1: htb default 10 2>/dev/null; then
        error "无法在 ${DEV} 安装 HTB root qdisc（内核可能缺 sch_htb 模块）"
        if [ "$WAS_OWNED" -eq 1 ]; then
            bbr_tc_restore_owned || warn "原 tc 限速规则自动恢复失败"
        elif [ "$FORCED_FOREIGN" -eq 1 ]; then
            warn "外部 qdisc 已删除且无法通用自动恢复，请按原管理工具重建"
            warn "删除前诊断快照：${SNAPSHOT}"
        fi
        return 1
    fi
    if ! "$TC_BIN" class add dev "$DEV" parent 1: classid 1:10 htb \
                rate "${RATE}mbit" ceil "${RATE}mbit" burst "${BURST_BYTES}b" cburst "${BURST_BYTES}b" quantum 1514 2>/dev/null \
        || ! "$TC_BIN" qdisc add dev "$DEV" parent 1:10 handle 100: fq limit 40960 flow_limit 8192 maxrate "${RATE}mbit" 2>/dev/null; then
        error "tc 规则应用失败（内核可能缺 sch_htb / sch_fq 模块）"
        "$TC_BIN" qdisc del dev "$DEV" root 2>/dev/null || true
        if [ "$WAS_OWNED" -eq 1 ]; then
            bbr_tc_restore_owned || warn "原 tc 限速规则自动恢复失败"
        elif [ "$FORCED_FOREIGN" -eq 1 ]; then
            warn "外部 qdisc 已删除且无法通用自动恢复，请按原管理工具重建"
            warn "删除前诊断快照：${SNAPSHOT}"
        fi
        return 1
    fi
    [ "$FORCED_FOREIGN" -eq 0 ] || warn "已强制接管 ${DEV} 的 root qdisc"
    return 0
}

bbr_tc_write_persistence() {
    local DEV="$1" RATE="$2" BURST_KB="$3" FORCE="${4:-0}" TMP
    mkdir -p "$(dirname "$TC_HELPER")" "$(dirname "$TC_STATE_FILE")" 2>/dev/null || {
        error "无法创建 tc 持久化目录"
        return 1
    }
    TMP=$(mktemp "${TC_STATE_FILE}.tmp.XXXXXX") || return 1
    printf 'DEV=%s\nRATE=%s\nBURST_KB=%s\nFORCE=%s\n' "$DEV" "$RATE" "$BURST_KB" "$FORCE" > "$TMP" || {
        rm -f "$TMP"
        return 1
    }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 600 "$TMP" && mv "$TMP" "$TC_STATE_FILE" || { rm -f "$TMP"; return 1; }

    TMP=$(mktemp "${TC_HELPER}.tmp.XXXXXX") || return 1
    cat > "$TMP" << 'TC_HELPER_EOF'
#!/bin/sh
# QUENCH_TC_HELPER_VERSION=4
STATE=/var/lib/quench/tc-fq.state
state_value() { awk -F= -v key="$1" '$1 == key { sub(/^[^=]*=/, ""); print; exit }' "$STATE"; }
DEV=$(state_value DEV)
RATE=$(state_value RATE)
BURST_KB=$(state_value BURST_KB)
FORCE=$(state_value FORCE)
[ "$FORCE" = 1 ] || FORCE=0
TC=$(command -v tc 2>/dev/null || echo /sbin/tc)
[ -n "$DEV" ] && echo "$RATE" | grep -qE '^[0-9]+$' && echo "$BURST_KB" | grep -qE '^[0-9]+$' || exit 1
COMPUTED_KB=$(((RATE*500+1023)/1024)); [ "$COMPUTED_KB" -ge 32 ] || COMPUTED_KB=32
BURST_BYTES=$((BURST_KB*1024))
if [ "$COMPUTED_KB" = "$BURST_KB" ]; then
    BURST_BYTES=$((RATE*500)); [ "$BURST_BYTES" -ge 32768 ] || BURST_BYTES=32768
fi
QDISCS=$("$TC" qdisc show dev "$DEV" 2>/dev/null)
CLASSES=$("$TC" class show dev "$DEV" 2>/dev/null)
LINE=$(printf '%s\n' "$QDISCS" | awk '$1 == "qdisc" { for (i=4; i<=NF; i++) if ($i == "root") { print; exit } }')
TYPE=$(printf '%s\n' "$LINE" | awk 'NR==1 { print $2 }')
OWNED=0
if printf '%s\n' "$QDISCS" | awk '
    $1 == "qdisc" && $2 == "htb" && $3 == "1:" { for (i=4; i<=NF; i++) if ($i == "root") root=1 }
    $1 == "qdisc" && $2 == "fq" && $3 == "100:" { for (i=4; i<NF; i++) if ($i == "parent" && $(i+1) == "1:10") leaf=1 }
    END { exit !(root && leaf) }
' && printf '%s\n' "$CLASSES" | awk '$1 == "class" && $2 == "htb" && $3 == "1:10" { found=1 } END { exit !found }'; then
    OWNED=1
fi
if [ "${1:-apply}" = remove ]; then
    [ "$OWNED" -eq 0 ] || "$TC" qdisc del dev "$DEV" root
    exit $?
fi
if [ "${1:-apply}" = status ]; then
    [ "$OWNED" -eq 1 ]
    exit $?
fi
ROOT_ACTION=add
case "$TYPE" in
    ""|mq|fq|fq_codel|noqueue|pfifo_fast) ROOT_ACTION=replace ;;
    htb) [ "$OWNED" -eq 1 ] || [ "$FORCE" -eq 1 ] || exit 1 ;;
    *) [ "$FORCE" -eq 1 ] || exit 1 ;;
esac
if [ "$OWNED" -eq 1 ] || { [ -n "$LINE" ] && [ "$ROOT_ACTION" != replace ]; }; then
    "$TC" qdisc del dev "$DEV" root 2>/dev/null || exit 1
fi
"$TC" qdisc "$ROOT_ACTION" dev "$DEV" root handle 1: htb default 10 && \
"$TC" class add dev "$DEV" parent 1: classid 1:10 htb rate "${RATE}mbit" ceil "${RATE}mbit" burst "${BURST_BYTES}b" cburst "${BURST_BYTES}b" quantum 1514 && \
"$TC" qdisc add dev "$DEV" parent 1:10 handle 100: fq limit 40960 flow_limit 8192 maxrate "${RATE}mbit" || exit 1
TOKEN=$("$TC" class show dev "$DEV" 2>/dev/null | awk '
    $1 == "class" && $2 == "htb" && $3 == "1:10" {
        for (i=1; i<NF; i++) if ($i == "rate") { print $(i+1); exit }
    }
')
ACTUAL=$(awk -v raw="$TOKEN" 'BEGIN {
    raw=tolower(raw)
    if (raw !~ /^[0-9]+([.][0-9]+)?(kbit|mbit|gbit|tbit|bit)$/) exit 1
    value=raw; sub(/(kbit|mbit|gbit|tbit|bit)$/, "", value)
    unit=raw; sub(/^[0-9]+([.][0-9]+)?/, "", unit)
    multiplier=1
    if (unit == "bit") multiplier=0.000001
    else if (unit == "kbit") multiplier=0.001
    else if (unit == "gbit") multiplier=1000
    else if (unit == "tbit") multiplier=1000000
    printf "%.6f", value*multiplier
}') || exit 1
awk -v actual="$ACTUAL" -v expected="$RATE" 'BEGIN {
    tolerance=expected*0.01; if (tolerance<1) tolerance=1
    delta=actual-expected; if (delta<0) delta=-delta
    exit !(delta<=tolerance)
}'
TC_HELPER_EOF
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 700 "$TMP" && mv "$TMP" "$TC_HELPER" || { rm -f "$TMP"; return 1; }

    if systemd_available; then
        TMP=$(mktemp "${SERVICE_TC}.tmp.XXXXXX") || return 1
        cat > "$TMP" << EOF
[Unit]
Description=Quench TC egress shaping
After=network-online.target
Wants=network-online.target
[Service]
Type=oneshot
ExecStart=${TC_HELPER} apply
ExecStop=${TC_HELPER} remove
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
        mv "$TMP" "$SERVICE_TC" || { rm -f "$TMP"; return 1; }
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        systemctl daemon-reload >/dev/null 2>&1 \
            && systemctl enable quench-tc-fq --quiet >/dev/null 2>&1 \
            && systemctl restart quench-tc-fq >/dev/null 2>&1 || {
                error "tc 已立即生效，但 systemd 持久化失败"
                return 1
            }
    elif command -v rc-service >/dev/null 2>&1 && command -v rc-update >/dev/null 2>&1; then
        bbr_write_init_script "$SERVICE_TC_INIT" "$TC_HELPER" openrc || return 1
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        rc-update add quench-tc-fq default >/dev/null 2>&1 \
            && rc-service quench-tc-fq restart >/dev/null 2>&1 || {
                error "tc 已立即生效，但 OpenRC 持久化失败"
                return 1
            }
    elif command -v update-rc.d >/dev/null 2>&1 && command -v service >/dev/null 2>&1; then
        bbr_write_init_script "$SERVICE_TC_INIT" "$TC_HELPER" sysv || return 1
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        update-rc.d quench-tc-fq defaults >/dev/null 2>&1 \
            && service quench-tc-fq restart >/dev/null 2>&1 || {
                error "tc 已立即生效，但 SysV 持久化失败"
                return 1
            }
    else
        error "tc 已立即生效，但未检测到支持的服务管理器，无法设置开机恢复"
        return 1
    fi
}

bbr_write_init_script() {
    local DEST="$1" HELPER="$2" MODE="$3" TMP
    TMP=$(mktemp "${DEST}.tmp.XXXXXX") || return 1
    if [ "$MODE" = openrc ]; then
        cat > "$TMP" << EOF
#!/sbin/openrc-run
description="Quench network tuning"
depend() { need net; }
start() { ebegin "Applying Quench network tuning"; ${HELPER} apply; eend \$?; }
stop() { ebegin "Stopping Quench network tuning"; ${HELPER} remove; eend \$?; }
status() { ${HELPER} status; }
EOF
    else
        cat > "$TMP" << EOF
#!/bin/sh
### BEGIN INIT INFO
# Provides:          $(basename "$DEST")
# Required-Start:    \$network
# Required-Stop:     \$network
# Default-Start:     2 3 4 5
# Default-Stop:      0 1 6
# Short-Description: Quench network tuning
### END INIT INFO
case "\${1:-start}" in
    start|restart) ${HELPER} apply ;;
    stop) ${HELPER} remove ;;
    status) ${HELPER} status ;;
    *) echo "Usage: \$0 {start|stop|restart|status}" >&2; exit 2 ;;
esac
EOF
    fi
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 755 "$TMP" && mv "$TMP" "$DEST" || { rm -f "$TMP"; return 1; }
}

bbr_apply_tc() {
    local RC
    txn_write_begin "设置 tc 出口整形" || return 1
    bbr_apply_tc_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_apply_tc_locked() {
    local RATE="$1" FORCE="${2:-0}" APPLY_RC WAS_MANAGED=0
    local DEV="${3:-}"; [ -n "$DEV" ] || DEV=$(default_iface)
    [ -z "$DEV" ] && { error "无法确定默认出口网卡"; return 1; }
    local TC_BIN
    TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
    [ -x "$TC_BIN" ] || { error "tc 命令不可用，请先安装 iproute2"; return 1; }

    # burst/cburst 按约 4ms 线速数据量计算，兼顾高速吞吐和整形精度。
    local BURST_KB
    BURST_KB=$(bbr_tc_burst_kb "$RATE") || return 1
    if bbr_tc_is_owned "$DEV" "$TC_BIN"; then
        WAS_MANAGED=1
    fi

    bbr_tc_apply_runtime "$DEV" "$RATE" "$BURST_KB" "$TC_BIN" "$FORCE"
    APPLY_RC=$?
    [ "$APPLY_RC" -eq 0 ] || return "$APPLY_RC"
    if ! bbr_tc_topology_matches "$DEV" "$TC_BIN" \
        || ! bbr_tc_rate_matches "$DEV" "$TC_BIN" "$RATE"; then
        error "tc 写入后回读不一致，未确认 ${RATE}Mbps 已生效"
        if [ "$WAS_MANAGED" -eq 1 ]; then
            bbr_tc_restore_owned || warn "原 tc 限速规则自动恢复失败"
        else
            "$TC_BIN" qdisc del dev "$DEV" root 2>/dev/null || true
            [ "$FORCE" != 1 ] || warn "强制接管前的外部 qdisc 无法通用恢复，请使用已保存的诊断快照重建"
        fi
        return 1
    fi
    bbr_tc_write_persistence "$DEV" "$RATE" "$BURST_KB" "$FORCE" || {
        error "tc 已立即生效，但持久化配置未完成"
        return 1
    }
    if ! bbr_tc_rate_matches "$DEV" "$TC_BIN" "$RATE"; then
        error "持久化服务重载后 HTB 速率回读不一致，请运行网络性能诊断"
        return 1
    fi
    info "tc 限速已应用并回读确认：${RATE}Mbps（htb 聚合整形 + fq pacing，burst $(bbr_tc_burst_bytes "$RATE" "$BURST_KB") 字节）✓"
    return 0
}

bbr_remove_tc() {
    local RC
    txn_write_begin "取消 tc 出口整形" || return 1
    bbr_remove_tc_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_remove_tc_locked() {
    local FORCE="${1:-0}" TC_BIN DEV FAILED=0 FOREIGN=0 REMOVED=0 QDISCS LINE TYPE SNAPSHOT=""
    TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
    DEV=$(bbr_state_value "$TC_STATE_FILE" DEV 2>/dev/null || true)
    if [ -n "${2:-}" ]; then
        [ -z "$DEV" ] || [ "$DEV" = "$2" ] || { error "已保存的整形属于另一网卡"; return 1; }
        DEV=$2
    fi
    [ -n "$DEV" ] || DEV=$(default_iface)
    if { [ -s "$TC_STATE_FILE" ] || [ -e "$TC_HELPER" ]; } && { [ ! -x "$TC_BIN" ] || [ -z "$DEV" ]; }; then
        error "无法检查实际网卡队列，已保留 tc 状态与配置"
        return 1
    fi
    if [ -x "$TC_BIN" ] && [ -n "$DEV" ]; then
        if bbr_tc_is_owned "$DEV" "$TC_BIN"; then
            if "$TC_BIN" qdisc del dev "$DEV" root 2>/dev/null; then REMOVED=1; else FAILED=1; fi
            if [ "$FAILED" = 0 ] && bbr_tc_topology_matches "$DEV" "$TC_BIN"; then
                error "删除命令返回成功，但 Quench HTB 仍在生效"
                FAILED=1
            fi
        else
            QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || {
                error "无法读取实际队列，已保留 tc 状态"
                return 1
            }
            LINE=$(bbr_tc_root_line "$QDISCS")
            TYPE=$(bbr_tc_qdisc_type "$LINE")
            if [ -n "$LINE" ] && ! bbr_tc_qdisc_safe_to_replace "$TYPE"; then
                if [ "$FORCE" = 1 ]; then
                    SNAPSHOT=$(bbr_tc_snapshot_foreign "$DEV" "$TC_BIN") || FAILED=1
                    if [ "$FAILED" -eq 0 ]; then
                        warn "已保存外部 tc 诊断快照：${SNAPSHOT}"
                        "$TC_BIN" qdisc del dev "$DEV" root 2>/dev/null || FAILED=1
                    fi
                else
                    FOREIGN=1
                fi
            fi
        fi
    fi
    [ "$FAILED" = 0 ] || { error "tc 队列删除失败，已保留状态与恢复材料"; return 1; }
    if systemd_available; then
        if [ -f "$SERVICE_TC" ]; then
            systemctl disable --now quench-tc-fq >/dev/null 2>&1 || {
                error "无法停用 tc 持久化服务；已保留配置，请先修复服务状态"
                return 1
            }
        fi
        rm -f "$SERVICE_TC" || FAILED=1
        systemctl daemon-reload >/dev/null 2>&1 || FAILED=1
    elif command -v rc-update >/dev/null 2>&1; then
        if [ -f "$SERVICE_TC_INIT" ]; then
            if ! rc-service quench-tc-fq stop >/dev/null 2>&1 \
                || ! rc-update del quench-tc-fq default >/dev/null 2>&1; then
                error "无法停用 tc OpenRC 服务，已保留配置"
                return 1
            fi
        fi
    elif command -v update-rc.d >/dev/null 2>&1; then
        if [ -f "$SERVICE_TC_INIT" ]; then
            if ! service quench-tc-fq stop >/dev/null 2>&1 \
                || ! update-rc.d -f quench-tc-fq remove >/dev/null 2>&1; then
                error "无法停用 tc SysV 服务，已保留配置"
                return 1
            fi
        fi
    fi
    if [ "$FAILED" -ne 0 ]; then
        error "取消 tc 限速时发生错误，状态文件已保留"
        return 1
    fi
    # 先停掉整形服务，再按当前默认 FQ 策略恢复不限速队列；不能改 TCP 算法。
    if [ "$FOREIGN" = 0 ] && { [ "$REMOVED" = 1 ] || [ -s "$TC_STATE_FILE" ]; } \
        && [ "$(sysctl -n net.core.default_qdisc 2>/dev/null)" = fq ]; then
        local FQ_RC=0
        bbr_fq_apply_interface "$DEV" "$TC_BIN" || FQ_RC=$?
        if [ "$FQ_RC" != 0 ]; then
            error "限速已移除，但 FQ 恢复未确认；保留状态文件供检查，未修改拥塞算法"
            return 1
        fi
        QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
        if ! bbr_fq_runtime_ready "$QDISCS" \
            || printf '%s\n' "$QDISCS" | grep -Eq ' maxrate [0-9]'; then
            error "实际队列仍有整形或未使用不限速 FQ；已保留状态供检查"
            return 1
        fi
    fi
    rm -f "$SERVICE_TC_INIT" "$TC_HELPER" "$TC_STATE_FILE" || return 1
    if [ "$FOREIGN" -eq 1 ]; then
        warn "本工具的 tc 持久化已取消，但外部 root qdisc ${TYPE:-未知} 仍在生效"
        return 2
    fi
    [ "$FORCE" != 1 ] || info "外部 root qdisc 已删除 ✓"
    info "已取消本工具管理的 tc 限速 ✓"
}

# ── 生成 sysctl 配置内容 ──────────────────────────────────
bbr_physical_memory_mb() {
    local MEM_KB
    MEM_KB=$(awk '/MemTotal:/ { print $2; exit }' /proc/meminfo 2>/dev/null)
    case "$MEM_KB" in
        ''|*[!0-9]*) echo 0 ;;
        *) echo $(( MEM_KB / 1024 )) ;;
    esac
}

bbr_effective_memory_mb() {
    local REQUESTED_MB="$1" ACTUAL_MB="${2:-}"
    [ -n "$ACTUAL_MB" ] || ACTUAL_MB=$(bbr_physical_memory_mb)
    case "$REQUESTED_MB" in ''|*[!0-9]*) return 1 ;; esac
    case "$ACTUAL_MB" in ''|*[!0-9]*) ACTUAL_MB=0 ;; esac
    if [ "$ACTUAL_MB" -gt 0 ] && [ "$REQUESTED_MB" -gt "$ACTUAL_MB" ]; then
        echo "$ACTUAL_MB"
    else
        echo "$REQUESTED_MB"
    fi
}

bbr_buffer_cap_bytes() {
    local MEM_MB="$1" ROLE="${2:-mixed}" DIVISOR CAP
    case "$MEM_MB" in ''|*[!0-9]*) return 1 ;; esac
    [ "$MEM_MB" -gt 0 ] || return 1
    case "$ROLE" in
        proxy|relay|line_landing|latency) DIVISOR=32 ;;
        bulk|throughput|landing|mixed|balanced|default) DIVISOR=16 ;;
        *) return 1 ;;
    esac
    CAP=$(( MEM_MB * 1048576 / DIVISOR ))
    [ "$CAP" -ge 4194304 ] || CAP=4194304
    [ "$CAP" -le 268435456 ] || CAP=268435456
    printf '%s\n' "$CAP"
}

bbr_conntrack_max_for_memory() {
    local MEM_MB="$1"
    if [ "$MEM_MB" -lt 1024 ]; then
        echo 131072
    elif [ "$MEM_MB" -lt 2048 ]; then
        echo 262144
    elif [ "$MEM_MB" -lt 4096 ]; then
        echo 524288
    else
        echo 1048576
    fi
}

bbr_generate_config() {
    local RMEM=$1 WMEM=$2 NOTSENT=$3 \
          PROFILE_NAME="${4:-default}" ENABLE_FORWARD="${5:-0}"
    local FASTOPEN UDP_RMEM
    FASTOPEN=$(bbr_tcp_fastopen_value)
    UDP_RMEM=$(bbr_capacity_floor net.ipv4.udp_rmem_min 16384)
    cat << EOF
# VPS Quench 网络性能调优配置 — 生成时间：$(date)
# 预设：${PROFILE_NAME}

# ── 缓冲区 ──
net.core.rmem_max = ${RMEM}
net.core.wmem_max = ${WMEM}
net.ipv4.tcp_rmem = 4096 131072 ${RMEM}
net.ipv4.tcp_wmem = 4096 16384 ${WMEM}
net.ipv4.tcp_notsent_lowat = ${NOTSENT}

# ── 连接质量 ──
net.ipv4.tcp_fastopen = ${FASTOPEN}
net.ipv4.tcp_mtu_probing = 1

# ── UDP 缓冲（QUIC / Hysteria2 / TUIC 代理）──
net.ipv4.udp_rmem_min = ${UDP_RMEM}
EOF

    # 场景预设的并发参数不依赖内核转发，用户态代理同样受益。
    case "$PROFILE_NAME" in
        relay|landing|line_landing)
            local SOMAX BACKLOG SYN_BACKLOG PORT_RANGE TW_BUCKETS FILE_MAX
            SOMAX=$(bbr_capacity_floor net.core.somaxconn 8192)
            BACKLOG=$(bbr_capacity_floor net.core.netdev_max_backlog 16384)
            SYN_BACKLOG=$(bbr_capacity_floor net.ipv4.tcp_max_syn_backlog 8192)
            PORT_RANGE=$(bbr_port_range_union 10000 65535)
            TW_BUCKETS=$(bbr_capacity_floor net.ipv4.tcp_max_tw_buckets 500000)
            FILE_MAX=$(bbr_capacity_floor fs.file-max 1048576)
            cat << EOF

# ── 代理并发 ──
net.core.somaxconn = ${SOMAX}
net.core.netdev_max_backlog = ${BACKLOG}
net.ipv4.tcp_max_syn_backlog = ${SYN_BACKLOG}
net.ipv4.ip_local_port_range = ${PORT_RANGE}
net.ipv4.tcp_max_tw_buckets = ${TW_BUCKETS}
fs.file-max = ${FILE_MAX}
EOF
            ;;
    esac

    if [ "$ENABLE_FORWARD" = 1 ]; then
        local IPV6_IFACE
        IPV6_IFACE=$(bbr_default_ipv6_iface)
        cat << EOF

# ── 内核路由 / NAT ──
net.ipv6.conf.default.accept_ra = 2
net.ipv4.ip_forward = 1
net.ipv6.conf.all.forwarding = 1
EOF
        if [ -n "$IPV6_IFACE" ]; then
            cat << EOF
net.ipv6.conf.${IPV6_IFACE}.accept_ra = 2
EOF
        fi
    fi

    if [ "$ENABLE_FORWARD" = 1 ]; then
        local MEM_MB CONNTRACK_MAX
        MEM_MB=$(bbr_physical_memory_mb)
        CONNTRACK_MAX=$(bbr_conntrack_max_for_memory "$MEM_MB")
        CONNTRACK_MAX=$(bbr_capacity_floor net.netfilter.nf_conntrack_max "$CONNTRACK_MAX")
        cat << EOF

# ── conntrack（按物理内存分档）──
net.netfilter.nf_conntrack_max = ${CONNTRACK_MAX}
net.netfilter.nf_conntrack_tcp_timeout_established = 7200
net.netfilter.nf_conntrack_tcp_timeout_time_wait = 30
EOF
    fi
}

# ── 确认并应用参数 ────────────────────────────────────────
bbr_preflight() {
    ensure_sysctl || return 1
    if ! has_sysctl_write; then
        error "当前容器无 sysctl 写入权限，无法应用配置"
        echo -e "  ${DIM}需要宿主机开启 privileged 模式或 sysctl 白名单${NC}"
        return 1
    fi
}

bbr_core_preflight() {
    bbr_preflight || return 1
    bbr_check_kernel || return 1
    if ! modprobe sch_fq >/dev/null 2>&1 \
        && ! sysctl -n net.core.default_qdisc 2>/dev/null | grep -qw fq; then
        if bbr_kernel_at_least 4 20; then
            warn "未能预加载 sch_fq；现代内核的 BBR 仍可使用内部 pacing，fq 将按实际支持情况应用"
        else
            error "内核低于 4.20 且 sch_fq 不可用，无法安全启用 BBR pacing"
            return 1
        fi
    fi
}

# 基础模式不创建 HTB、不写 maxrate，也不接管任何显式命名的外部队列。
# mq 必须保留多队列结构；这里只允许整体刷新内核自动创建（handle 0）的默认树。
bbr_fq_runtime_ready() {
    local QDISCS="$1" ROOT TYPE HANDLE LEAVES
    ROOT=$(bbr_tc_root_line "$QDISCS")
    TYPE=$(bbr_tc_qdisc_type "$ROOT")
    case "$TYPE" in
        fq) [[ " $ROOT " != *" nopacing "* ]] ;;
        mq)
            HANDLE=$(bbr_tc_qdisc_handle "$ROOT")
            LEAVES=$(bbr_calibration_mq_leaves "$QDISCS" "${HANDLE%:}")
            [ -n "$LEAVES" ] || return 1
            ! printf '%s\n' "$LEAVES" | grep -qv '|fq$' || return 1
            ! printf '%s\n' "$QDISCS" | grep -qw nopacing
            ;;
        *) return 1 ;;
    esac
}

bbr_fq_default_tree() {
    local QDISCS="$1" ROOT TYPE HANDLE
    ROOT=$(bbr_tc_root_line "$QDISCS")
    TYPE=$(bbr_tc_qdisc_type "$ROOT")
    HANDLE=$(bbr_tc_qdisc_handle "$ROOT")
    [ "$HANDLE" = 0: ] || return 1
    case "$TYPE" in
        fq_codel|pfifo_fast|noqueue)
            # 带子树的情况不属于可直接替换的默认 root。
            ! printf '%s\n' "$QDISCS" | grep -q ' parent '
            ;;
        mq)
            printf '%s\n' "$QDISCS" | awk '
                $1=="qdisc" && / parent / {
                    n++
                    if ($3!="0:" || ($2!="fq" && $2!="fq_codel" && $2!="pfifo_fast")) bad=1
                    if (/ maxrate | nopacing /) bad=1
                }
                END { exit !(n && !bad) }
            '
            ;;
        *) return 1 ;;
    esac
}

# 返回 2 表示按设计保留外部队列，不声称已完成 FQ 配置；1 表示应用/回读失败。
bbr_fq_apply_interface() {
    local DEV="$1" TC_BIN="$2" QDISCS ROOT TYPE FILTERS SNAPSHOT CURRENT
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
    if bbr_fq_runtime_ready "$QDISCS"; then
        info "${DEV} 已使用 FQ pacing，原队列参数与限速保持不变"
        return 0
    fi
    if bbr_tc_is_owned "$DEV" "$TC_BIN"; then
        if printf '%s\n' "$QDISCS" | grep -qw nopacing; then
            warn "${DEV} 的 Quench 整形叶子关闭了 pacing；规则已保留，请在 tc 菜单显式修复"
            return 2
        fi
        info "${DEV} 已有 Quench HTB＋FQ，保留现有速率，不重新应用保存值"
        return 0
    fi
    ROOT=$(bbr_tc_root_line "$QDISCS")
    TYPE=$(bbr_tc_qdisc_type "$ROOT")
    if ! bbr_fq_default_tree "$QDISCS"; then
        warn "${DEV} 的 ${TYPE:-未知} 队列非可安全刷新的内核默认树；保留全部 tc 规则，FQ 由原管理工具负责"
        return 2
    fi
    FILTERS=$("$TC_BIN" filter show dev "$DEV" root 2>/dev/null) || return 1
    if [ -n "$FILTERS" ]; then
        warn "${DEV} 已有 root filter，未修改队列"
        return 2
    fi
    SNAPSHOT=$(bbr_tc_snapshot_foreign "$DEV" "$TC_BIN") || return 1
    # 拒绝在读取/用户确认期间出现的新队列，不能覆盖外部刚设置的限速。
    CURRENT=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
    [ "$CURRENT" = "$QDISCS" ] || { error "${DEV} 队列已改变，请重新检查后操作"; return 1; }
    FILTERS=$("$TC_BIN" filter show dev "$DEV" root 2>/dev/null) || return 1
    [ -z "$FILTERS" ] || { warn "${DEV} 出现新的 filter，未修改队列"; return 2; }
    if [ "$TYPE" = mq ]; then
        # default_qdisc 已为 fq，重建默认 mq 会为各发送队列创建 fq 叶子。
        [ "$(sysctl -n net.core.default_qdisc 2>/dev/null)" = fq ] || return 1
        "$TC_BIN" qdisc replace dev "$DEV" root handle 7ffe: mq || return 1
    else
        "$TC_BIN" qdisc replace dev "$DEV" root handle 7ffd: fq || return 1
    fi
    CURRENT=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
    bbr_fq_runtime_ready "$CURRENT" || {
        error "${DEV} 实际 FQ 队列未通过回读；修改前诊断记录：$SNAPSHOT"
        return 1
    }
    info "${DEV} 已应用不限速 FQ；未创建 HTB 或带宽上限"
}

bbr_enable_core() {
    print_header "基础 BBR＋FQ（不设置限速）"
    confirm_change_preview "启用基础 BBR＋FQ" \
        "只设置 TCP 拥塞算法与默认 FQ；不修改缓冲区、转发和 initcwnd" \
        "对默认出口的内核默认队列应用 FQ；已有限速/自定义队列保持不变" \
        "已有调优参数继续保留；这不是恢复出厂参数，也不会恢复保存的 tc 速率" || return 0
    local RC
    txn_write_begin "启用基础 BBR＋FQ" || return 1
    bbr_enable_core_locked
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_enable_core_locked() {
    local TC_BIN DEV DEVS RC FAILED=0 PRESERVED=0
    bbr_core_preflight || return 1
    TC_BIN=$(command -v tc 2>/dev/null || true)
    [ -n "$TC_BIN" ] && [ -x "$TC_BIN" ] || { error "需要 tc 来检查实际队列，请先安装 iproute2"; return 1; }
    DEVS=$({ default_iface; bbr_default_ipv6_iface; } | awk 'NF && !seen[$0]++')
    [ -n "$DEVS" ] || { error "无法确定默认出口网卡"; return 1; }
    bbr_apply_sysctl $'net.core.default_qdisc = fq\nnet.ipv4.tcp_congestion_control = bbr' core || return 1
    while IFS= read -r DEV; do
        if ! printf '%s\n' "$DEV" | grep -qE '^[[:alnum:]_.-]{1,15}$'; then
            FAILED=1; continue
        fi
        RC=0
        bbr_fq_apply_interface "$DEV" "$TC_BIN" || RC=$?
        case "$RC" in 0) : ;; 2) PRESERVED=1 ;; *) FAILED=1 ;; esac
    done <<< "$DEVS"
    if [ "$FAILED" != 0 ]; then
        error "BBR 与默认 FQ 已保存，但实际队列未全部应用成功；请检查网络性能诊断，未自动接管外部规则"
        return 1
    fi
    if [ "$PRESERVED" = 1 ]; then
        warn "BBR 已启用、默认 FQ 已保存；外部队列已保留，不能确认所有出口均使用 FQ"
    else
        info "BBR＋FQ 已启用并回读确认；未新增/修改限速或额外调优参数 ✓"
    fi
    info "拥塞算法作用于新建 TCP 连接；默认 FQ 随 sysctl 持久化，外部网络管理器仍可设置自己的队列"
}

# ── 检测常见代理 service 的 LimitNOFILE，偏低则提示写 drop-in ──
# fs.file-max 只是系统总上限，单进程 fd 上限由 systemd 的 LimitNOFILE 决定。
bbr_check_limitnofile() {
    command -v systemctl >/dev/null 2>&1 || return 0   # 非 systemd 跳过
    local SVCS="xray sing-box hysteria hysteria-server tuic v2ray trojan trojan-go mihomo clash"
    local svc found=0
    for svc in $SVCS; do
        systemctl list-unit-files 2>/dev/null | grep -q "^${svc}\.service" || continue
        found=1
        local CUR
        CUR=$(systemctl show -p LimitNOFILE --value "${svc}.service" 2>/dev/null)
        # 默认值通常为 1024 / 524288；低于 1048576 视为偏低
        if [ -n "$CUR" ] && [ "$CUR" -lt 1048576 ] 2>/dev/null; then
            echo ""
            warn "检测到代理服务 ${svc}.service 的 LimitNOFILE=${CUR} 偏低"
            echo -e "  ${DIM}fs.file-max 已抬高，但单进程 fd 上限受 systemd LimitNOFILE 限制${NC}"
            ui_read_yes_no DOLN "  是否为 ${svc} 写入 LimitNOFILE=1048576 的 drop-in？(y/N，默认N): " n || return 1
            [ -z "$DOLN" ] && DOLN="n"
            if echo "$DOLN" | grep -qiE '^y(es)?$'; then
                local DROPDIR="/etc/systemd/system/${svc}.service.d"
                mkdir -p "$DROPDIR" 2>/dev/null
                printf '[Service]\nLimitNOFILE=1048576\n' > "${DROPDIR}/99-nofile.conf"
                systemctl daemon-reload 2>/dev/null
                info "已写入 ${DROPDIR}/99-nofile.conf，重启 ${svc} 后生效：systemctl restart ${svc}"
            fi
        fi
    done
    [ "$found" -eq 0 ] && return 0
}

bbr_kernel_forwarding_confirm() {
    local ANSWER
    ui_read_yes_no ANSWER "  是否启用内核 IPv4/IPv6 转发？仅路由或 NAT 需要 (y/N，默认N): " n || return 1
    [ -z "$ANSWER" ] && ANSWER="n"
    echo "$ANSWER" | grep -qiE '^y(es)?$'
}

bbr_confirm_apply() {
    local RMEM=$1 WMEM=$2 NOTSENT=$3 \
          LABEL_MODE=$4 LABEL_BUF=$5 PROFILE_NAME="${6:-default}" ENABLE_FORWARD=0

    bbr_preflight || return 1
    case "$PROFILE_NAME" in
        relay|landing|line_landing)
            echo ""
            bbr_kernel_forwarding_confirm && ENABLE_FORWARD=1
            ;;
    esac

    echo ""
    echo -e "  ${YELLOW}── 配置摘要 ──────────────────────────────${NC}"
    echo -e "  模式         : ${BOLD}$LABEL_MODE${NC}"
    echo -e "  缓冲区       : ${BOLD}${LABEL_BUF}MB${NC}  (rmem/wmem max)"
    echo -e "  TCP min/default  : ${BOLD}接收 4KB/128KB · 发送 4KB/16KB${NC}"
    echo -e "  全局 TCP 内存    : ${BOLD}由内核自动管理${NC}"
    case "$PROFILE_NAME" in
        relay|landing|line_landing)
            [ "$ENABLE_FORWARD" = 1 ] \
                && echo -e "  内核转发     : ${BOLD}启用${NC}" \
                || echo -e "  内核转发     : ${BOLD}不修改${NC}"
            ;;
    esac
    echo -e "  ${YELLOW}──────────────────────────────────────────${NC}"
    echo ""

    # 先提示备份（默认Y）
    if [ -f "$SYSCTL_FILE" ]; then
        ui_read_yes_no DO_BAK "  备份当前 sysctl 配置？(Y/n，默认Y): " y || return 1
        [ -z "$DO_BAK" ] && DO_BAK="y"
        if echo "$DO_BAK" | grep -qiE '^y(es)?$' && ! bbr_backup_sysctl; then
            error "无法安全备份，已取消应用"
            return 1
        fi
        echo ""
    fi
    ui_read_yes_no CONFIRM "  确认应用以上配置？(Y/n，默认Y): " y || return 1
    [ -z "${CONFIRM}" ] && CONFIRM="y"
    if ! echo "${CONFIRM}" | grep -qiE '^y(es)?$'; then warn "已取消"; return; fi

    [ "$ENABLE_FORWARD" != 1 ] \
        || ensure_conntrack_module \
        || warn "无法预加载 nf_conntrack，将按内核实际支持情况应用"
    local CONFIG
    CONFIG=$(bbr_generate_config "$RMEM" "$WMEM" "$NOTSENT" "$PROFILE_NAME" "$ENABLE_FORWARD")
    bbr_apply_sysctl "$CONFIG" tuning || {
        error "网络性能调优配置应用失败"
        return 1
    }
    # 场景预设（转发机）额外检测代理 service 的 fd 上限
    case "$PROFILE_NAME" in
        relay|landing|line_landing) bbr_check_limitnofile ;;
    esac
    echo ""
    info "网络性能调优配置完成 ✓"
    info "拥塞算法、FQ 与 tc 限速均未改动；如需启用，请使用各自独立入口"
    return 0
}

# ── 自动计算模式：根据 BDP 推导缓冲区 ───────────────────
bbr_bdp_mb() {
    awk -v bw="$1" -v lat="$2" 'BEGIN { printf "%.2f", bw * lat / 8000 }'
}


bbr_buffer_target_bytes() {
    local BW_MBPS="$1" LAT_MS="$2" TARGET
    case "$BW_MBPS:$LAT_MS" in *[!0-9:]*) return 1 ;; esac
    [ "$BW_MBPS" -gt 0 ] && [ "$LAT_MS" -gt 0 ] || return 1
    # 精确目标：2 × BDP + 2MiB 余量，再向上对齐到 64KiB。
    TARGET=$(( BW_MBPS * LAT_MS * 250 + 2097152 ))
    TARGET=$(( (TARGET + 65535) / 65536 * 65536 ))
    printf '%s\n' "$TARGET"
}

bbr_auto_calc() {
    local MEM_MB=$1 LAT_MS=$2 BW_MBPS=$3 MEM_LBL=$4 LAT_LBL=$5 BW_LBL=$6
    local ACTUAL_MEM_MB EFFECTIVE_MEM_MB
    ACTUAL_MEM_MB=$(bbr_physical_memory_mb)
    EFFECTIVE_MEM_MB=$(bbr_effective_memory_mb "$MEM_MB" "$ACTUAL_MEM_MB") || return 1
    if [ "$EFFECTIVE_MEM_MB" -lt "$MEM_MB" ]; then
        warn "所选内存 ${MEM_MB}MB 超过实际内存 ${ACTUAL_MEM_MB}MB，按实际内存计算"
        MEM_LBL="${MEM_LBL}，按实际 ${ACTUAL_MEM_MB}MB"
    fi
    MEM_MB=$EFFECTIVE_MEM_MB

    local BDP_MB TARGET_BYTES
    BDP_MB=$(bbr_bdp_mb "$BW_MBPS" "$LAT_MS")
    TARGET_BYTES=$(bbr_buffer_target_bytes "$BW_MBPS" "$LAT_MS") || return 1

    local RMEM WMEM NOTSENT
    RMEM=$TARGET_BYTES
    WMEM=$RMEM

    local BUFFER_CAP
    BUFFER_CAP=$(bbr_buffer_cap_bytes "$MEM_MB" mixed) || return 1
    if [ "$RMEM" -gt "$BUFFER_CAP" ]; then
        warn "精确 BDP 目标 $(( (RMEM + 1048575) / 1048576 ))MB 超过当前场景内存预算，自动降级"
        RMEM=$BUFFER_CAP
        WMEM=$BUFFER_CAP
    fi
    if [ "$RMEM" -le 16777216 ]; then NOTSENT=131072
    elif [ "$RMEM" -le 67108864 ]; then NOTSENT=262144
    else NOTSENT=524288
    fi

    local BUF_MB=$(( (RMEM + 1048575) / 1048576 ))
    echo ""
    echo -e "  BDP 估算：${BOLD}${BDP_MB}MB${NC}  →  2×BDP+2MiB：${BOLD}$(( (TARGET_BYTES + 1048575) / 1048576 ))MB${NC}"
    echo -e "  实际采用：${BOLD}${BUF_MB}MB${NC}  ${DIM}受内存预算与 256MB 绝对上限约束${NC}"
    echo -e "  内存：${MEM_LBL}  延迟：${LAT_LBL}  带宽：${BW_LBL}"

    bbr_confirm_apply "$RMEM" "$WMEM" "$NOTSENT" \
        "自动计算（${MEM_LBL} / ${LAT_LBL} / ${BW_LBL}）" "$BUF_MB"
}

# ── 手动选择缓冲区模式 ────────────────────────────────────
# ── 自动模式：带宽子菜单 ─────────────────────────────────
bbr_menu_bandwidth() {
    local MEM_MB=$1 LAT_MS=$2 MEM_LBL=$3 LAT_LBL=$4
    print_header "手填 BDP 计算 — 选择带宽（不测速）"
    echo -e "  内存：${BOLD}${MEM_LBL}${NC}  延迟：${BOLD}${LAT_LBL}${NC}"
    echo ""
    menu_pair "1" "100 Mbps" "2" "200 Mbps"
    menu_pair "3" "500 Mbps" "4" "1 Gbps"
    menu_pair "5" "2 Gbps" "6" "5 Gbps"
    menu_item "7" "10 Gbps"
    menu_item "c" "自定义带宽  ${DIM}如 400、600M、1.5G${NC}"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    echo ""
    read -rp "$(ui_prompt '选择带宽 [0-7/c]: ')" CH
    case "$CH" in
        1) bbr_auto_calc "$MEM_MB" "$LAT_MS" 100   "$MEM_LBL" "$LAT_LBL" "100Mbps" ;;
        2) bbr_auto_calc "$MEM_MB" "$LAT_MS" 200   "$MEM_LBL" "$LAT_LBL" "200Mbps" ;;
        3) bbr_auto_calc "$MEM_MB" "$LAT_MS" 500   "$MEM_LBL" "$LAT_LBL" "500Mbps" ;;
        4) bbr_auto_calc "$MEM_MB" "$LAT_MS" 1000  "$MEM_LBL" "$LAT_LBL" "1Gbps" ;;
        5) bbr_auto_calc "$MEM_MB" "$LAT_MS" 2000  "$MEM_LBL" "$LAT_LBL" "2Gbps" ;;
        6) bbr_auto_calc "$MEM_MB" "$LAT_MS" 5000  "$MEM_LBL" "$LAT_LBL" "5Gbps" ;;
        7) bbr_auto_calc "$MEM_MB" "$LAT_MS" 10000 "$MEM_LBL" "$LAT_LBL" "10Gbps" ;;
        c|C)
            local INPUT CUSTOM_BW
            read -rp "  输入带宽（默认 Mbps，可用 M/G）: " INPUT
            CUSTOM_BW=$(bbr_parse_bandwidth_mbps "$INPUT") \
                || { error "无效带宽；示例：400、600M、1.5G"; return 1; }
            bbr_auto_calc "$MEM_MB" "$LAT_MS" "$CUSTOM_BW" "$MEM_LBL" "$LAT_LBL" "${CUSTOM_BW}Mbps"
            ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项" ;;
    esac
}

# ── 自动模式：延迟子菜单 ─────────────────────────────────
bbr_menu_latency() {
    local MEM_MB=$1 MEM_LBL=$2
    print_header "手填 BDP 计算 — 选择业务 RTT（不测速）"
    echo -e "  内存：${BOLD}${MEM_LBL}${NC}"
    echo ""
    menu_item "1" "100ms 以内  ${DIM}国内 / 亚洲${NC}"
    menu_item "2" "100-200ms  ${DIM}跨国线路${NC}"
    menu_item "3" "200ms 以上  ${DIM}跨洲长距离${NC}"
    menu_item "4" "自定义目标 RTT  ${DIM}1-2000ms${NC}"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    echo ""
    read -rp "$(ui_prompt '选择延迟 [0-4]: ')" CH
    case "$CH" in
        1) bbr_menu_bandwidth "$MEM_MB" 50  "$MEM_LBL" "100ms以内" ;;
        2) bbr_menu_bandwidth "$MEM_MB" 150 "$MEM_LBL" "100-200ms" ;;
        3) bbr_menu_bandwidth "$MEM_MB" 250 "$MEM_LBL" "200ms以上" ;;
        4)
            local CUSTOM_RTT
            read -rp "  输入目标 RTT（ms，1-2000）: " CUSTOM_RTT
            printf '%s\n' "$CUSTOM_RTT" | grep -qE '^[0-9]+$' \
                && [ "$CUSTOM_RTT" -ge 1 ] && [ "$CUSTOM_RTT" -le 2000 ] \
                || { error "RTT 必须是 1-2000 的整数"; return 1; }
            bbr_menu_bandwidth "$MEM_MB" "$CUSTOM_RTT" "$MEM_LBL" "${CUSTOM_RTT}ms"
            ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项" ;;
    esac
}

# ── 自动模式：内存子菜单 ─────────────────────────────────
bbr_menu_auto() {
    # 自动检测系统内存并标注推荐档位
    local SYS_MEM_MB
    SYS_MEM_MB=$(bbr_physical_memory_mb)

    print_header "手填 BDP 计算 — 内存预算（高级，不测速）"
    echo -e "  系统检测内存：${BOLD}${SYS_MEM_MB}MB${NC}"
    echo ""
    menu_pair "1" "512 MB" "2" "1 GB"
    menu_pair "3" "2 GB" "4" "4 GB"
    menu_pair "5" "8 GB" "6" "16 GB+"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    echo ""
    read -rp "$(ui_prompt '选择内存 [0-6]: ')" CH
    local SELECTED_MB SELECTED_LABEL EFFECTIVE_MB
    case "$CH" in
        1) SELECTED_MB=512;   SELECTED_LABEL="512MB" ;;
        2) SELECTED_MB=1024;  SELECTED_LABEL="1GB" ;;
        3) SELECTED_MB=2048;  SELECTED_LABEL="2GB" ;;
        4) SELECTED_MB=4096;  SELECTED_LABEL="4GB" ;;
        5) SELECTED_MB=8192;  SELECTED_LABEL="8GB" ;;
        6) SELECTED_MB=16384; SELECTED_LABEL="16GB+" ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return ;;
    esac
    EFFECTIVE_MB=$(bbr_effective_memory_mb "$SELECTED_MB" "$SYS_MEM_MB") || return 1
    if [ "$EFFECTIVE_MB" -lt "$SELECTED_MB" ]; then
        warn "所选内存 ${SELECTED_LABEL} 超过实际内存 ${SYS_MEM_MB}MB，后续按实际内存计算"
        SELECTED_LABEL="${SELECTED_LABEL}（实际 ${SYS_MEM_MB}MB）"
    fi
    bbr_menu_latency "$EFFECTIVE_MB" "$SELECTED_LABEL"
}

# ── 手动模式：内存子菜单 ─────────────────────────────────
bbr_menu_manual() {
    # 自动检测系统内存
    local MEM_MB
    MEM_MB=$(bbr_physical_memory_mb)
    [ "$MEM_MB" -gt 0 ] || { error "无法读取物理内存"; return 1; }

    # ── 第一层：选择用途 ──
    print_header "BBR 手动配置 — 选择用途"
    echo -e "  检测到系统内存：${BOLD}${MEM_MB}MB${NC}"
    echo ""
    menu_div
    echo -e "  ${BOLD}请选择 VPS 用途（决定并发与队列参数）${NC}"
    echo ""
    menu_item "1" "中转机  ${DIM}双向转发 / 大并发${NC}"
    menu_item "2" "落地机  ${DIM}跨境上行 / 大缓冲${NC}"
    menu_item "3" "线路落地机  ${DIM}低延迟优先${NC}"
    menu_item "4" "通用建站 / 混合服务  ${DIM}网站 / API / SSH${NC}"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    menu_div
    echo ""
    read -rp "$(ui_prompt '选择用途 [0-4]: ')" SCENE
    local PROFILE SCENE_LABEL
    case "$SCENE" in
        1) PROFILE="relay";        SCENE_LABEL="中转机" ;;
        2) PROFILE="landing";      SCENE_LABEL="落地机" ;;
        3) PROFILE="line_landing"; SCENE_LABEL="线路落地机" ;;
        4) PROFILE="default";      SCENE_LABEL="通用建站 / 混合服务" ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return ;;
    esac

    # ── 第二层：根据场景给出推荐档位提示 + 缓冲区选择 ──
    local RECOMMEND
    case "$PROFILE" in
        relay)
            if   [ "$MEM_MB" -le 512 ];  then RECOMMEND="推荐 2 (16MB)"
            elif [ "$MEM_MB" -le 1024 ]; then RECOMMEND="推荐 4 (32MB)"
            elif [ "$MEM_MB" -le 2048 ]; then RECOMMEND="推荐 6 (64MB)"
            elif [ "$MEM_MB" -le 4096 ]; then RECOMMEND="推荐 7 (128MB)"
            else                              RECOMMEND="推荐 8 (256MB，上限)"
            fi ;;
        landing)
            if   [ "$MEM_MB" -le 512 ];  then RECOMMEND="推荐 4 (32MB)"
            elif [ "$MEM_MB" -le 1024 ]; then RECOMMEND="推荐 6 (64MB)"
            elif [ "$MEM_MB" -le 2048 ]; then RECOMMEND="推荐 7 (128MB)"
            else                              RECOMMEND="推荐 8 (256MB，上限)"
            fi ;;
        line_landing)
            if   [ "$MEM_MB" -le 512 ];  then RECOMMEND="推荐 2 (16MB)"
            elif [ "$MEM_MB" -le 1024 ]; then RECOMMEND="推荐 4 (32MB)"
            elif [ "$MEM_MB" -le 2048 ]; then RECOMMEND="推荐 6 (64MB)"
            elif [ "$MEM_MB" -le 4096 ]; then RECOMMEND="推荐 7 (128MB)"
            else                              RECOMMEND="推荐 8 (256MB，上限)"
            fi ;;
        default)
            if   [ "$MEM_MB" -le 512 ];  then RECOMMEND="推荐 4 (32MB)"
            elif [ "$MEM_MB" -le 1024 ]; then RECOMMEND="推荐 6 (64MB)"
            elif [ "$MEM_MB" -le 2048 ]; then RECOMMEND="推荐 7 (128MB)"
            else                              RECOMMEND="推荐 8 (256MB，上限)"
            fi ;;
    esac

    print_header "BBR 手动配置 — ${SCENE_LABEL} · 选择缓冲区"
    echo -e "  场景：${BOLD}${SCENE_LABEL}${NC}    内存：${BOLD}${MEM_MB}MB${NC}"
    echo -e "  ${YELLOW}${RECOMMEND}${NC}"
    echo ""
    menu_div
    menu_pair "1" "12 MB · 低带宽" "2" "16 MB · 小内存"
    menu_pair "3" "20 MB · 中低带宽" "4" "32 MB · 跨境推荐"
    menu_pair "5" "40 MB · 1G" "6" "64 MB · 1G+"
    menu_pair "7" "128 MB · 2G" "8" "256 MB · 5G"
    menu_pair "9" "512 MB · 10G" "10" "1024 MB · 极限"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    menu_div
    echo ""
    read -rp "$(ui_prompt '选择缓冲区 [0-10]: ')" CH

    local RMEM WMEM BUF_LBL
    case "$CH" in
        1)  RMEM=12582912;   BUF_LBL=12   ;;
        2)  RMEM=16777216;   BUF_LBL=16   ;;
        3)  RMEM=20971520;   BUF_LBL=20   ;;
        4)  RMEM=33554432;   BUF_LBL=32   ;;
        5)  RMEM=41943040;   BUF_LBL=40   ;;
        6)  RMEM=67108864;   BUF_LBL=64   ;;
        7)  RMEM=134217728;  BUF_LBL=128  ;;
        8)  RMEM=268435456;  BUF_LBL=256  ;;
        9)  RMEM=536870912;  BUF_LBL=512  ;;
        10) RMEM=1073741824; BUF_LBL=1024 ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return ;;
    esac
    WMEM=$RMEM

    local BUFFER_CAP
    BUFFER_CAP=$(bbr_buffer_cap_bytes "$MEM_MB" "$PROFILE") || return 1
    if [ "$RMEM" -gt "$BUFFER_CAP" ]; then
        warn "缓冲区 ${BUF_LBL}MB 超过 ${SCENE_LABEL} 的建议内存预算，高并发时可能造成内存压力"
        ui_read_yes_no GO "  是否继续？(y/N，默认N): " n || return 1
        [ -z "$GO" ] && GO="n"
        echo "$GO" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
    fi

    # ── 根据场景调整待发送队列 ──
    local NOTSENT
    case "$PROFILE" in
        relay)
            # 中转机：NOTSENT 小（降低单连接延迟）
            NOTSENT=262144
            ;;
        landing)
            # 落地机：NOTSENT 大（高吞吐）
            NOTSENT=2097152
            ;;
        line_landing)
            # 线路落地机：NOTSENT 极小（响应优先）
            NOTSENT=131072
            ;;
        default)
            # 通用：跟着缓冲区档位走
            if   [ "$BUF_LBL" -le 32 ];  then NOTSENT=262144
            elif [ "$BUF_LBL" -le 64 ];  then NOTSENT=524288
            elif [ "$BUF_LBL" -le 256 ]; then NOTSENT=1048576
            else                              NOTSENT=2097152
            fi ;;
    esac

    bbr_confirm_apply "$RMEM" "$WMEM" "$NOTSENT" \
        "${SCENE_LABEL}（内存 ${MEM_MB}MB）" "$BUF_LBL" "$PROFILE"
}

# ── 线路容量与 policer 拐点实测 ──────────────────────────
BBR_CAL_QDISC_MODE=""
BBR_CAL_QDISC_TYPE=""
BBR_CAL_QDISC_HANDLE=""
BBR_CAL_QDISC_LEAVES=""
BBR_CAL_DEV=""
BBR_CAL_TC_BIN=""
BBR_CAL_IPERF_PID=""
BBR_CAL_TEMP_FILE=""
# 固定 fd 7，编号见 core.sh 的 fd 分配表（exec {VAR}> 在 bash 3.2 下不可用）。
BBR_CAL_LOCK_HELD=0
BBR_CAL_LOCK_MODE=""
BBR_CAL_SENDER=""
BBR_CAL_RECEIVER=""
BBR_CAL_RETRANS=""
BBR_CAL_LOSS=""
BBR_CAL_TRAFFIC_RX0=""
BBR_CAL_TRAFFIC_TX0=""

bbr_calibration_host_valid() {
    local HOST="$1"
    [ -n "$HOST" ] && [ "${#HOST}" -le 253 ] || return 1
    [[ "$HOST" =~ ^[A-Za-z0-9][A-Za-z0-9._:-]*$ ]] || return 1
    [[ "$HOST" != *..* ]] || return 1
}

bbr_calibration_port_valid() {
    case "$1" in ''|*[!0-9]*) return 1 ;; esac
    [ "$1" -ge 1 ] && [ "$1" -le 65535 ]
}

bbr_calibration_margin() {
    local RATE="$1"
    case "$RATE" in ''|*[!0-9]*) return 1 ;; esac
    if [ "$RATE" -le 30 ]; then echo 1
    elif [ "$RATE" -le 60 ]; then echo 2
    elif [ "$RATE" -le 100 ]; then echo 5
    elif [ "$RATE" -le 300 ]; then echo 10
    elif [ "$RATE" -le 600 ]; then echo 15
    elif [ "$RATE" -le 1000 ]; then echo 25
    else echo 40; fi
}

bbr_calibration_estimate_gb() {
    local NOMINAL="$1" DURATION="$2"
    awk -v rate="$NOMINAL" -v duration="$DURATION" 'BEGIN {
        # 上限按 25 个样本、最高 2 倍标称速率估算，覆盖基线、复测、控制点和细扫。
        printf "%.1f\n", rate * 2 * duration * 25 / 8000
    }'
}

bbr_calibration_loss_pct() {
    local RETRANS="$1" SENDER="$2" DURATION="$3"
    awk -v retrans="$RETRANS" -v sender="$SENDER" -v duration="$DURATION" 'BEGIN {
        packets = sender * 1000000 * duration / 8 / 1448
        if (packets < 1) packets = 1
        printf "%.4f\n", retrans * 100 / packets
    }'
}

bbr_calibration_is_spike() {
    local LOSS="$1" BASELINE="${2:-0}" THRESHOLD="${3:-0.1}"
    awk -v loss="$LOSS" -v baseline="$BASELINE" -v threshold="$THRESHOLD" 'BEGIN {
        need = threshold
        if (baseline > 0 && baseline * 5 > need) need = baseline * 5
        if (need > 1) need = 1
        exit !(loss > need)
    }'
}

bbr_calibration_parse_iperf() {
    local FILE="$1" STREAMS="$2"
    awk -v streams="$STREAMS" '
        / sender$/ {
            if (streams > 1 && $0 !~ /\[SUM\]/) next
            rate=""; retrans=""
            for (i=1; i<NF; i++) if ($(i+1) == "Mbits/sec") { rate=$i; break }
            if (NF >= 2) retrans=$(NF-1)
            if (rate ~ /^[0-9]+([.][0-9]+)?$/ && retrans ~ /^[0-9]+$/) {
                sender=rate; retr=retrans
            }
        }
        / receiver$/ {
            if (streams > 1 && $0 !~ /\[SUM\]/) next
            rate=""
            for (i=1; i<NF; i++) if ($(i+1) == "Mbits/sec") { rate=$i; break }
            if (rate ~ /^[0-9]+([.][0-9]+)?$/) receiver=rate
        }
        END {
            # 发送量可能包含大量重传，不能冒充实际送达吞吐。
            if (sender == "" || retr == "" || receiver == "") exit 1
            printf "%s %s %s\n", sender, retr, receiver
        }
    ' "$FILE"
}

bbr_calibration_lock_acquire() {
    local LOCK_DIR OWNER ATTEMPT
    mkdir -p "$(dirname "$BBR_CALIBRATION_LOCK_FILE")" 2>/dev/null || return 1
    if command -v flock >/dev/null 2>&1; then
        exec 7>"$BBR_CALIBRATION_LOCK_FILE" || return 1
        if ! flock -n 7; then
            exec 7>&-
            error "另一个 Quench 线路校准任务正在运行"
            return 1
        fi
        BBR_CAL_LOCK_HELD=1
        BBR_CAL_LOCK_MODE="flock"
    else
        LOCK_DIR="${BBR_CALIBRATION_LOCK_FILE}.d"
        for ATTEMPT in 1 2; do
            if mkdir "$LOCK_DIR" 2>/dev/null; then
                printf '%s\n' "$$" > "${LOCK_DIR}/pid" || { rmdir "$LOCK_DIR" 2>/dev/null; return 1; }
                BBR_CAL_LOCK_MODE="mkdir"
                return 0
            fi
            OWNER=$(cat "${LOCK_DIR}/pid" 2>/dev/null || true)
            if printf '%s\n' "$OWNER" | grep -qE '^[0-9]+$' && kill -0 "$OWNER" 2>/dev/null; then
                break
            fi
            rm -f "${LOCK_DIR}/pid"
            rmdir "$LOCK_DIR" 2>/dev/null || break
        done
        error "另一个 Quench 线路校准任务正在运行"
        return 1
    fi
}

bbr_calibration_lock_release() {
    if [ "$BBR_CAL_LOCK_HELD" = 1 ]; then
        flock -u 7 2>/dev/null || true
        exec 7>&-
        BBR_CAL_LOCK_HELD=0
    fi
    if [ "$BBR_CAL_LOCK_MODE" = mkdir ]; then
        rm -f "${BBR_CALIBRATION_LOCK_FILE}.d/pid"
        rmdir "${BBR_CALIBRATION_LOCK_FILE}.d" 2>/dev/null || true
    fi
    BBR_CAL_LOCK_MODE=""
}

bbr_calibration_mq_leaves() {
    local OUTPUT="$1" MAJOR="$2"
    printf '%s\n' "$OUTPUT" | awk -v major="$MAJOR" '
        $1 == "qdisc" && $0 ~ / parent / {
            parent=""
            for (i=1; i<NF; i++) if ($i == "parent") { parent=$(i+1); break }
            matched=0
            if (major == "0" && parent ~ /^(:|0:)[0-9a-fA-F]+$/) matched=1
            if (major != "0" && index(parent, major ":") == 1) matched=1
            if (matched) {
                sub(/^.*:/, "", parent)
                if (parent ~ /^[0-9a-fA-F]+$/) print parent "|" $2
            }
        }
    '
}

bbr_calibration_mq_addressable_major() {
    local DEV="$1" TC_BIN="$2" QDISCS ROOT_LINE HANDLE MAJOR
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
    ROOT_LINE=$(bbr_tc_root_line "$QDISCS")
    [ "$(bbr_tc_qdisc_type "$ROOT_LINE")" = mq ] || return 1
    HANDLE=$(bbr_tc_qdisc_handle "$ROOT_LINE")
    MAJOR=${HANDLE%:}
    if [ -z "$MAJOR" ] || [ "$MAJOR" = 0 ]; then
        "$TC_BIN" qdisc replace dev "$DEV" root handle 1: mq 2>/dev/null || return 1
        QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
        ROOT_LINE=$(bbr_tc_root_line "$QDISCS")
        [ "$(bbr_tc_qdisc_type "$ROOT_LINE")" = mq ] || return 1
        HANDLE=$(bbr_tc_qdisc_handle "$ROOT_LINE")
        MAJOR=${HANDLE%:}
    fi
    printf '%s\n' "$MAJOR" | grep -qE '^[0-9a-fA-F]+$' || return 1
    printf '%s\n' "$MAJOR"
}

bbr_calibration_capture_qdisc() {
    local DEV="$1" TC_BIN="$2" QDISCS ROOT_LINE TYPE HANDLE MAJOR LEAF_TYPE
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
    ROOT_LINE=$(bbr_tc_root_line "$QDISCS")
    TYPE=$(bbr_tc_qdisc_type "$ROOT_LINE")
    BBR_CAL_QDISC_TYPE="$TYPE"
    BBR_CAL_QDISC_HANDLE=$(bbr_tc_qdisc_handle "$ROOT_LINE")
    BBR_CAL_QDISC_LEAVES=""
    if bbr_tc_is_owned "$DEV" "$TC_BIN"; then
        BBR_CAL_QDISC_MODE=managed
        return 0
    fi
    if ! bbr_tc_qdisc_safe_to_replace "$TYPE"; then
        error "当前 root qdisc 为外部 ${TYPE:-未知}，线路实测不会覆盖无法精确恢复的 QoS"
        return 1
    fi
    BBR_CAL_QDISC_MODE=default
    if [ "$TYPE" = mq ]; then
        HANDLE=$(bbr_tc_qdisc_handle "$ROOT_LINE")
        MAJOR=${HANDLE%:}; [ -n "$MAJOR" ] || MAJOR=0
        BBR_CAL_QDISC_LEAVES=$(bbr_calibration_mq_leaves "$QDISCS" "$MAJOR")
        [ -n "$BBR_CAL_QDISC_LEAVES" ] || {
            error "没有读到 ${DEV} 的 mq 叶子，无法验证并恢复多队列 qdisc"
            return 1
        }
        while IFS='|' read -r _ LEAF_TYPE; do
            [ -n "$LEAF_TYPE" ] || continue
            if ! bbr_tc_qdisc_safe_to_replace "$LEAF_TYPE"; then
                error "${DEV} 的 mq 叶子存在外部 ${LEAF_TYPE}，无法无损临时接管"
                return 1
            fi
        done <<< "$BBR_CAL_QDISC_LEAVES"
    fi
}

bbr_calibration_set_fq() {
    local DEV="$1" TC_BIN="$2" QDISCS ROOT_LINE TYPE MAJOR INDEX LEAVES FOUND=0
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
    ROOT_LINE=$(bbr_tc_root_line "$QDISCS")
    TYPE=$(bbr_tc_qdisc_type "$ROOT_LINE")
    case "$TYPE" in
        fq) return 0 ;;
        mq)
            MAJOR=$(bbr_calibration_mq_addressable_major "$DEV" "$TC_BIN") || return 1
            QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
            LEAVES=$(bbr_calibration_mq_leaves "$QDISCS" "$MAJOR")
            while IFS='|' read -r INDEX _; do
                [ -n "$INDEX" ] || continue
                FOUND=1
                "$TC_BIN" qdisc replace dev "$DEV" parent "${MAJOR}:${INDEX}" fq 2>/dev/null || return 1
            done <<< "$LEAVES"
            [ "$FOUND" -eq 1 ]
            ;;
        *) "$TC_BIN" qdisc replace dev "$DEV" root fq 2>/dev/null ;;
    esac
}

bbr_calibration_apply_shaper() {
    local DEV="$1" RATE="$2" TC_BIN="$3" BURST_BYTES QDISCS ROOT_LINE TYPE HANDLE ROOT_ACTION=replace
    BURST_BYTES=$(bbr_tc_burst_bytes "$RATE") || return 1
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null) || return 1
    ROOT_LINE=$(bbr_tc_root_line "$QDISCS")
    TYPE=$(bbr_tc_qdisc_type "$ROOT_LINE")
    HANDLE=$(bbr_tc_qdisc_handle "$ROOT_LINE")
    if [ "$TYPE" = htb ] && [ "$HANDLE" = 1: ]; then
        "$TC_BIN" qdisc del dev "$DEV" root 2>/dev/null || return 1
        ROOT_ACTION=add
    fi
    "$TC_BIN" qdisc "$ROOT_ACTION" dev "$DEV" root handle 1: htb default 10 2>/dev/null \
        && "$TC_BIN" class add dev "$DEV" parent 1: classid 1:10 htb \
            rate "${RATE}mbit" ceil "${RATE}mbit" burst "${BURST_BYTES}b" cburst "${BURST_BYTES}b" quantum 1514 2>/dev/null \
        && "$TC_BIN" qdisc add dev "$DEV" parent 1:10 handle 100: fq limit 40960 flow_limit 8192 maxrate "${RATE}mbit" 2>/dev/null \
        && bbr_tc_topology_matches "$DEV" "$TC_BIN" \
        && bbr_tc_rate_matches "$DEV" "$TC_BIN" "$RATE"
}

bbr_calibration_restore_qdisc() {
    local INDEX LEAF_TYPE CURRENT CURRENT_QDISCS MAJOR HANDLE
    [ -n "$BBR_CAL_DEV" ] && [ -n "$BBR_CAL_TC_BIN" ] || return 0
    if [ "$BBR_CAL_QDISC_MODE" = managed ]; then
        bbr_tc_restore_owned
        return $?
    fi
    "$BBR_CAL_TC_BIN" qdisc del dev "$BBR_CAL_DEV" root 2>/dev/null || true
    case "$BBR_CAL_QDISC_TYPE" in
        mq)
            CURRENT_QDISCS=$("$BBR_CAL_TC_BIN" qdisc show dev "$BBR_CAL_DEV" 2>/dev/null || true)
            CURRENT=$(bbr_tc_root_line "$CURRENT_QDISCS")
            if [ "$(bbr_tc_qdisc_type "$CURRENT")" = mq ]; then
                HANDLE=$(bbr_tc_qdisc_handle "$CURRENT")
                # 删除临时 HTB 后，内核通常已重建原默认 mq 树。不要再无谓
                # 重建成手工 handle，导致下轮把它误认成外部 QoS。
                if [ "$(bbr_calibration_mq_leaves "$CURRENT_QDISCS" "${HANDLE%:}")" = "$BBR_CAL_QDISC_LEAVES" ]; then
                    return 0
                fi
            fi
            [ "$(bbr_tc_qdisc_type "$CURRENT")" = mq ] \
                || "$BBR_CAL_TC_BIN" qdisc replace dev "$BBR_CAL_DEV" root handle 1: mq 2>/dev/null \
                || return 1
            MAJOR=$(bbr_calibration_mq_addressable_major "$BBR_CAL_DEV" "$BBR_CAL_TC_BIN") || return 1
            while IFS='|' read -r INDEX LEAF_TYPE; do
                [ -n "$INDEX" ] && [ -n "$LEAF_TYPE" ] || continue
                "$BBR_CAL_TC_BIN" qdisc replace dev "$BBR_CAL_DEV" parent "${MAJOR}:${INDEX}" "$LEAF_TYPE" 2>/dev/null \
                    || return 1
            done <<< "$BBR_CAL_QDISC_LEAVES"
            ;;
        fq|fq_codel|pfifo_fast)
            CURRENT_QDISCS=$("$BBR_CAL_TC_BIN" qdisc show dev "$BBR_CAL_DEV" 2>/dev/null) || return 1
            CURRENT=$(bbr_tc_root_line "$CURRENT_QDISCS")
            if [ "$(bbr_tc_qdisc_type "$CURRENT")" != "$BBR_CAL_QDISC_TYPE" ]; then
                HANDLE=${BBR_CAL_QDISC_HANDLE:-0:}
                if [ "$HANDLE" = 0: ] && [ "$BBR_CAL_QDISC_TYPE" = fq ]; then HANDLE=7ffd:; fi
                "$BBR_CAL_TC_BIN" qdisc replace dev "$BBR_CAL_DEV" root handle "$HANDLE" "$BBR_CAL_QDISC_TYPE" 2>/dev/null \
                    || return 1
            fi
            ;;
        ""|noqueue) : ;;
        *) return 1 ;;
    esac
    CURRENT_QDISCS=$("$BBR_CAL_TC_BIN" qdisc show dev "$BBR_CAL_DEV" 2>/dev/null) || return 1
    CURRENT=$(bbr_tc_root_line "$CURRENT_QDISCS")
    [ "$(bbr_tc_qdisc_type "$CURRENT")" = "$BBR_CAL_QDISC_TYPE" ] || return 1
    if [ "$BBR_CAL_QDISC_TYPE" = mq ]; then
        HANDLE=$(bbr_tc_qdisc_handle "$CURRENT")
        [ "$(bbr_calibration_mq_leaves "$CURRENT_QDISCS" "${HANDLE%:}")" = "$BBR_CAL_QDISC_LEAVES" ] || return 1
    fi
    return 0
}

bbr_calibration_stop_child() {
    [ -n "$BBR_CAL_IPERF_PID" ] || return 0
    kill -TERM "$BBR_CAL_IPERF_PID" 2>/dev/null || true
    command -v pkill >/dev/null 2>&1 && pkill -TERM -P "$BBR_CAL_IPERF_PID" 2>/dev/null || true
    wait "$BBR_CAL_IPERF_PID" 2>/dev/null || true
    BBR_CAL_IPERF_PID=""
}

bbr_calibration_measure() {
    if [ "${QUENCH_PERF_WIZARD:-0}" = 1 ]; then
        bbr_measure_sample_retry "$@"
        return $?
    fi
    local PEER="$1" PORT="$2" FAMILY="$3" ATTEMPT NEXT TRIED=""
    # 公共节点只能在同一字面 IP 的已授权端口内轮换；自有节点不扩大端口范围。
    if [ "$PEER" = "${QUENCH_PERF_PEER:-}" ] && [ "$FAMILY" = "${QUENCH_PERF_FAMILY:-}" ]; then
        PORT=${QUENCH_PERF_PORT:-$PORT}
    fi
    for ATTEMPT in 1 2 3; do
        if bbr_calibration_measure_once "$PEER" "$PORT" "$FAMILY" "$4" "$5" "$6"; then
            if [ "$PEER" = "${QUENCH_PERF_PEER:-}" ] && [ "$FAMILY" = "${QUENCH_PERF_FAMILY:-}" ]; then
                QUENCH_PERF_PORT=$PORT
            fi
            return 0
        fi
        [ "$ATTEMPT" -lt 3 ] && [ "${QUENCH_PERF_RETRYABLE:-0}" = 1 ] || return 1
        TRIED="$TRIED $PORT"
        if [ "$PEER" = "${QUENCH_PERF_PEER:-}" ] && [ "$FAMILY" = "${QUENCH_PERF_FAMILY:-}" ] && [ -n "${QUENCH_PERF_PORTS:-}" ]; then
            NEXT=$(bbr_measure_next_port "$TRIED") && PORT=$NEXT
        fi
        warn "等待 3 秒后重试 ${PEER}:${PORT}（最多 3 次；不会更换服务器）"
        sleep 3
    done
    return 1
}

bbr_calibration_measure_once() {
    local PEER="$1" PORT="$2" FAMILY="$3" DURATION="$4" STREAMS="$5" LABEL="$6"
    local RESULT RC=0 KIND
    local -a TIMEOUT_ARGS=()
    BBR_CAL_SENDER=""; BBR_CAL_RECEIVER=""; BBR_CAL_RETRANS=""; BBR_CAL_LOSS=""
    QUENCH_PERF_RETRYABLE=0
    if [ -n "${QUENCH_PERF_DEV:-}" ]; then
        bbr_measure_route_check || return 1
    fi
    BBR_CAL_TEMP_FILE=$(quench_mktemp "${TMPDIR:-/tmp}/quench-iperf.XXXXXX") || return 1
    timeout --foreground 1 true >/dev/null 2>&1 && TIMEOUT_ARGS=(--foreground)
    echo -e "  ${CYAN}▸${NC} ${LABEL}：${DURATION}s × ${STREAMS} 流 → ${PEER}:${PORT}"
    LC_ALL=C timeout ${TIMEOUT_ARGS[@]+"${TIMEOUT_ARGS[@]}"} $(( DURATION + 25 )) \
        iperf3 "-${FAMILY}" -c "$PEER" -p "$PORT" -t "$DURATION" -P "$STREAMS" -f m \
        > "$BBR_CAL_TEMP_FILE" 2>&1 &
    BBR_CAL_IPERF_PID=$!
    wait "$BBR_CAL_IPERF_PID" || RC=$?
    BBR_CAL_IPERF_PID=""
    bbr_measure_log_result "$BBR_CAL_TEMP_FILE" "$LABEL/$STREAMS" "$PEER" "$PORT" "$RC" || {
        error "无法保存 iperf3 原始输出，停止测试"
        rm -f "$BBR_CAL_TEMP_FILE"; BBR_CAL_TEMP_FILE=""; return 1
    }
    if [ "$RC" -ne 0 ]; then
        KIND=$(bbr_measure_error_kind "$BBR_CAL_TEMP_FILE" "$RC")
        case "$KIND" in timeout|busy|connection) QUENCH_PERF_RETRYABLE=1 ;; esac
        [ "${QUENCH_PERF_WIZARD:-0}" != 1 ] || QUENCH_PERF_RETRYABLE=1
        warn "iperf3 测试失败：$(tail -n 1 "$BBR_CAL_TEMP_FILE" 2>/dev/null)"
        rm -f "$BBR_CAL_TEMP_FILE"; BBR_CAL_TEMP_FILE=""
        return 1
    fi
    RESULT=$(bbr_calibration_parse_iperf "$BBR_CAL_TEMP_FILE" "$STREAMS") || {
        warn "未能解析 iperf3 sender/receiver 汇总"
        [ "${QUENCH_PERF_WIZARD:-0}" != 1 ] || QUENCH_PERF_RETRYABLE=1
        rm -f "$BBR_CAL_TEMP_FILE"; BBR_CAL_TEMP_FILE=""
        return 1
    }
    rm -f "$BBR_CAL_TEMP_FILE"; BBR_CAL_TEMP_FILE=""
    BBR_CAL_SENDER=${RESULT%% *}
    RESULT=${RESULT#* }
    BBR_CAL_RETRANS=${RESULT%% *}
    BBR_CAL_RECEIVER=${RESULT##* }
    if ! awk -v tx="$BBR_CAL_SENDER" -v rx="$BBR_CAL_RECEIVER" 'BEGIN {exit !(tx>0 && rx>0)}'; then
        warn "iperf3 没有产生有效吞吐，样本作废"
        return 1
    fi
    BBR_CAL_LOSS=$(bbr_calibration_loss_pct "$BBR_CAL_RETRANS" "$BBR_CAL_SENDER" "$DURATION")
}

bbr_calibration_traffic_mark() {
    local DEV="$1"
    BBR_CAL_TRAFFIC_RX0=$(cat "/sys/class/net/${DEV}/statistics/rx_bytes" 2>/dev/null || echo 0)
    BBR_CAL_TRAFFIC_TX0=$(cat "/sys/class/net/${DEV}/statistics/tx_bytes" 2>/dev/null || echo 0)
}

bbr_calibration_traffic_report() {
    local DEV="$1" RX TX DRX DTX
    RX=$(cat "/sys/class/net/${DEV}/statistics/rx_bytes" 2>/dev/null || echo 0)
    TX=$(cat "/sys/class/net/${DEV}/statistics/tx_bytes" 2>/dev/null || echo 0)
    DRX=$(( RX - ${BBR_CAL_TRAFFIC_RX0:-0} )); [ "$DRX" -ge 0 ] || DRX=0
    DTX=$(( TX - ${BBR_CAL_TRAFFIC_TX0:-0} )); [ "$DTX" -ge 0 ] || DTX=0
    awk -v rx="$DRX" -v tx="$DTX" 'BEGIN {
        printf "  测试期间接口流量：上传 %.2f GB · 下载 %.2f GB · 合计 %.2f GB\n", \
            tx/1073741824, rx/1073741824, (tx+rx)/1073741824
    }'
}

bbr_calibration_write_result() {
    local STATUS="$1" PEER="$2" PORT="$3" FAMILY="$4" NOMINAL="$5" UNSHAPED="$6" KNEE="${7:-}" RECOMMEND="${8:-}" TMP
    if [ "$PEER" = "${QUENCH_PERF_PEER:-}" ] && [ "$FAMILY" = "${QUENCH_PERF_FAMILY:-}" ]; then
        PORT=${QUENCH_PERF_PORT:-$PORT}
    fi
    mkdir -p "$(dirname "$BBR_CALIBRATION_RESULT_FILE")" 2>/dev/null || return 1
    TMP=$(mktemp "${BBR_CALIBRATION_RESULT_FILE}.tmp.XXXXXX") || return 1
    {
        printf 'TIMESTAMP=%s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')"
        printf 'DEV=%s\nFAMILY=ipv%s\nPEER=%s\nPORT=%s\n' "$BBR_CAL_DEV" "$FAMILY" "$PEER" "$PORT"
        printf 'NOMINAL_MBPS=%s\nUNSHAPED_MBPS=%s\nSTATUS=%s\n' "$NOMINAL" "$UNSHAPED" "$STATUS"
        [ -z "$KNEE" ] || printf 'KNEE_MBPS=%s\n' "$KNEE"
        [ -z "$RECOMMEND" ] || printf 'RECOMMEND_MBPS=%s\n' "$RECOMMEND"
    } > "$TMP"
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 600 "$TMP" && mv "$TMP" "$BBR_CALIBRATION_RESULT_FILE" || { rm -f "$TMP"; return 1; }
}

bbr_calibration_show_last() {
    [ -s "$BBR_CALIBRATION_RESULT_FILE" ] || return 0
    local WHEN STATUS FAMILY PEER PORT NOMINAL UNSHAPED KNEE RECOMMEND
    WHEN=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" TIMESTAMP 2>/dev/null || true)
    STATUS=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" STATUS 2>/dev/null || true)
    FAMILY=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" FAMILY 2>/dev/null || true)
    PEER=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" PEER 2>/dev/null || true)
    PORT=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" PORT 2>/dev/null || true)
    NOMINAL=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" NOMINAL_MBPS 2>/dev/null || true)
    UNSHAPED=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" UNSHAPED_MBPS 2>/dev/null || true)
    KNEE=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" KNEE_MBPS 2>/dev/null || true)
    RECOMMEND=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" RECOMMEND_MBPS 2>/dev/null || true)
    echo -e "  ${BOLD}最近线路校准${NC}"
    echo -e "  ${WHEN:-未知时间} · ${FAMILY:-未知协议族} · ${PEER:-未知}:${PORT:-?}"
    echo -e "  状态 ${BOLD}${STATUS:-UNKNOWN}${NC} · 标称 ${NOMINAL:-?}Mbps · 不限速送达 ${UNSHAPED:-?}Mbps"
    [ -z "$KNEE" ] || echo -e "  干净上限 ${BOLD}${KNEE}Mbps${NC} · 建议 HTB ${GREEN}${BOLD}${RECOMMEND}Mbps${NC}"
}

# 两个入口共用同一采样与扫描流程；独立校准不改 TCP 参数或初始窗口。
bbr_calibration_run() {
    local QUENCH_PERF_HAVE_IPERF=1
    bbr_measure_session calibrate "$1" "$2" "$3" "$4" 150 proxy n auto
}

bbr_menu_calibration() {
    print_header "线路实测与 policer 拐点校准"
    [ "$(id -u)" -eq 0 ] || { error "线路校准需要 root 权限"; return 1; }
    if ! command -v iperf3 >/dev/null 2>&1; then
        ui_read_yes_no INSTALL "  需要安装 iperf3，是否安装？(Y/n，默认Y): " y || return 1
        [ -n "$INSTALL" ] || INSTALL=y
        echo "$INSTALL" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
        pkg_install iperf3 || { error "iperf3 安装失败，请手动安装后重试"; return 1; }
    fi
    if ! command -v timeout >/dev/null 2>&1; then
        pkg_install coreutils || { error "缺少 timeout，无法为测速设置硬超时"; return 1; }
    fi

    echo -e "  ${DIM}请优先使用同地区、带宽高于本机的自有 iperf3 服务端。${NC}"
    echo -e "  ${DIM}对端启动示例：iperf3 -s；第三方公共节点可能繁忙或限流。${NC}"
    local PEER PORT FAMILY NOMINAL_INPUT NOMINAL CH ESTIMATE CONFIRM
    read -rp "  iperf3 对端主机或 IP: " PEER
    bbr_calibration_host_valid "$PEER" || { error "对端格式无效"; return 1; }
    read -rp "  对端端口（默认 5201）: " PORT
    [ -n "$PORT" ] || PORT=5201
    bbr_calibration_port_valid "$PORT" || { error "端口必须是 1-65535"; return 1; }
    echo ""
    menu_pair "1" "IPv4（默认）" "2" "IPv6"
    read -rp "$(ui_prompt '选择协议族 [1-2]: ')" CH
    case "$CH" in ""|1) FAMILY=4 ;; 2) FAMILY=6 ;; *) error "无效协议族"; return 1 ;; esac
    read -rp "  套餐/预期带宽（默认 Mbps，可用 M/G）: " NOMINAL_INPUT
    NOMINAL=$(bbr_parse_bandwidth_mbps "$NOMINAL_INPUT") \
        || { error "无效带宽；示例：400、600M、1.5G"; return 1; }
    echo ""
    ESTIMATE=$(bbr_measure_estimate_gb "$NOMINAL")
    echo ""
    warn "校准会短暂替换出口 qdisc，并主动发送高带宽 TCP 流量"
    echo -e "  最坏流量估算：${YELLOW}${BOLD}约 ${ESTIMATE} GB${NC}  ${DIM}实际通常更低，按接口计数器复核${NC}"
    echo -e "  对端：${BOLD}${PEER}:${PORT}${NC} · IPv${FAMILY} · 标称 ${NOMINAL}Mbps · 12s/档"
    ui_read_yes_no CONFIRM "  确认开始？(y/N，默认N): " n || return 1
    [ -n "$CONFIRM" ] || CONFIRM=n
    echo "$CONFIRM" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
    bbr_calibration_run "$PEER" "$PORT" "$FAMILY" "$NOMINAL"
}

# ── tc 智能整形菜单 ───────────────────────────────────────
bbr_parse_bandwidth_mbps() {
    local RAW NUMBER MULTIPLIER
    RAW=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[[:space:]]//g')
    case "$RAW" in
        *gbps) NUMBER=${RAW%gbps}; MULTIPLIER=1000 ;;
        *gbit) NUMBER=${RAW%gbit}; MULTIPLIER=1000 ;;
        *g)    NUMBER=${RAW%g};    MULTIPLIER=1000 ;;
        *mbps) NUMBER=${RAW%mbps}; MULTIPLIER=1 ;;
        *mbit) NUMBER=${RAW%mbit}; MULTIPLIER=1 ;;
        *m)    NUMBER=${RAW%m};    MULTIPLIER=1 ;;
        *)     NUMBER=$RAW;        MULTIPLIER=1 ;;
    esac
    printf '%s\n' "$NUMBER" | grep -qE '^([0-9]+([.][0-9]*)?|[.][0-9]+)$' || return 1
    awk -v number="$NUMBER" -v multiplier="$MULTIPLIER" 'BEGIN {
        value = int(number * multiplier + 0.000001)
        if (value < 1 || value > 100000) exit 1
        print value
    }'
}

bbr_shaping_rate_mbps() {
    local LINE_RATE="$1" PERCENT="$2"
    case "$LINE_RATE:$PERCENT" in *[!0-9:]*) return 1 ;; esac
    [ "$LINE_RATE" -ge 1 ] && [ "$PERCENT" -ge 1 ] && [ "$PERCENT" -le 100 ] || return 1
    local RATE=$(( LINE_RATE * PERCENT / 100 ))
    [ "$RATE" -ge 1 ] || RATE=1
    printf '%s\n' "$RATE"
}

bbr_tc_link_speed_reference() {
    local DEV="$1" SPEED=""
    [ -r "/sys/class/net/${DEV}/speed" ] && SPEED=$(cat "/sys/class/net/${DEV}/speed" 2>/dev/null || true)
    if ! printf '%s\n' "$SPEED" | grep -qE '^[0-9]+$' || [ "$SPEED" -le 0 ]; then
        SPEED=$(ethtool "$DEV" 2>/dev/null | awk -F: '/^[[:space:]]*Speed:/ { gsub(/[[:space:]]|Mb\/s/, "", $2); print $2; exit }')
    fi
    if printf '%s\n' "$SPEED" | grep -qE '^[0-9]+$' && [ "$SPEED" -gt 0 ]; then
        printf '%s Mbit（仅 vNIC 参考，不等于套餐带宽）\n' "$SPEED"
    else
        printf '未知（请以套餐或实测速率为准）\n'
    fi
}

bbr_tc_apply_selected_rate() {
    local DEV="$1" RATE="$2" APPLY_RC TC_BIN
    bbr_apply_tc "$RATE" 0 "$DEV"
    APPLY_RC=$?
    if [ "$APPLY_RC" -eq 2 ]; then
        TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
        bbr_tc_force_confirm "$DEV" "$RATE" "$TC_BIN" || return
        bbr_apply_tc "$RATE" 1 "$DEV"
    elif [ "$APPLY_RC" -ne 0 ]; then
        return "$APPLY_RC"
    fi
}

bbr_tc_remove_selected() {
    local DEV="$1" REMOVE_RC TC_BIN
    bbr_remove_tc 0 "$DEV"
    REMOVE_RC=$?
    if [ "$REMOVE_RC" -eq 2 ]; then
        TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
        bbr_tc_remove_confirm "$DEV" "$TC_BIN" || return
        bbr_remove_tc 1 "$DEV" || return 1
    elif [ "$REMOVE_RC" -ne 0 ]; then
        return "$REMOVE_RC"
    fi
    TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
    bbr_fq_apply_interface "$DEV" "$TC_BIN"
}

bbr_tc_show_stats() {
    local DEV="$1" TC_BIN SAVED_VALUES SAVED_RATE CLASS_OUTPUT ACTUAL
    TC_BIN=$(command -v tc 2>/dev/null || true)
    [ -n "$TC_BIN" ] || { error "tc 命令不可用，请先安装 iproute2"; return 1; }
    CLASS_OUTPUT=$("$TC_BIN" class show dev "$DEV" 2>/dev/null || true)
    ACTUAL=$(bbr_tc_rate_mbps_from_output "$CLASS_OUTPUT" 2>/dev/null || true)
    SAVED_VALUES=$(bbr_tc_saved_values 2>/dev/null || true)
    if [ -n "$SAVED_VALUES" ]; then
        SAVED_RATE=${SAVED_VALUES#* }; SAVED_RATE=${SAVED_RATE%% *}
        if [ -n "$ACTUAL" ] && bbr_tc_rate_matches "$DEV" "$TC_BIN" "$SAVED_RATE"; then
            info "HTB 速率回读一致：请求 ${SAVED_RATE}Mbps · 实际 ${ACTUAL}Mbps"
        elif [ -n "$ACTUAL" ]; then
            warn "HTB 速率回读不一致：请求 ${SAVED_RATE}Mbps · 实际 ${ACTUAL}Mbps"
        else
            warn "已保存 ${SAVED_RATE}Mbps，但没有读到 Quench HTB class 速率"
        fi
        echo ""
    elif [ -n "$ACTUAL" ]; then
        echo -e "  ${DIM}检测到未登记的 HTB 速率：${ACTUAL}Mbps${NC}"
        echo ""
    fi
    bbr_calibration_show_last
    [ ! -s "$BBR_CALIBRATION_RESULT_FILE" ] || echo ""
    echo -e "  ${BOLD}qdisc 统计${NC}"
    "$TC_BIN" -s qdisc show dev "$DEV" 2>/dev/null || warn "无法读取 qdisc 统计"
    echo ""
    echo -e "  ${BOLD}class 统计${NC}"
    "$TC_BIN" -s class show dev "$DEV" 2>/dev/null || true
}

bbr_tc_smart_rate() {
    local CH INPUT LINE_RATE PERCENT RATE
    print_header "tc 智能整形 — 线路带宽"
    echo -e "  ${DIM}按十进制换算：1G = 1000M。这里填写套餐带宽或稳定实测上限。${NC}"
    echo ""
    menu_pair "1" "100 Mbit" "2" "200 Mbit"
    menu_pair "3" "300 Mbit" "4" "400 Mbit"
    menu_pair "5" "500 Mbit" "6" "600 Mbit"
    menu_pair "7" "800 Mbit" "8" "1 Gbit"
    menu_pair "9" "2 Gbit" "10" "2.5 Gbit"
    menu_pair "11" "5 Gbit" "12" "10 Gbit"
    menu_item "c" "自定义输入  ${DIM}如 400、600M、1.5G、2.5G${NC}"
    menu_item "0" "返回上级" "$RED"
    echo ""
    read -rp "$(ui_prompt '选择带宽档位: ')" CH
    case "$CH" in
        1) LINE_RATE=100 ;; 2) LINE_RATE=200 ;; 3) LINE_RATE=300 ;; 4) LINE_RATE=400 ;;
        5) LINE_RATE=500 ;; 6) LINE_RATE=600 ;; 7) LINE_RATE=800 ;; 8) LINE_RATE=1000 ;;
        9) LINE_RATE=2000 ;; 10) LINE_RATE=2500 ;; 11) LINE_RATE=5000 ;; 12) LINE_RATE=10000 ;;
        c|C)
            read -rp "  输入线路带宽（默认单位 Mbps，可用 M/G）: " INPUT
            LINE_RATE=$(bbr_parse_bandwidth_mbps "$INPUT") || { error "无效带宽；示例：400、600M、1.5G"; return 1; }
            ;;
        0) return 2 ;;
        *) warn "无效选项"; return 1 ;;
    esac

    echo ""
    menu_item "1" "95% · 稳定  ${DIM}波动线路推荐${NC}"
    menu_item "2" "97% · 推荐  ${DIM}性能与余量平衡${NC}"
    menu_item "3" "99% · 极限  ${DIM}线路稳定时使用${NC}" "$YELLOW"
    menu_item "c" "自定义比例（50-100%）"
    menu_item "0" "返回上级" "$RED"
    echo ""
    read -rp "$(ui_prompt '选择整形比例: ')" CH
    case "$CH" in
        1) PERCENT=95 ;; 2) PERCENT=97 ;; 3) PERCENT=99 ;;
        c|C)
            read -rp "  输入比例（50-100）: " PERCENT
            printf '%s\n' "$PERCENT" | grep -qE '^[0-9]+$' \
                && [ "$PERCENT" -ge 50 ] && [ "$PERCENT" -le 100 ] \
                || { error "比例必须是 50-100 的整数"; return 1; }
            ;;
        0) return 2 ;;
        *) warn "无效选项"; return 1 ;;
    esac
    RATE=$(bbr_shaping_rate_mbps "$LINE_RATE" "$PERCENT") || return 1
    BBR_TC_LINE_RATE=$LINE_RATE
    BBR_TC_PERCENT=$PERCENT
    BBR_TC_RATE=$RATE
}

bbr_menu_tc() {
    print_header "tc 出口智能整形"
    if is_openvz; then
        warn "检测到 OpenVZ/LXC 共享内核环境，tc 通常由宿主机限制"
        return
    fi

    local DEV TC_BIN QDISCS ROOT_LINE QTYPE CUR LINK_REF CH RESULT LINE_RATE PERCENT RATE CONFIRM
    DEV=$(default_iface)
    [ -n "$DEV" ] || { error "无法确定默认出口网卡"; return 1; }
    TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV" 2>/dev/null || true)
    ROOT_LINE=$(bbr_tc_root_line "$QDISCS")
    QTYPE=$(bbr_tc_qdisc_type "$ROOT_LINE"); [ -n "$QTYPE" ] || QTYPE="未知"
    CUR=$(bbr_tc_rate_display "$DEV" "$TC_BIN")
    LINK_REF=$(bbr_tc_link_speed_reference "$DEV")
    echo -e "  网卡：${BOLD}${DEV}${NC}  root qdisc：${BOLD}${QTYPE}${NC}  当前整形：${BOLD}${CUR}${NC}"
    echo -e "  接口速率：${BOLD}${LINK_REF}${NC}"
    echo ""
    menu_div
    menu_item "1" "线路实测校准  ${DIM}iperf3 寻找 policer 拐点，推荐${NC}"
    menu_item "2" "按比例整形  ${DIM}线路带宽 × 95/97/99%${NC}"
    menu_item "3" "精确设置  ${DIM}直接填写最终 tc rate${NC}"
    menu_item "4" "查看当前 qdisc、回读速率与统计"
    menu_item "5" "取消本工具限速" "$YELLOW"
    menu_item "6" "按已保存配置恢复限速  ${DIM}需明确确认${NC}"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    menu_div
    echo ""
    read -rp "$(ui_prompt '选择操作 [0-6]: ')" CH
    case "$CH" in
        1) bbr_menu_calibration; return ;;
        2)
            bbr_tc_smart_rate; case $? in 2) return ;; 0) : ;; *) return 1 ;; esac
            LINE_RATE=$BBR_TC_LINE_RATE
            PERCENT=$BBR_TC_PERCENT
            RATE=$BBR_TC_RATE
            echo -e "  线路带宽 ${BOLD}${LINE_RATE}Mbit${NC} × ${BOLD}${PERCENT}%${NC} → tc ${BOLD}${RATE}Mbit${NC}"
            ;;
        3)
            read -rp "  输入最终整形速率（默认 Mbps，可用 M/G）: " RESULT
            RATE=$(bbr_parse_bandwidth_mbps "$RESULT") || { error "无效速率；示例：400、600M、1.5G"; return 1; }
            echo -e "  将直接设置 tc rate：${BOLD}${RATE}Mbit${NC}（不再乘比例）"
            ;;
        4) bbr_tc_show_stats "$DEV"; return ;;
        5) bbr_tc_remove_selected "$DEV"; return ;;
        6)
            bbr_tc_saved_values >/dev/null || { warn "没有有效的已保存 tc 配置"; return 1; }
            confirm_change_preview "恢复已保存的 tc 整形" \
                "将重新应用 $TC_STATE_FILE 的网卡与速率；不会修改 BBR 或缓冲区" || return 0
            bbr_tc_reconcile_saved; return $?
            ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return ;;
    esac
    ui_read_yes_no CONFIRM "  确认应用到 ${DEV}？(Y/n，默认Y): " y || return 1
    [ -n "$CONFIRM" ] || CONFIRM=y
    echo "$CONFIRM" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
    bbr_tc_apply_selected_rate "$DEV" "$RATE"
}

# ── initcwnd 菜单 ─────────────────────────────────────────
# 检测是否在 LXC 容器内

# 检测 OpenVZ / LXC 等受限容器
is_openvz() {
    [ -f /proc/vz/veinfo ] && return 0
    grep -qaE 'openvz|lxc' /proc/1/environ 2>/dev/null && return 0
    grep -qaE 'openvz|lxc' /proc/1/cgroup 2>/dev/null && return 0
    return 1
}

is_lxc() {
    grep -qa "lxc" /proc/1/environ 2>/dev/null     || [ -f /run/systemd/container ]     || grep -qa "container=lxc" /proc/1/environ 2>/dev/null     || { [ -f /proc/1/cgroup ] && grep -qa "lxc" /proc/1/cgroup 2>/dev/null; }
}

bbr_default_routes() {
    local ROUTE
    ROUTE=$(ip -4 route show default 2>/dev/null | head -1)
    [ -z "$ROUTE" ] || printf '4|%s\n' "$ROUTE"
    ROUTE=$(ip -6 route show default 2>/dev/null | head -1)
    [ -z "$ROUTE" ] || printf '6|%s\n' "$ROUTE"
}

bbr_route_token() {
    local ROUTE="$1" TOKEN="$2"
    awk -v token="$TOKEN" '{ for (i=1; i<=NF; i++) if ($i == token) { print $(i+1); exit } }' <<< "$ROUTE"
}

bbr_route_strip_cwnd() {
    awk '
        {
            out=""
            for (i=1; i<=NF; i++) {
                if ($i == "initcwnd" || $i == "initrwnd") { i++; continue }
                out = out (out == "" ? "" : " ") $i
            }
            print out
        }
    ' <<< "$1"
}

bbr_apply_initcwnd_route() {
    local FAMILY="$1" ROUTE="$2" VAL="$3" RWND="${4:-0}" BASE_ROUTE
    local -a ROUTE_ARGS
    BASE_ROUTE=$(bbr_route_strip_cwnd "$ROUTE")
    read -r -a ROUTE_ARGS <<< "$BASE_ROUTE"
    [ "${ROUTE_ARGS[0]:-}" = default ] || return 1
    if [ "$RWND" -gt 0 ] 2>/dev/null; then
        ip "-${FAMILY}" route replace "${ROUTE_ARGS[@]}" initcwnd "$VAL" initrwnd "$RWND"
    else
        ip "-${FAMILY}" route replace "${ROUTE_ARGS[@]}" initcwnd "$VAL"
    fi
}

bbr_restore_initcwnd_route() {
    local FAMILY="$1" ROUTE="$2" BASE_ROUTE
    local -a ROUTE_ARGS
    BASE_ROUTE=$(bbr_route_strip_cwnd "$ROUTE")
    read -r -a ROUTE_ARGS <<< "$BASE_ROUTE"
    [ "${ROUTE_ARGS[0]:-}" = default ] || return 1
    ip "-${FAMILY}" route replace "${ROUTE_ARGS[@]}"
}

bbr_cwnd_write_persistence() {
    local FAMILIES="$1" VAL="$2" RWND="${3:-0}" TMP
    mkdir -p "$(dirname "$CWND_HELPER")" "$(dirname "$CWND_STATE_FILE")" 2>/dev/null || return 1
    TMP=$(mktemp "${CWND_STATE_FILE}.tmp.XXXXXX") || return 1
    printf 'FAMILIES=%s\nVALUE=%s\nINITRWND=%s\n' "$(printf '%s' "$FAMILIES" | tr ' ' ',')" "$VAL" "$RWND" > "$TMP" || {
        rm -f "$TMP"
        return 1
    }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 600 "$TMP" && mv "$TMP" "$CWND_STATE_FILE" || { rm -f "$TMP"; return 1; }

    TMP=$(mktemp "${CWND_HELPER}.tmp.XXXXXX") || return 1
    cat > "$TMP" << 'CWND_HELPER_EOF'
#!/bin/sh
STATE=/var/lib/quench/initcwnd.state
state_value() { awk -F= -v key="$1" '$1 == key { sub(/^[^=]*=/, ""); print; exit }' "$STATE"; }
FAMILIES=$(state_value FAMILIES | tr ',' ' ')
VALUE=$(state_value VALUE)
INITRWND=$(state_value INITRWND)
echo "$VALUE" | grep -qE '^[0-9]+$' || exit 1
echo "$INITRWND" | grep -qE '^[0-9]+$' || INITRWND=0
strip_route() {
    awk '{
        out=""
        for (i=1; i<=NF; i++) {
            if ($i == "initcwnd" || $i == "initrwnd") { i++; continue }
            out = out (out == "" ? "" : " ") $i
        }
        print out
    }'
}
apply_one() {
    FAMILY=$1
    ROUTE=$(ip "-${FAMILY}" route show default 2>/dev/null | head -1 | strip_route)
    [ -n "$ROUTE" ] || return 1
    # shellcheck disable=SC2086
    set -- $ROUTE
    [ "${1:-}" = default ] || return 1
    if [ "$INITRWND" -gt 0 ]; then
        ip "-${FAMILY}" route replace "$@" initcwnd "$VALUE" initrwnd "$INITRWND"
    else
        ip "-${FAMILY}" route replace "$@" initcwnd "$VALUE"
    fi
}
remove_one() {
    FAMILY=$1
    ROUTE=$(ip "-${FAMILY}" route show default 2>/dev/null | head -1)
    [ -n "$ROUTE" ] || return 0
    # 服务停止时只撤回仍与本服务记录一致的窗口，保留外部工具的新设置。
    CW=$(printf '%s\n' "$ROUTE" | awk '{for(i=1;i<NF;i++)if($i=="initcwnd")print $(i+1)}')
    RW=$(printf '%s\n' "$ROUTE" | awk '{for(i=1;i<NF;i++)if($i=="initrwnd")print $(i+1)}')
    [ "$CW" = "$VALUE" ] && [ "${RW:-0}" = "$INITRWND" ] || return 0
    ROUTE=$(printf '%s\n' "$ROUTE" | strip_route)
    # shellcheck disable=SC2086
    set -- $ROUTE
    [ "${1:-}" = default ] || return 1
    ip "-${FAMILY}" route replace "$@"
}
case "${1:-apply}" in
    apply)
        FAILED=0
        for FAMILY in $FAMILIES; do case "$FAMILY" in 4|6) apply_one "$FAMILY" || FAILED=1 ;; *) FAILED=1 ;; esac; done
        exit "$FAILED"
        ;;
    remove)
        FAILED=0
        for FAMILY in $FAMILIES; do case "$FAMILY" in 4|6) remove_one "$FAMILY" || FAILED=1 ;; *) FAILED=1 ;; esac; done
        exit "$FAILED"
        ;;
    status)
        for FAMILY in $FAMILIES; do
            case "$FAMILY" in 4|6) : ;; *) exit 1 ;; esac
            ip "-${FAMILY}" route show default 2>/dev/null | grep -q "initcwnd ${VALUE}" || exit 1
        done
        exit 0
        ;;
    *) exit 2 ;;
esac
CWND_HELPER_EOF
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 700 "$TMP" && mv "$TMP" "$CWND_HELPER" || { rm -f "$TMP"; return 1; }

    if systemd_available; then
        TMP=$(mktemp "${SERVICE_CWND}.tmp.XXXXXX") || return 1
        cat > "$TMP" << EOF
[Unit]
Description=Quench TCP initcwnd
After=network-online.target
Wants=network-online.target
[Service]
Type=oneshot
ExecStart=${CWND_HELPER} apply
ExecStop=${CWND_HELPER} remove
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
        mv "$TMP" "$SERVICE_CWND" || { rm -f "$TMP"; return 1; }
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        systemctl daemon-reload >/dev/null 2>&1 \
            && systemctl enable quench-initcwnd --quiet >/dev/null 2>&1 \
            && systemctl restart quench-initcwnd >/dev/null 2>&1 || {
                error "initcwnd 已立即生效，但 systemd 持久化失败"
                return 1
            }
    elif command -v rc-service >/dev/null 2>&1 && command -v rc-update >/dev/null 2>&1; then
        bbr_write_init_script "$SERVICE_CWND_INIT" "$CWND_HELPER" openrc || return 1
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        rc-update add quench-initcwnd default >/dev/null 2>&1 \
            && rc-service quench-initcwnd restart >/dev/null 2>&1 || {
                error "initcwnd 已立即生效，但 OpenRC 持久化失败"
                return 1
            }
    elif command -v update-rc.d >/dev/null 2>&1 && command -v service >/dev/null 2>&1; then
        bbr_write_init_script "$SERVICE_CWND_INIT" "$CWND_HELPER" sysv || return 1
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        update-rc.d quench-initcwnd defaults >/dev/null 2>&1 \
            && service quench-initcwnd restart >/dev/null 2>&1 || {
                error "initcwnd 已立即生效，但 SysV 持久化失败"
                return 1
            }
    else
        error "initcwnd 已立即生效，但未检测到支持的服务管理器，无法设置开机恢复"
        return 1
    fi
}

# 统一写入入口：默认路由是出口源地址回滚要整条替换的对象，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
bbr_remove_initcwnd() {
    local RC
    txn_write_begin "恢复 initcwnd 内核默认" || return 1
    bbr_remove_initcwnd_locked
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_remove_initcwnd_locked() {
    local FAMILY ROUTE FAILED=0 OWNED="${1:-all}" FAMILIES VALUE RWND
    if [ "$OWNED" = owned ]; then
        FAMILIES=$(bbr_state_value "$CWND_STATE_FILE" FAMILIES | tr ',' ' ')
        VALUE=$(bbr_state_value "$CWND_STATE_FILE" VALUE)
        RWND=$(bbr_state_value "$CWND_STATE_FILE" INITRWND)
        bbr_measure_uint "$VALUE" 1 1000 && bbr_measure_uint "${RWND:-0}" 0 1000 || return 1
    fi
    while IFS='|' read -r FAMILY ROUTE; do
        [ -n "$FAMILY" ] || continue
        if [ "$OWNED" = owned ]; then
            case " $FAMILIES " in *" $FAMILY "*) : ;; *) continue ;; esac
            [ "$(bbr_route_token "$ROUTE" initcwnd)" = "$VALUE" ] || continue
            [ "${RWND:-0}" = "$(bbr_route_token "$ROUTE" initrwnd | awk '{print} END {if(NR==0)print 0}')" ] || continue
        fi
        bbr_restore_initcwnd_route "$FAMILY" "$ROUTE" || FAILED=1
    done < <(bbr_default_routes)

    if systemd_available; then
        systemctl disable --now quench-initcwnd >/dev/null 2>&1 || true
        rm -f "$SERVICE_CWND"
        systemctl daemon-reload >/dev/null 2>&1 || FAILED=1
    elif command -v rc-update >/dev/null 2>&1; then
        rc-service quench-initcwnd stop >/dev/null 2>&1 || true
        rc-update del quench-initcwnd default >/dev/null 2>&1 || true
    elif command -v update-rc.d >/dev/null 2>&1; then
        service quench-initcwnd stop >/dev/null 2>&1 || true
        update-rc.d -f quench-initcwnd remove >/dev/null 2>&1 || true
    fi
    rm -f "$SERVICE_CWND_INIT" "$CWND_HELPER" "$CWND_STATE_FILE"
    if [ "$FAILED" -ne 0 ]; then
        error "部分默认路由无法恢复；持久化配置已移除"
        return 1
    fi
    info "initcwnd/initrwnd 已恢复为内核默认，持久化配置已移除 ✓"
}

# 统一写入入口：默认路由是出口源地址回滚要整条替换的对象，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
bbr_menu_initcwnd() {
    local RC
    txn_write_begin "设置 initcwnd" || return 1
    bbr_menu_initcwnd_locked
    RC=$?
    txn_write_end
    return "$RC"
}

bbr_menu_initcwnd_locked() {
    print_header "initcwnd 设置"

    # ── LXC 检测 ───────────────────────────────────────────
    if is_lxc; then
        echo ""
        warn "检测到当前运行于 ${BOLD}LXC 容器${NC} 中"
        warn "LXC 容器没有独立网络命名空间权限，无法执行 ip route change"
        echo ""
        echo -e "  ${DIM}initcwnd 需要在宿主机或独立网络命名空间（如 KVM/独立VPS）中设置${NC}"
        echo -e "  ${DIM}如需设置，请在宿主机执行：${NC}"
        echo -e "  ${CYAN}  ip route replace default ... initcwnd 50${NC}"
        echo ""
        return
    fi

    local ROUTES ROUTE4 ROUTE6 FAMILIES FAMILY ROLLBACK_FAMILY ROUTE DEV GW CH VAL RWND=0 ANSWER APPLIED="" CUR
    ROUTES=$(bbr_default_routes)
    [ -n "$ROUTES" ] || {
        error "未找到 IPv4 或 IPv6 默认路由"
        return 1
    }
    ROUTE4=$(printf '%s\n' "$ROUTES" | awk -F'|' '$1 == 4 { sub(/^[^|]*\|/, ""); print; exit }')
    ROUTE6=$(printf '%s\n' "$ROUTES" | awk -F'|' '$1 == 6 { sub(/^[^|]*\|/, ""); print; exit }')
    if [ -n "$ROUTE4" ]; then
        CUR=$(bbr_route_token "$ROUTE4" initcwnd); [ -n "$CUR" ] || CUR="内核默认"
        echo -e "  IPv4：${BOLD}$(bbr_route_token "$ROUTE4" dev)${NC}  当前 initcwnd：${BOLD}${CUR}${NC}"
    fi
    if [ -n "$ROUTE6" ]; then
        CUR=$(bbr_route_token "$ROUTE6" initcwnd); [ -n "$CUR" ] || CUR="内核默认"
        echo -e "  IPv6：${BOLD}$(bbr_route_token "$ROUTE6" dev)${NC}  当前 initcwnd：${BOLD}${CUR}${NC}"
    fi
    echo ""
    menu_div
    menu_item "1" "10 · 保守"
    menu_item "2" "50 · 激进，跨国高延迟"
    menu_item "3" "100 · 实验性，可能突发丢包" "$YELLOW"
    menu_item "4" "自定义输入"
    menu_item "5" "恢复内核默认  ${DIM}移除 initcwnd/initrwnd${NC}" "$YELLOW"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    menu_div
    echo ""
    read -rp "$(ui_prompt '选择 initcwnd [0-5]: ')" CH

    case "$CH" in
        1) VAL=10 ;;
        2) VAL=50 ;;
        3) VAL=100 ;;
        4)
            read -rp "  请输入 initcwnd 值（1-1000）: " VAL
            if ! echo "$VAL" | grep -qE '^[0-9]+$' || [ "$VAL" -lt 1 ] || [ "$VAL" -gt 1000 ]; then
                error "无效数值"; return
            fi
            ;;
        5) bbr_remove_initcwnd; return ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return ;;
    esac

    if [ -n "$ROUTE4" ] && [ -n "$ROUTE6" ]; then
        echo ""
        menu_item "1" "仅 IPv4"
        menu_item "2" "仅 IPv6"
        menu_item "3" "IPv4 + IPv6"
        read -rp "$(ui_prompt '选择应用协议 [1-3]: ')" ANSWER
        case "$ANSWER" in 1) FAMILIES=4 ;; 2) FAMILIES=6 ;; 3) FAMILIES="4 6" ;; *) error "无效选项"; return 1 ;; esac
    elif [ -n "$ROUTE4" ]; then
        FAMILIES=4
    else
        FAMILIES=6
    fi

    ui_read_yes_no ANSWER "  同时设置高级 initrwnd？(y/N，默认N): " n || return 1
    [ -n "$ANSWER" ] || ANSWER=n
    if echo "$ANSWER" | grep -qiE '^y(es)?$'; then
        read -rp "  initrwnd 值（回车与 initcwnd 相同）: " RWND
        [ -n "$RWND" ] || RWND=$VAL
        printf '%s\n' "$RWND" | grep -qE '^[0-9]+$' \
            && [ "$RWND" -ge 1 ] && [ "$RWND" -le 1000 ] \
            || { error "initrwnd 必须是 1-1000"; return 1; }
    fi

    for FAMILY in $FAMILIES; do
        [ "$FAMILY" = 4 ] && ROUTE=$ROUTE4 || ROUTE=$ROUTE6
        DEV=$(bbr_route_token "$ROUTE" dev)
        GW=$(bbr_route_token "$ROUTE" via)
        info "正在设置 IPv${FAMILY}（${DEV}，${GW:-直连}）"
        if bbr_apply_initcwnd_route "$FAMILY" "$ROUTE" "$VAL" "$RWND"; then
            APPLIED="$APPLIED $FAMILY"
        else
            error "IPv${FAMILY} 默认路由设置失败，正在撤销本次已应用协议"
            for ROLLBACK_FAMILY in $APPLIED; do
                [ "$ROLLBACK_FAMILY" = 4 ] && ROUTE=$ROUTE4 || ROUTE=$ROUTE6
                bbr_restore_initcwnd_route "$ROLLBACK_FAMILY" "$ROUTE" || true
            done
            return 1
        fi
    done

    bbr_cwnd_write_persistence "$FAMILIES" "$VAL" "$RWND" || {
        error "initcwnd 已立即生效，但持久化配置未完成"
        return 1
    }
    if [ "$RWND" -gt 0 ]; then
        info "initcwnd=${VAL}、initrwnd=${RWND} 已应用到 IPv${FAMILIES// /+IPv}，重启后自动生效 ✓"
    else
        info "initcwnd=${VAL} 已应用到 IPv${FAMILIES// /+IPv}，initrwnd 保持内核默认 ✓"
    fi
}

# ── BBR 主菜单 ────────────────────────────────────────────

# ── TCP 通用预设与代理/线路场景（不测速）────────────────
quench_tcp_profile() {
    local PROFILE="${1:-balanced}"
    local RMEM WMEM NOTSENT LABEL BUF_MB MEM_MB BUFFER_CAP
    MEM_MB=$(bbr_physical_memory_mb)
    if [ "$MEM_MB" -le 0 ]; then
        warn "无法读取物理内存，按 512MB 保守计算"
        MEM_MB=512
    fi
    case "$PROFILE" in
        balanced)
            if [ "$MEM_MB" -lt 512 ]; then
                RMEM=16777216; BUF_MB=16
            elif [ "$MEM_MB" -lt 1024 ]; then
                RMEM=33554432; BUF_MB=32
            else
                RMEM=67108864; BUF_MB=64
            fi
            NOTSENT=262144
            LABEL="通用建站 / 混合服务 — 网站/API/日常综合（均衡）" ;;
        latency)
            if [ "$MEM_MB" -lt 1024 ]; then RMEM=16777216; BUF_MB=16
            else RMEM=33554432; BUF_MB=32
            fi
            NOTSENT=131072
            LABEL="低延迟交互 — SSH/游戏/远程桌面/小包优先" ;;
        throughput)
            if [ "$MEM_MB" -lt 1024 ]; then
                RMEM=33554432;   BUF_MB=32
            elif [ "$MEM_MB" -lt 2048 ]; then
                RMEM=67108864;   BUF_MB=64
            elif [ "$MEM_MB" -lt 4096 ]; then
                RMEM=134217728;  BUF_MB=128
            else
                RMEM=268435456;  BUF_MB=256
            fi
            NOTSENT=2097152
            LABEL="高吞吐传输 — 大带宽/万兆/下载上传优先" ;;
        relay)
            if [ "$MEM_MB" -lt 1024 ]; then
                RMEM=16777216;  BUF_MB=16
            elif [ "$MEM_MB" -lt 2048 ]; then
                RMEM=33554432;  BUF_MB=32
            elif [ "$MEM_MB" -lt 4096 ]; then
                RMEM=67108864; BUF_MB=64
            elif [ "$MEM_MB" -lt 8192 ]; then
                RMEM=134217728; BUF_MB=128
            else
                RMEM=268435456; BUF_MB=256
            fi
            NOTSENT=262144
            LABEL="中转机 — 双向流量/大并发/均衡延迟与吞吐" ;;
        landing)
            if [ "$MEM_MB" -lt 1024 ]; then
                RMEM=33554432;   BUF_MB=32
            elif [ "$MEM_MB" -lt 2048 ]; then
                RMEM=67108864;  BUF_MB=64
            elif [ "$MEM_MB" -lt 4096 ]; then
                RMEM=134217728;  BUF_MB=128
            else
                RMEM=268435456;  BUF_MB=256
            fi
            NOTSENT=2097152
            LABEL="落地机 — 跨境上行/大缓冲吃满带宽" ;;
        line_landing)
            if [ "$MEM_MB" -lt 1024 ]; then
                RMEM=16777216;  BUF_MB=16
            elif [ "$MEM_MB" -lt 2048 ]; then
                RMEM=33554432;  BUF_MB=32
            elif [ "$MEM_MB" -lt 4096 ]; then
                RMEM=67108864; BUF_MB=64
            elif [ "$MEM_MB" -lt 8192 ]; then
                RMEM=134217728; BUF_MB=128
            else
                RMEM=268435456; BUF_MB=256
            fi
            NOTSENT=131072
            LABEL="线路落地机 — CN2/IPLC/直连用户/低延迟优先" ;;
        *) error "未知预设：$PROFILE"; return 1 ;;
    esac

    WMEM=$RMEM
    BUFFER_CAP=$(bbr_buffer_cap_bytes "$MEM_MB" "$PROFILE") || return 1
    if [ "$RMEM" -gt "$BUFFER_CAP" ]; then
        warn "预设缓冲区 ${BUF_MB}MB 超过当前场景的内存预算，已自动降级"
        RMEM=$BUFFER_CAP
        WMEM=$BUFFER_CAP
        BUF_MB=$(( RMEM / 1048576 ))
    fi

    bbr_confirm_apply "$RMEM" "$WMEM" "$NOTSENT" "$LABEL" "$BUF_MB" "$PROFILE"
}

# ── 智能 TCP 调优向导 ────────────────────────────────────
bbr_recommend_profile() {
    local MEM_MB="$1"
    if [ "$MEM_MB" -lt 768 ]; then
        echo latency
    elif [ "$MEM_MB" -lt 4096 ]; then
        echo balanced
    else
        echo throughput
    fi
}

bbr_smart_wizard() {
    print_header "高级场景预设（不测速，不修改 BBR/FQ 或 tc）"
    local MEM_MB KERNEL CUR_CC
    MEM_MB=$(bbr_physical_memory_mb)
    KERNEL=$(uname -r 2>/dev/null || echo "未知")
    CUR_CC=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "未知")

    menu_group "当前环境"
    echo -e "  内存：${GREEN}${MEM_MB}MB${NC}  内核：${GREEN}${KERNEL}${NC}  拥塞控制：${GREEN}${CUR_CC}${NC}"
    echo ""
    menu_div
    menu_group "通用预设"
    menu_item "1" "通用建站 / 混合服务  ${DIM}均衡，默认推荐${NC}"
    menu_item "2" "低延迟交互  ${DIM}SSH / 游戏 / 远程桌面${NC}"
    menu_item "3" "高吞吐传输  ${DIM}大带宽优先${NC}"
    echo ""
    menu_group "代理与线路场景"
    menu_item "4" "中转机  ${DIM}双向转发 / 大并发${NC}"
    menu_item "5" "落地机  ${DIM}跨境上行 / 大缓冲${NC}"
    menu_item "6" "线路落地机  ${DIM}低延迟优先${NC}"
    echo ""
    menu_item "7" "自动推荐  ${DIM}根据内存智能选择${NC}"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    menu_div
    echo ""
    read -rp "$(ui_prompt '选择预设 [0-7]: ')" CH

    local PROFILE=""
    case "$CH" in
        1) PROFILE="balanced" ;;
        2) PROFILE="latency" ;;
        3) PROFILE="throughput" ;;
        4) PROFILE="relay" ;;
        5) PROFILE="landing" ;;
        6) PROFILE="line_landing" ;;
        7)
            PROFILE=$(bbr_recommend_profile "$MEM_MB")
            case "$PROFILE" in
                latency) warn "小内存机器，推荐低延迟/轻量参数" ;;
                balanced) info "内存低于 4GB，推荐均衡模式" ;;
                throughput) info "内存达到 4GB，推荐高吞吐模式" ;;
            esac
            ;;
        0) return ;;
        00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return ;;
    esac

    quench_tcp_profile "$PROFILE" || return 1
}


# ── 检测是否有 sysctl 写入权限 ───────────────────────────
has_sysctl_write() {
    local CUR
    CUR=$(sysctl -n net.ipv4.tcp_fin_timeout 2>/dev/null) || return 1
    [ -n "$CUR" ] || return 1
    # 写回原值来测试权限，避免探测动作改变系统 TCP 参数。
    sysctl -w "net.ipv4.tcp_fin_timeout=${CUR}" > /dev/null 2>&1 && return 0
    return 1
}

# ── 检测内核是否支持 BBR ─────────────────────────────────
bbr_check_kernel() {
    # 1. 检测内核版本 >= 4.9
    local KVER KMAJ KMIN
    KVER=$(uname -r 2>/dev/null | grep -oE '^[0-9]+\.[0-9]+')
    KMAJ=$(echo "$KVER" | cut -d. -f1)
    KMIN=$(echo "$KVER" | cut -d. -f2)
    if [ "${KMAJ:-0}" -lt 4 ] || { [ "${KMAJ:-0}" -eq 4 ] && [ "${KMIN:-0}" -lt 9 ]; }; then
        error "内核版本 $(uname -r) 低于 4.9，不支持 BBR"
        echo -e "  ${DIM}Alpine: apk add linux-lts 或升级内核${NC}"
        return 1
    fi

    # 2. 检测 tcp_bbr 模块是否可用
    if lsmod 2>/dev/null | grep -q "tcp_bbr"; then
        return 0  # 已加载
    fi

    # 尝试加载模块
    if modprobe tcp_bbr 2>/dev/null; then
        info "tcp_bbr 模块已加载 ✓"
        return 0
    fi

    # Alpine 上安装/切换内核包通常需要重启，交给用户确认后再动系统包。
    if command -v apk &>/dev/null; then
        warn "tcp_bbr 模块未加载。Alpine 可能需要安装/切换内核包并重启。"
        ui_read_yes_no APK_KERNEL "  尝试安装 linux-lts 或 linux-virt？(y/N，默认N): " n || return 1
        [ -z "$APK_KERNEL" ] && APK_KERNEL="n"
        if echo "$APK_KERNEL" | grep -qiE '^y(es)?$'; then
            apk add --no-cache linux-lts 2>/dev/null || apk add --no-cache linux-virt 2>/dev/null || true
            modprobe tcp_bbr 2>/dev/null && { info "tcp_bbr 模块已加载 ✓"; return 0; }
            warn "内核包安装后通常需要 reboot 才会生效"
        fi
    fi

    # 检查 sysctl 是否已设置 bbr（有些内核内置不需要模块）
    if sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null | grep -q bbr; then
        return 0
    fi

    error "当前内核不支持 BBR（tcp_bbr 模块未找到）"
    echo -e "  ${DIM}Alpine 解决方案：${NC}"
    echo -e "  ${DIM}  apk add linux-lts && reboot${NC}"
    echo -e "  ${DIM}或检查：/proc/sys/net/ipv4/tcp_available_congestion_control${NC}"
    return 1
}

bbr_diagnose() {
    print_header "网络性能诊断"
    local DEV TC_BIN KERNEL CC AVAIL QDISC ACTIVE_QDISC RATE SYSCTL_WRITABLE SERVICE_STATE QDISCS
    DEV=$(default_iface)
    TC_BIN=$(command -v tc 2>/dev/null || true)
    KERNEL=$(uname -r 2>/dev/null || echo "未知")
    CC=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "未知")
    AVAIL=$(sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null || echo "未知")
    QDISC=$(sysctl -n net.core.default_qdisc 2>/dev/null || echo "未知")
    RATE="未设置"

    if [ -n "$DEV" ] && [ -n "$TC_BIN" ]; then
        RATE=$(bbr_tc_rate_display "$DEV" "$TC_BIN")
        QDISCS=$($TC_BIN qdisc show dev "$DEV" 2>/dev/null || true)
        ACTIVE_QDISC=$(bbr_tc_root_line "$QDISCS")
    fi
    [ -n "$ACTIVE_QDISC" ] || ACTIVE_QDISC="未知"

    SYSCTL_WRITABLE="否"
    has_sysctl_write && SYSCTL_WRITABLE="是"

    SERVICE_STATE="未安装"
    if systemd_available && [ -f "$SERVICE_TC" ]; then
        SERVICE_STATE=$(systemctl is-enabled quench-tc-fq 2>/dev/null || echo "已安装未启用")
    elif [ -f "$SERVICE_TC_INIT" ]; then
        if command -v rc-service >/dev/null 2>&1 && rc-service quench-tc-fq status >/dev/null 2>&1; then
            SERVICE_STATE="已启用"
        else
            SERVICE_STATE="已安装未运行"
        fi
    fi

    echo -e "  内核版本: ${BOLD}${KERNEL}${NC}"
    echo -e "  默认网卡: ${BOLD}${DEV:-未知}${NC}"
    echo -e "  tc 命令: ${BOLD}${TC_BIN:-未安装}${NC}"
    echo -e "  拥塞算法: ${BOLD}${CC}${NC}"
    echo -e "  可用算法: ${BOLD}${AVAIL}${NC}"
    echo -e "  新接口默认 qdisc: ${BOLD}${QDISC}${NC}"
    echo -e "  ${DEV:-当前接口} 实际 root qdisc: ${BOLD}${ACTIVE_QDISC}${NC}"
    echo -e "  tc 限速: ${BOLD}${RATE}${NC}"
    echo -e "  tc-fq 服务: ${BOLD}${SERVICE_STATE}${NC}"
    echo -e "  sysctl 可写: ${BOLD}${SYSCTL_WRITABLE}${NC}"

    [ "$CC" = "bbr" ] || warn "当前未启用 BBR 拥塞算法"
    echo "$AVAIL" | grep -qw bbr || warn "可用拥塞算法里没有 bbr，可能需要升级/切换内核"
    if [ "$QDISC" != "fq" ]; then
        if bbr_kernel_at_least 4 20; then
            warn "新接口默认队列不是 fq；现代 BBR 仍有内部 pacing，但 fq 在高负载下通常更稳定"
        else
            warn "内核低于 4.20 且默认队列不是 fq，BBR pacing 可能不完整"
        fi
    fi
    if [ -f "$SYSCTL_FILE" ] && grep -q '^# skipped unsupported:' "$SYSCTL_FILE"; then
        warn "检测到不支持的 sysctl 参数已被注释："
        grep '^# skipped unsupported:' "$SYSCTL_FILE" | sed 's/^/    /'
    fi
    if command -v nstat >/dev/null 2>&1; then
        echo ""
        echo -e "  ${BOLD}累计网络错误计数${NC}"
        nstat -az TcpRetransSegs UdpInErrors UdpRcvbufErrors UdpSndbufErrors 2>/dev/null | sed 's/^/  /'
    fi
    if [ -n "$DEV" ] && [ -n "$TC_BIN" ]; then
        echo ""
        echo -e "  ${BOLD}当前 qdisc 统计${NC}"
        "$TC_BIN" -s qdisc show dev "$DEV" 2>/dev/null | sed 's/^/  /' || true
    fi
    echo ""
    echo -e "  ${DIM}拥塞控制变更只影响新建 TCP 连接；诊断时请重新建立测试连接。${NC}"
}

bbr_menu() {
    # Menu entry must stay read-only for the preview/diagnostic actions.
    # Mutating actions run their own dependency and write-permission preflight.
    local _BBR_NO_SYSCTL=0
    if ! command -v sysctl >/dev/null 2>&1 || [ ! -w /proc/sys/net/ipv4/tcp_fin_timeout ]; then
        _BBR_NO_SYSCTL=1
    fi
    # 进入菜单是只读动作：只提示运行值与保存值不一致，恢复由用户在 tc 子菜单明确触发。
    if [ -s "$TC_STATE_FILE" ] && ! bbr_tc_saved_matches_runtime 2>/dev/null; then
        warn "已保存的 tc 限速与当前运行值不一致；如需恢复，请进入「tc 出口整形 → 6」手动应用"
    fi
    while true; do
        print_header "网络性能调优"
        bbr_print_status
        if [ "$_BBR_NO_SYSCTL" -eq 1 ]; then
            echo ""
            echo -e "  ${YELLOW}${BOLD}⚠ 未检测到可写的 sysctl 接口或缺少 sysctl 工具${NC}"
            echo -e "  ${DIM}仍可进行只读演练/冲突检查；实际修改时将单独预检${NC}"
        fi
        echo ""
        menu_div
        menu_group "基础拥塞控制"
        menu_item "b" "只启用 BBR＋FQ  ${DIM}不设置限速或额外参数${NC}"
        echo ""
        menu_group "实测优先"
        menu_item "1" "实测调优向导  ${DIM}参数 → 扫描 → 自动整形 → 验证，推荐${NC}"
        menu_item "v" "只验证性能  ${DIM}不修改配置或队列${NC}"
        menu_group "高级参数设置（不测速）"
        menu_pair "2" "手填带宽 / RTT 计算" "3" "手动配置"
        menu_item "p" "场景预设  ${DIM}不代表实测最优${NC}"
        menu_item "e" "参数演练  ${DIM}只看方案与差异，不测速、不修改${NC}"
        echo ""
        menu_group "独立整形与路由"
        menu_pair "4" "tc 出口整形" "5" "initcwnd 设置"
        echo ""
        menu_group "维护"
        menu_pair "6" "备份网络配置" "7" "还原时间戳备份"
        menu_item "8" "网络性能诊断"
        menu_item "c" "sysctl 配置来源与冲突（只读）"
        menu_item "9" "恢复首次调优前状态" "$YELLOW"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div
        echo ""
        read -rp "$(ui_prompt '选择操作 [b / v / p / e / c / 0-9]: ')" CH

        case "$CH" in
            b|B) bbr_enable_core ;;
            1) bbr_measure_menu tune ;;
            v|V) bbr_measure_menu verify ;;
            p|P) bbr_smart_wizard ;;
            e|E) bbr_plan_menu ;;
            c|C) bbr_conflicts_menu ;;
            2) bbr_menu_auto ;;
            3) bbr_menu_manual ;;
            4) bbr_menu_tc ;;
            5) bbr_menu_initcwnd ;;
            6) bbr_backup_sysctl ;;
            7) bbr_restore_sysctl ;;
            8) bbr_diagnose ;;
            9) bbr_restore_initial_baseline ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac

        [ "${CH}" != "0" ] && ui_pause
    done
}
# Quench 实测限速器扫描。采样状态只在本轮向导子 shell 内使用。
# 扫描阶段只写结果；持久化整形由向导统一处理。
# 参数公式及扫描流程按 tcpfit v0.5.9（38fbf5af30daf87735f2ffbc5e0905033ee2b86e）适配。
# https://github.com/Kylin010/tcpfit
#
# MIT License
# Copyright (c) 2026 Kylin010
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

bbr_sweep_finish() {
    local STATUS="$1" BW="$2" GOOD="$3" KNEE="${4:-}" RATE="${5:-}"
    bbr_calibration_write_result "$STATUS" "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" \
        "$QUENCH_PERF_FAMILY" "$BW" "$GOOD" "$KNEE" "$RATE" || return 1
    bbr_calibration_restore_qdisc || return 1
    QUENCH_PERF_RESTORE=0
}

bbr_sweep_sample() {
    bbr_calibration_measure "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" "$QUENCH_PERF_FAMILY" 12 "${1:-1}" "$2" || return 1
    bbr_measure_record "$2" "${1:-1}" 12
}

bbr_sweep_spike() {
    bbr_calibration_is_spike "$1" "${QUENCH_SWEEP_BASE:-0}"
}

# 粗/细扫共用判定：超过 0.1% / 五倍本底（阈值封顶 1%）时复核，三次至少两次。
bbr_sweep_range() {
    local LOW="$1" HIGH="$2" STEP="$3" RATE HITS TRY CLEAN_RATE CLEAN_LOSS CLEAN_RETRANS MIN_LOSS
    [ "$LOW" -le "$HIGH" ] || return 0
    RATE=$LOW
    while [ "$RATE" -le "$HIGH" ]; do
        bbr_measure_route_check || return 1
        if ! bbr_calibration_apply_shaper "$QUENCH_PERF_DEV" "$RATE" "$BBR_CAL_TC_BIN"; then
            QUENCH_SWEEP_INCOMPLETE=1
            warn "${RATE}Mbps 临时整形失败，本档不能计入已验证范围"
            return 1
        elif ! bbr_sweep_sample 1 "scan-${RATE}"; then
            QUENCH_SWEEP_INCOMPLETE=1
            warn "${RATE}Mbps 未取得有效样本"
        else
            if [ -z "$QUENCH_SWEEP_BASE" ] && awk -v l="$BBR_CAL_LOSS" 'BEGIN {exit !(l<=0.1)}'; then
                QUENCH_SWEEP_BASE=$BBR_CAL_LOSS
            fi
            if bbr_sweep_spike "$BBR_CAL_LOSS"; then
                HITS=1; MIN_LOSS=$BBR_CAL_LOSS; CLEAN_RATE=""; CLEAN_LOSS=""; CLEAN_RETRANS=""
                for TRY in 2 3; do
                    sleep 3
                    bbr_sweep_sample 1 "recheck-${RATE}-${TRY}" || continue
                    if awk -v a="$BBR_CAL_LOSS" -v b="$MIN_LOSS" 'BEGIN {exit !(a<b)}'; then MIN_LOSS=$BBR_CAL_LOSS; fi
                    if bbr_sweep_spike "$BBR_CAL_LOSS"; then HITS=$((HITS+1))
                    else
                        CLEAN_RATE=$BBR_CAL_RECEIVER; CLEAN_LOSS=$BBR_CAL_LOSS; CLEAN_RETRANS=$BBR_CAL_RETRANS
                        [ -n "$QUENCH_SWEEP_BASE" ] || QUENCH_SWEEP_BASE=$CLEAN_LOSS
                    fi
                done
                if [ "$HITS" -ge 2 ]; then
                    QUENCH_SWEEP_BROKE=$RATE; QUENCH_SWEEP_SPIKE_MIN=$MIN_LOSS
                    info "${RATE}Mbps：${HITS}/3 次出现重传跳变"
                    return 0
                fi
                if [ -z "$CLEAN_RATE" ]; then
                    QUENCH_SWEEP_INCOMPLETE=1
                    RATE=$((RATE+STEP)); sleep 3; continue
                fi
                BBR_CAL_RECEIVER=$CLEAN_RATE; BBR_CAL_LOSS=$CLEAN_LOSS; BBR_CAL_RETRANS=$CLEAN_RETRANS
            fi
            printf '  %sMbps → 接收 %sMbps，重传 %s，估算比例 %s%%\n' "$RATE" "$BBR_CAL_RECEIVER" "$BBR_CAL_RETRANS" "$BBR_CAL_LOSS"
            if awk -v g="$BBR_CAL_RECEIVER" -v r="$RATE" -v l="$BBR_CAL_LOSS" 'BEGIN {exit !(g<r*0.7 && l<=0.1)}'; then
                QUENCH_SWEEP_SLOW=$((QUENCH_SWEEP_SLOW+1))
                if [ "$QUENCH_SWEEP_SLOW" -ge 3 ]; then QUENCH_SWEEP_TOO_SLOW=1; return 0; fi
            else QUENCH_SWEEP_SLOW=0; fi
            QUENCH_SWEEP_LAST=$RATE
        fi
        [ "$RATE" -lt "$HIGH" ] || break
        RATE=$((RATE+STEP)); [ "$RATE" -le "$HIGH" ] || RATE=$HIGH
        sleep 3
    done
}

bbr_sweep_run() {
    local BW="$1" GOOD SENDER RETRANS LOSS ATTEMPT AGG LOW HIGH STEP POINTS GB REASON=""
    local KNOWN_BROKE KNOWN_LOSS CONTROL CONTROL_LOSS COARSE_BROKE WIDTH FINE MARGIN RECOMMEND
    QUENCH_SWEEP_BASE=""; QUENCH_SWEEP_LAST=""; QUENCH_SWEEP_BROKE=""; QUENCH_SWEEP_SPIKE_MIN=""
    QUENCH_SWEEP_INCOMPLETE=0; QUENCH_SWEEP_SLOW=0; QUENCH_SWEEP_TOO_SLOW=0
    bbr_measure_queue_guard "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" || return 1
    bbr_calibration_capture_qdisc "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" || return 1
    QUENCH_PERF_RESTORE=1
    bbr_calibration_write_result RUNNING "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" "$QUENCH_PERF_FAMILY" "$BW" 0 || return 1
    bbr_calibration_set_fq "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" || return 1
    if ! bbr_sweep_sample 1 unshaped; then
        bbr_sweep_finish ERROR "$BW" 0 || return 1
        return 2
    fi
    GOOD=$BBR_CAL_RECEIVER; SENDER=$BBR_CAL_SENDER; RETRANS=$BBR_CAL_RETRANS; LOSS=$BBR_CAL_LOSS
    if [ "$BW" -lt 2500 ] && awk -v g="$GOOD" -v b="$BW" 'BEGIN {exit !(g<b*0.7)}'; then
        for ATTEMPT in 2 3; do
            sleep 3
            bbr_sweep_sample 1 "unshaped-${ATTEMPT}" || continue
            if awk -v now="$BBR_CAL_RECEIVER" -v best="$GOOD" 'BEGIN {exit !(now>best)}'; then
                GOOD=$BBR_CAL_RECEIVER; SENDER=$BBR_CAL_SENDER; RETRANS=$BBR_CAL_RETRANS; LOSS=$BBR_CAL_LOSS
            fi
        done
    fi
    if [ "$BW" -ge 2500 ] && awk -v g="$GOOD" -v l="$LOSS" 'BEGIN {exit !(g<=10000 && l>0.1)}'; then
        if bbr_sweep_sample 8 unshaped-aggregate; then
            AGG=$BBR_CAL_RECEIVER
            if awk -v g="$AGG" 'BEGIN {exit !(g>10000)}'; then
                bbr_sweep_finish ABOVE_CAP "$BW" "$AGG"; return $?
            fi
            if awk -v l="$BBR_CAL_LOSS" 'BEGIN {exit !(l<=0.1)}'; then
                if awk -v g="$AGG" -v b="$BW" 'BEGIN {exit !(g<b*0.7)}'; then
                    bbr_sweep_finish INCONCLUSIVE "$BW" "$AGG"
                else bbr_sweep_finish NO_KNEE "$BW" "$AGG"; fi
                return $?
            fi
        fi
    fi
    if awk -v g="$GOOD" 'BEGIN {exit !(g>10000)}'; then bbr_sweep_finish ABOVE_CAP "$BW" "$GOOD"; return $?; fi
    if awk -v l="$LOSS" 'BEGIN {exit !(l<=0.1)}'; then
        if awk -v g="$GOOD" -v b="$BW" 'BEGIN {exit !(g<b*0.7)}'; then
            bbr_sweep_finish INCONCLUSIVE "$BW" "$GOOD"
        else bbr_sweep_finish NO_KNEE "$BW" "$GOOD"; fi
        return $?
    fi
    BBR_CAL_RECEIVER=$GOOD; BBR_CAL_SENDER=$SENDER; BBR_CAL_RETRANS=$RETRANS; BBR_CAL_LOSS=$LOSS
    LOW=$(awk -v g="$GOOD" 'BEGIN {v=int(g*0.95); if(v<1)v=1; print v}')
    HIGH=$(awk -v g="$GOOD" -v l="$LOSS" 'BEGIN {k=1.25+l/100*2; if(k>2.5)k=2.5; v=int(g*k); if(v>10000)v=10000; print v}')
    [ "$HIGH" -gt "$LOW" ] || HIGH=$((LOW+2))
    STEP=$(awk -v lo="$LOW" -v hi="$HIGH" 'BEGIN {s=int((hi-lo)/10+0.5); if(s<1)s=1; print s}')
    POINTS=$(((HIGH-LOW)/STEP+10))
    GB=$(awk -v p="$POINTS" -v lo="$LOW" -v hi="$HIGH" 'BEGIN {printf "%.0f",p*(lo+hi)/2*12/8/1024}')
    if awk -v g="$GOOD" -v n="$BW" 'BEGIN {exit !(g>n*3)}'; then REASON=over
    elif awk -v g="$GB" -v a="${QUENCH_PERF_AGREED_GB:-0}" 'BEGIN {exit !(g>50 && (a==0 || g>a*1.5))}'; then REASON=large; fi
    if [ -n "$REASON" ]; then
        warn "按实际吞吐推算，扫描约 ${GB}GiB，超过先前预期"
        if ! bbr_measure_yes "继续扫描？(y/N，取消也会跳过后续验证):" n; then
            bbr_sweep_finish CANCELLED "$BW" "$GOOD"; return $?
        fi
    fi
    info "扫描 ${LOW}-${HIGH}Mbps，步长 ${STEP}Mbps；每档 12 秒，冷却 15 秒后开始"
    sleep 15
    bbr_sweep_range "$LOW" "$HIGH" "$STEP" || return 1
    if [ -z "$QUENCH_SWEEP_LAST" ] && [ -n "$QUENCH_SWEEP_BROKE" ]; then
        KNOWN_BROKE=$QUENCH_SWEEP_BROKE; KNOWN_LOSS=$QUENCH_SWEEP_SPIKE_MIN
        for ATTEMPT in 1 2 3; do
            CONTROL=$((KNOWN_BROKE*3/4)); [ "$CONTROL" -ge 1 ] || CONTROL=1
            [ "$CONTROL" -lt "$KNOWN_BROKE" ] || break
            QUENCH_SWEEP_LAST=""; QUENCH_SWEEP_BROKE=""; QUENCH_SWEEP_BASE=""; QUENCH_SWEEP_SPIKE_MIN=""
            bbr_sweep_range "$CONTROL" "$CONTROL" 1 || return 1
            if [ -n "$QUENCH_SWEEP_LAST" ]; then QUENCH_SWEEP_BROKE=$KNOWN_BROKE; break; fi
            CONTROL_LOSS=$QUENCH_SWEEP_SPIKE_MIN
            if [ -n "$CONTROL_LOSS" ] && [ -n "$KNOWN_LOSS" ] && awk -v a="$CONTROL_LOSS" -v b="$KNOWN_LOSS" 'BEGIN {
                d=a-b; if(d<0)d=-d; exit !(a<=0.5 && b<=0.5 && d<=0.1)
            }'; then
                QUENCH_SWEEP_BASE=$(awk -v a="$CONTROL_LOSS" -v b="$KNOWN_LOSS" 'BEGIN {print (a<b?a:b)}')
                QUENCH_SWEEP_LAST=$CONTROL; QUENCH_SWEEP_BROKE=""
                bbr_sweep_range "$KNOWN_BROKE" "$HIGH" "$STEP" || return 1
                break
            fi
            [ -n "$CONTROL_LOSS" ] || break
            KNOWN_BROKE=$CONTROL; KNOWN_LOSS=$CONTROL_LOSS
        done
    fi
    if [ "$QUENCH_SWEEP_TOO_SLOW" = 1 ]; then
        warn "连续三档低于目标 70%，可能是对端、路径或本机 HTB 性能不足"
        bbr_sweep_finish INCONCLUSIVE "$BW" "$GOOD"; return $?
    fi
    if [ -n "$QUENCH_SWEEP_LAST" ] && [ -n "$QUENCH_SWEEP_BROKE" ]; then
        COARSE_BROKE=$QUENCH_SWEEP_BROKE; WIDTH=$((COARSE_BROKE-QUENCH_SWEEP_LAST))
        if [ "$WIDTH" -gt 1 ]; then
            FINE=$((STEP/4)); [ "$FINE" -ge $(((WIDTH+7)/8)) ] || FINE=$(((WIDTH+7)/8))
            [ "$FINE" -ge 1 ] || FINE=1
            QUENCH_SWEEP_BROKE=""
            bbr_sweep_range "$((QUENCH_SWEEP_LAST+FINE))" "$((COARSE_BROKE-FINE))" "$FINE" || return 1
            [ -n "$QUENCH_SWEEP_BROKE" ] || QUENCH_SWEEP_BROKE=$COARSE_BROKE
        fi
    fi
    if [ "$QUENCH_SWEEP_INCOMPLETE" = 1 ] || [ "$QUENCH_SWEEP_TOO_SLOW" = 1 ] || [ -z "$QUENCH_SWEEP_LAST" ]; then
        bbr_sweep_finish INCONCLUSIVE "$BW" "$GOOD"; return $?
    fi
    if [ -z "$QUENCH_SWEEP_BROKE" ]; then bbr_sweep_finish OUT_OF_RANGE "$BW" "$GOOD"; return $?; fi
    MARGIN=$(bbr_calibration_margin "$BW") || return 1
    RECOMMEND=$((QUENCH_SWEEP_LAST-MARGIN)); [ "$RECOMMEND" -ge 1 ] || RECOMMEND=$QUENCH_SWEEP_LAST
    info "干净上限 ${QUENCH_SWEEP_LAST}Mbps，按带宽档位退让 ${MARGIN}Mbps，建议 ${RECOMMEND}Mbps"
    bbr_sweep_finish KNEE "$BW" "$GOOD" "$QUENCH_SWEEP_LAST" "$RECOMMEND"
}
# ══════════════════════════════════════════════════════════
#  实测调优：出口带宽测量与业务 RTT 分离，不把预设当实测结果。
#  所有持久化操作仍经过 bbr/事务模块；测速不执行对端提供的内容。
# ══════════════════════════════════════════════════════════
QUENCH_PERF_REPORT_DIR="/var/lib/quench/performance"

bbr_measure_uint() {
    case "${1:-}" in ''|*[!0-9]*) return 1 ;; esac
    [ "${#1}" -le 7 ] && [ "$1" -ge "$2" ] && [ "$1" -le "$3" ]
}

bbr_measure_yes() {
    local ANSWER
    ui_read_yes_no ANSWER "  $1 " "${2:-n}" || return 1
    [ "$ANSWER" = y ]
}

bbr_measure_dependencies() {
    local TOOL
    for TOOL in iperf3 timeout ip tc; do
        if [ "$TOOL" = iperf3 ] && [ "${QUENCH_PERF_HAVE_IPERF:-1}" = 0 ]; then continue; fi
        command -v "$TOOL" >/dev/null 2>&1 && continue
        if ! bbr_measure_yes "需要安装 ${TOOL}，继续？(Y/n):" y; then
            if [ "$TOOL" = iperf3 ]; then QUENCH_PERF_HAVE_IPERF=0; continue; fi
            return 1
        fi
        case "$TOOL" in
            iperf3) pkg_install iperf3 || { QUENCH_PERF_HAVE_IPERF=0; continue; } ;;
            timeout) pkg_install coreutils || return 1 ;;
            ip|tc) pkg_install iproute2 || return 1 ;;
        esac
        command -v "$TOOL" >/dev/null 2>&1 || { error "请手动安装 ${TOOL}"; return 1; }
    done
}

# 仅提供候选，不承诺公共节点可用或容量足够；必须先获测速许可再调用。
bbr_measure_peer_pool() {
    printf '%s\n' \
        speedtest.hkg12.hk.leaseweb.net speedtest.sin1.sg.leaseweb.net \
        speedtest.tyo11.jp.leaseweb.net speedtest.syd12.au.leaseweb.net \
        speedtest.fra1.de.leaseweb.net speedtest.ams2.nl.leaseweb.net \
        speedtest.lon12.uk.leaseweb.net speedtest.lax12.us.leaseweb.net \
        speedtest.sea11.us.leaseweb.net speedtest.dal13.us.leaseweb.net \
        speedtest.nyc1.us.leaseweb.net sgp.proof.ovh.net \
        ams.speedtest.clouvider.net lon.speedtest.clouvider.net \
        speedtest.sfo12.us.leaseweb.net speedtest.chi11.us.leaseweb.net \
        speedtest.mia11.us.leaseweb.net speedtest.mtl2.ca.leaseweb.net
}

# 仅为内置公共候选列出服务端口；用户填写的主机严格使用指定端口。
bbr_measure_peer_ports() {
    case "$1" in
        *.clouvider.net) printf '%s\n' 5201 5202 5203 5204 5205 5206 5207 5208 5209 5200 ;;
        *) printf '%s\n' 5201 5202 5203 5204 5205 5206 5207 5208 5209 5210 ;;
    esac
}

bbr_measure_default_family() {
    if [ -z "$(ip -4 route show default 2>/dev/null)" ] && [ -n "$(ip -6 route show default 2>/dev/null)" ]; then
        printf '6\n'
    else
        printf '4\n'
    fi
}

bbr_measure_log() {
    [ -n "${QUENCH_PERF_REPORT:-}" ] || return 0
    printf '%s\n' "$*" >> "$QUENCH_PERF_REPORT/connections.log"
}

bbr_measure_error_kind() {
    if [ "$2" = 124 ]; then printf 'timeout\n'
    elif grep -qiE 'server is busy|server busy' "$1"; then printf 'busy\n'
    elif grep -qiE 'connect|refused|unreachable|timed out|control (socket|message)|broken pipe|reset by peer' "$1"; then printf 'connection\n'
    else printf 'other\n'; fi
}

bbr_measure_log_result() {
    local FILE="$1" LABEL="$2" PEER="$3" PORT="$4" RC="$5"
    [ -n "${QUENCH_PERF_REPORT:-}" ] || return 0
    bbr_measure_log "[$LABEL] peer=$PEER port=$PORT exit=$RC" || return 1
    cat "$FILE" >> "$QUENCH_PERF_REPORT/connections.log"
}

# DNS/ICMP 最多 18 路，短 TCP 连接每批最多 4 路。退出时等有硬超时的
# 当前批次收尾（DNS/ICMP 最多 20 秒），再删除临时目录，不留下后台测速。
bbr_measure_probe_wait() {
    local PID
    for PID in ${QUENCH_PERF_PROBE_PIDS:-}; do wait "$PID" 2>/dev/null || true; done
    QUENCH_PERF_PROBE_PIDS=""
}

# 固定协议族和字面地址，后续 ping、route get、iperf 必须使用同一个目标。
bbr_measure_resolve() {
    local HOST="$1" FAMILY="$2" ADDR LOOKUP OUTPUT
    bbr_calibration_host_valid "$HOST" || return 1
    if ip_address_valid "$FAMILY" "$HOST" 2>/dev/null; then
        case "$HOST" in ::ffff:*|::FFFF:*) return 1 ;; esac
        printf '%s\n' "$HOST"; return 0
    fi
    LOOKUP=ahostsv4; [ "$FAMILY" != 6 ] || LOOKUP=ahostsv6
    OUTPUT=$(timeout 5 getent "$LOOKUP" "$HOST" 2>/dev/null || true)
    [ -n "$OUTPUT" ] || OUTPUT=$(timeout 5 getent hosts "$HOST" 2>/dev/null || true)
    while read -r ADDR _; do
        case "$ADDR" in ::ffff:*|::FFFF:*) continue ;; esac
        if ip_address_valid "$FAMILY" "$ADDR" 2>/dev/null; then
            printf '%s\n' "$ADDR"; return 0
        fi
    done <<< "$OUTPUT"
    error "无法解析 ${HOST} 的 IPv${FAMILY} 地址；可直接填写对应协议的 IP" >&2
    return 1
}

bbr_measure_rtt() {
    local ADDR="$1" FAMILY="$2" OUTPUT
    if ! OUTPUT=$(LC_ALL=C timeout 5 ping "-$FAMILY" -n -c 2 "$ADDR" 2>&1); then
        # 一些 BusyBox ping 不支持 -4/-6；IPv6 使用独立 ping6。
        case "$OUTPUT" in
            *'invalid option'*|*'unrecognized option'*|*'illegal option'*)
                if [ "$FAMILY" = 4 ]; then
                    OUTPUT=$(LC_ALL=C timeout 5 ping -n -c 2 "$ADDR" 2>/dev/null) || return 1
                else
                    OUTPUT=$(LC_ALL=C timeout 5 ping6 -n -c 2 "$ADDR" 2>/dev/null) || return 1
                fi ;;
            *) return 1 ;;
        esac
    fi
    printf '%s\n' "$OUTPUT" | awk '/rtt|round-trip/ {
        sub(/^.*=[[:space:]]*/, ""); split($0, values, "/")
        if (values[2] ~ /^[0-9]+([.][0-9]+)?$/) {printf "%.2f\n",values[2]; found=1; exit}
    } END {if(!found) exit 1}'
}

bbr_measure_peer_ready() {
    # 与正式对端预检一致：3 秒单流，最多 25 秒等待；不扩展自有节点端口。
    local RC=0 KIND
    BBR_CAL_TEMP_FILE=$(quench_mktemp "${TMPDIR:-/tmp}/quench-peer-iperf.XXXXXX") || return 1
    LC_ALL=C timeout 25 iperf3 "-$3" -c "$1" -p "$2" -t 3 -P 1 > "$BBR_CAL_TEMP_FILE" 2>&1 &
    BBR_CAL_IPERF_PID=$!
    wait "$BBR_CAL_IPERF_PID" || RC=$?
    BBR_CAL_IPERF_PID=""
    bbr_measure_log_result "$BBR_CAL_TEMP_FILE" handshake "$1" "$2" "$RC" || RC=1
    if [ "$RC" -ne 0 ]; then
        KIND=$(bbr_measure_error_kind "$BBR_CAL_TEMP_FILE" "$RC")
        warn "${1}:${2} 握手失败（${KIND}）：$(tail -n 1 "$BBR_CAL_TEMP_FILE")"
    fi
    rm -f "$BBR_CAL_TEMP_FILE"; BBR_CAL_TEMP_FILE=""
    return "$RC"
}

bbr_measure_tcp_open() {
    # shellcheck disable=SC2016 # $1/$2 由子 Bash 展开；主机与端口通过参数传入。
    timeout 2 bash -c 'exec 3<>"/dev/tcp/$1/$2"' quench-port "$1" "$2" >/dev/null 2>&1
}

bbr_measure_discover() (
    trap - EXIT INT TERM HUP
    local ADDR RTT
    ADDR=$(bbr_measure_resolve "$1" "$2" 2>/dev/null) || { printf 'dns_failed %s\n' "$1" > "$3.error"; exit 0; }
    RTT=$(bbr_measure_rtt "$ADDR" "$2") || RTT=999999
    printf '%s %s %s\n' "$RTT" "$ADDR" "$1" > "$3"
)

bbr_measure_public_ready() {
    local ADDR="$1" HOST="$2" FAMILY="$3" PORT DIR COUNT=0
    DIR=$(quench_mktemp_d "${TMPDIR:-/tmp}/quench-ports.XXXXXX") || return 1
    # 闭端口不逐个等待 iperf3 的长超时，短连接检查同样限制并发。
    while read -r PORT; do
        (trap - EXIT INT TERM HUP; bbr_measure_tcp_open "$ADDR" "$PORT" && : > "$DIR/$PORT") &
        QUENCH_PERF_PROBE_PIDS="${QUENCH_PERF_PROBE_PIDS:-} $!"
        COUNT=$((COUNT + 1))
        if [ "$((COUNT % 4))" = 0 ]; then bbr_measure_probe_wait; fi
    done < <(bbr_measure_peer_ports "$HOST")
    bbr_measure_probe_wait
    while read -r PORT; do
        if [ ! -f "$DIR/$PORT" ]; then
            bbr_measure_log "[tcp_unreachable] peer=$ADDR port=$PORT" || return 1
            continue
        fi
        if bbr_measure_peer_ready "$ADDR" "$PORT" "$FAMILY"; then
            QUENCH_PERF_PORT=$PORT
            QUENCH_PERF_PORTS=$(bbr_measure_peer_ports "$HOST")
            rm -rf "$DIR"; return 0
        fi
    done < <(bbr_measure_peer_ports "$HOST")
    rm -rf "$DIR"
    return 1
}

bbr_measure_pick_peer() {
    local FAMILY="$1" HOST ADDR RTT DIR FILE COUNT=0 FALLBACK=n
    DIR=$(quench_mktemp_d "${TMPDIR:-/tmp}/quench-peers.XXXXXX") || return 1
    info "并行筛选 18 个公共候选（IPv${FAMILY}）"
    while IFS= read -r HOST; do
        COUNT=$((COUNT + 1))
        bbr_measure_discover "$HOST" "$FAMILY" "$DIR/$COUNT.peer" &
        QUENCH_PERF_PROBE_PIDS="${QUENCH_PERF_PROBE_PIDS:-} $!"
        if [ "$((COUNT % 18))" = 0 ]; then bbr_measure_probe_wait; fi
    done < <(bbr_measure_peer_pool)
    bbr_measure_probe_wait
    : > "$DIR/list" || return 1
    for FILE in "$DIR"/*.peer; do
        [ ! -f "$FILE" ] || cat "$FILE" >> "$DIR/list" || return 1
    done
    for FILE in "$DIR"/*.error; do
        [ ! -f "$FILE" ] || bbr_measure_log "$(cat "$FILE")" || return 1
    done
    # 候选使用独立 fd，保留用户输入供失败后重选对端。
    while read -r RTT ADDR HOST <&3; do
        if awk -v r="$RTT" 'BEGIN {exit !(r>100)}' && [ "$FALLBACK" = n ]; then
            warn "100ms 内没有可用节点；余下节点较远或无法测得 ICMP 延迟，结果可能低估本机容量。"
            info "放宽距离限制，继续尝试最近的候选"
            FALLBACK=y
        fi
        if [ "$RTT" = 999999 ]; then RTT=unknown; fi
        info "检查 iperf3：${HOST}（RTT ${RTT}ms）"
        bbr_measure_log "[candidate] host=$HOST peer=$ADDR rtt_ms=$RTT" || return 1
        if bbr_measure_public_ready "$ADDR" "$HOST" "$FAMILY"; then
            QUENCH_PERF_PEER=$ADDR
            info "选中 ${HOST} → ${ADDR}:${QUENCH_PERF_PORT}（不代表带宽足够）"
            rm -rf "$DIR"; return 0
        fi
    done 3< <(sort -n "$DIR/list")
    rm -rf "$DIR"
    error "未选中可用公共节点；连接原因已记录，也可使用自有 iperf3 节点重试"
    return 1
}

bbr_measure_next_port() {
    local TRIED="$1" PORT
    while read -r PORT; do
        [ -n "$PORT" ] || continue
        case " $TRIED " in *" $PORT "*) continue ;; esac
        if bbr_measure_tcp_open "$QUENCH_PERF_PEER" "$PORT"; then
            printf '%s\n' "$PORT"; return 0
        fi
        bbr_measure_log "[retry_tcp_unreachable] peer=$QUENCH_PERF_PEER port=$PORT" || return 1
    done <<< "${QUENCH_PERF_PORTS:-}"
    return 1
}

bbr_measure_connect() {
    local HOST="$1" PORT="$2" FAMILY="$3" INPUT
    while true; do
        if [ -z "$HOST" ]; then
            bbr_measure_pick_peer "$FAMILY" && return 0
        else
            QUENCH_PERF_PORTS=""
            QUENCH_PERF_PORT=$PORT
            if QUENCH_PERF_PEER=$(bbr_measure_resolve "$HOST" "$FAMILY"); then
                bbr_measure_peer_ready "$QUENCH_PERF_PEER" "$PORT" "$FAMILY" && return 0
                info "等待 3 秒后重试指定端口"; sleep 3
                bbr_measure_peer_ready "$QUENCH_PERF_PEER" "$PORT" "$FAMILY" && return 0
            else
                bbr_measure_log "[dns_failed] host=$HOST family=$FAMILY" || return 1
            fi
        fi
        warn "对端不可用，可以更换节点；尚未修改网络参数"
        while true; do
            read -rp "  新对端（回车重选公共节点，0退出）: " INPUT || return 1
            [ "$INPUT" != 0 ] || return 1
            if [ -z "$INPUT" ]; then HOST=""; PORT=5201; break; fi
            if bbr_measure_endpoint "$INPUT"; then
                HOST=$QUENCH_PERF_INPUT_HOST; PORT=$QUENCH_PERF_INPUT_PORT; break
            fi
            error "主机或端口无效，请重新输入"
        done
    done
}

bbr_measure_sample_retry() {
    local PEER="$1" FIRST="$2" FAMILY="$3" ROUND PORT PORTS SEEN
    FIRST=${QUENCH_PERF_PORT:-$FIRST}
    PORTS="${QUENCH_PERF_PORTS:-}"
    for ((ROUND=1; ROUND<=${QUENCH_PERF_SAMPLE_ROUNDS:-3}; ROUND++)); do
        SEEN=""
        for PORT in $FIRST $PORTS; do
            case " $SEEN " in *" $PORT "*) continue ;; esac
            SEEN="$SEEN $PORT"
            if bbr_calibration_measure_once "$PEER" "$PORT" "$FAMILY" "$4" "$5" "$6"; then
                QUENCH_PERF_PORT=$PORT
                return 0
            fi
            [ "${QUENCH_PERF_RETRYABLE:-0}" = 1 ] || return 1
        done
        [ "$ROUND" = "${QUENCH_PERF_SAMPLE_ROUNDS:-3}" ] && break
        warn "本轮端口均未获得有效结果，等待 ${QUENCH_PERF_SAMPLE_WAIT:-8} 秒后重试（${ROUND}/${QUENCH_PERF_SAMPLE_ROUNDS:-3}）"
        sleep "${QUENCH_PERF_SAMPLE_WAIT:-8}"
    done
    return 1
}

bbr_measure_swap_active() {
    [ -r /proc/swaps ] || return 2
    awk 'NR>1 {found=1} END {exit !found}' /proc/swaps
}

bbr_measure_swap_advice() {
    local MEM RC=0 SIZE AVAILABLE
    MEM=$(bbr_physical_memory_mb)
    bbr_measure_uint "$MEM" 1 1024 || return 0
    bbr_measure_swap_active || RC=$?
    [ "$RC" = 1 ] || return 0
    warn "物理内存 ${MEM}MB，未启用 Swap；可增加内存紧张时的余量，但不会直接提高 TCP 吞吐。"
    echo "  可选创建 1–20GiB Swap，默认 2GiB；创建成功后设置 swappiness=10。输入 0 跳过。"
    while true; do
        read -rp "  Swap 大小 GiB（默认2，0跳过）: " SIZE || return 0
        SIZE=${SIZE:-2}
        [ "$SIZE" != 0 ] || return 0
        bbr_measure_uint "$SIZE" 1 20 && break
        error "请输入 1–20 或 0"
    done
    SIZE=$((10#$SIZE))
    AVAILABLE=$(df -Pm "$(dirname "$(swap_managed_path)")" | awk 'NR==2{print $4}')
    bbr_measure_uint "$AVAILABLE" 1 9999999 || return 1
    [ "$AVAILABLE" -ge "$((SIZE*1024+512))" ] || { error "磁盘不足，需额外保留 512MiB"; return 1; }
    swap_create_apply "$((SIZE*1024))" || return 1
    swap_set_swappiness_apply 10 || { error "Swap 已创建，但使用倾向设置失败"; return 1; }
}

bbr_measure_iface() {
    local ROUTE DEV
    ROUTE=$(ip "-$2" route get "$1" 2>/dev/null) || return 1
    DEV=$(printf '%s\n' "$ROUTE" | awk '{for(i=1;i<NF;i++) if($i=="dev"){print $(i+1); exit}}')
    printf '%s\n' "$DEV" | grep -qE '^[[:alnum:]_.-]{1,15}$' || return 1
    printf '%s\n' "$DEV"
}

bbr_measure_route_check() {
    local DEV
    DEV=$(bbr_measure_iface "$QUENCH_PERF_PEER" "$QUENCH_PERF_FAMILY") || return 1
    [ "$DEV" = "$QUENCH_PERF_DEV" ] || { error "测速出口已改变，停止操作；请重新开始"; return 1; }
}

bbr_measure_queue_guard() {
    local DEV="$1" TC_BIN="$2" QDISCS ROOT HANDLE FILTERS SAVED
    QDISCS=$("$TC_BIN" qdisc show dev "$DEV") || return 1
    FILTERS=$("$TC_BIN" filter show dev "$DEV" root) || return 1
    [ -z "$FILTERS" ] || { error "出口已有 root filter，拒绝临时接管"; return 1; }
    if [ -s "$TC_STATE_FILE" ]; then
        SAVED=$(bbr_state_value "$TC_STATE_FILE" DEV)
        [ "$SAVED" = "$DEV" ] || { error "已有另一网卡的 Quench 整形，本向导不迁移或覆盖它"; return 1; }
    fi
    if bbr_tc_is_owned "$DEV" "$TC_BIN"; then
        bbr_tc_saved_matches_runtime || { error "现有 Quench 整形与保存值不同，请先检查"; return 1; }
        return 0
    fi
    bbr_fq_default_tree "$QDISCS" && return 0
    ROOT=$(bbr_tc_root_line "$QDISCS"); HANDLE=$(bbr_tc_qdisc_handle "$ROOT")
    # 接受内核默认 fq 或基础模式创建的队列，但拒绝外部限速/关闭 pacing。
    if bbr_fq_runtime_ready "$QDISCS" && ! printf '%s\n' "$QDISCS" | grep -Eq ' maxrate | nopacing'; then
        case "$HANDLE" in 0:|7ffd:|7ffe:) return 0 ;; esac
    fi
    error "出口存在自定义队列；可以只验证性能，实测调优不会覆盖外部 QoS"
    return 1
}

# 内存仅作单 socket 上限，不据此选择带宽/用途。默认窗口按用途计算而非内存档位。
bbr_measure_buffer_plan() {
    local BW="$1" RTT="$2" MEM="$3" ROLE="$4"
    bbr_measure_uint "$BW" 1 100000 || return 1
    bbr_measure_uint "$RTT" 1 2000 || return 1
    bbr_measure_uint "$MEM" 1 4194304 || return 1
    case "$ROLE" in proxy|mixed|bulk) : ;; *) return 1 ;; esac
    awk -v bw="$BW" -v rtt="$RTT" -v mem="$MEM" -v role="$ROLE" 'BEGIN {
        bdp=bw*rtt*125; target=2*bdp+2097152
        cap=mem*1048576/32; if(cap>268435456) cap=268435456
        if(cap<4194304) cap=4194304
        max=target; if(max<4194304) max=4194304; if(max>cap) max=cap
        def=1048576
        if(role=="mixed") def=2097152
        if(role=="bulk") {def=bdp; if(def<1048576) def=1048576; if(def>8388608) def=8388608}
        printf "%.0f %.0f %.0f\n",max,def,target
    }'
}

bbr_measure_generate_config() {
    local BW="$1" RTT="$2" MEM="$3" ROLE="$4" PLAN MAX DEFAULT TARGET LOWAT TCP_MEM
    PLAN=$(bbr_measure_buffer_plan "$BW" "$RTT" "$MEM" "$ROLE") || return 1
    read -r MAX DEFAULT TARGET <<< "$PLAN"
    printf '# Quench 实测方案：带宽基准=%sMbps 目标RTT=%sms 内存上限=%sMB 用途=%s\n' "$BW" "$RTT" "$MEM" "$ROLE"
    printf 'net.core.rmem_max = %s\nnet.core.wmem_max = %s\n' "$MAX" "$MAX"
    printf 'net.core.rmem_default = %s\nnet.core.wmem_default = %s\n' "$DEFAULT" "$DEFAULT"
    printf 'net.ipv4.tcp_rmem = 4096 %s %s\nnet.ipv4.tcp_wmem = 4096 %s %s\n' "$DEFAULT" "$MAX" "$DEFAULT" "$MAX"
    TCP_MEM=$(awk -v m="$MEM" 'BEGIN {
        pages=m*256; lo=int(pages/16); pressure=int(pages/8); hi=int(pages/4)
        if(lo<4096)lo=4096; if(pressure<8192)pressure=8192; if(hi<16384)hi=16384
        printf "%.0f %.0f %.0f",lo,pressure,hi
    }')
    printf 'net.ipv4.tcp_mem = %s\n' "$TCP_MEM"
    printf '%s\n' 'net.ipv4.tcp_window_scaling = 1' 'net.ipv4.tcp_moderate_rcvbuf = 1' \
        'net.ipv4.tcp_adv_win_scale = 1' \
        'net.core.netdev_max_backlog = 16384' 'net.core.netdev_budget = 600' \
        'net.core.optmem_max = 65536' 'net.core.somaxconn = 8192' \
        'net.ipv4.tcp_max_syn_backlog = 8192' 'net.ipv4.tcp_no_metrics_save = 0' \
        'net.ipv4.tcp_sack = 1' 'net.ipv4.tcp_dsack = 1' 'net.ipv4.tcp_timestamps = 1' \
        'net.ipv4.tcp_syncookies = 1' 'net.ipv4.tcp_tw_reuse = 1' \
        'net.ipv4.tcp_fin_timeout = 15' 'net.ipv4.tcp_keepalive_time = 600' \
        'net.ipv4.ip_local_port_range = 1024 65535' 'vm.min_free_kbytes = 32768' \
        'fs.file-max = 1000000' 'net.ipv4.tcp_fastopen = 3' \
        'net.ipv4.tcp_mtu_probing = 1' 'net.ipv4.tcp_slow_start_after_idle = 0'
    # 拥塞控制/FQ 和路由窗口由独立、可回读的应用函数负责。
    # 老预设压低过 notsent 时，恢复记录的原始值；无基线时不猜内核默认。
    if [ -f "$SYSCTL_FILE" ] && bbr_config_has_key "$(cat "$SYSCTL_FILE")" net.ipv4.tcp_notsent_lowat; then
        LOWAT=$(bbr_baseline_value net.ipv4.tcp_notsent_lowat 2>/dev/null || true)
        if [ -n "$LOWAT" ]; then
            printf 'net.ipv4.tcp_notsent_lowat = %s\n' "$LOWAT"
        else
            warn "旧 notsent_lowat 没有原始基线，保持原值；本轮结果受它影响" >&2
        fi
    fi
}

bbr_measure_record() {
    local LABEL="$1" STREAMS="$2" DURATION="${3:-10}"
    [ -n "${QUENCH_PERF_REPORT:-}" ] || return 0
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$LABEL" "$STREAMS" "$DURATION" "$BBR_CAL_SENDER" "$BBR_CAL_RECEIVER" "$BBR_CAL_RETRANS" "$BBR_CAL_LOSS" "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" \
        >> "$QUENCH_PERF_REPORT/samples.tsv"
}

bbr_measure_pair() {
    local LABEL="$1" STREAMS FAILED=0
    QUENCH_PERF_SINGLE=""; QUENCH_PERF_MULTI=""
    QUENCH_PERF_SINGLE_LOSS=""; QUENCH_PERF_MULTI_LOSS=""
    for STREAMS in 1 4; do
        bbr_measure_route_check || return 1
        if bbr_calibration_measure "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" "$QUENCH_PERF_FAMILY" 10 "$STREAMS" "$LABEL"; then
            bbr_measure_record "$LABEL" "$STREAMS" || return 1
            printf '  %s %s流：接收 %sMbps，重传 %s，估算重传比例 %s%%\n' \
                "$LABEL" "$STREAMS" "$BBR_CAL_RECEIVER" "$BBR_CAL_RETRANS" "$BBR_CAL_LOSS"
            if [ "$STREAMS" = 1 ]; then
                QUENCH_PERF_SINGLE=$BBR_CAL_RECEIVER; QUENCH_PERF_SINGLE_LOSS=$BBR_CAL_LOSS
            else
                QUENCH_PERF_MULTI=$BBR_CAL_RECEIVER; QUENCH_PERF_MULTI_LOSS=$BBR_CAL_LOSS
            fi
        else
            FAILED=1
        fi
        sleep 3
    done
    return "$FAILED"
}

bbr_measure_probe() {
    local BW
    bbr_measure_route_check || return 1
    bbr_measure_queue_guard "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" || return 1
    bbr_calibration_capture_qdisc "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" || return 1
    QUENCH_PERF_RESTORE=1
    bbr_calibration_set_fq "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" || return 1
    # 自动带宽：10 秒四流，拿到有效样本即结束；失败重试由公共测量入口负责。
    if ! bbr_calibration_measure "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" "$QUENCH_PERF_FAMILY" 10 4 "估计出口带宽"; then
        error "带宽测量失败，不猜测套餐速率"; return 1
    fi
    bbr_measure_record probe 4 10 || return 1
    BW=$(awk -v g="$BBR_CAL_RECEIVER" 'BEGIN {
        step=(g<50?1:(g<200?10:50)); v=int(g/step+0.5)*step
        if(v<1)v=1; printf "%.0f",v
    }')
    bbr_calibration_restore_qdisc || { error "测速后队列恢复失败，停止调优"; return 1; }
    QUENCH_PERF_RESTORE=0
    bbr_measure_uint "$BW" 1 100000 || return 1
    QUENCH_PERF_BW=$BW
    info "本轮出口估计：${BW}Mbps；用于参数推导，实际限速器另行扫描"
}

bbr_measure_estimate_gb() {
    awk -v b="$1" 'BEGIN {
        step=int(b/300+0.5)*10; if(step<20)step=20
        points=int(b*0.4/step)+1
        printf "%.1f",(b*10/8+b*0.4+(points+3)*b*12/8+b*10/8*2)/1024
    }'
}

bbr_measure_apply_core() {
    local CC=bbr
    bbr_preflight || return 1
    modprobe tcp_bbr >/dev/null 2>&1 || true
    if ! sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null | grep -qw bbr; then
        CC=cubic; warn "内核没有 BBR，使用 cubic；不安装或替换内核"
    fi
    bbr_apply_sysctl "net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = $CC" core || return 1
    bbr_fq_apply_interface "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN"
}

bbr_measure_cwnd() {
    local BW="$1" FAMILY="$QUENCH_PERF_FAMILY" ROUTE CURRENT
    if [ "$BW" -le 100 ]; then
        if [ -f "$CWND_STATE_FILE" ]; then bbr_remove_initcwnd_locked owned || return 1; fi
        info "带宽 ≤100Mbps，保留内核初始窗口，避免小带宽线路突发"
        return 0
    fi
    ROUTE=$(ip "-$FAMILY" route show default 2>/dev/null | awk 'NR==1 {print}')
    if [ -z "$ROUTE" ] || [ "$(bbr_route_token "$ROUTE" dev)" != "$QUENCH_PERF_DEV" ]; then
        warn "测速出口不对应主表默认路由，跳过初始窗口；其余参数继续应用"
        return 0
    fi
    if ! bbr_apply_initcwnd_route "$FAMILY" "$ROUTE" 32 32; then
        warn "当前网络环境不支持修改初始窗口，其余调优继续"
        return 0
    fi
    CURRENT=$(ip "-$FAMILY" route show default 2>/dev/null | awk 'NR==1 {print}')
    [ "$(bbr_route_token "$CURRENT" initcwnd)" = 32 ] && [ "$(bbr_route_token "$CURRENT" initrwnd)" = 32 ] || return 1
    bbr_cwnd_write_persistence "$FAMILY" 32 32 || return 1
    info "initcwnd / initrwnd = 32，已持久化"
}

bbr_measure_path_check() {
    local RATE=$(( $1 * 40 / 100 )) RC=0
    local QUENCH_PERF_SAMPLE_ROUNDS=2 QUENCH_PERF_SAMPLE_WAIT=5
    [ "$RATE" -ge 1 ] || RATE=1
    bbr_measure_route_check || return 1
    bbr_calibration_capture_qdisc "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" || return 1
    QUENCH_PERF_RESTORE=1
    bbr_calibration_apply_shaper "$QUENCH_PERF_DEV" "$RATE" "$BBR_CAL_TC_BIN" || return 1
    if bbr_calibration_measure "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" "$QUENCH_PERF_FAMILY" 8 2 "40% 带宽线路检查"; then
        bbr_measure_record path 2 8 || return 1
        if awk -v l="$BBR_CAL_LOSS" 'BEGIN {exit !(l>0.05)}'; then
            warn "低速测试已有重传，路径本身可能丢包，拐点结果可能偏低"
        elif awk -v g="$BBR_CAL_RECEIVER" -v r="$RATE" 'BEGIN {exit !(g<r*0.7)}'; then
            warn "对端低于检查速率的 70%，后续扫描将判断是否足以得出结论"
        else info "线路检查通过"; fi
    else
        warn "线路预检查未取得样本，继续由拐点扫描判断"; RC=0
    fi
    bbr_calibration_restore_qdisc || return 1
    QUENCH_PERF_RESTORE=0
    return "$RC"
}

bbr_measure_verdict() {
    local TARGET LOSS STREAMS RATE LABEL
    TARGET=$(bbr_tc_current_rate "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN")
    info "验证完成：单流 ${QUENCH_PERF_SINGLE:-无有效样本}Mbps，四流 ${QUENCH_PERF_MULTI:-无有效样本}Mbps；当前整形 ${TARGET:-无}"
    for STREAMS in 1 4; do
        if [ "$STREAMS" = 1 ]; then LOSS=${QUENCH_PERF_SINGLE_LOSS:-}; RATE=${QUENCH_PERF_SINGLE:-}
        else LOSS=${QUENCH_PERF_MULTI_LOSS:-}; RATE=${QUENCH_PERF_MULTI:-}; fi
        [ -n "$LOSS" ] || continue
        if awk -v l="$LOSS" 'BEGIN {exit !(l<0.05)}'; then LABEL=干净
        elif awk -v l="$LOSS" 'BEGIN {exit !(l<0.5)}'; then LABEL=轻微重传
        elif awk -v l="$LOSS" 'BEGIN {exit !(l<1)}'; then LABEL=重传偏高
        else LABEL=严重重传; fi
        info "${STREAMS} 流：估算重传比例 ${LOSS}%（${LABEL}）"
        if awk -v t="$TARGET" 'BEGIN {exit !(t+0>0)}'; then
            awk -v r="$RATE" -v t="$TARGET" 'BEGIN {printf "  接收吞吐为当前整形速率的 %.1f%%\n",r*100/t}'
        fi
    done
}

# Plain text for both the terminal and summary.txt; use only this run's samples
# and scan result. Read runtime state after any temporary queue restoration.
bbr_measure_summary() {
    local RC="$1" VALUE KEY STATUS QDISC RATE
    printf '\n========== TCP 调优结果报告 ==========\n'
    if [ "$RC" -eq 0 ]; then
        printf '流程结果：已完成（验证情况见下方）\n'
    else
        printf '流程结果：未完成（退出码 %s）；部分配置可能已应用，请检查记录\n' "$RC"
    fi
    printf '最后阶段：%s\n' "${QUENCH_PERF_STAGE:-准备}"
    printf '出口网卡：%s · IPv%s\n' "${QUENCH_PERF_DEV:-未确定}" "${QUENCH_PERF_FAMILY:-?}"
    printf '测速对端：%s · 端口 %s\n' "${QUENCH_PERF_PEER:-未选定}" "${QUENCH_PERF_PORT:-?}"
    VALUE=$(bbr_state_value "$QUENCH_PERF_REPORT/context.txt" buffer_basis_mbps 2>/dev/null || true)
    [ -z "$VALUE" ] || printf '参数带宽基准：%s Mbps（不是最终测速结果）\n' "$VALUE"
    VALUE=$(bbr_state_value "$QUENCH_PERF_REPORT/context.txt" target_rtt 2>/dev/null || true)
    [ -z "$VALUE" ] || printf '业务 RTT 估计：%s ms（不是实测延迟）\n' "$VALUE"
    STATUS=$(bbr_state_value "$QUENCH_PERF_REPORT/calibration.state" STATUS 2>/dev/null || true)
    case "$STATUS" in
        KNEE) VALUE='检测到限速拐点' ;;
        NO_KNEE) VALUE='未检测到限速拐点' ;;
        CANCELLED) VALUE='扫描已取消' ;;
        INCONCLUSIVE) VALUE='样本不足以确定拐点' ;;
        ABOVE_CAP|OUT_OF_RANGE) VALUE='超出扫描范围，未取得可用拐点' ;;
        *) VALUE='未完成扫描或本轮未扫描' ;;
    esac
    printf '扫描结论：%s\n' "$VALUE"
    if [ "$STATUS" = KNEE ]; then
        VALUE=$(bbr_state_value "$QUENCH_PERF_REPORT/calibration.state" RECOMMEND_MBPS 2>/dev/null || true)
        printf '建议整形：%s Mbps（实际状态见下方）\n' "${VALUE:-未知}"
    fi
    printf '\n最终验证（本机发送 → 对端接收）：\n'
    awk -F '\t' '
        ($1=="after" || $1=="verify") && ($2==1 || $2==4) {rate[$2]=$5; loss[$2]=$7}
        END {for(i=1;i<=4;i+=3) {
            label=(i==1?"单流":"四流")
            if(i in rate) printf "  %s：%s Mbps · 估算重传比例 %s%%\n",label,rate[i],loss[i]
            else printf "  %s：无有效验证样本（跳过或未完成）\n",label
        }}' "$QUENCH_PERF_REPORT/samples.tsv" || return 1
    printf '  结果仅代表本轮所选对端；估算重传比例不是实际丢包率。\n'
    printf '\n当前参数（运行值）：\n'
    for KEY in net.ipv4.tcp_congestion_control net.core.default_qdisc net.ipv4.tcp_rmem net.ipv4.tcp_wmem; do
        VALUE=$(sysctl -n "$KEY" 2>/dev/null) || VALUE=无法读取
        printf '  %s = %s\n' "$KEY" "${VALUE:-无法读取}"
    done
    printf '  tcp_rmem / tcp_wmem 依次为最小、默认、最大值，单位字节。\n'
    if [ -n "${QUENCH_PERF_DEV:-}" ] && [ -n "${BBR_CAL_TC_BIN:-}" ]; then
        if QDISC=$("$BBR_CAL_TC_BIN" qdisc show dev "$QUENCH_PERF_DEV" 2>/dev/null) && [ -n "$QDISC" ]; then
            RATE=$(bbr_tc_rate_display "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" 2>/dev/null || true)
            printf '当前整形：%s\n实际队列：\n%s\n' "${RATE:-无法确认}" "$QDISC"
        else
            printf '实际队列与整形：无法读取，请检查 tc\n'
        fi
    fi
    printf '\n完整记录：%s\n报告文件：%s/summary.txt\n' "$QUENCH_PERF_REPORT" "$QUENCH_PERF_REPORT"
    printf '======================================\n'
}

bbr_measure_cleanup() {
    local RC=$?
    trap - EXIT
    trap '' INT TERM HUP
    bbr_calibration_stop_child
    bbr_measure_probe_wait
    if [ "${QUENCH_PERF_RESTORE:-0}" = 1 ]; then
        bbr_calibration_restore_qdisc || { error "原队列恢复失败，请立即检查 tc"; RC=1; }
    fi
    if [ -n "${QUENCH_PERF_REPORT:-}" ]; then
        if ! bbr_measure_summary "$RC" > "$QUENCH_PERF_REPORT/summary.txt"; then
            error "无法生成完整的调优结果报告"; RC=1
        fi
        if ! printf 'exit_code=%s\n' "$RC" >> "$QUENCH_PERF_REPORT/outcome.txt"; then
            error "无法写入最终报告状态"; RC=1
        fi
        info "本轮报告与参数快照：$QUENCH_PERF_REPORT"
    fi
    bbr_calibration_lock_release
    txn_write_end
    quench_tmp_cleanup
    # Display only after cleanup has released the measurement/transaction locks.
    # UI callers own the Enter prompt; noninteractive/CLI calls never block here.
    if [ -n "${QUENCH_PERF_REPORT:-}" ]; then cat "$QUENCH_PERF_REPORT/summary.txt" || RC=1; fi
    exit "$RC"
}

# 子 shell 隔离测速信号/EXIT trap，不污染主菜单；锁覆盖取样、修改和复测全过程。
bbr_measure_session() (
    local MODE="$1" HOST="$2" PORT="$3" FAMILY="$4" NOMINAL="$5" RTT="$6" ROLE="$7" CORE="$8" SHAPE="$9"
    export LC_ALL=C
    local MEM CONFIG BW ESTIMATE SCAN_RC=0 STATUS RECOMMEND PREVIOUS UNSHAPED SKIP_VERIFY=0
    QUENCH_PERF_PEER=$HOST; QUENCH_PERF_PORT=$PORT; QUENCH_PERF_FAMILY=$FAMILY
    QUENCH_PERF_WIZARD=1
    QUENCH_PERF_PORTS=""; QUENCH_PERF_PROBE_PIDS=""
    QUENCH_PERF_DEV=""; QUENCH_PERF_REPORT=""; QUENCH_PERF_RESTORE=0
    QUENCH_PERF_SINGLE=""; QUENCH_PERF_MULTI=""; QUENCH_PERF_BW=""
    QUENCH_PERF_STAGE=准备
    QUENCH_TMP_REGISTRY=""
    txn_write_begin "网络调优向导" || exit 1
    trap bbr_measure_cleanup EXIT
    trap 'exit 130' INT TERM HUP
    quench_tmp_registry_init || exit 1
    bbr_calibration_lock_acquire || exit 1
    bbr_measure_dependencies || exit 1
    mkdir -p "$QUENCH_PERF_REPORT_DIR" || exit 1
    chmod 700 "$QUENCH_PERF_REPORT_DIR" || exit 1
    QUENCH_PERF_REPORT=$(mktemp -d "$QUENCH_PERF_REPORT_DIR/run-$(date +%Y%m%d-%H%M%S).XXXXXX") || exit 1
    printf 'phase\tstreams\tduration_seconds\tsender_mbps\treceiver_mbps\tretransmits\testimated_retrans_pct\tpeer\tport\n' > "$QUENCH_PERF_REPORT/samples.tsv" || exit 1
    printf 'requested_host=%s\nrequested_port=%s\nfamily=%s\n' "$HOST" "$PORT" "$FAMILY" > "$QUENCH_PERF_REPORT/context.txt" || exit 1
    if [ "${QUENCH_PERF_HAVE_IPERF:-1}" = 0 ]; then
        [ "$MODE" = tune ] && [ -n "$NOMINAL" ] || { error "无 iperf3 时需要手填带宽，只能做基础调优"; exit 1; }
        SHAPE=keep; SKIP_VERIFY=1
        QUENCH_PERF_DEV=$(ip "-$FAMILY" route show default 2>/dev/null | awk 'NR==1 {for(i=1;i<NF;i++)if($i=="dev"){print $(i+1);exit}}')
    else
        QUENCH_PERF_STAGE=连接测速对端
        bbr_measure_connect "$HOST" "$PORT" "$FAMILY" || exit 1
        QUENCH_PERF_DEV=$(bbr_measure_iface "$QUENCH_PERF_PEER" "$FAMILY") || exit 1
    fi
    [ -n "$QUENCH_PERF_DEV" ] || exit 1
    BBR_CAL_DEV=$QUENCH_PERF_DEV; BBR_CAL_TC_BIN=$(command -v tc)
    bbr_calibration_traffic_mark "$QUENCH_PERF_DEV"
    printf 'peer=%s\nport=%s\nfamily=%s\ndev=%s\nmode=%s\nnominal=%s\ntarget_rtt=%s\nrole=%s\nversion=%s\nshaping=%s\n' \
        "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" "$FAMILY" "$QUENCH_PERF_DEV" "$MODE" "$NOMINAL" "$RTT" "$ROLE" "$APP_VERSION" "$SHAPE" >> "$QUENCH_PERF_REPORT/context.txt" || exit 1
    if [ "$MODE" = verify ]; then
        QUENCH_PERF_STAGE=仅验证性能
        bbr_measure_pair verify || exit 1
        bbr_measure_verdict
        info "验证未修改网络参数或队列"
        exit 0
    fi
    bbr_measure_queue_guard "$QUENCH_PERF_DEV" "$BBR_CAL_TC_BIN" || exit 1
    BW=$NOMINAL
    if [ "$MODE" = tune ]; then
        QUENCH_PERF_STAGE=基础参数调优
        bbr_runtime_snapshot "$QUENCH_PERF_REPORT/before.conf" || exit 1
        bbr_default_routes > "$QUENCH_PERF_REPORT/routes-before.txt" || exit 1
        if [ -f "$SYSCTL_FILE" ]; then cp "$SYSCTL_FILE" "$QUENCH_PERF_REPORT/saved-before.conf" || exit 1; fi
        bbr_backup_sysctl || exit 1
        info "[1/5] 基础调优"
        BW=$NOMINAL
        if [ -z "$BW" ]; then
            bbr_measure_probe || exit 1
            BW=$QUENCH_PERF_BW
            ESTIMATE=$(bbr_measure_estimate_gb "$BW")
            info "按实测带宽估计，扫描和验证约 ${ESTIMATE}GiB"
            if [ "$SHAPE" = auto ] && awk -v n="$ESTIMATE" 'BEGIN {exit !(n>50)}'; then
                if ! bbr_measure_yes "预计流量超过 50GiB，继续扫描和验证？(y/N):" n; then
                    SHAPE=keep; SKIP_VERIFY=1
                fi
            fi
        fi
        MEM=$(bbr_physical_memory_mb)
        CONFIG=$(bbr_measure_generate_config "$BW" "$RTT" "$MEM" "$ROLE") || exit 1
        printf '%s\n' "$CONFIG" > "$QUENCH_PERF_REPORT/proposed.conf" || exit 1
        printf 'measured_mbps=%s\nbuffer_basis_mbps=%s\n' "$QUENCH_PERF_BW" "$BW" >> "$QUENCH_PERF_REPORT/context.txt" || exit 1
        if [ "$CORE" = y ]; then bbr_measure_apply_core || exit 1; fi
        bbr_apply_sysctl "$CONFIG" measured || exit 1
        bbr_measure_cwnd "$BW" || { error "基础参数已应用，但初始窗口持久化未完成"; exit 1; }
    fi
    case "$SHAPE" in y) SHAPE=auto ;; n) SHAPE=keep ;; esac
    if [ "$SHAPE" = auto ]; then
        QUENCH_PERF_STAGE=路径检查与拐点扫描
        info "[2/5] 40% 带宽检查路径"
        bbr_measure_path_check "$BW" || exit 1
        info "[3/5] 实测限速器拐点"
        QUENCH_PERF_AGREED_GB=$(bbr_measure_estimate_gb "$BW")
        bbr_sweep_run "$BW" || SCAN_RC=$?
        [ "$SCAN_RC" = 0 ] || { error "基础参数已应用，但扫描失败；已有整形已尝试恢复，请查看报告"; exit 1; }
        STATUS=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" STATUS)
        case "$STATUS" in
            KNEE|NO_KNEE|CANCELLED|INCONCLUSIVE|ABOVE_CAP|OUT_OF_RANGE) : ;;
            *) error "本轮扫描结果无效，保留原整形"; exit 1 ;;
        esac
        UNSHAPED=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" UNSHAPED_MBPS)
        PREVIOUS=$(bbr_state_value "$TC_STATE_FILE" RATE 2>/dev/null || true)
        if [ "$STATUS" = NO_KNEE ] && [ -n "$PREVIOUS" ] && \
            awk -v u="$UNSHAPED" -v p="$PREVIOUS" 'BEGIN {exit !(p>0 && u<p*0.7)}'; then
            STATUS=INCONCLUSIVE
            bbr_calibration_write_result "$STATUS" "$QUENCH_PERF_PEER" "$QUENCH_PERF_PORT" "$FAMILY" "$BW" "$UNSHAPED" || exit 1
        fi
        cp "$BBR_CALIBRATION_RESULT_FILE" "$QUENCH_PERF_REPORT/calibration.state" || exit 1
        QUENCH_PERF_STAGE=应用整形结果
        info "[4/5] 根据本轮结果处理整形：$STATUS"
        case "$STATUS" in
            KNEE)
                RECOMMEND=$(bbr_state_value "$BBR_CALIBRATION_RESULT_FILE" RECOMMEND_MBPS)
                bbr_tc_apply_selected_rate "$QUENCH_PERF_DEV" "$RECOMMEND" || exit 1
                sleep 15 ;;
            NO_KNEE)
                bbr_tc_remove_selected "$QUENCH_PERF_DEV" || exit 1 ;;
            CANCELLED) SKIP_VERIFY=1 ;;
            *)
                warn "本轮未取得可用拐点，保留已有整形"
                case "$STATUS" in ABOVE_CAP|OUT_OF_RANGE) sleep 15 ;; esac ;;
        esac
    elif [ "$SHAPE" = off ]; then
        QUENCH_PERF_STAGE=关闭整形
        info "按选择关闭 Quench 整形，保留 FQ"
        bbr_tc_remove_selected "$QUENCH_PERF_DEV" || exit 1
    elif [ "$SHAPE" != keep ]; then
        QUENCH_PERF_STAGE=应用指定整形
        bbr_measure_uint "$SHAPE" 1 100000 || exit 1
        bbr_tc_apply_selected_rate "$QUENCH_PERF_DEV" "$SHAPE" || exit 1
        sleep 15
    fi
    if [ "$SKIP_VERIFY" = 0 ]; then
        QUENCH_PERF_STAGE=最终性能验证
        info "[5/5] 验证最终状态：10 秒单流 + 10 秒四流"
        bbr_measure_pair after || { error "配置已应用，但验证未完成；请查看报告"; exit 1; }
        bbr_measure_verdict
    else
        info "本轮仅应用基础方案，已跳过扫描和验证"
    fi
    if [ "$MODE" = tune ]; then
        QUENCH_PERF_STAGE=保存参数快照与检查Swap
        bbr_runtime_snapshot "$QUENCH_PERF_REPORT/after.conf" || exit 1
        bbr_measure_swap_advice || exit 1
    fi
    bbr_calibration_traffic_report "$QUENCH_PERF_DEV"
    info "网络调优完成；参数备份、有效样本与实际状态已保存"
)

bbr_measure_endpoint() {
    local INPUT="$1" HOST="$1" PORT=5201
    case "$INPUT" in
        \[*\]:*) PORT=${INPUT##*]:}; HOST=${INPUT%%]:*}; HOST=${HOST#\[} ;;
        \[*\]) HOST=${INPUT#\[}; HOST=${HOST%\]} ;;
        *:*:*) : ;;
        *:*) PORT=${INPUT##*:}; HOST=${INPUT%:*} ;;
    esac
    bbr_calibration_host_valid "$HOST" && bbr_calibration_port_valid "$PORT" || return 1
    QUENCH_PERF_INPUT_HOST=$HOST; QUENCH_PERF_INPUT_PORT=$PORT
}

bbr_measure_menu() {
    local MODE="${1:-tune}" HOST="" PORT=5201 FAMILY NOMINAL="" ROLE=proxy SHAPE=auto INPUT RTT=150 CORE=y
    local LC_ALL=C
    export LC_ALL
    print_header "一键网络调优"
    echo "  带宽 → 测速对端 → 机器用途；确认后自动完成基础参数、扫描、整形和验证。"
    echo "  RTT 使用 150ms 的业务估计值，不用近端测速延迟冒充业务延迟。"
    FAMILY=$(bbr_measure_default_family)
    if [ -n "$(ip -4 route show default 2>/dev/null)" ] && [ -n "$(ip -6 route show default 2>/dev/null)" ]; then
        while true; do
            read -rp "  双栈机器，选择测速协议 4/6（默认4）: " INPUT || return 1
            case "$INPUT" in ''|4|v4) FAMILY=4; break ;; 6|v6) FAMILY=6; break ;; *) error "请输入 4 或 6" ;; esac
        done
    fi
    info "测速协议：IPv${FAMILY}"
    QUENCH_PERF_HAVE_IPERF=1
    bbr_measure_dependencies || return 1
    if [ "$MODE" = tune ]; then
        echo "  1. 带宽：手填套餐值 / 回车实测 / 0 不整形 / m 手动指定整形值"
        while true; do
            read -rp "  带宽（支持 400M / 600M / 1G）: " INPUT || return 1
            case "$INPUT" in
                '') [ "$QUENCH_PERF_HAVE_IPERF" = 1 ] && break; error "没有 iperf3，请手填带宽" ;;
                0) [ "$QUENCH_PERF_HAVE_IPERF" = 1 ] || { error "没有 iperf3，请手填带宽"; continue; }; SHAPE=off; break ;;
                m|M)
                    read -rp "  指定整形速率（0 不整形）: " INPUT || return 1
                    if [ "$INPUT" = 0 ]; then
                        [ "$QUENCH_PERF_HAVE_IPERF" = 1 ] || continue
                        SHAPE=off; break
                    fi
                    NOMINAL=$(bbr_parse_bandwidth_mbps "$INPUT") || { error "无效带宽"; continue; }
                    SHAPE=$NOMINAL; break ;;
                *)
                    NOMINAL=$(bbr_parse_bandwidth_mbps "$INPUT") && break
                    error "请输入有效带宽或 m / 0" ;;
            esac
        done
    else
        [ "$QUENCH_PERF_HAVE_IPERF" = 1 ] || { error "性能验证需要 iperf3"; return 1; }
        CORE=n; SHAPE=keep
    fi
    if [ "$QUENCH_PERF_HAVE_IPERF" = 1 ]; then
        echo "  2. 测速对端：回车使用公共候选；自有对端填写 IP、域名或 host:端口 / [IPv6]:端口"
        while true; do
            read -rp "  iperf3 对端（默认公共节点）: " INPUT || return 1
            [ -n "$INPUT" ] || break
            if bbr_measure_endpoint "$INPUT"; then
                HOST=$QUENCH_PERF_INPUT_HOST; PORT=$QUENCH_PERF_INPUT_PORT; break
            fi
            error "主机或端口无效，请重新输入"
        done
    else
        SHAPE=keep
        warn "iperf3 不可用：仅应用手填带宽推导的基础参数，不做测速或整形"
    fi
    if [ "$MODE" = tune ]; then
        while true; do
            read -rp "  3. 用途：1 代理/加速（默认） 2 大文件/备份 3 网站/API/混合: " INPUT || return 1
            case "$INPUT" in ''|1) ROLE=proxy; break ;; 2) ROLE=bulk; break ;; 3) ROLE=mixed; break ;; *) error "请选择 1、2 或 3" ;; esac
        done
        echo "  将应用完整 TCP 参数；带宽 >100Mbps 时设置初始窗口 32，≤100Mbps 移除 Quench 窗口设置。"
        echo "  自动整形会按本轮拐点应用速率，确认无拐点时取消旧 Quench 整形；测不准则保留。"
    fi
    if [ -n "$NOMINAL" ]; then info "带宽 ${NOMINAL}Mbps；完整扫描估计约 $(bbr_measure_estimate_gb "$NOMINAL")GiB（重试可能更多）"
    else warn "自动测量后才能估计流量，整套测试可能消耗数十至数百 GiB"; fi
    echo "  会连接所选对端或公共节点；公共节点将看到本机 IP。"
    bbr_measure_yes "确认按上述方案开始？(Y/n):" y || return 0
    bbr_measure_session "$MODE" "$HOST" "$PORT" "$FAMILY" "$NOMINAL" "$RTT" "$ROLE" "$CORE" "$SHAPE"
}
# Read-only helpers: no dependency installation, sysctl writes or network tests.
bbr_plan_render() {
    local BW="$1" RTT="$2" MEM="$3" ROLE="$4" CONFIG KEY VALUE CURRENT LABEL
    CONFIG=$(bbr_measure_generate_config "$BW" "$RTT" "$MEM" "$ROLE") || return 1
    printf '\nTCP 参数演练：%s Mbps · RTT 估计 %s ms · 内存 %s MiB · %s\n' "$BW" "$RTT" "$MEM" "$ROLE"
    printf '输入带宽与 RTT 是假设值；本次不测速、不修改参数、队列、IPv6 或转发。\n'
    printf '此预览仅覆盖实测向导的 sysctl 参数部分，不代表 BBR/FQ、初始窗口或整形方案。\n\n'
    while IFS='=' read -r KEY VALUE; do
        KEY=$(printf '%s' "$KEY" | awk '{$1=$1;print}')
        case "$KEY" in ''|\#*) continue ;; esac
        VALUE=$(printf '%s' "$VALUE" | awk '{$1=$1;print}')
        if CURRENT=$(sysctl -n "$KEY" 2>/dev/null); then
            CURRENT=$(printf '%s' "$CURRENT" | awk '{$1=$1;print}')
            if [ "$CURRENT" = "$VALUE" ]; then LABEL=相同; else LABEL=将变更; fi
        else CURRENT=无法读取; LABEL=需核验; fi
        printf '[%s] %s\n  当前：%s\n  计划：%s\n' "$LABEL" "$KEY" "$CURRENT" "$VALUE"
    done <<< "$CONFIG"
    printf '\n候选配置（仅展示，未保存）：\n%s\n' "$CONFIG"
}

bbr_plan_menu() {
    local INPUT BW RTT ROLE MEM
    print_header "TCP 参数演练（只读）"
    while true; do
        read -rp '输入带宽（如 400M / 1G，回车返回）: ' INPUT || return 0
        [ -n "$INPUT" ] || return 0
        BW=$(bbr_parse_bandwidth_mbps "$INPUT") && break
        warn "请输入有效带宽"
    done
    while true; do
        read -rp '业务 RTT 估计（ms，默认 150，0 返回）: ' RTT || return 0
        RTT=${RTT:-150}; [ "$RTT" != 0 ] || return 0
        bbr_measure_uint "$RTT" 1 2000 && break
        warn "请输入 1–2000"
    done
    while true; do
        read -rp '用途：1 代理/加速（默认） 2 大文件/备份 3 网站/API/混合，0 返回: ' INPUT || return 0
        case "$INPUT" in ''|1) ROLE=proxy; break ;; 2) ROLE=bulk; break ;; 3) ROLE=mixed; break ;; 0) return 0 ;; *) warn "请输入 0–3" ;; esac
    done
    MEM=$(bbr_physical_memory_mb)
    bbr_measure_uint "$MEM" 1 4194304 || { error "无法读取内存，未生成方案"; return 1; }
    bbr_plan_render "$BW" "$RTT" "$MEM" "$ROLE"
}

bbr_sysctl_conflicts() {
    local KEYS
    command -v python3 >/dev/null 2>&1 || { error "此只读检查需要 python3；本入口不会安装依赖"; return 1; }
    KEYS=$(bbr_managed_keys)
    python3 - "${QUENCH_SYSCTL_ROOT:-/}" "$KEYS" <<'PY'
import fnmatch, pathlib, subprocess, sys
root = pathlib.Path(sys.argv[1])
def norm(key):
    key = key.lstrip('-')
    if '/' in key and ('.' not in key or key.index('/') < key.index('.')):
        return key
    return key.translate(str.maketrans('./', '/.'))
keys = {norm(k): k for k in sys.argv[2].splitlines() if k}
dirs = ['etc/sysctl.d', 'run/sysctl.d', 'usr/local/lib/sysctl.d', 'usr/lib/sysctl.d', 'lib/sysctl.d']
selected, hidden, errors = {}, [], []
for directory in dirs:
    path = root / directory
    try:
        files = sorted(path.glob('*.conf')) if path.exists() else []
        for f in files:
            if f.name in selected:
                hidden.append((f, selected[f.name]))
            else:
                selected[f.name] = f
    except OSError:
        errors.append(str(path))
def display(path):
    return '/' + str(path.relative_to(root))
def entries(path):
    try:
        if path.is_symlink() and str(path.resolve()) == '/dev/null':
            return []
        if not path.is_file() or path.stat().st_size > 2*1024*1024:
            raise ValueError()
        out = []
        for number, line in enumerate(path.read_text().splitlines(), 1):
            line = line.strip()
            if not line or line.startswith(('#', ';')): continue
            if '=' in line:
                key, value = line.split('=', 1)
                key, value = key.strip(), ' '.join(value.split())
            elif line.startswith('-'):
                key, value = line, None
            else:
                errors.append(display(path)+':'+str(number)); continue
            out.append((norm(key), value, display(path)+':'+str(number)))
        return out
    except (OSError, UnicodeError, ValueError, RuntimeError):
        errors.append(display(path)); return []
rows = []
for name in sorted(selected): rows.extend(entries(selected[name]))
main = root / 'etc/sysctl.conf'
main_rows = entries(main) if main.exists() or main.is_symlink() else []
print('sysctl 配置来源与冲突（只读）')
print('范围：Quench 网络调优管理的参数；按同名文件目录优先级及文件名字典序检查。')
print('分别展示 sysctl.d 和 procps --system（最后读取 /etc/sysctl.conf）的候选值。')
print('不执行 sysctl --system；不保证开机后服务/容器不会再次改写。\n')
count = 0
for key, label in sorted(keys.items()):
    matches = [r for r in rows if r[0] == key or fnmatch.fnmatchcase(key, r[0])]
    final = [r for r in main_rows if r[0] == key or fnmatch.fnmatchcase(key, r[0])]
    if not matches and not final: continue
    count += 1
    values = {r[1] for r in matches+final if r[1] is not None}
    kind = '存在不同值' if len(values)>1 else ('重复设置' if len(matches+final)>1 else '单一设置')
    print(f'{label} [{kind}]')
    if str(root) == '/':
        try:
            current = subprocess.run(['sysctl', '-n', label], text=True, capture_output=True, timeout=3)
            print('  当前运行值：' + (' '.join(current.stdout.split()) if current.returncode==0 else '无法读取'))
        except (OSError, subprocess.TimeoutExpired):
            print('  当前运行值：无法读取')
    for pattern, value, source in matches:
        print(f'  {source} : {pattern} = {value if value is not None else "排除通配"}')
    for pattern, value, source in final:
        print(f'  [procps 最后读取] {source} : {pattern} = {value if value is not None else "排除通配"}')
    exact = [r for r in matches if r[0] == key and r[1] is not None]
    wild = any(r[0] != key or r[1] is None for r in matches+final)
    if wild:
        print('  含通配/排除规则：列出候选来源，需结合实际加载器复核，不断言最终值。')
    else:
        candidate = exact[-1] if exact else None
        procps = final[-1] if final else candidate
        for mode, result in [('sysctl.d', candidate), ('procps --system', procps)]:
            print(f'  {mode} 候选：{result[1]} ← {result[2]}' if result else f'  {mode}：未找到显式配置')
    print()
if not count: print('未找到这些参数的显式配置；不代表所有运行值均为内核默认。')
if hidden:
    print('同名文件被高优先级文件遮蔽（包括 /dev/null 屏蔽）：')
    for low, high in hidden: print(f'  {display(low)} ← {display(high)}')
if errors:
    print('以下配置不可读取或无法完整解析，结论不完整：', file=sys.stderr)
    for error in errors: print('  '+error, file=sys.stderr)
    sys.exit(1)
PY
}

bbr_conflicts_menu() {
    print_header "sysctl 配置冲突检查"
    bbr_sysctl_conflicts
}
# ══════════════════════════════════════════════════════════
#  防火墙模块
# ══════════════════════════════════════════════════════════

QUENCH_SSH_FIREWALL_MODE_FILE="${QUENCH_SSH_FIREWALL_MODE_FILE:-/etc/quench/ssh-firewall-mode}"
QUENCH_UFW_DEFAULTS_FILE="${QUENCH_UFW_DEFAULTS_FILE:-/etc/default/ufw}"

fw_ssh_mode_get() {
    local MODE=limit
    if [ -e "$QUENCH_SSH_FIREWALL_MODE_FILE" ]; then
        MODE=$(cat "$QUENCH_SSH_FIREWALL_MODE_FILE") || return 1
    fi
    case "$MODE" in
        limit|panel) printf '%s\n' "$MODE" ;;
        *) error "SSH 防火墙模式配置无效，请在防火墙菜单重新选择"; return 1 ;;
    esac
}

fw_ssh_mode_save() {
    local MODE="$1" TMP
    case "$MODE" in limit|panel) ;; *) return 1 ;; esac
    [ ! -d "$QUENCH_SSH_FIREWALL_MODE_FILE" ] || return 1
    mkdir -p "$(dirname "$QUENCH_SSH_FIREWALL_MODE_FILE")" || return 1
    TMP=$(quench_mktemp "${QUENCH_SSH_FIREWALL_MODE_FILE}.tmp.XXXXXX") || return 1
    if ! { printf '%s\n' "$MODE" > "$TMP" && chmod 600 "$TMP" && mv -f "$TMP" "$QUENCH_SSH_FIREWALL_MODE_FILE"; }; then
        rm -f "$TMP"
        return 1
    fi
}

fw_ssh_mode_label() {
    case "$(fw_ssh_mode_get)" in
        limit) printf '连接限速（LIMIT）\n' ;;
        panel) printf '面板兼容（ALLOW）\n' ;;
        *) printf '配置无效\n' ;;
    esac
}

fw_ssh_mode_choose() {
    local CURRENT CH DEFAULT=1
    CURRENT=$(fw_ssh_mode_get) || CURRENT=limit
    [ "$CURRENT" != panel ] || DEFAULT=2
    menu_item "1" "连接限速：UFW LIMIT（默认）"
    menu_item "2" "面板兼容：普通 ALLOW（已安装或计划安装 1Panel）"
    echo "  面板兼容模式取消 UFW 的 SSH 连接频率限制；SSH 认证策略和 Fail2ban 配置保持不变。"
    echo "  Fail2ban 按认证失败封禁，与 UFW 连接限速并不等价。"
    read -rp "  SSH 防火墙模式 [1/2，默认 ${DEFAULT}，0 返回]: " CH || return 1
    case "${CH:-$DEFAULT}" in
        1) QUENCH_SSH_FIREWALL_CHOICE=limit ;;
        2) QUENCH_SSH_FIREWALL_CHOICE=panel ;;
        *) return 1 ;;
    esac
}

# 不执行配置文件；缺少 IPV6=no 时按双栈核对，避免只放行 IPv4 就宣布成功。
fw_ufw_ipv6_enabled() {
    local VALUE
    VALUE=$(awk -F= '
        $1 ~ /^[[:space:]]*IPV6[[:space:]]*$/ {
            value=$2; sub(/#.*/, "", value); gsub(/[[:space:]"\047]/, "", value)
        }
        END {print value}
    ' "$QUENCH_UFW_DEFAULTS_FILE" 2>/dev/null) || return 0
    [ "$VALUE" != no ]
}

fw_ufw_ssh_rule_ready() {
    local PORT="$1" MODE="$2" ACTION STATUS V6=no
    case "$MODE" in limit) ACTION=LIMIT ;; panel) ACTION=ALLOW ;; *) return 1 ;; esac
    STATUS=$(LC_ALL=C ufw status 2>/dev/null) || return 1
    fw_ufw_ipv6_enabled && V6=yes
    printf '%s\n' "$STATUS" | awk -v spec="$PORT/tcp" -v action="$ACTION" -v v6="$V6" '
        $1 == spec {
            family=4; pos=2
            if ($pos == "(v6)") {family=6; pos++}
            actual=$pos; pos++
            if ($pos == "IN") pos++
            if ($pos != "Anywhere") next
            # 不把网卡限定、OUT 或来源限定规则当成全局 SSH 放行。
            if (actual == action) found[family]=1
            else if (actual ~ /^(ALLOW|LIMIT|DENY|REJECT)$/) conflict=1
        }
        END {exit !(found[4] && (v6 != "yes" || found[6]) && !conflict)}
    '
}

fw_ufw_set_ssh_port() {
    local PORT="$1" MODE="$2" ACTION
    [[ "$PORT" =~ ^[0-9]+$ ]] && [ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ] || return 1
    case "$MODE" in limit) ACTION=limit ;; panel) ACTION=allow ;; *) return 1 ;; esac
    # 已匹配时不重复写入，保留 1Panel 自己的规则备注 / UUID。
    if fw_ufw_ssh_rule_ready "$PORT" "$MODE"; then return 0; fi
    if ufw_port_rule_present "$PORT" 'DENY|REJECT' broad; then
        error "SSH $PORT/tcp 存在宽泛拒绝规则，请先检查规则冲突"
        return 1
    fi
    # 普通 allow/limit 会原地替换同条件的另一动作；prepend/insert 会跳过它。
    # 不先删除当前规则，避免迁移现有 SSH 端口时出现放行空窗。
    fw_ufw_run "$ACTION" "$PORT/tcp"
}

# 保留原始错误与具体命令。不能把 default / logging / allow 的失败合成一句
# “基础策略失败”，更不能为了隐藏日志错误而跳过原始命令的退出状态。
fw_ufw_run() {
    local OUTPUT RC=0
    OUTPUT=$(quench_mktemp) || { error "无法创建 UFW 输出临时文件，未执行命令"; return 1; }
    LC_ALL=C ufw "$@" > "$OUTPUT" 2>&1 || RC=$?
    if [ -n "${SAFETY_SCRIPT:-}" ] && [ -f "$SAFETY_SCRIPT" ]; then
        (
            umask 077
            {
                printf '\n%s ufw %s (exit %s)\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" "$RC"
                cat "$OUTPUT"
            } >> "$SAFETY_SCRIPT.apply.log"
        ) || warn "无法保存 UFW 操作日志"
    fi
    if [ "$RC" -ne 0 ]; then
        error "UFW 命令失败：ufw $*（退出码 ${RC}）"
        tail -n 30 "$OUTPUT"
        [ -z "${SAFETY_SCRIPT:-}" ] || warn "操作日志：$SAFETY_SCRIPT.apply.log"
    fi
    rm -f "$OUTPUT"
    return "$RC"
}

fw_ssh_mode_apply() {
    local MODE="$1" PORT PORTS
    case "$MODE" in limit|panel) ;; *) return 1 ;; esac
    [ "$(fw_detect)" = ufw ] && [ "$(fw_running ufw)" = active ] \
        || { error "请先通过安装 / 修复启用 UFW，再迁移 SSH 规则"; return 1; }
    safety_arm ssh_firewall_mode || return 1
    if ! PORTS=$(ssh_effective_ports) || [ -z "$PORTS" ]; then
        safety_rollback_after_failure
        error "无法确定 SSH 端口，未迁移规则"
        return 1
    fi
    while IFS= read -r PORT; do
        if ! fw_ufw_set_ssh_port "$PORT" "$MODE" || ! fw_ufw_ssh_rule_ready "$PORT" "$MODE"; then
            safety_rollback_after_failure
            error "SSH $PORT/tcp 规则迁移或双栈验证失败，已请求恢复原配置"
            return 1
        fi
    done <<< "$PORTS"
    if ! fw_ssh_mode_save "$MODE"; then
        safety_rollback_after_failure
        error "SSH 防火墙模式保存失败，已请求恢复原配置"
        return 1
    fi
    info "SSH 防火墙模式已应用：$(fw_ssh_mode_label)"
    safety_confirm || return 1
    if [ "$MODE" = panel ] && ! safety_timer_pending; then
        info "如已安装 1Panel，请在其防火墙页面重新同步并刷新，以核对面板记录"
    fi
}

fw_ssh_mode_setup() {
    print_header "SSH 防火墙模式 / 1Panel 兼容迁移"
    echo "  当前模式：$(fw_ssh_mode_label)"
    fw_ssh_mode_choose || return 1
    fw_ssh_mode_apply "$QUENCH_SSH_FIREWALL_CHOICE"
}

fw_running() {
    local TYPE="$1"
    case "$TYPE" in
        ufw) LC_ALL=C ufw status 2>/dev/null | grep -F 'Status: active' >/dev/null && echo active || echo inactive ;;
        firewalld) svc_is_active firewalld && echo active || echo inactive ;;
        conflict) echo conflict ;;
        *) echo none ;;
    esac
}

# 优先返回正在运行的后端；两者同时存在则显式报告冲突。
fw_detect() {
    local HAS_UFW=false HAS_FWD=false ACTIVE_UFW=false ACTIVE_FWD=false
    command -v ufw >/dev/null 2>&1 && HAS_UFW=true
    command -v firewall-cmd >/dev/null 2>&1 && HAS_FWD=true
    [ "$HAS_UFW" = true ] && [ "$(fw_running ufw)" = active ] && ACTIVE_UFW=true
    [ "$HAS_FWD" = true ] && [ "$(fw_running firewalld)" = active ] && ACTIVE_FWD=true
    if { [ "$ACTIVE_UFW" = true ] && [ "$ACTIVE_FWD" = true ]; } \
        || { [ "$HAS_UFW" = true ] && [ "$HAS_FWD" = true ] && [ "$ACTIVE_UFW" = false ] && [ "$ACTIVE_FWD" = false ]; }; then
        echo conflict
    elif [ "$ACTIVE_UFW" = true ]; then
        echo ufw
    elif [ "$ACTIVE_FWD" = true ]; then
        echo firewalld
    elif [ "$HAS_UFW" = true ]; then
        echo ufw
    elif [ "$HAS_FWD" = true ]; then
        echo firewalld
    else
        echo none
    fi
}

fw_port_spec_normalize() {
    local INPUT="$1" TYPE="$2" BASE PROTO START END SEP OUT_SEP
    [[ "$INPUT" =~ ^[0-9]+([:-][0-9]+)?(/(tcp|udp))?$ ]] || return 1
    if [[ "$INPUT" == */* ]]; then
        PROTO="${INPUT##*/}"; BASE="${INPUT%/*}"
    else
        PROTO=tcp; BASE="$INPUT"
    fi
    if [[ "$BASE" == *:* ]]; then SEP=:; elif [[ "$BASE" == *-* ]]; then SEP=-; else SEP=""; fi
    if [ -n "$SEP" ]; then
        START="${BASE%%"$SEP"*}"; END="${BASE##*"$SEP"}"
    else
        START="$BASE"; END="$BASE"
    fi
    [ "$START" -ge 1 ] && [ "$START" -le 65535 ] \
        && [ "$END" -ge "$START" ] && [ "$END" -le 65535 ] || return 1
    [ "$TYPE" = ufw ] && OUT_SEP=: || OUT_SEP=-
    if [ "$START" = "$END" ]; then
        printf '%s/%s\n' "$START" "$PROTO"
    else
        printf '%s%s%s/%s\n' "$START" "$OUT_SEP" "$END" "$PROTO"
    fi
}

fw_ipv4_valid() {
    local VALUE="${1%%/*}" PREFIX="" OCTET
    local -a OCTETS=()
    [[ "$1" == */* ]] && PREFIX="${1##*/}"
    [[ "$VALUE" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
    IFS=. read -r -a OCTETS <<< "$VALUE"
    for OCTET in "${OCTETS[@]}"; do
        [[ "$OCTET" =~ ^[0-9]+$ ]] && [ "$OCTET" -le 255 ] || return 1
    done
    [ -z "$PREFIX" ] || { [[ "$PREFIX" =~ ^[0-9]+$ ]] && [ "$PREFIX" -le 32 ]; }
}

fw_ip_family() {
    local VALUE="$1" PREFIX
    if [[ "$VALUE" == *:* ]]; then
        if command -v python3 >/dev/null 2>&1; then
            python3 -c 'import ipaddress,sys; ipaddress.ip_network(sys.argv[1], strict=False)' "$VALUE" >/dev/null 2>&1 || return 1
        else
            [[ "$VALUE" =~ ^[0-9A-Fa-f:]+(/[0-9]+)?$ ]] || return 1
            if [[ "$VALUE" == */* ]]; then
                PREFIX="${VALUE##*/}"
                [ "$PREFIX" -le 128 ] || return 1
            fi
        fi
        echo ipv6
    elif fw_ipv4_valid "$VALUE"; then
        echo ipv4
    else
        return 1
    fi
}

fw_firewalld_zone() {
    local ZONE="" IFACE=""
    if command -v firewall-cmd >/dev/null 2>&1 && svc_is_active firewalld; then
        IFACE=$(default_iface 2>/dev/null || true)
        [ -n "$IFACE" ] && ZONE=$(firewall-cmd --get-zone-of-interface="$IFACE" 2>/dev/null || true)
    fi
    if [ -z "$ZONE" ] && command -v firewall-cmd >/dev/null 2>&1; then
        ZONE=$(firewall-cmd --get-default-zone 2>/dev/null || true)
    fi
    [ -z "$ZONE" ] && [ -f /etc/firewalld/firewalld.conf ] \
        && ZONE=$(awk -F= '$1 == "DefaultZone" {print $2; exit}' /etc/firewalld/firewalld.conf)
    printf '%s\n' "${ZONE:-public}"
}

fw_warn_environment() {
    if svc_is_active docker 2>/dev/null || { command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; }; then
        warn "检测到 Docker：容器发布端口可能绕过 UFW，请同时检查绑定地址与 DOCKER-USER 规则"
    fi
    warn "本机防火墙不会修改云厂商安全组，请确保 SSH 端口已在云端放行"
}

fw_ufw_allow_ssh() {
    local PORT PORTS MODE COUNT=0
    MODE=$(fw_ssh_mode_get) || return 1
    PORTS=$(ssh_effective_ports)
    [ -n "$PORTS" ] || { error "无法确定 SSH 端口，拒绝启用 UFW"; return 1; }
    while IFS= read -r PORT; do
        [ -n "$PORT" ] || continue
        fw_ufw_set_ssh_port "$PORT" "$MODE" \
            || { error "ufw 无法按 $MODE 模式放行 SSH ${PORT}/tcp"; return 1; }
        COUNT=$((COUNT + 1))
    done <<< "$PORTS"
    [ "$COUNT" -gt 0 ]
}

fw_firewalld_allow_ssh() {
    local MODE="$1" ZONE="$2" PORT PORTS COUNT=0
    PORTS=$(ssh_effective_ports)
    [ -n "$PORTS" ] || { error "无法确定 SSH 端口，拒绝启用 firewalld"; return 1; }
    while IFS= read -r PORT; do
        [ -n "$PORT" ] || continue
        if [ "$MODE" = offline ]; then
            firewall-offline-cmd --zone="$ZONE" --add-port="${PORT}/tcp" >/dev/null 2>&1 \
                || { error "firewalld 无法预先放行 SSH ${PORT}/tcp"; return 1; }
        else
            firewall-cmd --permanent --zone="$ZONE" --add-port="${PORT}/tcp" >/dev/null 2>&1 \
                || { error "firewalld 无法放行 SSH ${PORT}/tcp"; return 1; }
        fi
        COUNT=$((COUNT + 1))
    done <<< "$PORTS"
    [ "$COUNT" -gt 0 ] || return 1
    [ "$MODE" = offline ] || firewall-cmd --reload >/dev/null 2>&1
}

fw_allow_web_ports() {
    local TYPE="$1" MODE="${2:-online}" ZONE="${3:-public}" PORT
    for PORT in 80 443; do
        case "$TYPE:$MODE" in
            ufw:*) fw_ufw_run allow "${PORT}/tcp" || return 1 ;;
            firewalld:offline) firewall-offline-cmd --zone="$ZONE" --add-port="${PORT}/tcp" >/dev/null 2>&1 || return 1 ;;
            firewalld:online) firewall-cmd --permanent --zone="$ZONE" --add-port="${PORT}/tcp" >/dev/null 2>&1 || return 1 ;;
        esac
    done
    if [ "$TYPE:$MODE" = firewalld:online ]; then
        firewall-cmd --reload >/dev/null 2>&1 || return 1
    fi
}

fw_install() {
    local TYPE="$1" WEB_CONFIRM=n MODE=offline ZONE PORT SSH_MODE
    print_header "安装并配置防火墙"
    if [ "$TYPE" = ufw ]; then
        fw_ssh_mode_choose || return 1
        SSH_MODE="$QUENCH_SSH_FIREWALL_CHOICE"
    fi
    fw_warn_environment
    echo -e "  ${BOLD}必须放行：${NC}SSH $(ssh_effective_ports_csv)/tcp"
    ui_read_yes_no WEB_CONFIRM "  这台机器是否对外提供 HTTP/HTTPS？(y/N): " n || return 1
    echo "$WEB_CONFIRM" | grep -qiE '^y(es)?$' && WEB_CONFIRM=y || WEB_CONFIRM=n

    pkg_install "$TYPE" || { error "安装 $TYPE 失败"; return 1; }
    safety_arm "${TYPE}_install" || return 1
    case "$TYPE" in
        ufw)
            fw_ssh_mode_save "$SSH_MODE" \
                || { safety_rollback_after_failure; error "无法保存 SSH 防火墙模式"; return 1; }
            # SSH 先放行；安装 / 修复可能面对的是已启用的 UFW，不能先改默认拒绝。
            if ! fw_ufw_allow_ssh \
                || ! fw_ufw_run default deny incoming \
                || ! fw_ufw_run default allow outgoing \
                || ! fw_ufw_run logging low; then
                error "UFW 基础配置失败，停止后续启用步骤并请求恢复；原始错误见上方"
                safety_rollback_after_failure
                return 1
            fi
            if [ "$WEB_CONFIRM" = y ] && ! fw_allow_web_ports ufw; then
                safety_rollback_after_failure
                error "HTTP/HTTPS 放行失败，未启用 UFW"
                return 1
            fi
            fw_ufw_run --force enable && [ "$(fw_running ufw)" = active ] \
                || { safety_rollback_after_failure; error "UFW 启用失败"; return 1; }
            while IFS= read -r PORT; do
                fw_ufw_ssh_rule_ready "$PORT" "$SSH_MODE" \
                    || { safety_rollback_after_failure; error "UFW 启用后 SSH ${PORT}/tcp 规则验证失败"; return 1; }
            done < <(ssh_effective_ports)
            ;;
        firewalld)
            ZONE=$(fw_firewalld_zone)
            if [ "$(fw_running firewalld)" = active ]; then
                MODE=online
            elif ! command -v firewall-offline-cmd >/dev/null 2>&1; then
                cancel_safety_timer
                error "缺少 firewall-offline-cmd，拒绝在 SSH 规则写入前启动 firewalld"
                return 1
            fi
            fw_firewalld_allow_ssh "$MODE" "$ZONE" \
                || { safety_rollback_after_failure; return 1; }
            if [ "$WEB_CONFIRM" = y ] && ! fw_allow_web_ports firewalld "$MODE" "$ZONE"; then
                safety_rollback_after_failure
                error "HTTP/HTTPS 放行失败，未启用 firewalld"
                return 1
            fi
            svc_enable firewalld || warn "firewalld 开机自启设置失败：重启后防火墙不会自动生效"
            if [ "$MODE" != online ] && ! svc_start firewalld; then
                safety_rollback_after_failure
                error "firewalld 启动失败"
                return 1
            fi
            [ "$(fw_running firewalld)" = active ] \
                || { safety_rollback_after_failure; error "firewalld 未进入运行状态"; return 1; }
            while IFS= read -r PORT; do
                firewall-cmd --zone="$ZONE" --query-port="${PORT}/tcp" >/dev/null 2>&1 \
                    || { error "firewalld 启动后未放行 SSH ${PORT}/tcp"; return 1; }
            done < <(ssh_effective_ports)
            ;;
        *) cancel_safety_timer; return 1 ;;
    esac
    info "$TYPE 已使用最小开放策略启用 ✓"
    [ "$WEB_CONFIRM" = y ] && info "HTTP 80/tcp 与 HTTPS 443/tcp 已放行"
    safety_confirm
}

ufw_show_rules() {
    print_header "防火墙规则 — UFW"
    ufw status verbose 2>/dev/null
    echo ""
    ufw status numbered 2>/dev/null
}

ufw_add_port() {
    local INPUT SPEC DIR
    print_header "添加端口规则 — UFW"
    read -rp "  端口（如 80、53/udp、3000:3010/tcp）: " INPUT
    [ -n "$INPUT" ] || return
    SPEC=$(fw_port_spec_normalize "$INPUT" ufw) || { error "端口或协议格式无效"; return 1; }
    read -rp "  方向 [in/out，默认 in]: " DIR
    DIR="${DIR:-in}"
    [[ "$DIR" =~ ^(in|out)$ ]] || { error "方向只能是 in 或 out"; return 1; }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    ufw allow "$DIR" "$SPEC" >/dev/null 2>&1 && info "已放行 $DIR $SPEC ✓" || error "添加失败"
}

ufw_delete_numbered_rule() {
    local TITLE="$1" NUM
    while true; do
        print_header "$TITLE — UFW"
        ufw status numbered 2>/dev/null
        read -rp "  输入规则编号（回车返回）: " NUM
        [ -n "$NUM" ] || return
        [[ "$NUM" =~ ^[0-9]+$ ]] || { error "无效编号"; continue; }
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        echo y | ufw delete "$NUM" >/dev/null 2>&1 && info "规则 [$NUM] 已删除 ✓" || error "删除失败"
        sleep 1
    done
}

ufw_del_port() { ufw_delete_numbered_rule "删除端口规则"; }
ufw_del_ip() { ufw_delete_numbered_rule "删除 IP 规则"; }

ufw_block_ip() {
    local IP FAMILY
    print_header "拉黑 IP — UFW"
    read -rp "  IP 或 CIDR: " IP
    [ -n "$IP" ] || return
    FAMILY=$(fw_ip_family "$IP") || { error "IP/CIDR 格式无效"; return 1; }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    ufw deny from "$IP" to any >/dev/null 2>&1 \
        && info "已拉黑 ${IP}（${FAMILY}）✓" || error "操作失败"
}

fw_prompt_allow_scope() {
    local TYPE="$1" CH INPUT SPEC
    FW_ALLOW_SCOPE=""
    menu_item "1" "仅 SSH（推荐）"
    menu_item "2" "指定端口/协议"
    menu_item "3" "所有服务" "$YELLOW"
    read -rp "$(ui_prompt '选择放行范围 [1-3]: ')" CH
    case "$CH" in
        1)
            FW_ALLOW_SCOPE=ssh
            ;;
        2)
            read -rp "  端口（如 443/tcp、53/udp）: " INPUT
            SPEC=$(fw_port_spec_normalize "$INPUT" "$TYPE") || return 1
            FW_ALLOW_SCOPE="$SPEC"
            ;;
        3) FW_ALLOW_SCOPE=all ;;
        *) return 1 ;;
    esac
}

ufw_allow_ip() {
    local IP FAMILY SCOPE BASE PROTO PORT FAILED=false
    print_header "放行来源 IP — UFW"
    read -rp "  IP 或 CIDR: " IP
    [ -n "$IP" ] || return
    FAMILY=$(fw_ip_family "$IP") || { error "IP/CIDR 格式无效"; return 1; }
    fw_prompt_allow_scope ufw || { error "放行范围无效"; return 1; }
    SCOPE="$FW_ALLOW_SCOPE"
    if [ "$SCOPE" = all ]; then
        warn "这将允许 $IP 访问所有服务"
        ufw allow from "$IP" to any >/dev/null 2>&1 || FAILED=true
    elif [ "$SCOPE" = ssh ]; then
        while IFS= read -r PORT; do
            [ -n "$PORT" ] || continue
            ufw allow from "$IP" to any port "$PORT" proto tcp >/dev/null 2>&1 || FAILED=true
        done < <(ssh_effective_ports)
    else
        BASE="${SCOPE%/*}"; PROTO="${SCOPE##*/}"
        ufw allow from "$IP" to any port "$BASE" proto "$PROTO" >/dev/null 2>&1 || FAILED=true
    fi
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    [ "$FAILED" = false ] && info "已放行 ${IP}（${FAMILY}，范围 ${SCOPE}）✓" || error "操作失败"
}

ufw_quick_allow() {
    local CONFIRM PORT MODE
    print_header "快速放行 Web 服务 — UFW"
    echo -e "  将保证 SSH $(ssh_effective_ports_csv)/tcp，并放行 80/tcp、443/tcp"
    ui_read_yes_no CONFIRM "  确认？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$' || return
    MODE=$(fw_ssh_mode_get) || return 1
    fw_ufw_allow_ssh || return 1
    while IFS= read -r PORT; do
        fw_ufw_ssh_rule_ready "$PORT" "$MODE" || return 1
    done < <(ssh_effective_ports)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    fw_allow_web_ports ufw \
        && info "SSH / HTTP / HTTPS 已放行 ✓" || error "放行失败"
}

fwd_show_rules() {
    local ZONE
    ZONE=$(fw_firewalld_zone)
    print_header "防火墙规则 — firewalld"
    firewall-cmd --zone="$ZONE" --list-all 2>/dev/null
}

fwd_add_port() {
    local INPUT SPEC ZONE
    print_header "添加端口规则 — firewalld"
    read -rp "  端口（如 80/tcp、53/udp、3000-3010/tcp）: " INPUT
    [ -n "$INPUT" ] || return
    SPEC=$(fw_port_spec_normalize "$INPUT" firewalld) || { error "端口或协议格式无效"; return 1; }
    ZONE=$(fw_firewalld_zone)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    firewall-cmd --permanent --zone="$ZONE" --add-port="$SPEC" >/dev/null 2>&1 \
        && firewall-cmd --reload >/dev/null 2>&1 \
        && info "已放行 $SPEC ✓" || error "添加失败"
}

fwd_del_port() {
    local INPUT SPEC ZONE
    print_header "删除端口规则 — firewalld"
    ZONE=$(fw_firewalld_zone)
    firewall-cmd --zone="$ZONE" --list-ports 2>/dev/null
    read -rp "  输入要删除的端口/协议: " INPUT
    [ -n "$INPUT" ] || return
    SPEC=$(fw_port_spec_normalize "$INPUT" firewalld) || { error "格式无效"; return 1; }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    firewall-cmd --permanent --zone="$ZONE" --remove-port="$SPEC" >/dev/null 2>&1 \
        && firewall-cmd --reload >/dev/null 2>&1 \
        && info "端口 $SPEC 已删除 ✓" || error "删除失败"
}

fwd_block_ip() {
    local IP FAMILY ZONE RULE
    print_header "拉黑 IP — firewalld"
    read -rp "  IP 或 CIDR: " IP
    [ -n "$IP" ] || return
    FAMILY=$(fw_ip_family "$IP") || { error "IP/CIDR 格式无效"; return 1; }
    ZONE=$(fw_firewalld_zone)
    RULE="rule family='${FAMILY}' source address='${IP}' reject"
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    firewall-cmd --permanent --zone="$ZONE" --add-rich-rule="$RULE" >/dev/null 2>&1 \
        && firewall-cmd --reload >/dev/null 2>&1 \
        && info "已拉黑 $IP ✓" || error "操作失败"
}

fwd_allow_ip() {
    local IP FAMILY SCOPE BASE PROTO ZONE RULE PORT FAILED=false
    print_header "放行来源 IP — firewalld"
    read -rp "  IP 或 CIDR: " IP
    [ -n "$IP" ] || return
    FAMILY=$(fw_ip_family "$IP") || { error "IP/CIDR 格式无效"; return 1; }
    fw_prompt_allow_scope firewalld || { error "放行范围无效"; return 1; }
    SCOPE="$FW_ALLOW_SCOPE"
    ZONE=$(fw_firewalld_zone)
    if [ "$SCOPE" = all ]; then
        warn "这将允许 $IP 访问所有服务"
        RULE="rule family='${FAMILY}' source address='${IP}' accept"
        firewall-cmd --permanent --zone="$ZONE" --add-rich-rule="$RULE" >/dev/null 2>&1 || FAILED=true
    elif [ "$SCOPE" = ssh ]; then
        while IFS= read -r PORT; do
            [ -n "$PORT" ] || continue
            RULE="rule family='${FAMILY}' source address='${IP}' port port='${PORT}' protocol='tcp' accept"
            firewall-cmd --permanent --zone="$ZONE" --add-rich-rule="$RULE" >/dev/null 2>&1 || FAILED=true
        done < <(ssh_effective_ports)
    else
        BASE="${SCOPE%/*}"; PROTO="${SCOPE##*/}"
        RULE="rule family='${FAMILY}' source address='${IP}' port port='${BASE}' protocol='${PROTO}' accept"
        firewall-cmd --permanent --zone="$ZONE" --add-rich-rule="$RULE" >/dev/null 2>&1 || FAILED=true
    fi
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    [ "$FAILED" = false ] && firewall-cmd --reload >/dev/null 2>&1 \
        && info "已放行 ${IP}（范围 ${SCOPE}）✓" || error "操作失败"
}

fwd_del_ip() {
    local ZONE NUM i=1
    local RULES=() RULE
    ZONE=$(fw_firewalld_zone)
    while IFS= read -r RULE; do [ -n "$RULE" ] && RULES+=("$RULE"); done < <(firewall-cmd --zone="$ZONE" --list-rich-rules 2>/dev/null)
    [ "${#RULES[@]}" -gt 0 ] || { warn "暂无 Rich Rule"; return; }
    print_header "删除 IP 规则 — firewalld"
    for RULE in "${RULES[@]}"; do echo -e "  ${YELLOW}[$i]${NC} $RULE"; i=$((i + 1)); done
    read -rp "  输入要删除的规则编号: " NUM
    [[ "$NUM" =~ ^[0-9]+$ ]] && [ "$NUM" -ge 1 ] && [ "$NUM" -le "${#RULES[@]}" ] \
        || { error "无效编号"; return 1; }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    firewall-cmd --permanent --zone="$ZONE" --remove-rich-rule="${RULES[$((NUM - 1))]}" >/dev/null 2>&1 \
        && firewall-cmd --reload >/dev/null 2>&1 \
        && info "规则 [$NUM] 已删除 ✓" || error "删除失败"
}

fwd_quick_allow() {
    local CONFIRM ZONE
    print_header "快速放行 Web 服务 — firewalld"
    echo -e "  将保证 SSH $(ssh_effective_ports_csv)/tcp，并放行 80/tcp、443/tcp"
    ui_read_yes_no CONFIRM "  确认？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$' || return
    ZONE=$(fw_firewalld_zone)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    fw_firewalld_allow_ssh online "$ZONE" && fw_allow_web_ports firewalld online "$ZONE" \
        && info "SSH / HTTP / HTTPS 已放行 ✓" || error "放行失败"
}

fw_uninstall() {
    local TYPE="$1" CONFIRM PURGE CONFIG_DIR
    print_header "卸载 $TYPE"
    warn "卸载会停止该防火墙，主机将交由云安全组或其他防火墙保护"
    warn "默认保留配置；不会 flush iptables/nftables，也不会删除其他管理器的规则"
    ui_read_yes_no CONFIRM "  确认卸载？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
    case "$TYPE" in
        ufw) ufw --force disable >/dev/null 2>&1 || true; CONFIG_DIR=/etc/ufw ;;
        firewalld) svc_stop firewalld >/dev/null 2>&1 || true; svc_disable firewalld >/dev/null 2>&1 || true; CONFIG_DIR=/etc/firewalld ;;
        *) return 1 ;;
    esac
    pkg_remove "$TYPE" || { error "卸载 $TYPE 失败"; return 1; }
    info "$TYPE 已卸载，配置目录已保留 ✓"
    if [ -d "$CONFIG_DIR" ]; then
        read -rp "  输入 PURGE 才会删除整个 ${CONFIG_DIR}（含非 Quench 规则）: " PURGE
        if [ "$PURGE" = PURGE ]; then
            rm -rf "$CONFIG_DIR"
            info "已删除 ${CONFIG_DIR}；该操作需从配置备份恢复"
        fi
    fi
}

ufw_menu() {
    while true; do
        local STATUS ST_COLOR CH OK=true
        STATUS=$(fw_running ufw); [ "$STATUS" = active ] && ST_COLOR="$GREEN" || ST_COLOR="$RED"
        print_header "防火墙管理 — UFW"
        echo -e "  服务状态: ${ST_COLOR}${BOLD}${STATUS}${NC}"
        echo "  SSH 模式: $(fw_ssh_mode_label)"
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        [ "$STATUS" = active ] && menu_item "1" "关闭防火墙" "$YELLOW" || menu_item "1" "开启防火墙"
        menu_pair "2" "查看规则" "3" "添加端口"
        menu_pair "4" "删除端口" "5" "拉黑 IP"
        menu_pair "6" "放行来源 IP" "7" "删除 IP 规则"
        menu_item "8" "快速放行 SSH + Web"
        menu_item "p" "SSH 防火墙模式 / 1Panel 兼容迁移"
        menu_pair "u" "安装 / 修复" "9" "安全卸载 UFW" "$CYAN" "$YELLOW"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        read -rp "$(ui_prompt '选择操作 [0-9 / p / u]: ')" CH
        case "$CH" in 1|3|4|5|6|7|8) safety_arm ufw || continue ;; esac
        case "$CH" in
            1)
                if [ "$STATUS" = active ]; then
                    ufw --force disable >/dev/null 2>&1 || OK=false
                else
                    ufw --force enable >/dev/null 2>&1 || OK=false
                fi
                ;;
            2) ufw_show_rules; OK=false ;;
            3) ufw_add_port || OK=false ;;
            4) ufw_del_port || OK=false ;;
            5) ufw_block_ip || OK=false ;;
            6) ufw_allow_ip || OK=false ;;
            7) ufw_del_ip || OK=false ;;
            8) ufw_quick_allow || OK=false ;;
            p|P) fw_ssh_mode_setup; OK=false ;;
            u|U) fw_install ufw; OK=false ;;
            9) fw_uninstall ufw; return ;;
            0) return ;;
            00) safe_clear; exit 0 ;;
            *) warn "无效选项"; OK=false ;;
        esac
        case "$CH" in 1|3|4|5|6|7|8) if [ "$OK" = true ]; then safety_confirm; else safety_rollback_after_failure; fi ;; esac
        [ "$CH" != 0 ] && ui_pause
    done
}

fwd_menu() {
    while true; do
        local STATUS ST_COLOR CH OK=true
        STATUS=$(fw_running firewalld); [ "$STATUS" = active ] && ST_COLOR="$GREEN" || ST_COLOR="$RED"
        print_header "防火墙管理 — firewalld"
        echo -e "  服务状态: ${ST_COLOR}${BOLD}${STATUS}${NC}"
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        [ "$STATUS" = active ] && menu_item "1" "关闭防火墙" "$YELLOW" || menu_item "1" "开启防火墙"
        menu_pair "2" "查看规则" "3" "添加端口"
        menu_pair "4" "删除端口" "5" "拉黑 IP"
        menu_pair "6" "放行来源 IP" "7" "删除 IP 规则"
        menu_item "8" "快速放行 SSH + Web"
        menu_pair "u" "安装 / 修复" "9" "安全卸载 firewalld" "$CYAN" "$YELLOW"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        read -rp "$(ui_prompt '选择操作 [0-9 / u]: ')" CH
        case "$CH" in 1|3|4|5|6|7|8) safety_arm firewalld || continue ;; esac
        case "$CH" in
            1)
                if [ "$STATUS" = active ]; then
                    svc_stop firewalld || OK=false
                else
                    svc_start firewalld || OK=false
                fi
                ;;
            2) fwd_show_rules; OK=false ;;
            3) fwd_add_port || OK=false ;;
            4) fwd_del_port || OK=false ;;
            5) fwd_block_ip || OK=false ;;
            6) fwd_allow_ip || OK=false ;;
            7) fwd_del_ip || OK=false ;;
            8) fwd_quick_allow || OK=false ;;
            u|U) fw_install firewalld; OK=false ;;
            9) fw_uninstall firewalld; return ;;
            0) return ;;
            00) safe_clear; exit 0 ;;
            *) warn "无效选项"; OK=false ;;
        esac
        case "$CH" in 1|3|4|5|6|7|8) if [ "$OK" = true ]; then safety_confirm; else safety_rollback_after_failure; fi ;; esac
        [ "$CH" != 0 ] && ui_pause
    done
}

firewall_menu() {
    while true; do
        local FW_TYPE CH
        FW_TYPE=$(fw_detect)
        case "$FW_TYPE" in
            none)
                print_header "防火墙管理"
                warn "未检测到已安装的防火墙"
                menu_item "1" "UFW  Ubuntu / Debian 推荐"
                menu_item "2" "firewalld  Rocky / Fedora 推荐"
                menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
                read -rp "$(ui_prompt '选择防火墙 [0-2]: ')" CH
                case "$CH" in
                    1) fw_install ufw; ui_continue ;;
                    2) fw_install firewalld; ui_continue ;;
                    0) return ;;
                    00) safe_clear; exit 0 ;;
                    *) warn "无效选项" ;;
                esac
                ;;
            conflict)
                print_header "防火墙冲突"
                warn "同时检测到 UFW 与 firewalld，拒绝自动选择以避免管理错误后端"
                echo -e "  UFW: $(fw_running ufw)    firewalld: $(fw_running firewalld)"
                menu_pair "1" "管理 UFW" "2" "管理 firewalld"
                menu_item "0" "返回主菜单"
                read -rp "$(ui_prompt '选择要管理的后端 [0-2]: ')" CH
                case "$CH" in 1) ufw_menu ;; 2) fwd_menu ;; *) return ;; esac
                ;;
            ufw) ufw_menu; return ;;
            firewalld) fwd_menu; return ;;
        esac
    done
}
# ── 用户与 SSH 访问管理子菜单 ──────────────────────────────
user_management_menu() {
    while true; do
        local CUR_PORT CUR_PWD CUR_PUBKEY AUTH_LABEL ROOT_LOGIN CHOICE
        CUR_PORT=$(get_config Port)
        CUR_PWD=$(get_config PasswordAuthentication)
        CUR_PUBKEY=$(get_config PubkeyAuthentication)
        ROOT_LOGIN=$(get_config PermitRootLogin)
        if [ "$CUR_PWD" = no ] && [ "$CUR_PUBKEY" = yes ]; then AUTH_LABEL="仅密钥"
        elif [ "$CUR_PWD" = yes ]; then AUTH_LABEL="允许密码"
        else AUTH_LABEL="未确认"; fi

        print_header "用户与 SSH 访问管理"
        status_pair "用户" "$(user_count) · 管理员 $(user_admin_count)" "active" \
                    "SSH" "${CUR_PORT:-22} · $AUTH_LABEL" "active"
        status_pair "root SSH" "${ROOT_LOGIN:-未确认}" "$([ "$ROOT_LOGIN" = no ] && echo active || echo warning)" \
                    "当前用户" "$(user_current_actor)" "active"
        echo ""
        menu_div
        menu_pair "1" "查看用户与权限" "2" "创建用户"
        menu_pair "3" "管理 sudo 权限" "4" "修改/锁定密码"
        menu_pair "5" "管理用户公钥" "6" "删除用户"
        menu_pair "7" "SSH 登录策略" "8" "修改 SSH 端口"
        menu_pair "9" "SSH 状态与检查" "w" "推荐安全向导"
        menu_item "r" "修改用户名 / 临时维护账号"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div
        echo ""
        read -rp "$(ui_prompt '选择操作 [0-9 / w / r]: ')" CHOICE

        case "$CHOICE" in
            1) user_show_list; ui_pause ;;
            2) user_create; ui_pause ;;
            3) user_admin_manage; ui_pause ;;
            4) user_password_manage; ui_pause ;;
            5) user_ssh_keys_manage ;;
            6) user_delete; ui_pause ;;
            7) set_login_mode; ui_pause ;;
            8) change_port; ui_pause ;;
            9) ssh_security_status; ui_pause ;;
            w|W) user_recommended_wizard; ui_pause ;;
            r|R) quench_user_rename_menu ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}
# ══════════════════════════════════════════════════════════
#  DNS 管理与诊断模块
# ══════════════════════════════════════════════════════════

dns_resolv_file() { printf '%s\n' "${DNS_RESOLV_FILE:-/etc/resolv.conf}"; }
dns_resolved_dropin() { printf '%s\n' "${DNS_RESOLVED_DROPIN:-/etc/systemd/resolved.conf.d/99-quench.conf}"; }
dns_resolvconf_head() { printf '%s\n' "${DNS_RESOLVCONF_HEAD:-/etc/resolvconf/resolv.conf.d/head}"; }

dns_nm_default_iface() {
    default_iface 2>/dev/null || true
}

dns_nm_connection_uuid() {
    local IFACE="${1:-}" UUID
    [ -n "$IFACE" ] || return 1
    UUID=$(nmcli -g GENERAL.CON-UUID device show "$IFACE" 2>/dev/null | awk 'NF && $0 != "--" {print; exit}')
    if [ -z "$UUID" ]; then
        UUID=$(nmcli -t -f UUID,DEVICE connection show --active 2>/dev/null \
            | awk -F: -v iface="$IFACE" '$2 == iface {print $1; exit}')
    fi
    [ -n "$UUID" ] || return 1
    printf '%s\n' "$UUID"
}

dns_backend_detect() {
    local RESOLV IFACE
    RESOLV=$(dns_resolv_file)
    IFACE=$(dns_nm_default_iface)
    if command -v nmcli >/dev/null 2>&1 && svc_is_active NetworkManager \
        && [ -n "$IFACE" ] && dns_nm_connection_uuid "$IFACE" >/dev/null 2>&1; then
        echo NetworkManager
    elif command -v resolvectl >/dev/null 2>&1 \
        && { svc_is_active systemd-resolved \
            || { [ -L "$RESOLV" ] && readlink "$RESOLV" 2>/dev/null | grep -q 'systemd/resolve'; }; }; then
        echo systemd-resolved
    elif command -v resolvconf >/dev/null 2>&1; then
        echo resolvconf
    elif [ -L "$RESOLV" ]; then
        echo managed-symlink
    else
        echo static
    fi
}

dns_backend_label() {
    case "$1" in
        NetworkManager) echo 'NetworkManager（默认连接）' ;;
        systemd-resolved) echo systemd-resolved ;;
        resolvconf) echo resolvconf ;;
        managed-symlink) echo '未知托管后端（符号链接）' ;;
        *) echo '静态 /etc/resolv.conf' ;;
    esac
}

# 按后端读取实际生效的上游 DNS。函数体以文本形式提供，既在这里 eval 使用，
# 也原样嵌进回滚脚本：回滚后核对 DNS 是否真的恢复，用的必须是同一套读取逻辑。
# 参数：$1 后端，$2 NetworkManager 接口，$3 resolv.conf 路径。
dns_effective_servers_function() {
    cat <<'EOF'
quench_dns_effective() {
    case "$1" in
        NetworkManager)
            nmcli -g IP4.DNS,IP6.DNS device show "$2" 2>/dev/null | awk 'NF && !seen[$0]++'
            ;;
        systemd-resolved)
            resolvectl dns 2>/dev/null \
                | awk '{sub(/^.*: /, ""); for (i=1; i<=NF; i++) if ($i ~ /^[0-9A-Fa-f:.]+$/ && !seen[$i]++) print $i}'
            ;;
        *)
            awk '$1 == "nameserver" && NF >= 2 && !seen[$2]++ {print $2}' "$3" 2>/dev/null
            ;;
    esac
}
EOF
}

dns_effective_servers() {
    eval "$(dns_effective_servers_function)"
    quench_dns_effective "$1" "${2:-}" "$(dns_resolv_file)"
}

dns_show_current() {
    local BACKEND IFACE UUID SERVER COUNT=0
    BACKEND=$(dns_backend_detect)
    IFACE=$(dns_nm_default_iface)
    echo -e "  ${BOLD}DNS 后端：${NC}$(dns_backend_label "$BACKEND")"
    if [ "$BACKEND" = NetworkManager ]; then
        UUID=$(dns_nm_connection_uuid "$IFACE" 2>/dev/null || true)
        echo -e "  ${BOLD}默认连接：${NC}${IFACE:-未知}${UUID:+  ${DIM}$UUID${NC}}"
    elif [ -n "$IFACE" ]; then
        echo -e "  ${BOLD}默认网卡：${NC}$IFACE"
    fi
    echo -e "  ${BOLD}当前有效上游：${NC}"
    while IFS= read -r SERVER; do
        [ -n "$SERVER" ] || continue
        COUNT=$((COUNT + 1))
        if [[ "$SERVER" == *:* ]]; then
            echo -e "    ${YELLOW}$SERVER${NC}  ${DIM}(IPv6)${NC}"
        else
            echo -e "    ${CYAN}$SERVER${NC}  ${DIM}(IPv4)${NC}"
        fi
    done < <(dns_effective_servers "$BACKEND" "$IFACE")
    [ "$COUNT" -gt 0 ] || echo -e "    ${YELLOW}未能读取有效上游 DNS${NC}"
    [ "$BACKEND" != managed-symlink ] \
        || warn "无法识别 /etc/resolv.conf 的管理程序；为避免配置被覆盖，Quench 不会直接写入该链接"
}

# 只有同时具备全局地址和可用路由，才启用对应协议族的 DNS。
dns_detect_network() {
    local HAS_V4=false HAS_V6=false V6_DISABLED
    if ip -4 addr show scope global 2>/dev/null | grep -q 'inet ' \
        && ip -4 route get 1.1.1.1 >/dev/null 2>&1; then
        HAS_V4=true
    fi
    V6_DISABLED=$(sysctl -n net.ipv6.conf.all.disable_ipv6 2>/dev/null || echo 0)
    if [ "$V6_DISABLED" != 1 ] \
        && ip -6 addr show scope global 2>/dev/null | grep -q 'inet6 ' \
        && ip -6 route get 2606:4700:4700::1111 >/dev/null 2>&1; then
        HAS_V6=true
    fi
    echo "${HAS_V4}:${HAS_V6}"
}

dns_ipv4_valid() {
    local VALUE="$1" OCTET
    local -a OCTETS=()
    [[ "$VALUE" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
    IFS=. read -r -a OCTETS <<< "$VALUE"
    [ "${#OCTETS[@]}" -eq 4 ] || return 1
    for OCTET in "${OCTETS[@]}"; do
        [[ "$OCTET" =~ ^[0-9]+$ ]] && [ "$OCTET" -le 255 ] || return 1
    done
}

dns_ipv6_valid() {
    local VALUE="$1"
    [[ "$VALUE" == *:* ]] || return 1
    if command -v python3 >/dev/null 2>&1; then
        python3 -c 'import ipaddress,sys; ipaddress.IPv6Address(sys.argv[1])' "$VALUE" >/dev/null 2>&1
    else
        [[ "$VALUE" =~ ^[0-9A-Fa-f:]+$ ]] \
            && ip -6 route get "$VALUE" >/dev/null 2>&1
    fi
}

dns_list_validate() {
    local LIST="$1" FAMILY="$2" SERVER
    [ -n "$LIST" ] || return 0
    # shellcheck disable=SC2086 # DNS lists are intentionally space-delimited.
    for SERVER in $LIST; do
        case "$FAMILY" in
            4) dns_ipv4_valid "$SERVER" || return 1 ;;
            6) dns_ipv6_valid "$SERVER" || return 1 ;;
            *) return 1 ;;
        esac
    done
}

# 返回 0=直连查询成功，1=失败，2=系统缺少直连查询工具。
dns_probe_server() {
    local SERVER="$1"
    if command -v dig >/dev/null 2>&1; then
        dig @"$SERVER" example.com A +time=2 +tries=1 +short 2>/dev/null | grep -qE '^[0-9]+\.' \
            && dig @"$SERVER" example.com A +tcp +time=2 +tries=1 +short 2>/dev/null | grep -qE '^[0-9]+\.'
    elif command -v nslookup >/dev/null 2>&1; then
        if command -v timeout >/dev/null 2>&1; then
            timeout 5 nslookup example.com "$SERVER" >/dev/null 2>&1
        else
            nslookup example.com "$SERVER" >/dev/null 2>&1
        fi
    else
        return 2
    fi
}

dns_filter_reachable() {
    local LIST="$1" FAMILY="$2" SERVER RC
    DNS_FILTERED=""
    [ -n "$LIST" ] || return 0
    if ! command -v dig >/dev/null 2>&1 && ! command -v nslookup >/dev/null 2>&1; then
        warn "未安装 dig/nslookup，跳过逐台 DNS 直连预检"
        DNS_FILTERED="$LIST"
        return 0
    fi
    # shellcheck disable=SC2086 # DNS lists are intentionally space-delimited.
    for SERVER in $LIST; do
        RC=0
        dns_probe_server "$SERVER" || RC=$?
        if [ "$RC" -eq 0 ]; then
            DNS_FILTERED="${DNS_FILTERED:+$DNS_FILTERED }$SERVER"
            info "IPv${FAMILY} DNS 直连正常：$SERVER"
        else
            warn "IPv${FAMILY} DNS 无法完成直连查询，已从本次配置排除：$SERVER"
        fi
    done
}

dns_atomic_write() {
    local TARGET="$1" CONTENT="$2" DIR TMP
    DIR=$(dirname "$TARGET")
    mkdir -p "$DIR" || return 1
    TMP=$(mktemp "$DIR/.quench-dns.XXXXXX") || return 1
    printf '%s\n' "$CONTENT" > "$TMP" || { rm -f "$TMP"; return 1; }
    chmod 644 "$TMP" 2>/dev/null || true
    mv -f "$TMP" "$TARGET" || { rm -f "$TMP"; return 1; }
}

dns_apply_resolved() {
    local ALL_DNS="$1" DROPIN CONTENT
    DROPIN=$(dns_resolved_dropin)
    CONTENT="[Resolve]
DNS=$ALL_DNS
FallbackDNS=
Domains=~."
    dns_atomic_write "$DROPIN" "$CONTENT" || return 1
    svc_restart systemd-resolved || return 1
    resolvectl flush-caches >/dev/null 2>&1 || true
}

dns_apply_nm() {
    local V4_LIST="$1" V6_LIST="$2" IFACE UUID
    IFACE=$(dns_nm_default_iface)
    UUID=$(dns_nm_connection_uuid "$IFACE") || return 1
    if [ -n "$V4_LIST" ]; then
        nmcli connection modify "$UUID" ipv4.ignore-auto-dns yes ipv4.dns "$V4_LIST" \
            ipv4.dns-priority 10 +ipv4.dns-search '~.' >/dev/null 2>&1 || return 1
    else
        nmcli connection modify "$UUID" ipv4.ignore-auto-dns yes ipv4.dns '' ipv4.dns-priority 10 >/dev/null 2>&1 || return 1
        nmcli connection modify "$UUID" -ipv4.dns-search '~.' >/dev/null 2>&1 || true
    fi
    if [ -n "$V6_LIST" ]; then
        nmcli connection modify "$UUID" ipv6.ignore-auto-dns yes ipv6.dns "$V6_LIST" \
            ipv6.dns-priority 10 +ipv6.dns-search '~.' >/dev/null 2>&1 || return 1
    else
        nmcli connection modify "$UUID" ipv6.ignore-auto-dns yes ipv6.dns '' ipv6.dns-priority 10 >/dev/null 2>&1 || return 1
        nmcli connection modify "$UUID" -ipv6.dns-search '~.' >/dev/null 2>&1 || true
    fi
    nmcli device reapply "$IFACE" >/dev/null 2>&1 || return 1
}

dns_apply_resolvconf() {
    local ALL_DNS="$1" HEAD DIR TMP SERVER
    HEAD=$(dns_resolvconf_head)
    DIR=$(dirname "$HEAD")
    mkdir -p "$DIR" || return 1
    TMP=$(mktemp "$DIR/.quench-dns.XXXXXX") || return 1
    awk '$1 != "nameserver"' "$HEAD" 2>/dev/null > "$TMP" || true
    # shellcheck disable=SC2086 # DNS lists are intentionally space-delimited.
    for SERVER in $ALL_DNS; do printf 'nameserver %s\n' "$SERVER" >> "$TMP"; done
    chmod 644 "$TMP" 2>/dev/null || true
    mv -f "$TMP" "$HEAD" || { rm -f "$TMP"; return 1; }
    resolvconf -u >/dev/null 2>&1
}

dns_apply_static() {
    local ALL_DNS="$1" RESOLV DIR TMP SERVER IMMUTABLE=false
    RESOLV=$(dns_resolv_file)
    [ ! -L "$RESOLV" ] || return 1
    DIR=$(dirname "$RESOLV")
    mkdir -p "$DIR" || return 1
    if command -v lsattr >/dev/null 2>&1 \
        && lsattr -d "$RESOLV" 2>/dev/null | awk '{print $1}' | grep -q i; then
        IMMUTABLE=true
    fi
    [ "$IMMUTABLE" = false ] || chattr -i "$RESOLV" 2>/dev/null || return 1
    TMP=$(mktemp "$DIR/.quench-dns.XXXXXX") || return 1
    [ ! -e "$RESOLV" ] || cp -a "$RESOLV" "$TMP" 2>/dev/null || true
    awk '$1 != "nameserver"' "$RESOLV" 2>/dev/null > "$TMP" || true
    # shellcheck disable=SC2086 # DNS lists are intentionally space-delimited.
    for SERVER in $ALL_DNS; do printf 'nameserver %s\n' "$SERVER" >> "$TMP"; done
    chmod 644 "$TMP" 2>/dev/null || true
    if ! mv -f "$TMP" "$RESOLV"; then
        rm -f "$TMP"
        [ "$IMMUTABLE" = false ] || chattr +i "$RESOLV" 2>/dev/null || true
        return 1
    fi
    [ "$IMMUTABLE" = false ] || chattr +i "$RESOLV" 2>/dev/null || return 1
}

dns_flush_caches() {
    resolvectl flush-caches >/dev/null 2>&1 || true
    if command -v nscd >/dev/null 2>&1; then nscd -i hosts >/dev/null 2>&1 || true; fi
}

dns_system_resolves() {
    local DOMAIN
    for DOMAIN in github.com example.com; do
        if command -v getent >/dev/null 2>&1; then
            getent ahosts "$DOMAIN" >/dev/null 2>&1 || return 1
        elif command -v host >/dev/null 2>&1; then
            host "$DOMAIN" >/dev/null 2>&1 || return 1
        elif command -v nslookup >/dev/null 2>&1; then
            nslookup "$DOMAIN" >/dev/null 2>&1 || return 1
        else
            return 2
        fi
    done
}

dns_effective_matches() {
    local BACKEND="$1" IFACE="$2" EXPECTED="$3" EFFECTIVE SERVER
    EFFECTIVE=$(dns_effective_servers "$BACKEND" "$IFACE")
    # shellcheck disable=SC2086 # DNS lists are intentionally space-delimited.
    for SERVER in $EXPECTED; do
        printf '%s\n' "$EFFECTIVE" | grep -Fxq "$SERVER" && return 0
    done
    return 1
}

dns_fail_and_rollback() {
    local MESSAGE="$1" BACKEND="$2"
    error "$MESSAGE"
    audit_action "DNS 更新失败，后端 $BACKEND" FAILED
    if safety_rollback_now; then
        warn "已立即恢复本次 DNS 修改前的配置"
    fi
    return 1
}

dns_write() {
    local V4_LIST="$1" V6_LIST="$2" HAS_V6="$3"
    local BACKEND IFACE ALL_DNS CURRENT_DNS NET_INFO HAS_V4_ROUTE HAS_V6_ROUTE EFFECTIVE_PATHS=() RESOLVE_RC=0
    dns_list_validate "$V4_LIST" 4 || { error "IPv4 DNS 地址格式不正确"; return 1; }
    dns_list_validate "$V6_LIST" 6 || { error "IPv6 DNS 地址格式不正确"; return 1; }
    NET_INFO=$(dns_detect_network)
    HAS_V4_ROUTE=${NET_INFO%%:*}
    HAS_V6_ROUTE=${NET_INFO##*:}
    if [ "$HAS_V4_ROUTE" != true ] && [ -n "$V4_LIST" ]; then
        warn "当前没有可用 IPv4 路由，本次不写入 IPv4 DNS"
        V4_LIST=""
    fi
    if { [ "$HAS_V6" != true ] || [ "$HAS_V6_ROUTE" != true ]; } && [ -n "$V6_LIST" ]; then
        warn "当前没有可用 IPv6 路由，本次不写入 IPv6 DNS"
        V6_LIST=""
    fi

    dns_filter_reachable "$V4_LIST" 4
    V4_LIST="$DNS_FILTERED"
    dns_filter_reachable "$V6_LIST" 6
    V6_LIST="$DNS_FILTERED"
    ALL_DNS="$V4_LIST${V4_LIST:+${V6_LIST:+ }}$V6_LIST"
    [ -n "$ALL_DNS" ] || { error "候选 DNS 均无法直连，未修改系统配置"; return 1; }

    BACKEND=$(dns_backend_detect)
    IFACE=$(dns_nm_default_iface)
    [ "$BACKEND" != managed-symlink ] || {
        error "无法识别 /etc/resolv.conf 的托管后端，拒绝直接覆盖符号链接"
        return 1
    }
    CURRENT_DNS=$(dns_effective_servers "$BACKEND" "$IFACE" | awk '{printf "%s%s", sep, $0; sep=" "}')
    confirm_change_preview "DNS 管理" \
        "后端：$(dns_backend_label "$BACKEND")" \
        "作用范围：${IFACE:-全局}" \
        "当前上游：${CURRENT_DNS:-未读取到}" \
        "目标上游：$ALL_DNS" || { warn "已取消"; return 0; }

    case "$BACKEND" in
        systemd-resolved) EFFECTIVE_PATHS+=("$(dns_resolved_dropin)") ;;
        resolvconf) EFFECTIVE_PATHS+=("$(dns_resolvconf_head)") ;;
        static) EFFECTIVE_PATHS+=("$(dns_resolv_file)") ;;
    esac
    safety_arm dns "${EFFECTIVE_PATHS[@]}" || return 1

    case "$BACKEND" in
        systemd-resolved) dns_apply_resolved "$ALL_DNS" \
            || { dns_fail_and_rollback "systemd-resolved 配置应用失败" "$BACKEND"; return 1; } ;;
        NetworkManager) dns_apply_nm "$V4_LIST" "$V6_LIST" \
            || { dns_fail_and_rollback "NetworkManager 默认连接的 DNS 应用失败" "$BACKEND"; return 1; } ;;
        resolvconf) dns_apply_resolvconf "$ALL_DNS" \
            || { dns_fail_and_rollback "resolvconf 配置应用失败" "$BACKEND"; return 1; } ;;
        static) dns_apply_static "$ALL_DNS" \
            || { dns_fail_and_rollback "静态 resolv.conf 写入失败" "$BACKEND"; return 1; } ;;
        *) dns_fail_and_rollback "不支持的 DNS 后端：$BACKEND" "$BACKEND"; return 1 ;;
    esac

    dns_flush_caches
    dns_effective_matches "$BACKEND" "$IFACE" "$ALL_DNS" \
        || { dns_fail_and_rollback "后端未报告本次设置的 DNS，上游可能没有真正生效" "$BACKEND"; return 1; }
    dns_system_resolves || RESOLVE_RC=$?
    if [ "$RESOLVE_RC" -eq 1 ]; then
        dns_fail_and_rollback "系统域名解析测试失败" "$BACKEND"
        return 1
    elif [ "$RESOLVE_RC" -eq 2 ]; then
        warn "系统缺少 getent/host/nslookup，仅完成了后端生效检查"
    fi

    info "DNS 已通过 $BACKEND 持久化，且有效上游检查通过 ✓"
    audit_action "更新 DNS，后端 ${BACKEND}，上游 $ALL_DNS" SUCCESS
    echo ""
    dns_show_current
    safety_confirm
}

dns_custom_prompt() {
    local HAS_V6="$1" V4_LIST V6_LIST=""
    echo -e "  ${DIM}多个地址用空格或英文逗号分隔；可以只填一个协议族。${NC}"
    read -rp "  IPv4 DNS（可留空）: " V4_LIST
    V4_LIST=$(printf '%s' "$V4_LIST" | tr ',' ' ' | awk '{$1=$1; print}')
    if [ "$HAS_V6" = true ]; then
        read -rp "  IPv6 DNS（可留空）: " V6_LIST
        V6_LIST=$(printf '%s' "$V6_LIST" | tr ',' ' ' | awk '{$1=$1; print}')
    fi
    [ -n "$V4_LIST$V6_LIST" ] || { warn "没有输入 DNS 地址"; return 1; }
    dns_write "$V4_LIST" "$V6_LIST" "$HAS_V6"
}

dns_menu() {
    while true; do
        print_header "DNS 管理与诊断"
        dns_show_current
        echo ""

        local NET_INFO HAS_V4 HAS_V6 V4_LABEL V6_LABEL CH
        NET_INFO=$(dns_detect_network)
        HAS_V4=${NET_INFO%%:*}
        HAS_V6=${NET_INFO##*:}
        [ "$HAS_V4" = true ] && V4_LABEL="${GREEN}IPv4 路由可用${NC}" || V4_LABEL="${YELLOW}IPv4 不可用${NC}"
        [ "$HAS_V6" = true ] && V6_LABEL="${GREEN}IPv6 路由可用${NC}" || V6_LABEL="${DIM}IPv6 不可用${NC}"
        echo -e "  网络：$V4_LABEL  $V6_LABEL"
        echo -e "  ${DIM}应用前会逐台直连测试；失败的候选不会写入配置。${NC}"
        echo ""

        menu_div
        echo -e "  ${BOLD}国际公共 DNS：${NC}"
        menu_item "1" "Cloudflare  ${DIM}1.1.1.1 / 1.0.0.1${NC}"
        menu_item "2" "Google  ${DIM}8.8.8.8 / 8.8.4.4${NC}"
        menu_item "3" "跨运营商冗余  ${DIM}Cloudflare + Google${NC}"
        menu_div
        echo -e "  ${BOLD}中国大陆公共 DNS：${NC}"
        menu_item "4" "阿里云  ${DIM}223.5.5.5 / 223.6.6.6${NC}"
        menu_item "5" "腾讯 DNSPod  ${DIM}119.29.29.29${NC}"
        menu_item "6" "114 DNS  ${DIM}114.114.114.114 / 114.114.115.115${NC}"
        menu_div
        menu_item "7" "自定义 DNS 地址"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div
        echo ""
        read -rp "$(ui_prompt '选择 DNS [0-7]: ')" CH

        case "$CH" in
            1) dns_write "1.1.1.1 1.0.0.1" "2606:4700:4700::1111 2606:4700:4700::1001" "$HAS_V6" ;;
            2) dns_write "8.8.8.8 8.8.4.4" "2001:4860:4860::8888 2001:4860:4860::8844" "$HAS_V6" ;;
            3) dns_write "1.1.1.1 8.8.8.8" "2606:4700:4700::1111 2001:4860:4860::8888" "$HAS_V6" ;;
            4) dns_write "223.5.5.5 223.6.6.6" "2400:3200::1 2400:3200:baba::1" "$HAS_V6" ;;
            5) dns_write "119.29.29.29" "" "$HAS_V6" ;;
            6) dns_write "114.114.114.114 114.114.115.115" "" "$HAS_V6" ;;
            7) dns_custom_prompt "$HAS_V6" ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac

        [ "$CH" != 0 ] && ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  软件源管理（APT / DNF）
# ══════════════════════════════════════════════════════════

MIRROR_STATE_DIR="${QUENCH_MIRROR_STATE_DIR:-$QUENCH_DATA_DIR/mirrors}"
MIRROR_APT_DIR="${QUENCH_MIRROR_APT_DIR:-/etc/apt}"
MIRROR_RPM_REPO_DIR="${QUENCH_MIRROR_RPM_REPO_DIR:-/etc/yum.repos.d}"
MIRROR_RPM_GPG_DIR="${QUENCH_MIRROR_RPM_GPG_DIR:-/etc/pki/rpm-gpg}"
MIRROR_OS_RELEASE_FILE="${QUENCH_MIRROR_OS_RELEASE_FILE:-/etc/os-release}"
MIRROR_SECURITY_POLICY="${QUENCH_MIRROR_SECURITY_POLICY:-official}"

mirror_os_release_value() {
    local KEY="$1" VALUE
    [ -f "$MIRROR_OS_RELEASE_FILE" ] || return 1
    VALUE=$(sed -n "s/^${KEY}=//p" "$MIRROR_OS_RELEASE_FILE" 2>/dev/null | head -1)
    VALUE=${VALUE#\"}; VALUE=${VALUE%\"}
    VALUE=${VALUE#\'}; VALUE=${VALUE%\'}
    [ -n "$VALUE" ] || return 1
    printf '%s\n' "$VALUE"
}

detect_os() {
    local ID_VALUE VERSION_VALUE
    ID_VALUE=$(mirror_os_release_value ID 2>/dev/null || echo unknown)
    VERSION_VALUE=$(mirror_os_release_value VERSION_ID 2>/dev/null || true)
    printf '%s:%s\n' "$ID_VALUE" "$VERSION_VALUE"
}

mirror_codename() {
    local VALUE
    VALUE=$(mirror_os_release_value VERSION_CODENAME 2>/dev/null || true)
    [ -n "$VALUE" ] || VALUE=$(mirror_os_release_value UBUNTU_CODENAME 2>/dev/null || true)
    if [ -z "$VALUE" ] && command -v lsb_release >/dev/null 2>&1; then
        VALUE=$(lsb_release -cs 2>/dev/null || true)
    fi
    [[ "$VALUE" =~ ^[a-z][a-z0-9]*$ ]] || return 1
    printf '%s\n' "$VALUE"
}

mirror_arch() {
    local ARCH_VALUE="${QUENCH_MIRROR_ARCH:-}"
    if [ -z "$ARCH_VALUE" ] && command -v dpkg >/dev/null 2>&1; then
        ARCH_VALUE=$(dpkg --print-architecture 2>/dev/null || true)
    fi
    if [ -z "$ARCH_VALUE" ] && command -v rpm >/dev/null 2>&1; then
        ARCH_VALUE=$(rpm --eval '%{_arch}' 2>/dev/null || true)
    fi
    [ -n "$ARCH_VALUE" ] || ARCH_VALUE=$(uname -m 2>/dev/null || echo unknown)
    case "$ARCH_VALUE" in
        x86_64) ARCH_VALUE=amd64 ;;
        aarch64) ARCH_VALUE=arm64 ;;
        armv7l|armv7) ARCH_VALUE=armhf ;;
        ppc64le) ARCH_VALUE=ppc64el ;;
    esac
    printf '%s\n' "$ARCH_VALUE"
}

mirror_rpm_basearch() {
    local ARCH_VALUE="${QUENCH_MIRROR_RPM_ARCH:-}"
    if [ -z "$ARCH_VALUE" ] && command -v rpm >/dev/null 2>&1; then
        ARCH_VALUE=$(rpm --eval '%{_arch}' 2>/dev/null || true)
    fi
    [ -n "$ARCH_VALUE" ] || ARCH_VALUE=$(uname -m 2>/dev/null || echo unknown)
    case "$ARCH_VALUE" in
        amd64) ARCH_VALUE=x86_64 ;;
        arm64) ARCH_VALUE=aarch64 ;;
        armhf) ARCH_VALUE=armv7hl ;;
        ppc64el) ARCH_VALUE=ppc64le ;;
    esac
    printf '%s\n' "$ARCH_VALUE"
}

mirror_ubuntu_archive_kind() {
    case "$1" in
        amd64|i386) echo ubuntu ;;
        arm64|armhf|ppc64el|s390x|riscv64) echo ubuntu-ports ;;
        *) return 1 ;;
    esac
}

mirror_apt_official_main() {
    local OS_ID="$1" ARCH_VALUE="$2" KIND
    case "$OS_ID" in
        ubuntu)
            KIND=$(mirror_ubuntu_archive_kind "$ARCH_VALUE") || return 1
            if [ "$KIND" = ubuntu ]; then
                echo "https://archive.ubuntu.com/ubuntu"
            else
                echo "https://ports.ubuntu.com/ubuntu-ports"
            fi
            ;;
        debian) echo "https://deb.debian.org/debian" ;;
        *) return 1 ;;
    esac
}

mirror_apt_official_security() {
    local OS_ID="$1" ARCH_VALUE="$2" KIND
    case "$OS_ID" in
        ubuntu)
            KIND=$(mirror_ubuntu_archive_kind "$ARCH_VALUE") || return 1
            if [ "$KIND" = ubuntu ]; then
                echo "https://security.ubuntu.com/ubuntu"
            else
                echo "https://ports.ubuntu.com/ubuntu-ports"
            fi
            ;;
        debian) echo "https://security.debian.org/debian-security" ;;
        *) return 1 ;;
    esac
}

# 输出：主仓库|镜像安全仓库|显示名
mirror_apt_candidate() {
    local OS_ID="$1" KEY="$2" ARCH_VALUE="${3:-$(mirror_arch)}" KIND SUFFIX
    if [ "$OS_ID" = ubuntu ]; then
        KIND=$(mirror_ubuntu_archive_kind "$ARCH_VALUE") || return 1
        [ "$KIND" = ubuntu ] && SUFFIX=ubuntu || SUFFIX=ubuntu-ports
        case "$KEY" in
            aliyun) echo "https://mirrors.aliyun.com/${SUFFIX}|https://mirrors.aliyun.com/${SUFFIX}|阿里云" ;;
            tencent) echo "https://mirrors.tencent.com/${SUFFIX}|https://mirrors.tencent.com/${SUFFIX}|腾讯云" ;;
            tuna) echo "https://mirrors.tuna.tsinghua.edu.cn/${SUFFIX}|https://mirrors.tuna.tsinghua.edu.cn/${SUFFIX}|清华 TUNA" ;;
            ustc) echo "https://mirrors.ustc.edu.cn/${SUFFIX}|https://mirrors.ustc.edu.cn/${SUFFIX}|中科大 USTC" ;;
            official) echo "$(mirror_apt_official_main ubuntu "$ARCH_VALUE")|$(mirror_apt_official_security ubuntu "$ARCH_VALUE")|Ubuntu 官方" ;;
            *) return 1 ;;
        esac
    elif [ "$OS_ID" = debian ]; then
        case "$KEY" in
            aliyun) echo "https://mirrors.aliyun.com/debian|https://mirrors.aliyun.com/debian-security|阿里云" ;;
            tencent) echo "https://mirrors.tencent.com/debian|https://mirrors.tencent.com/debian-security|腾讯云" ;;
            tuna) echo "https://mirrors.tuna.tsinghua.edu.cn/debian|https://mirrors.tuna.tsinghua.edu.cn/debian-security|清华 TUNA" ;;
            ustc) echo "https://mirrors.ustc.edu.cn/debian|https://mirrors.ustc.edu.cn/debian-security|中科大 USTC" ;;
            official) echo "$(mirror_apt_official_main debian "$ARCH_VALUE")|$(mirror_apt_official_security debian "$ARCH_VALUE")|Debian 官方" ;;
            *) return 1 ;;
        esac
    else
        return 1
    fi
}

mirror_url_probe() {
    local URL="$1"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --connect-timeout 4 --max-time 12 --range 0-2047 -o /dev/null "$URL"
    elif command -v wget >/dev/null 2>&1; then
        wget -q --timeout=12 -O /dev/null "$URL"
    else
        return 2
    fi
}

mirror_apt_probe_candidate() {
    local MAIN_URI="$1" SECURITY_URI="$2" CODENAME="$3" MAIN_URL SECURITY_URL RC
    MAIN_URL="${MAIN_URI%/}/dists/${CODENAME}/InRelease"
    SECURITY_URL="${SECURITY_URI%/}/dists/${CODENAME}-security/InRelease"
    mirror_url_probe "$MAIN_URL" || { RC=$?; [ "$RC" -eq 2 ] && return 2; return 1; }
    mirror_url_probe "$SECURITY_URL" || { RC=$?; [ "$RC" -eq 2 ] && return 2; return 1; }
    return 0
}

mirror_apt_format() {
    local HAS_LIST=no HAS_DEB822=no FILE
    [ -s "$MIRROR_APT_DIR/sources.list" ] && HAS_LIST=yes
    for FILE in "$MIRROR_APT_DIR/sources.list.d/"*.list; do [ -s "$FILE" ] && HAS_LIST=yes; done
    for FILE in "$MIRROR_APT_DIR/sources.list.d/"*.sources; do [ -s "$FILE" ] && HAS_DEB822=yes; done
    case "$HAS_LIST:$HAS_DEB822" in
        yes:yes) echo mixed ;;
        yes:no) echo list ;;
        no:yes) echo deb822 ;;
        *) echo none ;;
    esac
}

mirror_apt_current_uris() {
    local FILE
    {
        for FILE in "$MIRROR_APT_DIR/sources.list" "$MIRROR_APT_DIR/sources.list.d/"*.list; do
            [ -f "$FILE" ] || continue
            awk '
                /^[[:space:]]*deb(-src)?[[:space:]]/ {
                    for (i=2; i<=NF; i++) {
                        if ($i ~ /^https?:\/\//) { print $i; break }
                    }
                }
            ' "$FILE"
        done
        for FILE in "$MIRROR_APT_DIR/sources.list.d/"*.sources; do
            [ -f "$FILE" ] || continue
            awk '/^[[:space:]]*URIs:[[:space:]]*/ {sub(/^[[:space:]]*URIs:[[:space:]]*/, ""); print}' "$FILE"
        done
    } | awk 'NF && !seen[$0]++' | head -8
}

mirror_safe_remove_dir() {
    local TARGET="$1"
    case "$TARGET" in
        "$MIRROR_STATE_DIR"/*|"$MIRROR_APT_DIR"/.quench-*|"$(dirname "$MIRROR_RPM_REPO_DIR")"/.quench-rpm-*)
            rm -rf -- "$TARGET"
            ;;
        *)
            error "拒绝清理非 Quench 临时目录：$TARGET"
            return 1
            ;;
    esac
}

mirror_state_prepare() {
    mkdir -p "$MIRROR_STATE_DIR" || return 1
    chmod 700 "$MIRROR_STATE_DIR" 2>/dev/null || true
}

mirror_apt_tree_capture() {
    local DEST="$1" HAD_LIST=no HAD_PARTS=no
    mkdir -p "$DEST" || return 1
    if [ -f "$MIRROR_APT_DIR/sources.list" ]; then
        cp -a "$MIRROR_APT_DIR/sources.list" "$DEST/sources.list" || return 1
        HAD_LIST=yes
    fi
    if [ -d "$MIRROR_APT_DIR/sources.list.d" ]; then
        cp -a "$MIRROR_APT_DIR/sources.list.d" "$DEST/sources.list.d" || return 1
        HAD_PARTS=yes
    fi
    printf 'HAD_SOURCES_LIST=%s\nHAD_SOURCES_PARTS=%s\n' "$HAD_LIST" "$HAD_PARTS" > "$DEST/tree.meta" || return 1
}

mirror_apt_snapshot_create() {
    local DEST
    mirror_state_prepare || return 1
    DEST=$(mktemp -d "$MIRROR_STATE_DIR/apt-backup.$(date +%Y%m%d_%H%M%S).XXXXXX") || return 1
    if ! mirror_apt_tree_capture "$DEST"; then
        mirror_safe_remove_dir "$DEST" >/dev/null 2>&1 || true
        return 1
    fi
    chmod -R go-rwx "$DEST" 2>/dev/null || true
    MIRROR_APT_BACKUP="$DEST"
}

mirror_tree_flag() {
    local TREE="$1" KEY="$2"
    sed -n "s/^${KEY}=//p" "$TREE/tree.meta" 2>/dev/null | head -1
}

# 仅改写当前发行版的系统仓库行；Docker/Caddy 等非 main 组件保持不变。
mirror_apt_rewrite_list_file() {
    local SOURCE="$1" DEST="$2" OS_ID="$3" CODENAME="$4" MAIN_URI="$5" SECURITY_URI="$6"
    awk -v os_id="$OS_ID" -v code="$CODENAME" -v main_uri="$MAIN_URI" -v security_uri="$SECURITY_URI" '
        function suite_ok(s) {
            return s == code || s == code "-updates" || s == code "-backports" || s == code "-security" || s == code "-proposed"
        }
        function has_main(start,    i) {
            for (i=start; i<=NF; i++) if ($i == "main") return 1
            return 0
        }
        function is_system_uri(uri, raw,    host) {
            if (os_id == "ubuntu" && raw ~ /signed-by=[^[:space:]]*ubuntu-archive-keyring\.gpg/) return 1
            if (os_id == "debian" && raw ~ /signed-by=[^[:space:]]*debian-archive-keyring\.gpg/) return 1
            host=uri
            sub(/^https?:\/\//, "", host); sub(/\/.*/, "", host); sub(/:.*/, "", host)
            if (os_id == "ubuntu") {
                if (host == "archive.ubuntu.com" || host == "security.ubuntu.com" || host == "ports.ubuntu.com" || host == "old-releases.ubuntu.com" || host ~ /\.archive\.ubuntu\.com$/) return 1
                if (host == "mirrors.aliyun.com" || host == "mirrors.tencent.com" || host == "mirrors.cloud.tencent.com" || host == "mirrors.tuna.tsinghua.edu.cn" || host == "mirrors.ustc.edu.cn") return uri ~ /\/ubuntu(-ports)?\/?$/
            }
            if (os_id == "debian") {
                if (host == "deb.debian.org" || host == "security.debian.org" || host == "ftp.debian.org" || host ~ /\.debian\.org$/) return 1
                if (host == "mirrors.aliyun.com" || host == "mirrors.tencent.com" || host == "mirrors.cloud.tencent.com" || host == "mirrors.tuna.tsinghua.edu.cn" || host == "mirrors.ustc.edu.cn") return uri ~ /\/debian(-security)?\/?$/
            }
            return 0
        }
        {
            if ($0 !~ /^[[:space:]]*deb(-src)?[[:space:]]/) { print; next }
            uri_i=2
            if ($uri_i ~ /^\[/) {
                while (uri_i <= NF && $uri_i !~ /\]$/) uri_i++
                uri_i++
            }
            suite_i=uri_i+1
            if (uri_i > NF || suite_i > NF || !suite_ok($suite_i) || !has_main(suite_i+1) || !is_system_uri($uri_i, $0)) { print; next }
            $uri_i=($suite_i == code "-security" ? security_uri : main_uri)
            print
        }
    ' "$SOURCE" > "$DEST"
}

# Deb822 一个 stanza 可能同时列出多个 suites；安全套件会被拆到官方安全源。
mirror_apt_rewrite_deb822_file() {
    local SOURCE="$1" DEST="$2" OS_ID="$3" CODENAME="$4" MAIN_URI="$5" SECURITY_URI="$6"
    awk -v os_id="$OS_ID" -v code="$CODENAME" -v main_uri="$MAIN_URI" -v security_uri="$SECURITY_URI" '
        BEGIN { RS=""; FS="\n" }
        function is_system_uri(uri, signed_by,    host) {
            if (os_id == "ubuntu" && signed_by ~ /(^|[[:space:]])\/usr\/share\/keyrings\/ubuntu-archive-keyring\.gpg([[:space:]]|$)/) return 1
            if (os_id == "debian" && signed_by ~ /(^|[[:space:]])\/usr\/share\/keyrings\/debian-archive-keyring\.gpg([[:space:]]|$)/) return 1
            host=uri
            sub(/[[:space:]].*/, "", host); sub(/^https?:\/\//, "", host); sub(/\/.*/, "", host); sub(/:.*/, "", host)
            if (os_id == "ubuntu") {
                if (host == "archive.ubuntu.com" || host == "security.ubuntu.com" || host == "ports.ubuntu.com" || host == "old-releases.ubuntu.com" || host ~ /\.archive\.ubuntu\.com$/) return 1
                if (host == "mirrors.aliyun.com" || host == "mirrors.tencent.com" || host == "mirrors.cloud.tencent.com" || host == "mirrors.tuna.tsinghua.edu.cn" || host == "mirrors.ustc.edu.cn") return uri ~ /\/ubuntu(-ports)?\/?([[:space:]]|$)/
            }
            if (os_id == "debian") {
                if (host == "deb.debian.org" || host == "security.debian.org" || host == "ftp.debian.org" || host ~ /\.debian\.org$/) return 1
                if (host == "mirrors.aliyun.com" || host == "mirrors.tencent.com" || host == "mirrors.cloud.tencent.com" || host == "mirrors.tuna.tsinghua.edu.cn" || host == "mirrors.ustc.edu.cn") return uri ~ /\/debian(-security)?\/?([[:space:]]|$)/
            }
            return 0
        }
        function emit(uri, suites,    i, line) {
            for (i=1; i<=NF; i++) {
                line=$i
                if (line ~ /^[[:space:]]*URIs:[[:space:]]*/) line="URIs: " uri
                else if (line ~ /^[[:space:]]*Suites:[[:space:]]*/) line="Suites: " suites
                print line
            }
            print ""
        }
        {
            suites=""; components=""; uri=""; signed_by=""
            for (i=1; i<=NF; i++) {
                line=$i
                if (line ~ /^[[:space:]]*Suites:[[:space:]]*/) { sub(/^[[:space:]]*Suites:[[:space:]]*/, "", line); suites=line }
                else if (line ~ /^[[:space:]]*Components:[[:space:]]*/) { sub(/^[[:space:]]*Components:[[:space:]]*/, "", line); components=line }
                else if (line ~ /^[[:space:]]*URIs:[[:space:]]*/) { sub(/^[[:space:]]*URIs:[[:space:]]*/, "", line); uri=line }
                else if (line ~ /^[[:space:]]*Signed-By:[[:space:]]*/) { sub(/^[[:space:]]*Signed-By:[[:space:]]*/, "", line); signed_by=line }
            }
            if (components !~ /(^|[[:space:]])main([[:space:]]|$)/ || suites == "" || uri == "" || !is_system_uri(uri, signed_by)) { print $0 "\n"; next }
            n=split(suites, suite_values, /[[:space:]]+/)
            main_suites=""; security_suites=""; other_suites=""
            for (i=1; i<=n; i++) {
                s=suite_values[i]
                if (s == code "-security") security_suites=security_suites (security_suites?" ":"") s
                else if (s == code || s == code "-updates" || s == code "-backports" || s == code "-proposed") main_suites=main_suites (main_suites?" ":"") s
                else other_suites=other_suites (other_suites?" ":"") s
            }
            if (other_suites != "" || (main_suites == "" && security_suites == "")) { print $0 "\n"; next }
            if (main_suites != "") emit(main_uri, main_suites)
            if (security_suites != "") emit(security_uri, security_suites)
        }
    ' "$SOURCE" > "$DEST"
}

mirror_apt_tree_has_entries() {
    local TREE="$1" FILE
    for FILE in "$TREE/sources.list" "$TREE/sources.list.d/"*.list; do
        [ -f "$FILE" ] || continue
        grep -Eq '^[[:space:]]*deb(-src)?[[:space:]]' "$FILE" && return 0
    done
    for FILE in "$TREE/sources.list.d/"*.sources; do
        [ -f "$FILE" ] || continue
        grep -Eiq '^[[:space:]]*Types:[[:space:]]*deb([[:space:]]|$)' "$FILE" && return 0
    done
    return 1
}

mirror_files_equal() {
    local LEFT="$1" RIGHT="$2" LEFT_SUM RIGHT_SUM
    if command -v cmp >/dev/null 2>&1; then
        cmp -s "$LEFT" "$RIGHT"
        return
    fi
    command -v cksum >/dev/null 2>&1 || return 1
    LEFT_SUM=$(cksum < "$LEFT") || return 1
    RIGHT_SUM=$(cksum < "$RIGHT") || return 1
    [ "$LEFT_SUM" = "$RIGHT_SUM" ]
}

mirror_apt_canonical_sources() {
    local DEST="$1" OS_ID="$2" CODENAME="$3" VERSION_VALUE="$4" MAIN_URI="$5" SECURITY_URI="$6" COMPONENTS KEYRING MAJOR
    case "$OS_ID" in
        ubuntu)
            COMPONENTS="main restricted universe multiverse"
            KEYRING="/usr/share/keyrings/ubuntu-archive-keyring.gpg"
            ;;
        debian)
            MAJOR=${VERSION_VALUE%%.*}
            if [[ "$MAJOR" =~ ^[0-9]+$ ]] && [ "$MAJOR" -ge 12 ]; then
                COMPONENTS="main contrib non-free non-free-firmware"
            else
                COMPONENTS="main contrib non-free"
            fi
            KEYRING="/usr/share/keyrings/debian-archive-keyring.gpg"
            ;;
        *) return 1 ;;
    esac
    cat > "$DEST" <<EOF
Types: deb
URIs: ${MAIN_URI}
Suites: ${CODENAME} ${CODENAME}-updates ${CODENAME}-backports
Components: ${COMPONENTS}
Signed-By: ${KEYRING}

Types: deb
URIs: ${SECURITY_URI}
Suites: ${CODENAME}-security
Components: ${COMPONENTS}
Signed-By: ${KEYRING}
EOF
}

mirror_apt_stage_create() {
    local MAIN_URI="$1" SECURITY_URI="$2" OS_ID="$3" CODENAME="$4" VERSION_VALUE="$5"
    local STAGE FILE TEMP CHANGED=0
    mirror_state_prepare || return 1
    STAGE=$(mktemp -d "$MIRROR_STATE_DIR/apt-stage.XXXXXX") || return 1
    if ! mirror_apt_tree_capture "$STAGE"; then
        mirror_safe_remove_dir "$STAGE" >/dev/null 2>&1 || true
        return 1
    fi
    for FILE in "$STAGE/sources.list" "$STAGE/sources.list.d/"*.list; do
        [ -f "$FILE" ] || continue
        TEMP="${FILE}.quench-tmp"
        mirror_apt_rewrite_list_file "$FILE" "$TEMP" "$OS_ID" "$CODENAME" "$MAIN_URI" "$SECURITY_URI" || {
            mirror_safe_remove_dir "$STAGE" >/dev/null 2>&1 || true; return 1;
        }
        if mirror_files_equal "$FILE" "$TEMP"; then rm -f "$TEMP"; else mv "$TEMP" "$FILE" && CHANGED=$((CHANGED+1)); fi
    done
    for FILE in "$STAGE/sources.list.d/"*.sources; do
        [ -f "$FILE" ] || continue
        TEMP="${FILE}.quench-tmp"
        mirror_apt_rewrite_deb822_file "$FILE" "$TEMP" "$OS_ID" "$CODENAME" "$MAIN_URI" "$SECURITY_URI" || {
            mirror_safe_remove_dir "$STAGE" >/dev/null 2>&1 || true; return 1;
        }
        if mirror_files_equal "$FILE" "$TEMP"; then rm -f "$TEMP"; else mv "$TEMP" "$FILE" && CHANGED=$((CHANGED+1)); fi
    done
    if [ "$CHANGED" -eq 0 ]; then
        if mirror_apt_tree_has_entries "$STAGE"; then
            mirror_safe_remove_dir "$STAGE" >/dev/null 2>&1 || true
            return 3
        fi
        mkdir -p "$STAGE/sources.list.d" || { mirror_safe_remove_dir "$STAGE" >/dev/null 2>&1 || true; return 1; }
        mirror_apt_canonical_sources "$STAGE/sources.list.d/quench-system.sources" "$OS_ID" "$CODENAME" "$VERSION_VALUE" "$MAIN_URI" "$SECURITY_URI" || {
            mirror_safe_remove_dir "$STAGE" >/dev/null 2>&1 || true; return 1;
        }
        if ! sed -i.bak 's/^HAD_SOURCES_PARTS=.*/HAD_SOURCES_PARTS=yes/' "$STAGE/tree.meta"; then
            mirror_safe_remove_dir "$STAGE" >/dev/null 2>&1 || true
            return 1
        fi
        rm -f "$STAGE/tree.meta.bak"
        CHANGED=1
    fi
    MIRROR_APT_STAGE="$STAGE"
    MIRROR_APT_REWRITE_COUNT="$CHANGED"
}

# 用同一文件系统内的目录移动替换配置；任一步失败都会恢复现场。
mirror_apt_install_tree() {
    local TREE="$1" HAD_LIST HAD_PARTS WORK LIVE MOVED_LIST=no MOVED_PARTS=no
    HAD_LIST=$(mirror_tree_flag "$TREE" HAD_SOURCES_LIST)
    HAD_PARTS=$(mirror_tree_flag "$TREE" HAD_SOURCES_PARTS)
    [ "$HAD_LIST" = yes ] || [ "$HAD_LIST" = no ] || return 1
    [ "$HAD_PARTS" = yes ] || [ "$HAD_PARTS" = no ] || return 1
    mkdir -p "$MIRROR_APT_DIR" || return 1
    WORK=$(mktemp -d "$MIRROR_APT_DIR/.quench-install.XXXXXX") || return 1
    LIVE=$(mktemp -d "$MIRROR_APT_DIR/.quench-live.XXXXXX") || { mirror_safe_remove_dir "$WORK"; return 1; }
    if [ "$HAD_LIST" = yes ]; then cp -a "$TREE/sources.list" "$WORK/sources.list" || { mirror_safe_remove_dir "$WORK"; mirror_safe_remove_dir "$LIVE"; return 1; }; fi
    if [ "$HAD_PARTS" = yes ]; then cp -a "$TREE/sources.list.d" "$WORK/sources.list.d" || { mirror_safe_remove_dir "$WORK"; mirror_safe_remove_dir "$LIVE"; return 1; }; fi

    if [ -e "$MIRROR_APT_DIR/sources.list" ] || [ -L "$MIRROR_APT_DIR/sources.list" ]; then
        mv "$MIRROR_APT_DIR/sources.list" "$LIVE/sources.list" || { mirror_safe_remove_dir "$WORK"; mirror_safe_remove_dir "$LIVE"; return 1; }
        MOVED_LIST=yes
    fi
    if [ -e "$MIRROR_APT_DIR/sources.list.d" ] || [ -L "$MIRROR_APT_DIR/sources.list.d" ]; then
        mv "$MIRROR_APT_DIR/sources.list.d" "$LIVE/sources.list.d" || {
            [ "$MOVED_LIST" = yes ] && mv "$LIVE/sources.list" "$MIRROR_APT_DIR/sources.list" 2>/dev/null || true
            mirror_safe_remove_dir "$WORK"; mirror_safe_remove_dir "$LIVE"; return 1;
        }
        MOVED_PARTS=yes
    fi

    if { [ "$HAD_LIST" = no ] || mv "$WORK/sources.list" "$MIRROR_APT_DIR/sources.list"; } \
        && { [ "$HAD_PARTS" = no ] || mv "$WORK/sources.list.d" "$MIRROR_APT_DIR/sources.list.d"; }; then
        mirror_safe_remove_dir "$WORK" >/dev/null 2>&1 || true
        mirror_safe_remove_dir "$LIVE" >/dev/null 2>&1 || true
        return 0
    fi

    rm -f "$MIRROR_APT_DIR/sources.list"
    [ -e "$MIRROR_APT_DIR/sources.list.d" ] && mv "$MIRROR_APT_DIR/sources.list.d" "$WORK/failed-sources.list.d" 2>/dev/null || true
    [ "$MOVED_LIST" = yes ] && mv "$LIVE/sources.list" "$MIRROR_APT_DIR/sources.list" 2>/dev/null || true
    [ "$MOVED_PARTS" = yes ] && mv "$LIVE/sources.list.d" "$MIRROR_APT_DIR/sources.list.d" 2>/dev/null || true
    mirror_safe_remove_dir "$WORK" >/dev/null 2>&1 || true
    mirror_safe_remove_dir "$LIVE" >/dev/null 2>&1 || true
    return 1
}

mirror_apt_validate() {
    local WORK LOG RC=0
    command -v apt-get >/dev/null 2>&1 || { error "未检测到 apt-get"; return 1; }
    mirror_state_prepare || return 1
    WORK=$(mktemp -d "$MIRROR_STATE_DIR/apt-lists.XXXXXX") || return 1
    mkdir -p "$WORK/lists/partial"
    LOG="$WORK/apt-update.log"
    LC_ALL=C apt-get \
        -o "Dir::Etc::sourcelist=$MIRROR_APT_DIR/sources.list" \
        -o "Dir::Etc::sourceparts=$MIRROR_APT_DIR/sources.list.d" \
        -o "Dir::State::lists=$WORK/lists" \
        -o "Acquire::Retries=0" \
        -o "APT::Update::Error-Mode=any" \
        update >"$LOG" 2>&1 || RC=$?
    if grep -Eq '^(E:|W: Failed to fetch|W: Some index files failed)' "$LOG" 2>/dev/null; then
        RC=1
    fi
    if [ "$RC" -ne 0 ]; then
        tail -20 "$LOG" 2>/dev/null | sed 's/^/  /' >&2
        mirror_safe_remove_dir "$WORK" >/dev/null 2>&1 || true
        return 1
    fi
    mirror_safe_remove_dir "$WORK" >/dev/null 2>&1 || true
    return 0
}

mirror_latest_write() {
    local TYPE="$1" PATH_VALUE="$2" POINTER
    POINTER="$MIRROR_STATE_DIR/latest-${TYPE}-backup"
    case "$PATH_VALUE" in "$MIRROR_STATE_DIR"/*) ;; *) return 1 ;; esac
    printf '%s\n' "$PATH_VALUE" > "$POINTER" || return 1
    chmod 600 "$POINTER" 2>/dev/null || true
}

mirror_latest_read() {
    local TYPE="$1" POINTER PATH_VALUE
    POINTER="$MIRROR_STATE_DIR/latest-${TYPE}-backup"
    [ -f "$POINTER" ] || return 1
    PATH_VALUE=$(head -1 "$POINTER" 2>/dev/null)
    case "$PATH_VALUE" in
        */../*|*/..) return 1 ;;
        "$MIRROR_STATE_DIR"/*) [ -d "$PATH_VALUE" ] || return 1 ;;
        *) return 1 ;;
    esac
    printf '%s\n' "$PATH_VALUE"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
mirror_apply_apt() {
    local RC
    txn_write_begin "切换 APT 软件源" || return 1
    mirror_apply_apt_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

mirror_apply_apt_locked() {
    local KEY="$1" OS_ID VERSION_VALUE CODENAME ARCH_VALUE CANDIDATE MAIN_URI MIRROR_SECURITY LABEL SECURITY_URI OFFICIAL_SECURITY RC
    OS_ID=$(mirror_os_release_value ID 2>/dev/null || true)
    VERSION_VALUE=$(mirror_os_release_value VERSION_ID 2>/dev/null || true)
    CODENAME=$(mirror_codename 2>/dev/null || true)
    ARCH_VALUE=$(mirror_arch)
    [[ "$OS_ID" = ubuntu || "$OS_ID" = debian ]] || { error "当前系统不支持 APT 软件源管理"; return 1; }
    [ -n "$CODENAME" ] || { error "无法获得可信的发行版代号，拒绝修改软件源"; return 1; }
    CANDIDATE=$(mirror_apt_candidate "$OS_ID" "$KEY" "$ARCH_VALUE") || { error "当前架构不支持所选软件源"; return 1; }
    IFS='|' read -r MAIN_URI MIRROR_SECURITY LABEL <<< "$CANDIDATE"
    OFFICIAL_SECURITY=$(mirror_apt_official_security "$OS_ID" "$ARCH_VALUE") || return 1
    if [ "$MIRROR_SECURITY_POLICY" = mirror ]; then SECURITY_URI="$MIRROR_SECURITY"; else SECURITY_URI="$OFFICIAL_SECURITY"; fi

    confirm_change_preview "切换软件源" \
        "系统：${OS_ID} ${VERSION_VALUE} (${CODENAME})" \
        "架构：${ARCH_VALUE}" \
        "主仓库：${LABEL} · ${MAIN_URI}" \
        "安全更新：${SECURITY_URI}" \
        "保留第三方仓库与现有 list / Deb822 结构" \
        "失败时恢复完整软件源快照" || return 1

    info "正在检查主仓库和安全仓库的 InRelease..."
    if mirror_apt_probe_candidate "$MAIN_URI" "$SECURITY_URI" "$CODENAME"; then
        info "候选软件源可访问 ✓"
    else
        RC=$?
        if [ "$RC" -eq 2 ]; then
            warn "缺少 curl/wget，跳过预检；仍会用 APT 独立索引严格验证"
        else
            error "候选软件源不可访问或当前版本已不在该镜像中"
            return 1
        fi
    fi

    RC=0
    mirror_apt_stage_create "$MAIN_URI" "$SECURITY_URI" "$OS_ID" "$CODENAME" "$VERSION_VALUE" || RC=$?
    if [ "$RC" -ne 0 ]; then
        if [ "$RC" -eq 3 ]; then
            error "未识别出可安全改写的发行版系统源；为避免误改第三方仓库，已取消操作"
        else
            error "无法生成软件源暂存配置"
        fi
        return 1
    fi
    info "已识别并暂存 ${MIRROR_APT_REWRITE_COUNT} 个系统源配置文件"
    mirror_apt_snapshot_create || {
        mirror_safe_remove_dir "$MIRROR_APT_STAGE" >/dev/null 2>&1 || true
        error "软件源完整备份失败，未修改任何配置"
        return 1
    }
    if ! mirror_apt_install_tree "$MIRROR_APT_STAGE"; then
        mirror_safe_remove_dir "$MIRROR_APT_STAGE" >/dev/null 2>&1 || true
        error "软件源配置替换失败，原配置保持不变"
        return 1
    fi
    mirror_safe_remove_dir "$MIRROR_APT_STAGE" >/dev/null 2>&1 || true

    info "使用独立索引目录验证签名与全部仓库..."
    if ! mirror_apt_validate; then
        error "新软件源验证失败，正在恢复原配置"
        mirror_apt_install_tree "$MIRROR_APT_BACKUP" || error "自动恢复失败，请从 $MIRROR_APT_BACKUP 手动恢复"
        return 1
    fi
    mirror_latest_write apt "$MIRROR_APT_BACKUP" || warn "无法记录最近备份位置：$MIRROR_APT_BACKUP"
    {
        echo "OS=$OS_ID"
        echo "VERSION=$VERSION_VALUE"
        echo "CODENAME=$CODENAME"
        echo "ARCH=$ARCH_VALUE"
        echo "LABEL=$LABEL"
        echo "MAIN_URI=$MAIN_URI"
        echo "SECURITY_URI=$SECURITY_URI"
    } > "$MIRROR_STATE_DIR/apt-current"
    chmod 600 "$MIRROR_STATE_DIR/apt-current" 2>/dev/null || true
    audit_action "APT 软件源切换为 ${LABEL}，安全源 $SECURITY_URI" SUCCESS
    info "软件源切换完成并通过签名/索引验证 ✓"
    info "恢复点：$MIRROR_APT_BACKUP"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
mirror_restore_apt() {
    local RC
    txn_write_begin "恢复 APT 软件源" || return 1
    mirror_restore_apt_locked
    RC=$?
    txn_write_end
    return "$RC"
}

mirror_restore_apt_locked() {
    local TARGET CURRENT
    TARGET=$(mirror_latest_read apt 2>/dev/null || true)
    [ -n "$TARGET" ] || { warn "没有可恢复的 APT 软件源快照"; return 1; }
    confirm_change_preview "恢复上一次 APT 软件源" \
        "恢复点：$TARGET" \
        "当前配置也会先建立快照" \
        "恢复后重新执行严格 apt update 验证" || return 1
    mirror_apt_snapshot_create || { error "当前配置备份失败，已取消恢复"; return 1; }
    CURRENT="$MIRROR_APT_BACKUP"
    mirror_apt_install_tree "$TARGET" || { error "恢复快照失败，当前配置保持不变"; return 1; }
    if ! mirror_apt_validate; then
        error "恢复后的软件源不可用，正在撤销恢复"
        mirror_apt_install_tree "$CURRENT" || error "撤销恢复失败，请检查 $CURRENT"
        return 1
    fi
    mirror_latest_write apt "$CURRENT" || true
    audit_action "恢复 APT 软件源快照 $(basename "$TARGET")" SUCCESS
    info "APT 软件源已恢复；可再次选择恢复撤销本次操作 ✓"
}

mirror_test_apt_candidates() {
    local OS_ID CODENAME ARCH_VALUE KEY DATA MAIN_URI MIRROR_SECURITY LABEL SECURITY_URI RC
    OS_ID=$(mirror_os_release_value ID 2>/dev/null || true)
    CODENAME=$(mirror_codename 2>/dev/null || true)
    ARCH_VALUE=$(mirror_arch)
    [ -n "$CODENAME" ] || { error "无法识别发行版代号"; return 1; }
    print_header "候选 APT 软件源健康检查"
    for KEY in aliyun tencent tuna ustc official; do
        DATA=$(mirror_apt_candidate "$OS_ID" "$KEY" "$ARCH_VALUE" 2>/dev/null) || continue
        IFS='|' read -r MAIN_URI MIRROR_SECURITY LABEL <<< "$DATA"
        if [ "$MIRROR_SECURITY_POLICY" = mirror ]; then SECURITY_URI="$MIRROR_SECURITY"; else SECURITY_URI=$(mirror_apt_official_security "$OS_ID" "$ARCH_VALUE"); fi
        if mirror_apt_probe_candidate "$MAIN_URI" "$SECURITY_URI" "$CODENAME"; then
            echo -e "  ${GREEN}●${NC} ${BOLD}${LABEL}${NC}  ${DIM}${MAIN_URI}${NC}"
        else
            RC=$?
            [ "$RC" -eq 2 ] && { warn "需要 curl 或 wget 才能执行候选源检查"; return 1; }
            echo -e "  ${RED}●${NC} ${LABEL}  ${DIM}不可用或缺少当前版本${NC}"
        fi
    done
}

mirror_security_policy_toggle() {
    if [ "$MIRROR_SECURITY_POLICY" = official ]; then
        confirm_change_preview "使用镜像站安全更新源" \
            "第三方镜像同步可能延迟安全更新" \
            "只建议官方安全源确实无法访问时临时启用" \
            "下一次进入软件源菜单会恢复默认的官方策略" || return 1
        MIRROR_SECURITY_POLICY=mirror
        warn "本次菜单会将 security 套件切到所选镜像"
    else
        MIRROR_SECURITY_POLICY=official
        info "已恢复官方 security 源策略"
    fi
}

mirror_rpm_candidate() {
    local OS_ID="$1" KEY="$2"
    case "$OS_ID:$KEY" in
        rocky:aliyun) echo "https://mirrors.aliyun.com/rockylinux|阿里云" ;;
        almalinux:aliyun) echo "https://mirrors.aliyun.com/almalinux|阿里云" ;;
        centos:aliyun) echo "https://mirrors.aliyun.com/centos-stream|阿里云" ;;
        centos:tuna) echo "https://mirrors.tuna.tsinghua.edu.cn/centos-stream|清华 TUNA" ;;
        *) return 1 ;;
    esac
}

mirror_first_existing_file() {
    local FILE
    for FILE in "$@"; do [ -f "$FILE" ] && { printf '%s\n' "$FILE"; return 0; }; done
    return 1
}

mirror_rpm_gpgkey() {
    local OS_ID="$1" MAJOR="$2" FILE
    case "$OS_ID" in
        rocky) FILE=$(mirror_first_existing_file "$MIRROR_RPM_GPG_DIR/RPM-GPG-KEY-Rocky-${MAJOR}" "$MIRROR_RPM_GPG_DIR/RPM-GPG-KEY-rockyofficial") || return 1 ;;
        almalinux) FILE=$(mirror_first_existing_file "$MIRROR_RPM_GPG_DIR/RPM-GPG-KEY-AlmaLinux-${MAJOR}" "$MIRROR_RPM_GPG_DIR/RPM-GPG-KEY-AlmaLinux") || return 1 ;;
        centos) FILE=$(mirror_first_existing_file "$MIRROR_RPM_GPG_DIR/RPM-GPG-KEY-centosofficial" "$MIRROR_RPM_GPG_DIR/RPM-GPG-KEY-CentOS-Official") || return 1 ;;
        *) return 1 ;;
    esac
    printf 'file://%s\n' "$FILE"
}

mirror_rpm_repo_render() {
    local OS_ID="$1" MAJOR="$2" BASE="$3" LABEL="$4" GPGKEY="$5" PREFIX CRB_PATH
    if [ "$OS_ID" = centos ]; then PREFIX="${MAJOR}-stream"; else PREFIX="$MAJOR"; fi
    if [ "$MAJOR" = 8 ]; then CRB_PATH=PowerTools; else CRB_PATH=CRB; fi
    cat <<EOF
[quench-baseos]
name=${LABEL} - BaseOS
baseurl=${BASE}/${PREFIX}/BaseOS/\$basearch/os/
enabled=1
gpgcheck=1
gpgkey=${GPGKEY}

[quench-appstream]
name=${LABEL} - AppStream
baseurl=${BASE}/${PREFIX}/AppStream/\$basearch/os/
enabled=1
gpgcheck=1
gpgkey=${GPGKEY}

[quench-crb]
name=${LABEL} - ${CRB_PATH}
baseurl=${BASE}/${PREFIX}/${CRB_PATH}/\$basearch/os/
enabled=1
gpgcheck=1
gpgkey=${GPGKEY}
EOF
    if [ "$OS_ID" = centos ]; then
        cat <<EOF

[quench-extras-common]
name=${LABEL} - Extras Common
baseurl=${BASE}/SIGs/${PREFIX}/extras/\$basearch/extras-common/
enabled=1
gpgcheck=1
gpgkey=${GPGKEY}
EOF
    else
        cat <<EOF

[quench-extras]
name=${LABEL} - Extras
baseurl=${BASE}/${PREFIX}/extras/\$basearch/os/
enabled=1
gpgcheck=1
gpgkey=${GPGKEY}
EOF
    fi
}

mirror_rpm_enabled_ids() {
    local OUTPUT
    OUTPUT=$(LC_ALL=C dnf repolist --enabled 2>/dev/null) || return 1
    printf '%s\n' "$OUTPUT" | awk '
        /^[[:space:]]*repo id[[:space:]]/ {header=1; next}
        header && NF && $1 !~ /^Last/ {print $1}
        END {exit !header}
    '
}

mirror_rpm_snapshot_create() {
    local DEST
    mirror_state_prepare || return 1
    DEST=$(mktemp -d "$MIRROR_STATE_DIR/rpm-backup.$(date +%Y%m%d_%H%M%S).XXXXXX") || return 1
    mkdir -p "$DEST/repos" || { mirror_safe_remove_dir "$DEST"; return 1; }
    if [ -d "$MIRROR_RPM_REPO_DIR" ]; then
        cp -a "$MIRROR_RPM_REPO_DIR/." "$DEST/repos/" || { mirror_safe_remove_dir "$DEST"; return 1; }
        echo yes > "$DEST/had-repo-dir"
    else
        echo no > "$DEST/had-repo-dir"
    fi
    if ! mirror_rpm_enabled_ids > "$DEST/enabled-ids" 2>/dev/null; then
        mirror_safe_remove_dir "$DEST"
        return 1
    fi
    chmod -R go-rwx "$DEST" 2>/dev/null || true
    MIRROR_RPM_BACKUP="$DEST"
}

mirror_rpm_restore_snapshot() {
    local SNAPSHOT="$1" PARENT WORK LIVE HAD
    case "$SNAPSHOT" in "$MIRROR_STATE_DIR"/*) ;; *) return 1 ;; esac
    HAD=$(cat "$SNAPSHOT/had-repo-dir" 2>/dev/null)
    [ "$HAD" = yes ] || [ "$HAD" = no ] || return 1
    PARENT=$(dirname "$MIRROR_RPM_REPO_DIR")
    mkdir -p "$PARENT" || return 1
    WORK=$(mktemp -d "$PARENT/.quench-rpm-install.XXXXXX") || return 1
    LIVE=$(mktemp -d "$PARENT/.quench-rpm-live.XXXXXX") || { mirror_safe_remove_dir "$WORK"; return 1; }
    [ "$HAD" = no ] || cp -a "$SNAPSHOT/repos" "$WORK/repos" || { mirror_safe_remove_dir "$WORK"; mirror_safe_remove_dir "$LIVE"; return 1; }
    if [ -e "$MIRROR_RPM_REPO_DIR" ]; then mv "$MIRROR_RPM_REPO_DIR" "$LIVE/repos" || { mirror_safe_remove_dir "$WORK"; mirror_safe_remove_dir "$LIVE"; return 1; }; fi
    if [ "$HAD" = yes ] && ! mv "$WORK/repos" "$MIRROR_RPM_REPO_DIR"; then
        [ -e "$LIVE/repos" ] && mv "$LIVE/repos" "$MIRROR_RPM_REPO_DIR" 2>/dev/null || true
        mirror_safe_remove_dir "$WORK"; mirror_safe_remove_dir "$LIVE"; return 1
    fi
    mirror_safe_remove_dir "$WORK" >/dev/null 2>&1 || true
    mirror_safe_remove_dir "$LIVE" >/dev/null 2>&1 || true
}

mirror_rpm_core_id() {
    case "$1" in baseos|appstream|crb|powertools|extras|extras-common) return 0 ;; *) return 1 ;; esac
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
mirror_apply_rpm() {
    local RC
    txn_write_begin "切换 RPM 软件源" || return 1
    mirror_apply_rpm_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

mirror_apply_rpm_locked() {
    local KEY="$1" OS_ID VERSION_VALUE MAJOR ARCH_VALUE DATA BASE LABEL GPGKEY PREFIX PROBE_URL RC RID
    OS_ID=$(mirror_os_release_value ID 2>/dev/null || true)
    VERSION_VALUE=$(mirror_os_release_value VERSION_ID 2>/dev/null || true)
    MAJOR=${VERSION_VALUE%%.*}
    ARCH_VALUE=$(mirror_rpm_basearch)
    [[ "$OS_ID" = rocky || "$OS_ID" = almalinux || "$OS_ID" = centos ]] || { error "当前 RPM 发行版不支持自动换源"; return 1; }
    [[ "$MAJOR" =~ ^(8|9|10)$ ]] || { error "暂不支持 ${OS_ID} ${VERSION_VALUE}，拒绝猜测仓库路径"; return 1; }
    if [ "$OS_ID" = centos ] && [ "$MAJOR" = 8 ]; then
        error "CentOS Stream 8 已结束维护，当前镜像不再提供完整仓库；拒绝写入失效路径"
        return 1
    fi
    DATA=$(mirror_rpm_candidate "$OS_ID" "$KEY") || return 1
    IFS='|' read -r BASE LABEL <<< "$DATA"
    GPGKEY=$(mirror_rpm_gpgkey "$OS_ID" "$MAJOR" 2>/dev/null || true)
    [ -n "$GPGKEY" ] || { error "找不到发行版自带的 RPM GPG 公钥，拒绝换源"; return 1; }
    [ "$OS_ID" = centos ] && PREFIX="${MAJOR}-stream" || PREFIX="$MAJOR"
    PROBE_URL="${BASE}/${PREFIX}/BaseOS/${ARCH_VALUE}/os/repodata/repomd.xml"

    confirm_change_preview "切换 RPM 软件源" \
        "系统：${OS_ID} ${VERSION_VALUE}" \
        "架构：${ARCH_VALUE}" \
        "主仓库：${LABEL} · ${BASE}" \
        "GPG 校验保持开启：${GPGKEY}" \
        "记录完整 repo 文件和真实启用状态" \
        "只在新仓库独立验证成功后禁用原核心仓库" || return 1

    if mirror_url_probe "$PROBE_URL"; then info "候选 RPM 元数据可访问 ✓"; else
        RC=$?
        if [ "$RC" -eq 2 ]; then
            warn "缺少 curl/wget，跳过 HTTP 预检"
        else
            error "候选 RPM 仓库不可访问"
            return 1
        fi
    fi
    command -v dnf >/dev/null 2>&1 || { error "当前系统缺少 dnf"; return 1; }
    if ! dnf config-manager --help >/dev/null 2>&1; then
        dnf install -y dnf-plugins-core >/dev/null 2>&1 || { error "无法安装 dnf config-manager"; return 1; }
    fi
    mirror_rpm_snapshot_create || { error "RPM 仓库完整备份失败，未修改配置"; return 1; }
    mkdir -p "$MIRROR_RPM_REPO_DIR" || return 1
    if ! mirror_rpm_repo_render "$OS_ID" "$MAJOR" "$BASE" "$LABEL" "$GPGKEY" > "$MIRROR_RPM_REPO_DIR/.quench-base.repo.tmp" \
        || ! mv "$MIRROR_RPM_REPO_DIR/.quench-base.repo.tmp" "$MIRROR_RPM_REPO_DIR/quench-base.repo"; then
        mirror_rpm_restore_snapshot "$MIRROR_RPM_BACKUP" || true
        error "生成 RPM 仓库配置失败，已恢复"
        return 1
    fi
    if ! dnf --disablerepo='*' --enablerepo='quench-*' makecache --refresh -q; then
        mirror_rpm_restore_snapshot "$MIRROR_RPM_BACKUP" || error "RPM 仓库自动恢复失败：$MIRROR_RPM_BACKUP"
        error "新 RPM 仓库独立验证失败，已恢复原配置"
        return 1
    fi
    while IFS= read -r RID; do
        mirror_rpm_core_id "$RID" || continue
        if ! dnf config-manager --set-disabled "$RID" >/dev/null 2>&1; then
            mirror_rpm_restore_snapshot "$MIRROR_RPM_BACKUP" || error "RPM 仓库自动恢复失败：$MIRROR_RPM_BACKUP"
            error "无法禁用原仓库 ${RID}，已恢复原配置"
            return 1
        fi
    done < "$MIRROR_RPM_BACKUP/enabled-ids"
    mirror_latest_write rpm "$MIRROR_RPM_BACKUP" || warn "无法记录最近 RPM 备份"
    if ! dnf makecache --refresh -q; then warn "Quench 核心仓库已验证，但其他第三方 RPM 仓库仍有错误，请单独检查"; fi
    audit_action "RPM 软件源切换为 $LABEL" SUCCESS
    info "RPM 软件源切换完成，GPG 校验保持开启 ✓"
    info "恢复点：$MIRROR_RPM_BACKUP"
}

# 统一写入入口：取锁、核对遗留事务、拒绝在未确认回滚期间修改。见 txn_write_begin。
mirror_restore_rpm() {
    local RC
    txn_write_begin "恢复 RPM 软件源" || return 1
    mirror_restore_rpm_locked
    RC=$?
    txn_write_end
    return "$RC"
}

mirror_restore_rpm_locked() {
    local TARGET CURRENT
    TARGET=$(mirror_latest_read rpm 2>/dev/null || true)
    [ -n "$TARGET" ] || { warn "没有可恢复的 RPM 软件源快照"; return 1; }
    confirm_change_preview "恢复上一次 RPM 软件源" \
        "恢复点：$TARGET" \
        "将精确恢复 repo 文件及启用状态" \
        "当前状态会先建立快照" || return 1
    mirror_rpm_snapshot_create || { error "当前 RPM 配置备份失败"; return 1; }
    CURRENT="$MIRROR_RPM_BACKUP"
    mirror_rpm_restore_snapshot "$TARGET" || { error "RPM 快照恢复失败"; return 1; }
    if ! dnf makecache --refresh -q; then
        error "恢复后的 RPM 源不可用，正在撤销恢复"
        mirror_rpm_restore_snapshot "$CURRENT" || error "撤销失败，请检查 $CURRENT"
        return 1
    fi
    mirror_latest_write rpm "$CURRENT" || true
    audit_action "恢复 RPM 软件源快照 $(basename "$TARGET")" SUCCESS
    info "RPM 软件源已恢复；可再次选择恢复撤销本次操作 ✓"
}

mirror_test_rpm_candidates() {
    local OS_ID VERSION_VALUE MAJOR ARCH_VALUE KEY DATA BASE LABEL PREFIX URL RC
    OS_ID=$(mirror_os_release_value ID 2>/dev/null || true)
    VERSION_VALUE=$(mirror_os_release_value VERSION_ID 2>/dev/null || true)
    MAJOR=${VERSION_VALUE%%.*}; ARCH_VALUE=$(mirror_rpm_basearch)
    [ "$OS_ID" = centos ] && PREFIX="${MAJOR}-stream" || PREFIX="$MAJOR"
    print_header "候选 RPM 软件源健康检查"
    for KEY in aliyun tuna; do
        DATA=$(mirror_rpm_candidate "$OS_ID" "$KEY" 2>/dev/null) || continue
        IFS='|' read -r BASE LABEL <<< "$DATA"
        URL="${BASE}/${PREFIX}/BaseOS/${ARCH_VALUE}/os/repodata/repomd.xml"
        if mirror_url_probe "$URL"; then
            echo -e "  ${GREEN}●${NC} ${BOLD}${LABEL}${NC}  ${DIM}${BASE}${NC}"
        else
            RC=$?; [ "$RC" -eq 2 ] && { warn "需要 curl 或 wget 才能执行检查"; return 1; }
            echo -e "  ${RED}●${NC} ${LABEL}  ${DIM}不可用或缺少当前版本/架构${NC}"
        fi
    done
}

mirror_menu() {
    local OS_INFO OS_ID OS_VER ARCH_VALUE CODENAME FORMAT CH CURRENT_URI
    MIRROR_SECURITY_POLICY=official
    while true; do
        OS_INFO=$(detect_os); OS_ID=${OS_INFO%%:*}; OS_VER=${OS_INFO#*:}
        ARCH_VALUE=$(mirror_arch); CODENAME=$(mirror_codename 2>/dev/null || echo unknown)
        print_header "软件源管理"
        echo -e "  系统：${BOLD}${OS_ID} ${OS_VER}${NC}   架构：${BOLD}${ARCH_VALUE}${NC}   代号：${BOLD}${CODENAME}${NC}"
        echo ""
        case "$OS_ID" in
            ubuntu|debian)
                FORMAT=$(mirror_apt_format)
                echo -e "  配置格式：${BOLD}${FORMAT}${NC}"
                echo -e "  安全更新：${BOLD}$([ "$MIRROR_SECURITY_POLICY" = official ] && echo '官方源（推荐）' || echo '随所选镜像')${NC}"
                echo -e "  当前启用的仓库："
                CURRENT_URI=$(mirror_apt_current_uris)
                if [ -n "$CURRENT_URI" ]; then while IFS= read -r LINE; do echo -e "    ${DIM}${LINE}${NC}"; done <<< "$CURRENT_URI"; else echo -e "    ${DIM}未识别${NC}"; fi
                menu_div
                menu_pair "1" "阿里云" "2" "腾讯云"
                menu_pair "3" "清华 TUNA" "4" "中科大 USTC"
                menu_item "5" "$([ "$OS_ID" = ubuntu ] && echo Ubuntu || echo Debian) 官方源"
                menu_pair "6" "测试全部候选源" "7" "恢复上一次配置" "$CYAN" "$YELLOW"
                menu_item "p" "切换安全源策略" "$YELLOW"
                menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
                menu_div; echo ""
                read -rp "$(ui_prompt '选择操作 [0-7 / p]: ')" CH
                case "$CH" in
                    1) mirror_apply_apt aliyun ;;
                    2) mirror_apply_apt tencent ;;
                    3) mirror_apply_apt tuna ;;
                    4) mirror_apply_apt ustc ;;
                    5) mirror_apply_apt official ;;
                    6) mirror_test_apt_candidates ;;
                    7) mirror_restore_apt ;;
                    p|P) mirror_security_policy_toggle; continue ;;
                    0) return ;;
                    00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
                    *) warn "无效选项"; sleep 1; continue ;;
                esac
                ;;
            rocky|almalinux)
                ARCH_VALUE=$(mirror_rpm_basearch)
                echo -e "  RPM 架构：${BOLD}${ARCH_VALUE}${NC}"
                echo -e "  当前启用的仓库 ID：${DIM}$(mirror_rpm_enabled_ids | tr '\n' ' ')${NC}"
                menu_div
                menu_item "1" "阿里云"
                menu_pair "2" "测试全部候选源" "3" "恢复上一次配置" "$CYAN" "$YELLOW"
                menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
                menu_div; echo ""
                read -rp "$(ui_prompt '选择操作 [0-3]: ')" CH
                case "$CH" in
                    1) mirror_apply_rpm aliyun ;;
                    2) mirror_test_rpm_candidates ;;
                    3) mirror_restore_rpm ;;
                    0) return ;;
                    00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
                    *) warn "无效选项"; sleep 1; continue ;;
                esac
                ;;
            centos)
                ARCH_VALUE=$(mirror_rpm_basearch)
                echo -e "  RPM 架构：${BOLD}${ARCH_VALUE}${NC}"
                echo -e "  当前启用的仓库 ID：${DIM}$(mirror_rpm_enabled_ids | tr '\n' ' ')${NC}"
                menu_div
                menu_pair "1" "阿里云" "2" "清华 TUNA"
                menu_pair "3" "测试全部候选源" "4" "恢复上一次配置" "$CYAN" "$YELLOW"
                menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
                menu_div; echo ""
                read -rp "$(ui_prompt '选择操作 [0-4]: ')" CH
                case "$CH" in
                    1) mirror_apply_rpm aliyun ;;
                    2) mirror_apply_rpm tuna ;;
                    3) mirror_test_rpm_candidates ;;
                    4) mirror_restore_rpm ;;
                    0) return ;;
                    00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
                    *) warn "无效选项"; sleep 1; continue ;;
                esac
                ;;
            rhel)
                warn "RHEL 订阅仓库不支持自动替换，请使用 subscription-manager"
                ui_pause; return
                ;;
            *)
                warn "暂不支持自动管理 ${OS_ID} ${OS_VER} 的软件源"
                ui_hint "Quench 不会猜测 Alpine/OpenWrt 或厂商定制 feeds 的路径"
                ui_pause; return
                ;;
        esac
        ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  IP 状态、地址选择与出口管理
# ══════════════════════════════════════════════════════════

IP_GAI_CONF="${QUENCH_GAI_CONF:-/etc/gai.conf}"
IP_GAI_BEGIN="# BEGIN QUENCH ADDRESS SELECTION"
IP_GAI_END="# END QUENCH ADDRESS SELECTION"
IP_V6_SYSCTL_FILE="${QUENCH_IPV6_SYSCTL_FILE:-/etc/sysctl.d/99-quench-ipv6.conf}"
IP_V6_CONF_MARKER="# Managed by Quench: kernel IPv6 state"
IP_V6_PROC_ROOT="${QUENCH_IPV6_PROC_ROOT:-/proc/sys/net/ipv6/conf}"
IP_SYSCTL_CONF="${QUENCH_SYSCTL_CONF:-/etc/sysctl.conf}"
IP_SYSCTL_DIR="${QUENCH_SYSCTL_DIR:-/etc/sysctl.d}"
IP_STATE_DIR="${QUENCH_IP_STATE_DIR:-$QUENCH_DATA_DIR/ip}"

ip_gai_supported() {
    getconf GNU_LIBC_VERSION >/dev/null 2>&1 && return 0
    command -v ldd >/dev/null 2>&1 || return 1
    LC_ALL=C ldd --version 2>&1 | head -1 | grep -Eqi 'glibc|GNU libc|GNU C Library'
}

ip_gai_markers_valid() {
    local FILE="$1"
    [ -f "$FILE" ] || return 0
    awk -v begin="$IP_GAI_BEGIN" -v end="$IP_GAI_END" '
        $0 == begin {
            if (active || begin_count || end_count) invalid=1
            active=1; begin_count++; next
        }
        $0 == end {
            if (!active || end_count) invalid=1
            active=0; end_count++; next
        }
        END {
            if (active) invalid=1
            if (!((begin_count == 0 && end_count == 0) || (begin_count == 1 && end_count == 1))) invalid=1
            exit invalid
        }
    ' "$FILE"
}

ip_gai_managed() {
    [ -f "$IP_GAI_CONF" ] || return 1
    grep -Fqx "$IP_GAI_BEGIN" "$IP_GAI_CONF" \
        && grep -Fqx "$IP_GAI_END" "$IP_GAI_CONF"
}

ip_gai_strip_managed() {
    local SOURCE="$1" DEST="$2"
    [ -f "$SOURCE" ] || { : > "$DEST"; return; }
    ip_gai_markers_valid "$SOURCE" || return 1
    awk -v begin="$IP_GAI_BEGIN" -v end="$IP_GAI_END" '
        $0 == begin {managed=1; next}
        $0 == end {managed=0; next}
        !managed {print}
    ' "$SOURCE" > "$DEST"
}

ip_gai_has_external_precedence() {
    local FILE="$1"
    [ -f "$FILE" ] || return 1
    awk -v begin="$IP_GAI_BEGIN" -v end="$IP_GAI_END" '
        $0 == begin {managed=1; next}
        $0 == end {managed=0; next}
        !managed && $0 ~ /^[[:space:]]*precedence[[:space:]]+/ {found=1}
        END {exit !found}
    ' "$FILE"
}

# gai.conf 中出现任意 precedence 行后，glibc 不再使用内置表，因此必须写完整表。
ip_gai_render_v4() {
    local SOURCE="$1" DEST="$2"
    ip_gai_markers_valid "$SOURCE" || return 1
    ip_gai_has_external_precedence "$SOURCE" && return 2
    ip_gai_strip_managed "$SOURCE" "$DEST" || return 1
    [ ! -s "$DEST" ] || printf '\n' >> "$DEST"
    cat >> "$DEST" <<EOF
$IP_GAI_BEGIN
# Full glibc precedence table; IPv4-mapped destinations are intentionally raised.
precedence ::1/128       50
precedence ::/0          40
precedence 2002::/16     30
precedence ::/96         20
precedence ::ffff:0:0/96 100
$IP_GAI_END
EOF
}

ip_gai_validate_v4() {
    local FILE="$1"
    ip_gai_markers_valid "$FILE" || return 1
    [ "$(grep -Fxc "$IP_GAI_BEGIN" "$FILE" 2>/dev/null)" -eq 1 ] || return 1
    [ "$(grep -Ec '^[[:space:]]*precedence[[:space:]]+' "$FILE" 2>/dev/null)" -eq 5 ] || return 1
    grep -Eq '^[[:space:]]*precedence[[:space:]]+::ffff:0:0/96[[:space:]]+100[[:space:]]*$' "$FILE"
}

ip_gai_policy_label() {
    if ! ip_gai_supported; then
        echo "当前 libc 不支持 gai.conf"
    elif ip_gai_managed; then
        echo "glibc 双栈目标优先 IPv4（Quench）"
    elif ip_gai_has_external_precedence "$IP_GAI_CONF"; then
        echo "外部自定义 precedence"
    else
        echo "glibc 系统默认地址选择"
    fi
}

ip_prefer_v4() {
    local PARENT STAGE RC=0
    print_header "双栈目标优先使用 IPv4"
    ip_gai_supported || {
        error "当前系统不是 glibc，/etc/gai.conf 不会可靠生效"
        return 1
    }
    ip_gai_markers_valid "$IP_GAI_CONF" || { error "gai.conf 中的 Quench 标记不完整，拒绝修改"; return 1; }
    if ip_gai_has_external_precedence "$IP_GAI_CONF"; then
        error "检测到非 Quench 的 precedence 规则；为避免覆盖用户地址选择表，已拒绝修改"
        return 1
    fi
    PARENT=$(dirname "$IP_GAI_CONF")
    mkdir -p "$PARENT" || return 1
    STAGE=$(mktemp "${IP_GAI_CONF}.quench.XXXXXX") || return 1
    ip_gai_render_v4 "$IP_GAI_CONF" "$STAGE" || RC=$?
    if [ "$RC" -ne 0 ] || ! ip_gai_validate_v4 "$STAGE"; then
        rm -f "$STAGE"
        error "无法生成完整的 glibc 地址选择表"
        return 1
    fi
    confirm_file_diff "$IP_GAI_CONF" "$STAGE" "glibc 地址选择策略" || { rm -f "$STAGE"; warn "已取消"; return 0; }
    confirm_change_preview "双栈目标优先 IPv4" \
        "只影响使用 glibc getaddrinfo() 的新连接" \
        "不关闭 IPv6，也不修改默认路由" \
        "完整保留 glibc 默认 precedence 表，仅提高 IPv4-mapped 项" || { rm -f "$STAGE"; warn "已取消"; return 0; }
    safety_arm prefer_v4 "$IP_GAI_CONF" || { rm -f "$STAGE"; return 1; }
    chmod 644 "$STAGE" 2>/dev/null || true
    if ! mv "$STAGE" "$IP_GAI_CONF" || ! ip_gai_validate_v4 "$IP_GAI_CONF"; then
        rm -f "$STAGE"
        safety_rollback_now >/dev/null 2>&1 || true
        error "IPv4 地址选择策略写入失败，已恢复原配置"
        return 1
    fi
    audit_action "设置 glibc 双栈目标优先 IPv4" SUCCESS
    info "glibc 地址选择策略已设置为双栈目标优先 IPv4 ✓"
    warn "此设置不影响自行实现 DNS/Happy Eyeballs 的程序，也不会改变现有连接"
    safety_confirm
}

ip_prefer_v6() {
    local PARENT STAGE
    print_header "恢复系统默认地址选择"
    ip_gai_managed || { info "未检测到 Quench 地址选择规则，无需恢复"; return 0; }
    ip_gai_markers_valid "$IP_GAI_CONF" || { error "gai.conf 中的 Quench 标记不完整，拒绝修改"; return 1; }
    PARENT=$(dirname "$IP_GAI_CONF")
    STAGE=$(mktemp "${PARENT}/.gai.conf.quench.XXXXXX") || return 1
    ip_gai_strip_managed "$IP_GAI_CONF" "$STAGE" || { rm -f "$STAGE"; return 1; }
    confirm_file_diff "$IP_GAI_CONF" "$STAGE" "恢复 glibc 系统默认地址选择" || { rm -f "$STAGE"; warn "已取消"; return 0; }
    confirm_change_preview "恢复系统默认地址选择" \
        "只移除 Quench 管理区块" \
        "保留其他注释和用户配置" \
        "不等同于强制 IPv6；glibc 仍会结合可达性与源地址选择" || { rm -f "$STAGE"; warn "已取消"; return 0; }
    safety_arm restore_gai "$IP_GAI_CONF" || { rm -f "$STAGE"; return 1; }
    if grep -q '[^[:space:]]' "$STAGE"; then
        chmod 644 "$STAGE" 2>/dev/null || true
        mv "$STAGE" "$IP_GAI_CONF" || {
            rm -f "$STAGE"; safety_rollback_now >/dev/null 2>&1 || true
            error "恢复地址选择策略失败，已恢复原配置"; return 1;
        }
    else
        rm -f "$STAGE" "$IP_GAI_CONF"
    fi
    ip_gai_managed && {
        safety_rollback_now >/dev/null 2>&1 || true
        error "Quench 地址选择规则仍然存在，已撤销操作"
        return 1
    }
    audit_action "恢复 glibc 系统默认地址选择" SUCCESS
    info "已移除 Quench 地址选择规则，恢复 glibc 系统默认 ✓"
    safety_confirm
}

ip_v6_state_summary() {
    local FILE IFACE VALUE ENABLED=0 DISABLED=0 TOTAL=0
    [ -d "$IP_V6_PROC_ROOT" ] || { echo "内核 IPv6 不可用"; return; }
    for FILE in "$IP_V6_PROC_ROOT"/*/disable_ipv6; do
        [ -f "$FILE" ] || continue
        IFACE=$(basename "$(dirname "$FILE")")
        case "$IFACE" in all|default) continue ;; esac
        VALUE=$(cat "$FILE" 2>/dev/null || echo unknown)
        case "$VALUE" in
            0) ENABLED=$((ENABLED+1)) ;;
            1) DISABLED=$((DISABLED+1)) ;;
        esac
        TOTAL=$((TOTAL+1))
    done
    if [ "$TOTAL" -eq 0 ]; then
        echo "未检测到接口状态"
    elif [ "$DISABLED" -eq 0 ]; then
        echo "所有接口已启用"
    elif [ "$ENABLED" -eq 0 ]; then
        echo "所有接口已禁用"
    else
        echo "混合状态（启用 ${ENABLED} / 禁用 ${DISABLED}）"
    fi
}

ip_v6_external_disable_sources() {
    local FILE
    for FILE in "$IP_SYSCTL_CONF" "$IP_SYSCTL_DIR"/*.conf; do
        [ -f "$FILE" ] || continue
        [ "$FILE" = "$IP_V6_SYSCTL_FILE" ] && continue
        awk -v file="$FILE" '
            /^[[:space:]]*#/ {next}
            /^[[:space:]]*net\.ipv6\.conf\.[^[:space:]]+\.disable_ipv6[[:space:]]*=[[:space:]]*1([[:space:]]|$)/ {
                print file ":" NR ":" $0
            }
        ' "$FILE"
    done
}

ip_v6_config_managed() {
    [ -f "$IP_V6_SYSCTL_FILE" ] && [ ! -L "$IP_V6_SYSCTL_FILE" ] || return 1
    grep -Fqx "$IP_V6_CONF_MARKER" "$IP_V6_SYSCTL_FILE"
}

ip_state_prepare() {
    mkdir -p "$IP_STATE_DIR" || return 1
    chmod 700 "$IP_STATE_DIR" 2>/dev/null || true
}

ip_state_prune() {
    local DIR COUNT=0
    while IFS= read -r DIR; do
        [ "$DIR" = "${IP_V6_SNAPSHOT:-}" ] && continue
        COUNT=$((COUNT+1))
        [ "$COUNT" -le 10 ] || {
            case "$DIR" in "$IP_STATE_DIR"/v6-backup.*) rm -rf -- "$DIR" ;; esac
        }
    done < <(find "$IP_STATE_DIR" -maxdepth 1 -type d -name 'v6-backup.*' 2>/dev/null | sort -r)
}

ip_v6_snapshot_create() {
    local DEST FILE IFACE VALUE COUNT=0
    ip_state_prepare || return 1
    [ -d "$IP_V6_PROC_ROOT" ] || return 1
    DEST=$(mktemp -d "$IP_STATE_DIR/v6-backup.$(date +%Y%m%d_%H%M%S).XXXXXX") || return 1
    if [ -f "$IP_V6_SYSCTL_FILE" ]; then
        cp -a "$IP_V6_SYSCTL_FILE" "$DEST/managed.conf" || { rm -rf "$DEST"; return 1; }
        echo yes > "$DEST/had-managed"
    else
        echo no > "$DEST/had-managed"
    fi
    : > "$DEST/runtime.state"
    for FILE in "$IP_V6_PROC_ROOT"/*/disable_ipv6; do
        [ -f "$FILE" ] || continue
        IFACE=$(basename "$(dirname "$FILE")")
        [[ "$IFACE" =~ ^[A-Za-z0-9_.:-]+$ ]] || { rm -rf "$DEST"; return 1; }
        VALUE=$(cat "$FILE" 2>/dev/null) || { rm -rf "$DEST"; return 1; }
        [[ "$VALUE" =~ ^[01]$ ]] || { rm -rf "$DEST"; return 1; }
        printf '%s|%s\n' "$IFACE" "$VALUE" >> "$DEST/runtime.state" || { rm -rf "$DEST"; return 1; }
        COUNT=$((COUNT+1))
    done
    [ "$COUNT" -gt 0 ] || { rm -rf "$DEST"; return 1; }
    chmod -R go-rwx "$DEST" 2>/dev/null || true
    IP_V6_SNAPSHOT="$DEST"
    ip_state_prune
}

ip_v6_rollback_script_create() {
    local SNAPSHOT="$1" SCRIPT="$2" DELAY="$3"
    local SNAPSHOT_Q PROC_Q CONF_Q PROLOGUE
    printf -v SNAPSHOT_Q '%q' "$SNAPSHOT"
    printf -v PROC_Q '%q' "$IP_V6_PROC_ROOT"
    printf -v CONF_Q '%q' "$IP_V6_SYSCTL_FILE"
    # 状态与信号协议与通用回滚脚本共用（.restoring / .failed / 恢复阶段忽略 TERM）
    PROLOGUE=$(safety_script_prologue "$SCRIPT" "$DELAY") || return 1
    cat > "$SCRIPT" <<EOF
$PROLOGUE
SNAPSHOT=$SNAPSHOT_Q
PROC_ROOT=$PROC_Q
MANAGED_CONF=$CONF_Q
RC=0
HAD=\$(cat "\$SNAPSHOT/had-managed" 2>/dev/null)
if [ "\$HAD" = yes ]; then
    mkdir -p "\$(dirname "\$MANAGED_CONF")" || RC=1
    cp -a "\$SNAPSHOT/managed.conf" "\$MANAGED_CONF" || RC=1
elif [ "\$HAD" = no ]; then
    rm -f "\$MANAGED_CONF" || RC=1
else
    RC=1
fi
restore_iface() {
    WANT="\$1"
    while IFS='|' read -r IFACE VALUE; do
        [ "\$IFACE" = "\$WANT" ] || continue
        case "\$IFACE" in ''|*[!A-Za-z0-9_.:-]*) return 1 ;; esac
        case "\$VALUE" in 0|1) ;; *) return 1 ;; esac
        TARGET="\$PROC_ROOT/\$IFACE/disable_ipv6"
        if [ ! -f "\$TARGET" ]; then
            case "\$WANT" in all|default) return 1 ;; *) return 0 ;; esac
        fi
        printf '%s\n' "\$VALUE" > "\$TARGET" 2>/dev/null
        return
    done < "\$SNAPSHOT/runtime.state"
}
restore_iface all || RC=1
restore_iface default || RC=1
while IFS='|' read -r IFACE VALUE; do
    case "\$IFACE" in all|default) continue ;; esac
    restore_iface "\$IFACE" || RC=1
done < "\$SNAPSHOT/runtime.state"
if [ "\$RC" -eq 0 ]; then
    logger -t quench "未确认连接，已恢复 IPv6 内核运行时与持久化状态"
else
    logger -t quench "IPv6 自动恢复失败，请立即检查网络状态；回滚脚本已保留：\$SELF"
fi
rollback_finish "\$RC"
EOF
    chmod 700 "$SCRIPT"
}

ip_v6_safety_arm() {
    txn_lock_acquire || return 1
    if ! txn_reconcile_stale; then
        txn_lock_release
        return 1
    fi
    if ip_v6_safety_arm_locked "$@"; then
        return 0
    fi
    txn_lock_release
    return 1
}

ip_v6_safety_arm_locked() {
    local LABEL="$1" DELAY="${SAFETY_DELAY_SECONDS:-180}" SCRIPT
    [[ "$DELAY" =~ ^[0-9]+$ ]] && [ "$DELAY" -ge 1 ] || DELAY=180
    if safety_timer_pending; then
        warn "检测到上一笔未确认的网络变更，先恢复上一笔配置"
        safety_rollback_now || return 1
        # 回滚成功会释放上一笔的锁，本笔必须重新持有
        txn_lock_acquire || return 1
    fi
    ip_v6_snapshot_create || return 1
    SCRIPT="$QUENCH_DATA_DIR/rollback_ipv6_$$_$(date +%s)_${RANDOM}.sh"
    ip_v6_rollback_script_create "$IP_V6_SNAPSHOT" "$SCRIPT" "$DELAY" || { rm -f "$SCRIPT"; return 1; }
    safety_launch_timer "$SCRIPT" \
        || { rm -f "$SCRIPT"; error "无法启动防断联回滚计时器"; return 1; }
    txn_record_begin "$LABEL" "$SCRIPT" || {
        safety_stop_timer_process || true
        rm -f "$SCRIPT"
        SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
        return 1
    }
    audit_action "启动防断联保护 $LABEL" SUCCESS
    warn "IPv6 精确回滚保护已启动：${DELAY} 秒内未确认将恢复原运行时与配置状态。"
}

ip_v6_write_runtime() {
    local VALUE="$1" FILE IFACE RC=0
    [ -d "$IP_V6_PROC_ROOT" ] || return 1
    for IFACE in all default; do
        FILE="$IP_V6_PROC_ROOT/$IFACE/disable_ipv6"
        [ -f "$FILE" ] || return 1
        printf '%s\n' "$VALUE" > "$FILE" 2>/dev/null || RC=1
    done
    for FILE in "$IP_V6_PROC_ROOT"/*/disable_ipv6; do
        [ -f "$FILE" ] || continue
        IFACE=$(basename "$(dirname "$FILE")")
        case "$IFACE" in all|default) continue ;; esac
        printf '%s\n' "$VALUE" > "$FILE" 2>/dev/null || RC=1
    done
    return "$RC"
}

ip_v6_runtime_matches() {
    local VALUE="$1" FILE IFACE CURRENT COUNT=0
    [ -f "$IP_V6_PROC_ROOT/default/disable_ipv6" ] || return 1
    [ "$(cat "$IP_V6_PROC_ROOT/default/disable_ipv6" 2>/dev/null)" = "$VALUE" ] || return 1
    for FILE in "$IP_V6_PROC_ROOT"/*/disable_ipv6; do
        [ -f "$FILE" ] || continue
        IFACE=$(basename "$(dirname "$FILE")")
        case "$IFACE" in all|default) continue ;; esac
        CURRENT=$(cat "$FILE" 2>/dev/null) || return 1
        [ "$CURRENT" = "$VALUE" ] || return 1
        COUNT=$((COUNT+1))
    done
    [ "$COUNT" -gt 0 ]
}

ip_apply_v6_state() {
    local VALUE="$1" PARENT TEMP
    [ "$VALUE" = 0 ] || [ "$VALUE" = 1 ] || return 1
    if { [ -e "$IP_V6_SYSCTL_FILE" ] || [ -L "$IP_V6_SYSCTL_FILE" ]; } && ! ip_v6_config_managed; then
        return 1
    fi
    PARENT=$(dirname "$IP_V6_SYSCTL_FILE")
    mkdir -p "$PARENT" || return 1
    if [ "$VALUE" = 1 ]; then
        TEMP=$(mktemp "${IP_V6_SYSCTL_FILE}.tmp.XXXXXX") || return 1
        cat > "$TEMP" <<EOF
$IP_V6_CONF_MARKER
# Disable IPv6 on current and future interfaces.
net.ipv6.conf.all.disable_ipv6 = 1
net.ipv6.conf.default.disable_ipv6 = 1
EOF
        chmod 644 "$TEMP" 2>/dev/null || true
        mv "$TEMP" "$IP_V6_SYSCTL_FILE" || { rm -f "$TEMP"; return 1; }
    else
        rm -f "$IP_V6_SYSCTL_FILE" || return 1
    fi
    ip_v6_write_runtime "$VALUE" || return 1
    ip_v6_runtime_matches "$VALUE"
}

ip_disable_v6() {
    local SUMMARY
    print_header "高级：禁用内核 IPv6"
    if { [ -e "$IP_V6_SYSCTL_FILE" ] || [ -L "$IP_V6_SYSCTL_FILE" ]; } && ! ip_v6_config_managed; then
        error "$IP_V6_SYSCTL_FILE 已存在且不受 Quench 管理，拒绝覆盖"
        return 1
    fi
    SUMMARY=$(ip_v6_state_summary)
    if [ "$SUMMARY" = "所有接口已禁用" ] && [ -f "$IP_V6_SYSCTL_FILE" ]; then
        info "IPv6 已由 Quench 在所有接口持久禁用"
        return 0
    fi
    warn "内核会立即删除所有接口的 IPv6 地址和路由；这不是性能优化。"
    confirm_change_preview "禁用内核 IPv6" \
        "立即禁用当前与未来接口的 IPv6" \
        "写入 Quench 独立 sysctl 配置" \
        "保存每个接口的原始运行时值，失败或未确认时精确恢复" || { warn "已取消"; return 0; }
    ip_v6_safety_arm disable_v6 || { error "无法建立 IPv6 精确回滚快照"; return 1; }
    if ! ip_apply_v6_state 1; then
        safety_rollback_now >/dev/null 2>&1 || true
        error "IPv6 禁用失败，已尝试立即恢复原状态"
        return 1
    fi
    audit_action "禁用内核 IPv6" SUCCESS
    info "IPv6 已在当前及未来接口禁用 ✓"
    safety_confirm
}

ip_enable_v6() {
    local CONFLICTS V6_ADDRS LINE ATTEMPT
    print_header "高级：移除 Quench IPv6 禁用"
    if { [ -e "$IP_V6_SYSCTL_FILE" ] || [ -L "$IP_V6_SYSCTL_FILE" ]; } && ! ip_v6_config_managed; then
        error "$IP_V6_SYSCTL_FILE 已存在且不受 Quench 管理，拒绝删除"
        return 1
    fi
    CONFLICTS=$(ip_v6_external_disable_sources)
    if [ -n "$CONFLICTS" ]; then
        error "检测到其他配置仍要求禁用 IPv6；Quench 不会覆盖它们："
        while IFS= read -r LINE; do echo -e "  ${DIM}${LINE}${NC}"; done <<< "$CONFLICTS"
        return 1
    fi
    [ -f "$IP_V6_SYSCTL_FILE" ] || {
        [ "$(ip_v6_state_summary)" != "所有接口已启用" ] \
            || { info "未检测到 Quench IPv6 禁用配置，所有接口已经启用"; return 0; }
    }
    confirm_change_preview "移除 Quench IPv6 禁用" \
        "删除 Quench 管理的禁用配置" \
        "立即为当前与未来接口启用内核 IPv6" \
        "公网地址和默认路由仍取决于服务商及网络后端" || { warn "已取消"; return 0; }
    ip_v6_safety_arm enable_v6 || { error "无法建立 IPv6 精确回滚快照"; return 1; }
    if ! ip_apply_v6_state 0; then
        safety_rollback_now >/dev/null 2>&1 || true
        error "IPv6 启用失败，已尝试立即恢复原状态"
        return 1
    fi
    info "内核 IPv6 已在所有当前接口启用 ✓"
    V6_ADDRS=""
    for ((ATTEMPT=1; ATTEMPT<=10; ATTEMPT++)); do
        V6_ADDRS=$(ip -6 -o addr show scope global 2>/dev/null | awk '$3 == "inet6" {print $4}')
        [ -n "$V6_ADDRS" ] && break
        sleep 1
    done
    if [ -n "$V6_ADDRS" ]; then
        echo -e "  全局地址：${BOLD}$(tr '\n' ' ' <<< "$V6_ADDRS")${NC}"
    else
        warn "内核已启用，但暂未获得全局 IPv6 地址；请检查服务商配置、RA/DHCPv6 和网络后端"
    fi
    audit_action "移除 Quench IPv6 禁用并启用内核 IPv6" SUCCESS
    safety_confirm
}

ip_source_probe() {
    case "$1" in
        4) echo "1.1.1.1" ;;
        6) echo "2606:4700:4700::1111" ;;
        *) return 1 ;;
    esac
}

ip_source_policy_is_simple() {
    local FAMILY="$1" OUTPUT
    OUTPUT=$(ip "-$FAMILY" rule show 2>/dev/null) || return 1
    [ -n "$OUTPUT" ] || return 1
    awk '
        /^[[:space:]]*0:[[:space:]]+from all lookup local[[:space:]]*$/ {next}
        /^[[:space:]]*32766:[[:space:]]+from all lookup main[[:space:]]*$/ {next}
        /^[[:space:]]*32767:[[:space:]]+from all lookup default[[:space:]]*$/ {next}
        NF {custom=1}
        END {exit custom}
    ' <<< "$OUTPUT"
}

ip_source_default_iface() {
    local FAMILY="$1" PROBE ROUTE TABLE
    PROBE=$(ip_source_probe "$FAMILY") || return 1
    ROUTE=$(ip "-$FAMILY" route get "$PROBE" 2>/dev/null | head -1) || return 1
    TABLE=$(ip_route_token "$ROUTE" table)
    [ -z "$TABLE" ] || [ "$TABLE" = main ] || [ "$TABLE" = 254 ] || return 1
    awk '{for (i=1; i<=NF; i++) if ($i == "dev") {print $(i+1); exit}}' <<< "$ROUTE"
}

ip_source_current() {
    local FAMILY="$1" PROBE ROUTE
    PROBE=$(ip_source_probe "$FAMILY") || return 1
    ROUTE=$(ip "-$FAMILY" route get "$PROBE" 2>/dev/null | head -1) || return 1
    awk '{for (i=1; i<=NF; i++) if ($i == "src") {print $(i+1); exit}}' <<< "$ROUTE"
}

ip_source_addresses() {
    local FAMILY="$1" IFACE="$2" KIND
    [ "$FAMILY" = 4 ] && KIND=inet || KIND=inet6
    ip "-$FAMILY" -o addr show dev "$IFACE" scope global 2>/dev/null | awk -v kind="$KIND" '
        $3 == kind && $0 !~ /(^|[[:space:]])(tentative|dadfailed|deprecated|temporary)([[:space:]]|$)/ {
            sub(/\/.*/, "", $4)
            if (!seen[$4]++) print $4
        }
    '
}

ip_source_default_route() {
    local FAMILY="$1"
    ip "-$FAMILY" route show default 2>/dev/null
}

ip_route_token() {
    local ROUTE="$1" KEY="$2"
    awk -v key="$KEY" '{for (i=1; i<NF; i++) if ($i == key) {print $(i+1); exit}}' <<< "$ROUTE"
}

ip_source_route_replace() {
    local FAMILY="$1" ROUTE_LINE="$2" SELECTED="$3" TOKEN SKIP_NEXT=0
    local TOKENS=() OUTPUT=()
    read -r -a TOKENS <<< "$ROUTE_LINE"
    [ "${#TOKENS[@]}" -gt 0 ] && [ "${TOKENS[0]}" = default ] || return 1
    for TOKEN in "${TOKENS[@]}"; do
        if [ "$SKIP_NEXT" -eq 1 ]; then SKIP_NEXT=0; continue; fi
        case "$TOKEN" in
            src) SKIP_NEXT=1 ;;
            *) OUTPUT+=("$TOKEN") ;;
        esac
    done
    ip "-$FAMILY" route replace "${OUTPUT[@]}" src "$SELECTED"
}

ip_source_route_restore() {
    local FAMILY="$1" ROUTE_LINE="$2" TOKENS=()
    read -r -a TOKENS <<< "$ROUTE_LINE"
    [ "${#TOKENS[@]}" -gt 0 ] && [ "${TOKENS[0]}" = default ] || return 1
    ip "-$FAMILY" route replace "${TOKENS[@]}"
}

ip_source_safety_arm() {
    txn_lock_acquire || return 1
    if ! txn_reconcile_stale; then
        txn_lock_release
        return 1
    fi
    if ip_source_safety_arm_locked "$@"; then
        return 0
    fi
    txn_lock_release
    return 1
}

ip_source_safety_arm_locked() {
    local FAMILY="$1" ROUTE_LINE="$2" SCRIPT DELAY="${SAFETY_DELAY_SECONDS:-180}" TOKEN PROLOGUE
    local TOKENS=()
    [[ "$DELAY" =~ ^[0-9]+$ ]] && [ "$DELAY" -ge 1 ] || DELAY=180
    if safety_timer_pending; then
        warn "检测到上一笔未确认的网络变更，先恢复上一笔配置"
        safety_rollback_now || return 1
        # 回滚成功会释放上一笔的锁，本笔必须重新持有
        txn_lock_acquire || return 1
    fi
    read -r -a TOKENS <<< "$ROUTE_LINE"
    [ "${#TOKENS[@]}" -gt 0 ] || return 1
    mkdir -p "$QUENCH_DATA_DIR" || return 1
    SCRIPT="$QUENCH_DATA_DIR/rollback_ip_source_$$_$(date +%s)_${RANDOM}.sh"
    # 状态与信号协议与通用回滚脚本共用（.restoring / .failed / 恢复阶段忽略 TERM）
    PROLOGUE=$(safety_script_prologue "$SCRIPT" "$DELAY") || return 1
    # shellcheck disable=SC2016 # 这里是在“生成”回滚脚本：$? 必须原样写进文件，留到它自己运行时再展开
    {
        printf '%s\n' "$PROLOGUE"
        printf 'ip -%q route replace' "$FAMILY"
        for TOKEN in "${TOKENS[@]}"; do printf ' %q' "$TOKEN"; done
        echo ' >/dev/null 2>&1'
        printf 'RC=$?; if [ "$RC" -eq 0 ]; then logger -t quench %q; else logger -t quench %q; fi; rollback_finish "$RC"\n' \
            "未确认连接，已自动恢复 IPv${FAMILY} 首选源地址" \
            "IPv${FAMILY} 首选源地址自动恢复失败，请立即检查默认路由"
    } > "$SCRIPT" || { rm -f "$SCRIPT"; return 1; }
    chmod 700 "$SCRIPT" || { rm -f "$SCRIPT"; return 1; }
    safety_launch_timer "$SCRIPT" \
        || { rm -f "$SCRIPT"; error "无法启动防断联回滚计时器"; return 1; }
    txn_record_begin "IPv${FAMILY} 源地址切换" "$SCRIPT" || {
        safety_stop_timer_process || true
        rm -f "$SCRIPT"
        SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
        return 1
    }
    audit_action "启动防断联保护 IPv${FAMILY} 源地址切换" SUCCESS
    warn "防断联保护已启动：${DELAY} 秒内未确认将自动恢复原默认路由。"
}

ip_address_valid() {
    local FAMILY="$1" VALUE="$2" OCTET
    local OCTETS=()
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$FAMILY" "$VALUE" <<'PY' >/dev/null 2>&1
import ipaddress, sys
family, value = sys.argv[1:]
parsed = ipaddress.ip_address(value)
raise SystemExit(0 if parsed.version == int(family) else 1)
PY
        return
    fi
    if [ "$FAMILY" = 6 ]; then [[ "$VALUE" == *:* && "$VALUE" =~ ^[0-9A-Fa-f:]+$ ]]; return; fi
    [[ "$VALUE" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || return 1
    IFS=. read -r -a OCTETS <<< "$VALUE"
    for OCTET in "${OCTETS[@]}"; do ((10#$OCTET <= 255)) || return 1; done
}

ip_source_verify() {
    local FAMILY="$1" SELECTED="$2" ACTUAL ENDPOINT PUBLIC_IP
    ACTUAL=$(ip_source_current "$FAMILY" 2>/dev/null || true)
    [ "$ACTUAL" = "$SELECTED" ] || return 1
    [ "$FAMILY" = 4 ] && ENDPOINT="https://api.ipify.org" || ENDPOINT="https://api64.ipify.org"
    PUBLIC_IP=$(curl "-$FAMILY" --interface "$SELECTED" -fsS --max-time 8 "$ENDPOINT" 2>/dev/null) || return 1
    PUBLIC_IP=${PUBLIC_IP//$'\r'/}; PUBLIC_IP=${PUBLIC_IP//$'\n'/}
    ip_address_valid "$FAMILY" "$PUBLIC_IP" || return 1
    IP_SOURCE_PUBLIC_IP="$PUBLIC_IP"
}

ip_source_switch_family() {
    local FAMILY="$1" LABEL IFACE CURRENT ROUTES ROUTE_COUNT ROUTE_LINE ROUTE_IFACE SELECTED CHOICE PUBLIC_IP
    local ADDRESSES=() ADDR INDEX=0
    [ "$FAMILY" = 4 ] && LABEL=IPv4 || LABEL=IPv6
    command -v curl >/dev/null 2>&1 || { error "缺少 curl，无法在变更后验证绑定源地址的 HTTPS 出口"; return 1; }
    ip_source_policy_is_simple "$FAMILY" || {
        error "检测到自定义策略路由或无法读取路由规则，已拒绝修改"
        return 1
    }
    IFACE=$(ip_source_default_iface "$FAMILY" 2>/dev/null || true)
    [ -n "$IFACE" ] || { error "未检测到简单 main 表中的 ${LABEL} 默认出口网卡"; return 1; }
    ROUTES=$(ip_source_default_route "$FAMILY")
    ROUTE_COUNT=$(awk 'NF {count++} END {print count+0}' <<< "$ROUTES")
    if [ "$ROUTE_COUNT" -ne 1 ] || grep -qw nexthop <<< "$ROUTES"; then
        error "检测到多个或 ECMP ${LABEL} 默认路由，已拒绝修改"
        return 1
    fi
    ROUTE_LINE=$(head -1 <<< "$ROUTES")
    ROUTE_IFACE=$(ip_route_token "$ROUTE_LINE" dev)
    [ "$ROUTE_IFACE" = "$IFACE" ] || { error "路由查询与 main 默认路由网卡不一致，已拒绝修改"; return 1; }
    while IFS= read -r ADDR; do [ -n "$ADDR" ] && ADDRESSES+=("$ADDR"); done < <(ip_source_addresses "$FAMILY" "$IFACE")
    if [ "${#ADDRESSES[@]}" -lt 2 ]; then
        error "${IFACE} 上只有 ${#ADDRESSES[@]} 个可切换的稳定 ${LABEL} 地址"
        return 1
    fi
    CURRENT=$(ip_source_current "$FAMILY" 2>/dev/null || true)

    print_header "${LABEL} 临时首选源地址"
    echo -e "  网卡：${BOLD}${IFACE}${NC}"
    echo -e "  当前路由选源：${BOLD}${CURRENT:-未知}${NC}"
    echo -e "  ${DIM}仅修改 main 表运行时默认路由；DHCP/RA 更新或重启后可能恢复。${NC}"
    echo ""; menu_div
    for ADDR in "${ADDRESSES[@]}"; do
        INDEX=$((INDEX+1))
        if [ "$ADDR" = "$CURRENT" ]; then
            printf '  %2d) %-42s %b\n' "$INDEX" "$ADDR" "${GREEN}当前${NC}"
        else
            printf '  %2d) %s\n' "$INDEX" "$ADDR"
        fi
    done
    menu_item "0" "返回上级" "$RED"
    menu_div; echo ""
    read -rp "$(ui_prompt "选择地址 [0-${#ADDRESSES[@]}]: ")" CHOICE
    [ "$CHOICE" = 0 ] && return 0
    [[ "$CHOICE" =~ ^[0-9]+$ ]] && [ "$CHOICE" -ge 1 ] && [ "$CHOICE" -le "${#ADDRESSES[@]}" ] \
        || { warn "无效选项"; return 1; }
    SELECTED=${ADDRESSES[$((CHOICE-1))]}
    [ "$SELECTED" != "$CURRENT" ] || { info "该地址已经是当前首选源地址"; return 0; }
    confirm_change_preview "切换 ${LABEL} 临时首选源地址" \
        "网卡：${IFACE}" "当前：${CURRENT:-自动选择}" "切换为：${SELECTED}" \
        "保留默认路由全部属性，仅替换 src" \
        "不写入 Netplan/NetworkManager/networkd 配置" || { warn "已取消"; return 0; }
    ip_source_safety_arm "$FAMILY" "$ROUTE_LINE" || { error "无法启动路由自动回滚保护"; return 1; }
    if ! ip_source_route_replace "$FAMILY" "$ROUTE_LINE" "$SELECTED"; then
        safety_rollback_now >/dev/null 2>&1 || true
        error "默认路由源地址切换失败，已执行原路由恢复"
        return 1
    fi
    if ! ip_source_verify "$FAMILY" "$SELECTED"; then
        if ip_source_route_restore "$FAMILY" "$ROUTE_LINE" >/dev/null 2>&1; then
            cancel_safety_timer
            error "新源地址无法完成路由或 HTTPS 出口验证，已恢复原默认路由"
        else
            error "新源地址验证失败且即时恢复失败，正在执行独立回滚脚本"
            safety_rollback_now >/dev/null 2>&1 || error "独立回滚也失败，请立即通过控制台恢复默认路由"
        fi
        return 1
    fi
    PUBLIC_IP="$IP_SOURCE_PUBLIC_IP"
    info "${LABEL} 临时首选源地址已切换为 ${SELECTED} ✓"
    echo -e "  公网出口：${BOLD}${PUBLIC_IP}${NC}"
    audit_action "切换 ${LABEL} 临时首选源地址 ${IFACE} ${SELECTED}" SUCCESS
    safety_confirm
}

ip_source_switch_menu() {
    local CH
    while true; do
        print_header "高级：临时多 IP 出口选择"
        echo -e "  IPv4 当前路由选源：${BOLD}$(ip_source_current 4 2>/dev/null || echo 未检测到)${NC}"
        echo -e "  IPv6 当前路由选源：${BOLD}$(ip_source_current 6 2>/dev/null || echo 未检测到)${NC}"
        echo ""; menu_div
        menu_pair "1" "选择 IPv4 源地址" "2" "选择 IPv6 源地址"
        menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择操作 [0-2]: ')" CH
        case "$CH" in
            1) ip_source_switch_family 4; ui_pause ;;
            2) ip_source_switch_family 6; ui_pause ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}

ip_public_egress() {
    local FAMILY="$1" ENDPOINT VALUE
    command -v curl >/dev/null 2>&1 || return 1
    [ "$FAMILY" = 4 ] && ENDPOINT=https://api.ipify.org || ENDPOINT=https://api64.ipify.org
    VALUE=$(curl "-$FAMILY" -fsS --max-time 5 "$ENDPOINT" 2>/dev/null) || return 1
    VALUE=${VALUE//$'\r'/}; VALUE=${VALUE//$'\n'/}
    ip_address_valid "$FAMILY" "$VALUE" || return 1
    printf '%s\n' "$VALUE"
}

ip_show_status() {
    local FAMILY LABEL COLOR ADDRS ROUTES SOURCE PUBLIC RULE_STATE V6_STATE LINE
    print_header "IP 状态与出口诊断"
    command -v ip >/dev/null 2>&1 || { error "缺少 iproute2 的 ip 命令"; return 1; }
    for FAMILY in 4 6; do
        if [ "$FAMILY" = 4 ]; then LABEL=IPv4; COLOR="$GREEN"; else LABEL=IPv6; COLOR="$CYAN"; fi
        echo -e "  ${BOLD}${LABEL}${NC}"
        ADDRS=$(ip "-$FAMILY" -o addr show scope global 2>/dev/null | awk '{print $2 "  " $4}')
        if [ -n "$ADDRS" ]; then
            while IFS= read -r LINE; do echo -e "    ${COLOR}地址${NC}  $LINE"; done <<< "$ADDRS"
        else
            echo -e "    ${DIM}无全局地址${NC}"
        fi
        ROUTES=$(ip "-$FAMILY" route show default 2>/dev/null)
        if [ -n "$ROUTES" ]; then
            while IFS= read -r LINE; do echo -e "    ${COLOR}路由${NC}  $LINE"; done <<< "$ROUTES"
        else
            echo -e "    ${DIM}无默认路由${NC}"
        fi
        SOURCE=$(ip_source_current "$FAMILY" 2>/dev/null || true)
        [ -z "$SOURCE" ] || echo -e "    ${COLOR}选源${NC}  $SOURCE"
        if PUBLIC=$(ip_public_egress "$FAMILY" 2>/dev/null); then
            echo -e "    ${COLOR}公网${NC}  $PUBLIC"
        else
            echo -e "    ${DIM}公网出口不可验证${NC}"
        fi
        if ip_source_policy_is_simple "$FAMILY"; then RULE_STATE="标准规则"; else RULE_STATE="自定义/不可读"; fi
        echo -e "    ${DIM}策略路由：${RULE_STATE}${NC}"
        echo ""
    done
    V6_STATE=$(ip_v6_state_summary)
    echo -e "  内核 IPv6：${BOLD}${V6_STATE}${NC}"
    echo -e "  地址选择：${BOLD}$(ip_gai_policy_label)${NC}"
}

ip_config_menu() {
    local CH V6_STATUS GAI_STATUS
    while true; do
        print_header "IP 状态与出口管理"
        V6_STATUS=$(ip_v6_state_summary)
        GAI_STATUS=$(ip_gai_policy_label)
        echo -e "  内核 IPv6：${BOLD}${V6_STATUS}${NC}"
        echo -e "  地址选择：${BOLD}${GAI_STATUS}${NC}"
        echo ""; menu_div
        menu_item "1" "查看 IP 状态与公网出口"
        menu_pair "2" "双栈目标优先 IPv4" "3" "恢复系统默认地址选择"
        menu_pair "4" "高级：禁用内核 IPv6" "5" "高级：启用内核 IPv6" "$YELLOW" "$YELLOW"
        menu_item "6" "高级：临时多 IP 出口选择" "$YELLOW"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择操作 [0-6]: ')" CH
        case "$CH" in
            1) ip_show_status ;;
            2) ip_prefer_v4 ;;
            3) ip_prefer_v6 ;;
            4) ip_disable_v6 ;;
            5) ip_enable_v6 ;;
            6) ip_source_switch_menu; continue ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac
        ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  Caddy 轻量网站入口管理
# ══════════════════════════════════════════════════════════

CADDYFILE="${QUENCH_CADDYFILE:-/etc/caddy/Caddyfile}"
CADDY_CONFIG_DIR="${QUENCH_CADDY_CONFIG_DIR:-$(dirname "$CADDYFILE")}"
CADDY_SITES_DIR="${QUENCH_CADDY_SITES_DIR:-$CADDY_CONFIG_DIR/sites.d}"
CADDY_DATA_DIR="${QUENCH_CADDY_DATA_DIR:-/var/lib/caddy}"
CADDY_LOG_DIR="${QUENCH_CADDY_LOG_DIR:-/var/log/caddy}"
CADDY_STATE_DIR="${QUENCH_CADDY_STATE_DIR:-$QUENCH_DATA_DIR/caddy}"
CADDY_INSTALL_METHOD_FILE="$CADDY_STATE_DIR/install-method"
CADDY_LOCK_DIR="$CADDY_STATE_DIR/config.lock"
CADDY_SERVICE_FILE="${QUENCH_CADDY_SERVICE_FILE:-/etc/systemd/system/caddy.service}"
CADDY_IMPORT_BEGIN="# BEGIN QUENCH CADDY SITE IMPORT"
CADDY_IMPORT_END="# END QUENCH CADDY SITE IMPORT"
CADDY_SITE_MARKER="# Managed by Quench: Caddy site"
CADDY_RELEASE_API="https://api.github.com/repos/caddyserver/caddy/releases/latest"
CADDY_LAST_ERROR=""
CADDY_FIREWALL_TYPE=""
CADDY_FIREWALL_ZONE=""
CADDY_FIREWALL_ADDED_RULES=()

caddy_status() {
    if ! command -v caddy >/dev/null 2>&1; then
        echo not_installed
    elif caddy_service_active; then
        echo running
    elif command -v pgrep >/dev/null 2>&1 && pgrep -x caddy >/dev/null 2>&1; then
        echo unmanaged
    else
        echo stopped
    fi
}

caddy_service_available() {
    if systemd_available; then
        systemctl cat caddy >/dev/null 2>&1
    else
        [ -x /etc/init.d/caddy ] || [ -x /etc/rc.d/caddy ]
    fi
}

caddy_service_active() {
    if ! systemd_available && ! command -v rc-service >/dev/null 2>&1 && [ -x /etc/init.d/caddy ]; then
        /etc/init.d/caddy status >/dev/null 2>&1
    else
        svc_is_active caddy
    fi
}

caddy_service_enable() {
    if ! systemd_available && ! command -v rc-update >/dev/null 2>&1 \
        && ! command -v update-rc.d >/dev/null 2>&1 && [ -x /etc/init.d/caddy ]; then
        /etc/init.d/caddy enable >/dev/null 2>&1
    else
        svc_enable caddy || warn "Caddy 开机自启设置失败：重启后需要手动启动"
    fi
}

caddy_service_disable() {
    if ! systemd_available && ! command -v rc-update >/dev/null 2>&1 \
        && ! command -v update-rc.d >/dev/null 2>&1 && [ -x /etc/init.d/caddy ]; then
        /etc/init.d/caddy disable >/dev/null 2>&1
    else
        svc_disable caddy
    fi
}

caddy_service_start() {
    if ! systemd_available && ! command -v rc-service >/dev/null 2>&1 && [ -x /etc/init.d/caddy ]; then
        /etc/init.d/caddy start >/dev/null 2>&1
    else
        svc_start caddy
    fi
}

caddy_service_stop() {
    if ! systemd_available && ! command -v rc-service >/dev/null 2>&1 && [ -x /etc/init.d/caddy ]; then
        /etc/init.d/caddy stop >/dev/null 2>&1
    else
        svc_stop caddy
    fi
}

caddy_service_restart() {
    if ! systemd_available && ! command -v rc-service >/dev/null 2>&1 && [ -x /etc/init.d/caddy ]; then
        /etc/init.d/caddy restart >/dev/null 2>&1
    else
        svc_restart caddy
    fi
}

caddy_state_prepare() {
    mkdir -p "$CADDY_STATE_DIR" || return 1
    chmod 700 "$CADDY_STATE_DIR" 2>/dev/null || true
}

caddy_lock_acquire() {
    local PID
    caddy_state_prepare || return 1
    if mkdir "$CADDY_LOCK_DIR" 2>/dev/null; then
        printf '%s\n' "$$" > "$CADDY_LOCK_DIR/pid"
        return 0
    fi
    PID=$(cat "$CADDY_LOCK_DIR/pid" 2>/dev/null || true)
    if [[ "$PID" =~ ^[0-9]+$ ]] && kill -0 "$PID" 2>/dev/null; then
        error "另一项 Caddy 配置操作正在执行（PID ${PID}）"
        return 1
    fi
    rmdir "$CADDY_LOCK_DIR" 2>/dev/null || {
        error "Caddy 配置锁异常：$CADDY_LOCK_DIR"
        return 1
    }
    mkdir "$CADDY_LOCK_DIR" 2>/dev/null || return 1
    printf '%s\n' "$$" > "$CADDY_LOCK_DIR/pid"
}

caddy_lock_release() {
    rm -f "$CADDY_LOCK_DIR/pid" 2>/dev/null || true
    rmdir "$CADDY_LOCK_DIR" 2>/dev/null || true
}

caddy_sha256() {
    local FILE="$1"
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$FILE" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$FILE" | awk '{print $1}'
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 "$FILE" | awk '{print $NF}'
    else
        return 1
    fi
}

caddy_sha512() {
    local FILE="$1"
    if command -v sha512sum >/dev/null 2>&1; then
        sha512sum "$FILE" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 512 "$FILE" | awk '{print $1}'
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha512 "$FILE" | awk '{print $NF}'
    else
        return 1
    fi
}

caddy_release_checksum_verify() {
    local FILE="$1" CHECKSUM_FILE="$2" ARCHIVE="$3" EXPECTED ACTUAL EXPECTED_LOWER ACTUAL_LOWER
    EXPECTED=$(awk -v name="$ARCHIVE" '$2 == name || $2 == "*" name {print $1}' "$CHECKSUM_FILE")
    [ "$(printf '%s\n' "$EXPECTED" | awk 'NF {count++} END {print count+0}')" -eq 1 ] || return 1
    [[ "$EXPECTED" =~ ^[0-9a-fA-F]+$ ]] || return 1
    case "${#EXPECTED}" in
        128) ACTUAL=$(caddy_sha512 "$FILE") || return 1 ;;
        64) ACTUAL=$(caddy_sha256 "$FILE") || return 1 ;;
        *) return 1 ;;
    esac
    EXPECTED_LOWER=$(printf '%s' "$EXPECTED" | tr 'A-F' 'a-f')
    ACTUAL_LOWER=$(printf '%s' "$ACTUAL" | tr 'A-F' 'a-f')
    [ "$EXPECTED_LOWER" = "$ACTUAL_LOWER" ]
}

caddy_release_arch() {
    case "$(uname -m)" in
        x86_64|amd64) echo amd64 ;;
        aarch64|arm64) echo arm64 ;;
        armv5l|armv5) echo armv5 ;;
        armv6l|armv6) echo armv6 ;;
        armv7l|armv7) echo armv7 ;;
        ppc64le) echo ppc64le ;;
        riscv64) echo riscv64 ;;
        s390x) echo s390x ;;
        *) return 1 ;;
    esac
}

caddy_latest_release() {
    local RESPONSE VERSION
    RESPONSE=$(curl --proto '=https' --tlsv1.2 -fsSL --max-time 15 "$CADDY_RELEASE_API") || return 1
    VERSION=$(printf '%s\n' "$RESPONSE" | sed -nE 's/^[[:space:]]*"tag_name":[[:space:]]*"(v[0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' | head -1)
    [[ "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
    printf '%s\n' "$VERSION"
}

caddy_binary_service_install() {
    local CADDY_BIN="$1" STAGE NOLOGIN
    systemd_available || {
        error "通用二进制回退只支持 systemd；当前系统请使用发行版 Caddy 软件包"
        return 1
    }
    if [ -e "$CADDY_SERVICE_FILE" ] && ! grep -Fqx '# Managed by Quench: Caddy service' "$CADDY_SERVICE_FILE"; then
        if systemctl cat caddy >/dev/null 2>&1; then
            warn "检测到现有 Caddy systemd 服务，Quench 不会覆盖"
            return 0
        fi
        error "$CADDY_SERVICE_FILE 已存在且不受 Quench 管理"
        return 1
    fi
    getent group caddy >/dev/null 2>&1 || groupadd --system caddy || return 1
    if ! id caddy >/dev/null 2>&1; then
        NOLOGIN=$(command -v nologin 2>/dev/null || true)
        [ -n "$NOLOGIN" ] || NOLOGIN=/usr/sbin/nologin
        useradd --system --gid caddy --create-home --home-dir "$CADDY_DATA_DIR" \
            --shell "$NOLOGIN" --comment 'Caddy web server' caddy || return 1
    fi
    mkdir -p "$CADDY_DATA_DIR" "$CADDY_LOG_DIR" || return 1
    chown caddy:caddy "$CADDY_DATA_DIR" "$CADDY_LOG_DIR" || return 1
    chmod 750 "$CADDY_DATA_DIR" "$CADDY_LOG_DIR" 2>/dev/null || true
    STAGE=$(mktemp "${CADDY_SERVICE_FILE}.tmp.XXXXXX") || return 1
    cat > "$STAGE" <<EOF
# Managed by Quench: Caddy service
[Unit]
Description=Caddy Web Server
Documentation=https://caddyserver.com/docs/
After=network-online.target
Wants=network-online.target

[Service]
Type=notify
User=caddy
Group=caddy
Environment=XDG_DATA_HOME=$CADDY_DATA_DIR/.local/share
Environment=XDG_CONFIG_HOME=$CADDY_DATA_DIR/.config
ExecStart=$CADDY_BIN run --environ --config $CADDYFILE --adapter caddyfile
ExecReload=$CADDY_BIN reload --force --config $CADDYFILE --adapter caddyfile
TimeoutStopSec=5s
LimitNOFILE=1048576
PrivateTmp=true
ProtectSystem=full
ProtectHome=true
NoNewPrivileges=true
PrivateDevices=true
ProtectKernelTunables=true
ProtectKernelModules=true
ProtectControlGroups=true
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
ReadWritePaths=$CADDY_DATA_DIR $CADDY_LOG_DIR

[Install]
WantedBy=multi-user.target
EOF
    chmod 644 "$STAGE"
    mv "$STAGE" "$CADDY_SERVICE_FILE" || { rm -f "$STAGE"; return 1; }
    svc_daemon_reload
}

caddy_install_binary() {
    local ARCH VERSION PLAIN ARCHIVE CHECKSUMS BASE TMP CADDY_BIN
    info "从 Caddy 官方 GitHub Release 下载并校验二进制..."
    ARCH=$(caddy_release_arch) || { error "不支持的架构：$(uname -m)"; return 1; }
    VERSION="${QUENCH_CADDY_VERSION:-}"
    [ -n "$VERSION" ] || VERSION=$(caddy_latest_release) \
        || { error "无法解析 Caddy 最新稳定版本"; return 1; }
    [[ "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] \
        || { error "Caddy 版本格式不安全：$VERSION"; return 1; }
    PLAIN=${VERSION#v}
    ARCHIVE="caddy_${PLAIN}_linux_${ARCH}.tar.gz"
    CHECKSUMS="caddy_${PLAIN}_checksums.txt"
    BASE="https://github.com/caddyserver/caddy/releases/download/$VERSION"
    TMP=$(quench_mktemp_d) || return 1
    if ! curl --proto '=https' --tlsv1.2 -fL --retry 2 --max-time 120 "$BASE/$ARCHIVE" -o "$TMP/$ARCHIVE" \
        || ! curl --proto '=https' --tlsv1.2 -fL --retry 2 --max-time 30 "$BASE/$CHECKSUMS" -o "$TMP/$CHECKSUMS"; then
        rm -rf "$TMP"
        error "Caddy Release 或校验文件下载失败"
        return 1
    fi
    caddy_release_checksum_verify "$TMP/$ARCHIVE" "$TMP/$CHECKSUMS" "$ARCHIVE" || {
        rm -rf "$TMP"
        error "Caddy Release 官方 checksum 校验失败或系统缺少对应哈希工具"
        return 1
    }
    tar -tzf "$TMP/$ARCHIVE" 2>/dev/null | grep -qx 'caddy' \
        || { rm -rf "$TMP"; error "Caddy Release 未包含预期的 caddy 入口"; return 1; }
    tar -xzf "$TMP/$ARCHIVE" -C "$TMP" caddy \
        || { rm -rf "$TMP"; error "Caddy Release 解压失败"; return 1; }
    chmod 755 "$TMP/caddy"
    "$TMP/caddy" version 2>/dev/null | grep -Fq "$PLAIN" \
        || { rm -rf "$TMP"; error "Caddy 二进制版本与 Release 不一致"; return 1; }
    install -m 755 "$TMP/caddy" /usr/local/bin/caddy \
        || { rm -rf "$TMP"; error "Caddy 二进制安装失败"; return 1; }
    rm -rf "$TMP"
    CADDY_BIN=/usr/local/bin/caddy
    caddy_binary_service_install "$CADDY_BIN" || return 1
    caddy_state_prepare || return 1
    printf 'binary\n' > "$CADDY_INSTALL_METHOD_FILE"
    chmod 600 "$CADDY_INSTALL_METHOD_FILE" 2>/dev/null || true
    info "Caddy $VERSION 已完成校验并安装 ✓"
}

caddy_install_package() {
    local MODE="${1:-install}" TMP
    if command -v apt-get >/dev/null 2>&1; then
        if [ "$MODE" = update ]; then
            apt-get update -qq && apt-get install --only-upgrade -y caddy || return 1
            caddy_state_prepare || return 1
            printf 'package\n' > "$CADDY_INSTALL_METHOD_FILE"
            chmod 600 "$CADDY_INSTALL_METHOD_FILE" 2>/dev/null || true
            return 0
        fi
        apt-get update -qq || return 1
        apt-get install -y debian-keyring debian-archive-keyring apt-transport-https curl gnupg || return 1
        TMP=$(quench_mktemp_d) || return 1
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        curl --proto '=https' --tlsv1.2 -fsSL https://dl.cloudsmith.io/public/caddy/stable/gpg.key -o "$TMP/caddy.gpg.key" \
            && curl --proto '=https' --tlsv1.2 -fsSL https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt -o "$TMP/caddy.list" \
            && gpg --dearmor --yes -o "$TMP/caddy.gpg" "$TMP/caddy.gpg.key" \
            && grep -Fq 'https://dl.cloudsmith.io/public/caddy/stable/deb/debian' "$TMP/caddy.list" \
            || { rm -rf "$TMP"; return 1; }
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        install -m 644 "$TMP/caddy.gpg" /usr/share/keyrings/caddy-stable-archive-keyring.gpg \
            && install -m 644 "$TMP/caddy.list" /etc/apt/sources.list.d/caddy-stable.list \
            || { rm -rf "$TMP"; return 1; }
        rm -rf "$TMP"
        apt-get update -qq && apt-get install -y caddy || return 1
    elif command -v dnf >/dev/null 2>&1; then
        if [ "$MODE" = update ]; then
            dnf upgrade -y caddy || return 1
        else
            dnf install -y dnf-plugins-core || return 1
            dnf copr enable @caddy/caddy -y || return 1
            dnf install -y caddy || return 1
        fi
    elif command -v yum >/dev/null 2>&1; then
        if [ "$MODE" = update ]; then
            yum update -y caddy || return 1
        else
            yum install -y yum-plugin-copr || return 1
            yum copr enable @caddy/caddy -y || return 1
            yum install -y caddy || return 1
        fi
    elif command -v apk >/dev/null 2>&1; then
        if [ "$MODE" = update ]; then apk upgrade --no-cache caddy || return 1
        else apk add --no-cache caddy curl || return 1; fi
    elif command -v opkg >/dev/null 2>&1; then
        if [ "$MODE" = update ]; then opkg update && opkg upgrade caddy || return 1
        else opkg update && opkg install caddy curl || return 1; fi
    elif command -v pacman >/dev/null 2>&1; then
        if [ "$MODE" = update ]; then pacman -Syu --needed --noconfirm caddy || return 1
        else pacman -Syu --needed --noconfirm caddy curl || return 1; fi
    else
        return 1
    fi
    command -v caddy >/dev/null 2>&1 || return 1
    caddy_state_prepare || return 1
    printf 'package\n' > "$CADDY_INSTALL_METHOD_FILE"
    chmod 600 "$CADDY_INSTALL_METHOD_FILE" 2>/dev/null || true
}

caddy_package_owns_binary() {
    local BIN="$1"
    if command -v dpkg-query >/dev/null 2>&1 && dpkg-query -S "$BIN" >/dev/null 2>&1; then
        return 0
    elif command -v rpm >/dev/null 2>&1 && rpm -qf "$BIN" >/dev/null 2>&1; then
        return 0
    elif command -v apk >/dev/null 2>&1 && apk info -W "$BIN" >/dev/null 2>&1; then
        return 0
    elif command -v opkg >/dev/null 2>&1 && opkg search "$BIN" 2>/dev/null | grep -q '^caddy '; then
        return 0
    elif command -v pacman >/dev/null 2>&1 && pacman -Qo "$BIN" >/dev/null 2>&1; then
        return 0
    fi
    return 1
}

caddy_detect_install_method() {
    local BIN RECORDED=""
    BIN=$(command -v caddy 2>/dev/null || true)
    [ -n "$BIN" ] || { echo none; return; }
    [ ! -f "$CADDY_INSTALL_METHOD_FILE" ] || RECORDED=$(cat "$CADDY_INSTALL_METHOD_FILE" 2>/dev/null || true)
    if caddy_package_owns_binary "$BIN"; then
        echo package
    elif [ "$RECORDED" = binary ] && [ "$BIN" = /usr/local/bin/caddy ]; then
        echo binary
    else
        echo external
    fi
}

caddy_import_markers_valid() {
    [ -f "$CADDYFILE" ] || return 0
    awk -v begin="$CADDY_IMPORT_BEGIN" -v end="$CADDY_IMPORT_END" '
        $0 == begin {if (active || b || e) bad=1; active=1; b++; next}
        $0 == end {if (!active || e) bad=1; active=0; e++; next}
        END {
            if (active) bad=1
            if (!((b == 0 && e == 0) || (b == 1 && e == 1))) bad=1
            exit bad
        }
    ' "$CADDYFILE"
}

caddy_import_present() {
    local WANTED="import $CADDY_SITES_DIR/*.caddy" RELATIVE=""
    [ -f "$CADDYFILE" ] || return 1
    case "$CADDY_SITES_DIR" in
        "$CADDY_CONFIG_DIR"/*) RELATIVE="import ${CADDY_SITES_DIR#"$CADDY_CONFIG_DIR"/}/*.caddy" ;;
    esac
    awk -v wanted="$WANTED" -v relative="$RELATIVE" '
        {
            line=$0
            sub(/^[[:space:]]+/, "", line); sub(/[[:space:]]+$/, "", line)
            if (line == wanted || (relative != "" && line == relative)) found=1
        }
        END {exit !found}
    ' "$CADDYFILE"
}

caddy_validate() {
    local FILE="${1:-$CADDYFILE}" OUTPUT RC=0 CADDY_BIN
    CADDY_LAST_ERROR=""
    command -v caddy >/dev/null 2>&1 || { CADDY_LAST_ERROR="缺少 caddy 命令"; return 1; }
    CADDY_BIN=$(command -v caddy)
    if id caddy >/dev/null 2>&1 && command -v runuser >/dev/null 2>&1 \
        && runuser -u caddy -- test -r "$FILE" >/dev/null 2>&1; then
        OUTPUT=$(runuser -u caddy -- env \
            "XDG_DATA_HOME=$CADDY_DATA_DIR/.local/share" \
            "XDG_CONFIG_HOME=$CADDY_DATA_DIR/.config" \
            "$CADDY_BIN" validate --config "$FILE" --adapter caddyfile 2>&1) || RC=$?
    else
        OUTPUT=$("$CADDY_BIN" validate --config "$FILE" --adapter caddyfile 2>&1) || RC=$?
    fi
    CADDY_LAST_ERROR="$OUTPUT"
    if ! caddy_log_permissions; then
        CADDY_LAST_ERROR="${CADDY_LAST_ERROR}${CADDY_LAST_ERROR:+$'\n'}无法修正 Caddy 访问日志权限"
        [ "$RC" -ne 0 ] || RC=1
    fi
    return "$RC"
}

caddy_show_last_error() {
    local LINE
    [ -n "$CADDY_LAST_ERROR" ] || return 0
    while IFS= read -r LINE; do echo -e "  ${RED}${LINE}${NC}"; done <<< "$CADDY_LAST_ERROR"
}

caddy_reload_active() {
    caddy_validate "$CADDYFILE" || return 1
    caddy reload --force --config "$CADDYFILE" --adapter caddyfile >/dev/null 2>&1
}

caddy_wait_running() {
    local ATTEMPT
    for ((ATTEMPT=1; ATTEMPT<=10; ATTEMPT++)); do
        caddy_service_active && return 0
        sleep 1
    done
    return 1
}

caddy_reload_or_start() {
    if caddy_service_active; then
        caddy_reload_active
    else
        caddy_service_available || { error "未找到可持久运行的 Caddy 服务"; return 1; }
        caddy_service_enable
        caddy_service_start && caddy_wait_running
    fi
}

caddy_config_permissions() {
    mkdir -p "$CADDY_CONFIG_DIR" "$CADDY_SITES_DIR" "$CADDY_LOG_DIR" "$CADDY_DATA_DIR" || return 1
    chmod 755 "$CADDY_CONFIG_DIR" 2>/dev/null || true
    chmod 750 "$CADDY_SITES_DIR" "$CADDY_LOG_DIR" "$CADDY_DATA_DIR" 2>/dev/null || true
    if id caddy >/dev/null 2>&1; then
        chown caddy:caddy "$CADDY_LOG_DIR" "$CADDY_DATA_DIR" 2>/dev/null || return 1
        chgrp caddy "$CADDY_SITES_DIR" 2>/dev/null || true
    fi
    caddy_log_permissions
}

caddy_log_permissions() {
    local FILE
    id caddy >/dev/null 2>&1 || return 0
    for FILE in "$CADDY_LOG_DIR"/*.access.log "$CADDY_LOG_DIR"/*.access.log.*; do
        [ -f "$FILE" ] || continue
        [ ! -L "$FILE" ] || return 1
        chown -h caddy:caddy "$FILE" 2>/dev/null || return 1
    done
}

caddy_backup_before_change() {
    local LABEL="$1"
    case "$CADDYFILE" in
        /etc/caddy/*)
            # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
            declare -F config_backup_create >/dev/null 2>&1 \
                && config_backup_create "caddy_${LABEL}" true >/dev/null \
                || warn "无法建立统一配置备份；仍保留本次即时文件回滚"
            ;;
    esac
}

# 统一写入入口：回滚快照包含 etc/caddy，一笔未确认的 DNS/SSH 变更到期回滚时会把这里的
# 修改覆盖回去；Caddy 自己的锁只防 Caddy 内部并发，防不了这个。见 txn_write_begin。
caddy_ensure_layout() {
    local RC
    txn_write_begin "初始化 Caddy 目录" || return 1
    caddy_ensure_layout_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

caddy_ensure_layout_locked() {
    local REPLACE_EXISTING="${1:-false}" STAGE BACKUP ACTIVE=false NEW=false APPLY_FAILED=false
    caddy_config_permissions || return 1
    caddy_import_markers_valid || { error "Caddyfile 中的 Quench import 标记不完整"; return 1; }
    caddy_import_present && return 0
    STAGE=$(mktemp "$CADDY_CONFIG_DIR/.Caddyfile.quench.XXXXXX") || return 1
    if [ -f "$CADDYFILE" ] && [ "$REPLACE_EXISTING" = false ]; then
        cp "$CADDYFILE" "$STAGE" || { rm -f "$STAGE"; return 1; }
    else
        [ -f "$CADDYFILE" ] || NEW=true
        cat > "$STAGE" <<'EOF'
# Caddy 主配置 — Quench 仅维护下方站点 import，站点分别存放于 sites.d。
EOF
    fi
    [ ! -s "$STAGE" ] || printf '\n' >> "$STAGE"
    cat >> "$STAGE" <<EOF
$CADDY_IMPORT_BEGIN
import $CADDY_SITES_DIR/*.caddy
$CADDY_IMPORT_END
EOF
    chmod 640 "$STAGE" 2>/dev/null || true
    id caddy >/dev/null 2>&1 && chgrp caddy "$STAGE" 2>/dev/null || true
    caddy_validate "$STAGE" || {
        rm -f "$STAGE"
        error "无法建立 Caddy sites.d 布局"
        caddy_show_last_error
        return 1
    }
    if [ "$NEW" = false ]; then
        confirm_file_diff "$CADDYFILE" "$STAGE" "加入 Quench 独立站点目录" \
            || { rm -f "$STAGE"; warn "未接管现有 Caddyfile；引导式站点管理暂不可用"; return 1; }
    fi
    caddy_lock_acquire || { rm -f "$STAGE"; return 1; }
    BACKUP=$(mktemp "$CADDY_STATE_DIR/Caddyfile.before.XXXXXX") || { caddy_lock_release; rm -f "$STAGE"; return 1; }
    if [ -f "$CADDYFILE" ]; then
        cp -p "$CADDYFILE" "$BACKUP" || {
            rm -f "$BACKUP" "$STAGE"
            caddy_lock_release
            return 1
        }
    else
        : > "$BACKUP.absent" || {
            rm -f "$BACKUP" "$STAGE"
            caddy_lock_release
            return 1
        }
    fi
    caddy_service_active && ACTIVE=true
    caddy_backup_before_change layout
    mv "$STAGE" "$CADDYFILE" || APPLY_FAILED=true
    [ "$APPLY_FAILED" = true ] || caddy_validate "$CADDYFILE" || APPLY_FAILED=true
    if [ "$ACTIVE" = true ] && [ "$APPLY_FAILED" = false ]; then
        caddy_reload_active || APPLY_FAILED=true
    fi
    if [ "$APPLY_FAILED" = true ]; then
        if [ -f "$BACKUP.absent" ]; then rm -f "$CADDYFILE"; else cp -p "$BACKUP" "$CADDYFILE"; fi
        [ "$ACTIVE" = false ] || caddy_reload_active >/dev/null 2>&1 || true
        rm -f "$STAGE" "$BACKUP" "$BACKUP.absent"
        caddy_lock_release
        error "Caddy sites.d 布局应用失败，已恢复原配置"
        caddy_show_last_error
        return 1
    fi
    rm -f "$BACKUP" "$BACKUP.absent"
    caddy_lock_release
    audit_action "建立 Caddy 独立站点目录" SUCCESS
}

caddy_post_install() {
    local MODE="${1:-install}" WAS_ACTIVE="${2:-false}" REPLACE_FRESH="${3:-false}"
    command -v caddy >/dev/null 2>&1 || { error "Caddy 可执行文件不存在"; return 1; }
    caddy_service_available || {
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        [ "$(caddy_detect_install_method)" = binary ] \
            && caddy_binary_service_install "$(command -v caddy)" \
            || { error "Caddy 已安装，但没有受支持的持久服务"; return 1; }
    }
    caddy_config_permissions || return 1
    if ! caddy_ensure_layout "$REPLACE_FRESH"; then
        warn "Caddy 已安装，但引导式 sites.d 管理尚未启用"
    fi
    if [ -f "$CADDYFILE" ] && caddy_validate "$CADDYFILE"; then
        if [ "$MODE" = update ]; then
            if [ "$WAS_ACTIVE" = true ] && ! { caddy_service_restart && caddy_wait_running; }; then
                error "Caddy 更新后服务重启失败"
                return 1
            fi
        else
            caddy_service_enable
            if ! caddy_service_active && ! { caddy_service_start && caddy_wait_running; }; then
                error "Caddy 服务启动失败"
                return 1
            fi
        fi
    else
        error "Caddy 主配置无效，服务未启动"
        caddy_show_last_error
        return 1
    fi
    if [ "$MODE" = update ] && [ "$WAS_ACTIVE" = false ]; then
        info "Caddy $(caddy version 2>/dev/null | awk '{print $1}') 已更新；服务保持停止状态 ✓"
    elif [ "$MODE" = update ]; then
        info "Caddy $(caddy version 2>/dev/null | awk '{print $1}') 已更新并重启验证 ✓"
    else
        info "Caddy $(caddy version 2>/dev/null | awk '{print $1}') 已安装并由服务管理 ✓"
    fi
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
caddy_install() {
    local RC
    txn_write_begin "安装 Caddy" || return 1
    caddy_install_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

caddy_install_locked() {
    local MODE="${1:-install}" METHOD BIN_BACKUP="" WAS_ACTIVE=false HAD_CONFIG=false REPLACE_FRESH=false
    print_header "安装 / 更新 Caddy"
    [ -e "$CADDYFILE" ] && HAD_CONFIG=true
    METHOD=$(caddy_detect_install_method)
    if command -v caddy >/dev/null 2>&1 && [ "$MODE" != update ]; then
        info "检测到现有 Caddy $(caddy version 2>/dev/null | awk '{print $1}')，将安全接入配置管理"
        caddy_post_install install
        return
    fi
    if [ "$MODE" = update ] && [ "$METHOD" = external ]; then
        error "当前 Caddy 不受 Quench 或系统包管理器管理，拒绝覆盖自定义构建/插件"
        warn "请先自行更新该二进制，再回到 Quench 检查服务与配置"
        return 1
    fi
    caddy_service_active && WAS_ACTIVE=true
    if [ "$METHOD" = binary ] && [ "$MODE" = update ]; then
        [ "$(command -v caddy)" = /usr/local/bin/caddy ] || {
            error "Quench 二进制安装记录与当前路径不一致，拒绝覆盖：$(command -v caddy)"
            return 1
        }
        caddy_state_prepare || return 1
        BIN_BACKUP=$(mktemp "$CADDY_STATE_DIR/caddy-binary.before.XXXXXX") || return 1
        cp "$(command -v caddy)" "$BIN_BACKUP" || { rm -f "$BIN_BACKUP"; return 1; }
        chmod 700 "$BIN_BACKUP" 2>/dev/null || true
    fi
    info "优先使用发行版/官方软件包安装 Caddy..."
    if [ "$METHOD" = binary ] && [ "$MODE" = update ]; then
        if ! caddy_install_binary; then
            install -m 755 "$BIN_BACKUP" /usr/local/bin/caddy >/dev/null 2>&1 || true
            rm -f "$BIN_BACKUP"
            return 1
        fi
    elif ! caddy_install_package "$MODE"; then
        if [ "$MODE" = update ] && [ "$METHOD" = package ]; then
            error "系统软件包更新失败；为避免混用安装来源，不会回退到手动二进制"
            return 1
        fi
        warn "软件包安装不可用，切换到带官方 checksum 校验的二进制回退"
        caddy_install_binary || return 1
    fi
    if [ "$MODE" = install ] && [ "$METHOD" = none ] && [ "$HAD_CONFIG" = false ] && [ -f "$CADDYFILE" ]; then
        REPLACE_FRESH=true
    fi
    if ! caddy_post_install "$MODE" "$WAS_ACTIVE" "$REPLACE_FRESH"; then
        if [ -n "$BIN_BACKUP" ]; then
            install -m 755 "$BIN_BACKUP" /usr/local/bin/caddy >/dev/null 2>&1 || true
            [ "$WAS_ACTIVE" = false ] || { caddy_service_restart >/dev/null 2>&1 && caddy_wait_running; } || true
            error "已恢复更新前的 Caddy 二进制"
        fi
        rm -f "$BIN_BACKUP"
        return 1
    fi
    rm -f "$BIN_BACKUP"
}

caddy_parse_config_file() {
    local FILE="$1"
    [ -f "$FILE" ] || return 0
    awk '
        function trim(value) {
            sub(/^[[:space:]]+/, "", value); sub(/[[:space:]]+$/, "", value); return value
        }
        function without_comment(value) {
            sub(/[[:space:]]+#.*$/, "", value); return value
        }
        {
            line=trim(without_comment($0))
            if (line == "" || line ~ /^#/) next
            work=line; opens=gsub(/\{/, "{", work); closes=gsub(/\}/, "}", work)
            if (depth == 0 && line ~ /\{[[:space:]]*$/) {
                header=line; sub(/[[:space:]]*\{[[:space:]]*$/, "", header); header=trim(header)
                active=(header != "" && header !~ /^\([^)]*\)$/)
                if (active) print "site\t" header
            } else if (depth > 0 && active) {
                directive=line; sub(/[[:space:]].*$/, "", directive)
                if (directive ~ /^(reverse_proxy|php_fastcgi|root|file_server|redir)$/) {
                    target=line; sub(/^[^[:space:]]+[[:space:]]*/, "", target)
                    sub(/[[:space:]]*\{[[:space:]]*$/, "", target)
                    print "directive\t" directive "\t" trim(target)
                }
            }
            depth += opens - closes
            if (depth <= 0) {depth=0; active=0}
        }
    ' "$FILE"
}

caddy_site_records() {
    local FILE
    caddy_parse_config_file "$CADDYFILE"
    for FILE in "$CADDY_SITES_DIR"/*.caddy; do
        [ -f "$FILE" ] || continue
        caddy_parse_config_file "$FILE"
    done
}

caddy_site_count() {
    caddy_site_records | awk -F '\t' '$1 == "site" {count++} END {print count+0}'
}

caddy_managed_site_files() {
    local FILE
    for FILE in "$CADDY_SITES_DIR"/*.caddy; do
        [ -f "$FILE" ] && [ ! -L "$FILE" ] || continue
        [ "$(sed -n '1p' "$FILE")" = "$CADDY_SITE_MARKER" ] && printf '%s\n' "$FILE"
    done
}

caddy_managed_site_count() {
    caddy_managed_site_files | awk 'NF {count++} END {print count+0}'
}

caddy_site_meta() {
    local FILE="$1" KEY="$2"
    awk -v key="# $KEY: " 'index($0, key) == 1 {print substr($0, length(key)+1); exit}' "$FILE"
}

caddy_domain_valid() {
    local DOMAIN="${1%.}" LABEL
    local LABELS=()
    [ "${#DOMAIN}" -ge 3 ] && [ "${#DOMAIN}" -le 253 ] || return 1
    [[ "$DOMAIN" == *.* ]] || return 1
    [[ "$DOMAIN" =~ ^[A-Za-z0-9.-]+$ ]] || return 1
    [[ "$DOMAIN" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] && return 1
    IFS=. read -r -a LABELS <<< "$DOMAIN"
    for LABEL in "${LABELS[@]}"; do
        [ -n "$LABEL" ] && [ "${#LABEL}" -le 63 ] || return 1
        [[ "$LABEL" =~ ^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$ ]] || return 1
    done
}

caddy_port_valid() {
    [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge 1 ] && [ "$1" -le 65535 ]
}

caddy_site_address_parse() {
    local INPUT="$1" VALUE SCHEME="" HOST PORT="" BRACKETED=false
    CADDY_SITE_ADDRESS="" CADDY_SITE_HOST="" CADDY_SITE_PORT="" CADDY_SITE_SCHEME=""
    CADDY_SITE_DOMAIN=false CADDY_SITE_HTTPS=false
    [[ "$INPUT" != *[$'\n\r\t {}#"\\,']* ]] || return 1
    VALUE=$(printf '%s' "$INPUT" | tr '[:upper:]' '[:lower:]')
    case "$VALUE" in
        http://*) SCHEME=http; VALUE=${VALUE#http://} ;;
        https://*) SCHEME=https; VALUE=${VALUE#https://} ;;
        *://*) return 1 ;;
    esac
    [ -n "$VALUE" ] || return 1
    if [[ "$VALUE" =~ ^\[([^]]+)\](:([0-9]+))?$ ]]; then
        HOST=${BASH_REMATCH[1]}; PORT=${BASH_REMATCH[3]}; BRACKETED=true
        ip_address_valid 6 "$HOST" || return 1
    elif [[ "$VALUE" == *:* ]]; then
        [ "${VALUE//[^:]/}" = : ] || return 1
        HOST=${VALUE%%:*}; PORT=${VALUE##*:}
    else
        HOST="$VALUE"
    fi
    [ -z "$PORT" ] || caddy_port_valid "$PORT" || return 1
    if ip_address_valid 4 "$HOST"; then
        [ "$SCHEME" != https ] || return 1
        SCHEME=http
    elif caddy_domain_valid "$HOST"; then
        HOST=${HOST%.}
        CADDY_SITE_DOMAIN=true
        if [ -z "$SCHEME" ]; then
            [ "$PORT" = 80 ] && SCHEME=http || SCHEME=https
        fi
    elif [ "$BRACKETED" = true ] && ip_address_valid 6 "$HOST"; then
        [ "$SCHEME" != https ] || return 1
        SCHEME=http
    else
        return 1
    fi
    { [ "$SCHEME" = https ] && [ "$PORT" = 80 ]; } && return 1
    { [ "$SCHEME" = http ] && [ "$PORT" = 443 ]; } && return 1
    [ "$SCHEME" = https ] && CADDY_SITE_HTTPS=true
    if [ "$BRACKETED" = true ]; then
        CADDY_SITE_ADDRESS="http://[$HOST]${PORT:+:$PORT}"
    elif [ "$CADDY_SITE_DOMAIN" = true ] && [ "$SCHEME" = https ]; then
        if [ -z "$PORT" ] || [ "$PORT" = 443 ]; then
            CADDY_SITE_ADDRESS="$HOST"
        else
            CADDY_SITE_ADDRESS="https://$HOST:$PORT"
        fi
    elif [ "$CADDY_SITE_DOMAIN" = true ] && [ "$SCHEME" = http ]; then
        if [ -z "$PORT" ] || [ "$PORT" = 80 ]; then
            CADDY_SITE_ADDRESS="http://$HOST"
        else
            CADDY_SITE_ADDRESS="http://$HOST:$PORT"
        fi
    else
        CADDY_SITE_ADDRESS="$SCHEME://$HOST${PORT:+:$PORT}"
    fi
    CADDY_SITE_HOST="$HOST"
    CADDY_SITE_SCHEME="$SCHEME"
    if [ -n "$PORT" ]; then CADDY_SITE_PORT="$PORT"; elif [ "$SCHEME" = https ]; then CADDY_SITE_PORT=443; else CADDY_SITE_PORT=80; fi
}

caddy_backend_valid() {
    local VALUE="$1" REST HOST PORT
    [[ "$VALUE" != *[$'\n\r\t {}#"\\,']* ]] || return 1
    case "$VALUE" in
        unix//*)
            REST=${VALUE#unix//}
            [[ "$REST" == /* && "$REST" != *'/../'* && "$REST" != */.. \
                && "$REST" =~ ^/[A-Za-z0-9_./@+-]+$ ]]
            return
            ;;
        http://*) REST=${VALUE#http://} ;;
        https://*) REST=${VALUE#https://} ;;
        *://*) return 1 ;;
        *) REST="$VALUE" ;;
    esac
    [[ "$REST" != */* ]] || return 1
    if [[ "$REST" =~ ^\[([^]]+)\]:([0-9]+)$ ]]; then
        HOST=${BASH_REMATCH[1]}; PORT=${BASH_REMATCH[2]}
        ip_address_valid 6 "$HOST" || return 1
    elif [[ "$REST" == *:* ]] && [ "${REST//[^:]/}" = : ]; then
        HOST=${REST%%:*}; PORT=${REST##*:}
        { [ "$HOST" = localhost ] || caddy_domain_valid "$HOST" || ip_address_valid 4 "$HOST"; } || return 1
    else
        return 1
    fi
    caddy_port_valid "$PORT"
}

caddy_webroot_valid() {
    local VALUE="$1"
    [[ "$VALUE" == /* && "$VALUE" != *'/../'* && "$VALUE" != */.. \
        && "$VALUE" =~ ^/[A-Za-z0-9_./@+-]+$ ]] || return 1
    case "$VALUE" in /var/www|/var/www/*|/srv|/srv/*) return 0 ;; *) return 1 ;; esac
}

caddy_redirect_target_valid() {
    local VALUE="$1" REST HOST PORT=""
    [[ "$VALUE" != *[$'\n\r\t {}#"\\']* ]] || return 1
    case "$VALUE" in https://*) REST=${VALUE#https://} ;; http://*) REST=${VALUE#http://} ;; *) return 1 ;; esac
    [[ "$REST" != */* ]] || return 1
    if [[ "$REST" == *:* ]]; then HOST=${REST%%:*}; PORT=${REST##*:}; else HOST="$REST"; fi
    caddy_domain_valid "$HOST" || ip_address_valid 4 "$HOST" || return 1
    [ -z "$PORT" ] || caddy_port_valid "$PORT"
}

caddy_php_gateway_valid() {
    case "$1" in
        unix//*) caddy_backend_valid "$1" ;;
        http://*|https://*) return 1 ;;
        *) caddy_backend_valid "$1" ;;
    esac
}

caddy_site_slug() {
    local VALUE="$1" PREFIX=""
    case "$VALUE" in
        http://*) PREFIX=http-; VALUE=${VALUE#http://} ;;
        https://*) VALUE=${VALUE#https://} ;;
    esac
    VALUE="$PREFIX$VALUE"
    VALUE=$(printf '%s' "$VALUE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9.-]/-/g; s/--*/-/g; s/^-//; s/-$//')
    [ -n "$VALUE" ] || return 1
    printf '%s\n' "$VALUE"
}

caddy_site_address_exists() {
    local WANTED="$1" KIND VALUES TARGET ENTRY CANON WANTED_LOWER CANON_LOWER
    local ENTRIES=()
    WANTED_LOWER=$(printf '%s' "$WANTED" | tr '[:upper:]' '[:lower:]')
    while IFS=$'\t' read -r KIND VALUES TARGET; do
        [ "$KIND" = site ] || continue
        IFS=, read -r -a ENTRIES <<< "$VALUES"
        for ENTRY in "${ENTRIES[@]}"; do
            ENTRY=${ENTRY#"${ENTRY%%[![:space:]]*}"}
            ENTRY=${ENTRY%"${ENTRY##*[![:space:]]}"}
            CANON="$ENTRY"
            caddy_site_address_parse "$ENTRY" && CANON="$CADDY_SITE_ADDRESS"
            CANON_LOWER=$(printf '%s' "$CANON" | tr '[:upper:]' '[:lower:]')
            [ "$CANON_LOWER" = "$WANTED_LOWER" ] && return 0
        done
    done < <(caddy_site_records)
    return 1
}

caddy_backend_reachable() {
    local BACKEND="$1" URL
    command -v curl >/dev/null 2>&1 || return 0
    case "$BACKEND" in
        unix//*) [ -S "${BACKEND#unix//}" ] ;;
        http://*|https://*)
            curl --noproxy '*' -sS --connect-timeout 3 --max-time 5 -o /dev/null "$BACKEND"
            ;;
        *)
            URL="http://$BACKEND"
            curl --noproxy '*' -sS --connect-timeout 3 --max-time 5 -o /dev/null "$URL"
            ;;
    esac
}

caddy_php_gateway_ready() {
    local GATEWAY="$1" REST HOST PORT SOCKET
    case "$GATEWAY" in
        unix//*)
            SOCKET=${GATEWAY#unix//}
            [ -S "$SOCKET" ] || return 1
            if id caddy >/dev/null 2>&1 && command -v runuser >/dev/null 2>&1; then
                runuser -u caddy -- test -r "$SOCKET" -a -w "$SOCKET"
            fi
            ;;
        *)
            REST="$GATEWAY"
            if [[ "$REST" =~ ^\[([^]]+)\]:([0-9]+)$ ]]; then
                HOST=${BASH_REMATCH[1]}; PORT=${BASH_REMATCH[2]}
            else
                HOST=${REST%%:*}; PORT=${REST##*:}
            fi
            if command -v nc >/dev/null 2>&1; then
                nc -z -w 3 "$HOST" "$PORT" >/dev/null 2>&1
            elif command -v timeout >/dev/null 2>&1; then
                # shellcheck disable=SC2016 # $1/$2 由 bash -c 的位置参数提供，不能在外层展开
                timeout 3 bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "$HOST" "$PORT" >/dev/null 2>&1
            else
                warn "缺少 nc/timeout，无法主动探测 PHP-FPM TCP 网关"
                return 0
            fi
            ;;
    esac
}

caddy_domain_addresses() {
    local DOMAIN="$1"
    if command -v getent >/dev/null 2>&1; then
        getent ahosts "$DOMAIN" 2>/dev/null | awk '{print $1}' | sort -u
    elif command -v dig >/dev/null 2>&1; then
        { dig +short A "$DOMAIN"; dig +short AAAA "$DOMAIN"; } 2>/dev/null | sort -u
    else
        return 1
    fi
}

caddy_listener_conflicts() {
    local PROTO="$1" PORT LINE SS_ARGS
    shift
    command -v ss >/dev/null 2>&1 || return 0
    [ "$PROTO" = tcp ] && SS_ARGS=-ltnp || SS_ARGS=-lunp
    for PORT in "$@"; do
        while IFS= read -r LINE; do
            [ -n "$LINE" ] || continue
            if [[ "$LINE" != *caddy* ]]; then
                error "端口 ${PORT}/${PROTO} 已被其他进程监听：$LINE"
                return 1
            fi
        done < <(ss -H "$SS_ARGS" 2>/dev/null | awk -v port="$PORT" '$4 ~ (":" port "$") {print}')
    done
}

caddy_raw_iptables_active() {
    command -v iptables >/dev/null 2>&1 || return 1
    local COUNT
    COUNT=$(iptables -L INPUT --line-numbers 2>/dev/null \
        | grep -vc "^Chain\|^num\|^$\|ACCEPT.*all.*anywhere.*anywhere" || true)
    [ "$COUNT" -gt 0 ]
}

caddy_firewall_prepared_reset() {
    CADDY_FIREWALL_TYPE=""
    CADDY_FIREWALL_ZONE=""
    CADDY_FIREWALL_ADDED_RULES=()
}

caddy_firewall_rollback_prepared() {
    local RULE
    [ "${#CADDY_FIREWALL_ADDED_RULES[@]}" -gt 0 ] || { caddy_firewall_prepared_reset; return 0; }
    case "$CADDY_FIREWALL_TYPE" in
        ufw)
            for RULE in "${CADDY_FIREWALL_ADDED_RULES[@]}"; do
                ufw --force delete allow "$RULE" >/dev/null 2>&1 || true
            done
            ;;
        firewalld)
            for RULE in "${CADDY_FIREWALL_ADDED_RULES[@]}"; do
                firewall-cmd --permanent --zone="$CADDY_FIREWALL_ZONE" \
                    --remove-port="$RULE" >/dev/null 2>&1 || true
            done
            firewall-cmd --reload >/dev/null 2>&1 || true
            ;;
    esac
    audit_action "撤销未成功站点新增的 Caddy Web 规则 ${CADDY_FIREWALL_ADDED_RULES[*]}" ROLLBACK
    caddy_firewall_prepared_reset
}

caddy_firewall_commit_prepared() {
    caddy_firewall_prepared_reset
}

caddy_ufw_rule_present() {
    local PORT="$1" PROTO="$2" ACTIONS="${3:-ALLOW}" SCOPE="${4:-any}"
    LC_ALL=C ufw status 2>/dev/null | awk -v spec="${PORT}/${PROTO}" -v actions="$ACTIONS" -v scope="$SCOPE" '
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

caddy_firewall_rule_ready() {
    local TYPE="$1" RULE="$2" PORT PROTO ZONE
    PORT=${RULE%/*}; PROTO=${RULE##*/}
    case "$TYPE" in
        ufw)
            caddy_ufw_rule_present "$PORT" "$PROTO" ALLOW broad \
                && ! caddy_ufw_rule_present "$PORT" "$PROTO" 'DENY|REJECT' broad
            ;;
        firewalld)
            ZONE=$(fw_firewalld_zone)
            firewall-cmd --zone="$ZONE" --query-port="$RULE" >/dev/null 2>&1
            ;;
        iptables)
            iptables -C INPUT -p "$PROTO" --dport "$PORT" -j ACCEPT >/dev/null 2>&1
            ;;
        *) return 1 ;;
    esac
}

caddy_firewall_prepare_rules() {
    local RULE TYPE ZONE ACTIVE_UFW=false ACTIVE_FWD=false MISSING=()
    local RULES=()
    caddy_firewall_prepared_reset
    for RULE in "$@"; do
        [[ "$RULE" =~ ^[0-9]+/(tcp|udp)$ ]] || return 1
        caddy_port_valid "${RULE%/*}" || return 1
        [[ " ${RULES[*]} " == *" $RULE "* ]] || RULES+=("$RULE")
    done
    command -v ufw >/dev/null 2>&1 && [ "$(fw_running ufw)" = active ] && ACTIVE_UFW=true
    command -v firewall-cmd >/dev/null 2>&1 && [ "$(fw_running firewalld)" = active ] && ACTIVE_FWD=true
    if [ "$ACTIVE_UFW" = true ] && [ "$ACTIVE_FWD" = true ]; then
        error "UFW 与 firewalld 同时运行，拒绝自动修改 Web 端口"
        return 1
    fi
    if [ "$ACTIVE_UFW" = true ]; then TYPE=ufw
    elif [ "$ACTIVE_FWD" = true ]; then TYPE=firewalld
    elif caddy_raw_iptables_active; then
        TYPE=iptables
        for RULE in "${RULES[@]}"; do caddy_firewall_rule_ready "$TYPE" "$RULE" || MISSING+=("$RULE"); done
        [ "${#MISSING[@]}" -eq 0 ] || {
            error "检测到原生 iptables，但以下 Web 规则没有可验证的放行：${MISSING[*]}"
            warn "请手动放行后再添加站点"
            return 1
        }
        return 0
    else
        info "未检测到活跃本机防火墙；不自动安装或启用防火墙"
        return 0
    fi
    for RULE in "${RULES[@]}"; do caddy_firewall_rule_ready "$TYPE" "$RULE" || MISSING+=("$RULE"); done
    [ "${#MISSING[@]}" -eq 0 ] && { info "本机防火墙已放行：${RULES[*]}"; return 0; }
    confirm_change_preview "放行 Caddy Web 入口" \
        "防火墙：$TYPE" "新增规则：${MISSING[*]}" \
        "不会修改云厂商安全组" || { warn "未放行所需 Web 端口"; return 1; }
    CADDY_FIREWALL_TYPE="$TYPE"
    case "$TYPE" in
        ufw)
            for RULE in "${MISSING[@]}"; do
                if ! ufw allow "$RULE" >/dev/null 2>&1; then
                    caddy_firewall_rollback_prepared
                    return 1
                fi
                CADDY_FIREWALL_ADDED_RULES+=("$RULE")
            done
            ;;
        firewalld)
            ZONE=$(fw_firewalld_zone)
            CADDY_FIREWALL_ZONE="$ZONE"
            for RULE in "${MISSING[@]}"; do
                if ! firewall-cmd --permanent --zone="$ZONE" --add-port="$RULE" >/dev/null 2>&1; then
                    caddy_firewall_rollback_prepared
                    return 1
                fi
                CADDY_FIREWALL_ADDED_RULES+=("$RULE")
            done
            firewall-cmd --reload >/dev/null 2>&1 || { caddy_firewall_rollback_prepared; return 1; }
            ;;
    esac
    for RULE in "${RULES[@]}"; do
        caddy_firewall_rule_ready "$TYPE" "$RULE" || { caddy_firewall_rollback_prepared; return 1; }
    done
    audit_action "为 Caddy 放行 Web 规则 ${MISSING[*]}" SUCCESS
}

caddy_prepare_ingress() {
    local RESOLVED
    local TCP_PORTS=("$CADDY_SITE_PORT") UDP_PORTS=() RULES=("$CADDY_SITE_PORT/tcp")
    if [ "$CADDY_SITE_DOMAIN" = true ]; then
        RESOLVED=$(caddy_domain_addresses "$CADDY_SITE_HOST" 2>/dev/null || true)
        if [ -z "$RESOLVED" ]; then
            warn "域名 $CADDY_SITE_HOST 当前无法解析"
            confirm_change_preview "在 DNS 尚未就绪时继续" \
                "Caddy 会持续重试证书申请" "DNS 配置完成前网站不可访问" \
                || return 1
        else
            echo -e "  DNS 解析：${DIM}$(tr '\n' ' ' <<< "$RESOLVED")${NC}"
        fi
        if [ "$CADDY_SITE_HTTPS" = true ]; then
            TCP_PORTS=(80 "$CADDY_SITE_PORT")
            UDP_PORTS=("$CADDY_SITE_PORT")
            RULES=(80/tcp "$CADDY_SITE_PORT/tcp" "$CADDY_SITE_PORT/udp")
        fi
    fi
    caddy_listener_conflicts tcp "${TCP_PORTS[@]}" || return 1
    [ "${#UDP_PORTS[@]}" -eq 0 ] || caddy_listener_conflicts udp "${UDP_PORTS[@]}" || return 1
    caddy_firewall_prepare_rules "${RULES[@]}" || return 1
    warn "还需在云厂商安全组放行：${RULES[*]}"
}

caddy_render_log_block() {
    local SLUG="$1"
    cat <<EOF
    log {
        output file $CADDY_LOG_DIR/${SLUG}.access.log {
            roll_size 10MiB
            roll_keep 10
            roll_keep_for 720h
        }
        format json
    }
EOF
}

caddy_render_proxy_site() {
    local ADDRESS="$1" BACKEND="$2" SLUG="$3"
    cat <<EOF
$CADDY_SITE_MARKER
# Type: proxy
# Address: $ADDRESS
# Target: $BACKEND
$ADDRESS {
    encode zstd gzip
    reverse_proxy $BACKEND
$(caddy_render_log_block "$SLUG")
}
EOF
}

caddy_render_static_site() {
    local ADDRESS="$1" WEBROOT="$2" SLUG="$3"
    cat <<EOF
$CADDY_SITE_MARKER
# Type: static
# Address: $ADDRESS
# Target: $WEBROOT
$ADDRESS {
    root * $WEBROOT
    encode zstd gzip
    file_server
$(caddy_render_log_block "$SLUG")
}
EOF
}

caddy_render_redirect_site() {
    local ADDRESS="$1" TARGET="$2" SLUG="$3"
    cat <<EOF
$CADDY_SITE_MARKER
# Type: redirect
# Address: $ADDRESS
# Target: $TARGET
$ADDRESS {
    redir $TARGET{uri} permanent
$(caddy_render_log_block "$SLUG")
}
EOF
}

caddy_render_php_site() {
    local ADDRESS="$1" WEBROOT="$2" GATEWAY="$3" SLUG="$4"
    cat <<EOF
$CADDY_SITE_MARKER
# Type: php
# Address: $ADDRESS
# Target: $WEBROOT | $GATEWAY
$ADDRESS {
    root * $WEBROOT
    encode zstd gzip
    php_fastcgi $GATEWAY
    file_server
$(caddy_render_log_block "$SLUG")
}
EOF
}

caddy_local_health() {
    local ADDRESS="$1" HOST PORT SCHEME HOST_HEADER
    command -v curl >/dev/null 2>&1 || return 0
    caddy_site_address_parse "$ADDRESS" || return 1
    HOST="$CADDY_SITE_HOST" PORT="$CADDY_SITE_PORT" SCHEME="$CADDY_SITE_SCHEME"
    HOST_HEADER="$HOST"
    [[ "$HOST" == *:* ]] && HOST_HEADER="[$HOST]"
    if [ "$CADDY_SITE_DOMAIN" = true ] && [ "$SCHEME" = https ]; then
        curl --noproxy '*' -sS --connect-timeout 3 --max-time 6 -o /dev/null \
            -H "Host: $HOST_HEADER" http://127.0.0.1:80/ && return 0
        curl --noproxy '*' -k -sS --connect-timeout 3 --max-time 6 -o /dev/null \
            --resolve "$HOST:$PORT:127.0.0.1" "https://$HOST:$PORT/"
    else
        curl --noproxy '*' -sS --connect-timeout 3 --max-time 6 -o /dev/null \
            -H "Host: $HOST_HEADER" "http://127.0.0.1:$PORT/"
    fi
}

# 统一写入入口：回滚快照包含 etc/caddy，一笔未确认的 DNS/SSH 变更到期回滚时会把这里的
# 修改覆盖回去；Caddy 自己的锁只防 Caddy 内部并发，防不了这个。见 txn_write_begin。
caddy_apply_managed_site() {
    local RC
    txn_write_begin "应用 Caddy 站点" || return 1
    caddy_apply_managed_site_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

caddy_apply_managed_site_locked() {
    local TYPE="$1" ADDRESS="$2" TARGET="$3" CONTENT="$4"
    local SLUG FILE STAGE WAS_ACTIVE=false STARTED=false
    caddy_ensure_layout || return 1
    caddy_site_address_exists "$ADDRESS" && { error "站点地址已经存在：$ADDRESS"; return 1; }
    SLUG=$(caddy_site_slug "$ADDRESS") || return 1
    FILE="$CADDY_SITES_DIR/${SLUG}.caddy"
    [ ! -e "$FILE" ] || { error "站点文件已存在：$FILE"; return 1; }
    caddy_lock_acquire || return 1
    if [ -e "$FILE" ] || caddy_site_address_exists "$ADDRESS"; then
        caddy_lock_release
        error "锁定配置期间检测到同名站点，未覆盖任何文件：$ADDRESS"
        return 1
    fi
    STAGE=$(mktemp "$CADDY_SITES_DIR/.site-stage.XXXXXX") || { caddy_lock_release; return 1; }
    printf '%s\n' "$CONTENT" > "$STAGE" || { rm -f "$STAGE"; caddy_lock_release; return 1; }
    chmod 640 "$STAGE" 2>/dev/null || true
    id caddy >/dev/null 2>&1 && chgrp caddy "$STAGE" 2>/dev/null || true
    if ! caddy_validate "$STAGE"; then
        rm -f "$STAGE"; caddy_lock_release
        error "站点配置本身无效"; caddy_show_last_error; return 1
    fi
    caddy_service_active && WAS_ACTIVE=true
    caddy_backup_before_change "add_${TYPE}"
    if ! mv "$STAGE" "$FILE" || ! caddy_validate "$CADDYFILE" || ! caddy_reload_or_start; then
        rm -f "$FILE" "$STAGE"
        if [ "$WAS_ACTIVE" = true ]; then
            caddy_reload_active >/dev/null 2>&1 || true
        else
            caddy_service_stop >/dev/null 2>&1 || true
        fi
        caddy_lock_release
        error "站点应用失败，已恢复应用前配置"
        caddy_show_last_error
        return 1
    fi
    [ "$WAS_ACTIVE" = true ] || STARTED=true
    if ! caddy_local_health "$ADDRESS"; then
        rm -f "$FILE"
        if [ "$WAS_ACTIVE" = true ]; then caddy_reload_active >/dev/null 2>&1 || true
        elif [ "$STARTED" = true ]; then caddy_service_stop >/dev/null 2>&1 || true
        fi
        caddy_lock_release
        error "Caddy 本机入口健康检查失败，已撤销站点"
        return 1
    fi
    caddy_lock_release
    audit_action "添加 Caddy $TYPE 站点 $ADDRESS -> $TARGET" SUCCESS
    info "站点 $ADDRESS 已事务式应用 ✓"
    echo -e "  配置：${DIM}${FILE}${NC}"
}

caddy_prompt_address() {
    local INPUT
    read -rp "  域名或 HTTP IP（如 example.com、example.com:8443、198.51.100.10）: " INPUT
    [ -n "$INPUT" ] || return 1
    caddy_site_address_parse "$INPUT" || {
        error "站点地址无效；域名请使用 ASCII/punycode，IP 引导模式只提供 HTTP"
        return 1
    }
}

caddy_add_proxy() {
    local BACKEND CONTENT SLUG
    print_header "添加反向代理站点"
    caddy_prompt_address || { warn "已取消"; return; }
    read -rp "  后端（如 127.0.0.1:8080、https://app.internal:8443）: " BACKEND
    caddy_backend_valid "$BACKEND" || { error "后端格式无效或包含不安全字符"; return 1; }
    if [[ "$BACKEND" == unix//* ]] && ! caddy_php_gateway_ready "$BACKEND"; then
        error "Unix socket 不存在，或 caddy 用户没有读写权限：${BACKEND#unix//}"
        return 1
    fi
    if ! caddy_backend_reachable "$BACKEND"; then
        warn "当前无法连接后端 $BACKEND"
        confirm_change_preview "在后端尚未就绪时继续" \
            "Caddy 可能暂时返回 502" "后端启动后无需重载 Caddy" || return 1
    fi
    SLUG=$(caddy_site_slug "$CADDY_SITE_ADDRESS") || return 1
    CONTENT=$(caddy_render_proxy_site "$CADDY_SITE_ADDRESS" "$BACKEND" "$SLUG")
    confirm_change_preview "添加 Caddy 反向代理" \
        "地址：$CADDY_SITE_ADDRESS" "后端：$BACKEND" \
        "自动 HTTPS：$CADDY_SITE_HTTPS" "启用压缩、JSON 访问日志和轮转" || return 0
    caddy_prepare_ingress || return 1
    if caddy_apply_managed_site proxy "$CADDY_SITE_ADDRESS" "$BACKEND" "$CONTENT"; then
        caddy_firewall_commit_prepared
    else
        caddy_firewall_rollback_prepared
        return 1
    fi
}

caddy_add_static() {
    local WEBROOT CONTENT SLUG CREATED=false
    print_header "添加静态网站"
    caddy_prompt_address || { warn "已取消"; return; }
    read -rp "  网站根目录（默认 /var/www/${CADDY_SITE_HOST}）: " WEBROOT
    WEBROOT=${WEBROOT:-/var/www/$CADDY_SITE_HOST}
    caddy_webroot_valid "$WEBROOT" || { error "网站目录必须位于 /var/www 或 /srv，且不能包含空格、.. 或配置字符"; return 1; }
    if [ -e "$WEBROOT" ] && [ ! -d "$WEBROOT" ]; then
        error "网站根目录路径已存在，但不是目录：$WEBROOT"
        return 1
    fi
    if [ -d "$WEBROOT" ] && id caddy >/dev/null 2>&1 && command -v runuser >/dev/null 2>&1 \
        && ! runuser -u caddy -- test -r "$WEBROOT" -a -x "$WEBROOT"; then
        error "caddy 用户无法读取网站目录：$WEBROOT"
        return 1
    fi
    SLUG=$(caddy_site_slug "$CADDY_SITE_ADDRESS") || return 1
    CONTENT=$(caddy_render_static_site "$CADDY_SITE_ADDRESS" "$WEBROOT" "$SLUG")
    confirm_change_preview "添加 Caddy 静态网站" \
        "地址：$CADDY_SITE_ADDRESS" "目录：$WEBROOT" \
        "启用自动 HTTPS、压缩、JSON 访问日志和轮转" || return 0
    caddy_prepare_ingress || return 1
    if [ ! -d "$WEBROOT" ]; then
        mkdir -p "$WEBROOT" || { caddy_firewall_rollback_prepared; return 1; }
        chmod 755 "$WEBROOT" || {
            rmdir "$WEBROOT" 2>/dev/null || true
            caddy_firewall_rollback_prepared
            return 1
        }
        CREATED=true
    fi
    if ! caddy_apply_managed_site static "$CADDY_SITE_ADDRESS" "$WEBROOT" "$CONTENT"; then
        [ "$CREATED" = false ] || rmdir "$WEBROOT" 2>/dev/null || true
        caddy_firewall_rollback_prepared
        return 1
    fi
    caddy_firewall_commit_prepared
}

caddy_add_redirect() {
    local TARGET CONTENT SLUG
    print_header "添加重定向站点"
    caddy_prompt_address || { warn "已取消"; return; }
    read -rp "  跳转目标（如 https://www.example.com）: " TARGET
    caddy_redirect_target_valid "$TARGET" || { error "跳转目标必须是无路径的安全 HTTP/HTTPS 地址"; return 1; }
    SLUG=$(caddy_site_slug "$CADDY_SITE_ADDRESS") || return 1
    CONTENT=$(caddy_render_redirect_site "$CADDY_SITE_ADDRESS" "$TARGET" "$SLUG")
    confirm_change_preview "添加 Caddy 永久重定向" \
        "地址：$CADDY_SITE_ADDRESS" "目标：${TARGET}{uri}" \
        "保留原请求路径和查询参数" || return 0
    caddy_prepare_ingress || return 1
    if caddy_apply_managed_site redirect "$CADDY_SITE_ADDRESS" "$TARGET" "$CONTENT"; then
        caddy_firewall_commit_prepared
    else
        caddy_firewall_rollback_prepared
        return 1
    fi
}

caddy_php_socket_candidates() {
    local SOCKET
    for SOCKET in /run/php/php*-fpm.sock /run/php-fpm/www.sock /run/php-fpm/php-fpm.sock; do
        [ -S "$SOCKET" ] && printf 'unix//%s\n' "$SOCKET"
    done
}

caddy_add_php() {
    local WEBROOT GATEWAY CONTENT SLUG CANDIDATES
    print_header "添加 PHP-FPM 网站"
    warn "此入口只接入已经安装并运行的 PHP-FPM，不安装 PHP、扩展或数据库。"
    caddy_prompt_address || { warn "已取消"; return; }
    read -rp "  网站根目录（默认 /var/www/${CADDY_SITE_HOST}/public）: " WEBROOT
    WEBROOT=${WEBROOT:-/var/www/$CADDY_SITE_HOST/public}
    caddy_webroot_valid "$WEBROOT" || { error "PHP 网站目录必须位于 /var/www 或 /srv"; return 1; }
    CANDIDATES=$(caddy_php_socket_candidates)
    [ -z "$CANDIDATES" ] || echo -e "  检测到：${DIM}$(tr '\n' ' ' <<< "$CANDIDATES")${NC}"
    read -rp "  PHP-FPM 网关（如 unix//run/php/php8.4-fpm.sock 或 127.0.0.1:9000）: " GATEWAY
    [ -n "$GATEWAY" ] || GATEWAY=$(head -1 <<< "$CANDIDATES")
    caddy_php_gateway_valid "$GATEWAY" || { error "PHP-FPM 网关格式无效"; return 1; }
    if ! caddy_php_gateway_ready "$GATEWAY"; then
        error "PHP-FPM 网关不可连接，或 caddy 用户没有 socket 读写权限"
        return 1
    fi
    [ -d "$WEBROOT" ] || { error "PHP 网站目录不存在：$WEBROOT"; return 1; }
    if id caddy >/dev/null 2>&1 && command -v runuser >/dev/null 2>&1 \
        && ! runuser -u caddy -- test -r "$WEBROOT" -a -x "$WEBROOT"; then
        error "caddy 用户无法读取 PHP 网站目录：$WEBROOT"
        return 1
    fi
    SLUG=$(caddy_site_slug "$CADDY_SITE_ADDRESS") || return 1
    CONTENT=$(caddy_render_php_site "$CADDY_SITE_ADDRESS" "$WEBROOT" "$GATEWAY" "$SLUG")
    confirm_change_preview "添加 Caddy PHP-FPM 网站" \
        "地址：$CADDY_SITE_ADDRESS" "目录：$WEBROOT" "PHP-FPM：$GATEWAY" \
        "Quench 不管理 PHP 与数据库生命周期" || return 0
    caddy_prepare_ingress || return 1
    if caddy_apply_managed_site php "$CADDY_SITE_ADDRESS" "$WEBROOT | $GATEWAY" "$CONTENT"; then
        caddy_firewall_commit_prepared
    else
        caddy_firewall_rollback_prepared
        return 1
    fi
}

caddy_list_sites() {
    local KIND VALUE TARGET INDEX=0
    print_header "Caddy 站点"
    if [ ! -f "$CADDYFILE" ]; then warn "Caddyfile 不存在"; return; fi
    menu_div
    while IFS=$'\t' read -r KIND VALUE TARGET; do
        case "$KIND" in
            site)
                [ "$INDEX" -eq 0 ] || echo ""
                INDEX=$((INDEX+1))
                echo -e "  ${GREEN}[$INDEX]${NC} ${BOLD}${VALUE}${NC}"
                ;;
            directive)
                [ -n "$TARGET" ] \
                    && echo -e "      ${DIM}${VALUE}${NC} → ${CYAN}${TARGET}${NC}" \
                    || echo -e "      ${DIM}${VALUE}${NC}"
                ;;
        esac
    done < <(caddy_site_records)
    [ "$INDEX" -gt 0 ] || warn "暂无站点配置"
    echo ""
    echo -e "  Quench 管理：${BOLD}$(caddy_managed_site_count)${NC}  总站点：${BOLD}${INDEX}${NC}"
    menu_div
}

# 统一写入入口：回滚快照包含 etc/caddy，一笔未确认的 DNS/SSH 变更到期回滚时会把这里的
# 修改覆盖回去；Caddy 自己的锁只防 Caddy 内部并发，防不了这个。见 txn_write_begin。
caddy_delete_site() {
    local RC
    txn_write_begin "删除 Caddy 站点" || return 1
    caddy_delete_site_locked
    RC=$?
    txn_write_end
    return "$RC"
}

caddy_delete_site_locked() {
    local FILE ADDRESS TYPE TARGET INDEX=0 CHOICE BACKUP WAS_ACTIVE=false APPLY_FAILED=false
    local FILES=()
    print_header "删除 Quench 管理的 Caddy 站点"
    while IFS= read -r FILE; do FILES+=("$FILE"); done < <(caddy_managed_site_files)
    [ "${#FILES[@]}" -gt 0 ] || { warn "没有可由 Quench 删除的站点；外部配置请使用高级编辑"; return; }
    for FILE in "${FILES[@]}"; do
        INDEX=$((INDEX+1)); ADDRESS=$(caddy_site_meta "$FILE" Address); TYPE=$(caddy_site_meta "$FILE" Type)
        printf '  %2d) %-34s %s\n' "$INDEX" "$ADDRESS" "$TYPE"
    done
    read -rp "  选择站点 [1-${#FILES[@]}，回车取消]: " CHOICE
    [ -n "$CHOICE" ] || return 0
    [[ "$CHOICE" =~ ^[0-9]+$ ]] && [ "$CHOICE" -ge 1 ] && [ "$CHOICE" -le "${#FILES[@]}" ] \
        || { error "无效编号"; return 1; }
    FILE=${FILES[$((CHOICE-1))]}
    ADDRESS=$(caddy_site_meta "$FILE" Address); TYPE=$(caddy_site_meta "$FILE" Type); TARGET=$(caddy_site_meta "$FILE" Target)
    confirm_change_preview "删除 Caddy 站点" \
        "地址：$ADDRESS" "类型：$TYPE" "保留网站目录、后端数据、证书缓存和历史日志" || return 0
    caddy_lock_acquire || return 1
    BACKUP=$(mktemp "$CADDY_STATE_DIR/site-delete.XXXXXX") || { caddy_lock_release; return 1; }
    cp -p "$FILE" "$BACKUP" || { rm -f "$BACKUP"; caddy_lock_release; return 1; }
    caddy_service_active && WAS_ACTIVE=true
    caddy_backup_before_change "delete_${TYPE}"
    rm -f "$FILE" || {
        rm -f "$BACKUP"
        caddy_lock_release
        error "无法删除站点配置：$FILE"
        return 1
    }
    caddy_validate "$CADDYFILE" || APPLY_FAILED=true
    if [ "$WAS_ACTIVE" = true ] && [ "$APPLY_FAILED" = false ]; then
        caddy_reload_active || APPLY_FAILED=true
    fi
    if [ "$APPLY_FAILED" = true ]; then
        if atomic_restore_file "$BACKUP" "$FILE"; then
            [ "$WAS_ACTIVE" = false ] || caddy_reload_active >/dev/null 2>&1 || true
            rm -f "$BACKUP"
            error "站点删除失败，已恢复配置"
        else
            error "站点删除失败，且配置恢复也失败，备份已保留：$BACKUP"
        fi
        caddy_lock_release
        caddy_show_last_error; return 1
    fi
    rm -f "$BACKUP"; caddy_lock_release
    audit_action "删除 Caddy $TYPE 站点 $ADDRESS -> $TARGET" SUCCESS
    info "站点 $ADDRESS 已删除；网站数据和日志均已保留 ✓"
}

caddy_ssl_status() {
    local CERT_ROOT CERT DOMAIN EXP FOUND=0
    print_header "Caddy 证书状态"
    for CERT_ROOT in "$CADDY_DATA_DIR/.local/share/caddy/certificates" \
        /var/lib/caddy/.local/share/caddy/certificates /root/.local/share/caddy/certificates; do
        [ -d "$CERT_ROOT" ] || continue
        while IFS= read -r CERT; do
            FOUND=$((FOUND+1)); DOMAIN=$(basename "$(dirname "$CERT")")
            if command -v openssl >/dev/null 2>&1; then
                EXP=$(openssl x509 -enddate -noout -in "$CERT" 2>/dev/null | cut -d= -f2)
            else EXP=""; fi
            echo -e "  ${GREEN}•${NC} ${BOLD}${DOMAIN}${NC}${EXP:+  到期：$EXP}"
        done < <(find "$CERT_ROOT" -type f -name '*.crt' 2>/dev/null | sort)
        [ "$FOUND" -gt 0 ] && break
    done
    [ "$FOUND" -gt 0 ] || warn "未发现已落盘证书；请运行站点诊断并查看 Caddy 服务日志"
    echo ""
    echo -e "  ${DIM}Caddy 在配置加载后申请并持续续期证书，不依赖首次访问触发。${NC}"
}

caddy_site_diagnostics() {
    local FILE ADDRESS TYPE TARGET DNS URL CODE PORTS
    print_header "Caddy 站点与入口诊断"
    echo -e "  服务：${BOLD}$(caddy_status)${NC}  版本：${BOLD}$(caddy version 2>/dev/null | awk '{print $1}')${NC}"
    if caddy_validate "$CADDYFILE"; then info "完整 Caddy 配置验证通过"; else error "Caddy 配置验证失败"; caddy_show_last_error; fi
    if command -v ss >/dev/null 2>&1; then
        PORTS=$({
            ss -H -ltnp 2>/dev/null | awk '$4 ~ /:(80|443)$/ || /caddy/ {print "tcp  " $0}'
            ss -H -lunp 2>/dev/null | awk '$4 ~ /:443$/ || /caddy/ {print "udp  " $0}'
        } | head -20)
        [ -z "$PORTS" ] || { echo -e "  ${DIM}Caddy / Web TCP+UDP 监听：${NC}"; printf '%s\n' "$PORTS" | sed 's/^/    /'; }
    fi
    while IFS= read -r FILE; do
        ADDRESS=$(caddy_site_meta "$FILE" Address); TYPE=$(caddy_site_meta "$FILE" Type); TARGET=$(caddy_site_meta "$FILE" Target)
        echo ""; echo -e "  ${BOLD}${ADDRESS}${NC}  ${DIM}${TYPE} → ${TARGET}${NC}"
        if caddy_site_address_parse "$ADDRESS" && [ "$CADDY_SITE_DOMAIN" = true ]; then
            DNS=$(caddy_domain_addresses "$CADDY_SITE_HOST" 2>/dev/null || true)
            # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
            [ -n "$DNS" ] && echo -e "    DNS：${DIM}$(tr '\n' ' ' <<< "$DNS")${NC}" || warn "${CADDY_SITE_HOST} 无 DNS 结果"
        fi
        if caddy_local_health "$ADDRESS"; then info "本机 Caddy 入口可响应"; else error "本机 Caddy 入口无响应"; fi
        if command -v curl >/dev/null 2>&1; then
            if [[ "$ADDRESS" == http://* || "$ADDRESS" == https://* ]]; then URL="$ADDRESS"; else URL="https://$ADDRESS"; fi
            CODE=$(curl -sS -o /dev/null -w '%{http_code}' --connect-timeout 4 --max-time 10 "$URL" 2>/dev/null || true)
            # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
            [[ "$CODE" =~ ^[1-5][0-9][0-9]$ ]] \
                && echo -e "    公网 HTTP：${BOLD}${CODE}${NC}" \
                || warn "公网 HTTPS/HTTP 暂不可验证"
        fi
    done < <(caddy_managed_site_files)
    echo ""; warn "本机检查无法判断云厂商安全组；公网失败时请同时检查安全组、DNS/CDN 和后端。"
}

caddy_show_log_file() {
    local FILE="$1" CH
    [ -f "$FILE" ] || { warn "日志文件不存在"; return; }
    echo -e "  ${DIM}${FILE}${NC}"
    if command -v jq >/dev/null 2>&1; then
        tail -n 40 "$FILE" 2>/dev/null | jq -r '[(.ts // ""|tostring), (.request.method // ""), (.request.uri // ""), (.status // ""|tostring)] | @tsv' 2>/dev/null \
            || tail -n 40 "$FILE"
    else
        tail -n 40 "$FILE"
    fi
    menu_item "1" "实时跟踪（Ctrl+C 返回）"
    menu_item "0" "返回" "$RED"
    read -rp "$(ui_prompt '选择操作: ')" CH
    [ "$CH" = 1 ] || return 0
    trap 'echo ""; quench_restore_signal_traps' INT
    tail -f "$FILE"
    quench_restore_signal_traps
}

caddy_view_logs() {
    local FILE CH INDEX=0
    local FILES=()
    print_header "Caddy 日志"
    for FILE in "$CADDY_LOG_DIR"/*.access.log; do [ -f "$FILE" ] && FILES+=("$FILE"); done
    for FILE in "${FILES[@]}"; do INDEX=$((INDEX+1)); printf '  %2d) %s\n' "$INDEX" "$(basename "$FILE")"; done
    systemd_available && printf '   j) Caddy 服务日志（journalctl）\n'
    read -rp "  选择日志 [编号/j，回车返回]: " CH
    [ -n "$CH" ] || return 0
    if [[ "$CH" =~ ^[0-9]+$ ]] && [ "$CH" -ge 1 ] && [ "$CH" -le "${#FILES[@]}" ]; then
        caddy_show_log_file "${FILES[$((CH-1))]}"
    elif [[ "$CH" =~ ^[jJ]$ ]] && systemd_available; then
        journalctl -u caddy -n 100 --no-pager 2>/dev/null
    else
        warn "无效选项"
    fi
}

caddy_reload_config() {
    print_header "验证并重载 Caddy"
    if ! caddy_validate "$CADDYFILE"; then
        error "Caddy 配置验证失败"; caddy_show_last_error; return 1
    fi
    if caddy_reload_or_start; then
        info "Caddy 配置已验证并无中断应用 ✓"
        audit_action "验证并重载 Caddy 配置" SUCCESS
    else
        error "Caddy 配置应用失败"
        return 1
    fi
}

# 统一写入入口：回滚快照包含 etc/caddy，一笔未确认的 DNS/SSH 变更到期回滚时会把这里的
# 修改覆盖回去；Caddy 自己的锁只防 Caddy 内部并发，防不了这个。见 txn_write_begin。
caddy_edit_raw() {
    local RC
    txn_write_begin "编辑 Caddyfile" || return 1
    caddy_edit_raw_locked
    RC=$?
    txn_write_end
    return "$RC"
}

caddy_edit_raw_locked() {
    local BACKUP WAS_ACTIVE=false APPLY_FAILED=false
    print_header "高级：编辑 Caddy 主配置"
    warn "Quench 管理的站点位于 ${CADDY_SITES_DIR}；此入口编辑主 Caddyfile。"
    ui_continue
    caddy_lock_acquire || return 1
    BACKUP=$(mktemp "$CADDY_STATE_DIR/Caddyfile-edit.XXXXXX") || { caddy_lock_release; return 1; }
    cp -p "$CADDYFILE" "$BACKUP" || { rm -f "$BACKUP"; caddy_lock_release; return 1; }
    caddy_service_active && WAS_ACTIVE=true
    caddy_backup_before_change raw_edit
    open_editor "$CADDYFILE" || APPLY_FAILED=true
    [ "$APPLY_FAILED" = true ] || caddy_import_markers_valid || APPLY_FAILED=true
    if [ "$APPLY_FAILED" = false ] && [ "$(caddy_managed_site_count)" -gt 0 ]; then
        caddy_import_present || APPLY_FAILED=true
    fi
    [ "$APPLY_FAILED" = true ] || caddy_validate "$CADDYFILE" || APPLY_FAILED=true
    [ "$APPLY_FAILED" = true ] || caddy_reload_or_start || APPLY_FAILED=true
    if [ "$APPLY_FAILED" = true ]; then
        cp -p "$BACKUP" "$CADDYFILE"
        if [ "$WAS_ACTIVE" = true ]; then
            caddy_reload_active >/dev/null 2>&1 || true
        else
            caddy_service_stop >/dev/null 2>&1 || true
        fi
        rm -f "$BACKUP"; caddy_lock_release
        error "编辑结果未通过完整验证，已恢复原 Caddyfile"
        caddy_show_last_error
        return 1
    fi
    rm -f "$BACKUP"; caddy_lock_release
    audit_action "高级编辑 Caddy 主配置" SUCCESS
    info "Caddy 主配置已验证并应用 ✓"
}

caddy_config_backup() {
    config_backup_create caddy_manual
}

caddy_uninstall() {
    local METHOD BIN
    print_header "卸载 Caddy"
    METHOD=$(caddy_detect_install_method); BIN=$(command -v caddy 2>/dev/null || true)
    [ "$(caddy_status)" != unmanaged ] || {
        error "检测到不受服务管理的 Caddy 进程；请先确认并停止该进程，再卸载"
        return 1
    }
    [ "$METHOD" != external ] || {
        error "当前 Caddy 是外部/自定义构建，Quench 不会自动删除"
        return 1
    }
    confirm_change_preview "卸载 Caddy" \
        "停止并禁用 Caddy 服务" "保留 $CADDY_CONFIG_DIR" \
        "保留证书数据 $CADDY_DATA_DIR 和访问日志 $CADDY_LOG_DIR" || return 0
    caddy_service_stop >/dev/null 2>&1 || true
    caddy_service_disable >/dev/null 2>&1 || true
    case "$METHOD" in
        package)
            if command -v opkg >/dev/null 2>&1; then
                opkg remove caddy || { error "软件包卸载失败"; return 1; }
            elif command -v pacman >/dev/null 2>&1; then
                pacman -R --noconfirm caddy || { error "软件包卸载失败"; return 1; }
            else
                pkg_remove caddy || { error "软件包卸载失败"; return 1; }
            fi
            ;;
        binary)
            [ "$BIN" = /usr/local/bin/caddy ] || { error "二进制路径异常，拒绝删除：$BIN"; return 1; }
            rm -f /usr/local/bin/caddy
            if [ -f "$CADDY_SERVICE_FILE" ] && grep -Fqx '# Managed by Quench: Caddy service' "$CADDY_SERVICE_FILE"; then
                rm -f "$CADDY_SERVICE_FILE"; svc_daemon_reload
            fi
            ;;
        *) error "无法确认 Caddy 安装来源"; return 1 ;;
    esac
    rm -f "$CADDY_INSTALL_METHOD_FILE"
    audit_action "卸载 Caddy（保留配置、证书与日志）" SUCCESS
    info "Caddy 已卸载；配置、证书数据和日志均已保留 ✓"
}

caddy_menu() {
    local STATUS COLOR VERSION TOTAL MANAGED CH
    while true; do
        STATUS=$(caddy_status)
        case "$STATUS" in running) COLOR="$GREEN" ;; stopped|unmanaged) COLOR="$YELLOW" ;; *) COLOR="$RED" ;; esac
        print_header "Caddy 轻量网站入口管理"
        if [ "$STATUS" = not_installed ]; then
            echo -e "  状态：${COLOR}${BOLD}未安装${NC}"
            echo -e "  ${DIM}用于静态站、反向代理、重定向和接入现有 PHP-FPM；不管理数据库与应用数据。${NC}"
            menu_div
            menu_item "1" "安装 Caddy"
            menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
            read -rp "$(ui_prompt '选择操作 [0-1]: ')" CH
            case "$CH" in 1) caddy_install; ui_pause ;; 0) return ;; 00) exit 0 ;; *) warn "无效选项" ;; esac
            continue
        fi
        VERSION=$(caddy version 2>/dev/null | awk '{print $1}')
        TOTAL=$(caddy_site_count); MANAGED=$(caddy_managed_site_count)
        echo -e "  服务：${COLOR}${BOLD}${STATUS}${NC}  版本：${BOLD}${VERSION:-未知}${NC}"
        echo -e "  站点：${BOLD}${TOTAL}${NC}  Quench 管理：${BOLD}${MANAGED}${NC}"
        menu_div
        menu_pair "1" "查看所有站点" "2" "添加反向代理"
        menu_pair "3" "添加静态网站" "4" "添加永久重定向"
        menu_pair "5" "接入 PHP-FPM" "6" "删除管理站点"
        menu_pair "7" "站点与入口诊断" "8" "访问/服务日志"
        menu_pair "9" "证书状态" "r" "验证并重载"
        menu_pair "e" "高级编辑主配置" "b" "备份 Caddy 配置"
        if [ "$STATUS" = running ]; then
            menu_pair "t" "停止服务" "u" "安全更新 Caddy" "$YELLOW" "$CYAN"
        else
            menu_pair "t" "启动服务" "u" "安全更新 Caddy" "$GREEN" "$CYAN"
        fi
        menu_pair "d" "卸载（保留数据）" "0" "返回主菜单" "$YELLOW" "$RED"
        menu_item "00" "退出脚本" "$RED"
        menu_div
        read -rp "$(ui_prompt '选择操作: ')" CH
        case "$CH" in
            1) caddy_list_sites ;;
            2) caddy_add_proxy ;;
            3) caddy_add_static ;;
            4) caddy_add_redirect ;;
            5) caddy_add_php ;;
            6) caddy_delete_site ;;
            7) caddy_site_diagnostics ;;
            8) caddy_view_logs ;;
            9) caddy_ssl_status ;;
            r|R) caddy_reload_config ;;
            e|E) caddy_edit_raw ;;
            b|B) caddy_config_backup ;;
            t|T)
                if [ "$STATUS" = running ]; then
                    caddy_service_stop && info "Caddy 已停止"
                elif [ "$STATUS" = unmanaged ]; then
                    error "检测到不受服务管理的 Caddy 进程；请先人工确认该进程来源"
                else
                    caddy_service_start && caddy_wait_running && info "Caddy 已启动"
                fi
                ;;
            u|U) caddy_install update ;;
            d|D) caddy_uninstall ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac
        ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  时间、时区与 NTP 诊断修复模块
# ══════════════════════════════════════════════════════════

ts_current_timezone() {
    local ZONE="" TARGET=""
    if systemd_available && command -v timedatectl >/dev/null 2>&1; then
        ZONE=$(timedatectl show --property=Timezone --value 2>/dev/null || true)
    fi
    if [ -z "$ZONE" ] && [ -s /etc/timezone ]; then
        ZONE=$(awk 'NF {print; exit}' /etc/timezone 2>/dev/null || true)
    fi
    if [ -z "$ZONE" ] && [ -L /etc/localtime ]; then
        TARGET=$(readlink -f /etc/localtime 2>/dev/null || readlink /etc/localtime 2>/dev/null || true)
        case "$TARGET" in */zoneinfo/*) ZONE=${TARGET#*/zoneinfo/} ;; esac
    fi
    printf '%s\n' "${ZONE:-$(date '+%Z' 2>/dev/null || echo 未知)}"
}

ts_timezone_syntax_valid() {
    local ZONE="$1"
    case "$ZONE" in
        UTC|Etc/UTC) return 0 ;;
        ""|/*|*..*|*//*|*[!A-Za-z0-9_+./-]*) return 1 ;;
    esac
    printf '%s\n' "$ZONE" | grep -qE '^[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)*$'
}

ts_timezone_valid() {
    local ZONE="$1" BASE="" TARGET=""
    ts_timezone_syntax_valid "$ZONE" || return 1
    if systemd_available && command -v timedatectl >/dev/null 2>&1 \
        && timedatectl list-timezones 2>/dev/null | grep -Fxq -- "$ZONE"; then
        return 0
    fi
    [ -e "/usr/share/zoneinfo/${ZONE}" ] || return 1
    BASE=$(readlink -f /usr/share/zoneinfo 2>/dev/null || printf '/usr/share/zoneinfo')
    TARGET=$(readlink -f "/usr/share/zoneinfo/${ZONE}" 2>/dev/null || true)
    [ -n "$TARGET" ] || return 1
    case "$TARGET" in "$BASE"/*) return 0 ;; *) return 1 ;; esac
}

ts_timesyncd_available() {
    systemd_available || return 1
    command -v timedatectl >/dev/null 2>&1 || return 1
    systemctl list-unit-files --no-legend 2>/dev/null \
        | awk '$1 == "systemd-timesyncd.service" {found=1} END {exit !found}'
}

ts_timesyncd_active() {
    systemd_available && systemctl is-active --quiet systemd-timesyncd 2>/dev/null
}

ts_chrony_service() {
    local SERVICE=""
    for SERVICE in chrony chronyd; do
        svc_is_active "$SERVICE" 2>/dev/null && { printf '%s\n' "$SERVICE"; return 0; }
    done
    if systemd_available; then
        for SERVICE in chrony chronyd; do
            systemctl list-unit-files --no-legend 2>/dev/null \
                | awk -v unit="${SERVICE}.service" '$1 == unit {found=1} END {exit !found}' \
                && { printf '%s\n' "$SERVICE"; return 0; }
        done
    fi
    for SERVICE in chrony chronyd; do
        [ -x "/etc/init.d/${SERVICE}" ] && { printf '%s\n' "$SERVICE"; return 0; }
    done
    command -v chronyd >/dev/null 2>&1 || command -v chronyc >/dev/null 2>&1 || return 1
    if [ -f /etc/debian_version ]; then printf 'chrony\n'; else printf 'chronyd\n'; fi
}

ts_chrony_active() {
    svc_is_active chrony 2>/dev/null || svc_is_active chronyd 2>/dev/null
}

ts_external_ntp_service() {
    local SERVICE=""
    for SERVICE in ntp ntpd openntpd; do
        svc_is_active "$SERVICE" 2>/dev/null && { printf '%s\n' "$SERVICE"; return 0; }
    done
    return 1
}

ts_backend_detect() {
    local TIMESYNCD=0 CHRONY=0 EXTERNAL=""
    ts_timesyncd_active && TIMESYNCD=1
    ts_chrony_active && CHRONY=1
    EXTERNAL=$(ts_external_ntp_service 2>/dev/null || true)
    if [ $((TIMESYNCD + CHRONY)) -gt 1 ] \
        || { [ -n "$EXTERNAL" ] && [ $((TIMESYNCD + CHRONY)) -gt 0 ]; }; then
        printf 'conflict\n'
    elif [ "$CHRONY" -eq 1 ]; then
        printf 'chrony\n'
    elif [ "$TIMESYNCD" -eq 1 ]; then
        printf 'timesyncd\n'
    elif [ -n "$EXTERNAL" ]; then
        printf 'external:%s\n' "$EXTERNAL"
    else
        printf 'none\n'
    fi
}

ts_ntp_synchronized() {
    local BACKEND="${1:-$(ts_backend_detect)}" TRACKING=""
    case "$BACKEND" in
        timesyncd)
            timedatectl show --property=NTPSynchronized --value 2>/dev/null | grep -qx yes
            ;;
        chrony)
            TRACKING=$(LC_ALL=C chronyc tracking 2>/dev/null || true)
            printf '%s\n' "$TRACKING" | awk -F: '
                /Stratum/ {gsub(/[[:space:]]/, "", $2); if ($2 ~ /^[1-9][0-9]*$/) stratum=1}
                /Leap status/ {gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); if ($2 == "Normal") leap=1}
                END {exit !(stratum && leap)}
            '
            ;;
        external:*)
            if command -v timedatectl >/dev/null 2>&1 \
                && timedatectl show --property=NTPSynchronized --value 2>/dev/null | grep -qx yes; then
                return 0
            fi
            command -v ntpq >/dev/null 2>&1 && ntpq -pn 2>/dev/null | grep -q '^\*'
            ;;
        *) return 1 ;;
    esac
}

ts_backend_label() {
    case "$1" in
        timesyncd) printf 'systemd-timesyncd' ;;
        chrony) printf 'chrony' ;;
        conflict) printf '冲突：多个校时服务同时运行' ;;
        external:*) printf '外部 NTP（%s）' "${1#external:}" ;;
        *) printf '未检测到运行中的校时服务' ;;
    esac
}

ts_time_health_inline() {
    local BACKEND="" LABEL=""
    BACKEND=$(ts_backend_detect)
    LABEL=$(ts_backend_label "$BACKEND")
    echo -e "  时区：${BOLD}$(ts_current_timezone)${NC}  本地：$(date '+%Y-%m-%d %H:%M:%S %Z %z')"
    echo -e "  UTC ：$(date -u '+%Y-%m-%d %H:%M:%S UTC')  后端：${BOLD}${LABEL}${NC}"
    if [ "$BACKEND" = conflict ]; then
        warn "存在多个活动校时服务；请进入时间模块选择保留一个"
        return 1
    fi
    if ts_ntp_synchronized "$BACKEND"; then
        info "系统时间已由 $(ts_backend_label "$BACKEND") 同步"
        return 0
    fi
    warn "系统时间尚未确认同步"
    return 1
}

ts_diagnostics() {
    local BACKEND="" SERVICE=""
    print_header "时间与 NTP 诊断"
    BACKEND=$(ts_backend_detect)
    ts_time_health_inline || true
    echo ""
    case "$BACKEND" in
        timesyncd)
            echo -e "  ${BOLD}timesyncd 状态${NC}"
            timedatectl timesync-status --no-pager 2>/dev/null | sed 's/^/  /' \
                || timedatectl show-timesync --no-pager 2>/dev/null | sed 's/^/  /' \
                || warn "当前 systemd 版本不提供详细 timesync 状态"
            ;;
        chrony)
            echo -e "  ${BOLD}chrony 状态${NC}"
            LC_ALL=C chronyc tracking 2>/dev/null \
                | grep -E 'Reference ID|Stratum|Ref time|System time|Last offset|Root delay|Root dispersion|Leap status' \
                | sed 's/^/  /' || warn "无法读取 chrony tracking"
            echo ""
            LC_ALL=C chronyc sources -n 2>/dev/null | sed -n '1,15p' | sed 's/^/  /' || true
            ;;
        conflict)
            ts_timesyncd_active && echo "  systemd-timesyncd：运行中" || echo "  systemd-timesyncd：已停止"
            SERVICE=$(ts_chrony_service 2>/dev/null || true)
            if [ -n "$SERVICE" ] && ts_chrony_active; then
                echo "  chrony：运行中（${SERVICE}）"
            else
                echo "  chrony：已停止"
            fi
            ;;
        external:*)
            warn "检测到 ${BACKEND#external:}；Quench 只诊断，不接管外部 NTP 配置"
            ;;
        none)
            warn '没有运行中的 NTP 客户端，可选择「开启或修复自动同步」'
            ;;
    esac
    if command -v systemd-detect-virt >/dev/null 2>&1 \
        && systemd-detect-virt --container >/dev/null 2>&1; then
        warn "当前位于容器中；系统时间通常由宿主机控制，容器可能没有改时权限"
    fi
    audit_action "执行时间与NTP诊断：${BACKEND}" SUCCESS
}

ts_ntp_disable_chrony() {
    local SERVICE=""
    SERVICE=$(ts_chrony_service 2>/dev/null || true)
    [ -n "$SERVICE" ] || return 0
    svc_stop "$SERVICE" >/dev/null 2>&1 || return 1
    svc_disable "$SERVICE" >/dev/null 2>&1 || true
}

ts_ntp_disable_timesyncd() {
    systemd_available || return 0
    systemctl disable --now systemd-timesyncd >/dev/null 2>&1
}

ts_resolve_ntp_conflict() {
    local CHOICE="" EXTERNAL=""
    print_header "处理时间同步服务冲突"
    warn "多个服务同时调整系统时钟会造成状态误判和相互干扰"
    EXTERNAL=$(ts_external_ntp_service 2>/dev/null || true)
    if [ -n "$EXTERNAL" ]; then
        warn "检测到外部 NTP 服务 ${EXTERNAL}；Quench 不会停止或覆盖它"
        menu_item "1" "保留 ${EXTERNAL}，停止 chrony / systemd-timesyncd"
        menu_item "0" "取消" "$RED"
        echo ""
        read -rp "$(ui_prompt '选择处理方式 [0-1]: ')" CHOICE
        case "$CHOICE" in
            1)
                ts_ntp_disable_timesyncd || { error "无法停止 systemd-timesyncd"; return 1; }
                ts_ntp_disable_chrony || { error "无法停止 chrony"; return 1; }
                audit_action "解决NTP后端冲突，保留外部服务${EXTERNAL}" SUCCESS
                return 0
                ;;
            *) warn "已取消，未修改服务"; return 1 ;;
        esac
    fi
    menu_pair "1" "保留 chrony" "2" "保留 systemd-timesyncd"
    menu_item "0" "取消" "$RED"
    echo ""
    read -rp "$(ui_prompt '选择保留的后端 [0-2]: ')" CHOICE
    case "$CHOICE" in
        1)
            ts_chrony_service >/dev/null 2>&1 || { error "chrony 不可用"; return 1; }
            ts_ntp_disable_timesyncd || { error "无法停止 systemd-timesyncd"; return 1; }
            ;;
        2)
            ts_timesyncd_available || { error "systemd-timesyncd 不可用"; return 1; }
            ts_ntp_disable_chrony || { error "无法停止 chrony"; return 1; }
            ;;
        *) warn "已取消，未修改服务"; return 1 ;;
    esac
    audit_action "解决NTP后端冲突，选择${CHOICE}" SUCCESS
}

ts_wait_synchronized() {
    local BACKEND="$1" REMAINING=15
    while [ "$REMAINING" -gt 0 ]; do
        ts_ntp_synchronized "$BACKEND" && return 0
        sleep 2
        REMAINING=$((REMAINING - 1))
    done
    return 1
}

ts_ntp_request_backend() {
    local BACKEND="$1" SERVICE=""
    case "$BACKEND" in
        timesyncd)
            timedatectl set-ntp true >/dev/null 2>&1 || return 1
            systemctl restart systemd-timesyncd >/dev/null 2>&1 || return 1
            ;;
        chrony)
            SERVICE=$(ts_chrony_service 2>/dev/null || true)
            [ -n "$SERVICE" ] || return 1
            svc_start "$SERVICE" >/dev/null 2>&1 || return 1
            chronyc online >/dev/null 2>&1 || true
            chronyc burst 4/4 >/dev/null 2>&1 || true
            ;;
        *) return 1 ;;
    esac
    ts_wait_synchronized "$BACKEND"
}

ts_ntp_repair() {
    print_header "开启或修复自动时间同步"
    local BACKEND="" SERVICE="" ANSWER=""
    BACKEND=$(ts_backend_detect)
    if [ "$BACKEND" = conflict ]; then
        ts_resolve_ntp_conflict || return 1
        BACKEND=$(ts_backend_detect)
    fi
    case "$BACKEND" in
        external:*)
            warn "${BACKEND#external:} 正在管理系统时间；Quench 不会覆盖外部 NTP 后端"
            if ts_ntp_synchronized "$BACKEND"; then
                info "外部 NTP 已同步"
                return 0
            else
                warn "外部 NTP 尚未确认同步"
                return 1
            fi
            ;;
        chrony)
            SERVICE=$(ts_chrony_service) || return 1
            svc_enable "$SERVICE" >/dev/null 2>&1 || true
            svc_start "$SERVICE" >/dev/null 2>&1 || { error "chrony 启动失败"; return 1; }
            ;;
        timesyncd)
            timedatectl set-ntp true >/dev/null 2>&1 || { error "无法启用 systemd-timesyncd"; return 1; }
            systemctl enable systemd-timesyncd >/dev/null 2>&1 || true
            systemctl restart systemd-timesyncd >/dev/null 2>&1 || { error "systemd-timesyncd 启动失败"; return 1; }
            ;;
        none)
            SERVICE=$(ts_chrony_service 2>/dev/null || true)
            if [ -n "$SERVICE" ]; then
                svc_enable "$SERVICE" >/dev/null 2>&1 || true
                svc_start "$SERVICE" >/dev/null 2>&1 || { error "chrony 启动失败"; return 1; }
                BACKEND=chrony
            elif ts_timesyncd_available; then
                timedatectl set-ntp true >/dev/null 2>&1 || { error "无法启用 systemd-timesyncd"; return 1; }
                systemctl enable systemd-timesyncd >/dev/null 2>&1 || true
                systemctl restart systemd-timesyncd >/dev/null 2>&1 || { error "systemd-timesyncd 启动失败"; return 1; }
                BACKEND=timesyncd
            else
                ui_read_yes_no ANSWER "  未找到可用时间服务，是否安装 chrony？(Y/n，默认Y): " y || return 1
                ANSWER=${ANSWER:-y}
                echo "$ANSWER" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
                pkg_install chrony || { error "chrony 安装失败"; return 1; }
                SERVICE=$(ts_chrony_service 2>/dev/null || true)
                [ -n "$SERVICE" ] || { error "安装后仍未识别 chrony 服务"; return 1; }
                svc_enable "$SERVICE" >/dev/null 2>&1 || true
                svc_start "$SERVICE" >/dev/null 2>&1 || { error "chrony 启动失败"; return 1; }
                BACKEND=chrony
            fi
            ;;
    esac
    info "已启用单一时间同步后端：$(ts_backend_label "$BACKEND")"
    if ts_ntp_request_backend "$BACKEND"; then
        info "自动时间同步已生效 ✓"
        audit_action "启用并验证时间同步后端：${BACKEND}" SUCCESS
    else
        warn "服务已启动，但 30 秒内尚未确认同步；请运行时间诊断检查网络和来源"
        audit_action "时间同步后端已启动但未确认同步：${BACKEND}" FAILED
        return 1
    fi
}

ts_request_sync() {
    print_header "立即请求 NTP 同步"
    local BACKEND=""
    BACKEND=$(ts_backend_detect)
    case "$BACKEND" in
        conflict) error '存在多个活动校时服务，请先执行「开启或修复自动同步」'; return 1 ;;
        none) error "没有运行中的 NTP 后端，请先开启自动同步"; return 1 ;;
        external:*) error "${BACKEND#external:} 不由 Quench 管理，请使用其原生工具请求同步"; return 1 ;;
    esac
    info "正在请求 $(ts_backend_label "$BACKEND") 获取新样本；小偏差由服务平滑校正"
    if ts_ntp_request_backend "$BACKEND"; then
        info "时间同步已确认 ✓"
        info "当前时间：$(date '+%Y-%m-%d %H:%M:%S %Z %z')"
        audit_action "立即请求NTP同步：${BACKEND}" SUCCESS
    else
        error "30 秒内未确认同步，请运行诊断检查 UDP/123、DNS 和服务日志"
        audit_action "立即请求NTP同步失败：${BACKEND}" FAILED
        return 1
    fi
}

ts_set_timezone() {
    local ZONE="$1" BEFORE="" AFTER="" ANSWER=""
    ts_timezone_syntax_valid "$ZONE" || { error "时区名称格式无效"; return 1; }
    if ! ts_timezone_valid "$ZONE"; then
        warn "系统缺少时区 ${ZONE}，可能尚未安装 tzdata"
        ui_read_yes_no ANSWER "  是否安装 tzdata 后重试？(Y/n，默认Y): " y || return 1
        ANSWER=${ANSWER:-y}
        echo "$ANSWER" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
        pkg_install tzdata || { error "tzdata 安装失败"; return 1; }
        ts_timezone_valid "$ZONE" || { error "时区 ${ZONE} 不存在"; return 1; }
    fi
    BEFORE=$(ts_current_timezone)
    if systemd_available && command -v timedatectl >/dev/null 2>&1; then
        timedatectl set-timezone "$ZONE" >/dev/null 2>&1 || { error "timedatectl 设置时区失败"; return 1; }
    else
        ln -sfn "/usr/share/zoneinfo/${ZONE}" /etc/localtime || { error "更新 /etc/localtime 失败"; return 1; }
        printf '%s\n' "$ZONE" > /etc/timezone || { error "写入 /etc/timezone 失败"; return 1; }
    fi
    AFTER=$(ts_current_timezone)
    [ "$AFTER" = "$ZONE" ] || { error "时区回读不一致：期望 ${ZONE}，实际 ${AFTER}"; return 1; }
    info "时区已从 ${BEFORE} 设置为 ${ZONE} ✓"
    info "当前时间：$(date '+%Y-%m-%d %H:%M:%S %Z %z')"
    audit_action "设置时区：${BEFORE}→${ZONE}" SUCCESS
}

ts_set_custom_timezone() {
    print_header "设置 IANA 时区"
    local ZONE=""
    echo -e "  ${DIM}示例：Asia/Tokyo、America/New_York、Europe/London${NC}"
    echo -e "  ${DIM}城市时区会自动遵循当地夏令时规则，不按固定 UTC 偏移描述。${NC}"
    echo ""
    read -rp "  输入时区名称（直接回车取消）: " ZONE
    [ -n "$ZONE" ] || { warn "已取消"; return; }
    ts_set_timezone "$ZONE"
}

ts_https_date_epoch() {
    local HTTP_DATE="$1" WEEKDAY DAY MONTH YEAR CLOCK ZONE EXTRA MONTH_NUM DAY_NUM ISO EPOCH
    read -r WEEKDAY DAY MONTH YEAR CLOCK ZONE EXTRA <<< "$HTTP_DATE"
    [ -n "$WEEKDAY" ] && [ -z "$EXTRA" ] || return 1
    case "$DAY" in ''|*[!0-9]*) return 1 ;; esac
    case "$YEAR" in ''|*[!0-9]*) return 1 ;; esac
    [ "${#DAY}" -le 2 ] && [ "${#YEAR}" -eq 4 ] || return 1
    [ "$(printf '%s' "$ZONE" | tr '[:lower:]' '[:upper:]')" = GMT ] || return 1
    printf '%s\n' "$CLOCK" | grep -qE '^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$' || return 1
    case "$MONTH" in
        Jan) MONTH_NUM=1 ;; Feb) MONTH_NUM=2 ;; Mar) MONTH_NUM=3 ;; Apr) MONTH_NUM=4 ;;
        May) MONTH_NUM=5 ;; Jun) MONTH_NUM=6 ;; Jul) MONTH_NUM=7 ;; Aug) MONTH_NUM=8 ;;
        Sep) MONTH_NUM=9 ;; Oct) MONTH_NUM=10 ;; Nov) MONTH_NUM=11 ;; Dec) MONTH_NUM=12 ;;
        *) return 1 ;;
    esac
    DAY_NUM=$((10#$DAY)); [ "$DAY_NUM" -ge 1 ] && [ "$DAY_NUM" -le 31 ] || return 1
    printf -v ISO '%04d-%02d-%02d %s' "$YEAR" "$MONTH_NUM" "$DAY_NUM" "$CLOCK"
    EPOCH=$(date -u -d "$ISO" '+%s' 2>/dev/null || true)
    if ! printf '%s\n' "$EPOCH" | grep -qE '^[0-9]+$' && command -v python3 >/dev/null 2>&1; then
        EPOCH=$(python3 - "$ISO" <<'PYEOF'
from datetime import datetime, timezone
import sys
try:
    parsed = datetime.strptime(sys.argv[1], "%Y-%m-%d %H:%M:%S").replace(tzinfo=timezone.utc)
except ValueError:
    raise SystemExit(1)
print(int(parsed.timestamp()))
PYEOF
        ) || return 1
    fi
    printf '%s\n' "$EPOCH" | grep -qE '^[0-9]+$' || return 1
    printf '%s\n' "$EPOCH"
}

ts_epoch_utc() {
    local EPOCH="$1" RESULT=""
    printf '%s\n' "$EPOCH" | grep -qE '^[0-9]+$' || return 1
    RESULT=$(date -u -d "@$EPOCH" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || true)
    if [ -z "$RESULT" ] && command -v python3 >/dev/null 2>&1; then
        RESULT=$(python3 - "$EPOCH" <<'PYEOF'
from datetime import datetime, timezone
import sys
print(datetime.fromtimestamp(int(sys.argv[1]), timezone.utc).strftime("%Y-%m-%d %H:%M:%S"))
PYEOF
        ) || return 1
    fi
    [ -n "$RESULT" ] || return 1
    printf '%s\n' "$RESULT"
}

ts_https_fetch_epoch() {
    local URL="$1" HEADERS="" HTTP_DATE=""
    HEADERS=$(curl --proto '=https' -sS -I --connect-timeout 5 --max-time 8 \
        -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' "$URL" 2>/dev/null) || return 1
    HTTP_DATE=$(printf '%s\n' "$HEADERS" | awk '
        tolower($0) ~ /^date:[[:space:]]/ {
            sub(/^[^:]*:[[:space:]]*/, ""); sub(/\r$/, ""); value=$0
        }
        END {if (value != "") print value}
    ')
    [ -n "$HTTP_DATE" ] || return 1
    ts_https_date_epoch "$HTTP_DATE"
}

ts_https_consensus() {
    local MAX_SKEW="${TS_HTTPS_MAX_SKEW:-10}" VALUE I J COUNT BEST_START=0 BEST_COUNT=0
    local FIRST LAST MID TARGET SPREAD SORTED_VALUE=""
    local VALUES=() SORTED_VALUES=()
    case "$MAX_SKEW" in ''|*[!0-9]*) MAX_SKEW=10 ;; esac
    [ "$MAX_SKEW" -ge 1 ] || MAX_SKEW=10
    for VALUE in "$@"; do
        printf '%s\n' "$VALUE" | grep -qE '^[0-9]+$' && VALUES+=("$VALUE")
    done
    [ "${#VALUES[@]}" -ge 2 ] || return 1
    while IFS= read -r SORTED_VALUE; do SORTED_VALUES+=("$SORTED_VALUE"); done \
        < <(printf '%s\n' "${VALUES[@]}" | sort -n)
    VALUES=("${SORTED_VALUES[@]}")
    for ((I=0; I<${#VALUES[@]}; I++)); do
        COUNT=0
        for ((J=I; J<${#VALUES[@]}; J++)); do
            [ $((VALUES[J] - VALUES[I])) -le "$MAX_SKEW" ] || break
            COUNT=$((COUNT + 1))
        done
        if [ "$COUNT" -gt "$BEST_COUNT" ]; then BEST_START=$I; BEST_COUNT=$COUNT; fi
    done
    [ "$BEST_COUNT" -ge 2 ] || return 1
    FIRST=${VALUES[BEST_START]}; LAST=${VALUES[$((BEST_START + BEST_COUNT - 1))]}
    MID=$((BEST_START + BEST_COUNT / 2))
    if [ $((BEST_COUNT % 2)) -eq 0 ]; then TARGET=$(( (VALUES[MID - 1] + VALUES[MID]) / 2 ))
    else TARGET=${VALUES[MID]}; fi
    SPREAD=$((LAST - FIRST))
    printf '%s %s %s\n' "$TARGET" "$BEST_COUNT" "$SPREAD"
}

ts_pause_backend() {
    local BACKEND="$1" SERVICE=""
    case "$BACKEND" in
        none) printf 'none\n' ;;
        timesyncd)
            systemctl stop systemd-timesyncd >/dev/null 2>&1 || return 1
            printf 'timesyncd\n'
            ;;
        chrony)
            SERVICE=$(ts_chrony_service 2>/dev/null || true)
            [ -n "$SERVICE" ] && svc_stop "$SERVICE" >/dev/null 2>&1 || return 1
            printf 'chrony:%s\n' "$SERVICE"
            ;;
        *) return 1 ;;
    esac
}

ts_resume_backend() {
    case "$1" in
        none|"") return 0 ;;
        timesyncd) systemctl start systemd-timesyncd >/dev/null 2>&1 ;;
        chrony:*) svc_start "${1#chrony:}" >/dev/null 2>&1 ;;
        *) return 1 ;;
    esac
}

ts_sync_https() {
    print_header "HTTPS 应急粗校时"
    local SOURCE LABEL URL EPOCH LOCAL_SAMPLE REFERENCE_LOCAL CONSENSUS COUNT SPREAD
    local TARGET_UTC BEFORE AFTER DRIFT ABS_DRIFT I BACKEND PAUSE_TOKEN="" CONFIRM="" RESUME_OK=1
    local SOURCES=(
        'Cloudflare|https://www.cloudflare.com/'
        'Aliyun|https://www.aliyun.com/'
        'Microsoft|https://www.microsoft.com/'
        'GitHub|https://github.com/'
        'Google|https://www.google.com/generate_204'
    )
    local SAMPLE_EPOCHS=() SAMPLE_LOCALS=() ADJUSTED=()
    warn "这不是 NTP，只用于 UDP/123 不通且系统时间明显错误时进行人工应急粗校准"
    echo -e "  ${DIM}HTTPS Date 精度和路径误差有限；不会创建 timer 或 cron。${NC}"
    echo ""
    command -v curl >/dev/null 2>&1 || { error "缺少 curl"; return 1; }
    for SOURCE in "${SOURCES[@]}"; do
        LABEL=${SOURCE%%|*}; URL=${SOURCE#*|}
        if EPOCH=$(ts_https_fetch_epoch "$URL") \
            && printf '%s\n' "$EPOCH" | grep -qE '^[0-9]+$' \
            && [ "$EPOCH" -ge 1577836800 ] && [ "$EPOCH" -le 4102444799 ]; then
            LOCAL_SAMPLE=$(date '+%s')
            SAMPLE_EPOCHS+=("$EPOCH"); SAMPLE_LOCALS+=("$LOCAL_SAMPLE")
            info "${LABEL}：$(ts_epoch_utc "$EPOCH") UTC"
            [ "${#SAMPLE_EPOCHS[@]}" -ge 3 ] && break
        else
            warn "${LABEL}：无法获取有效 HTTPS 时间"
        fi
    done
    if [ "${#SAMPLE_EPOCHS[@]}" -lt 2 ]; then
        error "有效 HTTPS 时间来源不足，至少需要两个"
        warn "若系统时间偏差过大导致 TLS 验证失败，请先通过 VPS 控制台粗略校时"
        return 1
    fi
    REFERENCE_LOCAL=$(date '+%s')
    for ((I=0; I<${#SAMPLE_EPOCHS[@]}; I++)); do
        ADJUSTED+=("$((SAMPLE_EPOCHS[I] + REFERENCE_LOCAL - SAMPLE_LOCALS[I]))")
    done
    CONSENSUS=$(ts_https_consensus "${ADJUSTED[@]}") || {
        error "HTTPS 来源时间差异超过 10 秒，已拒绝修改系统时间"; return 1;
    }
    read -r EPOCH COUNT SPREAD <<< "$CONSENSUS"
    TARGET_UTC=$(ts_epoch_utc "$EPOCH") || return 1
    BEFORE=$(date '+%s'); DRIFT=$((EPOCH - BEFORE)); ABS_DRIFT=${DRIFT#-}
    menu_div
    echo -e "  共识来源：${BOLD}${COUNT}${NC} · 最大差异：${BOLD}${SPREAD} 秒${NC}"
    echo -e "  目标时间：${BOLD}${TARGET_UTC} UTC${NC}"
    echo -e "  本机偏差：${BOLD}${DRIFT} 秒${NC}"
    menu_div
    if [ "$ABS_DRIFT" -le 2 ]; then
        info "本机与 HTTPS 共识偏差不超过 2 秒，无需粗校时"
        return 0
    fi
    BACKEND=$(ts_backend_detect)
    case "$BACKEND" in
        conflict) error "存在校时服务冲突，请先修复后再执行应急校时"; return 1 ;;
        external:*) error "检测到外部 NTP ${BACKEND#external:}，Quench 不会绕过它直接改时"; return 1 ;;
    esac
    echo ""
    warn "直接调整系统时间可能影响日志、数据库、证书验证和正在运行的定时任务"
    ui_read_yes_no CONFIRM "  确认按 HTTPS 共识设置系统时间？(y/N，默认N): " n || return 1
    echo "${CONFIRM:-n}" | grep -qiE '^y(es)?$' || { warn "已取消"; return; }
    PAUSE_TOKEN=$(ts_pause_backend "$BACKEND") || { error "无法暂停当前时间同步后端"; return 1; }
    if ! date -u -s "$TARGET_UTC" >/dev/null 2>&1; then
        ts_resume_backend "$PAUSE_TOKEN" || true
        error "设置系统时间失败，当前环境可能没有 CAP_SYS_TIME"
        return 1
    fi
    AFTER=$(date '+%s'); ABS_DRIFT=$((AFTER - EPOCH)); ABS_DRIFT=${ABS_DRIFT#-}
    if ! ts_resume_backend "$PAUSE_TOKEN"; then
        warn "系统时间已设置，但原 NTP 后端恢复失败"
        RESUME_OK=0
    fi
    [ "$ABS_DRIFT" -le 5 ] || { error "设置后的回读偏差为 ${ABS_DRIFT} 秒"; return 1; }
    if [ "$RESUME_OK" -ne 1 ]; then
        audit_action "HTTPS应急粗校时完成但NTP后端恢复失败" FAILED
        return 1
    fi
    info "HTTPS 应急粗校时完成；后续应恢复标准 NTP 同步 ✓"
    audit_action "HTTPS应急粗校时，${COUNT}个来源共识，原偏差${DRIFT}秒" SUCCESS
}

timesync_menu() {
    local CH="" BACKEND=""
    while true; do
        print_header "时间、时区与 NTP"
        BACKEND=$(ts_backend_detect)
        echo -e "  当前时区：${BOLD}$(ts_current_timezone)${NC}"
        echo -e "  当前时间：${BOLD}$(date '+%Y-%m-%d %H:%M:%S')${NC}  ${DIM}$(date '+%Z %z')${NC}"
        echo -e "  同步后端：${BOLD}$(ts_backend_label "$BACKEND")${NC}"
        if ts_ntp_synchronized "$BACKEND"; then
            echo -e "  同步状态：${GREEN}${BOLD}已同步${NC}"
        else
            echo -e "  同步状态：${YELLOW}${BOLD}未确认${NC}"
        fi
        echo ""
        menu_div
        menu_item "1" "时间与 NTP 诊断"
        menu_pair "2" "开启 / 修复自动同步" "3" "立即请求 NTP 同步" "$GREEN" "$CYAN"
        menu_pair "4" "设置 UTC  ${DIM}服务器推荐${NC}" "5" "设置 Asia/Shanghai"
        menu_item "6" "设置其他 IANA 时区"
        menu_item "7" "HTTPS 应急粗校时  ${DIM}仅 UDP/123 受限且时间明显错误时${NC}" "$YELLOW"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div
        echo ""
        read -rp "$(ui_prompt '选择操作 [0-7]: ')" CH
        case "$CH" in
            1) ts_diagnostics ;;
            2) ts_ntp_repair ;;
            3) ts_request_sync ;;
            4) ts_set_timezone UTC ;;
            5) ts_set_timezone Asia/Shanghai ;;
            6) ts_set_custom_timezone ;;
            7) ts_sync_https ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac
        ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  Swap 管理模块
# ══════════════════════════════════════════════════════════

QUENCH_SWAP_FILE="${QUENCH_SWAP_FILE:-/swapfile.quench}"
QUENCH_SWAP_STATE_DIR="${QUENCH_SWAP_STATE_DIR:-$QUENCH_DATA_DIR/swap}"
QUENCH_SWAP_STATE_FILE="${QUENCH_SWAP_STATE_FILE:-$QUENCH_SWAP_STATE_DIR/managed-file}"
QUENCH_SWAP_FSTAB="${QUENCH_SWAP_FSTAB:-/etc/fstab}"
QUENCH_SWAP_SYSCTL_FILE="${QUENCH_SWAP_SYSCTL_FILE:-/etc/sysctl.d/99-quench-swap.conf}"
QUENCH_SWAP_FSTAB_BEGIN="# BEGIN QUENCH SWAP"
QUENCH_SWAP_FSTAB_END="# END QUENCH SWAP"

swap_managed_path() {
    local PATH_VALUE=""
    [ ! -r "$QUENCH_SWAP_STATE_FILE" ] || IFS= read -r PATH_VALUE < "$QUENCH_SWAP_STATE_FILE"
    case "$PATH_VALUE" in
        /*) printf '%s\n' "$PATH_VALUE" ;;
        *) printf '%s\n' "$QUENCH_SWAP_FILE" ;;
    esac
}

swap_is_active() {
    local TARGET="$1"
    swapon --show --noheadings 2>/dev/null | awk '{print $1}' | grep -qxF "$TARGET"
}

swap_show_status() {
    local TOTAL USED FREE SWAPPINESS MANAGED
    echo -e "  ${BOLD}当前 Swap 状态：${NC}"
    if swapon --show 2>/dev/null | grep -q .; then
        swapon --show --bytes 2>/dev/null | while IFS= read -r LINE; do
            echo -e "  ${CYAN}${LINE}${NC}"
        done
        TOTAL=$(free -m 2>/dev/null | awk '/^Swap/{print $2}')
        USED=$(free -m 2>/dev/null | awk '/^Swap/{print $3}')
        FREE=$(free -m 2>/dev/null | awk '/^Swap/{print $4}')
        echo ""
        echo -e "  总计：${BOLD}${TOTAL:-0}MB${NC}  已用：${BOLD}${USED:-0}MB${NC}  空闲：${BOLD}${FREE:-0}MB${NC}"
    else
        echo -e "  ${YELLOW}当前未启用 Swap${NC}"
    fi
    echo ""
    SWAPPINESS=$(cat /proc/sys/vm/swappiness 2>/dev/null || echo "未知")
    MANAGED=$(swap_managed_path)
    echo -e "  swappiness：${BOLD}${SWAPPINESS}${NC}  ${DIM}（值越高越积极换出匿名内存，范围 0–200）${NC}"
    if [ -f "$QUENCH_SWAP_STATE_FILE" ] || [ -f "$MANAGED" ]; then
        echo -e "  Quench 文件：${BOLD}${MANAGED}${NC}"
    else
        echo -e "  Quench 文件：${DIM}尚未创建；其他 Swap 不会被本模块删除${NC}"
    fi
}

swap_recommended_size_mb() {
    local MEM_MB="$1"
    if [ "$MEM_MB" -le 512 ]; then echo 1024
    elif [ "$MEM_MB" -le 2048 ]; then echo 2048
    elif [ "$MEM_MB" -le 4096 ]; then echo 4096
    else echo 4096
    fi
}

swap_fstab_render() {
    local MODE="$1" TARGET="$2" SOURCE="$3"
    awk -v begin="$QUENCH_SWAP_FSTAB_BEGIN" -v end="$QUENCH_SWAP_FSTAB_END" '
        $0 == begin {skip=1; next}
        $0 == end {skip=0; next}
        !skip {print}
    ' "$SOURCE"
    if [ "$MODE" = add ]; then
        printf '%s\n%s none swap sw 0 0\n%s\n' \
            "$QUENCH_SWAP_FSTAB_BEGIN" "$TARGET" "$QUENCH_SWAP_FSTAB_END"
    fi
}

swap_fstab_markers_valid() {
    local SOURCE="$1" BEGIN_COUNT END_COUNT ORDER
    BEGIN_COUNT=$(grep -Fxc "$QUENCH_SWAP_FSTAB_BEGIN" "$SOURCE" 2>/dev/null || true)
    END_COUNT=$(grep -Fxc "$QUENCH_SWAP_FSTAB_END" "$SOURCE" 2>/dev/null || true)
    [ "$BEGIN_COUNT" -eq "$END_COUNT" ] || return 1
    [ "$BEGIN_COUNT" -le 1 ] || return 1
    [ "$BEGIN_COUNT" -eq 0 ] && return 0
    ORDER=$(awk -v begin="$QUENCH_SWAP_FSTAB_BEGIN" -v end="$QUENCH_SWAP_FSTAB_END" '
        $0 == begin && !start {start=NR}
        $0 == end && !finish {finish=NR}
        END {if (start && finish && start < finish) print "ok"}
    ' "$SOURCE")
    [ "$ORDER" = ok ]
}

swap_fstab_apply() {
    local MODE="$1" TARGET="$2" DIR STAGE SOURCE
    DIR=$(dirname "$QUENCH_SWAP_FSTAB")
    mkdir -p "$DIR" || return 1
    STAGE=$(mktemp "$DIR/.fstab.quench.XXXXXX") || return 1
    SOURCE="$QUENCH_SWAP_FSTAB"
    if [ ! -f "$SOURCE" ]; then
        SOURCE="$STAGE.empty"
        : > "$SOURCE"
    fi
    if ! swap_fstab_markers_valid "$SOURCE"; then
        rm -f "$STAGE" "$STAGE.empty"
        error "fstab 中的 Quench Swap 边界标记不完整或重复，已拒绝修改"
        return 1
    fi
    if ! swap_fstab_render "$MODE" "$TARGET" "$SOURCE" > "$STAGE"; then
        rm -f "$STAGE" "$STAGE.empty"
        return 1
    fi
    rm -f "$STAGE.empty"
    chmod 644 "$STAGE" || { rm -f "$STAGE"; return 1; }
    if command -v findmnt >/dev/null 2>&1 \
        && ! findmnt --verify --tab-file "$STAGE" >/dev/null 2>&1; then
        rm -f "$STAGE"
        error "生成的 fstab 未通过 findmnt 校验"
        return 1
    fi
    mv "$STAGE" "$QUENCH_SWAP_FSTAB"
}

swap_state_write() {
    local TARGET="$1" STAGE
    mkdir -p "$QUENCH_SWAP_STATE_DIR" || return 1
    chmod 700 "$QUENCH_SWAP_STATE_DIR" 2>/dev/null || true
    STAGE=$(mktemp "$QUENCH_SWAP_STATE_DIR/.managed-file.XXXXXX") || return 1
    printf '%s\n' "$TARGET" > "$STAGE" || { rm -f "$STAGE"; return 1; }
    chmod 600 "$STAGE" || { rm -f "$STAGE"; return 1; }
    mv "$STAGE" "$QUENCH_SWAP_STATE_FILE"
}

swap_filesystem_type() {
    local TARGET="$1" PARENT
    PARENT=$(dirname "$TARGET")
    findmnt -n -o FSTYPE --target "$PARENT" 2>/dev/null | head -1
}

swap_stage_file() {
    local TARGET="$1" SIZE_MB="$2" STAGE FSTYPE
    STAGE="${TARGET}.stage.$$"
    [ ! -e "$STAGE" ] || { error "临时文件已存在：$STAGE"; return 1; }
    FSTYPE=$(swap_filesystem_type "$TARGET")
    if [ "$FSTYPE" = btrfs ]; then
        command -v btrfs >/dev/null 2>&1 || {
            error "目标位于 Btrfs，但系统缺少 btrfs 工具，已拒绝创建不安全的 Swap 文件"
            return 1
        }
        btrfs filesystem mkswapfile --size "${SIZE_MB}m" "$STAGE" >/dev/null 2>&1 || {
            rm -f "$STAGE"; error "Btrfs Swap 文件创建失败"; return 1;
        }
    else
        if command -v fallocate >/dev/null 2>&1; then
            fallocate -l "${SIZE_MB}M" "$STAGE" 2>/dev/null \
                || dd if=/dev/zero of="$STAGE" bs=1M count="$SIZE_MB" status=none
        else
            dd if=/dev/zero of="$STAGE" bs=1M count="$SIZE_MB" status=none
        fi
        chmod 600 "$STAGE" || { rm -f "$STAGE"; return 1; }
        mkswap "$STAGE" >/dev/null 2>&1 || { rm -f "$STAGE"; error "Swap 格式化失败"; return 1; }
    fi
    chmod 600 "$STAGE" || { rm -f "$STAGE"; return 1; }
    printf '%s\n' "$STAGE"
}

swap_create_apply() {
    local SIZE_MB="$1" TARGET STAGE BACKUP="" FSTAB_BACKUP OLD_ACTIVE=false FAILED=false
    TARGET=$(swap_managed_path)
    case "$TARGET" in /*) ;; *) error "Swap 路径必须是绝对路径"; return 1 ;; esac
    mkdir -p "$(dirname "$TARGET")" || return 1
    STAGE=$(swap_stage_file "$TARGET" "$SIZE_MB") || return 1
    if [ -e "$TARGET" ] && [ ! -f "$QUENCH_SWAP_STATE_FILE" ]; then
        rm -f "$STAGE"
        error "$TARGET 已存在但没有 Quench 所有权记录，未执行 swapoff、覆盖或删除"
        return 1
    fi
    if [ -e "$TARGET" ] && { [ ! -f "$TARGET" ] || [ -L "$TARGET" ]; }; then
        rm -f "$STAGE"
        error "$TARGET 不是可安全替换的普通文件"
        return 1
    fi
    FSTAB_BACKUP=$(quench_mktemp "${TMPDIR:-/tmp}/quench-fstab-before.XXXXXX") || { rm -f "$STAGE"; return 1; }
    if [ -f "$QUENCH_SWAP_FSTAB" ]; then cp -p "$QUENCH_SWAP_FSTAB" "$FSTAB_BACKUP" || FAILED=true
    else : > "$FSTAB_BACKUP.absent"; fi
    if [ "$FAILED" = false ] && swap_is_active "$TARGET"; then
        OLD_ACTIVE=true
        swapoff "$TARGET" >/dev/null 2>&1 || FAILED=true
    fi
    if [ "$FAILED" = false ] && [ -e "$TARGET" ]; then
        BACKUP="${TARGET}.before.$$"
        mv "$TARGET" "$BACKUP" || FAILED=true
    fi
    if [ "$FAILED" = false ]; then mv "$STAGE" "$TARGET" || FAILED=true; fi
    if [ "$FAILED" = false ]; then swapon "$TARGET" >/dev/null 2>&1 || FAILED=true; fi
    if [ "$FAILED" = false ]; then swap_fstab_apply add "$TARGET" || FAILED=true; fi
    if [ "$FAILED" = false ]; then swap_state_write "$TARGET" || FAILED=true; fi

    if [ "$FAILED" = true ]; then
        swapoff "$TARGET" >/dev/null 2>&1 || true
        rm -f "$TARGET" "$STAGE"
        if [ -n "$BACKUP" ] && [ -f "$BACKUP" ]; then mv "$BACKUP" "$TARGET"; fi
        if [ -f "$FSTAB_BACKUP.absent" ]; then rm -f "$QUENCH_SWAP_FSTAB"
        elif [ -f "$FSTAB_BACKUP" ]; then cp -p "$FSTAB_BACKUP" "$QUENCH_SWAP_FSTAB"; fi
        [ "$OLD_ACTIVE" = false ] || swapon "$TARGET" >/dev/null 2>&1 || true
        rm -f "$FSTAB_BACKUP" "$FSTAB_BACKUP.absent"
        error "Swap 变更失败，已恢复原文件和 fstab"
        audit_action "创建或更换 Quench Swap ${SIZE_MB}MB" FAILED
        return 1
    fi
    rm -f "$BACKUP" "$FSTAB_BACKUP" "$FSTAB_BACKUP.absent"
    audit_action "创建或更换 Quench Swap ${SIZE_MB}MB" SUCCESS
    info "Quench Swap 已事务式启用并写入 fstab ✓"
}

swap_create() {
    print_header "创建 / 更换 Swap"
    local MEM_MB DISK_FREE REC_SIZE CH SIZE_MB RESERVE_MB=512 TARGET_DIR
    MEM_MB=$(free -m 2>/dev/null | awk '/^Mem/{print $2}')
    MEM_MB=${MEM_MB:-0}
    TARGET_DIR=$(dirname "$(swap_managed_path)")
    mkdir -p "$TARGET_DIR" || return 1
    DISK_FREE=$(df -Pm "$TARGET_DIR" 2>/dev/null | awk 'NR==2{print $4}')
    DISK_FREE=${DISK_FREE:-0}
    REC_SIZE=$(swap_recommended_size_mb "$MEM_MB")
    echo -e "  物理内存：${BOLD}${MEM_MB}MB${NC}  磁盘可用：${BOLD}${DISK_FREE}MB${NC}"
    echo -e "  推荐大小：${GREEN}${REC_SIZE}MB${NC}  ${DIM}完成后至少保留 ${RESERVE_MB}MB 磁盘空间${NC}"
    echo ""
    menu_div
    menu_pair "1" "512 MB" "2" "1 GB"
    menu_pair "3" "2 GB" "4" "4 GB"
    menu_item "5" "使用动态推荐值 · ${REC_SIZE} MB" "$GREEN"
    menu_item "6" "自定义大小"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    menu_div; echo ""
    read -rp "$(ui_prompt '选择大小 [0-6]: ')" CH
    case "$CH" in
        1) SIZE_MB=512 ;; 2) SIZE_MB=1024 ;; 3) SIZE_MB=2048 ;; 4) SIZE_MB=4096 ;;
        5) SIZE_MB="$REC_SIZE" ;;
        6)
            read -rp "  请输入大小（MB，最小 64）: " SIZE_MB
            case "$SIZE_MB" in ''|*[!0-9]*) error "大小必须是整数"; return 1 ;; esac
            [ "$SIZE_MB" -ge 64 ] || { error "最小为 64MB"; return 1; }
            ;;
        0) return ;; 00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return 1 ;;
    esac
    if [ $((SIZE_MB + RESERVE_MB)) -gt "$DISK_FREE" ]; then
        error "磁盘空间不足：需要 ${SIZE_MB}MB，并需保留 ${RESERVE_MB}MB；当前可用 ${DISK_FREE}MB"
        return 1
    fi
    if grep -qaE '(^|/)lxc|openvz|container=lxc' /proc/1/environ 2>/dev/null || [ -f /proc/vz/veinfo ]; then
        warn "检测到受限容器，宿主机可能禁止 swapon；失败时会自动回滚"
    fi
    confirm_change_preview "创建或更换 Quench Swap" \
        "路径：$(swap_managed_path)" "大小：${SIZE_MB}MB" \
        "只替换 Quench 管理的 Swap，不影响 zram、分区或第三方 Swap" || return 0
    swap_create_apply "$SIZE_MB" && swap_show_status
}

swap_delete() {
    print_header "删除 Quench Swap"
    local TARGET FSTAB_BACKUP QUARANTINE="" WAS_ACTIVE=false FAILED=false CONFIRM
    TARGET=$(swap_managed_path)
    if [ ! -f "$QUENCH_SWAP_STATE_FILE" ]; then
        warn "没有 Quench 管理记录；为避免误删，其他 Swap 不会出现在删除入口"
        return 0
    fi
    [ -f "$TARGET" ] || { error "管理记录存在，但 Swap 文件不存在：$TARGET"; return 1; }
    confirm_change_preview "删除 Quench Swap" "目标：$TARGET" \
        "不会删除其他 Swap 分区、文件或 zram" || return 0
    read -rp "  输入 DELETE-SWAP 确认删除: " CONFIRM
    [ "$CONFIRM" = DELETE-SWAP ] || { warn "确认短语不匹配，已取消"; return 0; }
    FSTAB_BACKUP=$(quench_mktemp "${TMPDIR:-/tmp}/quench-fstab-before.XXXXXX") || return 1
    if [ -f "$QUENCH_SWAP_FSTAB" ]; then cp -p "$QUENCH_SWAP_FSTAB" "$FSTAB_BACKUP" || FAILED=true
    else : > "$FSTAB_BACKUP.absent"; fi
    if [ "$FAILED" = false ] && swap_is_active "$TARGET"; then
        WAS_ACTIVE=true
        swapoff "$TARGET" >/dev/null 2>&1 || FAILED=true
    fi
    if [ "$FAILED" = false ]; then swap_fstab_apply remove "$TARGET" || FAILED=true; fi
    if [ "$FAILED" = false ]; then
        QUARANTINE="${TARGET}.delete.$$"
        mv "$TARGET" "$QUARANTINE" || FAILED=true
    fi
    if [ "$FAILED" = true ]; then
        [ -z "$QUARANTINE" ] || [ ! -f "$QUARANTINE" ] || mv "$QUARANTINE" "$TARGET"
        if [ -f "$FSTAB_BACKUP.absent" ]; then rm -f "$QUENCH_SWAP_FSTAB"
        elif [ -f "$FSTAB_BACKUP" ]; then cp -p "$FSTAB_BACKUP" "$QUENCH_SWAP_FSTAB"; fi
        [ "$WAS_ACTIVE" = false ] || swapon "$TARGET" >/dev/null 2>&1 || true
        rm -f "$FSTAB_BACKUP" "$FSTAB_BACKUP.absent"
        error "删除失败，已恢复 Swap 和 fstab"
        audit_action "删除 Quench Swap" FAILED
        return 1
    fi
    rm -f "$QUARANTINE" "$QUENCH_SWAP_STATE_FILE" "$FSTAB_BACKUP" "$FSTAB_BACKUP.absent"
    audit_action "删除 Quench Swap" SUCCESS
    info "Quench Swap 已删除；其他 Swap 未受影响 ✓"
}

swap_set_swappiness_apply() {
    local VALUE="$1" OLD_VALUE STAGE BACKUP="" HAD_FILE=false
    OLD_VALUE=$(cat /proc/sys/vm/swappiness 2>/dev/null || echo 60)
    mkdir -p "$(dirname "$QUENCH_SWAP_SYSCTL_FILE")" || return 1
    STAGE=$(mktemp "$(dirname "$QUENCH_SWAP_SYSCTL_FILE")/.quench-swap.XXXXXX") || return 1
    printf '# Managed by Quench: Swap policy\nvm.swappiness = %s\n' "$VALUE" > "$STAGE" || { rm -f "$STAGE"; return 1; }
    chmod 644 "$STAGE" || { rm -f "$STAGE"; return 1; }
    if [ -f "$QUENCH_SWAP_SYSCTL_FILE" ]; then
        HAD_FILE=true
        BACKUP=$(quench_mktemp "${TMPDIR:-/tmp}/quench-swap-sysctl.XXXXXX") || { rm -f "$STAGE"; return 1; }
        cp -p "$QUENCH_SWAP_SYSCTL_FILE" "$BACKUP" || { rm -f "$STAGE" "$BACKUP"; return 1; }
    fi
    if ! mv "$STAGE" "$QUENCH_SWAP_SYSCTL_FILE" \
        || ! sysctl -w "vm.swappiness=$VALUE" >/dev/null 2>&1 \
        || [ "$(sysctl -n vm.swappiness 2>/dev/null)" != "$VALUE" ]; then
        if [ "$HAD_FILE" = true ]; then cp -p "$BACKUP" "$QUENCH_SWAP_SYSCTL_FILE"
        else rm -f "$QUENCH_SWAP_SYSCTL_FILE"; fi
        sysctl -w "vm.swappiness=$OLD_VALUE" >/dev/null 2>&1 || true
        rm -f "$STAGE" "$BACKUP"
        error "swappiness 应用或回读失败，已恢复原值"
        audit_action "设置 swappiness=$VALUE" FAILED
        return 1
    fi
    rm -f "$BACKUP"
    audit_action "设置 swappiness=$VALUE" SUCCESS
    info "swappiness 已设置为 ${VALUE}，并写入独立 sysctl 配置 ✓"
}

swap_set_swappiness() {
    print_header "设置 Swappiness"
    local CUR CH VALUE
    CUR=$(cat /proc/sys/vm/swappiness 2>/dev/null || echo 60)
    echo -e "  当前值：${BOLD}${CUR}${NC}"
    echo -e "  ${DIM}此参数是内存压力策略，不是性能等级；应按工作负载选择。${NC}"
    echo ""
    menu_item "1" "10 · 普通 VPS / 数据库"
    menu_item "2" "60 · Linux 常规默认"
    menu_item "3" "100 · 内存与 I/O 成本等权"
    menu_item "4" "133 · zram / zswap 常见起点"
    menu_item "5" "自定义 0–200"
    menu_pair "0" "返回上级" "00" "退出脚本" "$RED" "$RED"
    echo ""
    read -rp "$(ui_prompt '选择 Swappiness [0-5]: ')" CH
    case "$CH" in
        1) VALUE=10 ;; 2) VALUE=60 ;; 3) VALUE=100 ;; 4) VALUE=133 ;;
        5)
            read -rp "  请输入值（0–200）: " VALUE
            case "$VALUE" in ''|*[!0-9]*) error "值必须是整数"; return 1 ;; esac
            [ "$VALUE" -le 200 ] || { error "有效范围为 0–200"; return 1; }
            ;;
        0) return ;; 00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
        *) warn "无效选项"; return 1 ;;
    esac
    confirm_change_preview "设置 Swap 使用倾向" "vm.swappiness = $VALUE" \
        "持久化文件：$QUENCH_SWAP_SYSCTL_FILE" || return 0
    swap_set_swappiness_apply "$VALUE"
}

swap_menu() {
    while true; do
        print_header "Swap 管理"
        swap_show_status
        menu_div
        menu_pair "1" "创建 / 更换 Quench Swap" "2" "删除 Quench Swap"
        menu_item "3" "设置 Swappiness"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择操作 [0-3]: ')" CH
        case "$CH" in
            1) swap_create ;; 2) swap_delete ;; 3) swap_set_swappiness ;;
            0) return ;; 00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac
        ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  STUN / UDP / NAT 检测
# ══════════════════════════════════════════════════════════

stun_ports_normalize() {
    local RAW="${1//,/ }" TOKEN OUT="" SEEN="," COUNT=0
    RAW="${RAW//;/ }"
    for TOKEN in $RAW; do
        case "$TOKEN" in ''|*[!0-9]*) return 1 ;; esac
        [ "$TOKEN" -ge 1 ] && [ "$TOKEN" -le 65535 ] || return 1
        case "$SEEN" in
            *",${TOKEN},"*) continue ;;
        esac
        COUNT=$((COUNT + 1))
        [ "$COUNT" -le 12 ] || return 1
        SEEN="${SEEN}${TOKEN},"
        if [ -n "$OUT" ]; then OUT="${OUT},${TOKEN}"; else OUT="$TOKEN"; fi
    done
    [ -n "$OUT" ] || return 1
    printf '%s\n' "$OUT"
}

stun_host_valid() {
    local HOST="$1"
    [ -n "$HOST" ] && [ "${#HOST}" -le 253 ] || return 1
    [[ "$HOST" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]] || return 1
    [[ "$HOST" != *..* ]]
}

stun_nat_type_label() {
    case "$1" in
        open_internet)       echo "公网直连（无 NAT）" ;;
        public_udp_firewall) echo "公网直连 + UDP 过滤" ;;
        full_cone)           echo "Full Cone（全锥型）" ;;
        restricted_cone)     echo "Restricted Cone（地址限制锥型）" ;;
        port_restricted)     echo "Port-Restricted Cone（端口限制锥型）" ;;
        symmetric)           echo "Symmetric NAT（对称型倾向）" ;;
        nat_unknown)         echo "检测到 NAT（细分未知）" ;;
        udp_unavailable)     echo "UDP / STUN 无有效响应" ;;
        *)                   echo "未知" ;;
    esac
}

stun_mapping_label() {
    case "$1" in
        eim)                echo "Endpoint-Independent" ;;
        adm)                echo "Address-Dependent" ;;
        apdm)               echo "Address-and-Port-Dependent" ;;
        endpoint_dependent) echo "Endpoint-Dependent" ;;
        *)                  echo "未知（证据不足）" ;;
    esac
}

stun_filtering_label() {
    case "$1" in
        eif)  echo "Endpoint-Independent" ;;
        adf)  echo "Address-Dependent" ;;
        apdf) echo "Address-and-Port-Dependent" ;;
        *)    echo "未知（服务器不支持或响应不足）" ;;
    esac
}

stun_confidence_label() {
    case "$1" in high) echo "高" ;; medium) echo "中" ;; *) echo "低" ;; esac
}

stun_udp_explanation() {
    local OK_COUNT="$1" TOTAL_COUNT="$2"
    if [ "$OK_COUNT" -eq 0 ]; then
        echo "无节点响应，请检查 UDP 出站、防火墙或上游网络"
    elif [ "$OK_COUNT" -eq "$TOTAL_COUNT" ]; then
        echo "全部节点响应，UDP 出站和返回流量正常"
    else
        echo "${OK_COUNT}/${TOTAL_COUNT} 节点响应，UDP 可用；失败多为节点或路由差异"
    fi
}

stun_nat_explanation() {
    case "$1" in
        open_internet)       echo "本机直接使用公网 IPv4，没有上游 NAT" ;;
        public_udp_firewall) echo "没有 NAT，但 UDP 返回流量受到防火墙限制" ;;
        full_cone)           echo "固定公网映射，外部来源均可回包，P2P 条件较好" ;;
        restricted_cone)     echo "固定映射，仅已联系过的目标 IP 可以回包" ;;
        port_restricted)     echo "固定映射，仅已联系过的目标 IP:端口可以回包" ;;
        symmetric)           echo "映射随目标改变，UDP 打洞和 P2P 直连较困难" ;;
        nat_unknown)         echo "确认存在 NAT，但证据不足，无法继续细分" ;;
        udp_unavailable)     echo "没有 STUN 响应，暂时无法判定 NAT" ;;
        *)                   echo "当前证据无法判断 NAT 类型" ;;
    esac
}

stun_mapping_explanation() {
    case "$1" in
        eim)                echo "访问不同目标时保持同一公网 IP:端口" ;;
        adm)                echo "目标 IP 改变时，公网映射会改变" ;;
        apdm)               echo "目标 IP 或端口改变时，公网映射会改变" ;;
        endpoint_dependent) echo "公网映射随目标变化，依赖类型尚无法细分" ;;
        *)                  echo "响应不足，无法确定公网端口映射规律" ;;
    esac
}

stun_filtering_explanation() {
    case "$1" in
        eif)  echo "建立映射后，任意外部来源均可回包" ;;
        adf)  echo "仅已主动访问的目标 IP 可以回包" ;;
        apdf) echo "仅已主动访问的目标 IP:端口可以回包" ;;
        *)    echo "服务器缺少辅助能力，暂时无法确定回包限制" ;;
    esac
}

stun_confidence_explanation() {
    case "$1" in
        high)   echo "映射和过滤证据完整，判定可靠性较高" ;;
        medium) echo "已获得公网映射，但部分辅助证据不足" ;;
        *)      echo "有效响应或辅助证据不足，结果仅供参考" ;;
    esac
}

stun_recommendation() {
    case "$1" in
        open_internet)       echo "入站仍需确认本机防火墙和服务监听" ;;
        public_udp_firewall) echo "检查本机或上游防火墙的 UDP 入站规则" ;;
        full_cone|restricted_cone|port_restricted)
                             echo "需要公网入站时，优先配置固定端口转发" ;;
        symmetric|nat_unknown)
                             echo "入站服务需端口转发、DMZ、1:1 NAT 或公网 IP" ;;
        *)                   echo "先确认服务商是否允许 UDP，再检查本机防火墙" ;;
    esac
}

stun_ensure_python() {
    command -v python3 >/dev/null 2>&1 && return 0
    info "正在安装 Python 3..."
    if command -v opkg >/dev/null 2>&1; then
        opkg update >/dev/null 2>&1 && opkg install python3 >/dev/null 2>&1
    else
        pkg_install python3 >/dev/null 2>&1
    fi
    command -v python3 >/dev/null 2>&1 || {
        error "STUN 检测需要 Python 3"
        return 1
    }
}

stun_probe_engine() {
    local MODE="$1" HOST="${2:--}" PORTS="${3:--}"
    python3 - "$MODE" "$HOST" "$PORTS" <<'PY'
import ipaddress
import secrets
import socket
import struct
import sys
import time

COOKIE = 0x2112A442
COOKIE_BYTES = struct.pack("!I", COOKIE)


def emit(*values):
    clean = []
    for value in values:
        text = str(value).replace("\t", " ").replace("\r", " ").replace("\n", " ")
        clean.append(text if text else "-")
    print("\t".join(clean))


def decode_address(value, txid, xor_address=False):
    if len(value) < 4:
        raise ValueError("short address")
    family = value[1]
    port = struct.unpack("!H", value[2:4])[0]
    if xor_address:
        port ^= COOKIE >> 16
    if family == 0x01:
        size = 4
        af = socket.AF_INET
    elif family == 0x02:
        size = 16
        af = socket.AF_INET6
    else:
        raise ValueError("unsupported address family")
    if len(value) < 4 + size:
        raise ValueError("short address value")
    packed = value[4:4 + size]
    if xor_address:
        key = COOKIE_BYTES + txid
        packed = bytes(a ^ b for a, b in zip(packed, key[:size]))
    return socket.inet_ntop(af, packed), port


def parse_message(data, expected_txid):
    if len(data) < 20:
        raise ValueError("short STUN header")
    msg_type, msg_len, cookie, txid = struct.unpack("!HHI12s", data[:20])
    if cookie != COOKIE or txid != expected_txid or msg_len > len(data) - 20:
        raise ValueError("invalid STUN response")
    result = {"type": msg_type, "txid": txid}
    offset = 20
    end = 20 + msg_len
    while offset + 4 <= end:
        attr_type, attr_len = struct.unpack("!HH", data[offset:offset + 4])
        value_start = offset + 4
        value_end = value_start + attr_len
        if value_end > end:
            raise ValueError("invalid STUN attribute length")
        value = data[value_start:value_end]
        try:
            if attr_type == 0x0020:
                result["xor_mapped"] = decode_address(value, txid, True)
            elif attr_type == 0x0001:
                result["mapped"] = decode_address(value, txid, False)
            elif attr_type == 0x0005:
                result["changed"] = decode_address(value, txid, False)
            elif attr_type == 0x802B:
                result["response_origin"] = decode_address(value, txid, False)
            elif attr_type == 0x802C:
                result["other"] = decode_address(value, txid, False)
            elif attr_type == 0x0009 and len(value) >= 4:
                result["error"] = (value[2] & 0x07) * 100 + value[3]
        except (OSError, ValueError):
            pass
        offset = value_start + ((attr_len + 3) // 4) * 4
    result["mapped_address"] = result.get("xor_mapped") or result.get("mapped")
    return result


def binding_request(sock, address, change_flags=0, timeout=1.0, retries=2):
    txid = secrets.token_bytes(12)
    attrs = struct.pack("!HHI", 0x0003, 4, change_flags) if change_flags else b""
    packet = struct.pack("!HHI12s", 0x0001, len(attrs), COOKIE, txid) + attrs
    started = time.monotonic()
    last_error = "timeout"
    for _ in range(retries):
        try:
            sock.sendto(packet, address)
        except OSError as exc:
            return None, exc.__class__.__name__, int((time.monotonic() - started) * 1000)
        deadline = time.monotonic() + timeout
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                break
            sock.settimeout(remaining)
            try:
                data, source = sock.recvfrom(4096)
            except socket.timeout:
                break
            except OSError as exc:
                last_error = exc.__class__.__name__
                break
            try:
                response = parse_message(data, txid)
            except ValueError:
                continue
            response["source"] = (source[0], source[1])
            elapsed = int((time.monotonic() - started) * 1000)
            if response.get("type") == 0x0101 and response.get("mapped_address"):
                return response, "ok", elapsed
            if response.get("type") == 0x0111:
                return response, "stun_error", elapsed
    return None, last_error, int((time.monotonic() - started) * 1000)


def route_source_ip(address):
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        probe.connect(address)
        return probe.getsockname()[0]
    except OSError:
        return "-"
    finally:
        probe.close()


def safe_other_address(address):
    if not address:
        return False
    try:
        ip = ipaddress.ip_address(address[0])
        return ip.version == 4 and ip.is_global and 1 <= int(address[1]) <= 65535
    except (ValueError, TypeError):
        return False


def classify_nat(success_count, has_nat, mapping, filtering):
    if success_count == 0:
        return "udp_unavailable"
    if has_nat is False:
        if filtering in ("adf", "apdf"):
            return "public_udp_firewall"
        return "open_internet"
    if mapping in ("adm", "apdm", "endpoint_dependent"):
        return "symmetric"
    if mapping == "eim":
        if filtering == "eif":
            return "full_cone"
        if filtering == "adf":
            return "restricted_cone"
        if filtering == "apdf":
            return "port_restricted"
    return "nat_unknown"


def self_test():
    txid = bytes(range(12))
    expected_ip = "203.0.113.7"
    expected_port = 54321
    raw_ip = socket.inet_pton(socket.AF_INET, expected_ip)
    encoded_ip = bytes(a ^ b for a, b in zip(raw_ip, COOKIE_BYTES))
    encoded_port = expected_port ^ (COOKIE >> 16)
    value = b"\x00\x01" + struct.pack("!H", encoded_port) + encoded_ip
    attribute = struct.pack("!HH", 0x0020, len(value)) + value
    packet = struct.pack("!HHI12s", 0x0101, len(attribute), COOKIE, txid) + attribute
    parsed = parse_message(packet, txid)
    assert parsed["mapped_address"] == (expected_ip, expected_port)
    try:
        parse_message(packet, b"wrong-tx-id!")
        raise AssertionError("transaction ID mismatch was accepted")
    except ValueError:
        pass
    assert classify_nat(2, True, "eim", "eif") == "full_cone"
    assert classify_nat(2, True, "eim", "adf") == "restricted_cone"
    assert classify_nat(2, True, "eim", "apdf") == "port_restricted"
    assert classify_nat(2, True, "apdm", "unknown") == "symmetric"
    assert classify_nat(2, False, "eim", "apdf") == "public_udp_firewall"
    assert classify_nat(0, None, "unknown", "unknown") == "udp_unavailable"
    emit("SELFTEST", "ok")


def endpoint_list(mode, host, ports):
    if mode == "quick":
        return [
            ("stun.nextcloud.com", 443),
            ("stun.nextcloud.com", 3478),
            ("stun.cloudflare.com", 3478),
            ("stun.l.google.com", 19302),
            ("stun.miwifi.com", 3478),
        ]
    return [(host, int(port)) for port in ports.split(",")]


def main(mode, host, ports):
    if mode == "selftest":
        self_test()
        return
    endpoints = endpoint_list(mode, host, ports)
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind(("0.0.0.0", 0))
    local_port = sock.getsockname()[1]
    results = []
    for endpoint_host, endpoint_port in endpoints:
        record = {"host": endpoint_host, "port": endpoint_port, "status": "dns_error"}
        try:
            answers = socket.getaddrinfo(endpoint_host, endpoint_port, socket.AF_INET, socket.SOCK_DGRAM)
            resolved_ip = answers[0][4][0]
            address = (resolved_ip, endpoint_port)
            record.update({"resolved": resolved_ip, "address": address})
            response, status, elapsed = binding_request(sock, address)
            record.update({"response": response, "status": status, "elapsed": elapsed})
            if response and response.get("mapped_address"):
                record["mapped"] = response["mapped_address"]
        except (OSError, ValueError) as exc:
            record["error"] = exc.__class__.__name__
        results.append(record)

    successful = [record for record in results if record.get("mapped")]
    local_ip = route_source_ip(successful[0]["address"]) if successful else "-"
    external = successful[0]["mapped"] if successful else None

    evidence = []
    for index, left in enumerate(successful):
        for right in successful[index + 1:]:
            if left["address"] != right["address"]:
                evidence.append((left["address"], left["mapped"], right["address"], right["mapped"]))

    for record in successful:
        other = record["response"].get("other") or record["response"].get("changed")
        if safe_other_address(other) and other != record["address"]:
            other_response, _, _ = binding_request(sock, other)
            if other_response and other_response.get("mapped_address"):
                evidence.append((record["address"], record["mapped"], other, other_response["mapped_address"]))

    same_ip_equal = same_ip_diff = cross_ip_equal = cross_ip_diff = False
    for first_address, first_mapping, second_address, second_mapping in evidence:
        same_mapping = first_mapping == second_mapping
        if first_address[0] == second_address[0] and first_address[1] != second_address[1]:
            same_ip_equal |= same_mapping
            same_ip_diff |= not same_mapping
        elif first_address[0] != second_address[0]:
            cross_ip_equal |= same_mapping
            cross_ip_diff |= not same_mapping
    if same_ip_diff:
        mapping = "apdm"
    elif cross_ip_diff:
        mapping = "adm" if same_ip_equal else "endpoint_dependent"
    elif same_ip_equal or cross_ip_equal:
        mapping = "eim"
    else:
        mapping = "unknown"

    filtering = "unknown"
    filtering_evidence = False
    for record in successful:
        response = record["response"]
        other = response.get("other") or response.get("changed")
        if not safe_other_address(other):
            continue
        origin = response.get("source")
        alternate_ip_available = bool(origin and other[0] != origin[0])
        changed, changed_status, _ = binding_request(sock, record["address"], 0x06)
        if changed and origin and changed.get("source") != origin:
            changed_source = changed["source"]
            if changed_source[0] != origin[0]:
                filtering = "eif"
                filtering_evidence = True
                break
            # A port-only source change does not prove that the server honored CHANGE-IP.
            continue
        if changed and origin and changed.get("source") == origin:
            continue
        changed_port, port_status, _ = binding_request(sock, record["address"], 0x02)
        if alternate_ip_available and changed_port and origin and changed_port.get("source") != origin:
            port_source = changed_port["source"]
            filtering = "eif" if port_source[0] != origin[0] else "adf"
            filtering_evidence = True
            break
        if changed_port and origin and changed_port.get("source") == origin:
            continue
        if alternate_ip_available and changed_status == "timeout" and port_status == "timeout":
            filtering = "apdf"
            filtering_evidence = True
            break

    has_nat = None
    if external and local_ip != "-":
        has_nat = external[0] != local_ip
    nat_type = classify_nat(len(successful), has_nat, mapping, filtering)
    if nat_type in ("open_internet", "public_udp_firewall") and filtering_evidence:
        confidence = "high"
    elif mapping != "unknown" and filtering_evidence:
        confidence = "high"
    elif len(successful) >= 2 or has_nat is not None:
        confidence = "medium"
    else:
        confidence = "low"

    for record in results:
        mapped = record.get("mapped")
        mapped_text = f"{mapped[0]}:{mapped[1]}" if mapped else "-"
        emit(
            "PROBE", record["host"], record["port"], record.get("resolved", "-"),
            "ok" if mapped else record.get("status", "error"), mapped_text,
            record.get("elapsed", "-"), record.get("error", "-"),
        )
    for port in sorted({record["port"] for record in results}):
        port_records = [record for record in results if record["port"] == port]
        ok_count = sum(1 for record in port_records if record.get("mapped"))
        emit("PORT", port, ok_count, len(port_records))
    external_text = f"{external[0]}:{external[1]}" if external else "-"
    emit(
        "SUMMARY", local_ip, local_port, external_text, mapping, filtering, nat_type,
        confidence, len(successful), len(results),
    )
    sock.close()


try:
    main(sys.argv[1], sys.argv[2], sys.argv[3])
except Exception as exc:
    emit("FATAL", exc.__class__.__name__)
    raise SystemExit(1)
PY
}

stun_render_results() {
    local OUTPUT="$1" KIND A B C D E F G H I
    local LOCAL_IP="-" LOCAL_PORT="-" EXTERNAL="-" MAPPING="unknown" FILTERING="unknown"
    local NAT_TYPE="unknown" CONFIDENCE="low" OK_COUNT=0 TOTAL_COUNT=0

    echo -e "  ${BOLD}STUN 端点${NC}"
    while IFS=$'\t' read -r KIND A B C D E F G H I; do
        case "$KIND" in
            PROBE)
                if [ "$D" = "ok" ]; then
                    echo -e "  ${GREEN}✓${NC}  ${A}:${B}  ${BOLD}${E}${NC}  ${DIM}${F}ms${NC}"
                else
                    echo -e "  ${RED}×${NC}  ${A}:${B}  ${YELLOW}${D}${NC}"
                fi
                ;;
            PORT)
                printf '  UDP/%-5s  %s/%s 响应\n' "$A" "$B" "$C"
                ;;
            SUMMARY)
                LOCAL_IP="$A"; LOCAL_PORT="$B"; EXTERNAL="$C"; MAPPING="$D"; FILTERING="$E"
                NAT_TYPE="$F"; CONFIDENCE="$G"; OK_COUNT="$H"; TOTAL_COUNT="$I"
                ;;
            FATAL)
                error "STUN 协议引擎执行失败：${A}"
                return 1
                ;;
        esac
    done <<< "$OUTPUT"

    echo ""
    menu_div
    echo -e "  本地出口 : ${BOLD}${LOCAL_IP}:${LOCAL_PORT}${NC}"
    echo -e "  公网映射 : ${BOLD}${EXTERNAL}${NC}"
    echo -e "  有效响应 : ${BOLD}${OK_COUNT}/${TOTAL_COUNT}${NC}"
    echo -e "  IPv4 NAT : ${CYAN}${BOLD}$(stun_nat_type_label "$NAT_TYPE")${NC}"
    echo -e "  映射行为 : ${BOLD}$(stun_mapping_label "$MAPPING")${NC}"
    echo -e "  过滤行为 : ${BOLD}$(stun_filtering_label "$FILTERING")${NC}"
    echo -e "  判定置信 : ${BOLD}$(stun_confidence_label "$CONFIDENCE")${NC}"
    menu_div
    echo -e "  ${BOLD}结果解释${NC}"
    echo -e "  ${CYAN}UDP${NC}  : $(stun_udp_explanation "$OK_COUNT" "$TOTAL_COUNT")"
    echo -e "  ${CYAN}NAT${NC}  : $(stun_nat_explanation "$NAT_TYPE")"
    echo -e "  ${CYAN}映射${NC} : $(stun_mapping_explanation "$MAPPING")"
    echo -e "  ${CYAN}过滤${NC} : $(stun_filtering_explanation "$FILTERING")"
    echo -e "  ${CYAN}置信${NC} : $(stun_confidence_explanation "$CONFIDENCE")"
    echo -e "  ${CYAN}建议${NC} : $(stun_recommendation "$NAT_TYPE")"
    menu_div
}

stun_probe_execute() {
    local MODE="$1" HOST="${2:--}" PORTS="${3:--}" OUTPUT
    stun_ensure_python || return 1
    info "正在执行 STUN 与多端口 UDP 探测..."
    if ! OUTPUT=$(stun_probe_engine "$MODE" "$HOST" "$PORTS"); then
        error "STUN 检测执行失败"
        return 1
    fi
    stun_render_results "$OUTPUT" || return 1
    audit_action "STUN NAT 检测 ${MODE} ${HOST} ${PORTS}" SUCCESS
}

stun_nat_quick() {
    print_header "STUN / NAT 检测"
    stun_probe_execute quick
}

stun_nat_custom() {
    print_header "自定义 STUN 多端口"
    local HOST PORT_INPUT PORTS
    read -rp "  STUN 主机（默认 stun.nextcloud.com）: " HOST
    HOST=${HOST:-stun.nextcloud.com}
    stun_host_valid "$HOST" || { error "STUN 主机格式无效"; return 1; }
    read -rp "  UDP 端口（逗号分隔，默认 443,3478）: " PORT_INPUT
    PORT_INPUT=${PORT_INPUT:-443,3478}
    PORTS=$(stun_ports_normalize "$PORT_INPUT") || {
        error "端口格式无效，仅支持 1-65535，最多 12 个"
        return 1
    }
    echo ""
    stun_probe_execute custom "$HOST" "$PORTS"
}

stun_nat_menu() {
    while true; do
        print_header "STUN / NAT 检测"
        menu_item "1" "快速检测"
        menu_item "2" "自定义 STUN 多端口" "$CYAN"
        menu_item "0" "返回上级" "$RED"
        menu_div
        echo ""
        local CH
        read -rp "$(ui_prompt '选择操作 [0-2]: ')" CH
        case "$CH" in
            1) stun_nat_quick; ui_pause ;;
            2) stun_nat_custom; ui_pause ;;
            0) return ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}
# ══════════════════════════════════════════════════════════
#  系统检查、备份与诊断工具箱
# ══════════════════════════════════════════════════════════

config_backup_allowed_roots() {
    local p
    for p in \
        etc/hostname etc/hosts \
        etc/ssh/sshd_config etc/ssh/sshd_config.d root/.ssh/authorized_keys \
        etc/fail2ban etc/ufw etc/default/ufw etc/firewalld etc/nftables.conf etc/nftables.d/quench-nft-forward.nft etc/quench/nft-forward etc/quench/ssh-firewall-mode \
        etc/sysctl.conf etc/sysctl.d/98-vps-quench-network-security.conf etc/sysctl.d/98-quench-nft-forward.conf etc/sysctl.d/99-quench-bbr.conf etc/sysctl.d/99-quench-ipv6.conf \
        etc/systemd/system/quench-nft-forward.service etc/systemd/system/quench-nft-target-refresh.service etc/systemd/system/quench-nft-target-refresh.timer \
        etc/init.d/quench-nft-forward usr/local/libexec/quench-nft-forward-apply var/lib/quench/nft-forward \
        etc/apt/apt.conf.d/20auto-upgrades etc/apt/apt.conf.d/52quench-unattended-upgrades etc/dnf/automatic.conf \
        etc/gai.conf etc/resolv.conf etc/systemd/resolved.conf etc/systemd/resolved.conf.d \
        etc/NetworkManager/conf.d etc/NetworkManager/system-connections etc/sysconfig/network-scripts etc/resolvconf/resolv.conf.d \
        etc/caddy \
        var/spool/cron/crontabs/root var/spool/cron/root etc/crontabs/root; do
        printf '%s\n' "$p"
    done
}

# 快照仍保留完整配置，但局部事务只恢复它真正修改的路径。
# 特别是 SSH 登录策略不能覆盖公钥 / DNS / 防火墙；UFW 默认策略在 /etc/default/ufw。
safety_scope_roots() {
    case "$1" in
        ssh_login) printf '%s\n' "${SSHD_CONFIG#/}" ;;
        ufw|ufw_install|ssh_firewall_mode)
            printf '%s\n' etc/ufw "${QUENCH_UFW_DEFAULTS_FILE#/}" "${QUENCH_SSH_FIREWALL_MODE_FILE#/}"
            ;;
        *) config_backup_allowed_roots ;;
    esac
}

config_path_allowed() {
    local PATH_VALUE="$1" REL ROOT
    [ "${PATH_VALUE#/}" != "$PATH_VALUE" ] || return 1
    REL=${PATH_VALUE#/}
    case "/$REL/" in *'/../'*|*'/./'*) return 1 ;; esac
    while IFS= read -r ROOT; do
        case "$REL" in "$ROOT"|"$ROOT"/*) return 0 ;; esac
    done < <(config_backup_allowed_roots)
    return 1
}

config_backup_paths() {
    local p
    while IFS= read -r p; do
        [ -e "/$p" ] || [ -L "/$p" ] || continue
        printf '%s\n' "$p"
    done < <(config_backup_allowed_roots)
}

config_archive_validate() {
    local FILE="$1" MEMBER ROOT OK
    tar -tzf "$FILE" >/dev/null 2>&1 || { error "备份文件损坏"; return 1; }
    while IFS= read -r MEMBER; do
        MEMBER=${MEMBER#./}
        MEMBER=${MEMBER%/}
        [ -n "$MEMBER" ] || continue
        case "$MEMBER" in /*|../*|*/../*|*/..) error "归档包含不安全路径：$MEMBER"; return 1 ;; esac
        OK=false
        while IFS= read -r ROOT; do
            case "$MEMBER" in "$ROOT"|"$ROOT"/*) OK=true; break ;; esac
        done < <(config_backup_allowed_roots)
        [ "$OK" = true ] || { error "归档包含非 Quench 配置路径：$MEMBER"; return 1; }
    done < <(tar -tzf "$FILE")
    # 归档成员与系统上同一路径不能在“目录”与“非目录”之间变类型：rename 覆盖不了目录，
    # 导入把文件换成目录后，回滚会把恢复出来的文件挪进那个目录里而不是换掉它。
    # 符号链接与普通文件之间的变化是正常的（resolv.conf 很常见），不拦。
    local TYPE LIVE RESTORE_ROOT="${CONFIG_RESTORE_ROOT:-/}"
    while read -r TYPE MEMBER; do
        MEMBER=${MEMBER#./}
        MEMBER=${MEMBER%/}
        [ -n "$MEMBER" ] || continue
        LIVE="${RESTORE_ROOT%/}/$MEMBER"
        [ -e "$LIVE" ] || continue
        if [ "$TYPE" = d ]; then
            [ -d "$LIVE" ] || { error "归档中 $MEMBER 是目录，当前系统上不是；类型不一致的导入无法回滚，已拒绝"; return 1; }
        elif [ -d "$LIVE" ] && [ ! -L "$LIVE" ]; then
            error "归档中 $MEMBER 不是目录，当前系统上是目录；类型不一致的导入无法回滚，已拒绝"; return 1
        fi
    done < <(tar -tvzf "$FILE" 2>/dev/null | awk '{ t = substr($1, 1, 1); n = $NF; if (t == "l") n = $(NF-2); print t, n }')
}

config_archive_extract() {
    local FILE="$1" STAGE LINK REL TARGET ROOT SRC DEST RESTORE_ROOT SAVED NEW
    RESTORE_ROOT="${CONFIG_RESTORE_ROOT:-/}"
    # 解包自己也做校验：调用方漏了校验、或校验与解包之间系统上的路径类型变了，都不能放过
    config_archive_validate "$FILE" || return 1
    STAGE=$(quench_mktemp_d) || return 1
    if ! tar -xzf "$FILE" -C "$STAGE" --no-same-owner 2>/dev/null; then
        rm -rf "$STAGE"
        error "导入包解压失败"
        return 1
    fi
    # 归档校验只看成员路径，解包后也只查过符号链接。设备节点、FIFO、套接字
    # 一旦被 cp -a 搬进 /etc 或 /var/lib，就是一个由归档作者控制的特殊文件。
    # 只允许普通文件、目录和符号链接三种类型。
    if find "$STAGE" ! -type f ! -type d ! -type l -print 2>/dev/null | grep -q .; then
        rm -rf "$STAGE"
        error "归档包含普通文件、目录、符号链接以外的特殊文件（设备节点 / FIFO / 套接字）"
        return 1
    fi
    while IFS= read -r LINK; do
        REL=${LINK#"$STAGE"/}
        TARGET=$(readlink "$LINK" 2>/dev/null || true)
        case "$TARGET" in
            /*)
                case "$REL:$TARGET" in
                    etc/resolv.conf:/run/systemd/resolve/*|etc/resolv.conf:/run/NetworkManager/*|etc/resolv.conf:/run/resolvconf/*) ;;
                    *) rm -rf "$STAGE"; error "归档包含不安全符号链接：$REL -> $TARGET"; return 1 ;;
                esac
                ;;
            ../*|*/../*|*/..) rm -rf "$STAGE"; error "归档包含越界符号链接：$REL -> $TARGET"; return 1 ;;
        esac
    done < <(find "$STAGE" -type l 2>/dev/null)
    while IFS= read -r ROOT; do
        SRC="$STAGE/$ROOT"
        DEST="${RESTORE_ROOT%/}/$ROOT"
        [ -e "$SRC" ] || [ -L "$SRC" ] || continue
        mkdir -p "$(dirname "$DEST")" || { rm -rf "$STAGE"; return 1; }
        if [ -d "$SRC" ] && [ ! -L "$SRC" ]; then
            # 目录必须精确恢复。cp -a 进父目录是合并：快照之后新增的文件会留下。
            # 顺序很关键：先在目标同一文件系统上把新目录完整复制好，复制失败时
            # 原目录一个字节都没动过；然后两次 rename 切换，最后才删旧目录。
            # 之前是先挪走原目录再复制，复制到一半失败时 DEST 已经是个残缺目录，
            # `mv SAVED DEST` 会把原目录塞进那个残缺目录里，原路径反而空了。
            NEW="${DEST}.quench-new-$$"
            SAVED="${DEST}.quench-restore-$$"
            rm -rf "$NEW" "$SAVED"
            if ! cp -a "$SRC" "$NEW"; then
                rm -rf "$NEW" "$STAGE"
                error "恢复路径失败（原目录未改动）：$ROOT"
                return 1
            fi
            if [ -e "$DEST" ] || [ -L "$DEST" ]; then
                mv "$DEST" "$SAVED" || { rm -rf "$NEW" "$STAGE"; error "无法暂存原目录：$ROOT"; return 1; }
            fi
            if ! mv "$NEW" "$DEST"; then
                [ ! -e "$SAVED" ] || mv "$SAVED" "$DEST"
                rm -rf "$NEW" "$STAGE"
                error "恢复路径失败，已放回原目录：$ROOT"
                return 1
            fi
            rm -rf "$SAVED"
        else
            cp -a "$SRC" "$(dirname "$DEST")/" || { rm -rf "$STAGE"; error "恢复路径失败：$ROOT"; return 1; }
        fi
    done < <(config_backup_allowed_roots)
    rm -rf "$STAGE"
}

# 仍被事务记录引用的快照（文件名列表）。记录只在回滚成功后删除，所以待确认、
# 恢复中、恢复失败的事务都在这里。
txn_referenced_snapshots() {
    local REC SNAP
    for REC in "$QUENCH_TXN_DIR"/*.txn; do
        [ -f "$REC" ] || continue
        SNAP=$(txn_record_field "$REC" SNAPSHOT)
        [ -n "$SNAP" ] && basename "$SNAP"
    done 2>/dev/null
    return 0
}

config_backup_prune() {
    local FILES=() f REMOVE_COUNT=0 KEPT=0 REFERENCED
    REFERENCED=$(txn_referenced_snapshots)
    while IFS= read -r f; do FILES+=("$f"); done < <(
        find "$QUENCH_BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gz' 2>/dev/null | sort -r
    )
    for f in "${FILES[@]}"; do
        # 被未完成事务依赖的快照不参与轮换：删了它，那笔事务就再也回滚不了
        if printf '%s\n' "$REFERENCED" | grep -qxF "$(basename "$f")"; then continue; fi
        KEPT=$((KEPT + 1))
        [ "$KEPT" -le "$QUENCH_BACKUP_KEEP" ] && continue
        rm -f "$f" && REMOVE_COUNT=$((REMOVE_COUNT + 1))
    done
    [ "$REMOVE_COUNT" -eq 0 ] || audit_action "自动清理 $REMOVE_COUNT 个旧配置备份" SUCCESS
    return 0
}

# 停止回滚计时器，并且必须确认真的停住了。
# 返回 0 只代表“已确认停止”——unit 变为 inactive，或进程已不存在。
# 之前这里把 systemctl stop / kill 的失败一律 || true 吞掉，调用方随后无条件
# 删除脚本与句柄，于是界面显示“已取消”，后台却仍会在倒计时结束后回滚。
# 参数可选，便于回滚中心停止别的会话留下的计时器。
# 第三个参数是回滚脚本路径（默认本会话的）：存在 <脚本>.restoring 说明它已进入恢复阶段，
# 这时只能等它自己跑完，绝不能 SIGKILL——杀在两次 mv 之间就是半成品配置。
safety_stop_timer_process() {
    local UNIT="${1-${SAFETY_UNIT:-}}" PID="${2-${SAFETY_PID:-}}" SCRIPT="${3-${SAFETY_SCRIPT:-}}" I STATE
    local MARKER="${SCRIPT:+${SCRIPT}.restoring}"
    if [ -n "$UNIT" ]; then
        command -v systemctl >/dev/null 2>&1 || return 1
        systemctl stop "$UNIT" >/dev/null 2>&1 || true
        systemctl reset-failed "$UNIT" >/dev/null 2>&1 || true
        for I in 1 2 3 4 5; do
            if systemctl is-active --quiet "$UNIT" 2>/dev/null; then
                sleep 1
                continue
            fi
            # is-active 返回非零既可能是“确实停了”，也可能是根本查不到状态
            # （systemd 总线不可用等）。用 ActiveState 复核：读不到属性说明是
            # 查询本身失败，绝不能当成已停止——那会让调用方删掉回滚材料。
            STATE=$(systemctl show -p ActiveState "$UNIT" 2>/dev/null | sed -n 's/^ActiveState=//p')
            case "$STATE" in
                inactive|failed) return 0 ;;
                '') return 1 ;;
                # deactivating / activating / active 都是未到终态，继续等；
                # 把 deactivating 当已停止，调用方就会在它还在跑时删掉回滚材料。
                *) sleep 1 ;;
            esac
        done
        return 1
    fi
    if [ -n "$PID" ]; then
        kill "$PID" 2>/dev/null || true
        wait "$PID" 2>/dev/null || true
        for I in 1 2 3; do
            kill -0 "$PID" 2>/dev/null || return 0
            sleep 1
        done
        if [ -n "$MARKER" ] && [ -f "$MARKER" ]; then
            # 已在恢复阶段：等它做完（默认最多 120 秒），不发 SIGKILL
            for I in $(seq 1 "${QUENCH_RESTORE_WAIT:-120}"); do
                kill -0 "$PID" 2>/dev/null || return 0
                sleep 1
            done
            return 1
        fi
        kill -9 "$PID" 2>/dev/null || true
        sleep 1
        kill -0 "$PID" 2>/dev/null && return 1
        return 0
    fi
    return 0
}

safety_timer_pending() {
    { [ -n "${SAFETY_UNIT:-}" ] && systemctl is-active --quiet "$SAFETY_UNIT" 2>/dev/null; } \
        || { [ -n "${SAFETY_PID:-}" ] && kill -0 "$SAFETY_PID" 2>/dev/null; } \
        || { [ -n "${SAFETY_SCRIPT:-}" ] && [ -f "$SAFETY_SCRIPT" ]; }
}

# 只有确认计时器已停止，才能删除回滚脚本、事务记录并释放锁。
# 停不掉就如实报错并把全部回滚材料留在原地，让上层据此决定后续动作。
# 返回值：0 = 已取消；1 = 停不掉，材料保留；2 = 回滚已经执行（脚本自删），无可取消。
# 回滚计时器进程是否还活着。不知道它在哪（既无 unit 也无 PID）时按活着处理，靠超时兜底。
safety_timer_process_alive() {
    local STATE
    if [ -n "${SAFETY_UNIT:-}" ]; then
        STATE=$(systemctl show -p ActiveState "$SAFETY_UNIT" 2>/dev/null || true)
        case "${STATE#ActiveState=}" in inactive|failed) return 1 ;; *) return 0 ;; esac
    fi
    if [ -n "${SAFETY_PID:-}" ]; then
        kill -0 "$SAFETY_PID" 2>/dev/null || return 1
        # 已退出但未回收的子进程 kill -0 仍成功，按已死处理
        ps -o stat= -p "$SAFETY_PID" 2>/dev/null | grep -q '^Z' && return 1
        return 0
    fi
    return 0
}

# 四种事务状态：倒计时中（可取消）、恢复中（不可取消，等它完成）、已回滚（脚本自删）、
# 恢复失败（脚本保留并留下 .failed）。最后一种绝不能当成“取消成功”把材料删掉。
cancel_safety_timer() {
    local I
    if [ -n "${SAFETY_SCRIPT:-}" ] && [ -f "${SAFETY_SCRIPT}.restoring" ]; then
        warn "自动回滚正在执行，无法取消；等待它完成..."
        for I in $(seq 1 "${QUENCH_RESTORE_WAIT:-120}"); do
            [ -f "${SAFETY_SCRIPT}.restoring" ] || break
            safety_timer_process_alive || break
            sleep 1
        done
        if [ -f "${SAFETY_SCRIPT}.restoring" ]; then
            if safety_timer_process_alive; then
                error "自动回滚仍在执行，未能等到结束；回滚材料全部保留"
            else
                error "自动回滚进程在恢复阶段中止，配置可能处于中间状态；回滚脚本与事务记录已保留：$SAFETY_SCRIPT"
                audit_action "自动回滚在恢复阶段中止，等待人工处理" FAILED
            fi
            return 1
        fi
    fi
    if [ -n "${SAFETY_SCRIPT:-}" ] && [ -f "$SAFETY_SCRIPT" ] && [ -f "${SAFETY_SCRIPT}.failed" ]; then
        error "自动回滚已执行但未成功，配置可能处于中间状态；回滚脚本与事务记录已保留：$SAFETY_SCRIPT"
        safety_rollback_failure_details "$SAFETY_SCRIPT"
        error "请先核对失败步骤与当前配置，不要反复执行整套回滚"
        audit_action "自动回滚执行失败，等待人工处理" FAILED
        return 1
    fi
    if [ -n "${SAFETY_SCRIPT:-}" ] && [ ! -f "$SAFETY_SCRIPT" ]; then
        # 脚本只会在回滚成功后自删：走到这里说明倒计时已到期并已恢复配置。
        # 此时报“已取消”会让用户以为新配置保住了。
        SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
        txn_record_end
        txn_lock_release
        return 2
    fi
    if [ -n "${SAFETY_SCRIPT:-}" ] && [ -f "$SAFETY_SCRIPT" ]; then
        if ! safety_stop_timer_process; then
            error "无法停止自动回滚计时器（${SAFETY_UNIT:-PID ${SAFETY_PID:-未知}}）"
            error "回滚脚本与事务记录已保留：$SAFETY_SCRIPT"
            error "它仍可能在倒计时结束后恢复配置，请立即人工确认"
            audit_action "取消自动回滚失败，计时器仍在运行" FAILED
            return 1
        fi
        # 停止请求与“进入恢复阶段”可能交错：停下来之后重新核对。
        # 脚本已自删 = 恢复已经执行完；脚本还在但留有阶段标记 = 恢复失败，材料保留。
        if [ ! -f "$SAFETY_SCRIPT" ]; then
            SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
            txn_record_end
            txn_lock_release
            return 2
        fi
        if [ -f "${SAFETY_SCRIPT}.restoring" ] || [ -f "${SAFETY_SCRIPT}.failed" ]; then
            error "自动回滚已执行但未成功，配置可能处于中间状态；回滚脚本与事务记录已保留：$SAFETY_SCRIPT"
            audit_action "自动回滚执行失败，等待人工处理" FAILED
            return 1
        fi
    fi
    rm -f "${SAFETY_SCRIPT:-}"
    SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
    txn_record_end
    txn_lock_release
}

# 旧脚本没有内建日志时也保存其未被内部重定向的错误；不改写旧脚本的恢复范围。
safety_execute_rollback() (
    local SCRIPT="$1"
    if (umask 077; : >> "$SCRIPT.log") && chmod 600 "$SCRIPT.log"; then
        bash "$SCRIPT" --now >> "$SCRIPT.log" 2>&1
    else
        warn "无法写入回滚日志，继续恢复并直接显示输出：$SCRIPT.log"
        bash "$SCRIPT" --now
    fi
)

safety_rollback_failure_details() {
    local SCRIPT="$1"
    if [ -f "$SCRIPT.log" ] && [ -s "$SCRIPT.log" ]; then
        error "回滚日志：$SCRIPT.log（末尾 20 行）"
        tail -n 20 "$SCRIPT.log"
    else
        warn "未记录到详细错误：旧版回滚脚本可能隐藏了输出，或日志无法写入；请保留脚本和快照"
    fi
}

# 立即执行回滚。顺序很重要，之前是反的：先删记录、放锁，再跑脚本，
# 而且不管跑没跑成都把脚本删掉——一旦回滚失败，恢复材料全没了，
# 上层还照着 safety_rollback_after_failure 的话术说“事务记录已保留”。
# 现在：确认计时器停住 -> 执行回滚 -> 只有成功才清理记录、放锁、删脚本。
safety_rollback_now() {
    local SCRIPT="${SAFETY_SCRIPT:-}" RC=0
    [ -n "$SCRIPT" ] && [ -f "$SCRIPT" ] || {
        SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
        return 0
    }
    if ! safety_stop_timer_process; then
        error "无法停止自动回滚计时器（${SAFETY_UNIT:-PID ${SAFETY_PID:-未知}}）"
        error "拒绝立即回滚以免执行两次；回滚脚本与事务记录已保留：$SCRIPT"
        audit_action "立即回滚前停止计时器失败" FAILED
        return 1
    fi
    safety_execute_rollback "$SCRIPT" || RC=$?
    if [ "$RC" -ne 0 ]; then
        audit_action "立即执行防断联回滚失败" FAILED
        error "自动回滚执行失败，回滚脚本与事务记录已保留：$SCRIPT"
        safety_rollback_failure_details "$SCRIPT"
        error "锁也保持持有，请立即检查当前 SSH 与网络配置"
        return "$RC"
    fi
    rm -f "$SCRIPT"
    SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
    txn_record_end
    txn_lock_release
    audit_action "立即执行防断联回滚" SUCCESS
}

confirm_change_preview() {
    local TITLE="$1"
    shift
    echo ""
    menu_div
    echo -e "  ${BOLD}变更预览：$TITLE${NC}"
    while [ "$#" -gt 0 ]; do echo -e "  ${YELLOW}•${NC} $1"; shift; done
    menu_div
    ui_read_yes_no CONFIRM "  确认应用以上变更？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$'
}

confirm_file_diff() {
    local OLD_FILE="$1" NEW_FILE="$2" TITLE="$3"
    echo ""
    menu_div
    echo -e "  ${BOLD}配置差异：$TITLE${NC}"
    if command -v diff >/dev/null 2>&1; then
        diff -u "$OLD_FILE" "$NEW_FILE" 2>/dev/null | sed -n '1,120p' || true
    else
        warn "系统没有 diff，无法显示逐行差异"
    fi
    menu_div
    ui_read_yes_no CONFIRM "  确认应用以上配置？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$'
}

config_backup_create() {
    local LABEL="${1:-manual}" QUIET="${2:-false}" TS FILE LIST
    TS=$(date +%Y%m%d_%H%M%S)
    mkdir -p "$QUENCH_BACKUP_DIR"
    chmod 700 "$QUENCH_DATA_DIR" "$QUENCH_BACKUP_DIR" 2>/dev/null || true
    FILE="$QUENCH_BACKUP_DIR/${TS}_${LABEL}.tar.gz"
    LIST=$(quench_mktemp)
    config_backup_paths > "$LIST"
    if [ ! -s "$LIST" ] || ! tar -czf "$FILE" -C / -T "$LIST" 2>/dev/null; then
        rm -f "$LIST" "$FILE"
        [ "$QUIET" = true ] || error "配置备份失败"
        return 1
    fi
    rm -f "$LIST"
    chmod 600 "$FILE"
    audit_action "创建配置备份 $(basename "$FILE")" SUCCESS
    config_backup_prune
    if [ "$QUIET" = true ]; then printf '%s\n' "$FILE"; else info "配置已备份：$FILE"; fi
}

config_backup_restore() {
    local FILE="$1"
    [ -f "$FILE" ] || { error "备份不存在"; return 1; }
    config_archive_validate "$FILE" || return 1
    warn "恢复将覆盖当前配置，并重启相关服务。"
    read -rp "  输入 RESTORE 确认恢复: " CONFIRM
    [ "$CONFIRM" = "RESTORE" ] || { warn "已取消"; return; }
    config_backup_create before_restore true >/dev/null || return 1
    safety_arm config_restore || return 1
    if ! config_archive_extract "$FILE"; then
        error "恢复失败，已保留恢复前快照"
        audit_action "恢复配置 $(basename "$FILE")" FAILED
        return 1
    fi
    if command -v sshd >/dev/null 2>&1 && ! sshd -t 2>/dev/null; then
        error "恢复后的 SSH 配置语法错误，请从 before_restore 快照恢复"
        audit_action "恢复配置 $(basename "$FILE") SSH校验失败" FAILED
        return 1
    fi
    restart_ssh 2>/dev/null || true
    command -v systemctl >/dev/null 2>&1 && systemctl restart systemd-resolved 2>/dev/null || true
    command -v nft >/dev/null 2>&1 && [ -f /etc/nftables.conf ] && nft -f /etc/nftables.conf 2>/dev/null || true
    [ -x /usr/local/libexec/quench-nft-forward-apply ] \
        && /usr/local/libexec/quench-nft-forward-apply >/dev/null 2>&1 || true
    audit_action "恢复配置 $(basename "$FILE")" SUCCESS
    info "配置恢复完成"
    safety_confirm
}

config_backup_menu() {
    while true; do
        print_header "配置备份与恢复"
        mkdir -p "$QUENCH_BACKUP_DIR"
        local FILES=() f i=1
        while IFS= read -r f; do FILES+=("$f"); done < <(find "$QUENCH_BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gz' 2>/dev/null | sort -r)
        for f in "${FILES[@]}"; do
            echo -e "  ${GREEN}[$i]${NC} $(basename "$f")  ${DIM}$(du -h "$f" 2>/dev/null | awk '{print $1}')${NC}"
            i=$((i+1))
        done
        [ "${#FILES[@]}" -eq 0 ] && echo -e "  ${DIM}暂无备份${NC}"
        menu_div
        menu_pair "c" "创建备份" "r" "恢复备份" "$GREEN" "$YELLOW"
        menu_pair "d" "删除备份" "0" "返回上级" "$RED" "$RED"
        read -rp "$(ui_prompt '选择操作: ')" CH
        case "$CH" in
            c|C) config_backup_create manual ;;
            r|R|d|D)
                [ "${#FILES[@]}" -gt 0 ] || { warn "暂无备份"; sleep 1; continue; }
                read -rp "  输入备份编号: " N
                echo "$N" | grep -qE '^[0-9]+$' || { warn "编号无效"; continue; }
                [ "$N" -ge 1 ] && [ "$N" -le "${#FILES[@]}" ] || { warn "编号无效"; continue; }
                if echo "$CH" | grep -qi '^r$'; then
                    config_backup_restore "${FILES[$((N-1))]}"
                else
                    rm -f "${FILES[$((N-1))]}" && audit_action "删除配置备份 $(basename "${FILES[$((N-1))]}")" SUCCESS
                fi
                ;;
            0) return ;;
            *) warn "无效选项" ;;
        esac
        ui_pause
    done
}

config_export_archive() {
    local TARGET="${1:-}" LABEL="${2:-export}" TMP_ARCHIVE
    local OLD_KEEP="$QUENCH_BACKUP_KEEP"
    QUENCH_BACKUP_KEEP=999999
    TMP_ARCHIVE=$(config_backup_create "export_${LABEL}" true)
    local RC=$?
    QUENCH_BACKUP_KEEP="$OLD_KEEP"
    [ "$RC" -eq 0 ] || return "$RC"
    if [ -z "$TARGET" ]; then
        printf '%s\n' "$TMP_ARCHIVE"
        return 0
    fi
    mkdir -p "$(dirname "$TARGET")" 2>/dev/null || { error "无法创建导出目录"; return 1; }
    if ! cp "$TMP_ARCHIVE" "$TARGET" 2>/dev/null; then
        error "导出失败"
        return 1
    fi
    chmod 600 "$TARGET" 2>/dev/null || true
    audit_action "导出配置到 $(basename "$TARGET")" SUCCESS
    info "配置已导出：$TARGET"
    printf '%s\n' "$TARGET"
}

config_import_archive() {
    local FILE="$1"
    [ -f "$FILE" ] || { error "导入包不存在"; return 1; }
    config_archive_validate "$FILE" || return 1
    config_backup_restore "$FILE"
}

config_transfer_menu() {
    while true; do
        print_header "配置导出 / 导入"
        ui_hint "适合迁移到新机器或把当前配置带走备份"
        echo ""; menu_div
        menu_item "1" "导出当前配置" "$GREEN"
        menu_item "2" "导入配置包" "$YELLOW"
        menu_item "0" "返回上级" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择操作 [0-2]: ')" CH
        case "$CH" in
            1)
                local TARGET ARCHIVE_NAME
                read -rp "$(ui_prompt '导出文件路径（默认 /root/quench-config-export.tar.gz）: ')" TARGET
                TARGET=${TARGET:-/root/quench-config-export.tar.gz}
                ARCHIVE_NAME="$(date +%Y%m%d_%H%M%S)_export"
                config_export_archive "$TARGET" "$ARCHIVE_NAME" || true
                ui_pause
                ;;
            2)
                local FILE
                read -rp "$(ui_prompt '输入要导入的 tar.gz 路径: ')" FILE
                config_import_archive "$FILE" || true
                ui_pause
                ;;
            0) return ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}

txn_pending_records() {
    find "$QUENCH_TXN_DIR" -maxdepth 1 -type f -name '*.txn' 2>/dev/null | sort
}

# 机器可读状态：
#   mine    = 本进程自己的记录（由 safety_confirm / cancel / rollback_now 处理）
#   running = 另一个 Quench 会话仍活着
#   restoring / failed = 有恢复阶段 / 失败标记；不等于仍在倒计时
#   armed   = 原会话已消失、没有阶段标记，脚本还在，计时器可能触发
#   stale   = 回滚脚本已不存在，记录只剩残骸
txn_record_state() {
    local FILE="$1" SCRIPT QPID
    SCRIPT=$(txn_record_field "$FILE" SCRIPT)
    QPID=$(txn_record_field "$FILE" QUENCH_PID)
    if [ -n "$QPID" ] && [ "$QPID" = "$$" ]; then
        echo mine
    elif [ -n "$QPID" ] && kill -0 "$QPID" 2>/dev/null; then
        echo running
    elif [ -n "$SCRIPT" ] && [ -f "$SCRIPT.restoring" ]; then
        echo restoring
    elif [ -n "$SCRIPT" ] && [ -f "$SCRIPT.failed" ]; then
        echo failed
    elif [ -n "$SCRIPT" ] && [ -f "$SCRIPT" ]; then
        echo armed
    else
        echo stale
    fi
}

txn_record_state_label() {
    case "$1" in
        mine)    echo "本次会话进行中" ;;
        running) echo "另一个 Quench 会话仍在运行" ;;
        restoring) echo "恢复中或曾被中断（恢复标记未清除）" ;;
        failed)  echo "回滚已失败，材料保留，请检查日志" ;;
        armed)   echo "回滚脚本仍在，可能仍会触发" ;;
        *)       echo "已失效（回滚脚本已消失）" ;;
    esac
}

# 开始新事务前核对磁盘上的遗留记录。锁只是进程内的 flock，会话断开即释放，
# 但那一笔的 systemd 计时器仍在跑。若不核对就放行，新配置写完确认之后，
# 旧回滚到期会把它覆盖回自己那份旧快照——这是最危险的一种交叉。
# 只清理 stale；恢复中 / 失败记录也必须阻断新变更，不能当作已完成。
txn_reconcile_stale() {
    local REC STATE LABEL BLOCKED=0
    while IFS= read -r REC; do
        [ -n "$REC" ] || continue
        STATE=$(txn_record_state "$REC")
        LABEL=$(txn_record_field "$REC" LABEL)
        case "$STATE" in
            mine) ;;
            stale) rm -f "$REC" ;;
            running)
                BLOCKED=1
                error "另一个 Quench 会话正在修改配置：${LABEL:-未知}"
                ;;
            armed)
                BLOCKED=1
                error "存在未确认的遗留变更：${LABEL:-未知}"
                error "它的自动回滚仍武装着，此时改配置会被它覆盖回旧快照"
                error "请先在「回滚中心 → 检查未完成的变更」中处置"
                ;;
            failed|restoring)
                BLOCKED=1
                error "遗留变更 ${LABEL:-未知}：$(txn_record_state_label "$STATE")"
                error "请先在「回滚中心 → 检查未完成的变更」中核对，不会自动删除恢复材料"
                ;;
        esac
    done < <(txn_pending_records)
    [ "$BLOCKED" = 0 ]
}

txn_review_menu() {
    local FILES=() FILE LABEL SCRIPT STARTED STATE INDEX CH SELECTED REMOVED HAD_LOCK
    while true; do
        print_header "未完成的配置变更"
        FILES=()
        while IFS= read -r FILE; do
            [ -n "$FILE" ] && FILES+=("$FILE")
        done < <(txn_pending_records)
        if [ "${#FILES[@]}" -eq 0 ]; then
            info "没有未完成的变更记录"
            ui_pause
            return 0
        fi
        ui_hint "这些记录表示未确认、失败或中断的配置变更，请先核对状态与日志"
        ui_hint "未结束的计时器仍可能触发；失败记录与恢复材料不会被自动删除"
        echo ""
        INDEX=1
        for FILE in "${FILES[@]}"; do
            LABEL=$(txn_record_field "$FILE" LABEL)
            STARTED=$(txn_record_field "$FILE" STARTED)
            STATE=$(txn_record_state "$FILE")
            SCRIPT=$(txn_record_field "$FILE" SCRIPT)
            case "$STATE" in
                mine|running)
                    STATE=$(txn_record_state_label "$STATE")
                    if [ -f "$SCRIPT.restoring" ]; then
                        STATE="${STATE}；$(txn_record_state_label restoring)"
                    elif [ -f "$SCRIPT.failed" ]; then
                        STATE="${STATE}；$(txn_record_state_label failed)"
                    fi ;;
                *) STATE=$(txn_record_state_label "$STATE") ;;
            esac
            echo -e "  ${GREEN}[$INDEX]${NC} ${BOLD}${LABEL:-未知}${NC}"
            echo -e "      ${DIM}开始：${NC}${STARTED:-未知}   ${DIM}状态：${NC}${STATE}"
            [ ! -f "$SCRIPT.log" ] || echo "      日志：$SCRIPT.log"
            INDEX=$((INDEX + 1))
        done
        echo ""; menu_div
        menu_item "1" "立即执行某条记录的回滚" "$YELLOW"
        menu_item "2" "清理已失效的记录" "$CYAN"
        menu_item "0" "返回上级" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择操作 [0-2]: ')" CH
        case "$CH" in
            1)
                read -rp "  输入要回滚的编号（回车取消）: " SELECTED
                [ -n "$SELECTED" ] || continue
                case "$SELECTED" in *[!0-9]*) error "编号无效"; ui_pause; continue ;; esac
                [ "$SELECTED" -ge 1 ] && [ "$SELECTED" -le "${#FILES[@]}" ] \
                    || { error "编号不存在"; ui_pause; continue; }
                FILE="${FILES[$((SELECTED - 1))]}"
                SCRIPT=$(txn_record_field "$FILE" SCRIPT)
                if [ -z "$SCRIPT" ] || [ ! -f "$SCRIPT" ]; then
                    error "该记录的回滚脚本已不存在，无法执行"
                    ui_pause
                    continue
                fi
                confirm_change_preview "立即执行遗留回滚" \
                    "记录：$(txn_record_field "$FILE" LABEL)" \
                    "将恢复该事务开始前保存的配置快照" || continue
                # 接管必须在事务锁内进行，并在锁内重新核对记录状态：原会话若还活着，
                # 它随时可能继续写入，这边恢复快照就是两个写入者互相覆盖。
                # 只允许接管已经结束的会话（进程不在了）留下的记录。
                HAD_LOCK="$QUENCH_TXN_LOCK_HELD"
                if ! txn_lock_acquire; then
                    error "无法取得配置锁，拒绝接管：原会话可能仍在修改配置"
                    ui_pause
                    continue
                fi
                case "$(txn_record_state "$FILE")" in
                    mine)
                        [ "$HAD_LOCK" = 1 ] || txn_lock_release
                        error "这是本会话自己的未确认变更，请在原流程中确认或回滚"
                        ui_pause
                        continue
                        ;;
                    running)
                        [ "$HAD_LOCK" = 1 ] || txn_lock_release
                        error "该记录所属的 Quench 会话（PID $(txn_record_field "$FILE" QUENCH_PID)）仍在运行，只能接管已结束会话的记录"
                        ui_pause
                        continue
                        ;;
                esac
                # 必须先停掉这笔事务自己的计时器：否则脚本会被执行两次——
                # 一次是现在手动跑，一次是原 unit 倒计时到期后自己跑。
                if ! safety_stop_timer_process \
                    "$(txn_record_field "$FILE" UNIT)" "$(txn_record_field "$FILE" TIMER_PID)" "$SCRIPT"; then
                    [ "$HAD_LOCK" = 1 ] || txn_lock_release
                    error "无法停止该记录的回滚计时器，拒绝手动执行以免回滚两次"
                    ui_pause
                    continue
                fi
                if safety_execute_rollback "$SCRIPT"; then
                    rm -f "$FILE"
                    audit_action "手动执行遗留回滚 $(basename "$FILE")" SUCCESS
                    info "回滚已执行 ✓"
                else
                    audit_action "手动执行遗留回滚 $(basename "$FILE")" FAILED
                    error "回滚执行失败，请立即人工检查当前配置"
                    safety_rollback_failure_details "$SCRIPT"
                fi
                [ "$HAD_LOCK" = 1 ] || txn_lock_release
                ui_pause
                ;;
            2)
                REMOVED=0
                for FILE in "${FILES[@]}"; do
                    SCRIPT=$(txn_record_field "$FILE" SCRIPT)
                    # 即使脚本被外部移走，阶段标记仍代表未解决的失败，不能静默清理。
                    [ ! -f "$SCRIPT.failed" ] && [ ! -f "$SCRIPT.restoring" ] || continue
                    if [ -n "$SCRIPT" ] && [ -f "$SCRIPT" ]; then
                        continue
                    fi
                    rm -f "$FILE" && REMOVED=$((REMOVED + 1))
                done
                info "已清理 ${REMOVED} 条失效记录"
                [ "$REMOVED" -eq 0 ] || audit_action "清理 ${REMOVED} 条失效变更记录" SUCCESS
                ui_pause
                ;;
            0) return ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}

rollback_center_menu() {
    while true; do
        local BACKUP_COUNT VERSION_COUNT LATEST_BACKUP LATEST_VERSION TXN_COUNT
        BACKUP_COUNT=$(find "$QUENCH_BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gz' 2>/dev/null | wc -l | tr -d ' ')
        VERSION_COUNT=$(find "$QUENCH_VERSION_DIR" -maxdepth 1 -type f -name '*.sh' 2>/dev/null | wc -l | tr -d ' ')
        LATEST_BACKUP=$(find "$QUENCH_BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gz' 2>/dev/null | sort -r | head -1)
        LATEST_VERSION=$(find "$QUENCH_VERSION_DIR" -maxdepth 1 -type f -name '*.sh' 2>/dev/null | sort -r | head -1)
        print_header "统一回滚中心"
        [ -n "$LATEST_BACKUP" ] && LATEST_BACKUP="${LATEST_BACKUP##*/}" || LATEST_BACKUP="无"
        [ -n "$LATEST_VERSION" ] && LATEST_VERSION="${LATEST_VERSION##*/}" || LATEST_VERSION="无"
        echo -e "  备份包：${BOLD}${BACKUP_COUNT:-0}${NC}   最新配置：${BOLD}${LATEST_BACKUP}${NC}"
        echo -e "  版本包：${BOLD}${VERSION_COUNT:-0}${NC}   最新脚本：${BOLD}${LATEST_VERSION}${NC}"
        TXN_COUNT=$(txn_pending_records | wc -l | tr -d ' ')
        [ "${TXN_COUNT:-0}" -eq 0 ] \
            || echo -e "  ${YELLOW}未完成的变更记录：${BOLD}${TXN_COUNT}${NC}${YELLOW}（见选项 4）${NC}"
        echo ""; menu_div
        menu_item "1" "配置备份与恢复" "$GREEN"
        menu_item "2" "配置导出 / 导入" "$CYAN"
        menu_item "3" "脚本版本回滚" "$YELLOW"
        menu_item "4" "检查未完成的变更" "$CYAN"
        menu_item "0" "返回上级" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择操作 [0-4]: ')" CH
        case "$CH" in
            1) config_backup_menu ;;
            2) config_transfer_menu ;;
            3) self_rollback ;;
            4) txn_review_menu ;;
            0) return ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}


# 锁与遗留事务核对集中在这里，主体任何一处早退都由这里归还锁。
# 之前主体里散落着多个 return 1（路径校验、快照失败、脚本生成失败），
# 走到那些分支锁就永久留在本进程手里，后续所有变更都会被自己挡住。
safety_arm() {
    txn_lock_acquire || return 1
    if ! txn_reconcile_stale; then
        txn_lock_release
        return 1
    fi
    if safety_arm_locked "$@"; then
        return 0
    fi
    txn_lock_release
    return 1
}

safety_arm_locked() {
    local LABEL="$1" SNAP SCRIPT UFW_STATE="inactive" FIREWALLD_STATE="inactive"
    local SCOPE=full UFW_STATUS
    local DELAY="${SAFETY_DELAY_SECONDS:-180}" RESTORE_ROOT="${CONFIG_RESTORE_ROOT:-/}"
    local RESOLV_IMMUTABLE="inactive" PATH_VALUE TARGET ROOTS_Q="" ROOT_ITEM ROOT_ITEM_Q
    local SNAP_Q SCRIPT_Q ROOT_Q LABEL_Q RESOLV_Q PROLOGUE
    local SYSCTL_RUNTIME="" DNS_BACKEND="static" DNS_IFACE="" DNS_EXPECTED="" DNS_FN="" DNS_IFACE_Q RESOLV_FILE_Q
    shift
    case "$LABEL" in
        ssh_login) SCOPE=ssh_login ;;
        ufw|ufw_install|ssh_firewall_mode) SCOPE=ufw ;;
    esac
    [[ "$DELAY" =~ ^[0-9]+$ ]] && [ "$DELAY" -ge 1 ] || DELAY=180
    if safety_timer_pending; then
        warn "检测到上一笔未确认的网络变更，先恢复上一笔配置"
        safety_rollback_now || return 1
        # 上一笔回滚成功即代表那笔事务结束，safety_rollback_now 会释放锁。
        # 本笔必须重新持有，否则接下来整段变更是在无锁状态下进行的。
        txn_lock_acquire || return 1
    fi
    for PATH_VALUE in "$@"; do
        case "$PATH_VALUE" in
            --sysctl-runtime=*)
                # 事务开始前采集的 sysctl 运行值（key|value 每行一条），嵌进回滚脚本逐项恢复。
                # sysctl --system 只加载现存配置，被删掉的配置声明过的参数不会自动回到旧值。
                SYSCTL_RUNTIME=$(grep -E '^[A-Za-z0-9_./-]+\|[A-Za-z0-9_. -]*$' "${PATH_VALUE#*=}" 2>/dev/null || true)
                continue
                ;;
        esac
        config_path_allowed "$PATH_VALUE" || {
            error "拒绝将非 Quench 配置路径加入回滚：$PATH_VALUE"
            return 1
        }
    done
    # DNS 运行态：记下快照时的后端和实际生效的上游。回滚只恢复文件是不够的，
    # 后端不重新读取（resolvconf -u / 重启 resolved）实际 DNS 还是新值；恢复后按同一套逻辑核对。
    if [ "$RESTORE_ROOT" = / ] && [ "$SCOPE" = full ]; then
        DNS_BACKEND=$(dns_backend_detect 2>/dev/null || true)
        case "$DNS_BACKEND" in ''|*[!A-Za-z-]*) DNS_BACKEND=static ;; esac
        DNS_IFACE=$(dns_nm_default_iface 2>/dev/null || true)
        DNS_EXPECTED=$(dns_effective_servers "$DNS_BACKEND" "$DNS_IFACE" 2>/dev/null | grep -E '^[0-9A-Fa-f:.]+$' | tr '\n' ' ')
        DNS_FN=$(dns_effective_servers_function)
    fi
    # 允许根列表嵌进回滚脚本：快照里没有的根在回滚时删除（快照时它不存在），
    # 这一步取代了原来按调用方传入路径逐条生成的 rm 行和两处 sysctl.d 特判。
    while IFS= read -r ROOT_ITEM; do
        [ -n "$ROOT_ITEM" ] || continue
        printf -v ROOT_ITEM_Q '%q' "$ROOT_ITEM"
        ROOTS_Q="$ROOTS_Q $ROOT_ITEM_Q"
    done < <(safety_scope_roots "$LABEL")
    SNAP=$(config_backup_create "safety_${LABEL}" true) || return 1
    if [ "$SCOPE" = full ] && [ "$RESTORE_ROOT" = / ] && command -v lsattr >/dev/null 2>&1 \
        && lsattr -d /etc/resolv.conf 2>/dev/null | awk '{print $1}' | grep -q i; then
        RESOLV_IMMUTABLE="active"
    fi
    if [ "$SCOPE" = ufw ]; then
        # 读取失败不能被当成 inactive，否则回滚会错误地关闭一个原本活跃的防火墙。
        UFW_STATUS=$(LC_ALL=C ufw status) || { error "无法读取 UFW 当前状态，拒绝开始变更"; return 1; }
        case "$UFW_STATUS" in
            *'Status: active'*) UFW_STATE=active ;;
            *'Status: inactive'*) UFW_STATE=inactive ;;
            *) error "无法识别 UFW 当前状态，拒绝开始变更"; return 1 ;;
        esac
    elif [ "$SCOPE" = full ]; then
        command -v ufw >/dev/null 2>&1 && LC_ALL=C ufw status 2>/dev/null | grep -q 'Status: active' && UFW_STATE="active"
        svc_is_active firewalld && FIREWALLD_STATE="active"
    fi
    SCRIPT="$QUENCH_DATA_DIR/rollback_$$_$(date +%s)_${RANDOM}.sh"
    mkdir -p "$QUENCH_DATA_DIR"
    if [ "$RESTORE_ROOT" = / ]; then TARGET=/etc/resolv.conf; else TARGET="${RESTORE_ROOT%/}/etc/resolv.conf"; fi
    printf -v SNAP_Q '%q' "$SNAP"
    printf -v SCRIPT_Q '%q' "$SCRIPT"
    printf -v ROOT_Q '%q' "$RESTORE_ROOT"
    printf -v LABEL_Q '%q' "$LABEL"
    printf -v RESOLV_Q '%q' "$TARGET"
    printf -v DNS_IFACE_Q '%q' "$DNS_IFACE"
    printf -v RESOLV_FILE_Q '%q' "$(dns_resolv_file)"
    PROLOGUE=$(safety_script_prologue "$SCRIPT" "$DELAY") || return 1
    cat > "$SCRIPT" <<ROLLBACK_EOF
$PROLOGUE
$DNS_FN
quench_rollback_ssh() {
    rollback_step "SSH 配置语法检查"
    if ! command -v sshd >/dev/null 2>&1; then
        rollback_fail "找不到 sshd，无法验证 SSH 恢复"
    elif sshd -t; then
        rollback_step "重启 SSH 服务"
        systemctl restart ssh || systemctl restart sshd \\
            || service ssh restart || service sshd restart || rollback_fail
    else
        rollback_fail
    fi
}
quench_rollback_ufw() {
    rollback_step "恢复 UFW 运行状态：$UFW_STATE"
    if [ '$UFW_STATE' = active ]; then
        ufw --force enable || rollback_fail
    else
        ufw --force disable || rollback_fail
    fi
    rollback_step "验证 UFW 运行状态：$UFW_STATE"
    UFW_STATUS=\$(LC_ALL=C ufw status) || { rollback_fail; return; }
    printf '%s\n' "\$UFW_STATUS" | grep -qx 'Status: $UFW_STATE' || rollback_fail
}
if [ '$SCOPE' = full ]; then chattr -i $RESOLV_Q >/dev/null 2>&1 || true; fi
# 精确恢复，与配置导入同一语义。原来是 tar -xzf 直接解压合并：快照之后新增的文件
# （例如导入带来的 sshd_config.d/99-deny.conf）会留下，回滚后的状态并不等于快照。
# 快照里有的根整个替换，快照里没有的允许根删除（快照时它就不存在）；目录先在同一
# 文件系统复制好再切换，复制失败原目录不动。
RC=0
rollback_step "创建解包目录"
STAGE=\$(mktemp -d "\${TMPDIR:-/tmp}/quench-rollback.XXXXXX") || exit 1
rollback_step "解包配置快照"
tar -xzf $SNAP_Q -C "\$STAGE" || { rollback_fail; rm -rf "\$STAGE"; exit 1; }
for ROOT in $ROOTS_Q; do
    SRC="\$STAGE/\$ROOT"
    DEST="${RESTORE_ROOT%/}/\$ROOT"
    rollback_step "恢复文件：\$DEST"
    if [ -e "\$SRC" ] || [ -L "\$SRC" ]; then
        mkdir -p "\$(dirname "\$DEST")" || { rollback_fail; continue; }
        rm -rf "\$DEST.quench-new" "\$DEST.quench-old" || { rollback_fail; continue; }
        if [ -d "\$SRC" ] && [ ! -L "\$SRC" ]; then
            # 目录不能 rename 覆盖，只能两步：复制好 -> 挪走旧的 -> 换上新的
            cp -a "\$SRC" "\$DEST.quench-new" || { rm -rf "\$DEST.quench-new"; rollback_fail; continue; }
            if [ -e "\$DEST" ] || [ -L "\$DEST" ]; then mv "\$DEST" "\$DEST.quench-old" || { rm -rf "\$DEST.quench-new"; rollback_fail; continue; }; fi
            if mv "\$DEST.quench-new" "\$DEST"; then rm -rf "\$DEST.quench-old" || rollback_fail
            else [ ! -e "\$DEST.quench-old" ] || mv "\$DEST.quench-old" "\$DEST"; rm -rf "\$DEST.quench-new"; rollback_fail
            fi
        else
            # 普通文件：同目录一次 rename 直接覆盖，主路径任何时刻都存在。
            # 目标当前是目录（导入把文件换成了目录）时 rename 会把文件挪进目录里，
            # 只能像目录那样两步切换。
            cp -a "\$SRC" "\$DEST.quench-new" || { rm -f "\$DEST.quench-new"; rollback_fail; continue; }
            if [ -d "\$DEST" ] && [ ! -L "\$DEST" ]; then
                mv "\$DEST" "\$DEST.quench-old" || { rm -f "\$DEST.quench-new"; rollback_fail; continue; }
                if mv "\$DEST.quench-new" "\$DEST"; then rm -rf "\$DEST.quench-old" || rollback_fail
                else mv "\$DEST.quench-old" "\$DEST"; rm -f "\$DEST.quench-new"; rollback_fail
                fi
            else
                mv -f "\$DEST.quench-new" "\$DEST" || { rm -f "\$DEST.quench-new"; rollback_fail; }
            fi
        fi
    else
        # 快照里没有 = 快照时不存在；删不掉就没有恢复到快照状态，必须计入
        if [ '$SCOPE' = ssh_login ]; then
            rollback_fail "快照缺少 SSH 主配置，拒绝删除现有配置：\$DEST"
        else
            rm -rf "\$DEST" || rollback_fail
            if [ -e "\$DEST" ] || [ -L "\$DEST" ]; then rollback_fail; fi
        fi
    fi
done
rm -rf "\$STAGE"
if [ '$RESOLV_IMMUTABLE' = active ]; then chattr +i $RESOLV_Q >/dev/null 2>&1 || true; fi
if [ $ROOT_Q != / ]; then rollback_finish "\$RC"; fi
# 局部事务不刷新任何无关组件；文件未恢复成功时，不加载可能不完整的配置。
case '$SCOPE' in
    ssh_login)
        if [ "\$RC" -eq 0 ]; then quench_rollback_ssh; fi
        rollback_finish "\$RC" ;;
    ufw)
        if [ "\$RC" -eq 0 ]; then quench_rollback_ufw; fi
        rollback_finish "\$RC" ;;
esac
# RC 汇总必要步骤的结果（延续上面文件恢复的结果）。原来这些全是 || true，任何一步
# 失败都被吞掉，脚本照样记录成功并删掉自己，调用方据此认为回滚已完成。
# 只统计该组件确实存在时的失败；组件本来就没装不算失败。
if command -v sysctl >/dev/null 2>&1; then
    rollback_step "加载 sysctl 配置"
    sysctl --system || rollback_fail
    # 逐项恢复事务开始前采集的运行值并回读核对（列表为空时什么都不做）
    while IFS='|' read -r KEY VALUE; do
        [ -n "\$KEY" ] || continue
        rollback_step "恢复并验证 sysctl：\$KEY"
        sysctl -w "\$KEY=\$VALUE" || rollback_fail
        [ "\$(sysctl -n "\$KEY")" = "\$VALUE" ] || rollback_fail
    done <<'SYSCTL_RUNTIME_EOF'
$SYSCTL_RUNTIME
SYSCTL_RUNTIME_EOF
fi
if command -v sshd >/dev/null 2>&1; then
    quench_rollback_ssh
fi
# DNS：按快照时的后端刷新运行态（失败计入 RC），再核对实际生效的上游——
# 与 DNS 模块同一条判定：快照时的上游至少有一个仍在生效列表里。
rollback_step "刷新 DNS 后端：$DNS_BACKEND"
case "$DNS_BACKEND" in
    resolvconf) resolvconf -u || rollback_fail ;;
    systemd-resolved)
        systemctl restart systemd-resolved || rollback_fail
        resolvectl flush-caches >/dev/null 2>&1 || true
        ;;
    NetworkManager) systemctl restart NetworkManager || rollback_fail ;;
esac
if [ -n "$DNS_EXPECTED" ]; then
    rollback_step "验证 DNS 上游"
    DNS_EFFECTIVE=\$(quench_dns_effective "$DNS_BACKEND" $DNS_IFACE_Q $RESOLV_FILE_Q)
    DNS_OK=0
    for S in $DNS_EXPECTED; do printf '%s\n' "\$DNS_EFFECTIVE" | grep -Fxq "\$S" && DNS_OK=1; done
    [ "\$DNS_OK" -eq 1 ] || rollback_fail "DNS 上游不匹配：期望至少一个 [$DNS_EXPECTED]，实际 [\$DNS_EFFECTIVE]"
fi
if command -v ufw >/dev/null 2>&1; then
    quench_rollback_ufw
fi
if command -v firewall-cmd >/dev/null 2>&1; then
    rollback_step "恢复 firewalld 运行状态：$FIREWALLD_STATE"
    if [ '$FIREWALLD_STATE' = active ]; then
        systemctl start firewalld || rollback_fail
    else
        systemctl stop firewalld || rollback_fail
    fi
    firewall-cmd --reload >/dev/null 2>&1 || true
fi
if command -v nft >/dev/null 2>&1 && [ -f /etc/nftables.conf ]; then
    rollback_step "加载 nftables 配置"
    nft -f /etc/nftables.conf || rollback_fail
fi
if [ -x /usr/local/libexec/quench-nft-forward-apply ]; then
    rollback_step "恢复 Quench NFT 转发"
    /usr/local/libexec/quench-nft-forward-apply || rollback_fail
fi
if [ "\$RC" -eq 0 ]; then
    logger -t quench "未确认连接，已自动恢复 $LABEL_Q 配置"
else
    logger -t quench "自动恢复过程中有步骤失败，回滚脚本已保留：$SCRIPT_Q"
fi
rollback_finish "\$RC"
ROLLBACK_EOF
    chmod 700 "$SCRIPT"
    safety_launch_timer "$SCRIPT" \
        || { rm -f "$SCRIPT"; error "无法启动防断联回滚计时器"; return 1; }
    txn_record_begin "$LABEL" "$SCRIPT" "$SNAP" || {
        safety_stop_timer_process || true
        rm -f "$SCRIPT"
        SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
        return 1
    }
    audit_action "启动防断联保护 $LABEL" SUCCESS
    warn "防断联保护已启动：${DELAY} 秒内未确认将自动恢复。"
}

# 变更失败后如何处置安全网。两种语义必须分开：
#   restored    已确认恢复到变更前状态 -> 可以取消计时器
#   unverified  恢复未确认            -> 必须保留计时器、快照与事务记录
# 以前所有失败路径一律 cancel_safety_timer，恢复失败时反而把唯一的兜底撤掉了。
safety_release_after_failure() {
    case "${1:-unverified}" in
        restored)
            cancel_safety_timer || return 1
            ;;
        *)
            warn "恢复结果未确认，自动回滚计时器保持运行"
            warn "快照与事务记录已保留，可在「回滚中心 → 检查未完成的变更」处置"
            audit_action "变更失败且恢复未确认，保留自动回滚" FAILED
            ;;
    esac
    return 0
}

# 变更已经落到系统上却失败了：立即执行快照回滚，而不是只把计时器取消掉。
safety_rollback_after_failure() {
    if safety_rollback_now; then
        return 0
    fi
    error "自动回滚执行失败，快照与事务记录已保留，请立即人工检查"
    return 1
}

safety_confirm() {
    [ -n "${SAFETY_SCRIPT:-}" ] && [ -f "$SAFETY_SCRIPT" ] || {
        SAFETY_PID="" SAFETY_SCRIPT="" SAFETY_UNIT=""
        txn_record_end
        txn_lock_release
        warn "自动回滚计时器已结束；请重新检查当前连接与配置状态"
        return 1
    }
    echo ""
    warn "请保持当前连接，并用新终端确认 SSH 和网络正常。"
    ui_hint "输入有误会重新询问，但自动回滚倒计时不会暂停或延长。"
    ui_read_yes_no OK "  确认连接正常，取消自动回滚？(y/N): " n || {
        warn "未确认连接，自动回滚保护不会取消；请保持旧连接并检查配置状态。"
        return 1
    }
    if echo "$OK" | grep -qiE '^y(es)?$'; then
        # 等待输入期间倒计时可能已经到期并回滚：必须在取消前重新核对，
        # 否则这里会对一个已经不存在的计时器说“已取消”。
        cancel_safety_timer
        case $? in
            0)
                audit_action "确认连接正常，取消自动回滚" SUCCESS
                info "已取消自动回滚"
                ;;
            2)
                audit_action "确认前自动回滚已到期执行" FAILED
                error "自动回滚已在等待确认期间执行，配置已恢复到变更前的状态；本次变更未保留"
                return 1
                ;;
            *) return 1 ;;
        esac
    else
        warn "自动回滚仍在计时，请勿关闭旧连接。"
    fi
}

security_audit() {
    print_header "系统安全体检"
    local WARNINGS=0 VALUE PORT
    echo -e "  ${BOLD}SSH${NC}"
    VALUE=$(get_config PasswordAuthentication)
    if [ "$VALUE" = no ]; then info "密码登录已关闭"; else warn "密码登录未关闭"; WARNINGS=$((WARNINGS+1)); fi
    VALUE=$(get_config PermitRootLogin)
    if [ "$VALUE" = no ] || [ "$VALUE" = prohibit-password ]; then info "root 密码登录已限制"; else warn "root 密码登录允许"; WARNINGS=$((WARNINGS+1)); fi
    VALUE=$(get_config PermitEmptyPasswords)
    if [ "$VALUE" = yes ]; then warn "允许空密码登录"; WARNINGS=$((WARNINGS+1)); else info "未允许空密码登录"; fi
    if command -v sshd >/dev/null 2>&1 && sshd -t 2>/dev/null; then info "sshd 配置语法正常"; else warn "无法通过 sshd 配置检查"; WARNINGS=$((WARNINGS+1)); fi
    echo ""; echo -e "  ${BOLD}网络与服务${NC}"
    PORT=$(get_config Port); PORT=${PORT:-22}
    echo -e "  SSH 端口：${BOLD}$PORT${NC}"
    local FW_CHECK; FW_CHECK=$(fw_detect)
    if [ "$FW_CHECK" != none ] && [ "$(fw_running "$FW_CHECK")" = active ]; then info "防火墙运行中"; else warn "防火墙未运行"; WARNINGS=$((WARNINGS+1)); fi
    if [ "$(f2b_status)" = running ]; then info "Fail2ban 运行中"; else warn "Fail2ban 未运行"; WARNINGS=$((WARNINGS+1)); fi
    command -v ss >/dev/null 2>&1 && { echo -e "  ${DIM}公网监听端口：${NC}"; ss -H -lntup 2>/dev/null | awk '$5 ~ /(^|\]):[0-9]+$/ {print "    " $5 "  " $7}' | sort -u | head -20; }
    echo ""; echo -e "  ${BOLD}账户与更新${NC}"
    local UID0; UID0=$(awk -F: '$3==0 {print $1}' /etc/passwd | paste -sd, -)
    if [ "$UID0" = root ]; then info "未发现额外 UID 0 账户"; else warn "UID 0 账户：$UID0"; WARNINGS=$((WARNINGS+1)); fi
    if command -v apt-get >/dev/null 2>&1; then
        local UPDATES; UPDATES=$(apt list --upgradable 2>/dev/null | tail -n +2 | wc -l)
        if [ "$UPDATES" -eq 0 ]; then info "未发现待更新软件包"; else warn "有 $UPDATES 个软件包可更新"; WARNINGS=$((WARNINGS+1)); fi
    fi
    echo ""; menu_div
    if [ "$WARNINGS" -eq 0 ]; then info "未发现明显风险"; else warn "发现 $WARNINGS 项需要关注"; fi
    audit_action "执行系统安全体检，警告 $WARNINGS 项" SUCCESS
}

login_security_logs() {
    while true; do
        print_header "登录记录与安全日志"
        menu_pair "1" "最近成功登录" "2" "最近失败登录"
        menu_pair "3" "当前在线会话" "4" "SSH 安全日志"
        menu_pair "5" "Fail2ban 封禁状态" "0" "返回上级" "$GREEN" "$RED"
        read -rp "$(ui_prompt '选择记录 [0-5]: ')" CH
        case "$CH" in
            1) last -ai 2>/dev/null | head -30 ;;
            2) if command -v lastb >/dev/null 2>&1; then lastb -ai 2>/dev/null | head -30; else warn "系统没有 lastb 数据"; fi ;;
            3) who -uH 2>/dev/null; echo ""; w 2>/dev/null ;;
            4) if command -v journalctl >/dev/null 2>&1; then journalctl -u ssh -u sshd --since '24 hours ago' --no-pager 2>/dev/null | tail -80; else grep -Ei 'sshd.*(accepted|failed|invalid)' /var/log/auth.log /var/log/secure 2>/dev/null | tail -80; fi ;;
            5) fail2ban-client status 2>/dev/null || warn "Fail2ban 未运行" ;;
            0) return ;;
            *) warn "无效选项"; continue ;;
        esac
        audit_action "查看登录安全日志选项 $CH" SUCCESS
        ui_pause
    done
}

network_diagnostics() {
    print_header "网络诊断工具箱"
    local TARGET
    read -rp "  目标域名或 IP（默认 1.1.1.1）: " TARGET
    TARGET=${TARGET:-1.1.1.1}
    echo ""; echo -e "  ${BOLD}地址与默认路由${NC}"
    ip -brief address 2>/dev/null || ip addr 2>/dev/null | head -40
    ip route 2>/dev/null | head -10
    ip -6 route 2>/dev/null | head -10
    echo ""; echo -e "  ${BOLD}DNS 解析${NC}"
    if command -v getent >/dev/null 2>&1; then getent ahosts "$TARGET" 2>/dev/null | head -8; else nslookup "$TARGET" 2>/dev/null | head -15; fi
    echo ""; echo -e "  ${BOLD}连通性${NC}"
    ping -c 4 -W 2 "$TARGET" 2>/dev/null || warn "IPv4/默认协议 Ping 失败"
    command -v ping6 >/dev/null 2>&1 && ping6 -c 2 -W 2 "$TARGET" 2>/dev/null || true
    echo ""; echo -e "  ${BOLD}公网出口${NC}"
    command -v curl >/dev/null 2>&1 && { printf '  IPv4: '; curl -4 -fsS --max-time 5 https://api.ipify.org 2>/dev/null || echo "不可用"; echo ""; printf '  IPv6: '; curl -6 -fsS --max-time 5 https://api64.ipify.org 2>/dev/null || echo "不可用"; echo ""; }
    echo ""; echo -e "  ${BOLD}MTU 探测${NC}"
    if ping -c 1 -W 2 -M "do" -s 1472 "$TARGET" >/dev/null 2>&1; then info "路径 MTU 至少为 1500"; else warn "1500 MTU 探测失败，可能需要降低 MTU"; fi
    audit_action "网络诊断 $TARGET" SUCCESS
}

audit_log_view() {
    print_header "脚本操作记录"
    if [ -s "$QUENCH_AUDIT_LOG" ]; then
        tail -100 "$QUENCH_AUDIT_LOG" | column -t -s $'\t' 2>/dev/null || tail -100 "$QUENCH_AUDIT_LOG"
    else
        warn "暂无操作记录"
    fi
}

resource_health_check() {
    print_header "系统资源与健康检查"
    local CPU_COUNT LOAD MEM_TOTAL MEM_AVAIL MEM_USED
    CPU_COUNT=$(getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null || echo 1)
    LOAD=$(awk '{print $1, $2, $3}' /proc/loadavg 2>/dev/null || uptime)
    MEM_TOTAL=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null)
    MEM_AVAIL=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo 2>/dev/null)
    MEM_TOTAL=${MEM_TOTAL:-0}; MEM_AVAIL=${MEM_AVAIL:-0}; MEM_USED=$((MEM_TOTAL-MEM_AVAIL))

    echo -e "  ${BOLD}概览${NC}"
    echo -e "  运行时间：$(uptime -p 2>/dev/null || uptime 2>/dev/null)"
    echo -e "  CPU：${CPU_COUNT} 核   负载：${LOAD}"
    if [ "$MEM_TOTAL" -gt 0 ]; then
        printf '  内存：%.1f / %.1f MiB（%.0f%%）\n' \
            "$(awk "BEGIN {print $MEM_USED/1024}")" "$(awk "BEGIN {print $MEM_TOTAL/1024}")" \
            "$(awk "BEGIN {print $MEM_USED*100/$MEM_TOTAL}")"
    fi
    echo ""; echo -e "  ${BOLD}磁盘空间${NC}"
    df -hP 2>/dev/null | awk 'NR==1 || $1 ~ /^\/dev\// {print "  " $0}'
    echo ""; echo -e "  ${BOLD}inode 使用${NC}"
    df -iP 2>/dev/null | awk 'NR==1 || $1 ~ /^\/dev\// {print "  " $0}'
    echo ""; echo -e "  ${BOLD}网络连接${NC}"
    if command -v ss >/dev/null 2>&1; then ss -s 2>/dev/null | sed 's/^/  /'; else netstat -s 2>/dev/null | head -12 | sed 's/^/  /'; fi
    echo ""; echo -e "  ${BOLD}资源占用最高的进程${NC}"
    ps aux 2>/dev/null | awk 'NR==1 {print; next} {print}' | sort -rk3 | head -6 | sed 's/^/  /'
    if command -v systemctl >/dev/null 2>&1; then
        echo ""; echo -e "  ${BOLD}失败的 systemd 服务${NC}"
        systemctl --failed --no-pager --plain 2>/dev/null | sed -n '1,15p' | sed 's/^/  /'
    fi
    echo ""; echo -e "  ${BOLD}时间与 NTP${NC}"
    ts_time_health_inline || true
    audit_action "执行系统资源健康检查" SUCCESS
}

config_health_check() {
    print_header "配置体检"
    local WARNINGS=0
    echo -e "  ${BOLD}脚本基础${NC}"
    if [ -x "${LOCAL_SCRIPT:-/usr/local/bin/vps-quench}" ]; then info "本地脚本可执行"; else warn "本地脚本不可执行或不存在"; WARNINGS=$((WARNINGS+1)); fi
    if [ -f "$QUENCH_AUDIT_LOG" ]; then info "审计日志存在"; else warn "审计日志尚未生成"; fi
    if command -v bash >/dev/null 2>&1; then info "bash 已可用"; else warn "未检测到 bash"; WARNINGS=$((WARNINGS+1)); fi

    echo ""; echo -e "  ${BOLD}系统服务${NC}"
    if command -v sshd >/dev/null 2>&1 && sshd -t 2>/dev/null; then info "SSH 配置语法正常"; else warn "SSH 配置语法检查失败"; WARNINGS=$((WARNINGS+1)); fi
    if systemd_available; then
        if systemctl is-active --quiet ssh 2>/dev/null || systemctl is-active --quiet sshd 2>/dev/null; then info "SSH 服务运行中"; else warn "SSH 服务未运行"; WARNINGS=$((WARNINGS+1)); fi
        if command -v fail2ban-client >/dev/null 2>&1; then
            if [ "$(f2b_status 2>/dev/null || echo stopped)" = running ]; then info "Fail2ban 正常"; else warn "Fail2ban 未运行"; WARNINGS=$((WARNINGS+1)); fi
        fi
    fi

    echo ""; echo -e "  ${BOLD}更新与备份${NC}"
    if [ -f "${LOCAL_SCRIPT:-/usr/local/bin/vps-quench}.sha256" ]; then info "更新校验文件存在"; else warn "本地校验文件不存在"; fi
    if [ -d "$QUENCH_VERSION_DIR" ]; then info "历史版本目录存在"; else warn "历史版本目录不存在"; fi
    if [ -d "$QUENCH_BACKUP_DIR" ]; then info "配置备份目录存在"; else warn "配置备份目录不存在"; fi

    echo ""; menu_div
    if [ "$WARNINGS" -eq 0 ]; then info "未发现明显配置问题"; else warn "发现 $WARNINGS 项需要关注"; fi
    audit_action "执行配置体检，警告 $WARNINGS 项" SUCCESS
}

diagnostic_bundle_create() {
    print_header "生成诊断包"
    local OUTDIR DIAG_DIR BUNDLE
    OUTDIR="$QUENCH_DATA_DIR/diagnostics"
    DIAG_DIR=$(quench_mktemp_d "${TMPDIR:-/tmp}/quench-diagnostic.XXXXXX") || return 1
    mkdir -p "$OUTDIR" 2>/dev/null || { rm -rf "$DIAG_DIR"; error "无法创建诊断包目录"; return 1; }
    BUNDLE="$OUTDIR/diagnostic_$(date +%Y%m%d_%H%M%S).tar.gz"

    {
        echo "Quench diagnostic bundle"
        echo "Generated: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Host: $(hostname 2>/dev/null || echo unknown)"
        echo "Kernel: $(uname -a 2>/dev/null || true)"
        echo "Local time: $(date '+%Y-%m-%d %H:%M:%S %Z %z' 2>/dev/null || true)"
        echo "UTC time: $(date -u '+%Y-%m-%d %H:%M:%S UTC' 2>/dev/null || true)"
        echo "Timezone: $(ts_current_timezone 2>/dev/null || echo unknown)"
        echo "NTP backend: $(ts_backend_detect 2>/dev/null || echo unknown)"
        if ts_ntp_synchronized "$(ts_backend_detect 2>/dev/null || echo none)"; then
            echo "NTP synchronized: yes"
        else
            echo "NTP synchronized: no"
        fi
        echo
        echo "[Services]"
        if systemd_available; then
            systemctl is-active ssh 2>/dev/null || systemctl is-active sshd 2>/dev/null || true
            systemctl is-active fail2ban 2>/dev/null || true
            systemctl is-active caddy 2>/dev/null || true
            systemctl is-active nftables 2>/dev/null || true
            systemctl is-active systemd-timesyncd 2>/dev/null || true
            systemctl is-active chrony 2>/dev/null || systemctl is-active chronyd 2>/dev/null || true
        fi
        if command -v chronyc >/dev/null 2>&1; then
            echo
            echo "[Chrony tracking]"
            LC_ALL=C chronyc tracking 2>/dev/null || true
        elif command -v timedatectl >/dev/null 2>&1; then
            echo
            echo "[Timesync status]"
            timedatectl show-timesync --no-pager 2>/dev/null || true
        fi
        echo
        echo "[Disk]"
        df -hP 2>/dev/null || true
        echo
        echo "[Memory]"
        free -h 2>/dev/null || true
        echo
        echo "[Network]"
        ip route 2>/dev/null || true
        ip -6 route 2>/dev/null || true
        echo
        echo "[Recent audit]"
        tail -100 "$QUENCH_AUDIT_LOG" 2>/dev/null || true
    } > "$DIAG_DIR/summary.txt"

    [ -f "$SSHD_CONFIG" ] && cp "$SSHD_CONFIG" "$DIAG_DIR/sshd_config" 2>/dev/null || true
    [ -d /etc/ssh/sshd_config.d ] && { mkdir -p "$DIAG_DIR/ssh" && cp -a /etc/ssh/sshd_config.d "$DIAG_DIR/ssh/" 2>/dev/null || true; }
    [ -f /etc/caddy/Caddyfile ] && cp /etc/caddy/Caddyfile "$DIAG_DIR/" 2>/dev/null || true
    [ -d /etc/caddy/sites.d ] && { mkdir -p "$DIAG_DIR/caddy" && cp -a /etc/caddy/sites.d "$DIAG_DIR/caddy/" 2>/dev/null || true; }
    [ -f /etc/nftables.conf ] && cp /etc/nftables.conf "$DIAG_DIR/" 2>/dev/null || true
    [ -f /etc/sysctl.d/98-vps-quench-network-security.conf ] && cp /etc/sysctl.d/98-vps-quench-network-security.conf "$DIAG_DIR/" 2>/dev/null || true
    [ -f /etc/sysctl.d/99-quench-bbr.conf ] && cp /etc/sysctl.d/99-quench-bbr.conf "$DIAG_DIR/" 2>/dev/null || true
    [ -d "$QUENCH_VERSION_DIR" ] && ls -1 "$QUENCH_VERSION_DIR" > "$DIAG_DIR/version-files.txt" 2>/dev/null || true
    [ -d "$QUENCH_BACKUP_DIR" ] && ls -1 "$QUENCH_BACKUP_DIR" > "$DIAG_DIR/backup-files.txt" 2>/dev/null || true
    if [ -f "$DIAG_DIR/summary.txt" ]; then
        sed -E 's/((PASSWORD|SECRET|PRIVATE_KEY|API_TOKEN)[[:space:]]*[:=][[:space:]]*).*/\1[REDACTED]/I' "$DIAG_DIR/summary.txt" > "$DIAG_DIR/summary.redacted" 2>/dev/null || cp "$DIAG_DIR/summary.txt" "$DIAG_DIR/summary.redacted"
        mv "$DIAG_DIR/summary.redacted" "$DIAG_DIR/summary.txt"
    fi

    tar -czf "$BUNDLE" -C "$DIAG_DIR" . >/dev/null 2>&1 || { rm -rf "$DIAG_DIR"; error "诊断包打包失败"; return 1; }
    rm -rf "$DIAG_DIR"
    chmod 600 "$BUNDLE" 2>/dev/null || true
    audit_action "生成诊断包 $(basename "$BUNDLE")" SUCCESS
    info "诊断包已生成：$BUNDLE"
    printf '%s\n' "$BUNDLE"
}

system_hostname_current() {
    hostnamectl --static 2>/dev/null || cat /etc/hostname 2>/dev/null || hostname 2>/dev/null || echo unknown
}

system_hostname_valid() {
    local NAME="$1" PART
    local -a HOSTNAME_PARTS
    [ -n "$NAME" ] || return 1
    [ "${#NAME}" -le 253 ] || return 1
    [[ "$NAME" != .* && "$NAME" != *. ]] || return 1
    [[ "$NAME" != *..* ]] || return 1
    [[ "$NAME" =~ ^[A-Za-z0-9.-]+$ ]] || return 1
    IFS='.' read -r -a HOSTNAME_PARTS <<< "$NAME"
    for PART in "${HOSTNAME_PARTS[@]}"; do
        [ -n "$PART" ] || return 1
        [ "${#PART}" -le 63 ] || return 1
        [[ "$PART" =~ ^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$ ]] || return 1
    done
    return 0
}

system_hostname_sed_escape() {
    printf '%s' "$1" | sed 's/[][\/.^$*+?{}|()]/\\&/g'
}

system_hostname_sync_hosts() {
    local OLD_NAME="$1" NEW_NAME="$2" OLD_ESC NEW_ESC
    [ -f /etc/hosts ] || printf '127.0.0.1 localhost\n' > /etc/hosts
    if [ -n "$OLD_NAME" ] && [ "$OLD_NAME" != "$NEW_NAME" ]; then
        OLD_ESC=$(system_hostname_sed_escape "$OLD_NAME")
        NEW_ESC=$(system_hostname_sed_escape "$NEW_NAME")
        sed -i.quench-hostname.bak -E "s/(^|[[:space:]])${OLD_ESC}([[:space:]#]|$)/\\1${NEW_NAME}\\2/g" /etc/hosts 2>/dev/null || true
    fi
    NEW_ESC=$(system_hostname_sed_escape "$NEW_NAME")
    if grep -Eq "(^|[[:space:]])${NEW_ESC}([[:space:]]|$)" /etc/hosts 2>/dev/null; then
        return 0
    fi
    if grep -qE '^[[:space:]]*127\.0\.1\.1[[:space:]]' /etc/hosts 2>/dev/null; then
        sed -i.quench-hostname.bak -E "/^[[:space:]]*127\.0\.1\.1[[:space:]]/s/$/ ${NEW_NAME}/" /etc/hosts 2>/dev/null \
            || printf '127.0.1.1 %s\n' "$NEW_NAME" >> /etc/hosts
    else
        printf '127.0.1.1 %s\n' "$NEW_NAME" >> /etc/hosts
    fi
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
system_hostname_apply() {
    local RC
    txn_write_begin "修改 hostname" || return 1
    system_hostname_apply_locked
    RC=$?
    txn_write_end
    return "$RC"
}

system_hostname_apply_locked() {
    local OLD_NAME NEW_NAME
    OLD_NAME=$(system_hostname_current)
    print_header "修改系统 Hostname"
    echo -e "  当前 hostname：${BOLD}${OLD_NAME}${NC}"
    echo -e "  示例：${DIM}GreenCloud.HK6666 / ali-hkg-01 / relay01${NC}"
    menu_div
    read -rp "$(ui_prompt '新的系统 hostname: ')" NEW_NAME
    NEW_NAME=${NEW_NAME//[[:space:]]/}
    [ -n "$NEW_NAME" ] || { warn "已取消"; return; }
    if ! system_hostname_valid "$NEW_NAME"; then
        error "hostname 格式不合法：仅支持字母、数字、点和短横线；不能以点/短横线开头或结尾"
        return 1
    fi
    if [ "$OLD_NAME" = "$NEW_NAME" ]; then
        info "hostname 未变化"
        return 0
    fi
    confirm_change_preview "修改系统 hostname" \
        "当前：$OLD_NAME" \
        "修改为：$NEW_NAME" \
        "写入 /etc/hostname，并同步 /etc/hosts 中的本机映射" \
        "SSH 连接不会因此断开，但新终端提示符、日志和 hostname 命令会显示新名称" || { warn "已取消"; return; }
    [ "$(id -u)" = "0" ] || { error "需要 root 权限"; return 1; }
    config_backup_create before_hostname_change true >/dev/null || warn "配置备份失败，仍继续尝试修改"
    if command -v hostnamectl >/dev/null 2>&1; then
        hostnamectl set-hostname "$NEW_NAME" 2>/dev/null || {
            printf '%s\n' "$NEW_NAME" > /etc/hostname || return 1
            hostname "$NEW_NAME" 2>/dev/null || true
        }
    else
        printf '%s\n' "$NEW_NAME" > /etc/hostname || return 1
        hostname "$NEW_NAME" 2>/dev/null || true
    fi
    system_hostname_sync_hosts "$OLD_NAME" "$NEW_NAME"
    audit_action "修改系统 hostname：$OLD_NAME -> $NEW_NAME" SUCCESS
    info "系统 hostname 已修改为：$NEW_NAME"
    warn "已打开的 SSH 会话提示符可能不会立刻刷新，重新登录后会看到新名称"
}

system_package_manager() {
    if command -v apt-get >/dev/null 2>&1; then echo apt
    elif command -v dnf >/dev/null 2>&1; then echo dnf
    elif command -v yum >/dev/null 2>&1; then echo yum
    elif command -v apk >/dev/null 2>&1; then echo apk
    elif command -v opkg >/dev/null 2>&1; then echo opkg
    else echo unknown
    fi
}

system_auto_updates_supported() {
    case "$(system_package_manager)" in apt|dnf|yum) return 0 ;; *) return 1 ;; esac
}

system_auto_updates_enabled() {
    local PM PERIODIC REBOOT_CFG DNF_CFG
    PM=$(system_package_manager)
    PERIODIC="${QUENCH_APT_AUTO_UPGRADES_FILE:-/etc/apt/apt.conf.d/20auto-upgrades}"
    REBOOT_CFG="${QUENCH_APT_UNATTENDED_FILE:-/etc/apt/apt.conf.d/52quench-unattended-upgrades}"
    DNF_CFG="${QUENCH_DNF_AUTOMATIC_FILE:-/etc/dnf/automatic.conf}"
    case "$PM" in
        apt)
            command -v unattended-upgrade >/dev/null 2>&1 \
                && grep -Eq 'APT::Periodic::Update-Package-Lists[[:space:]]+"1";' "$PERIODIC" 2>/dev/null \
                && grep -Eq 'APT::Periodic::Unattended-Upgrade[[:space:]]+"1";' "$PERIODIC" 2>/dev/null \
                && grep -Eq 'Unattended-Upgrade::Automatic-Reboot[[:space:]]+"false";' "$REBOOT_CFG" 2>/dev/null \
                || return 1
            if [ "$(system_update_os_value ID 2>/dev/null)" = debian ]; then
                system_update_auto_policy_verify >/dev/null 2>&1 || return 1
            fi
            if systemd_available; then
                if [ "$(system_update_os_value ID 2>/dev/null)" = debian ]; then
                    system_update_auto_units_ready >/dev/null 2>&1
                    return $?
                fi
                systemctl is-enabled --quiet apt-daily.timer 2>/dev/null \
                    && systemctl is-enabled --quiet apt-daily-upgrade.timer 2>/dev/null
            fi
            ;;
        dnf)
            grep -Eq '^[[:space:]]*apply_updates[[:space:]]*=[[:space:]]*yes[[:space:]]*$' "$DNF_CFG" 2>/dev/null \
                && { ! systemd_available || systemctl is-enabled --quiet dnf-automatic.timer 2>/dev/null; }
            ;;
        yum) svc_is_active yum-cron ;;
        *) return 1 ;;
    esac
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
system_enable_auto_security_updates() {
    local RC
    txn_write_begin "启用自动安全更新" || return 1
    system_enable_auto_security_updates_locked
    RC=$?
    txn_write_end
    return "$RC"
}

system_enable_auto_security_updates_locked() {
    local PM PERIODIC REBOOT_CFG DNF_CFG TMP1 TMP2
    PM=$(system_package_manager)
    PERIODIC="${QUENCH_APT_AUTO_UPGRADES_FILE:-/etc/apt/apt.conf.d/20auto-upgrades}"
    REBOOT_CFG="${QUENCH_APT_UNATTENDED_FILE:-/etc/apt/apt.conf.d/52quench-unattended-upgrades}"
    DNF_CFG="${QUENCH_DNF_AUTOMATIC_FILE:-/etc/dnf/automatic.conf}"
    case "$PM" in
        apt)
            if [ "$(system_update_os_value ID)" = debian ]; then
                system_update_auto_enable_apt
                return $?
            fi
            pkg_install unattended-upgrades || { error "unattended-upgrades 安装失败"; return 1; }
            mkdir -p "$(dirname "$PERIODIC")" "$(dirname "$REBOOT_CFG")" || return 1
            TMP1=$(quench_mktemp "${PERIODIC}.quench.XXXXXX") || return 1
            TMP2=$(quench_mktemp "${REBOOT_CFG}.quench.XXXXXX") || { rm -f "$TMP1"; return 1; }
            printf '%s\n' \
                'APT::Periodic::Update-Package-Lists "1";' \
                'APT::Periodic::Unattended-Upgrade "1";' > "$TMP1"
            printf '%s\n' \
                '// Managed by Quench. Production reboots remain an explicit administrator action.' \
                'Unattended-Upgrade::Automatic-Reboot "false";' > "$TMP2"
            if ! chmod 644 "$TMP1" "$TMP2" || ! mv "$TMP1" "$PERIODIC" || ! mv "$TMP2" "$REBOOT_CFG"; then
                rm -f "$TMP1" "$TMP2"
                error "自动安全更新配置写入失败"
                return 1
            fi
            rm -f "$TMP1" "$TMP2"
            if command -v apt-config >/dev/null 2>&1; then
                apt-config dump | awk '$0=="Unattended-Upgrade::Automatic-Reboot \"false\";" {ok=1} END {exit !ok}' \
                    || { error "其他 APT 配置覆盖了禁止自动重启设置"; return 1; }
            fi
            if systemd_available; then
                systemctl enable --now apt-daily.timer apt-daily-upgrade.timer >/dev/null 2>&1 \
                    || { error "APT 自动更新 timer 启用失败"; return 1; }
            fi
            ;;
        dnf)
            pkg_install dnf-automatic || { error "dnf-automatic 安装失败"; return 1; }
            if grep -qE '^[[:space:]]*apply_updates[[:space:]]*=' "$DNF_CFG" 2>/dev/null; then
                sed -i 's/^[[:space:]]*apply_updates[[:space:]]*=.*/apply_updates = yes/' "$DNF_CFG" || return 1
            else
                printf '\napply_updates = yes\n' >> "$DNF_CFG" || return 1
            fi
            if systemd_available; then
                systemctl enable --now dnf-automatic.timer >/dev/null 2>&1 \
                    || { error "dnf-automatic.timer 启用失败"; return 1; }
            fi
            ;;
        yum)
            pkg_install yum-cron || { error "yum-cron 安装失败"; return 1; }
            svc_enable yum-cron || return 1
            svc_start yum-cron || return 1
            ;;
        apk)
            warn "Alpine 不自动创建升级任务，请按维护窗口自行配置 cron"
            return 1
            ;;
        opkg)
            warn "OpenWrt 不建议自动升级基础系统，请使用固件维护策略"
            return 1
            ;;
        *) error "不支持当前包管理器"; return 1 ;;
    esac
    system_auto_updates_enabled || { error "自动安全更新写入后验证失败"; return 1; }
    audit_action "启用自动安全更新（禁止自动重启）" SUCCESS
    info "自动安全更新已启用；自动重启保持关闭"
}

system_toolbox_menu() {
    while true; do
        print_header "安全与诊断工具箱"
        menu_pair "1" "系统安全体检" "2" "登录与安全日志"
        menu_pair "3" "网络诊断" "4" "配置备份与恢复"
        menu_pair "5" "脚本操作记录" "6" "系统资源健康"
        menu_pair "7" "系统与软件更新" "8" "配置导出 / 导入"
        menu_pair "9" "统一回滚中心" "10" "配置体检中心" "$CYAN" "$GREEN"
        menu_pair "11" "生成诊断包" "12" "修改系统 Hostname" "$YELLOW" "$CYAN"
        menu_item "13" "STUN / NAT 检测" "$GREEN"
        menu_item "0" "返回主菜单" "$RED"
        menu_div
        ui_hint "Hostname 是系统名，会影响 root@主机名 提示符和系统日志标识"
        echo ""
        read -rp "$(ui_prompt '选择工具 [0-13]: ')" CH
        case "$CH" in
            1) security_audit ;;
            2) login_security_logs; continue ;;
            3) network_diagnostics ;;
            4) config_backup_menu; continue ;;
            5) audit_log_view ;;
            6) resource_health_check ;;
            7) system_update_manager; continue ;;
            8) config_transfer_menu; continue ;;
            9) rollback_center_menu; continue ;;
            10) config_health_check ;;
            11) diagnostic_bundle_create ;;
            12) system_hostname_apply ;;
            13) stun_nat_menu; continue ;;
            0) return ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac
        ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  系统与软件更新：发行版内更新与大版本迁移严格分离
# ══════════════════════════════════════════════════════════
QUENCH_UPDATE_APT_DIR="${QUENCH_UPDATE_APT_DIR:-/etc/apt}"
QUENCH_UPDATE_OS_FILE="${QUENCH_UPDATE_OS_FILE:-/etc/os-release}"
QUENCH_UPDATE_STATE_DIR="${QUENCH_UPDATE_STATE_DIR:-$QUENCH_DATA_DIR/updates}"

system_update_os_value() {
    local VALUE
    VALUE=$(awk -F= -v key="$1" '$1==key {sub(/^[^=]*=/, ""); print; exit}' "$QUENCH_UPDATE_OS_FILE") || return 1
    VALUE=${VALUE#\"}; VALUE=${VALUE%\"}; VALUE=${VALUE#\'}; VALUE=${VALUE%\'}
    printf '%s\n' "$VALUE"
}

system_update_debian_code() {
    [ "$(system_update_os_value ID)" = debian ] || return 1
    case "$(system_update_os_value VERSION_ID):$(system_update_os_value VERSION_CODENAME)" in
        12:bookworm) echo bookworm ;;
        13:trixie) echo trixie ;;
        *) error "此更新中心的 APT 安全检查目前支持 Debian 12/13"; return 1 ;;
    esac
}

system_update_python_ready() {
    command -v python3 >/dev/null 2>&1 \
        && python3 -c 'import pathlib, re, shlex, sys' >/dev/null 2>&1
}

# Called under the update transaction lock, with QUENCH_UPDATE_RUN prepared.
# The source parser cannot validate user repositories until Python exists.
# Bootstrap using only signed, fixed-codename Debian sources and private lists;
# then run the full original-source checks before any requested system upgrade.
system_update_require_python() {
    system_update_python_ready && return 0
    local CODE BOOTSTRAP PLAN
    local APT_ARGS=()
    CODE=$(system_update_debian_code) || return 1
    [ -z "${APT_CONFIG:-}" ] || { error "检测到 APT_CONFIG 自定义配置，请先在标准环境下执行"; return 1; }
    system_update_terminal_ready || { error "缺少更新检查依赖 python3；请从交互终端进入更新流程以自动安装"; return 1; }
    info "检测到缺少可用的 python3，将在本流程中补齐软件源检查依赖"
    confirm_change_preview "补齐更新检查依赖" \
        "从当前 Debian ${CODE} 的官方签名仓库安装 python3 及必要依赖" \
        "不改写现有软件源、不执行整机升级；安装完成后继续刚才选择的操作" || return 2
    system_update_apt_health || return 1
    BOOTSTRAP="$QUENCH_UPDATE_RUN/python-bootstrap"
    mkdir -p "$BOOTSTRAP/lists/partial" || return 1
    # HTTP also works on minimal images without CA certificates; APT verifies
    # both repository metadata and package hashes with the Debian archive keyring.
    printf '%s\n' \
        "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://deb.debian.org/debian $CODE main" \
        "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://deb.debian.org/debian $CODE-updates main" \
        "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://deb.debian.org/debian-security $CODE-security main" \
        > "$BOOTSTRAP/sources.list" || return 1
    APT_ARGS=(-o "Dir::Etc::sourcelist=$BOOTSTRAP/sources.list" -o Dir::Etc::sourceparts=-
        -o "Dir::State::lists=$BOOTSTRAP/lists" -o Dir::Cache::pkgcache= -o Dir::Cache::srcpkgcache=
        -o Dir::Etc::preferences=- -o Dir::Etc::preferencesparts=- -o APT::Default-Release=
        -o APT::Get::AllowUnauthenticated=false -o Acquire::AllowInsecureRepositories=false
        -o Acquire::AllowWeakRepositories=false -o Acquire::AllowDowngradeToInsecureRepositories=false
        -o APT::Update::Error-Mode=any -o DPkg::Lock::Timeout=60)
    if ! system_update_logged env LC_ALL=C apt-get "${APT_ARGS[@]}" update; then
        error "依赖仓库刷新失败；未启动所选系统更新，可重新进入当前步骤重试"
        return 1
    fi
    PLAN="$BOOTSTRAP/plan.txt"
    if ! LC_ALL=C apt-get "${APT_ARGS[@]}" -s --no-remove --no-install-recommends install python3 > "$PLAN" 2>&1; then
        cat "$PLAN"; error "python3 依赖计划生成失败；未启动所选系统更新"; return 1
    fi
    cat "$PLAN"
    if grep -Eq '^Remv |^Inst (openssh-server|sudo|systemd|systemd-sysv|apt|dpkg|libc6|linux-image[^ ]*|grub[^ ]*|initramfs-tools[^ ]*)( |:)' "$PLAN"; then
        error "依赖计划涉及删除或变更系统关键包，已停止自动安装；所选系统更新尚未启动"
        return 1
    fi
    # Use APT's own final confirmation. No implicit -y/forced conffile policy.
    if ! system_update_logged env LC_ALL=C NEEDRESTART_MODE=l apt-get "${APT_ARGS[@]}" \
        --no-remove --no-install-recommends install python3; then
        error "python3 安装未完成；未启动所选系统更新，可在当前步骤重试"
        return 1
    fi
    if ! system_update_python_ready; then
        error "安装后 python3 仍不可用；请检查 $QUENCH_UPDATE_RUN/commands.log"
        return 1
    fi
    info "更新检查依赖已就绪，继续检查现有软件源并执行所选操作"
}

# Conservative parser: reject unknown formats rather than silently miss a source.
# Python is used only by this advanced module, not by startup or the UI.
# major prints the single source file it can atomically replace; stage writes a
# candidate outside /etc. Only active source fields are changed, never comments,
# disabled stanzas or third-party sources. Live writes belong to the transaction.
system_update_sources() {
    local MODE="$1" CODE="$2" DEST="${3:-}"
    command -v python3 >/dev/null 2>&1 || { error "软件源检查依赖 python3 未就绪，请重新进入更新流程自动补齐"; return 1; }
    python3 - "$QUENCH_UPDATE_APT_DIR" "$MODE" "$CODE" "$DEST" <<'PY'
import pathlib, re, shlex, sys
root, mode, code, dest = pathlib.Path(sys.argv[1]), *sys.argv[2:]

def official_archive(uri):
    if re.fullmatch(r'https?://deb\.debian\.org/debian/?', uri):
        return 'debian'
    if re.fullmatch(r'https?://(security|deb)\.debian\.org/debian-security/?', uri):
        return 'debian-security'
    return None

def resolve_mirror(uri):
    if official_archive(uri):
        return uri
    match = re.fullmatch(r'mirror\+file:/{1,3}(etc/apt/mirrors/[A-Za-z0-9_.-]+)', uri)
    if not match:
        raise ValueError('无法自动迁移源地址 ' + uri + '；请核对其 Debian 13 支持，或改用 deb.debian.org 官方直接地址')
    # Map the standard /etc/apt prefix through root so fixtures never read /etc.
    path = root / match[1][len('etc/apt/'):]
    if path.name in ('.', '..') or path.parent.is_symlink() or path.is_symlink() or not path.is_file():
        raise ValueError('镜像列表必须是 /etc/apt/mirrors/ 下可读取的普通文件：' + str(path))
    archives = set()
    for line in path.read_text().splitlines():
        if not line.strip() or line.lstrip().startswith('#'):
            continue
        # Metadata can restrict suite/architecture selection. Do not discard it
        # silently while converting a list to one direct URL.
        items = line.split()
        archive = official_archive(items[0])
        if not archive or len(items) != 1:
            raise ValueError('镜像列表含非官方地址或选择条件，需人工核对：' + str(path) + '：' + line)
        archives.add(archive)
    if len(archives) != 1:
        raise ValueError('镜像列表为空或混合了主仓库与安全仓库：' + str(path))
    return 'https://deb.debian.org/' + archives.pop()

def replace_field(block, name, value):
    lines, active, found = [], False, False
    for line in block.splitlines(keepends=True):
        if re.match(r'^' + re.escape(name) + r':', line, re.I):
            lines.append(name + ': ' + value + ('\n' if line.endswith('\n') else ''))
            active, found = True, True
        elif line.lstrip().startswith('#') or not line.strip():
            lines.append(line)
        elif line[:1].isspace() and active:
            continue
        else:
            active = False
            lines.append(line)
    if not found:
        return name + ': ' + value + '\n' + block
    return ''.join(lines)

try:
    if mode not in ('check', 'major', 'stage') or (mode == 'stage' and code != 'bookworm'):
        raise ValueError('不支持的源检查/迁移模式')
    paths = [root / 'sources.list'] + sorted((root / 'sources.list.d').glob('*.list')) + sorted((root / 'sources.list.d').glob('*.sources'))
    records, chunks = [], {}
    for path in paths:
        if not path.exists():
            continue
        if not path.is_file() or path.is_symlink():
            raise ValueError('源文件必须是普通文件：' + str(path))
        text = path.read_text()
        if path.suffix == '.sources':
            chunks[path] = re.split(r'(\n[ \t]*\n)', text)
            for index, paragraph in enumerate(chunks[path]):
                fields, key = {}, None
                for line in paragraph.splitlines():
                    if not line.strip() or line.lstrip().startswith('#'):
                        continue
                    if line[:1].isspace() and key:
                        fields[key] += ' ' + line.strip()
                    else:
                        match = re.match(r'^([A-Za-z][A-Za-z0-9-]*):\s*(.*)$', line)
                        if not match or match[1].lower() in fields:
                            raise ValueError('无效或重复的 deb822 字段：' + str(path))
                        key = match[1].lower()
                        fields[key] = match[2]
                if not fields or fields.get('enabled', 'yes').lower() == 'no':
                    continue
                if fields.get('enabled', 'yes').lower() != 'yes':
                    raise ValueError('无法确认源是否启用：' + str(path))
                if not all(fields.get(k) for k in ('types', 'uris', 'suites')):
                    raise ValueError('软件源缺少必要字段：' + str(path))
                if set(fields['types'].split()) - {'deb', 'deb-src'}:
                    raise ValueError('未知源类型：' + str(path))
                for unsafe in ('trusted', 'allow-insecure', 'allow-weak', 'allow-downgrade-to-insecure'):
                    if fields.get(unsafe, 'no').lower() not in ('no', 'false', '0'):
                        raise ValueError('拒绝绕过仓库签名验证：' + str(path))
                records.append((path, index, fields['uris'].split(), fields['suites'].split(), fields.get('components', '').split(), 'deb' in fields['types'].split()))
        else:
            chunks[path] = text.splitlines(keepends=True)
            for index, line in enumerate(chunks[path]):
                tokens = shlex.split(line, comments=True)
                if not tokens:
                    continue
                source_type = tokens.pop(0)
                if source_type not in ('deb', 'deb-src'):
                    raise ValueError('未知 list 源类型：' + str(path))
                binary = source_type == 'deb'
                if tokens and tokens[0].startswith('['):
                    opts = []
                    while tokens:
                        token = tokens.pop(0); opts.append(token)
                        if token.endswith(']'):
                            break
                    if not opts[-1].endswith(']'):
                        raise ValueError('未闭合的源选项：' + str(path))
                    if re.search(r'(trusted|allow-insecure|allow-weak|allow-downgrade-to-insecure)=(yes|true|1)', ' '.join(opts), re.I):
                        raise ValueError('拒绝绕过仓库签名验证：' + str(path))
                if len(tokens) < 2:
                    raise ValueError('不完整的源条目：' + str(path))
                records.append((path, index, [tokens[0]], [tokens[1]], tokens[2:], binary))
    if not records:
        raise ValueError('没有启用的软件源')
    base = security = False
    for path, index, uris, suites, components, binary in records:
        try:
            resolved = [resolve_mirror(uri) for uri in uris] if mode in ('major', 'stage') else uris
        except ValueError as exc:
            raise ValueError(str(exc) + '（源文件：' + str(path) + '）') from exc
        for suite in suites:
            if re.match(r'^(stable|oldstable|oldoldstable|testing|unstable|sid)(-|$)', suite):
                raise ValueError('拒绝浮动发行版 ' + suite + '；请使用明确代号：' + str(path))
            if re.match(r'^(bullseye|bookworm|trixie|forky)(-|$)', suite) and suite not in (code, code+'-updates', code+'-security', code+'-backports'):
                raise ValueError('检测到混合或不支持的发行版 ' + suite + '：' + str(path))
            if any(re.search(r'/debian(-security)?/?$', uri) for uri in uris) and suite not in (code, code+'-updates', code+'-security', code+'-backports'):
                raise ValueError('Debian 仓库代号不属于当前发行版：' + str(path))
            if mode in ('major', 'stage'):
                allowed = (code, code+'-updates', code+'-security') + ((code+'-backports',) if code == 'bookworm' else ())
                if suite not in allowed:
                    raise ValueError('无法自动迁移 Suites: ' + suite + '：' + str(path))
                if 'main' not in components:
                    raise ValueError('官方源 Components 缺少 main：' + str(path))
                expected = 'debian-security' if suite == code+'-security' else 'debian'
                if any(official_archive(uri) != expected for uri in resolved):
                    raise ValueError('源地址与 Suites 不匹配：' + suite + '：' + str(path))
            elif suite not in (code, code+'-updates', code+'-security', code+'-backports'):
                # Vendor suites such as Caddy any-version are allowed, never rewritten.
                print('提示：保留第三方源 ' + str(path) + ' (' + suite + ')', file=sys.stderr)
            if binary and 'main' in components and suite == code:
                base = True
            if binary and 'main' in components and suite == code+'-security':
                security = True
        if mode == 'major' and code == 'bookworm':
            for old, new in zip(uris, resolved):
                if old != new:
                    print('升级计划：镜像列表 ' + old + ' → ' + new, file=sys.stderr)
            if 'bookworm-backports' in suites:
                print('升级计划：停用 bookworm-backports，不启用 trixie-backports（已安装包另行检查）', file=sys.stderr)
        if mode == 'stage':
            block = chunks[path][index]
            target_suites = [s.replace('bookworm', 'trixie', 1) for s in suites if s != 'bookworm-backports']
            if path.suffix == '.sources':
                if target_suites:
                    block = replace_field(block, 'Suites', ' '.join(target_suites))
                    if resolved != uris:
                        block = replace_field(block, 'URIs', ' '.join(resolved))
                else:
                    block = replace_field(block, 'Enabled', 'no')
            elif not target_suites:
                block = '# quench: disabled bookworm-backports for release upgrade\n# ' + block
            else:
                line = re.fullmatch(r'(\s*deb(?:-src)?\s+(?:\[[^\]]*\]\s+)?)(\S+)(\s+)(\S+)([^\n]*)(\n?)', block)
                if not line or line[2] != uris[0] or line[4] != suites[0]:
                    raise ValueError('无法无损修改 list 源条目：' + str(path))
                block = line[1] + resolved[0] + line[3] + target_suites[0] + line[5] + line[6]
            chunks[path][index] = block
    if not base or not security:
        raise ValueError('缺少当前发行版的 main 或 security 源')
    if mode in ('major', 'stage'):
        active = set(r[0] for r in records)
        if len(active) != 1:
            raise ValueError('大版本向导要求启用的 Debian 源集中在一个文件，避免非原子地切换多个文件；请先合并：' + ', '.join(str(p) for p in sorted(active)))
        path = active.pop()
        if mode == 'major':
            print(path)
        else:
            pathlib.Path(dest).write_text(''.join(chunks[path]))
except (OSError, ValueError) as exc:
    print('软件源预检失败：' + str(exc), file=sys.stderr)
    sys.exit(1)
PY
}

system_update_apt_layout_guard() {
    local CFG
    [ -z "${APT_CONFIG:-}" ] || { error "检测到 APT_CONFIG 自定义配置，请先在标准环境下执行"; return 1; }
    CFG=$(apt-config dump) || return 1
    # Alternate source locations would bypass the source parser.
    printf '%s\n' "$CFG" | python3 -c '
import re, sys
d = dict(re.findall(r"^([\w:.-]+)\s+\"([^\"]*)\";", sys.stdin.read(), re.M))
expected = {"Dir":"/", "Dir::Etc":"etc/apt", "Dir::Etc::sourcelist":"sources.list", "Dir::Etc::sourceparts":"sources.list.d", "Dir::Etc::parts":"apt.conf.d", "Dir::Etc::main":"apt.conf"}
safe = all(d.get(k, v).rstrip("/") == v.rstrip("/") for k,v in expected.items())
for key in ("APT::Get::AllowUnauthenticated", "Acquire::AllowInsecureRepositories", "Acquire::AllowDowngradeToInsecureRepositories"):
    safe = safe and d.get(key, "false").lower() in ("false", "no", "0")
sys.exit(0 if safe else 1)
' || { error "检测到自定义 APT 源路径或禁用签名验证的设置，已停止"; return 1; }
}

system_update_apt_health() {
    local AUDIT
    AUDIT=$(LC_ALL=C dpkg --audit 2>&1) || { error "$AUDIT"; return 1; }
    [ -z "$AUDIT" ] || { error "dpkg 有未完成事务，请先人工修复：$AUDIT"; return 1; }
    LC_ALL=C apt-get -o DPkg::Lock::Timeout=60 check
}

system_update_apt_origins_guard() {
    local CODE="$1" POLICY
    POLICY=$(LC_ALL=C apt-cache policy) || return 1
    printf '%s\n' "$POLICY" | python3 -c '
import sys
code = sys.argv[1]
for line in sys.stdin:
    if not line.strip().startswith("release "):
        continue
    fields = dict(x.strip().split("=",1) for x in line.strip()[8:].split(",") if "=" in x)
    if fields.get("o") in ("Debian", "Debian-Security") and fields.get("n") not in (code,code+"-updates",code+"-security",code+"-backports"):
        print("仓库 Release 元数据不属于当前发行版：" + line.strip(), file=sys.stderr)
        sys.exit(1)
' "$CODE"
}

system_update_terminal_ready() {
    [ -t 0 ] && [ -t 1 ]
}

system_update_needs_tmux() {
    # Update-center actions get session protection even when sudo/su strips
    # SSH_*. Onboarding uses an explicit foreground context instead.
    [ -z "${TMUX:-}${STY:-}" ]
}

system_update_session_ready() {
    system_update_terminal_ready || { error "更新需要交互终端，不能从 cron 或无输入管道执行"; return 1; }
    if system_update_needs_tmux; then
        error "更新中心需要 tmux 或 screen 会话；请从更新中心入口自动准备会话"
        return 1
    fi
}

# tmux handoff stays outside the update transaction: the child must acquire its
# own lock, and detaching the client must never fall through to a second update.
system_update_tmux_available() {
    command -v tmux >/dev/null 2>&1
}

system_update_tmux_install() (
    local PM RC=0
    PM=$(system_package_manager)
    case "$PM" in
        apt|dnf|yum|apk) : ;;
        *) error "当前包管理器不支持引导安装 tmux，请先从常用软件管理安装"; return 1 ;;
    esac
    txn_write_begin "安装升级会话依赖 tmux" || return 1
    trap 'txn_write_end' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    # Only bootstrap tmux and its dependencies, never a whole-system upgrade.
    case "$PM" in
        apt)
            system_update_apt_health || return 1
            apt-get -o APT::Update::Error-Mode=any update || return 1
            apt-get -o DPkg::Lock::Timeout=60 --no-remove install -y tmux || RC=$?
            ;;
        dnf|yum) "$PM" install -y tmux || RC=$? ;;
        apk) apk add --no-cache tmux || RC=$? ;;
    esac
    if [ "$RC" -ne 0 ] || ! system_update_tmux_available; then
        audit_action "安装升级会话依赖 tmux" FAILED
        error "tmux 安装未完成；本次系统升级未启动，请检查包管理器输出"
        return 1
    fi
    audit_action "安装升级会话依赖 tmux" SUCCESS
)

system_update_tmux_hint() {
    info "断线或分离后，用同一 root 身份执行：tmux -L quench attach -t quench-update"
    ui_hint "临时离开：先按 Ctrl+B，再按 D；不要输入 exit 或杀掉会话。服务器重启后会话不会保留。"
}

# A consumed pipe cannot be copied. With explicit handoff consent, fetch the
# commit-pinned, SHA256-checked script through the existing downloader. Keep the
# private file after client detach: the live tmux child still needs its script.
system_update_tmux_stage_script() (
    umask 077
    local STAGE
    mkdir -p "$QUENCH_UPDATE_STATE_DIR" || return 1
    chmod 700 "$QUENCH_UPDATE_STATE_DIR" || return 1
    STAGE=$(mktemp -d "$QUENCH_UPDATE_STATE_DIR/quench-session.XXXXXX") || return 1
    if ! self_fetch_script "$STAGE/vps-quench.sh" >&2; then
        rm -f "$STAGE/vps-quench.sh"
        rmdir "$STAGE" 2>/dev/null || true
        error "续接脚本下载或校验失败；未开始系统更新，可留在此入口重试" >&2
        return 1
    fi
    printf '%s\n' "$STAGE/vps-quench.sh"
)

system_update_tmux_launch() {
    local MODE="$1" SCRIPT NEED_INSTALL=no SOURCE_NOTE="" VERSION
    if [ "${QUENCH_TXN_LOCK_HELD:-0}" = 1 ] || [ "${QUENCH_TXN_WRITE_DEPTH:-0}" -gt 0 ] || safety_timer_pending; then
        error "请先完成当前配置事务/防断联确认，再进入升级会话"
        return 1
    fi
    if system_update_tmux_available && tmux -L quench has-session -t '=quench-update' 2>/dev/null; then
        confirm_change_preview "重新连接已有升级会话" \
            "只连接 quench-update，不重新执行刚才选择的操作，不中断其他客户端" || return 0
        system_update_tmux_hint
        tmux -L quench attach-session -t '=quench-update'
        return $?
    fi
    SCRIPT=$(self_resolve_script_source "$0" 2>/dev/null || true)
    if [ -z "$SCRIPT" ]; then
        SOURCE_NOTE="当前为在线启动：将下载并校验仓库脚本，保存为私有会话副本后继续，不改动已安装的 Quench"
    else
        SOURCE_NOTE="使用当前本地脚本进入会话，不重复下载"
    fi
    system_update_tmux_available || NEED_INSTALL=yes
    if [ "$NEED_INSTALL" = yes ]; then
        info "未检测到 tmux，将在这里安装并继续"
        confirm_change_preview "安装 tmux 并进入升级会话" \
            "安装 tmux 及其必要依赖（可能联网、运行软件包安装钩子）；不执行整机升级" \
            "$SOURCE_NOTE" \
            "进入独立 quench-update 会话后继续所选操作，仍保留全部预检和升级确认" || return 0
    else
        confirm_change_preview "进入 tmux 升级会话" \
            "$SOURCE_NOTE" \
            "进入独立 quench-update 会话后继续所选操作，仍保留全部预检和升级确认" || return 0
    fi
    if [ -z "$SCRIPT" ]; then
        info "正在准备续接脚本，无需退出当前向导安装 Quench"
        SCRIPT=$(system_update_tmux_stage_script) || return 1
        VERSION=$(awk -F'"' '/^APP_VERSION="/ {print $2; exit}' "$SCRIPT")
        if [ "$VERSION" != "$APP_VERSION" ]; then
            confirm_change_preview "续接脚本版本发生变化" \
                "当前运行 ${APP_VERSION}，校验后的会话副本为 ${VERSION}；确认后使用该版本继续所选操作" || return 0
        fi
    fi
    if [ "$NEED_INSTALL" = yes ]; then system_update_tmux_install || return 1; fi
    system_update_tmux_hint
    # Dedicated server ignores user tmux hooks/options. Multiple command args
    # are exec'd directly, not interpolated into a shell command string. -A
    # attaches instead of executing again if another launcher wins the race.
    if ! tmux -L quench -f /dev/null new-session -A -s quench-update \
        bash "$SCRIPT" --system-update-resume "$MODE"; then
        error "tmux 创建或连接失败；不会在当前 SSH 会话继续升级"
        system_update_tmux_hint
        return 1
    fi
    info "已离开升级会话；这不代表升级已完成。如任务仍在运行，请重新连接查看。"
}

system_update_dispatch() {
    local MODE="$1"
    case "$MODE" in current|security|packages|autoremove|full|major) : ;;
        *) error "无效的更新操作：$MODE"; return 2 ;;
    esac
    system_update_terminal_ready || { error "更新需要交互终端，不能从 cron 或无输入管道执行"; return 1; }
    if system_update_needs_tmux; then
        system_update_tmux_launch "$MODE"
        return $?
    fi
    case "$MODE" in
        major) system_update_debian_major ;;
        *) system_update_action "$MODE" ;;
    esac
}

system_update_resume() {
    local MODE="${1:-}" RC=0
    case "$MODE" in current|security|packages|autoremove|full|major) : ;;
        *) error "无效的会话续接操作：$MODE"; return 2 ;;
    esac
    [ -n "${TMUX:-}" ] || { error "此内部入口只能在 tmux 会话中使用"; return 1; }
    system_update_terminal_ready || { error "会话续接需要交互终端"; return 1; }
    system_update_dispatch "$MODE" || RC=$?
    [ "$RC" -eq 0 ] || warn "所选更新未完成，请检查上方输出；不会自动重试"
    # Keep results visible and the session available after the selected action.
    ui_pause
    system_update_manager
}

system_update_apt_preflight() {
    local CODE
    CODE=$(system_update_debian_code) || return 1
    system_update_sources check "$CODE" || return 1
    system_update_apt_layout_guard || return 1
    system_update_apt_health
}

# Capture command output and preserve both the package manager and log write status.
# No set -e assumption; callers must not report a failed command as SUCCESS.
system_update_logged() {
    local -a QUENCH_COMMAND_STATUS
    "$@" 2>&1 | tee -a "$QUENCH_UPDATE_RUN/commands.log"
    QUENCH_COMMAND_STATUS=("${PIPESTATUS[@]}")
    [ "${QUENCH_COMMAND_STATUS[0]}" -eq 0 ] && [ "${QUENCH_COMMAND_STATUS[1]}" -eq 0 ]
}

system_update_run_prepare() {
    mkdir -p "$QUENCH_UPDATE_STATE_DIR" || return 1
    chmod 700 "$QUENCH_UPDATE_STATE_DIR" || return 1
    QUENCH_UPDATE_RUN=$(mktemp -d "$QUENCH_UPDATE_STATE_DIR/run-$(date +%Y%m%d_%H%M%S).XXXXXX") || return 1
    chmod 700 "$QUENCH_UPDATE_RUN" || return 1
    info "本次记录：$QUENCH_UPDATE_RUN"
}

system_update_reboot_required() {
    [ -f /var/run/reboot-required ]
}

# Stable unit names, not localized descriptions or the optional failure bullet.
# A failed query/parser must never look like an empty (healthy) snapshot.
system_update_failed_units() {
    local OUTPUT UNITS
    OUTPUT=$(LC_ALL=C SYSTEMD_COLORS=0 systemctl --failed --plain --no-legend --no-pager 2>&1) \
        || { error "无法读取 systemd 失败单元：$OUTPUT" >&2; return 1; }
    UNITS=$(printf '%s\n' "$OUTPUT" | awk 'NF {if (NF < 4 || $3 != "failed") exit 1; print $1}') \
        || { error "无法解析 systemd 失败单元：$OUTPUT" >&2; return 1; }
    [ -n "$UNITS" ] || return 0
    printf '%s\n' "$UNITS" | LC_ALL=C sort -u
}

system_update_postcheck() {
    # Only a caller-supplied snapshot from this transaction allows comparison.
    # Standalone health checks and major upgrades remain strict.
    local BASELINE="${1:-}" RC=0 FAILED NEW EXISTING AFTER
    if [ "$(system_package_manager)" = apt ]; then
        system_update_apt_health || RC=1
    fi
    if command -v sshd >/dev/null 2>&1; then
        sshd -t || { warn "sshd 配置验证失败；保持当前连接，先修复再重启"; RC=1; }
    fi
    if systemd_available; then
        FAILED=$(system_update_failed_units) || return 1
        if [ -n "$BASELINE" ]; then
            [ -f "$BASELINE" ] && [ -r "$BASELINE" ] || { error "更新前服务状态记录不可读，无法确认后检查结果"; return 1; }
            AFTER="${BASELINE%/*}/services-after.txt"
            : > "$AFTER" || return 1
            if [ -n "$FAILED" ]; then printf '%s\n' "$FAILED" > "$AFTER" || return 1; fi
            NEW=$(LC_ALL=C comm -13 "$BASELINE" "$AFTER") || return 1
            EXISTING=$(LC_ALL=C comm -12 "$BASELINE" "$AFTER") || return 1
            printf '%s' "$NEW" > "${BASELINE%/*}/services-new.txt" || return 1
            if [ -n "$EXISTING" ]; then
                warn "以下单元在更新前已失败，当前仍未恢复；需单独排查，不据此判定本次软件包更新失败："
                printf '%s\n' "$EXISTING"
            fi
            if [ -n "$NEW" ]; then
                warn "更新期间新增失败单元，后检查未通过，请核对服务日志："
                printf '%s\n' "$NEW"
                RC=1
            fi
        elif [ -n "$FAILED" ]; then
            warn "当前存在失败单元；没有本次更新前的状态记录，不能判断何时发生："
            printf '%s\n' "$FAILED"
            RC=1
        fi
    elif [ -n "$BASELINE" ]; then
        error "更新前使用 systemd，但更新后不可用，无法完成服务状态检查"
        RC=1
    fi
    if system_update_reboot_required; then
        warn "系统提示需要重启；请安排维护窗口，Quench 不会自动重启"
    else
        info "未发现 reboot-required 标记；这不保证无需重启，内核更新后请人工确认"
    fi
    printf '当前运行内核：%s\n' "$(uname -r)"
    return "$RC"
}

system_update_backup() {
    # Recovery evidence, NOT an OS rollback image. Never restore dpkg status over
    # already upgraded files. Full recovery requires the provider disk snapshot.
    cp -a "$QUENCH_UPDATE_APT_DIR" "$QUENCH_UPDATE_RUN/apt-before" || return 1
    dpkg --get-selections > "$QUENCH_UPDATE_RUN/packages-before.txt" || return 1
    cp -p /var/lib/dpkg/status "$QUENCH_UPDATE_RUN/dpkg-status-before" || return 1
    [ ! -f /var/lib/apt/extended_states ] || cp -p /var/lib/apt/extended_states "$QUENCH_UPDATE_RUN/extended-states-before" || return 1
    chmod -R go-rwx "$QUENCH_UPDATE_RUN"
}

system_update_package_valid() {
    [[ "$1" =~ ^[a-z0-9][a-z0-9+.-]*(:[a-z0-9][a-z0-9-]*)?$ ]] && [[ "$1" != *- ]]
}

# A private, consolidated APT config keeps local proxies/hooks/blacklists but
# replaces allowed origins, forbids automatic reboot and automatic removals.
# Dir::Etc::parts/main prevent later defaults from re-appending broader origins.
system_update_security_config() {
    local DEST="$1" CODE="$2"
    apt-config dump > "$DEST" || return 1
    cat >> "$DEST" <<EOF
#clear Unattended-Upgrade::Allowed-Origins;
#clear Unattended-Upgrade::Origins-Pattern;
Unattended-Upgrade::Origins-Pattern { "origin=Debian,codename=${CODE}-security,label=Debian-Security"; };
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Remove-Unused-Dependencies "false";
Unattended-Upgrade::Remove-New-Unused-Dependencies "false";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "false";
Dir::Etc::parts "-";
Dir::Etc::main "-";
EOF
    chmod 600 "$DEST"
}

system_update_auto_policy_verify() {
    local CFG
    if [ -n "${1:-}" ]; then CFG=$(cat "$1") || return 1
    else CFG=$(apt-config dump) || { error "无法读取有效 APT 配置"; return 1; }; fi
    # shellcheck disable=SC2016 # ${distro_codename} is an unattended-upgrades macro, not a shell variable.
    printf '%s\n' "$CFG" | python3 -c '
import re,sys
text = sys.stdin.read()
def values(key):
    return re.findall(r"^"+re.escape(key)+r"(?:::)?\s+\"([^\"]*)\";", text, re.M | re.I)
expected = "origin=Debian,codename=${distro_codename}-security,label=Debian-Security"
patterns = [v for v in values("Unattended-Upgrade::Origins-Pattern") if v]
allowed = [v for v in values("Unattended-Upgrade::Allowed-Origins") if v]
problems = []
def check(key, valid, default=None):
    actual = values(key)
    effective = actual if actual else ([default] if default is not None else [])
    if len(effective) != 1 or effective[0].lower() not in valid:
        problems.append(key + " = " + repr(actual) + "; 需要 " + "/".join(valid))
if patterns != [expected]:
    problems.append("Unattended-Upgrade::Origins-Pattern = " + repr(patterns) + "; 需要仅 Debian security 来源")
if allowed:
    problems.append("Unattended-Upgrade::Allowed-Origins 仍有额外来源：" + repr(allowed))
check("APT::Periodic::Enable", ("1",), "1")
check("APT::Periodic::Update-Package-Lists", ("1",))
check("APT::Periodic::Unattended-Upgrade", ("1",))
for key in ("Automatic-Reboot", "Remove-Unused-Dependencies", "Remove-New-Unused-Dependencies", "Remove-Unused-Kernel-Packages"):
    check("Unattended-Upgrade::" + key, ("false", "no", "0"))
for problem in problems:
    print("APT 策略不符合：" + problem, file=sys.stderr)
sys.exit(1 if problems else 0)
' || { error "自动安全更新策略未通过验证；请核对以上具体键值及 /etc/apt/apt.conf.d、/etc/apt/apt.conf"; return 1; }
}

# Discover by content, not vendor filename. Only whole, regular files containing
# flat disabling switches (and optional no-reboot/root-zero entries) can be taken over.
# Unknown syntax, includes and mixed administrator settings stay untouched;
# real APT candidate validation remains authoritative about effective policy.
system_update_auto_templates_scan() {
    python3 - "$QUENCH_UPDATE_APT_DIR" <<'PY'
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
periodic = re.compile(r'APT::Periodic::(Enable|Update-Package-Lists|Download-Upgradeable-Packages|Unattended-Upgrade|AutocleanInterval)\s+"0"\s*;\s*(?://.*)?', re.I)
no_reboot = re.compile(r'Unattended-Upgrade::Automatic-Reboot\s+"(?:false|no|0)"\s*;\s*(?://.*)?', re.I)
# Some image templates append this scalar. It is not the periodic switch and
# does not disable its child options. Permit it only alongside real disabling
# settings; a standalone root value never makes a file eligible for removal.
root_zero = re.compile(r'Unattended-Upgrade\s+"0"\s*;\s*(?://.*)?', re.I)
required = {'enable', 'update-package-lists', 'unattended-upgrade'}
try:
    parts = root / 'apt.conf.d'
    if root.is_symlink() or parts.is_symlink() or not parts.is_dir():
        raise ValueError('APT 配置目录必须是普通目录：' + str(parts))
    paths = [p for p in sorted(parts.iterdir())
             if re.fullmatch(r'[A-Za-z0-9_.-]+', p.name) and not p.name.startswith('.')
             and p.suffix in ('', '.conf')
             and p.name not in ('20auto-upgrades', '52quench-unattended-upgrades')]
    if (root / 'apt.conf').exists() or (root / 'apt.conf').is_symlink():
        paths.append(root / 'apt.conf')
    selected, blocked = [], []
    for p in paths:
        if p.is_symlink() or not p.is_file():
            print(str(p) + '：不是普通文件，保留并交由最终 APT 策略校验', file=sys.stderr)
            continue
        disables_required, other = False, []
        for number, line in enumerate(p.read_text().splitlines(), 1):
            line = line.strip()
            if not line or line.startswith('//'):
                continue
            match = periodic.fullmatch(line)
            if match:
                disables_required |= match[1].lower() in required
            elif not (no_reboot.fullmatch(line) or root_zero.fullmatch(line)):
                other.append(number)
        # Download/cleanup disabled alone, or no-reboot alone, is not a
        # conflicting template. Never discard it just because it looks familiar.
        if not disables_required:
            continue
        if other:
            blocked.append(str(p) + '：含禁用开关及其他配置（行 ' + ', '.join(map(str, other)) + '），需人工核对，不自动移除')
        else:
            selected.append(str(p.relative_to(root)))
    if blocked:
        raise ValueError('\n'.join(blocked))
    for rel in selected:
        print(rel)
except (OSError, ValueError, UnicodeError) as exc:
    print(str(exc), file=sys.stderr)
    sys.exit(1)
PY
}

# Recheck both the approved set and each backed-up file. New/changed templates
# during confirmation or dependency installation require a fresh preview.
system_update_auto_templates_recheck() {
    local REL FILE
    system_update_auto_templates_scan > "$QUENCH_UPDATE_RUN/templates-recheck" || return 1
    cmp -s "$QUENCH_UPDATE_RUN/templates.list" "$QUENCH_UPDATE_RUN/templates-recheck" \
        || { error "禁用配置清单发生变化，请重新预览并确认"; return 1; }
    while IFS= read -r REL; do
        FILE="$QUENCH_UPDATE_APT_DIR/$REL"
        if [ -L "$FILE" ] || [ ! -f "$FILE" ] || ! cmp -s "$FILE" "$QUENCH_UPDATE_RUN/templates-before/$REL"; then
            error "禁用配置发生变化，不接管：$FILE"; return 1
        fi
    done < "$QUENCH_UPDATE_RUN/templates.list"
}

system_update_auto_config_write() {
    printf '%s\n' 'APT::Periodic::Enable "1";' \
        'APT::Periodic::Update-Package-Lists "1";' \
        'APT::Periodic::Unattended-Upgrade "1";' > "$1" || return 1
    cat > "$2" <<'EOF'
// Managed by Quench. Only security updates; no automatic reboot or removal.
#clear Unattended-Upgrade::Allowed-Origins;
#clear Unattended-Upgrade::Origins-Pattern;
Unattended-Upgrade::Origins-Pattern { "origin=Debian,codename=${distro_codename}-security,label=Debian-Security"; };
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Remove-Unused-Dependencies "false";
Unattended-Upgrade::Remove-New-Unused-Dependencies "false";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "false";
EOF
}

system_update_auto_candidate_check() {
    local DIR="$1" TEMPLATES="$2" REL NAME
    mkdir -p "$DIR/parts" || return 1
    cp -a "$QUENCH_UPDATE_APT_DIR/apt.conf.d/." "$DIR/parts/" || return 1
    if [ -f "$QUENCH_UPDATE_APT_DIR/apt.conf" ]; then
        cp -p "$QUENCH_UPDATE_APT_DIR/apt.conf" "$DIR/main" || return 1
    else : > "$DIR/main" || return 1; fi
    # Never follow target symlinks in the staged copy.
    rm -f "$DIR/parts/20auto-upgrades" "$DIR/parts/52quench-unattended-upgrades" || return 1
    while IFS= read -r REL; do
        case "$REL" in
            apt.conf) : > "$DIR/main" || return 1 ;;
            apt.conf.d/*)
                NAME=${REL#apt.conf.d/}
                [[ "$NAME" =~ ^[a-zA-Z0-9_-][a-zA-Z0-9_.-]*$ ]] || return 1
                rm -f "$DIR/parts/$NAME" || return 1 ;;
            *) return 1 ;;
        esac
    done < "$TEMPLATES" || return 1
    system_update_auto_config_write "$DIR/parts/20auto-upgrades" "$DIR/parts/52quench-unattended-upgrades" || return 1
    # APT_CONFIG is read before config fragments, unlike late command-line -o.
    printf 'Dir::Etc::parts "%s/parts";\nDir::Etc::main "%s/main";\n' "$DIR" "$DIR" > "$DIR/bootstrap" || return 1
    APT_CONFIG="$DIR/bootstrap" apt-config dump > "$DIR/effective" || return 1
    system_update_auto_policy_verify "$DIR/effective"
}

system_update_auto_units_ready() {
    local UNIT STATE
    for UNIT in apt-daily.service apt-daily-upgrade.service unattended-upgrades.service apt-daily.timer apt-daily-upgrade.timer; do
        STATE=$(systemctl show "$UNIT" -p LoadState --value) || return 1
        [ "$STATE" = loaded ] || { error "$UNIT 的 LoadState=${STATE}，自动更新不可用"; return 1; }
    done
    for UNIT in apt-daily.timer apt-daily-upgrade.timer; do
        if ! systemctl is-enabled --quiet "$UNIT" || ! systemctl is-active --quiet "$UNIT"; then
            error "$UNIT 未启用或未运行"; return 1
        fi
    done
}

system_update_auto_install_dependency() {
    local STATUS
    STATUS=$(dpkg-query -W -f='${Status}' unattended-upgrades 2>/dev/null) || STATUS=""
    [ "$STATUS" != 'install ok installed' ] || return 0
    system_update_logged env LC_ALL=C apt-get -o APT::Update::Error-Mode=any update || return 1
    system_update_logged env LC_ALL=C apt-get -o DPkg::Lock::Timeout=60 --no-remove install -y unattended-upgrades
}

system_update_auto_units_snapshot() {
    local UNIT STATE ACTIVE LOAD
    for UNIT in apt-daily.service apt-daily-upgrade.service unattended-upgrades.service apt-daily.timer apt-daily-upgrade.timer; do
        LOAD=$(systemctl show "$UNIT" -p LoadState --value) || {
            [ "$UNIT:$LOAD" = unattended-upgrades.service:not-found ] || return 1;
        }
        if [ "$UNIT:$LOAD" = unattended-upgrades.service:not-found ]; then
            printf '%s\tnot-found\tinactive\n' "$UNIT"
            continue
        fi
        case "$LOAD" in loaded|masked) : ;; *) error "$UNIT 的 LoadState=${LOAD}，请先修复服务" >&2; return 1 ;; esac
        STATE=$(systemctl show "$UNIT" -p UnitFileState --value) || return 1
        ACTIVE=$(systemctl show "$UNIT" -p ActiveState --value) || return 1
        case "$STATE" in masked|masked-runtime|disabled|enabled|enabled-runtime|static|not-found) : ;; *) error "无法自动恢复 $UNIT 的状态 $STATE" >&2; return 1 ;; esac
        case "$ACTIVE" in active|inactive|failed) : ;; *) error "$UNIT 正在切换状态，请稍后再试" >&2; return 1 ;; esac
        case "$UNIT:$ACTIVE" in apt-daily.service:active|apt-daily-upgrade.service:active) error "$UNIT 正在执行软件包任务，请等待完成" >&2; return 1 ;; esac
        printf '%s\t%s\t%s\n' "$UNIT" "$STATE" "$ACTIVE"
    done
}

system_update_auto_workers_idle() {
    local UNIT ACTIVE
    for UNIT in apt-daily.service apt-daily-upgrade.service; do
        ACTIVE=$(systemctl show "$UNIT" -p ActiveState --value) || return 1
        case "$ACTIVE" in inactive|failed) : ;; *) return 1 ;; esac
    done
    # Also cover manually started APT/dpkg processes outside systemd services.
    # Probe existing POSIX locks without creating/deleting any lock files.
    python3 - <<'PY'
import fcntl, os, sys
handles = []
try:
    for path in ('/var/lib/dpkg/lock', '/var/lib/dpkg/lock-frontend', '/var/cache/apt/archives/lock'):
        try:
            fd = os.open(path, os.O_RDWR)
        except FileNotFoundError:
            continue
        handles.append(fd)
        fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
except OSError:
    sys.exit(1)
finally:
    for fd in handles:
        os.close(fd)
PY
}

# EXIT recovery uses the local QUENCH_AUTO_* transaction state of the caller.
# Packages installed by APT are deliberately not uninstalled on failure.
system_update_auto_enable_cleanup() {
    local RC="$1" UNIT STATE ACTIVE I FILE REL FAILED=0
    if [ "$RC" -eq 0 ] || [ "$QUENCH_AUTO_MUTATED" != yes ]; then return "$RC"; fi
    warn "启用未完成，尝试恢复配置和原服务状态；已安装的软件包不会卸载"
    systemctl stop apt-daily.timer apt-daily-upgrade.timer || FAILED=1
    # A timer may already have fired. Never kill an APT/dpkg job to roll back.
    if [ "$FAILED" -ne 0 ] || ! system_update_auto_workers_idle; then
        error "timer 无法暂停、APT 任务仍在运行或状态不可确认：不终止任务、不回写配置。请等待完成后核对备份"
        FAILED=1
    else
        for I in 0 1; do
            [ "${QUENCH_AUTO_TOUCHED[$I]}" = yes ] || continue
            FILE=${QUENCH_AUTO_TARGETS[$I]}
            if [ ! -L "$FILE" ] && cmp -s "$FILE" "${QUENCH_AUTO_CANDIDATES[$I]}"; then
                if [ -f "$QUENCH_UPDATE_RUN/before-$I" ]; then
                    atomic_restore_file "$QUENCH_UPDATE_RUN/before-$I" "$FILE" || FAILED=1
                else rm -f "$FILE" || FAILED=1; fi
            elif [ ! -L "$FILE" ] && cmp -s "$FILE" "$QUENCH_UPDATE_RUN/before-$I"; then
                : # Replacement failed before changing the file.
            elif [ ! -e "$FILE" ] && [ ! -L "$FILE" ] && [ ! -e "$QUENCH_UPDATE_RUN/before-$I" ]; then
                :
            else
                error "不覆盖外部改动：$FILE"; FAILED=1
            fi
        done
        if [ -f "$QUENCH_UPDATE_RUN/templates-touched" ]; then
            while IFS= read -r REL; do
                FILE="$QUENCH_UPDATE_APT_DIR/$REL"
                if [ ! -e "$FILE" ] && [ ! -L "$FILE" ]; then
                    atomic_restore_file "$QUENCH_UPDATE_RUN/templates-before/$REL" "$FILE" || FAILED=1
                elif [ ! -L "$FILE" ] && cmp -s "$FILE" "$QUENCH_UPDATE_RUN/templates-before/$REL"; then :
                else error "禁用配置被外部修改，不覆盖：$FILE"; FAILED=1; fi
            done < "$QUENCH_UPDATE_RUN/templates-touched" || FAILED=1
        fi
        while IFS=$'\t' read -r UNIT STATE ACTIVE; do
            case "$UNIT" in
                unattended-upgrades.service)
                    [ "$QUENCH_AUTO_UNITS_TOUCHED" = yes ] || continue
                    [ "$ACTIVE" = active ] || systemctl stop "$UNIT" || FAILED=1 ;;
                *.service) [ "$QUENCH_AUTO_UNITS_TOUCHED" = yes ] || continue ;;
            esac
            case "$STATE" in
                masked) systemctl mask "$UNIT" || FAILED=1 ;;
                masked-runtime) systemctl mask --runtime "$UNIT" || FAILED=1 ;;
                disabled|not-found) systemctl disable "$UNIT" || FAILED=1 ;;
                enabled-runtime)
                    systemctl disable "$UNIT" || FAILED=1
                    systemctl enable --runtime "$UNIT" || FAILED=1 ;;
                enabled) systemctl enable "$UNIT" || FAILED=1 ;;
            esac
        done < "$QUENCH_UPDATE_RUN/units-before"
        # A failed package installation may have left dpkg half-configured.
        # Do not resume automatic scheduling into that state.
        system_update_apt_health >/dev/null 2>&1 || FAILED=1
        if [ "$FAILED" -eq 0 ]; then
            while IFS=$'\t' read -r UNIT STATE ACTIVE; do
                [ "$ACTIVE" != active ] || systemctl start "$UNIT" || FAILED=1
            done < "$QUENCH_UPDATE_RUN/units-before"
        fi
    fi
    if [ "$FAILED" -eq 0 ]; then warn "已恢复本次配置/服务变更（软件包安装不回退）"
    elif systemctl stop apt-daily.timer apt-daily-upgrade.timer; then
        error "恢复未完全完成；已暂停后续 timer，请检查 $QUENCH_UPDATE_RUN"
    else error "恢复未完全完成且 timer 无法暂停，请立即人工核对 $QUENCH_UPDATE_RUN"; fi
    printf 'operation=auto-security-enable\nexit_code=%s\nrecovery_failed=%s\n' "$RC" "$FAILED" > "$QUENCH_UPDATE_RUN/result.txt" || true
    audit_action "自动安全更新启用失败；恢复状态 ${FAILED}；$QUENCH_UPDATE_RUN" FAILED
    return "$RC"
}

system_update_auto_enable_apt() (
    umask 077
    systemd_available || { error "Debian 自动安全更新入口需要 systemd；其他调度方式请人工配置"; return 1; }
    system_update_run_prepare || return 1
    system_update_require_python || return $?
    system_update_apt_preflight || return 1
    local QUENCH_AUTO_MUTATED=no QUENCH_AUTO_UNITS_TOUCHED=no
    local QUENCH_AUTO_TARGETS=("${QUENCH_APT_AUTO_UPGRADES_FILE:-$QUENCH_UPDATE_APT_DIR/apt.conf.d/20auto-upgrades}" "${QUENCH_APT_UNATTENDED_FILE:-$QUENCH_UPDATE_APT_DIR/apt.conf.d/52quench-unattended-upgrades}")
    local QUENCH_AUTO_TOUCHED=(no no) QUENCH_AUTO_CANDIDATES=()
    local MASKS="" UNIT STATE ACTIVE FILE I REL
    # Candidate validation must use exactly the files we intend to install.
    [ "${QUENCH_AUTO_TARGETS[0]}" = "$QUENCH_UPDATE_APT_DIR/apt.conf.d/20auto-upgrades" ] \
        && [ "${QUENCH_AUTO_TARGETS[1]}" = "$QUENCH_UPDATE_APT_DIR/apt.conf.d/52quench-unattended-upgrades" ] \
        || { error "自动启用不接管自定义 APT 配置文件路径"; return 1; }
    for FILE in "${QUENCH_AUTO_TARGETS[@]}"; do
        if [ -L "$FILE" ] || { [ -e "$FILE" ] && [ ! -f "$FILE" ]; }; then
            error "配置不是普通文件：$FILE"; return 1
        fi
    done
    system_update_auto_templates_scan > "$QUENCH_UPDATE_RUN/templates.list" || return 1
    system_update_auto_units_snapshot > "$QUENCH_UPDATE_RUN/units-before" || { error "无法安全读取自动更新服务状态"; return 1; }
    while IFS= read -r REL; do
        FILE="$QUENCH_UPDATE_APT_DIR/$REL"
        [ ! -L "$FILE" ] && [ -f "$FILE" ] || return 1
        mkdir -p "$(dirname "$QUENCH_UPDATE_RUN/templates-before/$REL")" || return 1
        cp -p "$FILE" "$QUENCH_UPDATE_RUN/templates-before/$REL" || return 1
    done < "$QUENCH_UPDATE_RUN/templates.list" || return 1
    system_update_auto_templates_recheck || return 1
    while IFS=$'\t' read -r UNIT STATE ACTIVE; do
        case "$STATE" in masked|masked-runtime) MASKS="$MASKS $UNIT ($STATE)" ;; esac
    done < "$QUENCH_UPDATE_RUN/units-before"
    # Check precedence before installing anything. Only the reviewed pure
    # disabling files are excluded; all other administrator policies remain.
    if ! system_update_auto_candidate_check "$QUENCH_UPDATE_RUN/candidate" "$QUENCH_UPDATE_RUN/templates.list"; then
        info "候选策略仍被其他配置影响；以下为相关设置的位置："
        grep -RnsE 'APT::Periodic|Origins-Pattern|Allowed-Origins|Automatic-Reboot|Remove-.*Dependencies|Remove-Unused-Kernel' \
            "$QUENCH_UPDATE_APT_DIR/apt.conf.d" "$QUENCH_UPDATE_APT_DIR/apt.conf" 2>/dev/null || true
        return 1
    fi
    while IFS= read -r REL; do
        warn "检测到纯禁用配置：${QUENCH_UPDATE_APT_DIR}/${REL}（确认后移出生效配置，原件保存在 templates-before/${REL}）"
    done < "$QUENCH_UPDATE_RUN/templates.list"
    [ -z "$MASKS" ] || warn "检测到服务/定时器屏蔽：$MASKS"
    confirm_change_preview "启用自动安全更新及处理以上冲突" \
        "仅处理列出的纯禁用配置与屏蔽项，其他管理员配置保留；备份：$QUENCH_UPDATE_RUN" \
        "只安装安全更新，不自动重启或清理软件包；timer 启用后可能很快执行，服务可能重启" \
        "失败时尝试恢复配置和服务状态，不卸载本次安装的软件包，不终止正在运行的 APT 任务" || return 1
    system_update_auto_units_snapshot > "$QUENCH_UPDATE_RUN/units-recheck" || return 1
    cmp -s "$QUENCH_UPDATE_RUN/units-before" "$QUENCH_UPDATE_RUN/units-recheck" || { error "确认期间服务状态变化，请重试"; return 1; }
    system_update_auto_templates_recheck || return 1
    trap 'QUENCH_AUTO_RC=$?; trap - EXIT; system_update_auto_enable_cleanup "$QUENCH_AUTO_RC"; exit "$QUENCH_AUTO_RC"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    QUENCH_AUTO_MUTATED=yes
    systemctl stop apt-daily.timer apt-daily-upgrade.timer || return 1
    system_update_auto_workers_idle || { error "APT/dpkg 任务已启动或锁状态不可确认，请等待完成"; return 1; }
    # Keep masks during installation. Package postinst may report them; this is
    # expected. Unmask only after the live security-only policy has been verified.
    [ -z "$MASKS" ] || info "安装依赖时暂保留屏蔽，安装器可能提示 masked；策略验证成功后才解除"
    system_update_auto_install_dependency || { error "unattended-upgrades 安装失败；详情见 $QUENCH_UPDATE_RUN/commands.log"; return 1; }
    # Package-created defaults form the rollback baseline; installation itself
    # is not reversible. Save them before overwriting, including file absence.
    QUENCH_AUTO_CANDIDATES=("$QUENCH_UPDATE_RUN/candidate/parts/20auto-upgrades" "$QUENCH_UPDATE_RUN/candidate/parts/52quench-unattended-upgrades")
    for I in 0 1; do
        FILE=${QUENCH_AUTO_TARGETS[$I]}
        [ ! -L "$FILE" ] && { [ ! -e "$FILE" ] || [ -f "$FILE" ]; } || return 1
        if [ -f "$FILE" ]; then cp -p "$FILE" "$QUENCH_UPDATE_RUN/before-$I" || return 1; fi
    done
    # Revalidate after package installation added its own default fragments.
    system_update_auto_templates_recheck || return 1
    system_update_auto_candidate_check "$QUENCH_UPDATE_RUN/recheck" "$QUENCH_UPDATE_RUN/templates.list" || return 1
    for I in 0 1; do
        QUENCH_AUTO_TOUCHED[$I]=yes
        atomic_replace_file "${QUENCH_AUTO_CANDIDATES[$I]}" "${QUENCH_AUTO_TARGETS[$I]}" || return 1
    done
    while IFS= read -r REL; do
        FILE="$QUENCH_UPDATE_APT_DIR/$REL"
        if [ -L "$FILE" ] || [ ! -f "$FILE" ] || ! cmp -s "$FILE" "$QUENCH_UPDATE_RUN/templates-before/$REL"; then
            error "禁用配置被修改，不移除：$FILE"; return 1
        fi
        printf '%s\n' "$REL" >> "$QUENCH_UPDATE_RUN/templates-touched" || return 1
        rm "$FILE" || return 1
        info "禁用配置已移出 APT：${FILE}；备份：$QUENCH_UPDATE_RUN/templates-before/$REL"
    done < "$QUENCH_UPDATE_RUN/templates.list" || return 1
    system_update_auto_policy_verify || return 1
    QUENCH_AUTO_UNITS_TOUCHED=yes
    while IFS=$'\t' read -r UNIT STATE ACTIVE; do
        case "$STATE" in
            masked) systemctl unmask "$UNIT" || return 1 ;;
            masked-runtime) systemctl unmask --runtime "$UNIT" || return 1 ;;
        esac
    done < "$QUENCH_UPDATE_RUN/units-before"
    systemctl enable --now unattended-upgrades.service || return 1
    systemctl enable apt-daily.timer apt-daily-upgrade.timer || return 1
    systemctl start apt-daily.timer apt-daily-upgrade.timer || return 1
    system_update_auto_policy_verify && system_update_auto_units_ready || return 1
    printf 'operation=auto-security-enable\nexit_code=0\n' > "$QUENCH_UPDATE_RUN/result.txt" || return 1
    audit_action "启用自动安全更新；备份 $QUENCH_UPDATE_RUN" SUCCESS
    info "自动安全更新已启用并验证；禁止自动重启，配置/服务状态备份：$QUENCH_UPDATE_RUN"
)

system_update_apt_locked() {
    local MODE="$1" BASELINE="${2:-}" CODE PLAN PACKAGE STATUS INPUT
    local PKG_NAMES=() ARGS=()
    CODE=$(system_update_debian_code) || return 1
    system_update_apt_preflight || return 1
    system_update_logged env LC_ALL=C apt-get -o APT::Update::Error-Mode=any update || return 1
    system_update_apt_origins_guard "$CODE" || return 1
    case "$MODE" in
        check)
            # The simulation includes current/candidate versions and archive origin.
            system_update_logged env LC_ALL=C apt-get -s --with-new-pkgs upgrade
            return $?
            ;;
        current) ARGS=(--no-remove --with-new-pkgs upgrade) ;;
        full) ARGS=(dist-upgrade) ;;
        packages)
            LC_ALL=C apt-get -s --with-new-pkgs upgrade || return 1
            read -rp "输入已安装的软件包名（空格分隔，回车取消）: " INPUT || return 2
            [ -n "$INPUT" ] || return 2
            read -r -a PKG_NAMES <<< "$INPUT"
            [ "${#PKG_NAMES[@]}" -gt 0 ] || return 2
            for PACKAGE in "${PKG_NAMES[@]}"; do
                system_update_package_valid "$PACKAGE" || { error "无效包名：$PACKAGE"; return 1; }
                STATUS=$(dpkg-query -W -f='${Status}' "$PACKAGE" 2>/dev/null) || return 1
                [ "$STATUS" = 'install ok installed' ] || { error "只更新已安装的软件包：$PACKAGE"; return 1; }
            done
            ARGS=(--no-remove --only-upgrade install "${PKG_NAMES[@]}")
            ;;
        autoremove) ARGS=(autoremove) ;;
        security)
            command -v unattended-upgrade >/dev/null 2>&1 || {
                error "请先启用自动安全更新以安装 unattended-upgrades，或自行安装该包后重试"
                return 1
            }
            system_update_security_config "$QUENCH_UPDATE_RUN/security.conf" "$CODE" || return 1
            system_update_logged env APT_CONFIG="$QUENCH_UPDATE_RUN/security.conf" unattended-upgrade --dry-run --debug || return 1
            confirm_change_preview "仅安装 Debian 安全更新" "只允许 ${CODE}-security；不自动重启、不自动移除包" \
                "服务可能重启，软件包配置发生冲突时可能保留旧版本；请检查更新日志" || return 2
            system_update_backup || return 1
            system_update_logged env APT_CONFIG="$QUENCH_UPDATE_RUN/security.conf" unattended-upgrade --verbose || return 1
            system_update_postcheck "$BASELINE"
            return $?
            ;;
        *) return 1 ;;
    esac
    PLAN="$QUENCH_UPDATE_RUN/plan.txt"
    LC_ALL=C apt-get -s "${ARGS[@]}" > "$PLAN" 2>&1 || { cat "$PLAN"; return 1; }
    cat "$PLAN"
    # No automatic removals of remote access, boot or package-management essentials.
    if grep -Eq '^Remv (openssh-server|sudo|systemd|systemd-sysv|apt|dpkg|libc6|linux-image[^ ]*|grub[^ ]*|initramfs-tools[^ ]*)( |:)' "$PLAN"; then
        error "计划删除访问/引导/包管理关键包，拒绝自动执行；请人工核对"
        return 1
    fi
    grep -Eq '^(Inst|Remv) ' "$PLAN" || {
        info "没有符合条件的更新；请留意保留/锁定的软件包"
        system_update_postcheck "$BASELINE"
        return $?
    }
    confirm_change_preview "执行以上软件包计划" "保持当前 Debian 大版本，不修改软件源" \
        "可能重启相关服务；配置文件冲突交由你选择，不自动覆盖" \
        "记录不是系统快照，升级不能自动撤销；不会自动重启机器" || return 2
    system_update_backup || return 1
    # Recheck sources after the user spends time reviewing the plan.
    system_update_sources check "$CODE" || return 1
    # Let APT show its final plan and ask again; no -y, no forced conffile policy.
    system_update_logged env LC_ALL=C NEEDRESTART_MODE=l apt-get -o DPkg::Lock::Timeout=60 "${ARGS[@]}" || return 1
    system_update_postcheck "$BASELINE"
}

system_update_other_locked() {
    local MODE="$1" PM RC=0
    PM=$(system_package_manager)
    case "$MODE:$PM" in
        check:dnf|check:yum)
            "$PM" check-update || RC=$?
            [ "$RC" -eq 0 ] || [ "$RC" -eq 100 ]; return $? ;;
        check:apk) apk update && apk version -l '<'; return $? ;;
        check:opkg) opkg update && opkg list-upgradable; return $? ;;
    esac
    confirm_change_preview "通过 $PM 更新" "不修改发行版软件源，不自动重启" "由包管理器展示最终计划并确认，服务可能重启" || return 2
    case "$MODE:$PM" in
        current:dnf|full:dnf|current:yum|full:yum) system_update_logged "$PM" upgrade ;;
        security:dnf|security:yum) system_update_logged "$PM" upgrade --security ;;
        current:apk|full:apk) system_update_logged apk update && system_update_logged apk --interactive upgrade ;;
        *) error "该操作目前仅支持 Debian 12/13；OpenWrt 请使用逐包维护或固件升级"; return 1 ;;
    esac
}

system_update_action() (
    local MODE="$1" CONTEXT="${2:-protected}" RC=0 BASELINE=""
    umask 077
    case "$CONTEXT" in
        protected) [ "$MODE" = check ] || system_update_session_ready || return 1 ;;
        onboarding)
            # A deliberate foreground exception for initial provisioning only.
            # No environment flag or general CLI bypass for major/removal actions.
            case "$MODE" in current|full) : ;; *) error "开荒更新不支持该操作：$MODE"; return 2 ;; esac
            system_update_terminal_ready || { error "开荒更新需要交互终端"; return 1; }
            ;;
        *) error "无效的更新入口：$CONTEXT"; return 2 ;;
    esac
    txn_write_begin "系统与软件更新：$MODE" || return 1
    trap 'txn_write_end' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    system_update_run_prepare || return 1
    if [ "$(system_package_manager)" = apt ]; then
        # Snapshot before even bootstrapping Python: dependency installation can
        # also change service state. Never reuse a previous run's baseline.
        if [ "$MODE" != check ] && systemd_available; then
            BASELINE="$QUENCH_UPDATE_RUN/services-before.txt"
            system_update_failed_units > "$BASELINE" || RC=1
            if [ "$RC" -eq 0 ] && [ -s "$BASELINE" ]; then
                warn "更新前已存在失败单元；更新后将对比状态，这些故障仍需单独排查："
                cat "$BASELINE" || RC=1
            fi
        fi
        if [ "$RC" -eq 0 ]; then system_update_require_python || RC=$?; fi
        if [ "$RC" -eq 0 ]; then system_update_apt_locked "$MODE" "$BASELINE" || RC=$?; fi
    else
        system_update_other_locked "$MODE" || RC=$?
    fi
    printf 'operation=%s\nexit_code=%s\n' "$MODE" "$RC" > "$QUENCH_UPDATE_RUN/result.txt" || RC=1
    case "$RC" in
        0) audit_action "系统更新：$MODE" SUCCESS; info "操作已完成；详情：$QUENCH_UPDATE_RUN" ;;
        2) audit_action "取消系统更新：$MODE" INFO; info "已取消，未执行该更新计划" ;;
        *) audit_action "系统更新未完成：$MODE" FAILED; error "操作或后检查失败；不视为升级成功，请检查 $QUENCH_UPDATE_RUN 和 /var/log/apt/" ;;
    esac
    [ "$RC" -ne 2 ] || RC=0
    return "$RC"
)

system_update_clean_cache() (
    local PM RC=0
    confirm_change_preview "仅清理下载缓存" "不会执行 autoremove，不卸载任何软件包" || return 0
    txn_write_begin "清理软件包下载缓存" || return 1
    trap 'txn_write_end' EXIT
    PM=$(system_package_manager)
    case "$PM" in
        apt) apt-get clean || RC=$? ;;
        dnf|yum) "$PM" clean packages || RC=$? ;;
        apk) apk cache clean || RC=$? ;;
        *) error "当前包管理器暂不提供此操作"; RC=1 ;;
    esac
    if [ "$RC" -eq 0 ]; then audit_action "清理下载缓存" SUCCESS; info "下载缓存已清理"
    else audit_action "清理下载缓存" FAILED; fi
    return "$RC"
)

system_update_auto_disable() (
    local PM TARGET
    confirm_change_preview "关闭系统自动更新" "保留已安装软件包与配置，不停止正在执行的软件包事务" \
        "只禁用后续周期执行；已有任务如正在运行，需要等它正常结束" || return 0
    txn_write_begin "关闭自动安全更新" || return 1
    QUENCH_UPDATE_DISABLE_STAGE=""
    trap 'QUENCH_UPDATE_DISABLE_RC=$?; [ -z "$QUENCH_UPDATE_DISABLE_STAGE" ] || rm -f "$QUENCH_UPDATE_DISABLE_STAGE"; txn_write_end; if [ "$QUENCH_UPDATE_DISABLE_RC" -ne 0 ]; then audit_action "关闭自动安全更新失败" FAILED; fi; exit "$QUENCH_UPDATE_DISABLE_RC"' EXIT
    PM=$(system_package_manager)
    case "$PM" in
        apt)
            TARGET="${QUENCH_APT_AUTO_UPGRADES_FILE:-/etc/apt/apt.conf.d/20auto-upgrades}"
            QUENCH_UPDATE_DISABLE_STAGE=$(mktemp "${TARGET}.quench.XXXXXX") || return 1
            printf '%s\n' 'APT::Periodic::Update-Package-Lists "0";' 'APT::Periodic::Unattended-Upgrade "0";' > "$QUENCH_UPDATE_DISABLE_STAGE" || return 1
            chmod 644 "$QUENCH_UPDATE_DISABLE_STAGE" && mv "$QUENCH_UPDATE_DISABLE_STAGE" "$TARGET" || return 1
            if systemd_available; then
                systemctl disable --now apt-daily.timer apt-daily-upgrade.timer || return 1
            fi
            apt-config dump | awk '$0=="APT::Periodic::Unattended-Upgrade \"0\";" {ok=1} END {exit !ok}' \
                || { error "其他 APT 配置覆盖了关闭设置，请人工检查"; return 1; }
            ;;
        dnf) systemctl disable --now dnf-automatic.timer || return 1 ;;
        yum) warn "yum-cron 的关闭请通过发行版服务管理执行，避免中断正在运行的更新"; return 1 ;;
        *) return 1 ;;
    esac
    audit_action "关闭自动安全更新" SUCCESS
    info "后续自动更新已关闭；这不取消已在运行的任务"
)

system_update_auto_menu() {
    local CH
    print_header "自动安全更新设置"
    if system_auto_updates_enabled; then info "当前符合 Quench 自动更新配置要求"; else warn "未启用或配置不符合 Quench 要求"; fi
    menu_item 1 "启用自动安全更新（禁止自动重启）"
    menu_item 2 "关闭后续自动更新"
    menu_item 0 "返回"
    read -rp "选择 [0-2]: " CH || return 0
    case "$CH" in
        1)
            confirm_change_preview "启用自动安全更新" "安装必要依赖，启用系统 timer；不自动重启" || return 0
            system_enable_auto_security_updates
            ;;
        2) system_update_auto_disable ;;
    esac
}

# Removing a backports source must not hide installed backports packages. Keep
# them on the manual path; never silently downgrade or uninstall them.
system_update_backports_guard() {
    local PACKAGES BACKPORTS
    PACKAGES=$(dpkg-query -W -f='${db:Status-Abbrev}\t${binary:Package}\t${Version}\n') || {
        error "无法读取已安装软件包，不能确认 backports 使用情况"; return 1;
    }
    BACKPORTS=$(printf '%s\n' "$PACKAGES" | awk '$1 == "ii" && $3 ~ /~bpo12/ {print $2 " " $3}') || return 1
    if [ -n "$BACKPORTS" ]; then
        error "已安装 Debian 12 backports 软件包，需先核对其 Debian 13 迁移路径："
        printf '%s\n' "$BACKPORTS"
        info "不会自动卸载或降级这些包；仅启用 backports 源且没有安装相关包时，向导可自动停用该源"
        return 1
    fi
}

# APT's !origin(Debian) also lists old official kernels removed from the index.
# This is classification using installed metadata, not proof of provenance.
# Only recognize an older, non-running Debian 12 kernel of the same flavour;
# leave it installed as a fallback. Never exempt arbitrary linux-* packages.
system_update_retired_kernel() {
    local PACKAGE="$1" RUNNING="$2" FLAVOUR META STATUS SOURCE VERSION MAINTAINER CURRENT_VERSION ITEM
    [[ "$RUNNING" =~ ^6\.1\.0-[0-9]+-(cloud-)?(amd64|arm64)$ ]] || return 1
    [ "$PACKAGE" != "linux-image-$RUNNING" ] || return 1
    FLAVOUR=${RUNNING#6.1.0-}; FLAVOUR=${FLAVOUR#*-}
    [[ "$PACKAGE" =~ ^linux-image-6\.1\.0-[0-9]+-${FLAVOUR}$ ]] || return 1
    for ITEM in "linux-image-$RUNNING" "$PACKAGE"; do
        META=$(dpkg-query -W -f='${Status}\t${source:Package}\t${Version}\t${Maintainer}\n' "$ITEM") || return 1
        IFS=$'\t' read -r STATUS SOURCE VERSION MAINTAINER <<< "$META"
        [ "$STATUS" = 'install ok installed' ] || return 1
        case "$SOURCE" in linux|"linux-signed-${FLAVOUR##*-}") : ;; *) return 1 ;; esac
        [ "$MAINTAINER" = 'Debian Kernel Team <debian-kernel@lists.debian.org>' ] || return 1
        [[ "$VERSION" =~ ^6\.1\.[0-9]+(-[0-9]+(\+deb12u[0-9]+)?|\+[0-9]+)$ ]] || return 1
        if [ "$ITEM" = "linux-image-$RUNNING" ]; then CURRENT_VERSION="$VERSION"; fi
    done
    dpkg --compare-versions "$VERSION" lt "$CURRENT_VERSION"
}

system_update_foreign_guard() {
    local FOREIGN RUNNING LINE PACKAGE BLOCKED=0 RETIRED=""
    FOREIGN=$(LC_ALL=C apt list '?narrow(?installed,?not(?origin(Debian)))' 2>/dev/null) || {
        error "无法检查软件包来源；请先运行 apt-cache policy 和 dpkg --audit 排查"; return 1;
    }
    RUNNING=$(uname -r) || return 1
    while IFS= read -r LINE; do
        [[ "$LINE" =~ ^[^\ /]+/ ]] || continue
        PACKAGE=${LINE%%/*}
        if system_update_retired_kernel "$PACKAGE" "$RUNNING"; then
            RETIRED="${RETIRED}${LINE}"$'\n'
        else
            if [ "$BLOCKED" -eq 0 ]; then
                error "以下已安装包在当前 Debian 仓库中无法确认来源（不一定是第三方包）："
            fi
            printf '  %s\n' "$LINE"
            printf '  排查：apt-cache policy %s\n' "$PACKAGE"
            BLOCKED=1
        fi
    done <<< "$FOREIGN"
    if [ -n "$RETIRED" ]; then
        warn "识别到较旧的备用内核（依据包元数据），保留它们并继续预检："
        printf '%s' "$RETIRED"
        info "当前运行 ${RUNNING}；不会自动清理内核，请等 Debian 13 新内核启动正常后再处理"
    fi
    [ "$BLOCKED" -eq 0 ]
}

# Identify the running Debian 12 kernel before installing a matching metapackage.
# Local package metadata is a compatibility check, not a provenance attestation.
system_update_kernel_meta() {
    local ARCH="$1" RUNNING PACKAGE OWNER DATA STATUS SOURCE VERSION MAINTAINER FLAVOUR
    RUNNING=$(uname -r) || return 1
    [[ "$RUNNING" =~ ^6\.1\.0-[0-9]+-(cloud-)?${ARCH}$ ]] || {
        error "运行内核 $RUNNING 不是支持的 Debian 12 标准类型；不会自动替换自定义内核" >&2; return 1;
    }
    PACKAGE="linux-image-$RUNNING"
    OWNER=$(dpkg-query -S "/boot/vmlinuz-$RUNNING" 2>/dev/null) || return 1
    case "$OWNER" in "$PACKAGE: /boot/vmlinuz-$RUNNING"|"$PACKAGE:$ARCH: /boot/vmlinuz-$RUNNING") : ;;
        *) error "当前内核文件与软件包归属不匹配" >&2; return 1 ;; esac
    DATA=$(dpkg-query -W -f='${Status}\t${source:Package}\t${Version}\t${Maintainer}\n' "$PACKAGE") || return 1
    IFS=$'\t' read -r STATUS SOURCE VERSION MAINTAINER <<< "$DATA"
    [ "$STATUS" = 'install ok installed' ] && [ "$MAINTAINER" = 'Debian Kernel Team <debian-kernel@lists.debian.org>' ] || {
        error "当前内核包状态或维护者无法确认，不自动补装内核" >&2; return 1;
    }
    case "$SOURCE" in linux|"linux-signed-$ARCH") : ;; *) error "当前内核不是标准 Debian 源包" >&2; return 1 ;; esac
    [[ "$VERSION" =~ ^6\.1\.[0-9]+(-[0-9]+(\+deb12u[0-9]+)?|\+[0-9]+)$ ]] || {
        error "当前内核版本不在标准 bookworm 范围内" >&2; return 1;
    }
    FLAVOUR=${RUNNING#6.1.0-}; FLAVOUR=${FLAVOUR#*-}
    printf 'linux-image-%s\n' "$FLAVOUR"
}

system_update_kernel_image_present() {
    [ -s "/boot/vmlinuz-$1" ]
}

system_update_kernel_boot_target() {
    local META="$1" DEP TARGET STATUS
    STATUS=$(dpkg-query -W -f='${Status}' "$META" 2>/dev/null) || return 1
    [ "$STATUS" = 'install ok installed' ] || return 1
    DEP=$(dpkg-query -W -f='${Depends}' "$META") || return 1
    [[ "$DEP" != *'|'* ]] || return 1
    TARGET=$(printf '%s\n' "$DEP" | grep -oE "linux-image-6\.1\.0-[0-9]+-${META#linux-image-}([[:space:],]|$)" | sed 's/[[:space:],]*$//') || return 1
    [ -n "$TARGET" ] && [[ "$TARGET" != *$'\n'* ]] || return 1
    [[ "$TARGET" =~ ^linux-image-6\.1\.0-[0-9]+-(cloud-)?(amd64|arm64)$ ]] || return 1
    STATUS=$(dpkg-query -W -f='${Status}' "$TARGET" 2>/dev/null) || return 1
    [ "$STATUS" = 'install ok installed' ] || return 1
    system_update_kernel_image_present "${TARGET#linux-image-}" || return 1
    printf '%s\n' "${TARGET#linux-image-}"
}

system_update_bookworm_plan_guard() {
    [ -f "$1" ] && [ -r "$1" ] || return 1
    if grep -Eq '^Remv (openssh-server|sudo|systemd|systemd-sysv|apt|dpkg|libc6|linux-image[^ ]*|grub[^ ]*|initramfs-tools[^ ]*)( |:)|^Inst .*~bpo12' "$1"; then
        error "准备计划涉及删除访问/引导/包管理关键包或安装 backports，已停止"
        return 1
    fi
}

# Called under the major-upgrade transaction lock. Separate evidence/backup
# directory prevents the later trixie phase from overwriting bookworm evidence.
# 2 = declined, 3 = preparation complete but a manual reboot is required.
system_update_bookworm_prepare() {
    local QUENCH_UPDATE_RUN="$QUENCH_UPDATE_RUN/bookworm-preparation"
    system_update_bookworm_prepare_locked "$1"
}

system_update_bookworm_result() {
    local RESULT="$1"
    printf 'operation=bookworm-preparation\nexit_code=%s\n' "$RESULT" > "$QUENCH_UPDATE_RUN/result.txt" || RESULT=1
    return "$RESULT"
}

system_update_bookworm_prepare_locked() (
    local META="$1" NEED_META=no NEED_UPDATE=no STATUS TARGET
    umask 077
    mkdir -p "$QUENCH_UPDATE_RUN" || return 1
    trap 'QUENCH_BOOKWORM_RESULT=$?; trap - EXIT; system_update_bookworm_result "$QUENCH_BOOKWORM_RESULT"; exit $?' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    # Record both configuration and the exact source layout before confirmation.
    # Repository/pinning changes while the user reviews the plan require a retry.
    cp -a "$QUENCH_UPDATE_APT_DIR" "$QUENCH_UPDATE_RUN/apt-plan" || return 1
    STATUS=$(dpkg-query -W -f='${Status}' "$META" 2>/dev/null || true)
    if [ "$STATUS" != 'install ok installed' ]; then
        NEED_META=yes
        info "将补齐与当前内核匹配的元包：$META"
        LC_ALL=C apt-get -s --no-remove install "$META" > "$QUENCH_UPDATE_RUN/kernel-plan.txt" 2>&1 || { cat "$QUENCH_UPDATE_RUN/kernel-plan.txt"; return 1; }
        cat "$QUENCH_UPDATE_RUN/kernel-plan.txt"
        system_update_bookworm_plan_guard "$QUENCH_UPDATE_RUN/kernel-plan.txt" || return 1
    fi
    LC_ALL=C apt-get -s dist-upgrade > "$QUENCH_UPDATE_RUN/full-plan.txt" 2>&1 || { cat "$QUENCH_UPDATE_RUN/full-plan.txt"; return 1; }
    system_update_bookworm_plan_guard "$QUENCH_UPDATE_RUN/full-plan.txt" || return 1
    if grep -Eq '^(Inst|Remv) ' "$QUENCH_UPDATE_RUN/full-plan.txt"; then
        NEED_UPDATE=yes
        cat "$QUENCH_UPDATE_RUN/full-plan.txt"
    fi
    if [ "$NEED_META:$NEED_UPDATE" != no:no ]; then
        confirm_change_preview "先准备 Debian 12，再升级到 13" \
            "按以上计划补齐 $META 并完成 bookworm 全部更新；APT 仍会展示最终计划并确认" \
            "此阶段不切换软件源、不删除旧内核、不自动重启；配置冲突由你选择" \
            "请确认已有供应商快照、业务备份和可用控制台；包更新可能重启服务，Quench 不能回滚软件包" || return 2
        system_update_backup || return 1
        diff -qr "$QUENCH_UPDATE_RUN/apt-plan" "$QUENCH_UPDATE_APT_DIR" >/dev/null || {
            error "确认期间 APT 配置发生变化，请重新进入向导生成计划"; return 1;
        }
        system_update_apt_preflight || return 1
        system_update_sources major bookworm >/dev/null || return 1
        system_update_backports_guard || return 1
        if [ "$NEED_META" = yes ]; then
            LC_ALL=C apt-get -s --no-remove install "$META" > "$QUENCH_UPDATE_RUN/kernel-plan-final.txt" 2>&1 || return 1
            system_update_bookworm_plan_guard "$QUENCH_UPDATE_RUN/kernel-plan-final.txt" || return 1
            system_update_logged env LC_ALL=C NEEDRESTART_MODE=l apt-get -o DPkg::Lock::Timeout=60 --no-remove install "$META" || return 1
        fi
        # The metapackage may change the dependency plan: regenerate before use.
        system_update_sources major bookworm >/dev/null || return 1
        system_update_apt_health || return 1
        LC_ALL=C apt-get -s dist-upgrade > "$QUENCH_UPDATE_RUN/full-plan.txt" 2>&1 || return 1
        system_update_bookworm_plan_guard "$QUENCH_UPDATE_RUN/full-plan.txt" || return 1
        if grep -Eq '^(Inst|Remv) ' "$QUENCH_UPDATE_RUN/full-plan.txt"; then
            system_update_logged env LC_ALL=C NEEDRESTART_MODE=l apt-get -o DPkg::Lock::Timeout=60 dist-upgrade || return 1
        fi
        system_update_postcheck || return 1
    fi
    system_update_apt_health || return 1
    LC_ALL=C apt-get -s dist-upgrade > "$QUENCH_UPDATE_RUN/remaining.txt" 2>&1 || return 1
    if grep -Eq '^(Inst|Remv) ' "$QUENCH_UPDATE_RUN/remaining.txt"; then
        cat "$QUENCH_UPDATE_RUN/remaining.txt"
        error "Debian 12 仍有待更新软件包，未进入 Debian 13 升级"; return 1
    fi
    system_update_backports_guard || return 1
    TARGET=$(system_update_kernel_boot_target "$META") || {
        error "无法确认 $META 对应的内核已安装完整；请检查 $QUENCH_UPDATE_RUN"; return 1;
    }
    printf 'metapackage=%s\nboot_target=%s\nrunning=%s\n' "$META" "$TARGET" "$(uname -r)" > "$QUENCH_UPDATE_RUN/kernel.txt" || return 1
    if [ "$TARGET" != "$(uname -r)" ] || system_update_reboot_required; then
        warn "Debian 12 准备已完成，等待你手动重启；当前 $(uname -r)，目标内核 $TARGET"
        info "重启并确认 SSH/业务正常后，重新进入 Debian 12 → 13 向导，将自动复检后继续"
        info "尚未切换 trixie 软件源；记录：$QUENCH_UPDATE_RUN"
        return 3
    fi
    info "Debian 12 软件包与运行内核已就绪，继续大版本预检"
)

# Complex hosts stay on the official manual path. Common cloud-image source
# formats are normalized only in the reviewed candidate, not during preflight.
system_update_major_preflight() {
    local ARCH HELD PREF FREE PATH_CHECK STATUS META
    [ "$(system_update_debian_code)" = bookworm ] || { error "此向导只支持 Debian 12 → 13；13 的日常更新请选择 2"; return 1; }
    system_update_session_ready || return 1
    system_update_apt_preflight || return 1
    ARCH=$(dpkg --print-architecture) || return 1
    case "$ARCH" in amd64|arm64) : ;; *) error "大版本向导暂只验证 amd64/arm64"; return 1 ;; esac
    if command -v systemd-detect-virt >/dev/null 2>&1 && systemd-detect-virt --container --quiet; then
        error "容器/LXC/OpenVZ 不走此完整系统升级流程，请按宿主机策略维护"; return 1
    fi
    systemd_available || { error "此向导需要标准 systemd Debian 系统"; return 1; }
    HELD=$(apt-mark showhold) || return 1
    [ -z "$HELD" ] || { error "存在锁定包，请先人工核对，不会自动解除：$HELD"; return 1; }
    for PREF in "$QUENCH_UPDATE_APT_DIR/preferences" "$QUENCH_UPDATE_APT_DIR/preferences.d/"*; do
        [ -f "$PREF" ] || continue
        if grep -qE '^[[:space:]]*[^#[:space:]]' "$PREF"; then
            error "存在 APT pinning，请先人工处理：$PREF"; return 1
        fi
    done
    # We never remove/rewrite third-party repositories on the user's behalf.
    QUENCH_UPDATE_MAJOR_SOURCE=$(system_update_sources major bookworm) || return 1
    META=$(system_update_kernel_meta "$ARCH") || return 1
    for PATH_CHECK in / /var /boot; do
        [ -d "$PATH_CHECK" ] || continue
        FREE=$(df -Pk "$PATH_CHECK" | awk 'NR==2 {print $4}')
        [[ "$FREE" =~ ^[0-9]+$ ]] || return 1
        if { [ "$PATH_CHECK" = /boot ] && [ "$FREE" -lt 262144 ]; } || { [ "$PATH_CHECK" != /boot ] && [ "$FREE" -lt 2097152 ]; }; then
            error "$PATH_CHECK 空间不足（/ 与 /var 至少 2GiB，/boot 至少 256MiB）；实际需求仍由 APT 检查"; return 1
        fi
    done
    for STATUS in apt-daily.service apt-daily-upgrade.service; do
        if systemctl is-active --quiet "$STATUS"; then error "$STATUS 正在运行，请等其完成"; return 1; fi
    done
    system_update_logged env LC_ALL=C apt-get -o APT::Update::Error-Mode=any update || return 1
    system_update_apt_origins_guard bookworm || return 1
    system_update_backports_guard || return 1
    system_update_bookworm_prepare "$META" || return $?
    # Package hooks may have changed repository configuration during preparation.
    system_update_apt_preflight || return 1
    QUENCH_UPDATE_MAJOR_SOURCE=$(system_update_sources major bookworm) || return 1
    system_update_foreign_guard || return 1
    if system_update_reboot_required; then
        error "当前系统已要求重启，请先重启并验证服务正常"; return 1
    fi
    for STATUS in apt-daily.service apt-daily-upgrade.service; do
        if systemctl is-active --quiet "$STATUS"; then error "$STATUS 正在运行，请等其完成"; return 1; fi
    done
}

system_update_major_phase() {
    printf '%s\n' "$1" > "$QUENCH_UPDATE_RUN/major-phase" || return 1
    QUENCH_UPDATE_MAJOR_PHASE="$1"
}

system_update_major_cleanup() {
    local RC="$1" TMP_RESTORE TIMER
    [ -z "${QUENCH_UPDATE_MAJOR_STAGE:-}" ] || rm -f "$QUENCH_UPDATE_MAJOR_STAGE"
    # This trap runs in a dedicated subshell. State uses namespaced globals so
    # it remains available after a function returns (including Bash 3.2 EXIT).
    if [ "$QUENCH_UPDATE_MAJOR_PHASE" = sources-switched ]; then
        # No package write has been attempted. Restoring only the source file is
        # safe, but only when nobody has edited the candidate in the meantime.
        if cmp -s "$QUENCH_UPDATE_MAJOR_SOURCE" "$QUENCH_UPDATE_RUN/source-new"; then
            TMP_RESTORE=$(mktemp "${QUENCH_UPDATE_MAJOR_SOURCE}.quench-restore.XXXXXX")
            if [ -n "$TMP_RESTORE" ] && cp -p "$QUENCH_UPDATE_RUN/source-before" "$TMP_RESTORE" && mv "$TMP_RESTORE" "$QUENCH_UPDATE_MAJOR_SOURCE"; then
                warn "尚未安装新版本软件包，已恢复原源文件；下次操作须先刷新索引"
                system_update_major_phase sources-restored || RC=1
            else
                [ -z "$TMP_RESTORE" ] || rm -f "$TMP_RESTORE"
                error "恢复源文件失败，请使用备份人工恢复"
                RC=1
            fi
        else
            error "源文件与本次候选不一致，不覆盖外部修改；请人工核对"
            RC=1
        fi
    elif [ "$QUENCH_UPDATE_MAJOR_PHASE" = packages-started ]; then
        error "已进入软件包升级阶段，不自动切回 bookworm、不尝试软件包降级"
        error "请从控制台排查 dpkg/APT；完整恢复只能使用供应商快照。记录：$QUENCH_UPDATE_RUN"
        RC=1
    fi
    case "$QUENCH_UPDATE_MAJOR_PHASE" in
        prepared|sources-restored|complete)
            for TIMER in $QUENCH_UPDATE_MAJOR_TIMERS; do
                systemctl start "$TIMER" || RC=1
            done
            ;;
        *) [ -z "$QUENCH_UPDATE_MAJOR_TIMERS" ] || warn "自动更新 timer 暂时保持停止，请完成恢复后人工启动：$QUENCH_UPDATE_MAJOR_TIMERS" ;;
    esac
    printf 'operation=debian-12-to-13\nexit_code=%s\n' "$RC" > "$QUENCH_UPDATE_RUN/result.txt" || RC=1
    if [ "$RC" -eq 0 ]; then audit_action "Debian 大版本向导：$QUENCH_UPDATE_MAJOR_PHASE" SUCCESS
    else audit_action "Debian 大版本向导未完成：$QUENCH_UPDATE_MAJOR_PHASE" FAILED; fi
    txn_write_end
    return "$RC"
}

system_update_debian_major() (
    umask 077
    print_header "Debian 12 → 13 · 高风险升级向导"
    warn "升级不可由 Quench 配置备份或防断联计时器撤销；可能导致服务中断或重启后无法联网"
    echo '官方说明：https://www.debian.org/releases/trixie/release-notes/upgrading.en.html'
    echo '已知变化：https://www.debian.org/releases/trixie/release-notes/issues.en.html'
    system_update_session_ready || return 1
    txn_write_begin "Debian 12 → 13" || return 1
    trap 'txn_write_end' EXIT
    system_update_run_prepare || return 1
    system_update_require_python || return $?
    local ANSWER TIMER DIFF_RC=0 PREP_RC=0
    system_update_major_preflight || PREP_RC=$?
    case "$PREP_RC" in
        0) : ;;
        2|3)
            printf 'operation=debian-12-to-13\npreparation_exit_code=%s\nstatus=not-started\n' "$PREP_RC" > "$QUENCH_UPDATE_RUN/result.txt" || return 1
            if [ "$PREP_RC" = 2 ]; then info "已取消准备，尚未开始 Debian 13 升级"; fi
            return 0 ;;
        *) return "$PREP_RC" ;;
    esac
    # Freeze the exact candidate before asking. A changed live source must not
    # be silently re-staged after the user approved a different plan.
    cp -p "$QUENCH_UPDATE_MAJOR_SOURCE" "$QUENCH_UPDATE_RUN/source-before" || return 1
    system_update_sources stage bookworm "$QUENCH_UPDATE_RUN/source-new" || return 1
    cmp -s "$QUENCH_UPDATE_MAJOR_SOURCE" "$QUENCH_UPDATE_RUN/source-before" || { error "生成计划期间源文件发生变化，请重新运行向导"; return 1; }
    info "软件源变更预览（确认后才应用；镜像列表原文件不改动）："
    diff -u "$QUENCH_UPDATE_RUN/source-before" "$QUENCH_UPDATE_RUN/source-new" || DIFF_RC=$?
    [ "$DIFF_RC" -le 1 ] || { error "无法展示源变更，已停止"; return 1; }
    confirm_change_preview "升级前必须由你确认" \
        "已创建可恢复的供应商磁盘快照及独立业务数据备份，控制台/救援系统确实可用" \
        "已核对 1Panel、Docker、数据库、代理及网站对 Debian 13 的兼容性" \
        "同意以上源变更；已有维护窗口，配置冲突由你选择，Quench 不自动重启" || return 0
    read -rp "输入 UPGRADE 12 TO 13 确认开始（其他输入取消）: " ANSWER || return 0
    [ "$ANSWER" = 'UPGRADE 12 TO 13' ] || { info "已取消"; return 0; }
    cmp -s "$QUENCH_UPDATE_MAJOR_SOURCE" "$QUENCH_UPDATE_RUN/source-before" || { error "源文件在确认期间发生变化，请重新运行向导"; return 1; }
    system_update_backports_guard || return 1
    system_update_backup || return 1
    QUENCH_UPDATE_MAJOR_PHASE=prepared
    QUENCH_UPDATE_MAJOR_TIMERS=""
    QUENCH_UPDATE_MAJOR_STAGE=""
    trap 'QUENCH_UPDATE_MAJOR_RC=$?; trap - EXIT; system_update_major_cleanup "$QUENCH_UPDATE_MAJOR_RC"; exit $?' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    system_update_major_phase prepared || return 1
    for TIMER in apt-daily.timer apt-daily-upgrade.timer; do
        if systemctl is-active --quiet "$TIMER"; then
            QUENCH_UPDATE_MAJOR_TIMERS="$QUENCH_UPDATE_MAJOR_TIMERS $TIMER"
            printf '%s\n' "$TIMER" >> "$QUENCH_UPDATE_RUN/timers-before.txt" || return 1
            systemctl stop "$TIMER" || return 1
        fi
    done
    # Recheck no package updater started while the confirmation dialog was open.
    for TIMER in apt-daily.service apt-daily-upgrade.service; do
        if systemctl is-active --quiet "$TIMER"; then error "$TIMER 已启动，取消迁移，请等待完成"; return 1; fi
    done
    cmp -s "$QUENCH_UPDATE_MAJOR_SOURCE" "$QUENCH_UPDATE_RUN/source-before" || { error "源文件在确认期间发生变化"; return 1; }
    QUENCH_UPDATE_MAJOR_STAGE=$(mktemp "${QUENCH_UPDATE_MAJOR_SOURCE}.quench-upgrade.XXXXXX") || return 1
    cp "$QUENCH_UPDATE_RUN/source-new" "$QUENCH_UPDATE_MAJOR_STAGE" && chmod 644 "$QUENCH_UPDATE_MAJOR_STAGE" || return 1
    mv "$QUENCH_UPDATE_MAJOR_STAGE" "$QUENCH_UPDATE_MAJOR_SOURCE" || return 1
    # Assign phase before any fallible operation after the rename.
    QUENCH_UPDATE_MAJOR_PHASE=sources-switched
    system_update_major_phase sources-switched || return 1
    system_update_logged env LC_ALL=C apt-get -o APT::Update::Error-Mode=any update || return 1
    system_update_apt_origins_guard trixie || return 1
    system_update_logged env LC_ALL=C apt-get -s dist-upgrade || return 1
    confirm_change_preview "已切换 trixie，是否进入软件包升级阶段？" \
        "先最小升级、再完整升级；APT 每阶段仍会列出计划并询问" \
        "从下一步开始，发生失败也不会自动把源改回 Debian 12" || return 0
    system_update_sources major trixie >/dev/null || return 1
    system_update_major_phase packages-started || return 1
    system_update_logged env LC_ALL=C NEEDRESTART_MODE=l apt-get -o DPkg::Lock::Timeout=60 --no-remove upgrade || return 1
    system_update_logged env LC_ALL=C NEEDRESTART_MODE=l apt-get -o DPkg::Lock::Timeout=60 dist-upgrade || return 1
    [ "$(system_update_debian_code)" = trixie ] || { error "发行版未升级到 Debian 13，不能确认完成"; return 1; }
    LC_ALL=C apt-get -s dist-upgrade > "$QUENCH_UPDATE_RUN/trixie-remaining.txt" 2>&1 || return 1
    if grep -Eq '^(Inst|Remv) ' "$QUENCH_UPDATE_RUN/trixie-remaining.txt"; then
        cat "$QUENCH_UPDATE_RUN/trixie-remaining.txt"
        error "仍有待升级或删除的软件包，尚不能确认跨版本升级完成"; return 1
    fi
    system_update_postcheck || return 1
    system_update_major_phase complete || return 1
    info "Debian 13 软件包升级完成。请从维护窗口重启，再检查 SSH、网络及业务服务"
    warn "不要立即清理旧内核；先确认新内核正常启动。不会自动重启"
)

system_update_manager() {
    local CH
    while true; do
        print_header "系统与软件更新"
        printf '  系统：%s %s  包管理器：%s\n' "$(system_update_os_value ID)" "$(system_update_os_value VERSION_ID)" "$(system_package_manager)"
        ui_hint "更新到配置仓库的候选版本；不是追逐上游最新版本。容器镜像和手动安装程序由各自入口管理。"
        menu_pair 1 "刷新并检查更新" 2 "更新当前系统（推荐，不删包）"
        menu_pair 3 "仅安装安全更新" 4 "选择软件包更新"
        menu_pair 5 "自动安全更新设置" 6 "更新后健康检查"
        menu_pair 7 "仅清理下载缓存" 8 "预览并移除不再需要的依赖"
        menu_pair f "完整依赖更新（可能删包）" v "Debian 12 → 13 升级向导" "$YELLOW" "$RED"
        menu_item 0 "返回"
        read -rp "$(ui_prompt '选择 [0-8 / f / v]: ')" CH || return 0
        case "$CH" in
            1) system_update_action check ;;
            2) system_update_dispatch current ;;
            3) system_update_dispatch security ;;
            4) system_update_dispatch packages ;;
            5) system_update_auto_menu ;;
            6) system_update_postcheck ;;
            7) system_update_clean_cache ;;
            8) system_update_dispatch autoremove ;;
            f|F) system_update_dispatch full ;;
            v|V) system_update_dispatch major ;;
            0) return 0 ;;
            *) warn "无效选项"; continue ;;
        esac
        ui_pause
    done
}
# ══════════════════════════════════════════════════════════
#  首次开荒向导
# ══════════════════════════════════════════════════════════

FIRST_RUN_NETWORK_SECURITY_FILE="${FIRST_RUN_NETWORK_SECURITY_FILE:-/etc/sysctl.d/98-vps-quench-network-security.conf}"

first_run_route_ok() {
    command -v ip >/dev/null 2>&1 || return 1
    ip -4 route get 1.1.1.1 >/dev/null 2>&1 \
        || ip -6 route get 2606:4700:4700::1111 >/dev/null 2>&1
}

first_run_dns_ok() {
    if command -v getent >/dev/null 2>&1; then
        getent ahosts github.com >/dev/null 2>&1
    elif command -v nslookup >/dev/null 2>&1; then
        nslookup github.com >/dev/null 2>&1
    else
        ping -c 1 -W 3 github.com >/dev/null 2>&1
    fi
}

first_run_access_ready() {
    [ "$(user_ready_admin_count)" -gt 0 ] \
        && [ "$(get_config PasswordAuthentication)" = no ] \
        && [ "$(get_config KbdInteractiveAuthentication)" = no ] \
        && [ "$(get_config PubkeyAuthentication)" = yes ] \
        && [ "$(get_config PermitRootLogin)" = no ] \
        && ! ssh_read_port_state
}

first_run_firewall_ready() {
    local TYPE PORT
    TYPE=$(fw_detect)
    case "$TYPE" in
        ufw|firewalld) [ "$(fw_running "$TYPE")" = active ] || return 1 ;;
        *) return 1 ;;
    esac
    while IFS= read -r PORT; do
        [ -n "$PORT" ] || continue
        firewall_port_ready "$PORT" || return 1
    done < <(ssh_effective_ports)
}

first_run_fail2ban_ready() {
    [ "$(f2b_status)" = running ] \
        && f2b_managed_ports_match "$(ssh_effective_ports_csv)" \
        && f2b_runtime_healthy
}

first_run_firewall_mode_ready() {
    [ "$(fw_detect)" = ufw ] || return 0
    [ -f "$QUENCH_SSH_FIREWALL_MODE_FILE" ] || return 1
    local MODE PORT PORTS
    MODE=$(fw_ssh_mode_get) || return 1
    PORTS=$(ssh_effective_ports) || return 1
    [ -n "$PORTS" ] || return 1
    while IFS= read -r PORT; do
        fw_ufw_ssh_rule_ready "$PORT" "$MODE" || return 1
    done <<< "$PORTS"
}

first_run_ssh_baseline_ready() {
    [ "$(get_config PubkeyAuthentication)" = yes ] \
        && [ "$(get_config PermitEmptyPasswords)" = no ] \
        && [ "$(get_config MaxAuthTries)" = 4 ] \
        && [ "$(get_config LoginGraceTime)" = 30 ] \
        && [ "$(get_config X11Forwarding)" = no ]
}

first_run_network_security_pairs() {
    cat <<'EOF'
net.ipv4.tcp_syncookies|1
net.ipv4.conf.all.accept_redirects|0
net.ipv4.conf.default.accept_redirects|0
net.ipv4.conf.all.send_redirects|0
net.ipv4.conf.default.send_redirects|0
net.ipv4.conf.all.accept_source_route|0
net.ipv4.conf.default.accept_source_route|0
net.ipv4.icmp_echo_ignore_broadcasts|1
net.ipv4.icmp_ignore_bogus_error_responses|1
net.ipv6.conf.all.accept_redirects|0
net.ipv6.conf.default.accept_redirects|0
EOF
}

first_run_sysctl_file_value() {
    local KEY="$1" FILE="${2:-$FIRST_RUN_NETWORK_SECURITY_FILE}"
    awk -F= -v key="$KEY" '
        {
            lhs=$1
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", lhs)
        }
        lhs == key {
            sub(/^[^=]*=[[:space:]]*/, "")
            gsub(/[[:space:]]+$/, "")
            value=$0
        }
        END {if (value != "") print value}
    ' "$FILE" 2>/dev/null
}

first_run_network_security_ready() {
    local KEY EXPECTED CURRENT PERSISTED SUPPORTED=0
    command -v sysctl >/dev/null 2>&1 || return 1
    [ -f "$FIRST_RUN_NETWORK_SECURITY_FILE" ] || return 1
    while IFS='|' read -r KEY EXPECTED; do
        [ -n "$KEY" ] || continue
        CURRENT=$(sysctl -n "$KEY" 2>/dev/null) || continue
        SUPPORTED=$((SUPPORTED + 1))
        PERSISTED=$(first_run_sysctl_file_value "$KEY")
        [ "$CURRENT" = "$EXPECTED" ] && [ "$PERSISTED" = "$EXPECTED" ] || return 1
    done < <(first_run_network_security_pairs)
    [ "$SUPPORTED" -gt 0 ]
}

first_run_status_label() {
    "$@" >/dev/null 2>&1 && printf '已完成\n' || printf '需配置\n'
}

first_run_status_state() {
    "$@" >/dev/null 2>&1 && printf 'active\n' || printf 'warning\n'
}

first_run_print_status() {
    local DNS_LABEL DNS_STATE ACCESS_LABEL ACCESS_STATE FW_LABEL FW_STATE
    local F2B_LABEL F2B_STATE SSH_LABEL SSH_STATE UPDATE_LABEL UPDATE_STATE
    local NET_LABEL NET_STATE BBR_LABEL BBR_STATE TIME_LABEL TIME_STATE TIME_BACKEND
    if first_run_route_ok && first_run_dns_ok; then DNS_LABEL="正常"; DNS_STATE=active
    else DNS_LABEL="需检查"; DNS_STATE=warning; fi
    ACCESS_LABEL=$(first_run_status_label first_run_access_ready)
    ACCESS_STATE=$(first_run_status_state first_run_access_ready)
    FW_LABEL=$(first_run_status_label first_run_firewall_ready)
    FW_STATE=$(first_run_status_state first_run_firewall_ready)
    F2B_LABEL=$(first_run_status_label first_run_fail2ban_ready)
    F2B_STATE=$(first_run_status_state first_run_fail2ban_ready)
    SSH_LABEL=$(first_run_status_label first_run_ssh_baseline_ready)
    SSH_STATE=$(first_run_status_state first_run_ssh_baseline_ready)
    if system_auto_updates_supported; then
        UPDATE_LABEL=$(first_run_status_label system_auto_updates_enabled)
        UPDATE_STATE=$(first_run_status_state system_auto_updates_enabled)
    else
        UPDATE_LABEL="不支持"; UPDATE_STATE=unknown
    fi
    NET_LABEL=$(first_run_status_label first_run_network_security_ready)
    NET_STATE=$(first_run_status_state first_run_network_security_ready)
    if sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null | grep -qw bbr; then
        BBR_LABEL="已启用"; BBR_STATE=active
    else
        BBR_LABEL="可选"; BBR_STATE=unknown
    fi
    TIME_BACKEND=$(ts_backend_detect)
    if ts_ntp_synchronized "$TIME_BACKEND"; then
        TIME_LABEL="已同步"; TIME_STATE=active
    elif [ "$TIME_BACKEND" = conflict ]; then
        TIME_LABEL="后端冲突"; TIME_STATE=warning
    else
        TIME_LABEL="需检查"; TIME_STATE=warning
    fi

    status_pair "网络 / DNS" "$DNS_LABEL" "$DNS_STATE" "用户 / SSH" "$ACCESS_LABEL" "$ACCESS_STATE"
    status_pair "防火墙" "$FW_LABEL" "$FW_STATE" "Fail2ban" "$F2B_LABEL" "$F2B_STATE"
    status_pair "SSH 基线" "$SSH_LABEL" "$SSH_STATE" "自动更新" "$UPDATE_LABEL" "$UPDATE_STATE"
    status_pair "网络安全" "$NET_LABEL" "$NET_STATE" "时间同步" "$TIME_LABEL" "$TIME_STATE"
    status_pair "BBR" "$BBR_LABEL" "$BBR_STATE"
}

first_run_preflight() {
    print_header "首次开荒 · 环境、DNS 与时间预检"
    local OS_INFO KERNEL VIRT IFACE ROUTE_STATE=warning DNS_STATE=warning TIME_STATE=warning
    local TIME_BACKEND ANSWER=""
    OS_INFO=$(detect_os 2>/dev/null || echo unknown)
    KERNEL=$(uname -r 2>/dev/null || echo unknown)
    VIRT=$(systemd-detect-virt 2>/dev/null || true)
    VIRT=${VIRT:-unknown}
    IFACE=$(default_iface 2>/dev/null || true)
    first_run_route_ok && ROUTE_STATE=active
    first_run_dns_ok && DNS_STATE=active
    TIME_BACKEND=$(ts_backend_detect)
    ts_ntp_synchronized "$TIME_BACKEND" && TIME_STATE=active
    status_pair "系统" "$OS_INFO · $KERNEL" active "虚拟化" "$VIRT" unknown
    status_pair "默认网卡" "${IFACE:-未检测到}" "$ROUTE_STATE" "DNS 解析" "$([ "$DNS_STATE" = active ] && echo 正常 || echo 失败)" "$DNS_STATE"
    status_pair "时间同步" "$([ "$TIME_STATE" = active ] && echo 正常 || echo 需检查)" "$TIME_STATE" "NTP 后端" "$(ts_backend_label "$TIME_BACKEND")" "$TIME_STATE"
    echo ""
    if [ "$ROUTE_STATE" != active ]; then
        error "没有可用的 IPv4/IPv6 默认路由，请先修复网络"
        audit_action "首次开荒环境预检：默认路由失败" FAILED
        return 1
    fi
    if [ "$DNS_STATE" = active ]; then
        info "当前 DNS 解析正常，按安全默认保持现有配置不变"
        if [ "$TIME_STATE" != active ]; then
            warn "系统时间尚未确认同步；建议完成向导后进入时间模块诊断或修复"
        fi
        audit_action "首次开荒环境与 DNS 预检" SUCCESS
        return 0
    fi
    warn "当前 DNS 无法解析 github.com；继续安装软件前建议先修复"
    ui_read_yes_no ANSWER "  是否进入 DNS 管理进行修复？(Y/n，默认Y): " y || return 1
    ANSWER=${ANSWER:-y}
    if echo "$ANSWER" | grep -qiE '^y(es)?$'; then
        dns_menu
        if first_run_dns_ok; then
            info "DNS 解析已恢复"
            [ "$TIME_STATE" = active ] || warn "系统时间尚未确认同步；建议进入时间模块诊断或修复"
            return 0
        fi
    fi
    audit_action "首次开荒环境预检：DNS 失败" FAILED
    return 1
}

first_run_ssh_baseline_render() {
    local FILE="$1"
    set_config_file "$FILE" PubkeyAuthentication yes
    set_config_file "$FILE" PermitEmptyPasswords no
    set_config_file "$FILE" MaxAuthTries 4
    set_config_file "$FILE" LoginGraceTime 30
    set_config_file "$FILE" X11Forwarding no
}

first_run_ssh_baseline_apply() {
    print_header "首次开荒 · SSH 基础加固"
    first_run_ssh_baseline_ready && { info "SSH 基础加固已经生效，无需重复修改"; return 0; }
    command -v sshd >/dev/null 2>&1 || { error "未找到 sshd，无法应用 SSH 基线"; return 1; }
    [ -f "$SSHD_CONFIG" ] || { error "SSH 主配置不存在：$SSHD_CONFIG"; return 1; }
    local CANDIDATE BASE_SUM
    CANDIDATE=$(quench_mktemp) || return 1
    cp "$SSHD_CONFIG" "$CANDIDATE" || { rm -f "$CANDIDATE"; return 1; }
    BASE_SUM=$(file_sha256 "$CANDIDATE" 2>/dev/null || true)
    [ -n "$BASE_SUM" ] || { rm -f "$CANDIDATE"; error "无法计算配置基准哈希，拒绝应用"; return 1; }
    first_run_ssh_baseline_render "$CANDIDATE" || { rm -f "$CANDIDATE"; return 1; }
    if ! confirm_file_diff "$SSHD_CONFIG" "$CANDIDATE" "SSH 基础加固"; then
        rm -f "$CANDIDATE"
        warn "已取消，SSH 配置未修改"
        return 0
    fi
    txn_write_begin "SSH 基础加固" || { rm -f "$CANDIDATE"; return 1; }
    if [ "$(file_sha256 "$SSHD_CONFIG" 2>/dev/null || true)" != "$BASE_SUM" ]; then
        rm -f "$CANDIDATE"; txn_write_end
        error "sshd_config 在确认期间被其他操作修改，已放弃本次应用；请重新运行"
        return 1
    fi
    backup_config || { rm -f "$CANDIDATE"; txn_write_end; return 1; }
    if ! atomic_replace_file "$CANDIDATE" "$SSHD_CONFIG"; then
        rm -f "$CANDIDATE"
        error "SSH 配置写入失败"
        txn_write_end; return 1
    fi
    rm -f "$CANDIDATE"
    if ! apply_and_restart || ! first_run_ssh_baseline_ready; then
        error "SSH 基础参数未完全生效，正在恢复"
        ssh_restore_last_backup
        txn_write_end; return 1
    fi
    audit_action "应用首次开荒 SSH 基础加固" SUCCESS
    info "SSH 基础加固已生效：认证尝试 4 次、登录等待 30 秒、关闭 X11 转发"
    txn_write_end
}

# 返回 0 只代表“确认恢复成功”。原来文件恢复和每一条 sysctl 回写都 || true，
# 结果无论恢复成没成都报成功，调用方据此取消了安全网。
first_run_network_security_restore() {
    local EXISTED="$1" BACKUP="$2" RUNTIME="$3" KEY VALUE RC=0
    if [ "$EXISTED" = yes ]; then
        atomic_replace_file "$BACKUP" "$FIRST_RUN_NETWORK_SECURITY_FILE" || RC=1
    else
        rm -f "$FIRST_RUN_NETWORK_SECURITY_FILE" || RC=1
    fi
    while IFS='|' read -r KEY VALUE; do
        [ -n "$KEY" ] || continue
        sysctl -w "${KEY}=${VALUE}" >/dev/null 2>&1 || RC=1
    done < "$RUNTIME"
    return "$RC"
}

first_run_network_security_apply() {
    print_header "首次开荒 · 内核网络安全基线"
    first_run_network_security_ready && { info "内核网络安全基线已经生效"; return 0; }
    ensure_sysctl || return 1
    has_sysctl_write || { error "当前容器或宿主机不允许写入 sysctl"; return 1; }
    local CANDIDATE RUNTIME BACKUP EXISTED=no KEY EXPECTED CURRENT COUNT=0
    CANDIDATE=$(quench_mktemp) || return 1
    RUNTIME=$(quench_mktemp) || { rm -f "$CANDIDATE"; return 1; }
    BACKUP=$(quench_mktemp) || { rm -f "$CANDIDATE" "$RUNTIME"; return 1; }
    {
        echo "# Managed by Quench first-run network security baseline."
        echo "# Performance tuning remains in /etc/sysctl.d/99-quench-bbr.conf."
        while IFS='|' read -r KEY EXPECTED; do
            [ -n "$KEY" ] || continue
            if CURRENT=$(sysctl -n "$KEY" 2>/dev/null); then
                printf '%s|%s\n' "$KEY" "$CURRENT" >> "$RUNTIME"
                printf '%s = %s\n' "$KEY" "$EXPECTED"
                COUNT=$((COUNT + 1))
            fi
        done < <(first_run_network_security_pairs)
    } > "$CANDIDATE"
    if [ "$COUNT" -eq 0 ]; then
        rm -f "$CANDIDATE" "$RUNTIME" "$BACKUP"
        error "当前内核没有可应用的网络安全参数"
        return 1
    fi
    if ! confirm_change_preview "内核网络安全基线" \
        "关闭 ICMP redirect、source route 与 IPv6 redirect 接受" \
        "启用 SYN cookies，并忽略广播 ICMP 与异常 ICMP 错误" \
        "只写入当前内核实际支持的 ${COUNT} 个参数" \
        "不修改 BBR、缓冲区、转发和 swappiness"; then
        rm -f "$CANDIDATE" "$RUNTIME" "$BACKUP"
        warn "已取消，内核网络参数未修改"
        return 0
    fi
    if [ -f "$FIRST_RUN_NETWORK_SECURITY_FILE" ]; then
        cp "$FIRST_RUN_NETWORK_SECURITY_FILE" "$BACKUP" || { rm -f "$CANDIDATE" "$RUNTIME" "$BACKUP"; return 1; }
        EXISTED=yes
    fi
    # 旧运行值随事务保存：延迟回滚要逐项恢复它们，只恢复配置文件再 sysctl --system 恢复不了
    safety_arm first_run_network_security "--sysctl-runtime=$RUNTIME" || { rm -f "$CANDIDATE" "$RUNTIME" "$BACKUP"; return 1; }
    if ! { mkdir -p "$(dirname "$FIRST_RUN_NETWORK_SECURITY_FILE")" \
        && cp "$CANDIDATE" "$FIRST_RUN_NETWORK_SECURITY_FILE" \
        && chmod 0644 "$FIRST_RUN_NETWORK_SECURITY_FILE"; } \
        || ! sysctl -p "$FIRST_RUN_NETWORK_SECURITY_FILE" >/dev/null 2>&1 \
        || ! first_run_network_security_ready; then
        error "网络安全基线应用失败，正在恢复原参数"
        if first_run_network_security_restore "$EXISTED" "$BACKUP" "$RUNTIME"; then
            safety_release_after_failure restored
        else
            safety_release_after_failure unverified
        fi
        rm -f "$CANDIDATE" "$RUNTIME" "$BACKUP"
        audit_action "应用首次开荒内核网络安全基线" FAILED
        return 1
    fi
    rm -f "$CANDIDATE" "$RUNTIME" "$BACKUP"
    audit_action "应用首次开荒内核网络安全基线" SUCCESS
    info "内核网络安全基线已应用，BBR 性能配置未被改动"
    safety_confirm
}

first_run_access_setup() {
    print_header "首次开荒 · 用户与 SSH 安全接管"
    first_run_access_ready && { info "非 root 公钥管理员和推荐 SSH 登录策略已经就绪"; return 0; }
    if ssh_read_port_state; then
        warn "检测到未完成的 SSH 端口迁移：$OLD_PORT → $NEW_PORT"
        change_port
        ssh_read_port_state && { warn "请先完成或回滚 SSH 端口迁移"; return 1; }
    fi
    if [ "$(user_ready_admin_count)" -eq 0 ]; then
        user_recommended_wizard
        first_run_access_ready
        return $?
    fi

    local ADMIN CONFIRM
    info "检测到可通过公钥接管的非 root 管理员，可直接完成 SSH 安全策略"
    ADMIN=$(user_select_ready_admin) || { warn "未选择管理员"; return 1; }
    warn "请先在另一个终端用 $ADMIN 的密钥登录，并成功执行 sudo -v"
    read -rp "  测试成功后输入管理员用户名 $ADMIN: " CONFIRM
    [ "$CONFIRM" = "$ADMIN" ] || { warn "未确认，SSH 策略未修改"; return 1; }
    ui_read_yes_no CONFIRM "  是否先迁移 SSH 端口？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$' && change_port
    ssh_apply_recommended_policy "$ADMIN" || return 1
    first_run_access_ready
}

first_run_recommended_firewall() {
    if command -v apt-get >/dev/null 2>&1 || command -v apk >/dev/null 2>&1; then
        printf 'ufw\n'
    elif command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; then
        printf 'firewalld\n'
    else
        printf 'unknown\n'
    fi
}

first_run_firewall_fail2ban_setup() {
    print_header "首次开荒 · 防火墙与 Fail2ban"
    local TYPE RECOMMENDED
    TYPE=$(fw_detect)
    case "$TYPE" in
        conflict)
            error "检测到 UFW 与 firewalld 冲突，请先选择并整理防火墙后端"
            firewall_menu
            ;;
        ufw|firewalld)
            if [ "$(fw_running "$TYPE")" != active ] || ! first_run_firewall_ready; then
                fw_install "$TYPE" || return 1
            else
                info "$TYPE 已运行，SSH 端口规则验证通过"
                if [ "$TYPE" = ufw ]; then
                    fw_ssh_mode_setup || return 1
                fi
            fi
            ;;
        none)
            RECOMMENDED=$(first_run_recommended_firewall)
            if [ "$RECOMMENDED" = unknown ]; then
                warn "无法自动推荐防火墙后端，请手动选择"
                firewall_menu
            else
                info "根据当前发行版推荐安装 $RECOMMENDED"
                fw_install "$RECOMMENDED" || return 1
            fi
            ;;
    esac
    first_run_firewall_ready || { error "防火墙尚未达到最小开放并保护 SSH 的状态"; return 1; }
    if safety_timer_pending; then
        warn "防火墙防断联回滚仍在计时；确认连接后再继续配置 Fail2ban"
        return 1
    fi
    if first_run_fail2ban_ready; then
        info "Fail2ban sshd jail 已运行，端口与当前 SSH 一致"
    else
        f2b_install || return 1
    fi
    first_run_fail2ban_ready || { error "Fail2ban 尚未通过运行状态与端口检查"; return 1; }
    audit_action "完成首次开荒防火墙与 Fail2ban" SUCCESS
}

# Onboarding runs in the current terminal; the package transaction, source
# checks, plan confirmation and failure handling are shared with the update center.
first_run_package_updates_setup() {
    local PM CHOICE MODE
    PM=$(system_package_manager)
    case "$PM" in
        apt)
            if ! system_update_debian_code >/dev/null; then
                warn "开荒软件更新目前支持 Debian 12/13；当前系统请通过包管理器手动更新，已跳过"
                return 0
            fi
            ;;
        dnf|yum|apk) : ;;
        *) info "当前包管理器不支持开荒整机更新，已跳过；OpenWrt 请使用逐包维护或固件升级"; return 0 ;;
    esac
    if safety_timer_pending; then
        warn "防断联回滚仍在计时；请先确认当前变更，再更新软件"
        return 1
    fi
    print_header "首次开荒 · 系统与软件更新"
    ui_hint "立即更新已安装软件；自动安全更新将在后续步骤单独配置。"
    ui_hint "开荒更新在当前终端执行；请保持连接，完成后继续向导，无需安装 tmux。"
    if [ "$PM" = apt ]; then
        ui_hint "先刷新 APT 索引，再预览并确认升级计划；保持当前 Debian 大版本。"
        menu_item "1" "更新当前系统（推荐，默认）  ${DIM}可安装新依赖，不删除已有包${NC}"
        menu_item "2" "完整依赖更新  ${DIM}相当于 full-upgrade，可能删除包，须核对计划${NC}"
    else
        menu_item "1" "更新当前系统（推荐，默认）  ${DIM}由 $PM 展示更新计划并确认${NC}"
    fi
    menu_item "0" "暂时跳过"
    menu_div
    while true; do
        if ! read -rp "$(ui_prompt '选择更新方式 [回车默认 1，0 跳过]: ')" CHOICE; then
            info "未选择更新方式，已跳过软件更新"
            return 0
        fi
        case "$CHOICE" in
            ""|1) MODE=current; break ;;
            2) if [ "$PM" = apt ]; then MODE=full; break; fi ;;
            0) info "已跳过软件更新，可稍后从开荒菜单 u 或系统与软件更新中心进入"; return 0 ;;
        esac
        if [ "$PM" = apt ]; then warn "请输入 1、2 或 0；回车选择 1"
        else warn "请输入 1 或 0；回车选择 1"; fi
    done
    system_update_terminal_ready || { error "开荒更新需要交互终端"; return 1; }
    system_update_action "$MODE" onboarding
}

first_run_auto_updates_apply() {
    print_header "首次开荒 · 自动安全更新"
    system_auto_updates_supported \
        || { warn "当前发行版不支持由 Quench 自动托管安全更新"; return 1; }
    system_auto_updates_enabled && { info "自动安全更新已经启用"; return 0; }
    confirm_change_preview "自动安全更新" \
        "启用发行版提供的定时安全更新" \
        "Debian / Ubuntu 明确禁止 unattended-upgrades 自动重启" \
        "更新安装后如需重启，将由系统提示并交给管理员安排" \
        || { warn "已取消"; return 0; }
    system_enable_auto_security_updates
}

first_run_final_audit() {
    security_audit
    echo ""
    menu_group "首次开荒基线"
    first_run_print_status
    audit_action "执行首次开荒最终体检" SUCCESS
}

first_run_offer_step() {
    local LABEL="$1" DEFAULT="$2" FUNCTION="$3" ANSWER
    ui_read_yes_no ANSWER "  ${LABEL}？($([ "$DEFAULT" = y ] && echo 'Y/n，默认Y' || echo 'y/N，默认N')): " "$DEFAULT" || return 1
    ANSWER=${ANSWER:-$DEFAULT}
    echo "$ANSWER" | grep -qiE '^y(es)?$' || { info "已跳过：$LABEL"; return 0; }
    "$FUNCTION"
}

first_run_performance_setup() {
    if safety_timer_pending; then
        warn "防断联回滚仍在计时；请先确认网络正常，再进行性能设置"
        return 1
    fi
    local CHOICE RC=0 CONTINUE="${1:-no}"
    print_header "首次开荒 · 网络性能设置"
    ui_hint "已启用 BBR 也可以重新实测；测速会消耗流量，进入向导后仍需单独确认"
    menu_item "1" "一键调优（推荐）  ${DIM}完整参数、实测扫描、自动整形、验证${NC}"
    menu_item "2" "仅启用 BBR＋FQ  ${DIM}不测速、不调其他参数、不新增限速${NC}"
    menu_item "3" "暂时跳过（默认）"
    menu_div
    while true; do
        if ! read -rp "$(ui_prompt '选择性能方案 [1-3，回车跳过]: ')" CHOICE; then
            info "未选择性能方案，已跳过"
            return 0
        fi
        case "$CHOICE" in
            1) bbr_measure_menu tune || RC=$?; break ;;
            2) bbr_enable_core || RC=$?; break ;;
            ""|3) info "已跳过网络性能设置，可稍后从网络性能调优菜单进入"; return 0 ;;
            *) warn "请输入 1、2 或 3；回车跳过" ;;
        esac
    done
    # Recommended onboarding immediately clears the screen for the final audit.
    # Standalone menus already pause once, and skipping needs no extra prompt.
    if [ "$CONTINUE" = continue ]; then ui_pause '按 Enter 继续开荒' || return 130; fi
    return "$RC"
}

first_run_recommended_flow() {
    print_header "首次开荒 · 推荐流程"
    echo "  环境与 DNS 预检 → 配置备份 → 系统与软件更新 → 用户与 SSH"
    echo "  → 防火墙与 Fail2ban → SSH 基线 → 自动安全更新 → 网络安全基线 → 性能方案选择 → 最终体检"
    echo ""
    ui_hint "每一步都会单独确认；已完成项目按实时状态跳过，可随时退出后重新进入"
    local ANSWER BACKUP PERF_RC=0 UPDATE_RC=0
    ui_read_yes_no ANSWER "  开始推荐流程？(y/N): " n || return 1
    echo "$ANSWER" | grep -qiE '^y(es)?$' || return 0

    first_run_preflight || { warn "预检未通过，推荐流程已停止"; return 1; }
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    BACKUP=$(config_backup_create first_run_wizard true) \
        && info "配置快照已创建：$BACKUP" \
        || { error "配置备份失败，推荐流程已停止"; return 1; }

    first_run_package_updates_setup || UPDATE_RC=$?
    if [ "$UPDATE_RC" -ne 0 ]; then
        warn "软件更新未完成，推荐流程已停止；请先处理更新错误，或重新进入后明确跳过"
        return "$UPDATE_RC"
    fi

    first_run_access_ready \
        || first_run_offer_step "配置用户与 SSH 安全接管" y first_run_access_setup \
        || { warn "用户与 SSH 步骤未完成，可稍后继续"; return 1; }
    first_run_firewall_ready && first_run_fail2ban_ready && first_run_firewall_mode_ready \
        || first_run_offer_step "配置防火墙与 Fail2ban" y first_run_firewall_fail2ban_setup \
        || { warn "防火墙与 Fail2ban 步骤未完成，可稍后继续"; return 1; }
    first_run_ssh_baseline_ready \
        || first_run_offer_step "应用 SSH 基础加固" y first_run_ssh_baseline_apply \
        || { warn "SSH 基础加固未完成，可稍后继续"; return 1; }
    if system_auto_updates_supported; then
        system_auto_updates_enabled \
            || first_run_offer_step "启用自动安全更新" y first_run_auto_updates_apply \
            || { warn "自动安全更新未完成，可稍后继续"; return 1; }
    else
        info "当前发行版不支持由 Quench 自动托管安全更新，已跳过"
    fi
    first_run_network_security_ready \
        || first_run_offer_step "应用内核网络安全基线" y first_run_network_security_apply \
        || { warn "内核网络安全基线未完成，可稍后继续"; return 1; }
    if safety_timer_pending; then
        warn "防断联回滚仍在计时；确认网络正常后再继续性能设置"
        return 1
    fi
    first_run_performance_setup continue || PERF_RC=$?
    [ "$PERF_RC" -ne 130 ] || return "$PERF_RC"
    first_run_final_audit
    if [ "$PERF_RC" -ne 0 ]; then
        warn "最终体检已执行，但性能步骤未完成；请检查提示，可稍后从网络性能调优菜单重试"
        return "$PERF_RC"
    fi
    info "首次开荒推荐流程已执行完成；请处理体检中仍显示的警告"
}

first_run_wizard() {
    local CHOICE BACKUP
    while true; do
        print_header "首次开荒向导"
        menu_group "实时状态"
        first_run_print_status
        echo ""
        menu_group "开荒步骤"
        menu_pair "1" "环境与 DNS 预检" "2" "创建配置备份"
        menu_item "u" "系统与软件更新（推荐先执行）"
        menu_pair "3" "用户与 SSH 安全接管" "4" "防火墙与 Fail2ban"
        menu_pair "5" "SSH 基础加固" "6" "自动安全更新"
        menu_pair "7" "内核网络安全基线" "8" "网络性能方案选择"
        menu_pair "9" "最终安全体检" "r" "按推荐顺序执行" "$CYAN" "$GREEN"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div
        echo ""
        read -rp "$(ui_prompt '选择步骤 [0-9 / u / r]: ')" CHOICE || return 0
        case "$CHOICE" in
            1) first_run_preflight; ui_pause ;;
            2)
                # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
                BACKUP=$(config_backup_create first_run_wizard true) \
                    && info "配置快照已创建：$BACKUP" \
                    || error "配置备份失败"
                ui_pause
                ;;
            3) first_run_access_setup; ui_pause ;;
            4) first_run_firewall_fail2ban_setup; ui_pause ;;
            5) first_run_ssh_baseline_apply; ui_pause ;;
            6) first_run_auto_updates_apply; ui_pause ;;
            7) first_run_network_security_apply; ui_pause ;;
            8) first_run_performance_setup; ui_pause ;;
            9) first_run_final_audit; ui_pause ;;
            u|U) first_run_package_updates_setup; ui_pause ;;
            r|R) first_run_recommended_flow; ui_pause ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}
# ══════════════════════════════════════════════════════════
#  常用软件管理
# ══════════════════════════════════════════════════════════

software_package_manager() {
    if command -v apt-get >/dev/null 2>&1; then echo apt
    elif command -v dnf >/dev/null 2>&1; then echo dnf
    elif command -v yum >/dev/null 2>&1; then echo yum
    elif command -v apk >/dev/null 2>&1; then echo apk
    elif command -v opkg >/dev/null 2>&1; then echo opkg
    elif command -v pacman >/dev/null 2>&1; then echo pacman
    else echo unknown
    fi
}

software_group_packages() {
    local PM="$1" GROUP="$2"
    case "$PM:$GROUP" in
        apt:base) echo "curl wget git jq unzip zip tar nano vim tmux screen ca-certificates" ;;
        apt:network) echo "iproute2 dnsutils mtr-tiny traceroute tcpdump netcat-openbsd socat nmap" ;;
        apt:monitor) echo "htop iftop iotop sysstat lsof ncdu" ;;
        apt:develop) echo "build-essential python3 python3-pip" ;;
        dnf:base|yum:base) echo "curl wget git jq unzip zip tar nano vim-enhanced tmux screen ca-certificates" ;;
        dnf:network|yum:network) echo "iproute bind-utils mtr traceroute tcpdump nmap-ncat socat nmap" ;;
        dnf:monitor|yum:monitor) echo "htop iftop iotop sysstat lsof ncdu" ;;
        dnf:develop|yum:develop) echo "gcc gcc-c++ make python3 python3-pip" ;;
        apk:base) echo "curl wget git jq unzip zip tar nano vim tmux screen ca-certificates" ;;
        apk:network) echo "iproute2 bind-tools mtr traceroute tcpdump netcat-openbsd socat nmap" ;;
        apk:monitor) echo "htop iftop iotop sysstat lsof ncdu" ;;
        apk:develop) echo "build-base python3 py3-pip" ;;
        opkg:base) echo "curl wget-ssl git git-http jq unzip zip tar nano-full vim-fuller tmux screen ca-bundle" ;;
        opkg:network) echo "ip-full bind-dig mtr traceroute tcpdump netcat socat nmap" ;;
        opkg:monitor) echo "htop iftop iotop sysstat lsof ncdu" ;;
        opkg:develop) echo "python3 python3-pip make gcc" ;;
        pacman:base) echo "curl wget git jq unzip zip tar nano vim tmux screen ca-certificates" ;;
        pacman:network) echo "iproute2 bind mtr traceroute tcpdump openbsd-netcat socat nmap" ;;
        pacman:monitor) echo "htop iftop iotop sysstat lsof ncdu" ;;
        pacman:develop) echo "base-devel python python-pip" ;;
    esac
}

software_refresh_index() {
    case "$1" in
        apt) apt-get -o APT::Update::Error-Mode=any update -qq ;;
        dnf) dnf makecache -q ;;
        yum) yum makecache -q ;;
        apk) apk update ;;
        opkg) opkg update ;;
        pacman) return 0 ;; # pacman 必须在安装时使用 -Syu，禁止单独 -Sy。
        *) return 1 ;;
    esac
}

software_install_transaction() {
    local PM="$1" PACKAGES="$2"
    # PACKAGES 仅来自内置清单或严格的软件包名校验，需要在此按词传给包管理器。
    # shellcheck disable=SC2086
    case "$PM" in
        apt) DEBIAN_FRONTEND=noninteractive apt-get install -y $PACKAGES ;;
        dnf) dnf install -y $PACKAGES ;;
        yum) yum install -y $PACKAGES ;;
        apk) apk add --no-cache $PACKAGES ;;
        opkg) opkg install $PACKAGES ;;
        pacman) pacman -Syu --noconfirm --needed $PACKAGES ;;
        *) return 1 ;;
    esac
}

# Query package databases, never infer package installation from a command name.
software_package_state() {
    local PM="$1" PACKAGE="$2" OUT RC=0
    case "$PM" in
        apt)
            OUT=$(LC_ALL=C dpkg-query -W -f='${Status}' -- "$PACKAGE" 2>&1) || RC=$?
            if [ "$RC" = 0 ] && [ "$OUT" = 'install ok installed' ]; then echo installed
            elif { [ "$RC" = 1 ] && [[ "$OUT" == 'dpkg-query: no packages found matching '* ]]; } \
                || [ "$OUT" = 'unknown ok not-installed' ] || [ "$OUT" = 'deinstall ok config-files' ]; then echo missing
            else echo unknown; fi ;;
        dnf|yum)
            OUT=$(LC_ALL=C rpm -q --qf '%{NAME}\n' -- "$PACKAGE" 2>&1) || RC=$?
            if [ "$RC" = 0 ]; then echo installed
            elif [ "$RC" = 1 ] && [[ "$OUT" == *' is not installed' ]]; then echo missing
            else echo unknown; fi ;;
        apk)
            OUT=$(LC_ALL=C apk info -e "$PACKAGE" 2>&1) || RC=$?
            if [ "$RC" = 0 ]; then echo installed
            elif [ "$RC" = 1 ] && [ -z "$OUT" ]; then echo missing
            else echo unknown; fi ;;
        opkg)
            OUT=$(LC_ALL=C opkg status "$PACKAGE" 2>&1) || RC=$?
            if [ "$RC" != 0 ]; then echo unknown
            elif printf '%s\n' "$OUT" | grep -q '^Status: .* ok installed$'; then echo installed
            elif [ -z "$OUT" ]; then echo missing
            else echo unknown; fi ;;
        pacman)
            OUT=$(LC_ALL=C pacman -Q -- "$PACKAGE" 2>&1) || RC=$?
            if [ "$RC" = 0 ]; then echo installed
            elif [ "$RC" = 1 ] && [[ "$OUT" == *' was not found' ]]; then echo missing
            else echo unknown; fi ;;
        *) echo unknown ;;
    esac
}

software_result_report() {
    local PM="$1" BEFORE="$2" PACKAGES="$3" PACKAGE STATE
    QUENCH_SOFTWARE_MISSING=""; QUENCH_SOFTWARE_UNKNOWN=0
    printf '\n软件包安装结果：\n'
    for PACKAGE in $PACKAGES; do
        STATE=$(software_package_state "$PM" "$PACKAGE")
        case "$STATE" in
            installed)
                if [[ " $BEFORE " == *" $PACKAGE "* ]]; then printf '  [原已安装，现仍就绪] %s\n' "$PACKAGE"
                else printf '  [安装已确认] %s\n' "$PACKAGE"; fi ;;
            missing)
                printf '  [未安装] %s\n' "$PACKAGE"
                QUENCH_SOFTWARE_MISSING="${QUENCH_SOFTWARE_MISSING}${QUENCH_SOFTWARE_MISSING:+ }$PACKAGE" ;;
            *) printf '  [状态异常/无法确认] %s\n' "$PACKAGE"; QUENCH_SOFTWARE_UNKNOWN=1 ;;
        esac
    done
}

software_retry_ready() {
    local PM="$1" RETRY_PACKAGES="$2" AUDIT
    # Automatic retry is restricted to APT, where both the package database and
    # a no-removal dependency plan can be checked. Other managers show results.
    [ "$PM" = apt ] || { warn "当前包管理器不自动重试；请处理错误后重新选择未安装项"; return 1; }
    AUDIT=$(dpkg --audit 2>&1) || return 1
    [ -z "$AUDIT" ] || { printf '%s\n' "$AUDIT"; warn "dpkg 状态未就绪，停止重试"; return 1; }
    apt-get -o DPkg::Lock::Timeout=60 check || return 1
    # shellcheck disable=SC2086 # validated built-in or user package names
    apt-get -s --no-remove install $RETRY_PACKAGES
}

software_retry_terminal() { [ -t 0 ] && [ -t 1 ]; }

software_install_packages() {
    local PM="$1" PACKAGES="$2" COUNT PACKAGE BEFORE="" STATE RC=0 ANSWER
    local QUENCH_SOFTWARE_MISSING="" QUENCH_SOFTWARE_UNKNOWN=0
    [ -n "$PACKAGES" ] || return 1
    COUNT=$(printf '%s\n' "$PACKAGES" | wc -w | tr -d ' ')
    [ "$COUNT" -gt 0 ] || return 1
    for PACKAGE in $PACKAGES; do
        [[ "$PACKAGE" =~ ^[A-Za-z0-9][A-Za-z0-9.+_-]*$ ]] && [[ "$PACKAGE" != *- ]] || { error "无效软件包名"; return 1; }
        STATE=$(software_package_state "$PM" "$PACKAGE")
        if [ "$STATE" = installed ]; then BEFORE="$BEFORE $PACKAGE"; fi
    done
    if [ "$PM" != pacman ]; then
        info "正在刷新软件包索引..."
        software_refresh_index "$PM" || {
            error "软件包索引刷新失败，已停止安装，避免使用过期或不一致的元数据"
            audit_action "常用软件索引刷新失败：${PM}" FAILED
            return 1
        }
    else
        warn "Arch Linux 将执行完整 pacman -Syu，避免不受支持的部分升级"
    fi
    info "正在通过单个包管理器事务安装 ${COUNT} 个软件包..."
    software_install_transaction "$PM" "$PACKAGES" || RC=$?
    software_result_report "$PM" "$BEFORE" "$PACKAGES"
    if [ -n "$QUENCH_SOFTWARE_MISSING" ] && [ "$QUENCH_SOFTWARE_UNKNOWN" = 0 ] \
        && software_retry_terminal; then
        if software_retry_ready "$PM" "$QUENCH_SOFTWARE_MISSING"; then
            ui_read_yes_no ANSWER "仅对未安装的软件包重试一次？(y/N): " n || ANSWER=n
            if [ "$ANSWER" = y ]; then
                # Preserve APT's no-removal guarantee for the actual retry too.
                RC=0
                # shellcheck disable=SC2086 # package list validated above
                DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=60 --no-remove install -y $QUENCH_SOFTWARE_MISSING || RC=$?
                software_result_report "$PM" "$BEFORE" "$PACKAGES"
            fi
        fi
    fi
    if [ "$RC" = 0 ] && [ -z "$QUENCH_SOFTWARE_MISSING" ] && [ "$QUENCH_SOFTWARE_UNKNOWN" = 0 ]; then
        info "软件安装完成 ✓"
        audit_action "安装常用软件：${PM}，${COUNT}个包" SUCCESS
    else
        error "安装未全部确认成功；请查看逐项结果及包管理器输出，已成功的项目会保留"
        audit_action "安装常用软件失败：${PM}，${COUNT}个包" FAILED
        return 1
    fi
}

common_software_menu() {
    while true; do
        print_header "常用软件管理"
        local PM; PM=$(software_package_manager)
        echo -e "  包管理器：${BOLD}$PM${NC}"
        ui_hint "可多选，例如 1 2 3；重复软件会自动去重"
        echo ""; menu_div
        menu_item "1" "基础工具  ${DIM}curl / wget / git / jq / tmux / 编辑器${NC}"
        menu_item "2" "网络诊断  ${DIM}mtr / tcpdump / socat / nmap / DNS${NC}"
        menu_item "3" "系统监控  ${DIM}htop / iftop / iotop / sysstat / ncdu${NC}"
        menu_item "4" "开发环境  ${DIM}编译工具 / Python / pip${NC}"
        menu_item "5" "全部推荐软件"
        menu_item "6" "安装自定义软件包"
        menu_item "0" "返回主菜单" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择分类 [0-6，可多选]: ')" CHOICES
        [ "$CHOICES" = "0" ] && return
        [ "$PM" != unknown ] || { error "未识别到支持的包管理器"; ui_pause; return; }

        local PACKAGES="" CH GROUP PKG G
        CHOICES=${CHOICES//,/ }
        for CH in $CHOICES; do
            case "$CH" in
                1) GROUP=base ;;
                2) GROUP=network ;;
                3) GROUP=monitor ;;
                4) GROUP=develop ;;
                5) GROUP="base network monitor develop" ;;
                6)
                    read -rp "$(ui_prompt '输入软件包名称: ')" PKG
                    if ! printf '%s\n' "$PKG" | grep -qE '^[A-Za-z0-9.+_-]+$'; then
                        error "软件包名称格式无效"; continue
                    fi
                    PACKAGES="$PACKAGES $PKG"
                    continue
                    ;;
                *) warn "忽略无效分类：$CH"; continue ;;
            esac
            for G in $GROUP; do
                for PKG in $(software_group_packages "$PM" "$G"); do
                    case " $PACKAGES " in *" $PKG "*) ;; *) PACKAGES="$PACKAGES $PKG" ;; esac
                done
            done
        done
        PACKAGES=${PACKAGES# }
        [ -n "$PACKAGES" ] || { warn "没有选择可安装的软件"; sleep 1; continue; }
        echo ""; echo -e "  ${BOLD}准备安装：${NC}"
        printf '%s\n' "$PACKAGES" | fold -s -w "$((BOX_W-4))" | sed 's/^/  /'
        confirm_change_preview "安装常用软件" "包管理器：$PM" \
            "单次事务包数量：$(printf '%s\n' "$PACKAGES" | wc -w | tr -d ' ')" \
            || { warn "已取消"; continue; }
        software_install_packages "$PM" "$PACKAGES"
        ui_pause
    done
}

software_menu() {
    common_software_menu
}
# ============================================================
#  Docker 生产环境安装与容器管理
# ============================================================

QUENCH_DOCKER_CONFIG="${QUENCH_DOCKER_CONFIG:-/etc/docker/daemon.json}"
QUENCH_DOCKER_STATE_DIR="${QUENCH_DOCKER_STATE_DIR:-$QUENCH_DATA_DIR/docker}"
QUENCH_COMPOSE_ROOT="${QUENCH_COMPOSE_ROOT:-/opt/quench/compose}"

docker_is_ready() {
    command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1
}

docker_status() {
    if ! command -v docker >/dev/null 2>&1; then echo not_installed
    elif docker info >/dev/null 2>&1; then echo running
    else echo stopped
    fi
}

docker_download_file() {
    local URL="$1" DEST="$2"
    case "$URL" in https://*) ;; *) error "只允许 HTTPS 下载"; return 1 ;; esac
    if command -v curl >/dev/null 2>&1; then
        curl --proto '=https' --tlsv1.2 -fL --retry 3 --connect-timeout 10 "$URL" -o "$DEST"
    elif command -v wget >/dev/null 2>&1; then
        wget --https-only -O "$DEST" "$URL"
    else
        error "需要先安装 curl 或 wget"
        return 1
    fi
}

docker_os_load() {
    [ -r /etc/os-release ] || { error "无法识别系统发行版"; return 1; }
    local ID="" VERSION_CODENAME="" VERSION_ID=""
    # os-release 是系统供应商提供的 shell 兼容键值文件。
    # shellcheck disable=SC1091
    . /etc/os-release
    DOCKER_OS_ID=$(printf '%s' "$ID" | tr '[:upper:]' '[:lower:]')
    DOCKER_OS_VERSION="$VERSION_ID"
    DOCKER_OS_CODENAME="$VERSION_CODENAME"
    if [ -z "$DOCKER_OS_CODENAME" ] && command -v lsb_release >/dev/null 2>&1; then
        DOCKER_OS_CODENAME=$(lsb_release -cs 2>/dev/null || true)
    fi
}

docker_apt_conflicts() {
    local PACKAGE
    for PACKAGE in docker.io docker-compose docker-compose-v2 docker-doc podman-docker containerd runc; do
        dpkg-query -W -f='${db:Status-Abbrev}' "$PACKAGE" 2>/dev/null | grep -q '^ii ' && printf '%s\n' "$PACKAGE"
    done
}

docker_install_apt() {
    local DISTRO="$DOCKER_OS_ID" ARCH KEYRING SOURCE STAGE CONFLICTS
    case "$DISTRO" in debian|ubuntu) ;; *) error "APT 系统不在 Docker 官方支持清单：$DISTRO"; return 1 ;; esac
    [ -n "$DOCKER_OS_CODENAME" ] || { error "无法识别发行版代号"; return 1; }
    ARCH=$(dpkg --print-architecture 2>/dev/null) || return 1
    KEYRING=/etc/apt/keyrings/docker.asc
    SOURCE=/etc/apt/sources.list.d/docker.sources
    CONFLICTS=$(docker_apt_conflicts)
    if [ -n "$CONFLICTS" ]; then
        warn "检测到与 Docker CE 冲突的软件包：$(tr '\n' ' ' <<< "$CONFLICTS")"
        read -rp "  输入 REMOVE-CONFLICTS 确认移除这些包（不会删除 /var/lib/docker）: " ACK
        [ "$ACK" = REMOVE-CONFLICTS ] || { warn "已取消安装"; return 1; }
        # shellcheck disable=SC2086 # values are from the fixed package list above
        apt-get remove -y $CONFLICTS || return 1
    fi
    apt-get update || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y ca-certificates curl python3 || return 1
    install -m 0755 -d /etc/apt/keyrings || return 1
    STAGE=$(mktemp /etc/apt/keyrings/.docker.asc.XXXXXX) || return 1
    docker_download_file "https://download.docker.com/linux/$DISTRO/gpg" "$STAGE" \
        || { rm -f "$STAGE"; return 1; }
    chmod 0644 "$STAGE" || { rm -f "$STAGE"; return 1; }
    mv "$STAGE" "$KEYRING" || return 1
    STAGE=$(mktemp /etc/apt/sources.list.d/.docker.sources.XXXXXX) || return 1
    cat > "$STAGE" <<EOF
Types: deb
URIs: https://download.docker.com/linux/$DISTRO
Suites: $DOCKER_OS_CODENAME
Components: stable
Architectures: $ARCH
Signed-By: $KEYRING
EOF
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    chmod 0644 "$STAGE" && mv "$STAGE" "$SOURCE" || { rm -f "$STAGE"; return 1; }
    apt-get update || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
        docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

docker_install_rpm() {
    local PM="$1" DISTRO="$DOCKER_OS_ID" REPO_DISTRO
    case "$DISTRO" in
        centos|rhel|fedora) REPO_DISTRO="$DISTRO" ;;
        rocky|almalinux)
            REPO_DISTRO=centos
            warn "$DISTRO 使用 Docker 的 CentOS 兼容仓库；这属于兼容安装路径"
            read -rp "  输入 USE-CENTOS-REPO 继续: " ACK
            [ "$ACK" = USE-CENTOS-REPO ] || return 1
            ;;
        *) error "RPM 系统不在当前支持清单：$DISTRO"; return 1 ;;
    esac
    "$PM" -y install "${PM}-plugins-core" ca-certificates curl python3 || {
        "$PM" -y install dnf-plugins-core ca-certificates curl python3 || return 1
    }
    "$PM" config-manager --add-repo "https://download.docker.com/linux/$REPO_DISTRO/docker-ce.repo" \
        || "$PM" config-manager addrepo \
            --from-repofile="https://download.docker.com/linux/$REPO_DISTRO/docker-ce.repo" \
        || return 1
    "$PM" -y install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

docker_install_alpine() {
    warn "Alpine 使用发行版仓库包，不是 Docker CE 官方仓库包"
    apk update && apk add --no-cache docker docker-cli-compose docker-cli-buildx python3 ca-certificates curl
}

docker_install() {
    local PM
    docker_os_load || return 1
    PM=$(software_package_manager)
    if docker_is_ready; then
        info "Docker 已运行：$(docker version --format '{{.Server.Version}}' 2>/dev/null)"
        return 0
    fi
    confirm_change_preview "安装 / 修复 Docker Engine" \
        "系统：$DOCKER_OS_ID ${DOCKER_OS_VERSION:-}" \
        "Debian/Ubuntu/RPM 系优先使用 Docker 官方软件仓库" \
        "安装 Compose 与 Buildx 插件；不会自动把用户加入 docker 组" || return 0
    case "$PM" in
        apt) docker_install_apt || { audit_action "通过官方仓库安装 Docker" FAILED; return 1; } ;;
        dnf|yum) docker_install_rpm "$PM" || { audit_action "通过官方仓库安装 Docker" FAILED; return 1; } ;;
        apk) docker_install_alpine || { audit_action "通过 Alpine 仓库安装 Docker" FAILED; return 1; } ;;
        *) error "当前包管理器不支持自动安装 Docker：$PM"; return 1 ;;
    esac
    svc_enable docker || warn "Docker 开机自启设置失败：重启后需要手动启动"
    svc_start docker || true
    if ! docker_is_ready; then
        error "Docker 包已安装，但守护进程未正常运行"
        audit_action "安装 Docker Engine" FAILED
        return 1
    fi
    docker compose version >/dev/null 2>&1 || { error "Docker Compose 插件不可用"; return 1; }
    audit_action "安装 Docker Engine" SUCCESS
    info "Docker Engine 与 Compose 插件安装完成 ✓"
    warn "尚未修改 daemon.json；建议继续应用生产基线"
}

docker_require_ready() {
    docker_is_ready && return 0
    error "Docker 未安装或服务未运行，请先执行安装 / 修复"
    return 1
}

docker_compose_available() {
    docker compose version >/dev/null 2>&1
}

docker_config_render() {
    local SOURCE="$1" DEST="$2"
    command -v python3 >/dev/null 2>&1 || { error "生成 JSON 配置需要 python3"; return 1; }
    python3 - "$SOURCE" "$DEST" <<'PY'
import json, pathlib, sys
source, dest = map(pathlib.Path, sys.argv[1:])
data = {}
if source.is_file():
    try:
        data = json.loads(source.read_text())
    except Exception as exc:
        raise SystemExit(f"现有 daemon.json 不是有效 JSON：{exc}")
if not isinstance(data, dict):
    raise SystemExit("daemon.json 顶层必须是对象")
data["log-driver"] = "local"
options = data.get("log-opts", {})
if not isinstance(options, dict):
    options = {}
options.update({"max-size": "20m", "max-file": "5"})
data["log-opts"] = options
data["live-restore"] = True
dest.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
PY
}

docker_config_validate() {
    local FILE="$1"
    if command -v dockerd >/dev/null 2>&1; then
        dockerd --validate --config-file="$FILE" >/dev/null 2>&1
    else
        python3 -m json.tool "$FILE" >/dev/null 2>&1
    fi
}

docker_apply_production_baseline() {
    docker_require_ready || return 1
    command -v python3 >/dev/null 2>&1 || pkg_install python3 || { error "无法安装 python3"; return 1; }
    local DIR STAGE BACKUP="" HAD_CONFIG=false RUNNING_COUNT FAILED=false RESTORED
    DIR=$(dirname "$QUENCH_DOCKER_CONFIG")
    mkdir -p "$DIR" "$QUENCH_DOCKER_STATE_DIR" || return 1
    chmod 700 "$QUENCH_DOCKER_STATE_DIR" 2>/dev/null || true
    STAGE=$(mktemp "$DIR/.daemon.json.quench.XXXXXX") || return 1
    docker_config_render "$QUENCH_DOCKER_CONFIG" "$STAGE" || { rm -f "$STAGE"; return 1; }
    docker_config_validate "$STAGE" || { rm -f "$STAGE"; error "Docker 配置预检失败"; return 1; }
    RUNNING_COUNT=$(docker ps -q 2>/dev/null | wc -l | tr -d ' ')
    confirm_change_preview "应用 Docker 生产基线" \
        "日志：local 驱动，单文件 20MB，最多 5 个" \
        "守护进程：live-restore=true" \
        "将重启 Docker；当前运行容器：$RUNNING_COUNT" || { rm -f "$STAGE"; return 0; }
    if [ -f "$QUENCH_DOCKER_CONFIG" ]; then
        HAD_CONFIG=true
        BACKUP=$(mktemp "$QUENCH_DOCKER_STATE_DIR/daemon.before.XXXXXX") || { rm -f "$STAGE"; return 1; }
        cp -p "$QUENCH_DOCKER_CONFIG" "$BACKUP" || { rm -f "$STAGE" "$BACKUP"; return 1; }
    fi
    chmod 0644 "$STAGE" && mv "$STAGE" "$QUENCH_DOCKER_CONFIG" || FAILED=true
    if [ "$FAILED" = false ]; then
        svc_restart docker || FAILED=true
        if [ "$FAILED" = false ]; then
            for _ in 1 2 3 4 5 6 7 8 9 10; do docker_is_ready && break; sleep 1; done
            docker_is_ready || FAILED=true
        fi
    fi
    if [ "$FAILED" = true ]; then
        RESTORED=true
        if [ "$HAD_CONFIG" = true ]; then
            atomic_restore_file "$BACKUP" "$QUENCH_DOCKER_CONFIG" || RESTORED=false
        else
            rm -f "$QUENCH_DOCKER_CONFIG" || RESTORED=false
        fi
        svc_restart docker || true
        rm -f "$STAGE"
        if [ "$RESTORED" = true ]; then
            rm -f "$BACKUP"
            error "Docker 未能使用新配置启动，已恢复原 daemon.json"
        else
            error "Docker 未能使用新配置启动，且原 daemon.json 恢复失败"
            error "备份已保留：$BACKUP"
        fi
        audit_action "应用 Docker 生产基线" FAILED
        return 1
    fi
    rm -f "$BACKUP"
    audit_action "应用 Docker 生产基线" SUCCESS
    info "Docker 生产基线已应用并通过服务回读 ✓"
}

docker_firewall_status() {
    if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q '^Status: active'; then echo ufw
    elif command -v firewall-cmd >/dev/null 2>&1 && firewall-cmd --state 2>/dev/null | grep -qx running; then echo firewalld
    else echo none
    fi
}

docker_diagnose() {
    print_header "Docker 生产诊断"
    local FAILED=0 DRIVER LIVE FIREWALL
    if docker_is_ready; then info "Docker 守护进程运行正常"; else error "Docker 守护进程不可用"; FAILED=1; fi
    if docker_compose_available; then info "Compose 插件可用"; else error "Compose 插件不可用"; FAILED=1; fi
    DRIVER=$(docker info --format '{{.LoggingDriver}}' 2>/dev/null || true)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    [ "$DRIVER" = local ] && info "默认日志驱动为 local" || { warn "默认日志驱动为 ${DRIVER:-未知}，建议应用生产基线"; FAILED=1; }
    LIVE=$(docker info --format '{{.LiveRestoreEnabled}}' 2>/dev/null || true)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    [ "$LIVE" = true ] && info "live-restore 已启用" || { warn "live-restore 未启用"; FAILED=1; }
    FIREWALL=$(docker_firewall_status)
    case "$FIREWALL" in
        ufw) warn "UFW 已启用：Docker 发布端口可能绕过 UFW 的 INPUT 规则；部署时必须复核 DOCKER-USER 链" ;;
        firewalld) info "firewalld 已运行；Docker 会使用自己的 zone / 转发策略，请复核发布端口" ;;
        none) warn "未检测到活动的 UFW/firewalld" ;;
    esac
    echo ""
    docker info --format '  Server: {{.ServerVersion}}  Storage: {{.Driver}}  Cgroup: {{.CgroupDriver}}' 2>/dev/null || true
    audit_action "Docker 生产诊断" "$([ "$FAILED" -eq 0 ] && echo SUCCESS || echo WARNING)"
    return "$FAILED"
}

docker_grant_group_access() {
    local USERNAME="${SUDO_USER:-}"
    [ -n "$USERNAME" ] && [ "$USERNAME" != root ] || read -rp "  要授权的用户名: " USERNAME
    id "$USERNAME" >/dev/null 2>&1 || { error "用户不存在：$USERNAME"; return 1; }
    warn "docker 组可通过挂载宿主机文件或启动特权容器获得 root 级权限"
    read -rp "  输入 GRANT-DOCKER-ROOT 确认授权 $USERNAME: " ACK
    [ "$ACK" = GRANT-DOCKER-ROOT ] || { warn "已取消"; return 0; }
    usermod -aG docker "$USERNAME" || return 1
    audit_action "授予用户 $USERNAME docker 组权限" SUCCESS
    info "已授权；用户重新登录后生效"
}

docker_list_containers() {
    docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
}

docker_select_container() {
    local IDS=() NAMES=() ID NAME STATUS IMAGE I CH
    while IFS='|' read -r ID NAME STATUS IMAGE; do
        [ -n "$ID" ] || continue
        IDS+=("$ID"); NAMES+=("$NAME")
        printf '  %2d) %-20s %-18s %s\n' "${#IDS[@]}" "$NAME" "$STATUS" "$IMAGE"
    done < <(docker ps -a --format '{{.ID}}|{{.Names}}|{{.State}}|{{.Image}}')
    [ "${#IDS[@]}" -gt 0 ] || { warn "当前没有容器"; return 1; }
    echo ""
    read -rp "$(ui_prompt '选择容器编号（0 返回）: ')" CH
    [ "$CH" = 0 ] && return 1
    case "$CH" in ''|*[!0-9]*) error "编号无效"; return 1 ;; esac
    I=$((CH-1))
    [ "$I" -ge 0 ] && [ "$I" -lt "${#IDS[@]}" ] || { error "编号超出范围"; return 1; }
    DOCKER_SELECTED_ID="${IDS[$I]}"
    DOCKER_SELECTED_NAME="${NAMES[$I]}"
}

docker_container_details() {
    docker inspect --format '名称: {{.Name}}
镜像: {{.Config.Image}}
状态: {{.State.Status}}
创建: {{.Created}}
重启策略: {{.HostConfig.RestartPolicy.Name}}
网络: {{range $k, $_ := .NetworkSettings.Networks}}{{$k}} {{end}}
挂载: {{range .Mounts}}{{.Source}} -> {{.Destination}} ({{.Type}}){{println}}{{end}}' "$1" | sed 's#名称: /#名称: #'
}

docker_compose_url_valid() {
    local URL="$1" AUTHORITY
    case "$URL" in https://*) ;; *) return 1 ;; esac
    case "$URL" in *[[:space:]]*) return 1 ;; esac
    AUTHORITY=${URL#https://}; AUTHORITY=${AUTHORITY%%/*}; AUTHORITY=${AUTHORITY%%\?*}
    [ -n "$AUTHORITY" ] || return 1
    case "$AUTHORITY" in *@*) return 1 ;; esac
}

docker_compose_risk_report() {
    local JSON_FILE="$1"
    python3 - "$JSON_FILE" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
services = data.get("services", {})
for name, service in services.items():
    high = []
    if service.get("privileged"): high.append("privileged")
    for key in ("network_mode", "pid", "ipc", "userns_mode"):
        if service.get(key) == "host": high.append(f"{key}=host")
    if service.get("cap_add"): high.append("cap_add")
    if service.get("devices"): high.append("devices")
    if any("unconfined" in str(item).lower() for item in service.get("security_opt") or []):
        high.append("security_opt=unconfined")
    if service.get("build"):
        high.append("build-context")
    for volume in service.get("volumes") or []:
        if isinstance(volume, str):
            source, _, target = volume.partition(":")
            volume_type = "bind" if source.startswith("/") else "volume"
        else:
            source, target = str(volume.get("source", "")), str(volume.get("target", ""))
            volume_type = volume.get("type", "")
        if volume_type == "bind" or source == "/" or target == "/" or "docker.sock" in source or "docker.sock" in target:
            high.append(f"mount={source}:{target}")
    for reason in sorted(set(high)):
        print("HIGH\t%s\t%s" % (name, reason))
    for port in service.get("ports") or []:
        if isinstance(port, str):
            print("PORT\t%s\t%s" % (name, port))
        elif isinstance(port, dict):
            host = port.get("host_ip") or "0.0.0.0/::"
            published = port.get("published", "dynamic")
            target = port.get("target", "?")
            protocol = port.get("protocol", "tcp")
            print("PORT\t%s\t%s:%s->%s/%s" % (name, host, published, target, protocol))
PY
}

docker_compose_fetch_and_deploy() {
    docker_require_ready || return 1
    docker_compose_available || { error "缺少 Docker Compose 插件"; return 1; }
    command -v python3 >/dev/null 2>&1 || { error "Compose 风险检查需要 python3"; return 1; }
    local URL PROJECT DEST_DIR TMP JSON RISK HIGH_COUNT PORT_COUNT SAFE_URL BACKUP="" HAD_OLD=false FAILED=false
    read -rp "$(ui_prompt '输入 Compose 文件 HTTPS URL: ')" URL
    docker_compose_url_valid "$URL" || { error "只允许无用户凭据的 HTTPS URL"; return 1; }
    read -rp "$(ui_prompt '输入项目名（小写字母/数字/_/-）: ')" PROJECT
    printf '%s\n' "$PROJECT" | grep -qE '^[a-z0-9][a-z0-9_-]{0,62}$' || { error "项目名格式无效"; return 1; }
    DEST_DIR="$QUENCH_COMPOSE_ROOT/$PROJECT"
    mkdir -p "$DEST_DIR" "$QUENCH_DOCKER_STATE_DIR" || return 1
    TMP=$(mktemp "$DEST_DIR/.compose.download.XXXXXX") || return 1
    JSON=$(mktemp "$DEST_DIR/.compose.config.XXXXXX") || { rm -f "$TMP"; return 1; }
    docker_download_file "$URL" "$TMP" || { rm -f "$TMP" "$JSON"; return 1; }
    if ! docker compose --project-directory "$DEST_DIR" -f "$TMP" config --format json > "$JSON" 2>/dev/null; then
        rm -f "$TMP" "$JSON"; error "Compose 完整配置展开失败"; return 1
    fi
    RISK=$(docker_compose_risk_report "$JSON") || { rm -f "$TMP" "$JSON"; error "Compose 风险解析失败"; return 1; }
    rm -f "$JSON"
    HIGH_COUNT=$(printf '%s\n' "$RISK" | awk -F '\t' '$1=="HIGH"{n++} END{print n+0}')
    PORT_COUNT=$(printf '%s\n' "$RISK" | awk -F '\t' '$1=="PORT"{n++} END{print n+0}')
    if [ -n "$RISK" ]; then echo ""; echo -e "  ${BOLD}风险清单：${NC}"; printf '%s\n' "$RISK" | sed 's/^/  /'; fi
    if [ "$HIGH_COUNT" -gt 0 ]; then
        read -rp "  检测到 $HIGH_COUNT 项高权限配置，输入 DEPLOY-PRIVILEGED-COMPOSE 继续: " ACK
        [ "$ACK" = DEPLOY-PRIVILEGED-COMPOSE ] || { rm -f "$TMP"; warn "已取消"; return 0; }
    fi
    if [ "$PORT_COUNT" -gt 0 ]; then
        warn "Docker 发布端口可能绕过 UFW INPUT 规则，必须单独确认公网暴露"
        read -rp "  输入 EXPOSE-DOCKER-PORTS 继续: " ACK
        [ "$ACK" = EXPOSE-DOCKER-PORTS ] || { rm -f "$TMP"; warn "已取消"; return 0; }
    fi
    SAFE_URL=${URL%%[?#]*}
    confirm_change_preview "部署 Compose 项目 $PROJECT" "来源：$SAFE_URL" \
        "固定目录：$DEST_DIR" "先 pull，再 up -d --wait；失败自动恢复旧配置" \
        || { rm -f "$TMP"; return 0; }
    if [ -f "$DEST_DIR/compose.yaml" ]; then
        HAD_OLD=true
        BACKUP=$(mktemp "$QUENCH_DOCKER_STATE_DIR/${PROJECT}.compose.before.XXXXXX") || { rm -f "$TMP"; return 1; }
        cp -p "$DEST_DIR/compose.yaml" "$BACKUP" || { rm -f "$TMP" "$BACKUP"; return 1; }
    fi
    chmod 0600 "$TMP" && mv "$TMP" "$DEST_DIR/compose.yaml" || FAILED=true
    if [ "$FAILED" = false ]; then
        docker compose --project-directory "$DEST_DIR" -p "$PROJECT" -f "$DEST_DIR/compose.yaml" pull || FAILED=true
    fi
    if [ "$FAILED" = false ]; then
        docker compose --project-directory "$DEST_DIR" -p "$PROJECT" -f "$DEST_DIR/compose.yaml" \
            up -d --remove-orphans --wait --wait-timeout 120 || FAILED=true
    fi
    if [ "$FAILED" = true ]; then
        if [ "$HAD_OLD" = true ]; then
            atomic_restore_file "$BACKUP" "$DEST_DIR/compose.yaml" \
                || error "compose.yaml 恢复失败，备份已保留：$BACKUP"
            docker compose --project-directory "$DEST_DIR" -p "$PROJECT" -f "$DEST_DIR/compose.yaml" up -d --remove-orphans || true
        else
            docker compose --project-directory "$DEST_DIR" -p "$PROJECT" -f "$DEST_DIR/compose.yaml" down --remove-orphans || true
            rm -f "$DEST_DIR/compose.yaml"
        fi
        rm -f "$BACKUP"
        error "Compose 部署或健康等待失败，已恢复部署前状态"
        audit_action "部署 Compose：$SAFE_URL -> $PROJECT" FAILED
        return 1
    fi
    rm -f "$BACKUP"
    audit_action "部署 Compose：$SAFE_URL -> $PROJECT" SUCCESS
    info "Compose 项目已部署并通过健康等待：$DEST_DIR ✓"
}

docker_inspect_label() {
    local VALUE
    VALUE=$(docker inspect --format "{{index .Config.Labels \"$2\"}}" "$1" 2>/dev/null || true)
    [ "$VALUE" = "<no value>" ] && VALUE=""
    printf '%s\n' "$VALUE"
}

docker_upgrade_container() {
    local ID="$1" NAME="$2" PROJECT SERVICE WORKDIR CONFIG_FILES IMAGE OLD_ID NEW_ID FILE
    PROJECT=$(docker_inspect_label "$ID" com.docker.compose.project)
    SERVICE=$(docker_inspect_label "$ID" com.docker.compose.service)
    WORKDIR=$(docker_inspect_label "$ID" com.docker.compose.project.working_dir)
    CONFIG_FILES=$(docker_inspect_label "$ID" com.docker.compose.project.config_files)
    if [ -n "$PROJECT" ] && [ -n "$SERVICE" ]; then
        docker_compose_available || { error "缺少 Docker Compose 插件"; return 1; }
        [ -d "$WORKDIR" ] || { error "Compose 工作目录不存在：${WORKDIR:-未记录}"; return 1; }
        local ARGS=(-p "$PROJECT") FILES=()
        IFS=',' read -r -a FILES <<< "$CONFIG_FILES"
        for FILE in "${FILES[@]}"; do
            [ -f "$FILE" ] || FILE="$WORKDIR/$FILE"
            [ -f "$FILE" ] && ARGS+=(-f "$FILE")
        done
        [ "${#ARGS[@]}" -gt 2 ] || { error "找不到 Compose 配置文件"; return 1; }
        (cd "$WORKDIR" && docker compose "${ARGS[@]}" config >/dev/null) || { error "Compose 配置预检失败"; return 1; }
        IMAGE=$(docker inspect --format '{{.Config.Image}}' "$ID" 2>/dev/null)
        OLD_ID=$(docker inspect --format '{{.Image}}' "$ID" 2>/dev/null)
        confirm_change_preview "升级 Compose 服务 $NAME" "项目：$PROJECT / 服务：$SERVICE" \
            "只重建该服务，等待健康状态；失败时尝试恢复旧镜像" || return 0
        if (cd "$WORKDIR" && docker compose "${ARGS[@]}" pull "$SERVICE" \
            && docker compose "${ARGS[@]}" up -d --no-deps --wait --wait-timeout 120 "$SERVICE"); then
            audit_action "升级 Docker Compose：$PROJECT/$SERVICE" SUCCESS
            info "Compose 服务已升级并通过健康等待"
            return 0
        fi
        if [[ "$IMAGE" != *@* ]] && [ -n "$OLD_ID" ]; then docker image tag "$OLD_ID" "$IMAGE" 2>/dev/null || true; fi
        (cd "$WORKDIR" && docker compose "${ARGS[@]}" up -d --no-deps "$SERVICE") || true
        error "升级失败，已尝试恢复旧镜像"
        audit_action "升级 Docker Compose：$PROJECT/$SERVICE" FAILED
        return 1
    fi
    IMAGE=$(docker inspect --format '{{.Config.Image}}' "$ID" 2>/dev/null)
    OLD_ID=$(docker inspect --format '{{.Image}}' "$ID" 2>/dev/null)
    [ -n "$IMAGE" ] || { error "无法读取容器镜像"; return 1; }
    confirm_change_preview "检查普通容器 $NAME 的镜像更新" "镜像：$IMAGE" \
        "仅拉取镜像，不删除或猜测原 docker run 参数" || return 0
    docker pull "$IMAGE" || return 1
    NEW_ID=$(docker image inspect --format '{{.Id}}' "$IMAGE" 2>/dev/null)
    if [ "$OLD_ID" = "$NEW_ID" ]; then info "容器已使用当前镜像"
    else warn "新镜像已下载；普通容器需用原始参数人工重建，Quench 不会冒险删除现有容器"; fi
}

docker_container_action() {
    local ACTION="$1"
    docker_require_ready || return 1
    print_header "选择 Docker 容器"
    docker_select_container || return 0
    case "$ACTION" in
        inspect) docker_container_details "$DOCKER_SELECTED_ID" ;;
        start|stop|restart) docker "$ACTION" "$DOCKER_SELECTED_ID" && info "容器 $DOCKER_SELECTED_NAME 已执行 $ACTION" ;;
        logs) docker logs --tail 200 --timestamps "$DOCKER_SELECTED_ID" ;;
        shell) docker exec -it "$DOCKER_SELECTED_ID" sh 2>/dev/null || docker exec -it "$DOCKER_SELECTED_ID" bash ;;
        upgrade) docker_upgrade_container "$DOCKER_SELECTED_ID" "$DOCKER_SELECTED_NAME" ;;
        remove)
            if confirm_change_preview "删除容器 $DOCKER_SELECTED_NAME" "不会自动删除数据卷"; then
                read -rp "  输入容器名 $DOCKER_SELECTED_NAME 确认: " ACK
                [ "$ACK" = "$DOCKER_SELECTED_NAME" ] && docker rm -f "$DOCKER_SELECTED_ID" && info "容器已删除"
            fi
            ;;
    esac
    ui_pause
}

docker_menu() {
    while true; do
        local STATE LABEL COUNT=0
        STATE=$(docker_status)
        case "$STATE" in
            running) LABEL="运行中"; COUNT=$(docker ps -a -q 2>/dev/null | wc -l | tr -d ' ') ;;
            stopped) LABEL="已安装 · 服务停止" ;;
            *) LABEL="未安装" ;;
        esac
        print_header "Docker 管理"
        echo -e "  状态：${BOLD}$LABEL${NC}    容器：${BOLD}$COUNT${NC}"
        echo ""; menu_div
        menu_pair "1" "官方仓库安装 / 修复" "2" "生产环境诊断"
        menu_pair "3" "应用生产基线" "4" "查看全部容器"
        menu_pair "5" "查看容器详情" "6" "启动容器"
        menu_pair "7" "停止容器" "8" "重启容器"
        menu_pair "9" "查看最近日志" "10" "进入容器 Shell"
        menu_pair "11" "升级容器镜像" "12" "部署 HTTPS Compose" "$CYAN" "$BLUE"
        menu_pair "g" "授予 docker 组权限" "d" "删除容器" "$YELLOW" "$YELLOW"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择功能 [0-12 / g / d]: ')" CH
        case "$CH" in
            1) docker_install; ui_pause ;; 2) docker_diagnose; ui_pause ;;
            3) docker_apply_production_baseline; ui_pause ;; 4) docker_require_ready && docker_list_containers; ui_pause ;;
            5) docker_container_action inspect ;; 6) docker_container_action start ;;
            7) docker_container_action stop ;; 8) docker_container_action restart ;;
            9) docker_container_action logs ;; 10) docker_container_action shell ;;
            11) docker_container_action upgrade ;; 12) docker_compose_fetch_and_deploy; ui_pause ;;
            g|G) docker_grant_group_access; ui_pause ;; d|D) docker_container_action remove ;;
            0) return ;; 00) safe_clear; exit 0 ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}
# ══════════════════════════════════════════════════════════
#  脚本自我管理模块
# ══════════════════════════════════════════════════════════

# 后台版本提示只读这份 manifest（几百字节），不再为一行版本号拉整份脚本。
QUENCH_MANIFEST_URL="${QUENCH_MANIFEST_URL:-https://raw.githubusercontent.com/boyang-hu/vps-quench/refs/heads/main/vps-quench.manifest.json}"
GITHUB_REF_URL="https://api.github.com/repos/boyang-hu/vps-quench/git/ref/heads/main"
LOCAL_BIN_DIR="${LOCAL_BIN_DIR:-/usr/local/bin}"
LOCAL_SCRIPT="${LOCAL_SCRIPT:-${LOCAL_BIN_DIR}/vps-quench}"
QUENCH_UPDATE_HINT_FILE="${QUENCH_UPDATE_HINT_FILE:-/run/quench/new-version}"

file_sha256() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}'
    elif command -v openssl >/dev/null 2>&1; then openssl dgst -sha256 "$1" | awk '{print $NF}'
    else return 1
    fi
}

self_atomic_replace() {
    local SOURCE="$1" DEST="$2" INSTALL_TMP DIR
    DIR=$(dirname "$DEST")
    mkdir -p "$DIR" || return 1
    INSTALL_TMP=$(mktemp "$DIR/.vps-quench.update.XXXXXX") || return 1
    if ! install -m 755 "$SOURCE" "$INSTALL_TMP" || ! mv "$INSTALL_TMP" "$DEST"; then
        rm -f "$INSTALL_TMP"
        return 1
    fi
}

self_script_valid() {
    local FILE="$1"
    [ -f "$FILE" ] && [ -r "$FILE" ] || return 1
    bash -n "$FILE" >/dev/null 2>&1 || return 1
    grep -qE '^APP_VERSION="V[0-9]+\.[0-9]+(\.[0-9]+)?"' "$FILE" 2>/dev/null
}

self_resolve_script_source() {
    local CANDIDATE="${1:-$0}" RESOLVED
    case "$CANDIDATE" in -|/dev/fd/*|/dev/stdin|/proc/*/fd/*) return 1 ;; esac
    RESOLVED=$(readlink -f "$CANDIDATE" 2>/dev/null) || return 1
    case "$RESOLVED" in /dev/fd/*|/dev/stdin|/proc/*/fd/*) return 1 ;; esac
    self_script_valid "$RESOLVED" || return 1
    printf '%s\n' "$RESOLVED"
}

self_notice_tc_after_update() {
    local STATE_FILE="${TC_STATE_FILE:-/var/lib/quench/tc-fq.state}"
    [ -s "$STATE_FILE" ] || return 0
    warn "已保留 tc 保存状态，脚本更新未改动运行队列；如需恢复，请进入 tc 出口整形 → 6"
}

self_remote_main_sha() {
    curl --proto '=https' --tlsv1.2 -fsSL --retry 2 --retry-delay 1 \
        -H 'Accept: application/vnd.github+json' -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' \
        "$GITHUB_REF_URL" 2>/dev/null \
        | sed -n 's/.*"sha"[[:space:]]*:[[:space:]]*"\([0-9a-f]\{40\}\)".*/\1/p' | head -1
}

self_fetch_script() {
    local DEST="$1" WORK REMOTE_SHA SCRIPT_FETCH CHECKSUM_FETCH EXPECTED ACTUAL
    WORK=$(quench_mktemp_d "${TMPDIR:-/tmp}/quench-fetch.XXXXXX") || return 1
    REMOTE_SHA=$(self_remote_main_sha || true)
    printf '%s\n' "$REMOTE_SHA" | grep -qE '^[0-9a-f]{40}$' \
        || { rm -rf "$WORK"; error "无法锁定 GitHub main commit，已拒绝非原子更新"; return 1; }
    SCRIPT_FETCH="https://raw.githubusercontent.com/boyang-hu/vps-quench/${REMOTE_SHA}/vps-quench.sh"
    CHECKSUM_FETCH="https://raw.githubusercontent.com/boyang-hu/vps-quench/${REMOTE_SHA}/vps-quench.sh.sha256"
    if ! curl --proto '=https' --tlsv1.2 -fsSL --retry 3 --retry-delay 1 \
        -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' "$SCRIPT_FETCH" -o "$WORK/vps-quench.sh" \
        || ! curl --proto '=https' --tlsv1.2 -fsSL --retry 3 --retry-delay 1 \
        -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' "$CHECKSUM_FETCH" -o "$WORK/vps-quench.sh.sha256"; then
        rm -rf "$WORK"
        return 1
    fi
    EXPECTED=$(awk 'NR==1{print tolower($1)}' "$WORK/vps-quench.sh.sha256")
    ACTUAL=$(file_sha256 "$WORK/vps-quench.sh" 2>/dev/null | tr '[:upper:]' '[:lower:]' || true)
    printf '%s\n' "$EXPECTED" | grep -qE '^[0-9a-fA-F]{64}$' \
        && [ "$EXPECTED" = "$ACTUAL" ] \
        && self_script_valid "$WORK/vps-quench.sh" \
        && install -m 700 "$WORK/vps-quench.sh" "$DEST"
    local RC=$?
    rm -rf "$WORK"
    return "$RC"
}

self_shortcut_path() { printf '%s/%s\n' "$LOCAL_BIN_DIR" "$1"; }

self_shortcut_owned() {
    local TARGET LINK
    TARGET=$(self_shortcut_path "$1")
    [ -L "$TARGET" ] || return 1
    LINK=$(readlink "$TARGET" 2>/dev/null || true)
    [ "$LINK" = "$LOCAL_SCRIPT" ]
}

self_managed_script_file() {
    [ -f "$1" ] || return 1
    grep -qE 'VPS INIT/MANAGEMENT TOOLS|APP_UI_TITLE="VPS INIT/MANAGEMENT TOOLS"' "$1" 2>/dev/null
}

self_install_shortcut() {
    local CMD="$1" TARGET LINK
    TARGET=$(self_shortcut_path "$CMD")
    mkdir -p "$LOCAL_BIN_DIR" || return 1
    if self_shortcut_owned "$CMD"; then
        ln -sfn "$LOCAL_SCRIPT" "$TARGET" || return 1
        info "系统命令 ${CMD} 已创建 ✓"
        return 0
    fi
    if [ -L "$TARGET" ]; then
        LINK=$(readlink "$TARGET" 2>/dev/null || true)
        if [ ! -e "$TARGET" ] || self_managed_script_file "$TARGET"; then
            warn "快捷键 ${CMD} 的旧链接将更新（${LINK:-未知}）"
        else
            warn "快捷键 ${CMD} 已被其他程序占用，未覆盖"
            return 0
        fi
    elif [ -e "$TARGET" ]; then
        if self_managed_script_file "$TARGET"; then warn "将已有 Quench 命令替换为软链接"
        else warn "命令 ${CMD} 已被独立文件占用，未覆盖"; return 0; fi
    fi
    ln -sfn "$LOCAL_SCRIPT" "$TARGET" || return 1
    info "系统命令 ${CMD} 已创建 ✓"
}

self_remove_shortcut() {
    local TARGET
    TARGET=$(self_shortcut_path "$1")
    if self_shortcut_owned "$1" || self_managed_script_file "$TARGET"; then rm -f "$TARGET"; fi
}

self_install() {
    print_header "安装脚本到本地"
    local SOURCE="" DOWNLOAD_TMP="" SELF
    SELF=$(self_resolve_script_source "$0" 2>/dev/null || true)
    if [ -n "$SELF" ]; then SOURCE="$SELF"
    else
        info "当前通过管道运行，正在下载并校验完整脚本与 SHA256..."
        DOWNLOAD_TMP=$(quench_mktemp "${TMPDIR:-/tmp}/quench-install.XXXXXX") || return 1
        self_fetch_script "$DOWNLOAD_TMP" || {
            rm -f "$DOWNLOAD_TMP"; error "下载或 SHA256 校验失败，已拒绝安装"; return 1;
        }
        SOURCE="$DOWNLOAD_TMP"
    fi
    if [ "$SOURCE" != "$LOCAL_SCRIPT" ]; then
        self_atomic_replace "$SOURCE" "$LOCAL_SCRIPT" || {
            rm -f "$DOWNLOAD_TMP"; error "安装失败，原文件未被替换"; return 1;
        }
    fi
    rm -f "$DOWNLOAD_TMP"
    self_script_valid "$LOCAL_SCRIPT" || { error "安装后校验失败"; return 1; }
    self_install_shortcut v || warn "快捷键 v 创建失败"
    self_install_shortcut V || warn "快捷键 V 创建失败"
    audit_action "安装 Quench 到 $LOCAL_SCRIPT" SUCCESS
    info "已安装到 ${LOCAL_SCRIPT}；新终端可输入 v 启动 ✓"
}

self_update() {
    print_header "更新脚本"
    local WORK TMP_FILE CUR_VER NEW_VER SAVED=""
    WORK=$(quench_mktemp_d "${TMPDIR:-/tmp}/quench-update.XXXXXX") || return 1
    TMP_FILE="$WORK/vps-quench.sh"
    info "正在从 GitHub 下载同一提交的脚本与 SHA256..."
    if ! self_fetch_script "$TMP_FILE"; then
        rm -rf "$WORK"
        error "下载、语法或 SHA256 校验失败，当前版本未变更"
        audit_action "脚本更新校验失败" FAILED
        return 1
    fi
    NEW_VER=$(sed -nE 's/^APP_VERSION="(V[0-9]+[.][0-9]+([.][0-9]+)?)".*/\1/p' "$TMP_FILE" | head -1)
    CUR_VER=$(sed -nE 's/^APP_VERSION="(V[0-9]+[.][0-9]+([.][0-9]+)?)".*/\1/p' "$LOCAL_SCRIPT" 2>/dev/null | head -1)
    echo -e "  当前：${BOLD}${CUR_VER:-未知}${NC}  →  远端：${GREEN}${BOLD}${NEW_VER}${NC}"
    confirm_change_preview "安装已校验的 Quench 更新" "目标：$LOCAL_SCRIPT" \
        "覆盖前保存当前可执行版本，安装采用同目录原子替换" || { rm -rf "$WORK"; return 0; }
    if [ -f "$LOCAL_SCRIPT" ]; then
        mkdir -p "$QUENCH_VERSION_DIR" || { rm -rf "$WORK"; return 1; }
        chmod 700 "$QUENCH_VERSION_DIR" 2>/dev/null || true
        SAVED="$QUENCH_VERSION_DIR/${CUR_VER:-unknown}_$(date +%Y%m%d_%H%M%S).sh"
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        cp -p "$LOCAL_SCRIPT" "$SAVED" && chmod 700 "$SAVED" \
            || { rm -rf "$WORK"; error "当前版本备份失败"; return 1; }
    fi
    if ! self_atomic_replace "$TMP_FILE" "$LOCAL_SCRIPT" || ! self_script_valid "$LOCAL_SCRIPT"; then
        [ -z "$SAVED" ] || self_atomic_replace "$SAVED" "$LOCAL_SCRIPT" || true
        rm -rf "$WORK"
        error "更新安装失败，已恢复原版本"
        audit_action "脚本更新安装失败" FAILED
        return 1
    fi
    rm -rf "$WORK"
    self_install_shortcut v || warn "快捷键 v 修复失败"
    self_install_shortcut V || warn "快捷键 V 修复失败"
    self_notice_tc_after_update
    rm -f "$QUENCH_UPDATE_HINT_FILE" 2>/dev/null || true
    audit_action "脚本更新 ${CUR_VER:-未知} 到 $NEW_VER" SUCCESS
    info "更新完成，正在启动新版本..."
    exec "$LOCAL_SCRIPT"
}

self_rollback() {
    print_header "回滚脚本版本"
    mkdir -p "$QUENCH_VERSION_DIR" || return 1
    local FILES=() FILE INDEX=1 CHOICE SELECTED CURRENT_BACKUP
    while IFS= read -r FILE; do FILES+=("$FILE"); done \
        < <(find "$QUENCH_VERSION_DIR" -maxdepth 1 -type f -name '*.sh' 2>/dev/null | sort -r)
    [ "${#FILES[@]}" -gt 0 ] || { warn "暂无可回滚版本"; return 0; }
    for FILE in "${FILES[@]}"; do echo -e "  ${GREEN}[$INDEX]${NC} $(basename "$FILE")"; INDEX=$((INDEX+1)); done
    read -rp "  选择版本编号（回车取消）: " CHOICE
    case "$CHOICE" in '') return 0 ;; *[!0-9]*) error "编号无效"; return 1 ;; esac
    [ "$CHOICE" -ge 1 ] && [ "$CHOICE" -le "${#FILES[@]}" ] || { error "编号无效"; return 1; }
    SELECTED="${FILES[$((CHOICE-1))]}"
    self_script_valid "$SELECTED" || { error "备份脚本完整性校验失败"; return 1; }
    confirm_change_preview "回滚 Quench" "版本文件：$(basename "$SELECTED")" \
        "当前版本也会保留为回滚点" || return 0
    CURRENT_BACKUP="$QUENCH_VERSION_DIR/before_rollback_$(date +%Y%m%d_%H%M%S).sh"
    [ ! -f "$LOCAL_SCRIPT" ] || cp -p "$LOCAL_SCRIPT" "$CURRENT_BACKUP" || return 1
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    self_atomic_replace "$SELECTED" "$LOCAL_SCRIPT" && self_script_valid "$LOCAL_SCRIPT" || {
        [ ! -f "$CURRENT_BACKUP" ] || self_atomic_replace "$CURRENT_BACKUP" "$LOCAL_SCRIPT" || true
        error "回滚失败，已尝试恢复当前版本"; return 1;
    }
    audit_action "脚本回滚到 $(basename "$SELECTED")" SUCCESS
    info "回滚完成，正在启动..."
    exec "$LOCAL_SCRIPT"
}

self_offline_bundle_create() {
    print_header "生成离线安装包"
    local SOURCE WORK BUNDLE ARCHIVE HASH
    SOURCE="${LOCAL_SCRIPT:-}"
    [ -f "$SOURCE" ] || SOURCE=$(self_resolve_script_source "$0" 2>/dev/null || true)
    self_script_valid "$SOURCE" || { error "找不到有效的 Quench 脚本"; return 1; }
    WORK=$(quench_mktemp_d "${TMPDIR:-/tmp}/quench-offline.XXXXXX") || return 1
    ARCHIVE="$WORK/vps-quench.sh"
    install -m 755 "$SOURCE" "$ARCHIVE" || { rm -rf "$WORK"; return 1; }
    HASH=$(file_sha256 "$ARCHIVE") || { rm -rf "$WORK"; error "缺少 SHA256 工具"; return 1; }
    printf '%s  vps-quench.sh\n' "$HASH" > "$WORK/vps-quench.sh.sha256"
    BUNDLE="$QUENCH_DATA_DIR/offline/quench-offline-${APP_VERSION}.tar.gz"
    mkdir -p "$(dirname "$BUNDLE")" || { rm -rf "$WORK"; return 1; }
    tar -czf "$BUNDLE" -C "$WORK" vps-quench.sh vps-quench.sh.sha256 \
        || { rm -rf "$WORK"; error "打包失败"; return 1; }
    rm -rf "$WORK"
    chmod 600 "$BUNDLE" 2>/dev/null || true
    audit_action "生成离线安装包 $(basename "$BUNDLE")" SUCCESS
    info "离线包已生成：$BUNDLE"
}

self_offline_bundle_install() {
    local PACKAGE="$1" WORK SOURCE EXPECTED ACTUAL LISTING
    [ -f "$PACKAGE" ] || { error "离线包不存在"; return 1; }
    WORK=$(quench_mktemp_d "${TMPDIR:-/tmp}/quench-offline-install.XXXXXX") || return 1
    case "$PACKAGE" in
        *.tar.gz|*.tgz)
            LISTING=$(tar -tzf "$PACKAGE" 2>/dev/null) || { rm -rf "$WORK"; error "无法读取离线包"; return 1; }
            [ "$LISTING" = $'vps-quench.sh\nvps-quench.sh.sha256' ] \
                || { rm -rf "$WORK"; error "离线包结构异常或包含额外路径"; return 1; }
            tar -xzf "$PACKAGE" -C "$WORK" || { rm -rf "$WORK"; error "解包失败"; return 1; }
            SOURCE="$WORK/vps-quench.sh"
            [ -f "$SOURCE" ] && [ ! -L "$SOURCE" ] \
                && [ -f "$WORK/vps-quench.sh.sha256" ] && [ ! -L "$WORK/vps-quench.sh.sha256" ] \
                || { rm -rf "$WORK"; error "离线包必须包含两个普通文件"; return 1; }
            EXPECTED=$(awk 'NR==1{print tolower($1)}' "$WORK/vps-quench.sh.sha256")
            ACTUAL=$(file_sha256 "$SOURCE" 2>/dev/null | tr '[:upper:]' '[:lower:]' || true)
            printf '%s\n' "$EXPECTED" | grep -qE '^[0-9a-fA-F]{64}$' \
                && [ "$EXPECTED" = "$ACTUAL" ] \
                || { rm -rf "$WORK"; error "离线包 SHA256 校验失败"; return 1; }
            ;;
        *.sh) SOURCE="$PACKAGE" ;;
        *) rm -rf "$WORK"; error "仅支持 .sh / .tar.gz / .tgz"; return 1 ;;
    esac
    self_script_valid "$SOURCE" || { rm -rf "$WORK"; error "脚本语法或身份校验失败"; return 1; }
    self_atomic_replace "$SOURCE" "$LOCAL_SCRIPT" || { rm -rf "$WORK"; error "原子安装失败"; return 1; }
    rm -rf "$WORK"
    self_install_shortcut v || warn "快捷键 v 创建失败"
    self_install_shortcut V || warn "快捷键 V 创建失败"
    audit_action "离线安装脚本 $(basename "$PACKAGE")" SUCCESS
    info "离线安装完成：$LOCAL_SCRIPT"
}

self_uninstall() {
    print_header "卸载 Quench 启动器"
    warn "将删除本地脚本 $LOCAL_SCRIPT 以及 Quench 管理的 v/V 软链接"
    ui_hint "不会删除 /var/lib/quench 中的备份、审计记录或已应用的系统配置"
    ui_read_yes_no CONFIRM "  确认卸载？(y/N): " n || return 1
    echo "$CONFIRM" | grep -qiE '^y(es)?$' || { warn "已取消"; return 0; }
    if [ -e "$LOCAL_SCRIPT" ] && ! rm -f "$LOCAL_SCRIPT"; then error "无法删除 $LOCAL_SCRIPT"; return 1; fi
    self_remove_shortcut v
    self_remove_shortcut V
    audit_action "卸载 Quench 启动器" SUCCESS
    info "本地脚本和 v/V 启动命令已删除；数据与系统配置已保留 ✓"
}

self_check_first_run() {
    self_shortcut_owned v && return
    [ -f "$LOCAL_SCRIPT" ] && return
    print_header "首次运行设置"
    menu_item "1" "安装到本地并设置 v/V 快捷命令" "$GREEN"
    menu_item "0" "跳过并进入主菜单" "$RED"
    read -rp "$(ui_prompt '选择操作 [0-1]: ')" CH
    [ "$CH" != 1 ] || { self_install; ui_pause; }
}

self_manage_menu() {
    while true; do
        print_header "脚本管理"
        local STATUS="未安装" VERSION="" HAS_CMD="未设置"
        if [ -f "$LOCAL_SCRIPT" ]; then
            STATUS="已安装"
            VERSION=$(sed -nE 's/^APP_VERSION="([^"]+)".*/\1/p' "$LOCAL_SCRIPT" | head -1)
        fi
        self_shortcut_owned v && HAS_CMD="已设置"
        echo -e "  本地路径：${BOLD}$LOCAL_SCRIPT${NC}"
        echo -e "  状态：${BOLD}$STATUS${NC}  ${VERSION:+版本：$VERSION  }快捷键 v：$HAS_CMD"
        echo ""; menu_div
        menu_pair "1" "安装并设置快捷键" "2" "校验并更新最新版"
        menu_pair "3" "卸载本地启动器" "4" "回滚历史版本" "$YELLOW" "$YELLOW"
        menu_item "5" "离线安装包"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        menu_div; echo ""
        read -rp "$(ui_prompt '选择操作 [0-5]: ')" CH
        case "$CH" in
            1) self_install; ui_pause ;; 2) self_update ;;
            3) self_uninstall; ui_pause ;; 4) self_rollback ;;
            5)
                print_header "离线安装包"
                menu_item "1" "生成离线安装包" "$GREEN"
                menu_item "2" "安装本地离线包" "$YELLOW"
                menu_item "0" "返回上级" "$RED"
                read -rp "$(ui_prompt '选择操作 [0-2]: ')" ACTION
                case "$ACTION" in
                    1) self_offline_bundle_create; ui_pause ;;
                    2) read -rp "$(ui_prompt '输入离线包路径 (.sh/.tar.gz): ')" PACKAGE; [ -z "$PACKAGE" ] || self_offline_bundle_install "$PACKAGE"; ui_pause ;;
                esac
                ;;
            0) return ;; 00) safe_clear; exit 0 ;;
            *) warn "无效选项"; sleep 1 ;;
        esac
    done
}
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
# ══════════════════════════════════════════════════════════
#  Quench 四层端口转发（线路机 → 落地机）
# ══════════════════════════════════════════════════════════

NFT_STATE_DIR="${NFT_STATE_DIR:-/etc/quench/nft-forward}"
NFT_RUNTIME_DIR="${NFT_RUNTIME_DIR:-/var/lib/quench/nft-forward}"
NFT_RULES_FILE="${NFT_RULES_FILE:-$NFT_STATE_DIR/rules.db}"
NFT_ACCESS_FILE="${NFT_ACCESS_FILE:-$NFT_STATE_DIR/access.db}"
NFT_FIREWALL_STATE="${NFT_FIREWALL_STATE:-$NFT_STATE_DIR/firewall.db}"
NFT_MANAGED_FILE="${NFT_MANAGED_FILE:-/etc/nftables.d/quench-nft-forward.nft}"
NFT_SYSCTL_FILE="${NFT_SYSCTL_FILE:-/etc/sysctl.d/98-quench-nft-forward.conf}"
NFT_SYSCTL_BASELINE="${NFT_SYSCTL_BASELINE:-$NFT_RUNTIME_DIR/sysctl-baseline}"
NFT_BBR_SYSCTL_FILE="${NFT_BBR_SYSCTL_FILE:-/etc/sysctl.d/99-quench-bbr.conf}"
NFT_APPLY_HELPER="${NFT_APPLY_HELPER:-/usr/local/libexec/quench-nft-forward-apply}"
NFT_SERVICE_FILE="${NFT_SERVICE_FILE:-/etc/systemd/system/quench-nft-forward.service}"
NFT_OPENRC_FILE="${NFT_OPENRC_FILE:-/etc/init.d/quench-nft-forward}"
NFT_REFRESH_SERVICE_FILE="${NFT_REFRESH_SERVICE_FILE:-/etc/systemd/system/quench-nft-target-refresh.service}"
NFT_REFRESH_TIMER_FILE="${NFT_REFRESH_TIMER_FILE:-/etc/systemd/system/quench-nft-target-refresh.timer}"
NFT_LOCK_FILE="${NFT_LOCK_FILE:-/run/lock/quench-nft-forward.lock}"
NFT_RENDER_VERSION="2"
NFT_CT_MARK_BIT="0x40000000"
NFT_OFFSET_RANGE_MAX="4096"

# rules.db:
# id|family|protocol|listen_ip|lstart|lend|target_type|target_host|resolved_ip|
# target_start|target_end|map_mode|snat_mode|acl_mode|enabled|comment
# access.db: rule_id|family|IP-or-CIDR

nft_ensure_state_dir() {
    mkdir -p "$NFT_STATE_DIR" "$NFT_RUNTIME_DIR" "$(dirname "$NFT_MANAGED_FILE")" \
        "$(dirname "$NFT_LOCK_FILE")" || return 1
    touch "$NFT_RULES_FILE" "$NFT_ACCESS_FILE" "$NFT_FIREWALL_STATE" || return 1
    chmod 700 "$NFT_STATE_DIR" "$NFT_RUNTIME_DIR" 2>/dev/null || true
    chmod 600 "$NFT_RULES_FILE" "$NFT_ACCESS_FILE" "$NFT_FIREWALL_STATE" 2>/dev/null || true
}

# 固定 fd 8，编号见 core.sh 的 fd 分配表（exec {VAR}> 在 bash 3.2 下不可用）。
NFT_LOCK_HELD=0

nft_lock_acquire() {
    nft_ensure_state_dir || return 1
    command -v flock >/dev/null 2>&1 || return 0
    [ "$NFT_LOCK_HELD" = 1 ] && return 0
    exec 8>"$NFT_LOCK_FILE" || return 1
    if ! flock_wait 8 30; then
        # 原实现在这里直接 return，把已打开的 fd 留着不关。
        exec 8>&-
        error "另一个 Quench 转发任务正在运行"
        return 1
    fi
    NFT_LOCK_HELD=1
}

nft_lock_release() {
    [ "$NFT_LOCK_HELD" = 1 ] || return 0
    flock -u 8 2>/dev/null || true
    exec 8>&-
    NFT_LOCK_HELD=0
}

nft_install() {
    command -v nft >/dev/null 2>&1 && return 0
    info "正在安装 nftables..."
    pkg_install nftables || return 1
    command -v nft >/dev/null 2>&1
}

nft_check_port() {
    [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge 1 ] && [ "$1" -le 65535 ]
}

nft_ip_family() {
    local value="$1"
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$value" <<'PY'
import ipaddress, sys
try:
    print("ipv4" if ipaddress.ip_address(sys.argv[1]).version == 4 else "ipv6")
except ValueError:
    raise SystemExit(1)
PY
        return $?
    fi
    if [[ "$value" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
        local IFS='.' octet
        read -r -a _nft_octets <<< "$value"
        for octet in "${_nft_octets[@]}"; do [ "$octet" -le 255 ] || return 1; done
        echo ipv4
    elif [[ "$value" == *:* ]] && [[ "$value" =~ ^[0-9A-Fa-f:]+$ ]]; then
        echo ipv6
    else
        return 1
    fi
}

nft_is_ipv6() { [ "$(nft_ip_family "$1" 2>/dev/null)" = ipv6 ]; }

nft_is_hostname() {
    local name="$1"
    [ -n "$name" ] && [ ${#name} -le 253 ] || return 1
    [[ "$name" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]] || return 1
    [[ "$name" == *.* ]] || return 1
    [[ "$name" != *..* ]]
}

nft_target_type() {
    if nft_ip_family "$1" >/dev/null 2>&1; then echo ip
    elif nft_is_hostname "$1"; then echo domain
    else echo invalid
    fi
}

nft_ip_usable_target() {
    local value="$1"
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$value" <<'PY'
import ipaddress, sys
try:
    ip = ipaddress.ip_address(sys.argv[1])
except ValueError:
    raise SystemExit(1)
if ip.is_unspecified or ip.is_multicast or ip.is_loopback:
    raise SystemExit(1)
PY
        return $?
    fi
    case "$value" in 0.0.0.0|127.*|::|::1|ff*|FF*) return 1 ;; esac
}

nft_resolve_domain() {
    local domain="$1" family="$2" result=""
    if [ "$family" = ipv4 ]; then
        result=$(getent ahostsv4 "$domain" 2>/dev/null | awk '{print $1; exit}')
    else
        result=$(getent ahostsv6 "$domain" 2>/dev/null | awk '{print $1; exit}')
    fi
    [ "$(nft_ip_family "$result" 2>/dev/null)" = "$family" ] || return 1
    nft_ip_usable_target "$result" || return 1
    printf '%s\n' "$result"
}

nft_family_flag() { [ "$1" = ipv6 ] && echo -6 || echo -4; }
nft_family_table() { [ "$1" = ipv6 ] && echo ip6 || echo ip; }
nft_family_addr_expr() { [ "$1" = ipv6 ] && echo ip6 || echo ip; }
nft_family_addr_type() { [ "$1" = ipv6 ] && echo ipv6_addr || echo ipv4_addr; }

nft_protocols() {
    case "$1" in
        tcp) echo tcp ;;
        udp) echo udp ;;
        both) printf 'tcp\nudp\n' ;;
        *) return 1 ;;
    esac
}

nft_protocol_label() {
    case "$1" in tcp) echo TCP ;; udp) echo UDP ;; both) echo TCP+UDP ;; esac
}

nft_protocols_overlap() {
    [ "$1" = both ] || [ "$2" = both ] || [ "$1" = "$2" ]
}

nft_next_rule_id() {
    local max=0 id
    while IFS='|' read -r id _; do
        [[ "$id" =~ ^[0-9]+$ ]] && [ "$id" -gt "$max" ] && max=$id
    done < "$NFT_RULES_FILE"
    echo $((max + 1))
}

nft_rule_count() {
    awk -F'|' '$1 ~ /^[0-9]+$/ && $15 == "yes" {n++} END {print n+0}' "$NFT_RULES_FILE" 2>/dev/null
}

nft_rules_has_family() {
    local family="$1"
    awk -F'|' -v f="$family" '$1 ~ /^[0-9]+$/ && $2 == f && $15 == "yes" {found=1} END {exit !found}' \
        "$NFT_RULES_FILE" 2>/dev/null
}

nft_find_rule() {
    local target="$1" line
    NFT_FOUND_RULE=""
    while IFS= read -r line; do
        [ "${line%%|*}" = "$target" ] || continue
        NFT_FOUND_RULE="$line"
        return 0
    done < "$NFT_RULES_FILE"
    return 1
}

nft_access_entries_for() {
    local id="$1" family="$2"
    awk -F'|' -v id="$id" -v f="$family" '$1 == id && $2 == f {print $3}' "$NFT_ACCESS_FILE" 2>/dev/null
}

nft_access_elements() {
    local id="$1" family="$2" entry out="" sep=""
    while IFS= read -r entry; do
        [ -n "$entry" ] || continue
        out="${out}${sep}${entry}"; sep=", "
    done < <(nft_access_entries_for "$id" "$family")
    printf '%s\n' "$out"
}

nft_validate_access_entry() {
    local entry="$1" family="$2" base prefix max
    base="${entry%%/*}"
    [ "$base" != "$entry" ] && prefix="${entry##*/}" || prefix=""
    [ "$(nft_ip_family "$base" 2>/dev/null)" = "$family" ] || return 1
    if [ -n "$prefix" ]; then
        [[ "$prefix" =~ ^[0-9]+$ ]] || return 1
        [ "$family" = ipv6 ] && max=128 || max=32
        [ "$prefix" -le "$max" ] || return 1
    fi
}

nft_validate_record() {
    local id="$1" family="$2" proto="$3" lip="$4" ls="$5" le="$6" ttype="$7" \
        thost="$8" tip="$9" ts="${10}" te="${11}" mode="${12}" snat="${13}" \
        acl="${14}" enabled="${15}" comment="${16}"
    [[ "$id" =~ ^[0-9]+$ ]] || return 1
    [[ "$family" =~ ^ipv[46]$ ]] || return 1
    [[ "$proto" =~ ^(tcp|udp|both)$ ]] || return 1
    [ -z "$lip" ] || [ "$(nft_ip_family "$lip" 2>/dev/null)" = "$family" ] || return 1
    nft_check_port "$ls" && nft_check_port "$le" && [ "$ls" -le "$le" ] || return 1
    [[ "$ttype" =~ ^(ip|domain)$ ]] || return 1
    [ "$(nft_ip_family "$tip" 2>/dev/null)" = "$family" ] && nft_ip_usable_target "$tip" || return 1
    [ "$ttype" = ip ] || nft_is_hostname "$thost" || return 1
    nft_check_port "$ts" && nft_check_port "$te" && [ "$ts" -le "$te" ] || return 1
    [[ "$mode" =~ ^(single|range_1_to_1|range_offset)$ ]] || return 1
    case "$mode" in
        single)
            [ "$ls" -eq "$le" ] && [ "$ts" -eq "$te" ] || return 1
            ;;
        range_1_to_1)
            [ "$ls" -eq "$ts" ] && [ "$le" -eq "$te" ] || return 1
            ;;
        range_offset)
            [ $((le - ls)) -eq $((te - ts)) ] \
                && [ $((le - ls + 1)) -le "$NFT_OFFSET_RANGE_MAX" ] || return 1
            ;;
    esac
    if [ "$ttype" = ip ]; then
        [ "$(nft_ip_family "$thost" 2>/dev/null)" = "$family" ] && [ "$thost" = "$tip" ] || return 1
    fi
    [[ "$snat" =~ ^(masquerade|preserve)$ ]] || return 1
    [[ "$acl" =~ ^(off|whitelist|blacklist)$ ]] || return 1
    [[ "$enabled" =~ ^(yes|no)$ ]] || return 1
    [[ "$comment" != *'|'* ]] && [[ "$comment" != *$'\n'* ]]
}

nft_validate_database() {
    local id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment entry_id entry_family entry rule_family
    local seen
    seen=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-ids.XXXXXX") || return 1
    while IFS='|' read -r id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment; do
        [ -z "$id" ] && continue
        nft_validate_record "$id" "$family" "$proto" "$lip" "$ls" "$le" "$ttype" \
            "$thost" "$tip" "$ts" "$te" "$mode" "$snat" "$acl" "$enabled" "$comment" \
            || { error "规则数据库中 ID ${id:-?} 的字段无效"; rm -f "$seen"; return 1; }
        grep -qxF "$id" "$seen" && { error "规则数据库存在重复 ID：$id"; rm -f "$seen"; return 1; }
        echo "$id" >> "$seen"
        if [ "$acl" != off ] && [ -z "$(nft_access_elements "$id" "$family")" ]; then
            error "规则 $id 已启用访问控制但名单为空"; rm -f "$seen"; return 1
        fi
    done < "$NFT_RULES_FILE"
    while IFS='|' read -r entry_id entry_family entry; do
        [ -n "$entry_id" ] || continue
        grep -qxF "$entry_id" "$seen" \
            || { error "访问名单引用了不存在的规则：$entry_id"; rm -f "$seen"; return 1; }
        rule_family=$(awk -F'|' -v id="$entry_id" '$1 == id {print $2; exit}' "$NFT_RULES_FILE")
        [ "$entry_family" = "$rule_family" ] \
            || { error "规则 $entry_id 的访问名单协议族不一致"; rm -f "$seen"; return 1; }
        nft_validate_access_entry "$entry" "$entry_family" \
            || { error "规则 $entry_id 的访问地址无效：$entry"; rm -f "$seen"; return 1; }
    done < "$NFT_ACCESS_FILE"
    rm -f "$seen"
}

nft_rule_conflict_id() {
    local exclude="$1" family="$2" proto="$3" lip="$4" ls="$5" le="$6"
    local id f p old_lip old_ls old_le _rest
    while IFS='|' read -r id f p old_lip old_ls old_le _rest; do
        [ "$id" = "$exclude" ] && continue
        [ "$f" = "$family" ] || continue
        nft_protocols_overlap "$proto" "$p" || continue
        { [ -z "$lip" ] || [ -z "$old_lip" ] || [ "$lip" = "$old_lip" ]; } || continue
        [ "$ls" -le "$old_le" ] && [ "$le" -ge "$old_ls" ] || continue
        echo "$id"; return 0
    done < <(awk -F'|' '$1 ~ /^[0-9]+$/ && $15 == "yes"' "$NFT_RULES_FILE")
    return 1
}

nft_format_host_port() {
    local host="$1" port="$2"
    nft_is_ipv6 "$host" && printf '[%s]:%s\n' "$host" "$port" || printf '%s:%s\n' "$host" "$port"
}

nft_dnat_target() {
    local family="$1" ip="$2" port="$3"
    if [ -n "$port" ]; then nft_format_host_port "$ip" "$port"; else printf '%s\n' "$ip"; fi
}

nft_port_map() {
    local ls="$1" le="$2" ts="$3" lp="$1" rp="$3" out="{ " sep=""
    while [ "$lp" -le "$le" ]; do
        out="${out}${sep}${lp} : ${rp}"; sep=", "
        lp=$((lp + 1)); rp=$((rp + 1))
    done
    printf '%s }\n' "$out"
}

nft_rule_match() {
    local family="$1" proto="$2" lip="$3" ls="$4" le="$5" addr="" ports
    [ -z "$lip" ] || addr="$(nft_family_addr_expr "$family") daddr $lip "
    [ "$ls" = "$le" ] && ports="$ls" || ports="$ls-$le"
    printf '%s%s dport %s' "$addr" "$proto" "$ports"
}

nft_render_access_sets_for() {
    local family="$1" id f proto lip ls le ttype thost tip ts te mode snat acl enabled comment entries
    while IFS='|' read -r id f proto lip ls le ttype thost tip ts te mode snat acl enabled comment; do
        [ "$f" = "$family" ] && [ "$enabled" = yes ] && [ "$acl" != off ] || continue
        entries=$(nft_access_elements "$id" "$family")
        cat <<EOF
    set acl_${id} {
        type $(nft_family_addr_type "$family")
        flags interval
        elements = { $entries }
    }
EOF
    done < "$NFT_RULES_FILE"
}

nft_render_access_rules_for() {
    local family="$1" addr id f proto lip ls le ttype thost tip ts te mode snat acl enabled comment p match
    addr=$(nft_family_addr_expr "$family")
    while IFS='|' read -r id f proto lip ls le ttype thost tip ts te mode snat acl enabled comment; do
        [ "$f" = "$family" ] && [ "$enabled" = yes ] && [ "$acl" != off ] || continue
        while IFS= read -r p; do
            match=$(nft_rule_match "$family" "$p" "$lip" "$ls" "$le")
            if [ "$acl" = whitelist ]; then
                echo "        $match $addr saddr != @acl_${id} counter drop comment \"quench-acl-${id}-${p}\""
            else
                echo "        $match $addr saddr @acl_${id} counter drop comment \"quench-acl-${id}-${p}\""
            fi
        done < <(nft_protocols "$proto")
    done < "$NFT_RULES_FILE"
}

nft_render_nat_rules_for() {
    local family="$1" id f proto lip ls le ttype thost tip ts te mode snat acl enabled comment p match dnat map mark_stmt
    while IFS='|' read -r id f proto lip ls le ttype thost tip ts te mode snat acl enabled comment; do
        [ "$f" = "$family" ] && [ "$enabled" = yes ] || continue
        [ "$snat" = masquerade ] && mark_stmt="ct mark set ct mark | $NFT_CT_MARK_BIT " || mark_stmt=""
        while IFS= read -r p; do
            match=$(nft_rule_match "$family" "$p" "$lip" "$ls" "$le")
            case "$mode" in
                single)
                    dnat=$(nft_dnat_target "$family" "$tip" "$ts")
                    echo "        $match ${mark_stmt}counter dnat to $dnat comment \"quench-forward-${id}-${p}\""
                    ;;
                range_1_to_1)
                    dnat=$(nft_dnat_target "$family" "$tip" "")
                    echo "        $match ${mark_stmt}counter dnat to $dnat comment \"quench-forward-${id}-${p}\""
                    ;;
                range_offset)
                    dnat=$(nft_dnat_target "$family" "$tip" "")
                    map=$(nft_port_map "$ls" "$le" "$ts")
                    echo "        $match ${mark_stmt}counter dnat to $dnat : $p dport map $map comment \"quench-forward-${id}-${p}\""
                    ;;
            esac
        done < <(nft_protocols "$proto")
    done < "$NFT_RULES_FILE"
}

nft_generate_family_table() {
    local family="$1" table_family suffix
    nft_rules_has_family "$family" || return 0
    table_family=$(nft_family_table "$family")
    [ "$family" = ipv6 ] && suffix=6 || suffix=4
    echo "table $table_family quench_nft${suffix} {"
    nft_render_access_sets_for "$family"
    cat <<EOF
    chain access_prerouting {
        type filter hook prerouting priority -120; policy accept;
EOF
    nft_render_access_rules_for "$family"
    cat <<EOF
    }

    chain nat_prerouting {
        type nat hook prerouting priority -110; policy accept;
EOF
    nft_render_nat_rules_for "$family"
    cat <<EOF
    }

    chain nat_postrouting {
        type nat hook postrouting priority 90; policy accept;
        ct mark & $NFT_CT_MARK_BIT != 0 counter masquerade comment "quench-forward-snat"
    }
}

EOF
}

nft_generate_config() {
    cat <<EOF
#!/usr/sbin/nft -f
# QUENCH_NFT_FORWARD_VERSION=$NFT_RENDER_VERSION
# Generated by Quench and loaded only by its dedicated service.

EOF
    nft_generate_family_table ipv4
    nft_generate_family_table ipv6
}

nft_table_names() { printf 'ip quench_nft4\nip6 quench_nft6\n'; }

nft_build_apply_batch() {
    local config="$1" batch="$2" family table
    : > "$batch" || return 1
    while read -r family table; do
        nft list table "$family" "$table" >/dev/null 2>&1 \
            && printf 'delete table %s %s\n' "$family" "$table" >> "$batch"
    done < <(nft_table_names)
    cat "$config" >> "$batch"
}

nft_apply_config_file() {
    local config="$1" batch
    batch=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-batch.XXXXXX") || return 1
    nft_build_apply_batch "$config" "$batch" || { rm -f "$batch"; return 1; }
    if ! nft -c -f "$batch"; then
        rm -f "$batch"; error "nftables 规则语法或内核兼容性校验失败"; return 1
    fi
    if ! nft -f "$batch"; then
        rm -f "$batch"; error "nftables 原子应用失败，旧规则保持不变"; return 1
    fi
    rm -f "$batch"
}

nft_check_config_file() {
    local config="$1" batch
    batch=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-check.XXXXXX") || return 1
    nft_build_apply_batch "$config" "$batch" || { rm -f "$batch"; return 1; }
    nft -c -f "$batch"
    local rc=$?
    rm -f "$batch"
    return "$rc"
}

nft_write_managed_file() {
    local candidate backup existed=no
    candidate=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-config.XXXXXX") || return 1
    backup=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-backup.XXXXXX") || { rm -f "$candidate"; return 1; }
    nft_generate_config > "$candidate" || { rm -f "$candidate" "$backup"; return 1; }
    nft_check_config_file "$candidate" \
        || { rm -f "$candidate" "$backup"; error "nftables 候选规则校验失败"; return 1; }
    if [ -f "$NFT_MANAGED_FILE" ]; then
        cp "$NFT_MANAGED_FILE" "$backup" || { rm -f "$candidate" "$backup"; return 1; }
        existed=yes
    fi
    mkdir -p "$(dirname "$NFT_MANAGED_FILE")" || { rm -f "$candidate" "$backup"; return 1; }
    install -m 600 "$candidate" "$NFT_MANAGED_FILE" \
        || { rm -f "$candidate" "$backup"; return 1; }
    if ! nft_apply_config_file "$NFT_MANAGED_FILE"; then
        if [ "$existed" = yes ]; then
            install -m 600 "$backup" "$NFT_MANAGED_FILE" || true
        else
            rm -f "$NFT_MANAGED_FILE"
        fi
        rm -f "$candidate" "$backup"
        return 1
    fi
    rm -f "$candidate" "$backup"
}

nft_write_apply_helper() {
    local nft_bin tmp
    nft_bin=$(command -v nft) || return 1
    mkdir -p "$(dirname "$NFT_APPLY_HELPER")" || return 1
    tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-helper.XXXXXX") || return 1
    cat > "$tmp" <<EOF
#!/bin/sh
set -eu
NFT_BIN='$nft_bin'
CONFIG='$NFT_MANAGED_FILE'
TMP=\$(mktemp /tmp/quench-nft-boot.XXXXXX)
trap 'rm -f "\$TMP"' EXIT
for pair in 'ip quench_nft4' 'ip6 quench_nft6'; do
    set -- \$pair
    if "\$NFT_BIN" list table "\$1" "\$2" >/dev/null 2>&1; then
        printf 'delete table %s %s\n' "\$1" "\$2" >> "\$TMP"
    fi
done
cat "\$CONFIG" >> "\$TMP"
"\$NFT_BIN" -c -f "\$TMP"
"\$NFT_BIN" -f "\$TMP"
EOF
    install -m 700 "$tmp" "$NFT_APPLY_HELPER" || { rm -f "$tmp"; return 1; }
    rm -f "$tmp"
}

nft_install_persistence_service() {
    nft_write_apply_helper || return 1
    if systemd_available; then
        local tmp
        tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-service.XXXXXX") || return 1
        cat > "$tmp" <<EOF
[Unit]
Description=Quench four-layer port forwarding
After=network-pre.target nftables.service ufw.service firewalld.service
Before=docker.service

[Service]
Type=oneshot
ExecStart=$NFT_APPLY_HELPER
ExecReload=$NFT_APPLY_HELPER
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
        install -m 644 "$tmp" "$NFT_SERVICE_FILE" || { rm -f "$tmp"; return 1; }
        rm -f "$tmp"
        systemctl daemon-reload >/dev/null 2>&1 || return 1
        systemctl enable quench-nft-forward.service >/dev/null 2>&1 || return 1
    elif command -v rc-update >/dev/null 2>&1 && [ -d /etc/init.d ]; then
        local tmp
        tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-openrc.XXXXXX") || return 1
        cat > "$tmp" <<EOF
#!/sbin/openrc-run
description="Quench four-layer port forwarding"
command="$NFT_APPLY_HELPER"
command_background="no"

depend() {
    need net
    after nftables ufw firewalld
    before docker
}
EOF
        install -m 755 "$tmp" "$NFT_OPENRC_FILE" || { rm -f "$tmp"; return 1; }
        rm -f "$tmp"
        rc-update add quench-nft-forward default >/dev/null 2>&1 || return 1
    else
        warn "当前系统没有受支持的持久服务管理器；运行规则已生效，但重启后需要手动应用"
    fi
}

nft_sysctl_get() { sysctl -n "$1" 2>/dev/null; }
nft_sysctl_set() { sysctl -w "$1=$2" >/dev/null 2>&1; }

nft_sysctl_baseline_value() {
    local key="$1"
    sed -n "s/^${key}=//p" "$NFT_SYSCTL_BASELINE" 2>/dev/null | head -1
}

nft_bbr_sysctl_value() {
    local key="$1"
    [ -f "$NFT_BBR_SYSCTL_FILE" ] || return 1
    awk -F= -v key="$key" '
        /^[[:space:]]*#/ {next}
        {
            k=$1; sub(/^[[:space:]]*/, "", k); sub(/[[:space:]]*$/, "", k)
            if (k == key) {
                v=substr($0, index($0, "=") + 1)
                sub(/^[[:space:]]*/, "", v); sub(/[[:space:]]*$/, "", v)
                print v; found=1; exit
            }
        }
        END {exit !found}
    ' "$NFT_BBR_SYSCTL_FILE"
}

nft_ipv6_default_iface() {
    local iface
    iface=$(ip -6 route get 2606:4700:4700::1111 2>/dev/null \
        | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
    [ -n "$iface" ] || iface=$(ip -6 route show default 2>/dev/null | awk '{print $5; exit}')
    printf '%s\n' "$iface"
}

nft_sysctl_capture_baseline() {
    [ -s "$NFT_SYSCTL_BASELINE" ] && return 0
    local iface tmp
    iface=$(nft_ipv6_default_iface)
    tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-sysctl.XXXXXX") || return 1
    {
        printf 'ipv4=%s\n' "$(nft_sysctl_get net.ipv4.ip_forward || echo 0)"
        printf 'ipv6=%s\n' "$(nft_sysctl_get net.ipv6.conf.all.forwarding || echo 0)"
        printf 'ra_default=%s\n' "$(nft_sysctl_get net.ipv6.conf.default.accept_ra || echo 1)"
        printf 'iface=%s\n' "$iface"
        if [ -n "$iface" ]; then
            printf 'ra_iface=%s\n' "$(nft_sysctl_get "net.ipv6.conf.${iface}.accept_ra" || echo 1)"
        fi
    } > "$tmp"
    mkdir -p "$(dirname "$NFT_SYSCTL_BASELINE")" || { rm -f "$tmp"; return 1; }
    install -m 600 "$tmp" "$NFT_SYSCTL_BASELINE" || { rm -f "$tmp"; return 1; }
    rm -f "$tmp"
}

nft_sysctl_restore_family() {
    local family="$1" value iface ra
    [ -s "$NFT_SYSCTL_BASELINE" ] || return 0
    if [ "$family" = ipv4 ]; then
        value=$(nft_bbr_sysctl_value net.ipv4.ip_forward 2>/dev/null \
            || nft_sysctl_baseline_value ipv4)
        [ -n "$value" ] && nft_sysctl_set net.ipv4.ip_forward "$value"
    else
        iface=$(nft_sysctl_baseline_value iface)
        value=$(nft_bbr_sysctl_value net.ipv6.conf.all.forwarding 2>/dev/null \
            || nft_sysctl_baseline_value ipv6)
        ra=$(nft_bbr_sysctl_value net.ipv6.conf.default.accept_ra 2>/dev/null \
            || nft_sysctl_baseline_value ra_default)
        [ -n "$value" ] && nft_sysctl_set net.ipv6.conf.all.forwarding "$value"
        [ -n "$ra" ] && nft_sysctl_set net.ipv6.conf.default.accept_ra "$ra"
        if [ -n "$iface" ]; then
            ra=$(nft_bbr_sysctl_value "net.ipv6.conf.${iface}.accept_ra" 2>/dev/null \
                || nft_sysctl_baseline_value ra_iface)
        else
            ra=""
        fi
        [ -n "$iface" ] && [ -n "$ra" ] && nft_sysctl_set "net.ipv6.conf.${iface}.accept_ra" "$ra"
    fi
}

nft_sysctl_reconcile() {
    local need4=no need6=no iface tmp
    nft_rules_has_family ipv4 && need4=yes
    nft_rules_has_family ipv6 && need6=yes
    if [ "$need4" = yes ] || [ "$need6" = yes ]; then
        nft_sysctl_capture_baseline || { error "无法记录内核转发参数基线"; return 1; }
    fi
    tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-sysctl-file.XXXXXX") || return 1
    {
        echo '# Managed by Quench four-layer port forwarding'
        [ "$need4" = yes ] && echo 'net.ipv4.ip_forward = 1'
        if [ "$need6" = yes ]; then
            iface=$(nft_ipv6_default_iface)
            echo 'net.ipv6.conf.default.accept_ra = 2'
            echo 'net.ipv6.conf.all.forwarding = 1'
            [ -n "$iface" ] && printf 'net.ipv6.conf.%s.accept_ra = 2\n' "$iface"
        fi
    } > "$tmp"
    if [ "$need4" = yes ] || [ "$need6" = yes ]; then
        install -m 644 "$tmp" "$NFT_SYSCTL_FILE" || { rm -f "$tmp"; return 1; }
        sysctl -p "$NFT_SYSCTL_FILE" >/dev/null 2>&1 \
            || { rm -f "$tmp"; error "内核转发参数应用失败"; return 1; }
    else
        rm -f "$NFT_SYSCTL_FILE"
    fi
    rm -f "$tmp"
    [ "$need4" = yes ] || nft_sysctl_restore_family ipv4 || return 1
    [ "$need6" = yes ] || nft_sysctl_restore_family ipv6 || return 1
    if [ "$need4" = no ] && [ "$need6" = no ]; then
        rm -f "$NFT_SYSCTL_BASELINE"
    fi
}

nft_firewall_backend() {
    local ufw_active=no firewalld_active=no
    command -v ufw >/dev/null 2>&1 && [ "$(fw_running ufw)" = active ] && ufw_active=yes
    command -v firewall-cmd >/dev/null 2>&1 \
        && [ "$(fw_running firewalld)" = active ] && firewalld_active=yes
    if [ "$ufw_active" = yes ] && [ "$firewalld_active" = yes ]; then echo conflict
    elif [ "$ufw_active" = yes ]; then echo ufw
    elif [ "$firewalld_active" = yes ]; then echo firewalld
    else echo none
    fi
}

nft_listen_iface() {
    local family="$1" lip="$2" flag iface
    flag=$(nft_family_flag "$family")
    if [ -n "$lip" ]; then
        iface=$(ip -o "$flag" addr show 2>/dev/null \
            | awk -v ip="$lip" '$4 == ip || index($4, ip "/") == 1 {print $2; exit}')
    elif [ "$family" = ipv6 ]; then
        iface=$(nft_ipv6_default_iface)
    else
        iface=$(default_iface)
    fi
    printf '%s\n' "$iface"
}

nft_target_iface() {
    local family="$1" target="$2" flag
    flag=$(nft_family_flag "$family")
    ip "$flag" route get "$target" 2>/dev/null \
        | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}'
}

nft_firewall_specs() {
    local backend="$1" zone="$2" id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment
    local p ports target_ports rule listen_iface target_iface
    while IFS='|' read -r id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment; do
        [ "$enabled" = yes ] || continue
        [ "$ls" = "$le" ] && ports="$ls" || ports="$ls-$le"
        listen_iface=$(nft_listen_iface "$family" "$lip")
        target_iface=$(nft_target_iface "$family" "$tip")
        while IFS= read -r p; do
            if [ "$backend" = ufw ]; then
                [ "$ts" = "$te" ] && target_ports="$ts" || target_ports="$ts:$te"
                printf 'ufw|%s|%s|%s|%s|%s|%s|QUENCH_NFT_%s_%s\n' \
                    "$family" "$p" "$listen_iface" "$target_iface" "$tip" "$target_ports" "$id" "$p"
            else
                [ "$ts" = "$te" ] && target_ports="$ts" || target_ports="$ts-$te"
                rule="rule family=\"$family\""
                [ -n "$lip" ] && rule="$rule destination address=\"$lip\""
                rule="$rule forward-port port=\"$ports\" protocol=\"$p\" to-port=\"$target_ports\" to-addr=\"$tip\""
                printf 'firewalld|%s|%s\n' "$zone" "$rule"
            fi
        done < <(nft_protocols "$proto")
    done < "$NFT_RULES_FILE"
}

nft_ufw_add_spec() {
    local family="$1" proto="$2" in_iface="$3" out_iface="$4" target="$5" ports="$6" tag="$7"
    [ -n "$in_iface" ] && [ -n "$out_iface" ] || return 1
    ufw route allow in on "$in_iface" out on "$out_iface" proto "$proto" \
        from any to "$target" port "$ports" comment "$tag" >/dev/null 2>&1
}

nft_ufw_delete_spec() {
    local family="$1" proto="$2" in_iface="$3" out_iface="$4" target="$5" ports="$6" tag="$7"
    nft_ufw_has_tag "$tag" || return 0
    ufw --force route delete allow in on "$in_iface" out on "$out_iface" proto "$proto" \
        from any to "$target" port "$ports" comment "$tag" >/dev/null 2>&1
}

nft_ufw_has_tag() {
    local tag="$1"
    LC_ALL=C ufw status numbered 2>/dev/null | grep -Fq -- "$tag"
}

nft_firewall_line_present() {
    local line="$1" backend a b c d e f g
    IFS='|' read -r backend a b c d e f g <<< "$line"
    case "$backend" in
        ufw) nft_ufw_has_tag "$g" ;;
        firewalld)
            firewall-cmd --permanent --zone="$a" --query-rich-rule="$b" >/dev/null 2>&1 \
                && firewall-cmd --zone="$a" --query-rich-rule="$b" >/dev/null 2>&1
            ;;
        *) return 1 ;;
    esac
}

nft_firewall_remove_line() {
    local line="$1" backend a b c d e f g
    IFS='|' read -r backend a b c d e f g <<< "$line"
    case "$backend" in
        ufw)
            command -v ufw >/dev/null 2>&1 || return 0
            nft_ufw_delete_spec "$a" "$b" "$c" "$d" "$e" "$f" "$g"
            ;;
        firewalld)
            command -v firewall-cmd >/dev/null 2>&1 || return 0
            if firewall-cmd --permanent --zone="$a" --query-rich-rule="$b" >/dev/null 2>&1; then
                firewall-cmd --permanent --zone="$a" --remove-rich-rule="$b" >/dev/null 2>&1 || return 1
            fi
            if firewall-cmd --zone="$a" --query-rich-rule="$b" >/dev/null 2>&1; then
                firewall-cmd --zone="$a" --remove-rich-rule="$b" >/dev/null 2>&1 || return 1
            fi
            ;;
    esac
}

nft_firewall_add_line() {
    local line="$1" backend a b c d e f g
    IFS='|' read -r backend a b c d e f g <<< "$line"
    case "$backend" in
        ufw) nft_ufw_add_spec "$a" "$b" "$c" "$d" "$e" "$f" "$g" ;;
        firewalld)
            firewall-cmd --permanent --zone="$a" --add-rich-rule="$b" >/dev/null 2>&1 || return 1
            firewall-cmd --zone="$a" --add-rich-rule="$b" >/dev/null 2>&1 || {
                firewall-cmd --permanent --zone="$a" --remove-rich-rule="$b" >/dev/null 2>&1 || true
                return 1
            }
            ;;
        *) return 1 ;;
    esac
}

nft_firewall_preserve_retry_state() {
    local additions="$1" retry line remove_failed
    retry=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-fw-retry.XXXXXX") || return 1
    cp "$NFT_FIREWALL_STATE" "$retry" || { rm -f "$retry"; return 1; }
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        grep -qxF "$line" "$NFT_FIREWALL_STATE" 2>/dev/null && continue
        remove_failed=no
        nft_firewall_remove_line "$line" || remove_failed=yes
        if [ "$remove_failed" = yes ] || nft_firewall_line_present "$line"; then
            grep -qxF "$line" "$retry" || echo "$line" >> "$retry"
        fi
    done < "$additions"
    install -m 600 "$retry" "$NFT_FIREWALL_STATE" || { rm -f "$retry"; return 1; }
    rm -f "$retry"
}

nft_firewall_reconcile() {
    local backend zone="" desired new_state line failed=no
    backend=$(nft_firewall_backend)
    [ "$backend" != conflict ] || { error "UFW 与 firewalld 同时存在且状态冲突，拒绝写入转发规则"; return 1; }
    if [ "$backend" = firewalld ]; then zone=$(fw_firewalld_zone); fi
    desired=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-fw-desired.XXXXXX") || return 1
    new_state=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-fw-state.XXXXXX") || { rm -f "$desired"; return 1; }
    if [ "$backend" != none ]; then nft_firewall_specs "$backend" "$zone" > "$desired"; else : > "$desired"; fi

    # 先添加新规则，全部成功后再删除旧规则，避免修改时先中断现有线路。
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        if grep -qxF "$line" "$NFT_FIREWALL_STATE" 2>/dev/null \
            && nft_firewall_line_present "$line"; then
            echo "$line" >> "$new_state"
        elif ! grep -qxF "$line" "$NFT_FIREWALL_STATE" 2>/dev/null \
            && nft_firewall_line_present "$line"; then
            # 完全相同的外部规则已经存在，不取得其所有权，也不在卸载时删除。
            continue
        elif nft_firewall_add_line "$line"; then
            echo "$line" >> "$new_state"
            if ! nft_firewall_line_present "$line"; then
                error "${backend} 命令已返回成功，但转发放行规则未生效"
                failed=yes
                break
            fi
        else
            error "${backend} 无法加入转发放行规则"
            failed=yes
            break
        fi
    done < "$desired"
    if [ "$failed" = yes ]; then
        nft_firewall_preserve_retry_state "$new_state" \
            || error "无法保存防火墙清理重试状态"
        rm -f "$desired" "$new_state"
        return 1
    fi
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        if ! grep -qxF "$line" "$desired" && ! nft_firewall_remove_line "$line"; then
            error "无法删除旧的 ${backend} 转发放行规则"
            failed=yes
        fi
    done < "$NFT_FIREWALL_STATE"
    if [ "$failed" = yes ]; then
        nft_firewall_preserve_retry_state "$new_state" \
            || error "无法保存防火墙清理重试状态"
        rm -f "$desired" "$new_state"
        return 1
    fi
    install -m 600 "$new_state" "$NFT_FIREWALL_STATE" || { rm -f "$desired" "$new_state"; return 1; }
    rm -f "$desired" "$new_state"
}

nft_reconcile() {
    nft_ensure_state_dir || return 1
    nft_validate_database || return 1
    nft_firewall_reconcile || return 1
    nft_sysctl_reconcile || return 1
    nft_write_managed_file || return 1
    nft_install_persistence_service || return 1
    info "Quench 四层转发规则已原子应用 ✓"
}

# 保留内部函数名，供测试调用；行为已改为完整协调。
nft_rule_summary() {
    local id="$1" family="$2" proto="$3" lip="$4" ls="$5" le="$6" ttype="$7" thost="$8" tip="$9" \
        ts="${10}" te="${11}" mode="${12}" snat="${13}" acl="${14}" enabled="${15}" comment="${16}"
    local listen target ports target_ports state note=""
    [ -n "$lip" ] || { [ "$family" = ipv6 ] && lip="::" || lip="0.0.0.0"; }
    [ "$ls" = "$le" ] && ports="$ls" || ports="$ls-$le"
    [ "$ts" = "$te" ] && target_ports="$ts" || target_ports="$ts-$te"
    listen=$(nft_format_host_port "$lip" "$ports")
    target=$(nft_format_host_port "$thost" "$target_ports")
    [ "$ttype" = domain ] && note=" → $tip"
    [ "$enabled" = yes ] && state="启用" || state="停用"
    printf '[%s] [%s/%s] [%s] %s → %s%s · SNAT:%s · ACL:%s%s\n' \
        "$id" "$family" "$(nft_protocol_label "$proto")" "$state" "$listen" "$target" "$note" \
        "$snat" "$acl" "${comment:+ · $comment}"
}

nft_list_rules() {
    local count=0 id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment
    while IFS='|' read -r id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment; do
        [ -n "$id" ] || continue
        nft_rule_summary "$id" "$family" "$proto" "$lip" "$ls" "$le" "$ttype" "$thost" "$tip" \
            "$ts" "$te" "$mode" "$snat" "$acl" "$enabled" "$comment"
        count=$((count + 1))
    done < "$NFT_RULES_FILE"
    [ "$count" -gt 0 ]
}

nft_choose_protocol() {
    local choice
    menu_pair "1" "仅 TCP" "2" "仅 UDP"
    menu_item "3" "TCP + UDP"
    read -rp "  协议 [1/2/3]，默认 1: " choice
    [ -z "$choice" ] && choice=1
    case "$choice" in 1) echo tcp ;; 2) echo udp ;; 3) echo both ;; *) return 1 ;; esac
}

nft_choose_family() {
    local lip="$1" choice family
    if [ -n "$lip" ]; then
        family=$(nft_ip_family "$lip" 2>/dev/null) || return 1
        echo "$family"; return
    fi
    menu_pair "4" "IPv4" "6" "IPv6"
    read -rp "  监听协议族 [4/6]，默认 4: " choice
    [ -z "$choice" ] && choice=4
    case "$choice" in 4) echo ipv4 ;; 6) echo ipv6 ;; *) return 1 ;; esac
}

nft_choose_snat() {
    local choice
    echo -e "  ${DIM}masquerade：回程稳定，落地机看到线路机 IP（推荐）${NC}"
    echo -e "  ${DIM}保留源 IP：落地机必须把客户端回程路由指回本机，否则连接失败${NC}"
    menu_pair "1" "masquerade" "2" "保留客户端 IP"
    read -rp "  回程模式 [1/2]，默认 1: " choice
    [ -z "$choice" ] && choice=1
    case "$choice" in 1) echo masquerade ;; 2) echo preserve ;; *) return 1 ;; esac
}

nft_prompt_acl() {
    local id="$1" family="$2" choice raw entry tmp count=0
    menu_pair "1" "不限制来源" "2" "来源白名单"
    menu_item "3" "来源黑名单"
    read -rp "  访问控制 [1/2/3]，默认 1: " choice
    [ -z "$choice" ] && choice=1
    case "$choice" in
        1) NFT_PROMPT_ACL=off; return 0 ;;
        2) NFT_PROMPT_ACL=whitelist ;;
        3) NFT_PROMPT_ACL=blacklist ;;
        *) return 1 ;;
    esac
    echo -e "  ${DIM}多个 IP/CIDR 用空格或逗号分隔；名单只作用于这条转发规则${NC}"
    read -rp "  来源 IP/CIDR: " raw
    [ -n "$raw" ] || return 1
    tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-acl.XXXXXX") || return 1
    for entry in $(tr ',' ' ' <<< "$raw"); do
        nft_validate_access_entry "$entry" "$family" || { error "来源地址无效或协议族不一致：$entry"; rm -f "$tmp"; return 1; }
        grep -qxF "$id|$family|$entry" "$tmp" || { echo "$id|$family|$entry" >> "$tmp"; count=$((count + 1)); }
    done
    [ "$count" -gt 0 ] || { rm -f "$tmp"; return 1; }
    NFT_PROMPT_ACCESS_TMP="$tmp"
}

nft_local_listener_conflicts() {
    local proto="$1" ls="$2" le="$3" ss_flag port
    command -v ss >/dev/null 2>&1 || return 1
    [ "$proto" = tcp ] && ss_flag=-lntH || ss_flag=-lnuH
    while IFS= read -r port; do
        [[ "$port" =~ ^[0-9]+$ ]] || continue
        [ "$port" -ge "$ls" ] && [ "$port" -le "$le" ] && { echo "$port"; return 0; }
    done < <(ss "$ss_flag" 2>/dev/null | awk '{a=$4; sub(/^.*:/,"",a); gsub(/[^0-9]/,"",a); if(a!="") print a}')
    return 1
}

nft_route_preflight() {
    local family="$1" target="$2" flag route
    flag=$(nft_family_flag "$family")
    route=$(ip "$flag" route get "$target" 2>/dev/null | head -1) || true
    [ -n "$route" ] || { error "本机没有到目标 $target 的 $family 路由"; return 1; }
    echo -e "  ${DIM}目标路由：$route${NC}"
}

nft_tcp_probe() {
    local host="$1" port="$2"
    command -v timeout >/dev/null 2>&1 || return 2
    # shellcheck disable=SC2016 # $1/$2 由 bash -c 的位置参数提供，不能在外层展开
    timeout 3 bash -c 'exec 3<>/dev/tcp/$1/$2' _ "$host" "$port" >/dev/null 2>&1
}

nft_rule_preflight() {
    local family="$1" proto="$2" lip="$3" ls="$4" le="$5" tip="$6" ts="$7" conflict p local_port answer
    nft_route_preflight "$family" "$tip" || return 1
    if [ -n "$lip" ] && ! ip -o "$(nft_family_flag "$family")" addr show 2>/dev/null \
        | awk -v ip="$lip" '$4 == ip || index($4, ip "/") == 1 {found=1} END {exit !found}'; then
        error "监听 IP $lip 当前不在本机任何接口上"
        return 1
    fi
    conflict=$(nft_rule_conflict_id "${NFT_EDIT_ID:-}" "$family" "$proto" "$lip" "$ls" "$le" || true)
    [ -z "$conflict" ] || { error "监听范围与现有规则 [$conflict] 冲突"; return 1; }
    while IFS= read -r p; do
        local_port=$(nft_local_listener_conflicts "$p" "$ls" "$le" || true)
        if [ -n "$local_port" ]; then
            warn "本机已有 $p 服务监听端口 ${local_port}；转发会截获外部访问"
            ui_read_yes_no answer "  仍然继续？(y/N，默认N): " n || return 1
            echo "$answer" | grep -qiE '^y(es)?$' || return 1
        fi
    done < <(nft_protocols "$proto")
    if [ "$proto" != udp ] && nft_tcp_probe "$tip" "$ts"; then
        info "目标 TCP ${tip}:${ts} 当前可连接"
    elif [ "$proto" != udp ]; then
        warn "目标 TCP ${tip}:${ts} 暂不可连接；可继续保存，但转发暂时不会可用"
    fi
}

nft_rule_record_replace() {
    local id="$1" record="$2" tmp rc=0
    tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-rules.XXXXXX") || return 1
    awk -F'|' -v id="$id" '$1 != id' "$NFT_RULES_FILE" > "$tmp" || rc=1
    [ "$rc" -ne 0 ] || echo "$record" >> "$tmp" || rc=1
    [ "$rc" -ne 0 ] || install -m 600 "$tmp" "$NFT_RULES_FILE" || rc=1
    rm -f "$tmp"
    return "$rc"
}

nft_restore_snapshot() {
    local rules="$1" access="$2"
    install -m 600 "$rules" "$NFT_RULES_FILE" || true
    install -m 600 "$access" "$NFT_ACCESS_FILE" || true
    nft_reconcile >/dev/null 2>&1 || true
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_add_rule() {
    local RC
    txn_write_begin "添加转发规则" || return 1
    nft_add_rule_locked "$@"
    RC=$?
    txn_write_end
    return "$RC"
}

nft_add_rule_locked() {
    local kind="$1" id lip family proto ls le thost ttype tip ts te map_mode snat acl comment count
    local rules_backup access_backup choice confirm
    print_header "添加线路机 → 落地机转发"
    nft_install || { error "nftables 安装失败"; return 1; }
    nft_ensure_state_dir || return 1
    id=$(nft_next_rule_id)
    read -rp "  监听本机 IP（留空=该协议族全部地址）: " lip
    if [ -n "$lip" ] && ! nft_ip_family "$lip" >/dev/null 2>&1; then
        error "监听地址必须是本机 IP，不能填写域名"; return 1
    fi
    family=$(nft_choose_family "$lip") || { error "协议族无效"; return 1; }
    proto=$(nft_choose_protocol) || { error "协议无效"; return 1; }
    if [ "$kind" = single ]; then
        read -rp "  线路机监听端口: " ls
        nft_check_port "$ls" || { error "端口无效"; return 1; }
        le="$ls"
    else
        read -rp "  线路机监听起始端口: " ls
        read -rp "  线路机监听结束端口: " le
        nft_check_port "$ls" && nft_check_port "$le" && [ "$ls" -le "$le" ] \
            || { error "端口段无效"; return 1; }
    fi
    read -rp "  落地机 IP / 域名: " thost
    ttype=$(nft_target_type "$thost")
    [ "$ttype" != invalid ] || { error "目标地址格式无效"; return 1; }
    if [ "$ttype" = domain ]; then
        tip=$(nft_resolve_domain "$thost" "$family") || { error "域名没有可用的 $family 地址"; return 1; }
    else
        [ "$(nft_ip_family "$thost" 2>/dev/null)" = "$family" ] \
            || { error "监听与目标必须使用同一协议族"; return 1; }
        nft_ip_usable_target "$thost" || { error "目标不能是回环、未指定或组播地址"; return 1; }
        tip="$thost"
    fi
    if [ "$kind" = single ]; then
        read -rp "  落地机目标端口（留空=同监听端口）: " ts
        [ -n "$ts" ] || ts="$ls"
        nft_check_port "$ts" || { error "目标端口无效"; return 1; }
        te="$ts"; map_mode=single
    else
        menu_pair "1" "端口段 1:1" "2" "端口段偏移"
        read -rp "  映射模式 [1/2]，默认 1: " choice
        [ -n "$choice" ] || choice=1
        count=$((le - ls + 1))
        if [ "$choice" = 2 ]; then
            [ "$count" -le "$NFT_OFFSET_RANGE_MAX" ] \
                || { error "偏移映射最多 $NFT_OFFSET_RANGE_MAX 个端口"; return 1; }
            read -rp "  落地机目标起始端口: " ts
            nft_check_port "$ts" || { error "目标端口无效"; return 1; }
            te=$((ts + count - 1))
            [ "$te" -le 65535 ] || { error "目标结束端口超过 65535"; return 1; }
            map_mode=range_offset
        else
            ts="$ls"; te="$le"; map_mode=range_1_to_1
        fi
    fi
    snat=$(nft_choose_snat) || { error "回程模式无效"; return 1; }
    NFT_PROMPT_ACCESS_TMP=""; NFT_PROMPT_ACL=""
    nft_prompt_acl "$id" "$family" \
        || { rm -f "${NFT_PROMPT_ACCESS_TMP:-}"; error "访问名单无效"; return 1; }
    acl="$NFT_PROMPT_ACL"
    read -rp "  备注（可留空）: " comment
    comment="${comment//|/-}"
    NFT_EDIT_ID=""
    nft_rule_preflight "$family" "$proto" "$lip" "$ls" "$le" "$tip" "$ts" \
        || { rm -f "${NFT_PROMPT_ACCESS_TMP:-}"; return 1; }
    echo ""
    nft_rule_summary "$id" "$family" "$proto" "$lip" "$ls" "$le" "$ttype" "$thost" "$tip" \
        "$ts" "$te" "$map_mode" "$snat" "$acl" yes "$comment"
    [ "$snat" = preserve ] && warn "保留源 IP 模式要求落地机回程经过本线路机"
    warn "还需在云厂商安全组放行线路机监听端口；Quench 无法自动修改云防火墙"
    ui_read_yes_no confirm "  确认添加？(Y/n，默认Y): " y || return 1
    [ -z "$confirm" ] && confirm=y
    echo "$confirm" | grep -qiE '^y(es)?$' \
        || { rm -f "${NFT_PROMPT_ACCESS_TMP:-}"; warn "已取消"; return; }

    nft_lock_acquire || { rm -f "${NFT_PROMPT_ACCESS_TMP:-}"; return 1; }
    rules_backup=$(quench_mktemp); access_backup=$(quench_mktemp)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    cp "$NFT_RULES_FILE" "$rules_backup" && cp "$NFT_ACCESS_FILE" "$access_backup" \
        || { nft_lock_release; rm -f "${NFT_PROMPT_ACCESS_TMP:-}"; return 1; }
    if ! echo "$id|$family|$proto|$lip|$ls|$le|$ttype|$thost|$tip|$ts|$te|$map_mode|$snat|$acl|yes|$comment" \
        >> "$NFT_RULES_FILE"; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup" "${NFT_PROMPT_ACCESS_TMP:-}"
        return 1
    fi
    if [ -n "${NFT_PROMPT_ACCESS_TMP:-}" ] \
        && ! cat "$NFT_PROMPT_ACCESS_TMP" >> "$NFT_ACCESS_FILE"; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup" "${NFT_PROMPT_ACCESS_TMP:-}"
        return 1
    fi
    rm -f "${NFT_PROMPT_ACCESS_TMP:-}"
    if ! nft_reconcile; then
        nft_restore_snapshot "$rules_backup" "$access_backup"
        nft_lock_release
        rm -f "$rules_backup" "$access_backup"
        error "添加失败，规则、内核参数与防火墙已尝试恢复"
        return 1
    fi
    nft_lock_release
    rm -f "$rules_backup" "$access_backup"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_edit_rule() {
    local RC
    txn_write_begin "编辑转发规则" || return 1
    nft_edit_rule_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_edit_rule_locked() {
    local id rid family proto lip ls le ttype thost tip ts te mode snat acl enabled comment
    local value old_family new_family new_ttype count record rules_backup access_backup confirm
    print_header "修改线路转发规则"
    nft_list_rules || { warn "暂无规则"; return; }
    read -rp "  规则 ID（0 取消）: " id
    [ "$id" != 0 ] && [ -n "$id" ] || return
    nft_find_rule "$id" || { error "未找到规则"; return 1; }
    IFS='|' read -r rid family proto lip ls le ttype thost tip ts te mode snat acl enabled comment <<< "$NFT_FOUND_RULE"
    old_family="$family"
    echo -e "  ${DIM}直接回车保留原值；监听 IP 输入 * 表示全部地址，备注输入 - 表示清空${NC}"

    read -rp "  协议 tcp/udp/both [$proto]: " value
    [ -z "$value" ] || proto="$value"
    [[ "$proto" =~ ^(tcp|udp|both)$ ]] || { error "协议无效"; return 1; }
    read -rp "  监听 IP [${lip:-全部}]: " value
    if [ "$value" = '*' ]; then lip=""; elif [ -n "$value" ]; then lip="$value"; fi
    if [ -n "$lip" ]; then
        new_family=$(nft_ip_family "$lip" 2>/dev/null) || { error "监听 IP 无效"; return 1; }
    else
        read -rp "  协议族 ipv4/ipv6 [$family]: " value
        [ -n "$value" ] && family="$value"
        [[ "$family" =~ ^ipv[46]$ ]] || { error "协议族无效"; return 1; }
        new_family="$family"
    fi
    read -rp "  监听起始端口 [$ls]: " value; [ -z "$value" ] || ls="$value"
    if [ "$mode" = single ]; then
        le="$ls"
    else
        read -rp "  监听结束端口 [$le]: " value; [ -z "$value" ] || le="$value"
    fi
    nft_check_port "$ls" && nft_check_port "$le" && [ "$ls" -le "$le" ] \
        || { error "监听端口范围无效"; return 1; }

    read -rp "  落地机 IP/域名 [$thost]: " value; [ -z "$value" ] || thost="$value"
    new_ttype=$(nft_target_type "$thost")
    [ "$new_ttype" != invalid ] || { error "落地机地址无效"; return 1; }
    if [ "$new_ttype" = domain ]; then
        tip=$(nft_resolve_domain "$thost" "$new_family") || { error "域名没有可用的 $new_family 地址"; return 1; }
    else
        [ "$(nft_ip_family "$thost" 2>/dev/null)" = "$new_family" ] \
            || { error "监听与目标必须使用同一协议族"; return 1; }
        nft_ip_usable_target "$thost" || { error "目标地址不可用于远程转发"; return 1; }
        tip="$thost"
    fi
    if [ "$mode" = range_1_to_1 ]; then
        ts="$ls"; te="$le"
    else
        read -rp "  落地机目标起始端口 [$ts]: " value; [ -z "$value" ] || ts="$value"
        nft_check_port "$ts" || { error "目标端口无效"; return 1; }
        if [ "$mode" = single ]; then
            te="$ts"
        else
            count=$((le - ls + 1))
            [ "$count" -le "$NFT_OFFSET_RANGE_MAX" ] \
                || { error "偏移映射最多 $NFT_OFFSET_RANGE_MAX 个端口"; return 1; }
            te=$((ts + count - 1)); [ "$te" -le 65535 ] || { error "目标结束端口超过 65535"; return 1; }
        fi
    fi
    read -rp "  回程模式 masquerade/preserve [$snat]: " value
    [ -z "$value" ] || snat="$value"
    [[ "$snat" =~ ^(masquerade|preserve)$ ]] || { error "回程模式无效"; return 1; }
    read -rp "  备注 [${comment:-无}]: " value
    if [ "$value" = '-' ]; then comment=""; elif [ -n "$value" ]; then comment="${value//|/-}"; fi

    # 协议族变化后旧名单不再有效，先关闭 ACL，用户可从独立菜单重新设置。
    if [ "$new_family" != "$old_family" ]; then
        family="$new_family"; acl=off
        warn "协议族已变化，原来源访问名单将被清除"
    else
        family="$new_family"
    fi
    ttype="$new_ttype"
    NFT_EDIT_ID="$id"
    [ "$enabled" = no ] || nft_rule_preflight "$family" "$proto" "$lip" "$ls" "$le" "$tip" "$ts" || return 1
    record="$rid|$family|$proto|$lip|$ls|$le|$ttype|$thost|$tip|$ts|$te|$mode|$snat|$acl|$enabled|$comment"
    echo ""; IFS='|' read -r -a fields <<< "$record"; nft_rule_summary "${fields[@]}"
    ui_read_yes_no confirm "  确认修改？(Y/n，默认Y): " y || return 1
    [ -z "$confirm" ] && confirm=y
    echo "$confirm" | grep -qiE '^y(es)?$' || return

    nft_lock_acquire || return 1
    rules_backup=$(quench_mktemp); access_backup=$(quench_mktemp)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    cp "$NFT_RULES_FILE" "$rules_backup" && cp "$NFT_ACCESS_FILE" "$access_backup" \
        || { nft_lock_release; return 1; }
    nft_rule_record_replace "$id" "$record" \
        || { nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release; rm -f "$rules_backup" "$access_backup"; return 1; }
    if [ "$new_family" != "$old_family" ]; then
        nft_replace_access_for_rule "$id" "" \
            || { nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release; rm -f "$rules_backup" "$access_backup"; return 1; }
    fi
    if ! nft_reconcile; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup"; error "修改失败，已尝试恢复"; return 1
    fi
    nft_lock_release; rm -f "$rules_backup" "$access_backup"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_delete_rule() {
    local RC
    txn_write_begin "删除转发规则" || return 1
    nft_delete_rule_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_delete_rule_locked() {
    local id rules_backup access_backup confirm
    print_header "删除线路转发规则"
    nft_list_rules || { warn "暂无规则"; return; }
    read -rp "  规则 ID（0 取消）: " id
    [ "$id" != 0 ] && [ -n "$id" ] || return
    nft_find_rule "$id" || { error "未找到规则"; return 1; }
    echo ""
    IFS='|' read -r -a fields <<< "$NFT_FOUND_RULE"
    nft_rule_summary "${fields[@]}"
    ui_read_yes_no confirm "  确认删除？(y/N，默认N): " n || return 1
    echo "$confirm" | grep -qiE '^y(es)?$' || return
    nft_lock_acquire || return 1
    rules_backup=$(quench_mktemp); access_backup=$(quench_mktemp)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    cp "$NFT_RULES_FILE" "$rules_backup" && cp "$NFT_ACCESS_FILE" "$access_backup" \
        || { nft_lock_release; return 1; }
    if ! awk -F'|' -v id="$id" '$1 != id' "$NFT_RULES_FILE" > "${rules_backup}.new" \
        || ! awk -F'|' -v id="$id" '$1 != id' "$NFT_ACCESS_FILE" > "${access_backup}.new" \
        || ! install -m 600 "${rules_backup}.new" "$NFT_RULES_FILE" \
        || ! install -m 600 "${access_backup}.new" "$NFT_ACCESS_FILE"; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup" "${rules_backup}.new" "${access_backup}.new"
        return 1
    fi
    if ! nft_reconcile; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup" "${rules_backup}.new" "${access_backup}.new"
        error "删除失败，已尝试恢复"
        return 1
    fi
    nft_lock_release
    rm -f "$rules_backup" "$access_backup" "${rules_backup}.new" "${access_backup}.new"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_toggle_rule() {
    local RC
    txn_write_begin "启用/停用转发规则" || return 1
    nft_toggle_rule_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_toggle_rule_locked() {
    local id record rules_backup access_backup rid family proto lip ls le ttype thost tip ts te mode snat acl enabled comment
    print_header "启用 / 停用转发规则"
    nft_list_rules || { warn "暂无规则"; return; }
    read -rp "  规则 ID（0 取消）: " id
    [ "$id" != 0 ] && [ -n "$id" ] || return
    nft_find_rule "$id" || { error "未找到规则"; return 1; }
    IFS='|' read -r rid family proto lip ls le ttype thost tip ts te mode snat acl enabled comment <<< "$NFT_FOUND_RULE"
    [ "$enabled" = yes ] && enabled=no || enabled=yes
    if [ "$enabled" = yes ]; then
        NFT_EDIT_ID="$id"
        nft_rule_preflight "$family" "$proto" "$lip" "$ls" "$le" "$tip" "$ts" || return 1
    fi
    record="$rid|$family|$proto|$lip|$ls|$le|$ttype|$thost|$tip|$ts|$te|$mode|$snat|$acl|$enabled|$comment"
    nft_lock_acquire || return 1
    rules_backup=$(quench_mktemp); access_backup=$(quench_mktemp)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    cp "$NFT_RULES_FILE" "$rules_backup" && cp "$NFT_ACCESS_FILE" "$access_backup" \
        || { nft_lock_release; return 1; }
    nft_rule_record_replace "$id" "$record" \
        || { nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release; rm -f "$rules_backup" "$access_backup"; return 1; }
    if ! nft_reconcile; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup"; return 1
    fi
    nft_lock_release; rm -f "$rules_backup" "$access_backup"
}

nft_replace_access_for_rule() {
    local id="$1" replacement="$2" tmp rc=0
    tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-access-db.XXXXXX") || return 1
    awk -F'|' -v id="$id" '$1 != id' "$NFT_ACCESS_FILE" > "$tmp" || rc=1
    if [ "$rc" -eq 0 ] && [ -n "$replacement" ]; then
        cat "$replacement" >> "$tmp" || rc=1
    fi
    [ "$rc" -ne 0 ] || install -m 600 "$tmp" "$NFT_ACCESS_FILE" || rc=1
    rm -f "$tmp"
    return "$rc"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_edit_access() {
    local RC
    txn_write_begin "编辑转发访问控制" || return 1
    nft_edit_access_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_edit_access_locked() {
    local id rid family proto lip ls le ttype thost tip ts te mode snat acl enabled comment record
    local rules_backup access_backup
    print_header "修改规则访问名单"
    nft_list_rules || { warn "暂无规则"; return; }
    read -rp "  规则 ID（0 取消）: " id
    [ "$id" != 0 ] && [ -n "$id" ] || return
    nft_find_rule "$id" || { error "未找到规则"; return 1; }
    IFS='|' read -r rid family proto lip ls le ttype thost tip ts te mode snat acl enabled comment <<< "$NFT_FOUND_RULE"
    NFT_PROMPT_ACCESS_TMP=""; NFT_PROMPT_ACL=""
    nft_prompt_acl "$id" "$family" \
        || { rm -f "${NFT_PROMPT_ACCESS_TMP:-}"; error "访问名单无效"; return 1; }
    acl="$NFT_PROMPT_ACL"
    record="$rid|$family|$proto|$lip|$ls|$le|$ttype|$thost|$tip|$ts|$te|$mode|$snat|$acl|$enabled|$comment"
    nft_lock_acquire || { rm -f "${NFT_PROMPT_ACCESS_TMP:-}"; return 1; }
    rules_backup=$(quench_mktemp); access_backup=$(quench_mktemp)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    cp "$NFT_RULES_FILE" "$rules_backup" && cp "$NFT_ACCESS_FILE" "$access_backup" \
        || { nft_lock_release; rm -f "$rules_backup" "$access_backup" "${NFT_PROMPT_ACCESS_TMP:-}"; return 1; }
    if ! nft_rule_record_replace "$id" "$record" \
        || ! nft_replace_access_for_rule "$id" "${NFT_PROMPT_ACCESS_TMP:-}"; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup" "${NFT_PROMPT_ACCESS_TMP:-}"
        return 1
    fi
    rm -f "${NFT_PROMPT_ACCESS_TMP:-}"
    if ! nft_reconcile; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup"; return 1
    fi
    nft_lock_release; rm -f "$rules_backup" "$access_backup"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_refresh_domain_targets() {
    local RC
    txn_write_begin "刷新域名目标" || return 1
    nft_refresh_domain_targets_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_refresh_domain_targets_locked() {
    local tmp rules_backup access_backup changed=0 domains=0
    local id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment new_ip
    nft_ensure_state_dir || return 1
    nft_lock_acquire || return 1
    tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-refresh.XXXXXX") || { nft_lock_release; return 1; }
    while IFS='|' read -r id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment; do
        [ -n "$id" ] || continue
        if [ "$ttype" = domain ]; then
            domains=$((domains + 1))
            if new_ip=$(nft_resolve_domain "$thost" "$family"); then
                if [ "$new_ip" != "$tip" ]; then
                    info "[$id] $thost: $tip → $new_ip"
                    tip="$new_ip"; changed=$((changed + 1))
                fi
            else
                warn "[$id] $thost 解析失败，继续使用 $tip"
            fi
        fi
        echo "$id|$family|$proto|$lip|$ls|$le|$ttype|$thost|$tip|$ts|$te|$mode|$snat|$acl|$enabled|$comment" >> "$tmp"
    done < "$NFT_RULES_FILE"
    if [ "$domains" -eq 0 ] || [ "$changed" -eq 0 ]; then
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        [ "$domains" -eq 0 ] && warn "没有域名目标" || info "域名目标没有变化"
        rm -f "$tmp"; nft_lock_release; return 0
    fi
    rules_backup=$(quench_mktemp); access_backup=$(quench_mktemp)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    cp "$NFT_RULES_FILE" "$rules_backup" && cp "$NFT_ACCESS_FILE" "$access_backup" \
        || { rm -f "$tmp" "$rules_backup" "$access_backup"; nft_lock_release; return 1; }
    install -m 600 "$tmp" "$NFT_RULES_FILE" \
        || { rm -f "$tmp" "$rules_backup" "$access_backup"; nft_lock_release; return 1; }
    rm -f "$tmp"
    if ! nft_reconcile; then
        nft_restore_snapshot "$rules_backup" "$access_backup"
        rm -f "$rules_backup" "$access_backup"; nft_lock_release; return 1
    fi
    rm -f "$rules_backup" "$access_backup"; nft_lock_release
}

nft_refresh_interval_valid() {
    local value="$1" number unit seconds
    [[ "$value" =~ ^([0-9]+)(s|m|h)$ ]] || return 1
    number="${BASH_REMATCH[1]}"; unit="${BASH_REMATCH[2]}"
    case "$unit" in s) seconds=$number ;; m) seconds=$((number * 60)) ;; h) seconds=$((number * 3600)) ;; esac
    [ "$seconds" -ge 10 ] && [ "$seconds" -le 86400 ]
}

nft_ensure_runtime_script() {
    [ -x "${LOCAL_SCRIPT:-}" ] && return 0
    local source
    source=$(self_resolve_script_source "$0" 2>/dev/null || true)
    [ -n "$source" ] \
        || { error "请先从脚本管理中将 Quench 安装到本机，再启用定时刷新"; return 1; }
    self_atomic_replace "$source" "$LOCAL_SCRIPT" || return 1
}

nft_refresh_timer_status() {
    systemd_available && systemctl is-active --quiet quench-nft-target-refresh.timer 2>/dev/null \
        && echo active || echo inactive
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_refresh_timer_enable() {
    local RC
    txn_write_begin "启用域名目标刷新" || return 1
    nft_refresh_timer_enable_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_refresh_timer_enable_locked() {
    local interval tmp
    systemd_available || { error "自动刷新当前仅支持 systemd"; return 1; }
    nft_ensure_runtime_script || return 1
    read -rp "  刷新间隔（10s～24h，默认 5m）: " interval
    [ -n "$interval" ] || interval=5m
    nft_refresh_interval_valid "$interval" || { error "间隔格式无效，例如 30s、5m、2h"; return 1; }
    tmp=$(quench_mktemp "${TMPDIR:-/tmp}/quench-nft-refresh-service.XXXXXX") || return 1
    cat > "$tmp" <<EOF
[Unit]
Description=Quench NFT domain target refresh
After=network-online.target

[Service]
Type=oneshot
ExecStart=$LOCAL_SCRIPT --nft-refresh-targets
EOF
    install -m 644 "$tmp" "$NFT_REFRESH_SERVICE_FILE" || { rm -f "$tmp"; return 1; }
    cat > "$tmp" <<EOF
[Unit]
Description=Quench NFT domain target refresh timer

[Timer]
OnBootSec=$interval
OnUnitActiveSec=$interval
AccuracySec=1s
Unit=quench-nft-target-refresh.service

[Install]
WantedBy=timers.target
EOF
    install -m 644 "$tmp" "$NFT_REFRESH_TIMER_FILE" || { rm -f "$tmp"; return 1; }
    rm -f "$tmp"
    systemctl daemon-reload >/dev/null 2>&1
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    systemctl enable --now quench-nft-target-refresh.timer >/dev/null 2>&1 \
        && info "域名目标自动刷新已启用（${interval}）✓" \
        || { error "自动刷新启用失败"; return 1; }
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_refresh_timer_disable() {
    local RC
    txn_write_begin "停用域名目标刷新" || return 1
    nft_refresh_timer_disable_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_refresh_timer_disable_locked() {
    systemd_available && systemctl disable --now quench-nft-target-refresh.timer >/dev/null 2>&1 || true
    rm -f "$NFT_REFRESH_TIMER_FILE" "$NFT_REFRESH_SERVICE_FILE"
    systemd_available && systemctl daemon-reload >/dev/null 2>&1 || true
    info "域名目标自动刷新已关闭"
}

nft_table_present() {
    local family="$1" table
    [ "$family" = ipv6 ] && table="ip6 quench_nft6" || table="ip quench_nft4"
    # shellcheck disable=SC2086 # family and table are fixed internal tokens
    nft list table $table >/dev/null 2>&1
}

nft_diagnostics() {
    local backend count id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment flag route
    print_header "线路转发诊断"
    count=$(nft_rule_count); backend=$(nft_firewall_backend)
    echo -e "  启用规则：${BOLD}$count${NC}    防火墙后端：${BOLD}$backend${NC}"
    echo -e "  IPv4 转发：${BOLD}$(nft_sysctl_get net.ipv4.ip_forward || echo 不可用)${NC}"
    echo -e "  IPv6 转发：${BOLD}$(nft_sysctl_get net.ipv6.conf.all.forwarding || echo 不可用)${NC}"
    for family in ipv4 ipv6; do
        if nft_rules_has_family "$family"; then
            # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
            nft_table_present "$family" && info "$family Quench 规则表已加载" || error "$family Quench 规则表缺失"
        fi
    done
    if systemd_available; then
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        systemctl is-enabled --quiet quench-nft-forward.service 2>/dev/null \
            && info "Quench 独立持久服务已启用" || warn "Quench 持久服务未启用"
    fi
    echo ""
    while IFS='|' read -r id family proto lip ls le ttype thost tip ts te mode snat acl enabled comment; do
        [ "$enabled" = yes ] || continue
        flag=$(nft_family_flag "$family")
        route=$(ip "$flag" route get "$tip" 2>/dev/null | head -1 || true)
        # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
        [ -n "$route" ] && info "[$id] 目标路由存在：$route" || error "[$id] 目标 $tip 没有路由"
        if [ "$proto" != udp ] && nft_tcp_probe "$tip" "$ts"; then
            info "[$id] TCP 目标 ${tip}:${ts} 可连接"
        elif [ "$proto" != udp ]; then
            warn "[$id] TCP 目标 ${tip}:${ts} 当前不可连接"
        fi
        [ "$snat" = preserve ] && warn "[$id] 保留源 IP：请确认落地机回程指向本线路机"
    done < "$NFT_RULES_FILE"
    echo ""
    echo -e "  ${DIM}规则计数器：${NC}"
    nft list table ip quench_nft4 2>/dev/null | grep -E 'quench-forward-[0-9]+|quench-acl-[0-9]+' || true
    nft list table ip6 quench_nft6 2>/dev/null | grep -E 'quench-forward-[0-9]+|quench-acl-[0-9]+' || true
    echo ""
    warn "本模块不提供加密、线路选择或健康切换；链路质量仍由实际路由决定"
    warn "云厂商安全组必须另行放行监听端口"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_reapply() {
    local RC
    txn_write_begin "重新应用转发规则" || return 1
    nft_reapply_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_reapply_locked() {
    nft_install || return 1
    nft_lock_acquire || return 1
    nft_reconcile
    local rc=$?
    nft_lock_release
    return "$rc"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_clear_all_rules() {
    local RC
    txn_write_begin "清空转发规则" || return 1
    nft_clear_all_rules_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_clear_all_rules_locked() {
    local rules_backup access_backup confirm
    warn "这会删除 Quench 管理的全部线路转发规则"
    read -rp "  输入 CLEAR 确认: " confirm
    [ "$confirm" = CLEAR ] || return
    nft_lock_acquire || return 1
    rules_backup=$(quench_mktemp); access_backup=$(quench_mktemp)
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    cp "$NFT_RULES_FILE" "$rules_backup" && cp "$NFT_ACCESS_FILE" "$access_backup" \
        || { nft_lock_release; return 1; }
    if ! : > "$NFT_RULES_FILE" || ! : > "$NFT_ACCESS_FILE"; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup"; return 1
    fi
    if ! nft_reconcile; then
        nft_restore_snapshot "$rules_backup" "$access_backup"; nft_lock_release
        rm -f "$rules_backup" "$access_backup"; return 1
    fi
    nft_lock_release; rm -f "$rules_backup" "$access_backup"
}

nft_remove_services() {
    nft_refresh_timer_disable >/dev/null 2>&1 || true
    if systemd_available; then
        systemctl disable --now quench-nft-forward.service >/dev/null 2>&1 || true
        rm -f "$NFT_SERVICE_FILE"
        systemctl daemon-reload >/dev/null 2>&1 || true
    fi
    if command -v rc-update >/dev/null 2>&1; then
        rc-service quench-nft-forward stop >/dev/null 2>&1 || true
        rc-update del quench-nft-forward default >/dev/null 2>&1 || true
    fi
    rm -f "$NFT_OPENRC_FILE" "$NFT_APPLY_HELPER"
}

# 统一写入入口：本文件写入的路径在回滚快照范围内，未确认的回滚到期会把它覆盖回去。见 txn_write_begin。
nft_uninstall() {
    local RC
    txn_write_begin "卸载端口转发" || return 1
    nft_uninstall_locked
    RC=$?
    txn_write_end
    return "$RC"
}

nft_uninstall_locked() {
    local confirm family table cleanup_failed=0
    print_header "卸载 Quench 线路转发模块"
    warn "只删除 Quench 自己的规则、服务和参数；不会卸载 nftables 或清空其他规则"
    read -rp "  输入 PURGE 确认: " confirm
    [ "$confirm" = PURGE ] || return
    nft_ensure_state_dir || return 1
    nft_lock_acquire || return 1
    : > "$NFT_RULES_FILE"; : > "$NFT_ACCESS_FILE"
    nft_firewall_reconcile || { warn "部分防火墙联动规则未能清理，可修复防火墙后重试卸载"; cleanup_failed=1; }
    nft_sysctl_reconcile || { warn "内核转发参数未完全恢复，可修复 sysctl 后重试卸载"; cleanup_failed=1; }
    while read -r family table; do
        nft delete table "$family" "$table" >/dev/null 2>&1 || true
    done < <(nft_table_names)
    if [ "$cleanup_failed" -ne 0 ]; then
        nft_lock_release
        error "卸载未完成：已停用转发，但保留状态与服务供下次重试"
        return 1
    fi
    nft_remove_services
    rm -f "$NFT_MANAGED_FILE" "$NFT_SYSCTL_FILE"
    nft_lock_release
    rm -rf "$NFT_STATE_DIR" "$NFT_RUNTIME_DIR"
    info "Quench 线路转发模块已卸载；其他 nftables/防火墙规则保持不变 ✓"
}

nft_menu() {
    nft_ensure_state_dir || return 1
    while true; do
        local count backend timer choice
        count=$(nft_rule_count); backend=$(nft_firewall_backend); timer=$(nft_refresh_timer_status)
        print_header "四层端口转发（线路机 → 落地机）"
        echo -e "  启用规则 : ${BOLD}$count${NC}    防火墙联动: ${BOLD}$backend${NC}"
        [ "$timer" = active ] \
            && echo -e "  域名刷新 : ${GREEN}运行中${NC}" \
            || echo -e "  域名刷新 : ${DIM}未启用${NC}"
        echo -e "  ${DIM}DNAT 转发 TCP/UDP；默认 masquerade 保证对称回程${NC}"
        echo -e "  ${DIM}不是 VPN/隧道，不会让整机出站自动经过落地机${NC}"
        if [ -s "$NFT_RULES_FILE" ]; then menu_div; nft_list_rules; fi
        menu_div
        menu_pair "1" "添加单端口转发" "2" "添加端口段转发"
        menu_pair "3" "启用/停用规则" "e" "修改规则参数"
        menu_pair "4" "修改规则访问名单" "5" "删除规则" "" "$YELLOW"
        menu_item "6" "清空全部规则" "$YELLOW"
        echo ""
        menu_group "检查与维护"
        menu_pair "d" "线路转发诊断" "r" "校验并重新应用"
        menu_pair "f" "立即刷新域名目标" "a" "$([ "$timer" = active ] && echo 关闭域名自动刷新 || echo 启用域名自动刷新)"
        menu_item "u" "卸载 Quench 转发模块" "$YELLOW"
        menu_pair "0" "返回主菜单" "00" "退出脚本" "$RED" "$RED"
        echo ""
        read -rp "$(ui_prompt '选择操作: ')" choice
        case "$choice" in
            1) nft_add_rule single ;;
            2) nft_add_rule range ;;
            3) nft_toggle_rule ;;
            e|E) nft_edit_rule ;;
            4) nft_edit_access ;;
            5) nft_delete_rule ;;
            6) nft_clear_all_rules ;;
            d|D) nft_diagnostics ;;
            r|R) nft_reapply ;;
            f|F) nft_refresh_domain_targets ;;
            a|A)
                # 不能写成 `active && disable || enable`：disable 一旦失败就会
                # 掉进 || 去 enable，把刚要关掉的定时器重新打开。
                if [ "$timer" = active ]; then
                    nft_refresh_timer_disable
                else
                    nft_refresh_timer_enable
                fi
                ;;
            u|U) nft_uninstall ;;
            0) return ;;
            00) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项"; sleep 1; continue ;;
        esac
        echo ""; ui_continue
    done
}
# ══════════════════════════════════════════════════════════
#  Quench 主菜单与命令行入口
# ══════════════════════════════════════════════════════════
# ── 后台版本检测 ────────────────────────────────────────
# 只为读一行版本号而下载整份 700KB 脚本太浪费，而且每次启动都做。
# build.sh 会同步生成 vps-quench.manifest.json（几百字节，带 version 字段），
# 改读它即可。拉不到就直接跳过：这只是个提示，真正的更新走 self_update，
# 那条路径仍然锁定 commit 并校验 SHA256。
self_check_update() {
    local REMOTE_VER CUR_VER HINT_DIR HINT_STAGE
    REMOTE_VER=$(curl -fsSL --max-time 5 "$QUENCH_MANIFEST_URL" 2>/dev/null \
        | sed -nE 's/.*"version"[[:space:]]*:[[:space:]]*"(V[0-9]+[.][0-9]+([.][0-9]+)?)".*/\1/p' \
        | head -1)
    [ -z "$REMOTE_VER" ] && return
    CUR_VER=$(sed -nE 's/^APP_VERSION="(V[0-9]+[.][0-9]+([.][0-9]+)?)".*/\1/p' "$0" 2>/dev/null \
        | head -1)
    [ -z "$CUR_VER" ] && return
    if [ "$REMOTE_VER" = "$CUR_VER" ]; then
        rm -f "$QUENCH_UPDATE_HINT_FILE" 2>/dev/null || true
        return
    fi
    HINT_DIR=$(dirname "$QUENCH_UPDATE_HINT_FILE")
    mkdir -p "$HINT_DIR" 2>/dev/null || return
    HINT_STAGE=$(mktemp "$HINT_DIR/.new-version.XXXXXX") || return
    # shellcheck disable=SC2015 # 已逐条确认：|| 分支只在前面的命令失败时清理/兜底
    printf '%s\n' "$REMOTE_VER" > "$HINT_STAGE" && chmod 600 "$HINT_STAGE" \
        && mv "$HINT_STAGE" "$QUENCH_UPDATE_HINT_FILE" || rm -f "$HINT_STAGE"
}

show_cli_help() {
    cat <<'EOF'
Quench CLI — VPS 初始化与管理工具

用法:
  bash vps-quench.sh [命令]

常用命令:
  --help                 显示此帮助
  --version              显示版本号
  --first-run            首次开荒向导
  --user-menu            用户与 SSH 访问管理
  --fail2ban-menu        Fail2ban 管理
  --bbr-menu             网络性能（独立 BBR/FQ / 参数调优 / tc / initcwnd）
  --bbr-calibrate        线路实测与 policer 拐点校准
  --bbr-measure          实测调优向导（测带宽、推导、可选整形、复测）
  --bbr-verify           只验证当前吞吐和重传，不修改参数或队列
  --bbr-reconcile-tc     显式按已保存状态恢复 tc 限速（会修改队列）
  --firewall-menu        防火墙管理
  --dns-menu             DNS 管理与诊断
  --mirror-menu          软件源管理
  --ip-menu              IP 状态与出口管理
  --caddy-menu           Caddy 网站入口管理
  --nft-menu             线路机四层端口转发
  --time-menu            时间、时区与 NTP
  --https-time-sync      手动执行 HTTPS 应急粗校时
  --swap-menu            Swap 管理
  --system-toolbox-menu  安全与诊断
  --system-update-menu   系统与软件更新
  --stun-test            STUN / UDP / NAT 检测
  --hostname-menu        修改系统 hostname
  --docker-menu          Docker 管理
  --software-menu        常用软件管理
  --self-manage-menu     脚本管理
  --config-backup-menu   配置备份
  --config-transfer-menu 配置迁移
  --rollback-center-menu 回滚中心
  --nft-refresh-targets  NFT 域名目标刷新（内部入口）
EOF
}

# 只解析展示字段，不 source/eval 系统文件；不执行其中的 shell 内容。
quench_os_label() {
    local OS_FILE="${1:-/etc/os-release}" DEBIAN_FILE="${2:-/etc/debian_version}"
    local FALLBACK_FILE="${3:-/usr/lib/os-release}"
    [ -r "$OS_FILE" ] || OS_FILE="$FALLBACK_FILE"
    [ -r "$OS_FILE" ] || OS_FILE=/dev/null
    [ -r "$DEBIAN_FILE" ] || DEBIAN_FILE=/dev/null
    LC_ALL=C awk '
        function value(s, q, i, c, out) {
            sub(/^[^=]*=/, "", s)
            sub(/^[ \t]+/, "", s); sub(/[ \t\r]+$/, "", s)
            q = substr(s, 1, 1)
            if ((q == "\"" || q == sprintf("%c", 39)) && substr(s, length(s), 1) == q) {
                s = substr(s, 2, length(s) - 2)
                if (q == "\"") {
                    out = ""
                    for (i = 1; i <= length(s); i++) {
                        c = substr(s, i, 1)
                        if (c == "\\" && substr(s, i + 1, 1) ~ /^[\\"$`]$/) c = substr(s, ++i, 1)
                        out = out c
                    }
                    s = out
                }
            }
            gsub(/[[:cntrl:]]/, "", s)
            return s
        }
        FILENAME == ARGV[1] {
            if ($0 ~ /^(ID|NAME|PRETTY_NAME|VERSION_ID|VERSION_CODENAME)=/) {
                key = $0; sub(/=.*/, "", key); os[key] = value($0)
            }
            next
        }
        FNR == 1 { point = $0; sub(/\r$/, "", point) }
        END {
            label = os["PRETTY_NAME"]
            if (label == "") {
                label = os["NAME"]
                if (label == "") label = "未知发行版"
                if (os["VERSION_ID"] != "") label = label " " os["VERSION_ID"]
                if (os["VERSION_CODENAME"] != "") label = label " (" os["VERSION_CODENAME"] ")"
            }
            # Ubuntu 等衍生系统也可能有 debian_version，不能据此改成 Debian。
            # testing/sid 标记或不同主版本的小版本不能冒充当前发行版版本。
            split(point, parts, ".")
            if (os["ID"] == "debian" && os["VERSION_ID"] ~ /^[0-9]+$/ &&
                point ~ /^[0-9]+([.][0-9]+)*$/ && parts[1] == os["VERSION_ID"]) {
                name = os["NAME"]; if (name == "") name = "Debian GNU/Linux"
                label = name " " point
                if (os["VERSION_CODENAME"] != "") label = label " (" os["VERSION_CODENAME"] ")"
            }
            print label
        }
    ' "$OS_FILE" "$DEBIAN_FILE"
}

quench_system_overview() {
    local OS_LABEL ARCH KERNEL
    OS_LABEL=$(quench_os_label)
    ARCH=$(uname -m 2>/dev/null) || ARCH=""
    KERNEL=$(uname -r 2>/dev/null) || KERNEL=""
    # printf 不把发行版名称中的反斜线解释成终端控制符。
    printf '  %s系统%s  %s · %s\n' "$DIM" "$NC" "${OS_LABEL:-未知发行版}" "${ARCH:-未知架构}"
    printf '  %s内核%s  %s\n' "$DIM" "$NC" "${KERNEL:-未知}"
}

main_menu() {
    while true; do
        # 每轮在父 shell 里读一次真实状态；本轮内的多次 get_config（都是命令
        # 替换、跑在子 shell 里）继承这份已装载的缓存，不再各自 fork sshd -T。
        sshd_effective_reload
        local CUR_PORT CUR_PWD CUR_PUBKEY USER_TOTAL ADMIN_TOTAL
        CUR_PORT=$(get_config "Port")
        CUR_PWD=$(get_config "PasswordAuthentication")
        CUR_PUBKEY=$(get_config "PubkeyAuthentication")
        USER_TOTAL=$(user_count)
        ADMIN_TOTAL=$(user_admin_count)
        local F2B_STAT; F2B_STAT=$(f2b_status)

        safe_clear
        echo ""
        quench_art_banner
        echo ""
        box_top
        app_header_line
        echo -e "  ${DIM}SSH · BBR · DNS · Caddy · Firewall · NFT · Docker${NC}"
        box_sep
        # 收集状态数据
        local FW_TYPE FW_STAT FW_STATE
        FW_TYPE=$(fw_detect)
        if [ "$FW_TYPE" = "none" ]; then
            FW_STAT="未安装"; FW_STATE="unknown"
        elif [ "$FW_TYPE" = "conflict" ]; then
            FW_STAT="UFW / firewalld 冲突"; FW_STATE="warning"
        elif [ "$(fw_running "$FW_TYPE")" = "active" ]; then
            FW_STAT="${FW_TYPE} 运行中"; FW_STATE="active"
        else
            FW_STAT="${FW_TYPE} 已停止"; FW_STATE="inactive"
        fi
        local BBR_CC; BBR_CC=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "未知")
        # 状态页是只读的：只报告运行值与保存值是否一致，不再悄悄改回保存值。
        local TC_MISMATCH=""
        if [ -s "$TC_STATE_FILE" ] && ! bbr_tc_saved_matches_runtime 2>/dev/null; then
            TC_MISMATCH=" · 与保存值不一致"
        fi
        local TC_RATE TC_DEV TC_BIN
        TC_DEV=$(default_iface)
        TC_BIN=$(command -v tc 2>/dev/null || echo /sbin/tc)
        TC_RATE=$(bbr_tc_rate_display "$TC_DEV" "$TC_BIN")
        [ "$TC_RATE" = "未设置" ] && TC_RATE="无限速"
        local CADDY_ST; CADDY_ST=$(caddy_status)
        local CADDY_LABEL
        case "$CADDY_ST" in
            running)       CADDY_LABEL="运行中" ;;
            stopped)       CADDY_LABEL="已停止" ;;
            unmanaged)     CADDY_LABEL="外部进程" ;;
            not_installed) CADDY_LABEL="未安装" ;;
        esac
        local DOCKER_ST DOCKER_LABEL DOCKER_STATE
        DOCKER_ST=$(docker_status)
        case "$DOCKER_ST" in
            running) DOCKER_LABEL="运行中"; DOCKER_STATE="active" ;;
            stopped) DOCKER_LABEL="已停止"; DOCKER_STATE="inactive" ;;
            *) DOCKER_LABEL="未安装"; DOCKER_STATE="unknown" ;;
        esac
        local SYS_TIME SYS_TZ
        SYS_TIME=$(date '+%Y-%m-%d %H:%M:%S')
        SYS_TZ=$(ts_current_timezone)

        # 状态仪表盘
        local AUTH_LABEL AUTH_STATE CADDY_STATE BBR_STATE F2B_LABEL F2B_STATE
        if [ "$CUR_PWD" = "no" ] && [ "$CUR_PUBKEY" = "yes" ]; then AUTH_LABEL="仅密钥"; AUTH_STATE="active"
        elif [ "$CUR_PWD" = "yes" ]; then AUTH_LABEL="允许密码"; AUTH_STATE="warning"
        else AUTH_LABEL="未确认"; AUTH_STATE="unknown"; fi
        [ "$CADDY_ST" = "running" ] && CADDY_STATE="active" || CADDY_STATE="$CADDY_ST"
        if [ -n "$TC_MISMATCH" ]; then BBR_STATE="warning"
        elif [ "$BBR_CC" = "bbr" ]; then BBR_STATE="active"
        else BBR_STATE="unknown"; fi
        case "$F2B_STAT" in
            running) F2B_LABEL="运行中"; F2B_STATE="active" ;;
            stopped) F2B_LABEL="已停止"; F2B_STATE="inactive" ;;
            *) F2B_LABEL="未安装"; F2B_STATE="unknown" ;;
        esac

        menu_group "系统概览"
        quench_system_overview
        status_pair "用户" "$USER_TOTAL · 管理员 $ADMIN_TOTAL" "active" "SSH" "${CUR_PORT:-22} · $AUTH_LABEL" "$AUTH_STATE"
        status_pair "BBR" "$BBR_CC · ${TC_RATE}${TC_MISMATCH}" "$BBR_STATE" "Fail2ban" "$F2B_LABEL" "$F2B_STATE"
        status_pair "防火墙" "$FW_STAT" "$FW_STATE" "Caddy" "$CADDY_LABEL" "$CADDY_STATE"
        status_pair "Docker" "$DOCKER_LABEL" "$DOCKER_STATE" "时间" "$SYS_TIME" "active"
        ui_hint "时区 $SYS_TZ"
        # 更新提示
        if [ -f "$QUENCH_UPDATE_HINT_FILE" ]; then
            local NEW_VER; NEW_VER=$(cat "$QUENCH_UPDATE_HINT_FILE" 2>/dev/null)
            [ -n "$NEW_VER" ] && echo -e "  ${YELLOW}${BOLD}! 新版本 ${NEW_VER} 可用${NC}  ${DIM}输入 m 后选择 2 更新${NC}"
        fi
        box_sep
        menu_group "初始化与诊断"
        menu_pair "w" "首次开荒向导" "h" "安全与诊断" "$GREEN" "$CYAN"
        echo ""
        menu_group "安全与网络"
        menu_pair "1" "用户管理" "2" "Fail2ban 管理"
        menu_pair "3" "网络性能调优" "4" "防火墙管理"
        menu_item "5" "DNS 管理"
        echo ""
        menu_group "系统与服务"
        menu_pair "6" "软件源管理" "7" "IP 状态与出口"
        menu_pair "8" "Caddy 网站入口" "n" "线路机端口转发"
        menu_pair "t" "时间与 NTP" "s" "Swap 管理"
        menu_pair "a" "常用软件管理" "d" "Docker 管理"
        menu_pair "u" "系统与软件更新" "m" "脚本管理"
        echo ""
        menu_item "0" "退出脚本" "$RED"
        box_bot
        echo ""
        read -rp "$(ui_prompt '选择功能 [0-8 / w / h / n / t / s / a / d / u / m]: ')" CHOICE
        audit_action "主菜单选择 $CHOICE" INFO

        case "$CHOICE" in
            1) user_management_menu ;;
            2) fail2ban_menu ;;
            3) bbr_menu ;;
            4) firewall_menu ;;
            5) dns_menu ;;
            6) mirror_menu ;;
            7) ip_config_menu ;;
            8) caddy_menu ;;
            w|W) first_run_wizard ;;
            n|N) nft_menu ;;
            t|T) timesync_menu ;;
            s|S) swap_menu ;;
            h|H) system_toolbox_menu ;;
            a|A) software_menu ;;
            d|D) docker_menu ;;
            m|M) self_manage_menu ;;
            u|U) system_update_manager ;;
            0) safe_clear; echo -e "${GREEN}已退出。${NC}"; exit 0 ;;
            *) warn "无效选项，请重新输入。"; sleep 1 ;;
        esac
        continue
    done
}

quench_main() {
case "${1:-}" in
    --help|-h|help|--version|-v) : ;;
    *)
        if [ "$EUID" -ne 0 ]; then
            quench_elevate "$@"
            return $?
        fi
        ;;
esac

# 安装兜底清理：Ctrl+C / kill 时删掉登记过的临时文件。
# 放在 CLI 分发之前，命令行入口同样受保护。
quench_install_signal_traps

# CLI 处理：菜单入口
case "${1:-}" in
    --help|-h|help)
        show_cli_help
        exit 0
        ;;
    --first-run)
        first_run_wizard
        exit $?
        ;;
    --user-menu)
        user_management_menu
        exit $?
        ;;
    --fail2ban-menu)
        fail2ban_menu
        exit $?
        ;;
    --bbr-menu)
        bbr_menu
        exit $?
        ;;
    --bbr-calibrate)
        bbr_menu_calibration
        exit $?
        ;;
    --bbr-measure)
        bbr_measure_menu tune
        exit $?
        ;;
    --bbr-verify)
        bbr_measure_menu verify
        exit $?
        ;;
    --bbr-reconcile-tc)
        bbr_tc_reconcile_saved
        exit $?
        ;;
    --firewall-menu)
        firewall_menu
        exit $?
        ;;
    --dns-menu)
        dns_menu
        exit $?
        ;;
    --nft-refresh-targets)
        nft_refresh_domain_targets
        exit $?
        ;;
    --mirror-menu)
        mirror_menu
        exit $?
        ;;
    --ip-menu)
        ip_config_menu
        exit $?
        ;;
    --caddy-menu)
        caddy_menu
        exit $?
        ;;
    --nft-menu)
        nft_menu
        exit $?
        ;;
    --time-menu)
        timesync_menu
        exit $?
        ;;
    --https-time-sync)
        ts_sync_https
        exit $?
        ;;
    --swap-menu)
        swap_menu
        exit $?
        ;;
    --system-toolbox-menu)
        system_toolbox_menu
        exit $?
        ;;
    --system-update-menu)
        system_update_manager
        exit $?
        ;;
    --system-update-resume)
        [ "$#" -eq 2 ] || { error "内部升级会话入口需要一个操作参数"; exit 2; }
        system_update_resume "$2"
        exit $?
        ;;
    --stun-test)
        stun_nat_quick
        exit $?
        ;;
    --hostname-menu)
        system_hostname_apply
        exit $?
        ;;
    --docker-menu)
        docker_menu
        exit $?
        ;;
    --software-menu)
        software_menu
        exit $?
        ;;
    --self-manage-menu)
        self_manage_menu
        exit $?
        ;;
    --config-backup-menu)
        config_backup_menu
        exit $?
        ;;
    --config-transfer-menu)
        config_transfer_menu
        exit $?
        ;;
    --rollback-center-menu)
        rollback_center_menu
        exit $?
        ;;
    --version|-v)
        printf 'Quench %s\n' "$APP_VERSION"
        exit 0
        ;;
    '')
        ;;
    *)
        # 没有兜底分支时，拼错的参数会静默掉进交互菜单：
        # 脚本化或 cron 调用会卡在 read 上，而不是报错退出。
        printf 'Quench: 未知参数 %s\n' "$1" >&2
        printf "用 '--help' 查看可用命令。\n" >&2
        exit 2
        ;;
esac

self_check_first_run
# 终端 resize 后让宽度缓存失效，否则布局会停在旧宽度上。
trap ui_invalidate_dimensions WINCH
# 后台检测新版本（不阻塞主菜单）
self_check_update &
main_menu
}

# Test mode only loads functions. Keep startup at EOF so a privilege error does
# not close a still-downloading process substitution in the middle of the file.
if [ "${QUENCH_TEST_MODE:-0}" = "1" ]; then
    # shellcheck disable=SC2317 # exit fallback is used when executed, not sourced
    return 0 2>/dev/null || exit 0
fi
quench_main "$@"
