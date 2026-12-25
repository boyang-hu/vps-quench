# Quench — VPS 初始化与管理工具 V0.1.22

> 首次开荒 · 用户与 SSH · Fail2ban · Firewall · BBR/FQ · DNS · Caddy 网站入口 · 系统与服务管理

Quench 面向自行维护 Linux VPS 的用户，把首次初始化、安全接管、网络调优和日常运维集中到一个可审计的 Bash 工具中。它支持 Debian、Ubuntu、CentOS、Alpine 与 OpenWrt，并提供单文件在线运行和带校验的离线安装包。

项目优先保证远程管理通道可恢复：用户、SSH、防火墙、Fail2ban 和关键网络配置尽量采用“备份 → 校验 → 应用 → 健康检查 → 必要时回滚”的流程；已有配置会先识别边界，再决定保留、接管或提示人工处理。

### 设计原则

- **先保证可登录，再做加固：** 禁用 root 或密码登录前，必须确认可接管的非 root 管理员、公钥和 sudo 能力。
- **以系统现状为准：** 首次开荒向导可重复运行，完成状态来自实时检查，不依赖一次性标记。
- **性能参数可解释：** BBR、FQ、tc、缓冲和内核参数按机器资源、链路和场景选择，并提供状态检查与恢复入口。
- **变更可追踪：** 关键操作写入审计日志，配置支持备份、迁移、延迟回滚和脚本版本回退。

> **运行依赖：** 脚本需 **bash** 运行（使用了数组 / `[[ ]]` / here-string 等特性）。Debian/Ubuntu/CentOS 默认自带；**Alpine 需 `apk add bash`，OpenWrt 需 `opkg install bash`**。脚本头部带解释器守卫：非 bash 环境会自动尝试切到 bash，缺失时给出清晰安装提示而非报一堆语法错。

---

## 快速开始

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/boyang-hu/vps-quench/refs/heads/main/vps-quench.sh)
```

从普通管理员账号的交互终端启动时，Quench 会自动调用 `sudo`，需要认证时由 sudo 提示输入当前账号密码；已有免密 sudo 授权则直接继续。程序以 root 权限运行并保留原登录账号身份，不修改 sudo 授权、root 密码或 SSH 登录策略。root 启动、`--help` 和 `--version` 不触发提权。

本地脚本直接重新执行；通过上述 `/dev/fd` 在线入口启动时，待脚本完整加载后下载锁定到仓库提交且通过 SHA256/语法校验的私有副本，再交给 sudo，避免提示执行已经失效的 `sudo bash /dev/fd/63`。副本版本变化时单独确认，退出后清理临时文件。下载/校验失败、账号无 sudo 权限或无交互终端时停止并给出提示；没有 sudo 的系统请使用 root 控制台或先 `su -`。不支持用 `curl | bash` 的非交互输入自动提权，请使用上面的进程替换入口。

### 离线安装包

适合不能访问 GitHub 的中国内地 VPS。先在一台可以访问 GitHub 的电脑或跳板机下载：

```bash
curl -fLO https://github.com/boyang-hu/vps-quench/releases/download/v0.1.22/quench-offline-V0.1.22.tar.gz
curl -fLO https://github.com/boyang-hu/vps-quench/releases/download/v0.1.22/quench-offline-V0.1.22.tar.gz.sha256
sha256sum -c quench-offline-V0.1.22.tar.gz.sha256
```

再通过 `scp`、SFTP 或 WinSCP 将两个文件传到 VPS。Linux/macOS 示例：

```bash
scp quench-offline-V0.1.22.tar.gz* root@你的VPS地址:/root/
```

登录 VPS 后离线安装：

```bash
cd /root
sha256sum -c quench-offline-V0.1.22.tar.gz.sha256
tar -xzf quench-offline-V0.1.22.tar.gz
cd quench-offline-V0.1.22
bash install.sh
v
```

安装阶段不会访问网络。安装包包含完整脚本、内部 SHA256 和独立安装器；不会覆盖其他程序已经占用的 `v` / `V` 命令。安装第三方软件和自更新等功能仍需要相应网络连接。

开发者也可以从仓库源码自行构建同样的安装包：

```bash
./build-offline-package.sh
```

## 命令行合集

所有入口都可以直接从 GitHub 调用，也可以在安装到本地后用 `v --命令` 调用。

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/boyang-hu/vps-quench/refs/heads/main/vps-quench.sh) --help
```

| 命令 | 功能 |
|------|------|
| `--first-run` | 首次开荒向导 |
| `--user-menu` | 用户与 SSH 访问管理 |
| `--fail2ban-menu` | Fail2ban 管理 |
| `--bbr-menu` | 网络性能调优（BBR / tc / initcwnd） |
| `--bbr-calibrate` | 直接进入线路实测与 policer 拐点校准 |
| `--bbr-measure` | 一键调优：完整参数、实测扫描、自动整形、验证 |
| `--bbr-verify` | 只测当前单流/多流吞吐与重传，不修改配置或队列 |
| `--firewall-menu` | 防火墙管理 |
| `--dns-menu` | DNS 管理与诊断 |
| `--mirror-menu` | 软件源管理 |
| `--ip-menu` | IP 状态与出口管理 |
| `--caddy-menu` | Caddy 网站入口管理 |
| `--nft-menu` | 线路机四层端口转发 |
| `--time-menu` | 时间、时区与 NTP 诊断修复 |
| `--https-time-sync` | 手动执行 HTTPS 应急粗校时 |
| `--swap-menu` | Swap 管理 |
| `--system-toolbox-menu` | 安全与诊断 |
| `--system-update-menu` | 系统与软件更新中心 |
| `--stun-test` | STUN、多端口 UDP 与 NAT 类型检测 |
| `--hostname-menu` | 修改系统 hostname |
| `--docker-menu` | Docker 管理 |
| `--software-menu` | 常用软件管理 |
| `--self-manage-menu` | 脚本管理 |
| `--config-backup-menu` | 配置备份 |
| `--config-transfer-menu` | 配置迁移 |
| `--rollback-center-menu` | 回滚中心 |
| `--nft-refresh-targets` | NFT 域名目标刷新内部入口 |

**安装到本地后用快捷键 `v` / `V` 呼出：**

进入脚本 → `m) 脚本管理` → `1) 安装脚本 + 设置快捷键`

之后任意终端输入 `v` 即可启动。快捷键基于 `/usr/local/bin/` 软链接，不会污染 alias，与其他脚本（如 `volss`）完全隔离。

---

## 主界面

```
 ██████╗ ██╗   ██╗███████╗███╗   ██╗ ██████╗██╗  ██╗
██╔═══██╗██║   ██║██╔════╝████╗  ██║██╔════╝██║  ██║
██║   ██║██║   ██║█████╗  ██╔██╗ ██║██║     ███████║
██║▄▄ ██║██║   ██║██╔══╝  ██║╚██╗██║██║     ██╔══██║
╚██████╔╝╚██████╔╝███████╗██║ ╚████║╚██████╗██║  ██║
 ╚══▀▀═╝  ╚═════╝ ╚══════╝╚═╝  ╚═══╝ ╚═════╝╚═╝  ╚═╝

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  VPS INIT/MANAGEMENT TOOLS  ·  V0.1.22  ·  Boyang
────────────────────────────────────────────────────────────────
  SSH · BBR · DNS · Caddy · Firewall · NFT · Docker

  ◆ 系统概览
  系统  Debian GNU/Linux 13.0 (trixie) · x86_64
  内核  6.12.38+deb13-amd64
  ● 用户  2 · 管理员 1       ● SSH  22 · 仅密钥
  ● BBR  bbr · 无限速        ● Fail2ban  运行中
  ● 防火墙  ufw active       ● Caddy  运行中
  ● Docker  运行中           ● 时间  2026-09-01 16:30:00

  ◆ 初始化与诊断
    w  首次开荒向导           h  安全与诊断

  ◆ 安全与网络
    1  用户管理                2  Fail2ban 管理
    3  网络性能调优             4  防火墙管理
    5  DNS 管理

  ◆ 系统与服务
    6  软件源管理              7  IP 状态与出口
    8  Caddy 网站入口          n  线路机端口转发
    t  时间与 NTP              s  Swap 管理
    a  常用软件管理             d  Docker 管理
    u  系统与软件更新           m  脚本管理
    0  退出脚本
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

系统概览中的发行版、版本、代号、架构与运行内核均读取本机信息，上图仅为示例。Debian 在主版本一致时补充 `/etc/debian_version` 的小版本；其他发行版使用 `os-release` 中的名称与版本。内核显示 `uname -r` 的实际运行版本，不是尚未重启启用的新内核；发行版版本号也不代表所有软件包都已更新。

---

## 功能详解

### w. 首次开荒向导

面向新 VPS 的可重复运行配置向导。所有完成状态都根据当前系统实时检查，不依赖一次性的完成标记；中途退出后可重新进入继续处理未完成项目。

推荐流程为：环境、DNS 与时间预检 → 配置备份 → 系统与软件更新 → 用户与 SSH 安全接管 → 防火墙与 Fail2ban → SSH 基础加固 → 自动安全更新 → 内核网络安全基线 → 网络性能方案选择 → 最终安全体检。

软件更新步骤也可从开荒菜单 `u` 单独进入，与更新中心共用预检、事务锁、计划预览和日志。Debian 12/13 默认先刷新索引，再执行不删包的当前版本更新（`apt-get --no-remove --with-new-pkgs upgrade`）；选 `2` 使用完整依赖更新（`apt-get dist-upgrade`，相当于 `apt full-upgrade`），可能移除软件包，必须核对计划。两者选择其一，不重复执行，不改软件源或升级 Debian 大版本，不自动重启；输入 `0` 可跳过。DNF/YUM/APK 使用各自的当前系统更新，其他系统明确提示跳过。

精简 Debian 镜像缺少 `python3` 时，流程内会提示补齐软件源检查依赖，安装完成后继续原操作，无需退出向导。引导安装使用当前 Debian 代号的官方签名仓库和独立临时索引，只安装 Python 及必要依赖，不改写原有软件源；原软件源的完整检查仍在整机更新前执行。取消、安装失败或计划涉及删除/升级系统关键包时不会启动所选更新。

开荒的软件更新直接在当前交互终端执行，不要求安装或进入 tmux/screen，也不会切换会话；更新完成后继续后续开荒，更新失败则停止并提示处理。缺少 Python 时仍在流程内补齐。执行期间请保持终端连接；配置备份不是软件包升级的回滚快照。独立更新中心和 Debian 大版本升级向导仍保留 tmux/screen 会话保护。

性能步骤提供三个选择，首次开荒菜单的 `8` 也进入同一入口：

1. **实测调优（推荐）**：进入完整一键向导，填写或实测带宽，自动完成完整参数、拐点扫描、整形和验证；也可选择不整形或指定速率，开始联网测速前需确认。
2. **仅启用 BBR＋FQ**：保留基础模式，不测速、不调其他参数、不新增限速。
3. **暂时跳过（回车默认）**：不执行性能操作，直接继续最终体检。

性能步骤完成后会停留显示结果，按 Enter 后才进入最终体检；明确跳过性能设置时不额外停顿。即使 BBR 已经启用，也不会自动略过性能方案选择。防断联回滚尚未确认时会阻止进入性能步骤；性能操作失败后仍执行最终体检，但明确报告未完成，不把失败当成开荒成功。

- DNS 正常时只报告结果并保留云厂商或现有解析配置；只有解析失败时才提供进入 DNS 管理修复的入口。
- 预检会显示时区、活动 NTP 后端和同步状态；未同步时给出警告，但不会在向导中擅自切换时间服务，修复统一从时间模块执行。
- SSH 基线设置 `PubkeyAuthentication yes`、`PermitEmptyPasswords no`、`MaxAuthTries 4`、`LoginGraceTime 30` 和 `X11Forwarding no`，不会单独关闭 root 或密码登录。
- Debian / Ubuntu 自动安全更新明确关闭自动重启，并验证 APT timer 已启用。
- 内核网络安全基线与 BBR 性能配置分文件管理，只写入当前内核支持的 redirect、source route、SYN cookies 和 ICMP 安全参数。
- 每一步均可单独执行或跳过；SSH、防火墙和网络变更继续使用配置备份、写后验证与防断联回滚。

### 1. 用户与 SSH 访问管理

| 功能 | 说明 |
|------|------|
| 查看用户与权限 | 列出 root 与可登录用户，显示 UID、管理员权限、密码锁定和公钥数量 |
| 创建用户 | 创建普通用户或 sudo/wheel 管理员，并安装用户公钥；管理员会询问是否免密 sudo（默认 Y） |
| 修改用户名（`r`） | Debian 12/13 分阶段改名向导；保留 UID/GID、密码、组成员及公钥，可迁移标准家目录和同名私有组；提供临时维护账号与清理入口 |
| 管理 sudo 权限 | 跨发行版管理 sudo/wheel；禁止移除当前用户、最后一个管理员或最后一个可接管管理员 |
| 免密 sudo | 为指定非 root 管理员单独开启或关闭 `NOPASSWD`，写入前经 `visudo` 校验并执行 `sudo -n` 验证；不会开放 root SSH |
| 修改/锁定密码 | 调用系统 `passwd` 修改、锁定或解锁账户，保护当前登录身份 |
| 管理用户公钥 | 先选择用户，再查看、添加、删除或生成密钥；自动修复 `.ssh` 属主与权限；仅在关闭密码登录且该用户是最后一个可接管管理员时，禁止删除其最后一把公钥（仍有多把时可逐把删到剩一把） |
| 删除用户 | 禁止删除 root、当前登录用户、系统账户和最后一个可用管理员；家目录单独确认 |
| SSH 登录策略 | 推荐“仅密钥 + 禁止 root SSH”；关闭密码前必须验证非 root 公钥管理员和 `sudo -v` |
| 修改 SSH 端口 | 新旧端口并行监听；验证 UFW/firewalld 生效规则，自动接管并验证 Fail2ban `sshd` jail；完成与回滚均为可恢复事务 |
| SSH 状态与检查 | 显示 sshd 最终生效参数、监听端口、管理员接管能力和未完成迁移 |
| 推荐安全向导 | 创建管理员（默认免密 sudo，可选登录密码）→ 添加公钥 → 异地验证 → 可选迁移端口 → 禁止 root 与密码登录 |

公钥路径按用户家目录解析。已有 DSA 公钥可以查看和删除，但新增公钥只接受 Ed25519、RSA、ECDSA 与 FIDO 类型；默认推荐 Ed25519。

> 禁止 root 或密码登录前，脚本要求至少存在一个“非 root、具有管理员权限、已有 SSH 公钥”的用户，并要求从另一个终端完成密钥登录和 `sudo -v` 验证。

**管理员创建时的免密与密码策略：** 创建 sudo/wheel 管理员会先询问是否开启免密 sudo（默认 Y，提示“免密后私钥泄露即等于 root”）；选 Y 才写入该用户的 `NOPASSWD`，选 N 保持组规则并要求输入自己的 sudo 密码。登录密码作为独立的 VNC/控制台应急通道单独询问：账号已有可用密码则保留；没有密码时，免密 sudo 下默认询问是否设置（默认 Y），选 N 会明确警告；普通 sudo 下则强制设置，不能跳过。这样创建完成后要么是“公钥 + 免密 sudo”，要么是“带密码的普通 sudo”，不会出现无法提权的管理员。


**已有管理员改名：** 主菜单 `1 → r`。这是面向新机器、本地普通登录账户的受控迁移，不是全盘用户名替换；仅支持 Debian 12/13，需要 Python 3、shadow-utils、sudo 和 OpenSSH 工具，不修改 root 或系统账户。

- 已有独立 root/其他管理员维护会话：选 `1` 改名。目标用户必须退出全部 SSH、tmux、screen 会话且无残留进程，不能只在原用户会话里 `sudo -i`；脚本不强杀进程。
- 厂商只提供一个管理员：选 `2` 准备 `quench-maint-*` 临时账号，粘贴公钥。临时账号无密码、具有免密 sudo（等同完整 root 权限），3 天后到期但**不会自动删除**，不会开放 root SSH/密码认证。新开窗口测试临时账号登录和 `sudo -n true`，退出原用户会话，再运行 `sudo v → 1 → r → 1` 改名。
- 用新用户名重新登录，验证 sudo 后，从这个账号执行 `sudo v → 1 → r → 3`。确认后删除本向导创建的临时账号、独占组、家目录（含公钥）、邮箱及专属 sudo 授权。发现活跃进程、挂载点、身份变化、配置引用或家目录外的 UID/GID 遗留文件时停止，**不会按 UID 全盘删除**；遗留文件检查覆盖支持的本地文件系统及 tmpfs，不保证扫描远程挂载或 ACL。原账号 UID 不变；删除的临时 UID 不会因审计日志而永久占用。

改名前预览；`/home/旧名` 可选择迁移到 `/home/新名`（同文件系统 rename，不跟随家目录符号链接或移动挂载点）；共享组不改名。同名私有组改名但 GID 不变。简单的按用户全权限 sudo 规则、Quench 免密 sudo 文件、cloud-init `default_user.name`、`subuid/subgid` 的用户名分配会一起迁移，标准 `/var/mail` 下归属正确的空邮箱可同步改名。自定义 sudo include/复杂授权、SSH Match/用户组限制/非标准公钥来源、用户 crontab/非空或自定义邮箱/linger、已扫描服务或 cloud-init 自定义用户列表中的旧用户名引用，需要先人工处理。不会修改发行版名或软件源 URL；cloud-init 中明确的 argv 格式 LVM 扩容命令（如 `- [ lvextend, -l, +100%FREE, /dev/debian/root ]`）保持原样，设备路径中的卷组名不当成账号名。额外参数、shell 命令及其他用户名引用仍需人工核对；也不能保证发现应用数据库、远程配置、ACL 或任意自定义脚本中的所有引用，已部署业务的机器必须先人工核对。

改名向导要求被改名账号事先具备有效 SSH 公钥；文件缺失、为空或校验失败时，提示目标账号、路径及“用户管理 → 5 管理用户公钥”入口。添加自己的公钥并验证该账号登录后，退出它的全部会话，再从独立维护账号执行改名。向导不会自动复制 root/临时维护账号的公钥，也不会为此开启密码登录。

**已禁用的 cloud-init 实例缓存（V0.1.22）：** 改名时，若 `/etc/cloud/cloud-init.disabled` 是权限安全、归 root 所有的普通文件，且 `cloud-init status --long` 确认已禁用（若有 `boot_status_code`，须为 `disabled-by-marker-file`），向导会原样保留 `/var/lib/cloud/instance/` 下的 `user-data.txt` 和 `vendor-data.txt`，包括其中的密码策略。发现旧用户名时只显示文件名和引用行数。请先核对厂商初始化脚本和业务配置，输入 `y` 确认保留缓存（默认取消），再按提示输入完整改名确认语。执行前再次核对禁用状态、实例路径与内容。标记不安全、状态冲突或无法核实时停止。此例外不适用于 `/etc/cloud`、sudo、SSH、systemd 等配置。以后若重新启用 cloud-init 或重建实例，应先核对缓存与服务商原始模板中的旧用户名。

正常启用时，cloud-init 的 `chpasswd.users[].name` 密码策略引用也可同步迁移：使用 YAML 结构解析，只替换目标账号的名字，密码、`type`、`expire`、其他用户、注释及排版保持原样，不运行 `chpasswd` 或重新执行 cloud-init。此项需要 `python3-yaml`（cloud-init 环境通常已有）；缺少时在修改账号前停止并提示。重复字段/账号、目标名冲突、锚点/别名和不支持的结构仍需人工核对，报错不输出密码内容。允许标准的 `/var/lib/cloud/instance → instances/<实例ID>` 目录链接，在预览中记录真实目标，确认或恢复期间目标/内容变化时停止；其他符号链接不自动接管。本机缓存修改不会更新供应商原始模板或 seed，重新初始化/重建前仍需同步核对。顶层 `users:` 创建账号列表不在这项密码策略迁移范围内。

执行时暂时设置账户过期以阻止新的 PAM 登录，结束后恢复原过期策略；失败尝试逆向恢复并核对，不会整份覆盖 passwd/shadow 数据库。记录和敏感备份位于仅 root 可访问的 `/var/lib/quench/user-rename`；恢复未确认/进程被强杀时保留现场并阻止新的改名，在菜单 `4` 查看、`5` 从独立维护会话尝试恢复。没有计时自动回滚，不替代供应商快照与救援控制台；请保留独立维护连接，直至新账号验证成功。临时账号用于迁移而非运行业务，日志和审计记录会保留。

---

### 2. Fail2ban 管理

自动封禁 SSH 暴力破解 IP。安装时自动检测 backend 和 sshd 真实监听端口，支持 `python3-systemd` / `rsyslog` / `auto` 多种方式。SSH 基础参数与 1Panel 共用 `/etc/fail2ban/jail.local` 的 `[sshd]` 段；合并时保留其他 jail、白名单及已有策略，不整份覆盖配置文件。

| 功能 | 说明 |
|------|------|
| 查看封禁 IP | 当前所有被封禁的 IP |
| 手动解封 | 立即解封指定 IP |
| 实时日志 | 彩色显示（UTF-8 兼容） |
| SSH 防护参数 | bantime / findtime / maxretry / 实际 SSH 端口 |
| 同步 / 迁移 1Panel 共享配置 | 菜单 `p`：备份并迁移旧 Quench drop-in，同步当前 SSH 端口，验证合并配置与运行中的 jail/action |
| 编辑配置 | 编辑共享 `jail.local`；先验证，语法、配置覆盖或重启失败时尝试恢复，恢复未确认则保留备份并报错 |
| 安装 / 修复 / 更新 | 新配置默认 `mode = aggressive`、递增封禁至 1 周；已有设置合并保留 |
| 安全卸载 | 保留共享配置和高级参数，不删除用户或面板的 jail |

**已部署机器迁移：** 使用更新后的脚本进入「Fail2ban 管理 → `p` 同步 / 迁移 1Panel 共享配置」，确认后刷新 1Panel。旧 `/etc/fail2ban/jail.d/zz-vps-quench.local` 会先备份再迁移移除；若其他高优先级 `.local` 文件覆盖基础参数，脚本拒绝自动接管并提示人工合并。备份位于 `/var/lib/quench/fail2ban/quench-config.*`；若存在 `pending` 标记，须先核对其指向的备份与服务状态，不要直接删除标记重试。

这是 Fail2ban 配置读取位置的兼容处理，不改变 SSH 配置存储方式，也不修改 1Panel 程序。针对 1Panel v2.2.5 的前缀解析行为，`bantime.increment` 等高级参数放在独立的 `jail.d/90-quench-sshd.local`，避免面板把它们当作普通封禁时长编辑。使用 systemd backend 时从 journal 取日志，面板日志路径字段留空。

修改 SSH 端口时仍保留新旧端口的 Fail2ban 保护；1Panel v2.2.5 的单整数端口框无法表达双端口列表，须完成 SSH 迁移、关闭旧端口后再刷新显示。不要同时在 Quench 与 1Panel 中编辑配置；迁移成功不代表已验证真实封禁效果，首次部署仍应检查 jail 日志及防火墙状态。

**快速预设：**

| 预设 | bantime | findtime | maxretry |
|------|---------|----------|----------|
| 严格 | 1 天 | 10 分钟 | 3 |
| 标准 | 1 小时 | 10 分钟 | 5 |
| 宽松 | 30 分钟 | 5 分钟 | 10 |
| 永久 | 永久 | 10 分钟 | 3 |

---

### 3. 网络性能调优

推荐使用一键调优。填写带宽、对端和用途后，按完整方案自动完成基础参数、路径检查、拐点扫描、整形与验证。只需要 BBR＋FQ 时仍可单独启用：

| 入口 | 修改范围 |
|------|----------|
| `b` 只启用 BBR＋FQ | 只设置拥塞算法与默认 FQ，检查实际队列；保留已有缓冲和限速，不创建带宽上限 |
| `1` 一键调优（推荐） | 完整 TCP 参数、初始窗口、实测扫描、按结果自动处理整形、最终验证 |
| `v` 只验证性能 | 现有配置下各测 10 秒单流和四流，不修改参数或队列 |
| `2 / 3 / p` 手填计算、手动配置、场景预设 | 保留高级独立入口，不执行一键方案；不选择 BBR、不修改 FQ、不恢复 tc 速率 |
| `4` tc 出口整形 | 独立设置/取消限速；线路校准复用一键向导的扫描引擎，不改 TCP 参数或初始窗口 |
| `e` 参数演练 | 手填带宽、业务 RTT 和用途，展示候选 sysctl 与当前运行值的差异；不测速、不写入、不安装依赖 |
| `c` sysctl 配置来源与冲突 | 只读扫描同名文件优先级和参数重复定义，列出文件/行号、值与当前运行值 |

参数演练复用现有实测向导的参数生成公式，只预览 sysctl 部分，不代表 BBR/FQ、初始窗口或 tc 整形计划。输入的带宽和 RTT 是假设值，演练不执行网络测量或自动应用。冲突检查需要已有 Python 3，覆盖 Quench 网络调优管理的参数，按 `/etc`、`/run`、`/usr/local/lib`、`/usr/lib`、`/lib` 下的 `sysctl.d` 同名文件优先级及文件名字典序分析，识别 `/dev/null` 屏蔽，并单列 procps `--system` 最后读取的 `/etc/sysctl.conf`。通配/排除规则仅列候选，无法完整读取时明确提示不完整；报告不保证其他启动服务、容器或手工命令不会随后改写运行值，不执行 `sysctl --system`。

**一键调优流程（`1`）：**

1. **三个主要输入：** 带宽可填 `400M`、`600M`、`1G` 等，回车自动测量；`0` 表示自动测带宽但不整形，`m` 可直接指定最终整形速率。对端支持 IP、域名、`host:port`、`[IPv6]:port`，回车筛选公共节点。用途选代理/加速、大文件/备份或网站/API/混合。双栈机器额外选择 IPv4/IPv6；只有一条协议族默认路由时自动选用。
2. **选点与带宽：** 18 个公共候选并行解析和测延迟，按 RTT 排序；短 TCP 检查每批 4 路，随后用 3 秒 iperf3 单流确认协议可用。近端不可用时自动尝试远端，延迟未知的放最后。自有对端失败可直接重新输入，不必退出向导。手填带宽跳过自动估计；留空时在临时不限速 FQ 下测 10 秒四流，取首个有效接收吞吐并按 1/10/50Mbps 档距取整。
3. **基础参数：** 启用内核已有的 BBR＋FQ；无 BBR 时提示并使用 cubic，不安装内核。按带宽、固定的 **150ms 业务 RTT 估计值** 和用途生成完整配置。带宽 >100Mbps 时对测速出口对应的默认路由设置 `initcwnd=32`、`initrwnd=32` 并持久化；≤100Mbps 撤销 Quench 管理的窗口设置。没有对应主表默认路由时跳过窗口并提示。
4. **路径与扫描：** 先按带宽的 40% 跑 8 秒双流，提示路径丢包或对端过慢；再做 12 秒单流不限速探测。异常低速补两次取最佳整组结果，≥2.5Gbps 的可疑单流补 8 流确认。需要扫描时先冷却 15 秒，再按接收吞吐与重传推导区间，约 10 档粗扫，档间等待 3 秒。重传跳变要求超过 0.1% 和五倍本底（阈值封顶 1%），三次至少两次确认；补低速控制点识别路径底噪，再细扫收窄拐点。
5. **整形与验证：** 有可靠拐点时，按标称/估计带宽档位留出 1/2/5/10/15/25/40Mbps 余量并自动应用 HTB＋FQ。确认没有拐点时撤销旧 Quench 整形；测不准、扫描越界或超过 10Gbps 扫描上限时保留旧整形。最终各测 10 秒单流和四流，报告实际吞吐、当前整形与估算重传比例。手动指定速率或选择不整形会跳过路径检查和扫描。

正式测量每份样本最多 3 轮，每轮尝试同一 IP 的公共服务端口，轮间等待 8 秒；路径检查为 2 轮、间隔 5 秒。自有节点仅重试指定端口。连接超时、节点忙和缺失汇总均可重试；路由变化、日志写入失败等本地故障会停止。必须取得 sender 和 receiver 汇总，不用发送吞吐冒充实际送达量。

**参数方案：**

| 参数组 | 一键方案 |
|------|----------|
| TCP 最大收发缓冲 | `2 × BDP + 2MiB`，物理内存 `1/32` 封顶，最低 4MiB、最高 256MiB |
| TCP 默认缓冲 | 代理 1MiB，网站/混合 2MiB，大文件按 BDP 限定在 1–8MiB |
| TCP 总内存 | 按 4KiB 页换算，低水位/压力/上限为 RAM 的 `1/16`、`1/8`、`1/4`，最低 4096/8192/16384 页 |
| 队列与连接 | `netdev_max_backlog=16384`、`netdev_budget=600`、`optmem_max=65536`、`somaxconn=8192`、`tcp_max_syn_backlog=8192` |
| TCP 行为 | window scaling、自动收窗、SACK/DSACK、timestamps、syncookies 开启；`tcp_adv_win_scale=1`、`tcp_fastopen=3`、`tcp_mtu_probing=1` |
| 其他 | `tcp_tw_reuse=1`、`tcp_fin_timeout=15`、`tcp_keepalive_time=600`、`tcp_no_metrics_save=0`、`tcp_slow_start_after_idle=0`、端口范围 1024–65535、`min_free_kbytes=32768`、`file-max=1000000` |
| HTB / FQ | 4ms 线速数据量的 burst/cburst（最低 32768 字节），quantum=1514，FQ limit=40960、flow_limit=8192，并设置 maxrate |

旧内核不支持的可选 sysctl 会注明跳过；关键缓冲写入失败或成功写入后回读不一致会回滚本次参数操作。调优不打开路由转发，不主动设置 `tcp_notsent_lowat` 或 `tcp_reordering`。旧 Quench 曾设置过 notsent 时，仅在原始基线存在时恢复；否则明确提示保留。高级预设已有的转发/conntrack/UDP 配置继续独立保留，因此已有机器的所有系统参数不一定与一台干净系统相同。

**Swap 建议：** 调优结束后，物理内存 ≤1GiB 且无活动 Swap 时，提供 1–20GiB 的可选创建入口，默认 2GiB，输入 `0` 跳过。创建成功后设置 `swappiness=10`，使用 Quench 自有 Swap 模块并保留至少 512MiB 磁盘空间；不删除第三方 Swap。Swap 缓解内存压力，不保证网络提速。

**结果报告：** 实测调优、独立校准和性能验证结束后会显示汇总，包括完成状态、最后阶段、测速对端、单流/四流吞吐与估算重传比例、扫描结论，以及当前拥塞算法、缓冲区、实际队列和整形状态。失败或跳过验证时明确标记未完成/无有效样本，不把参数带宽基准当作测速结果；报告同时保存为本轮目录的 `summary.txt`。交互菜单按 Enter 后返回，开荒推荐流程按 Enter 后继续；等待确认时已释放调优锁。

**记录与恢复：** 每轮保存到 `/var/lib/quench/performance/run-*`：`connections.log` 记录连接原因和原始 iperf3 输出，`samples.tsv` 保存有效样本、时长、IP 和端口；另有参数建议、前后快照、路由快照、扫描结果与退出状态。选点失败也保留报告。参数可通过 `7` 恢复时间戳备份；tc 由 `4` 管理，初始窗口由 `5` 管理。部分阶段失败时明确报告已完成部分，不把整个向导宣称为成功。

**测量边界：** 这里只测 TCP 出向吞吐，不测试 UDP/QUIC，也不承诺跨境提速。公共节点的负载、路径和容量会影响结果，自有近端高带宽节点更便于复测。开始前展示流量预估并确认；自动估计超过 50GiB，或扫描推算显著超出已同意的流量时再确认，拒绝后跳过后续扫描和验证。没有 iperf3 时可仅按手填带宽应用基础参数。外部 CAKE/HTB/FQ 限速和不可恢复的队列会阻止调优；`v` 可在这些队列上只测性能。

Quench 的服务、文件和恢复机制统一使用自己的命名。初始窗口通过 systemd/OpenRC/SysV 在开机时恢复；不安装 PPP 或 networkd dispatcher 钩子。默认 FQ 由 sysctl 持久化，网络管理器仍可能覆盖接口队列，重启或重新拨号后可运行诊断核对。

**高级场景预设（`p`，不测速）：** 保留旧的内存分档供手动选择，不能视为实测最优。

| 内存 | 推荐 |
|------|------|
| < 768 MB | `latency` 低延迟 |
| < 4 GB | `balanced` 均衡 |
| ≥ 4 GB | `throughput` 高吞吐 |

**通用预设：**

| 预设 | 缓冲区 | 适用 |
|------|--------|------|
| `latency` | 16-32 MB（按内存动态） | SSH / 游戏 / 远程桌面 |
| `balanced` 通用建站 / 混合服务 | 16-64 MB（按内存动态） | 网站 / API / 日常综合 |
| `throughput` | 32-256 MB（按内存动态） | 万兆 / 跨洋 |

**代理与线路场景：** `relay`（中转机）、`landing`（跨境落地）和 `line_landing`（低延迟线路落地）；只有用户确认路由/NAT 用途时才开启内核转发与 conntrack 调优。

**建站怎么选：** 普通网站、博客、API 或 1Panel 部署的混合服务，进入主菜单 `3` → `1 实测调优向导`，用途选 `3 网站 / API / 混合服务`（内部标识仍为 `mixed`）。不测速时选 `3` → `p 场景预设` → `1 通用建站 / 混合服务`（`balanced`）；手动配置中的用途 `4` 也标为通用建站，但仍是自行选择缓冲的独立入口。以少量大文件传输为主时可选实测用途 `2`，或手动选择 `throughput` 高吞吐预设。建站无需硬套中转/落地预设，也不因建站额外开启路由/NAT；Docker 等已有转发需求保持独立管理。一键向导默认用途为代理/多连接。

**手填 BDP 计算（`2`，不测速）：** 按 `2 × BDP + 2 MiB` 精确计算缓冲需求并对齐到 64 KiB，不再向固定档位取整；代理/低延迟场景按物理内存的 `1/32`、通用/大流场景按 `1/16` 控制单 socket 自动扩展上限，并统一设置 256 MiB 绝对上限。
- 内存：512MB / 1G / 2G / 4G / 8G / 16G+
- 延迟：100ms 以内 / 100-200ms / 200ms 以上 / 自定义目标 RTT（1-2000ms）
- 带宽：100M / 200M / 500M / 1G / 2G / 5G / 10G / 自定义

**手动配置（两步式：选用途 → 选缓冲）：** 12 / 16 / 20 / **32** / 40 / 64 / 128 / 256 / 512 / 1024 MB 共 10 档（新增 32MB 为 1G 跨境甜点区）

**安全保护：**
- 自动配置与智能预设按用途使用 `1/32` 或 `1/16` 内存预算，并设 256 MiB 绝对上限；手动配置超过场景预算时二次确认
- 自动配置误选高内存档位时按实际物理内存计算，例如 512MB 机器选择 16GB 仍按 512MB 限制
- 高级旧预设每连接初始/默认缓冲维持接收 4KB/128KB、发送 4KB/16KB；实测方案的 TCP 默认缓冲按用途设置为 1MiB / 2MiB / BDP（1–8MiB）（低内存大文件用途需留意内核实际支持的范围）
- 完整一键方案包含上表中的总内存、连接及系统容量参数；高级旧预设不自动加入这些参数
- 无 sysctl 写入权限（无特权容器）自动检测并提示
- 基础模式检测内核 BBR 支持；参数调优和 tc 整形不要求先启用 BBR
- 首次调优保存运行参数基线，每次应用保存运行快照；参数应用失败时恢复该次快照，扫描退出时恢复测试前队列
- 切换预设时检测上一场景遗留的转发/conntrack 参数，并恢复到首次调优前基线（`ip_forward` 单独警告）
- NFT 与 BBR 双向识别对方持有的 `ip_forward` / IPv6 RA 参数：切换性能预设或删除最后一条转发规则时，不会复位另一模块仍在使用的转发能力
- 中转/落地场景默认不修改内核转发；仅在用户确认路由/NAT 用途后启用，并同时设置默认与当前出口 `accept_ra=2`
- TCP 参数本身不包含 `vm.swappiness`；一键向导末尾的可选 Swap 步骤调用独立 Swap 模块设置为 10
- 逐行 `sysctl -w` 应用；基础模式要求 BBR 和默认 FQ 均写入且回读一致，否则回滚 sysctl。实际队列应用另行核验，失败时明确说明已保存的参数与未完成的队列操作，不报告整套成功
- 高级场景预设的容量参数只会抬高到目标值，不会压低首次调优前已有的更高值；出站端口范围会取原范围与目标范围的并集

**其他功能：**
- 独立线路校准与一键向导共用同一套 12 秒扫描、低速复核、粗细扫及结果判定；只管理整形，不修改 TCP 参数和初始窗口。
- `NO_KNEE` 会移除旧 Quench 整形；`INCONCLUSIVE` / `OUT_OF_RANGE` / `ABOVE_CAP` 保留。结果保存在 `/var/lib/quench/tc-calibration.state`。
- 手动整形仍支持选择 100M / 200M / 300M / 400M / 500M / 600M / 800M / 1G / 2G / 2.5G / 5G / 10G 或自定义带宽，再选择 95% / 97% / 99%；也可直接填写最终速率。支持 `400`、`600M`、`1.5G`、`2.5G`，按十进制 `1G = 1000M` 换算
- tc 使用 `htb` 聚合整形 + `fq` 叶子，burst 按约 4ms 线速数据量计算；写入和持久化重载后会统一换算 bit/Kbit/Mbit/Gbit/Tbit 并回读核对真实 HTB rate。可查看 `tc -s` qdisc/class 统计
- 线路校准只临时接管可恢复的内核默认 qdisc 或已有 Quench 规则；检测到外部 CAKE/HTB、自定义 mq 叶子等 QoS 时拒绝测试。手动整形同样默认拒绝覆盖外部 QoS，输入精确确认词后才可接管或删除，操作前诊断快照保存到 `/var/lib/quench/tc-backups/`
- tc 限速状态保存在 `/var/lib/quench/tc-fq.state`，由其独立服务在开机时应用。更新脚本、开启 BBR/FQ、应用参数及进入菜单都不再恢复保存的速率；运行规则丢失后，在「tc 出口整形 → `6`」确认恢复。若默认网卡名称变化，不会静默迁移
- 取消 Quench 限速不改 TCP 拥塞算法；默认 FQ 策略仍启用时，移除本工具的 HTB 后恢复并核验不限速 FQ。外部队列默认不删除，取消失败保留状态文件，便于检查与重试
- initcwnd（10 / 50 / 100 / 自定义）可分别应用到 IPv4、IPv6 或双栈；默认不修改 initrwnd，高级选项可单独设置；支持恢复内核默认及 systemd/OpenRC/SysV 持久化
- 诊断同时显示新接口默认 qdisc 与当前网卡实际 root qdisc、`tc -s` 统计、TCP 重传及 UDP 缓冲错误计数
- 支持按时间戳备份/还原 sysctl，也可一键恢复首次调优前基线并清理本工具的 tc/initcwnd 持久化

**代理专项参数：**
- 通用核心只提高内核实际支持的 UDP 接收保障 `udp_rmem_min`；不再写入 Linux 中无效的 `udp_wmem_min`
- 场景预设（中转/落地）额外含扩大出站端口范围、`tcp_max_tw_buckets`、`fs.file-max`，防高并发端口/fd 耗尽
- 用户确认启用内核转发后写入 conntrack 参数，`nf_conntrack_max` 按 512MB / 1GB / 2GB / 4GB 内存分档，且不低于首次基线
- 应用场景预设后自动检测代理 service 的 `LimitNOFILE`，偏低时询问写入 drop-in

**写入位置：** `/etc/sysctl.d/99-quench-bbr.conf`（基础设置与可选调优分范围合并，不污染主配置）；tc 独立使用状态文件、助手和持久化服务。

---

### 4. 防火墙管理

自动检测 **ufw**（Debian/Ubuntu）和 **firewalld**（CentOS/Rocky）。两者冲突时不会擅自选择后端。

| 功能 | 说明 |
|------|------|
| 开启 / 关闭 | 一键切换 |
| 查看规则 | 列出所有规则 |
| 添加 / 删除端口 | 支持端口段，按编号循环删除 |
| 拉黑 / 放行 IP | 校验 IPv4/IPv6/CIDR；可仅放行 SSH、指定端口或全部服务 |
| 快速放行 Web | 显式确认后放行 SSH + 80 + 443 |
| 安装 / 修复 | UFW 明确拒绝默认入站，按所选模式放行 SSH；80/443 默认不开放 |
| SSH 防火墙模式 | 默认 `LIMIT` 连接限速；安装或计划安装 1Panel 时可选面板兼容 `ALLOW`；支持已部署机器迁移 |
| 安全卸载 | 默认保留配置，不 flush iptables/nftables；完全清理需输入 `PURGE` |

**安全保护：** UFW 会在启用前放行当前 SSH 端口；firewalld 会用 `firewall-offline-cmd` 在首次启动前写入 SSH 永久规则。所有可能影响连接的操作保留 180 秒自动回滚，并提醒检查云安全组和 Docker 端口绕过。

**1Panel 兼容：** UFW 安装 / 修复和首次开荒的防火墙步骤会提供 SSH 模式选择。计划安装 1Panel 时选「面板兼容」；已部署机器可进入「防火墙管理 → UFW → p：SSH 防火墙模式 / 1Panel 兼容迁移」。Quench 会原地把当前 SSH 端口的宽泛 `LIMIT` 改为 `ALLOW`，核对 UFW 启用的 IPv4/IPv6 规则，并保存选择到 `/etc/quench/ssh-firewall-mode`。修改 SSH 端口、修复 UFW 和快速放行 Web 时都会沿用；模式文件与 UFW 配置一同备份、回滚。

迁移后请保持旧连接，新开 SSH 连接验证并确认取消自动回滚，再到 1Panel 防火墙页面重新「同步」并刷新。新版 1Panel 不能完整接管 UFW `LIMIT`，可能把实际规则和面板期望记录分开显示并导致同步失败。兼容模式不修改 1Panel 数据库，也不关闭 Fail2ban 或改变 SSH 认证策略，但会取消 UFW 的 SSH 连接频率限制；Fail2ban 按认证失败封禁，与这层限制并不等价。切回 `LIMIT` 可能再次遇到面板同步冲突。

---

### 5. DNS 管理与诊断

Quench 不假定更换公共 DNS 一定更快。模块会识别系统真正使用的 DNS 后端，显示有效上游，并在写入前按当前 IPv4/IPv6 路由逐台直连测试候选服务器；无法完成查询的地址会从本次配置排除。若系统没有 `dig` 或 `nslookup`，会明确提示跳过逐台预检，再依靠写入后的后端状态与系统解析测试把关。

| 选项 | IPv4 | IPv6 |
|------|------|------|
| Cloudflare | 1.1.1.1 / 1.0.0.1 | 2606:4700:4700::1111 |
| Google | 8.8.8.8 / 8.8.4.4 | 2001:4860:4860::8888 |
| 跨运营商冗余 | CF + Google | 双栈 |
| 阿里云 | 223.5.5.5 / 223.6.6.6 | 2400:3200::1 |
| 腾讯 DNSPod | 119.29.29.29 | — |
| 114 DNS | 114.114.114.114 / 114.114.115.115 | — |
| 自定义地址 | 支持一个或多个 IPv4 | 支持一个或多个 IPv6 |

- **后端感知：** 支持 NetworkManager、systemd-resolved、resolvconf 和静态 `/etc/resolv.conf`；未知程序管理的符号链接会被拒绝覆盖。
- **精确作用域：** NetworkManager 只修改默认路由所在的活动连接，不批量污染 VPN、Docker 或其他活动连接；切换为纯 IPv4 时会清除 Quench 设置中的 IPv6 DNS 残留。
- **确保接管：** systemd-resolved 使用全局 `~.` 路由域；NetworkManager 设置 DNS 优先级与 `~.` 路由域，避免 DHCP DNS 与目标上游并用。
- **两阶段验证：** 写入前验证候选 DNS 的直连查询；写入后同时核对后端报告的有效上游以及系统对 `github.com`、`example.com` 的解析。
- **事务回滚：** 应用失败会立即恢复；应用成功后仍保留 180 秒确认窗口。回滚会恢复旧配置、删除本次新建的 drop-in，并保留原有 `/etc/resolv.conf` immutable 属性。

---

### 6. 软件源管理

| 系统 | 支持的主仓库 |
|------|-------------|
| Ubuntu | 阿里 / 腾讯 / 清华 / 中科大 / 官方；自动区分 x86 `ubuntu` 与 ARM 等架构的 `ubuntu-ports` |
| Debian | 阿里 / 腾讯 / 清华 / 中科大 / 官方 |
| Rocky / AlmaLinux | 阿里；支持 8/9/10，并可恢复切换前的完整仓库状态 |
| CentOS Stream | 阿里 / 清华；支持 9/10，已结束维护且镜像不完整的 Stream 8 会被拒绝 |

- 显示发行版、版本、代号、架构、APT 配置格式和当前启用仓库；未知代号、架构或仓库路径不会猜测写入。
- 同时识别传统 `.list` 与 Deb822 `.sources`，只改当前发行版的系统仓库，保留文件格式、组件、`Signed-By` 和 Docker/Caddy 等第三方仓库。
- security 套件默认使用发行版官方安全源，避免镜像同步延迟；只有经过风险确认后，才在本次菜单会话中随主仓库切换。
- 写入前检查 `InRelease` 或 `repomd.xml`；APT 使用全新临时索引、严格错误模式及失败索引检查来验证全部仓库与签名，DNF 会先隔离验证 Quench 仓库再禁用原核心仓库。
- 每次修改和恢复都会先建立完整快照；失败立即恢复。菜单中的“恢复上一次配置”可以在切换与恢复结果之间安全撤销。
- RHEL 订阅仓库、未知 EL 版本以及 Alpine/OpenWrt 厂商定制 feeds 不会被自动替换。

---

### 7. IP 状态与出口管理

| 功能 | 说明 |
|------|------|
| 状态与公网出口 | 分别显示 IPv4/IPv6 全局地址、默认路由、内核选出的源地址、公网出口和策略路由复杂度 |
| 双栈目标优先 IPv4 | 仅在 glibc 系统写入完整 RFC 3484/6724 风格 precedence 表，并提高 IPv4-mapped 项；不关闭 IPv6、不改变默认路由 |
| 恢复系统默认地址选择 | 只移除 Quench 管理的 `/etc/gai.conf` 区块，保留用户配置；检测到外部 precedence 表时拒绝覆盖 |
| 高级：禁用内核 IPv6 | 写入 Quench 独立 sysctl 文件，并立即作用于当前和未来接口；这不是性能优化 |
| 高级：启用内核 IPv6 | 只移除 Quench 的禁用文件；若其他 sysctl 配置仍在禁用 IPv6，则列出冲突并拒绝覆盖 |
| 高级：临时多 IP 出口 | 在同一默认网卡的多个稳定 IPv4 或 IPv6 地址之间切换 main 表默认路由的首选源地址 |

IPv4 优先功能面向仍需保留双栈、但希望多数使用 glibc `getaddrinfo()` 的新连接先尝试 IPv4 的场景。应用自行实现 DNS 解析或 Happy Eyeballs 时不一定遵循 `/etc/gai.conf`；该设置也不会影响现有连接。

内核 IPv6 开关属于高级故障规避入口，不进入首次开荒向导。变更前会保存 Quench 持久化文件以及 `all`、`default` 和每个现有接口的原始 `disable_ipv6` 值；写入失败或 180 秒内未确认时按接口精确恢复。重新启用内核 IPv6 不保证服务商会分配公网地址，脚本会等待并报告 SLAAC/DHCPv6 结果。

临时多 IP 出口只修改运行时 main 表默认路由，不重写 Netplan、NetworkManager、systemd-networkd 或发行版网络配置。脚本会拒绝自定义策略路由、多默认路由、ECMP 和网卡不一致的环境；变更会保留原路由的全部属性，随后核对内核选源及绑定地址的 HTTPS 公网出口。验证失败时立即恢复，直接恢复失败则继续执行独立回滚脚本；网络服务更新配置或 VPS 重启后，临时选择可能恢复为系统配置。

---

### 8. Caddy 网站入口管理

这是面向自维护 VPS 的轻量 Web 入口层：负责域名接入、自动 HTTPS、反向代理、静态文件、永久重定向和连接已有 PHP-FPM。它适合与 Docker 应用或本地服务配合使用，但不试图复制宝塔、1Panel 的数据库、PHP 扩展、文件管理、应用备份和图形界面。

| 功能 | 说明 |
|------|------|
| 安装 / 安全更新 | 优先使用系统或 Caddy 官方软件包；通用回退从官方 Release 解析明确版本并按发布清单校验 SHA-512（兼容 SHA-256），同时建立持久服务用户、数据目录和 systemd 服务 |
| 查看所有站点 | 同时读取主 Caddyfile 与 `sites.d`，区分总站点数和 Quench 托管站点数 |
| 添加反向代理 | 将公网域名或 HTTP IP 入口转发到本机/内网 HTTP(S) 后端，添加前探测后端连通性 |
| 添加静态网站 | 只接受 `/var/www` 或 `/srv` 下的安全路径，验证 Caddy 服务用户可读取目录 |
| 添加永久重定向 | 保留请求路径与查询参数，目标地址经过严格格式校验 |
| 接入 PHP-FPM | 连接现有 Unix socket 或 TCP 网关并检查可用性；不会自动安装 PHP、扩展或数据库 |
| 删除托管站点 | 只删除带 Quench 标记的独立站点文件；保留网站目录、应用数据、证书缓存和历史日志 |
| 入口诊断与证书状态 | 检查完整配置、服务、80/443 监听、DNS、本机/公网响应以及已落盘证书到期时间 |
| 访问与服务日志 | 每个托管站点使用独立 JSON 访问日志，按大小和保留期轮转，并可查看 systemd 服务日志 |
| 高级编辑与备份 | 主配置编辑后检查 import 边界、验证完整配置并应用；配置可进入 Quench 统一备份与恢复流程 |

引导式站点分别写入 `/etc/caddy/sites.d/*.caddy`，主 `/etc/caddy/Caddyfile` 只增加一个带边界标记的 import。已有手写站点保持原样；Quench 不会用文本行号去删除外部配置。每次新增、删除或高级编辑都执行“暂存 → Caddy 官方适配器验证 → 原子替换 → reload/start → 本机入口检查”，任一步失败都会恢复原文件；本次新增的防火墙端口和空网站目录也会随失败回退。

地址策略刻意保持明确：普通域名默认启用 HTTPS，`example.com:8443` 会生成为显式自定义 HTTPS 入口；公网 IPv4/IPv6 引导入口只提供 HTTP。为同时支持自动证书与 HTTP/3，标准 HTTPS 需要本机和云安全组放行 `80/tcp`、`443/tcp`、`443/udp`，自定义 HTTPS 则需要 `80/tcp` 以及自定义端口的 TCP/UDP。没有 UDP 时客户端仍可回退到 HTTP/2。脚本可以联动已启用的 UFW/firewalld，但不会修改云厂商安全组；域名还必须正确解析或由 CDN/NAT 转发到本机。

Caddy 在加载域名配置后就会申请并持续续期证书，不依赖第一次访问触发。卸载入口默认保留 `/etc/caddy`、`/var/lib/caddy` 和 `/var/log/caddy`，避免误删配置、证书与历史日志。

---

### n. 四层端口转发（线路机 → 落地机）

这个模块面向“客户端连接线路机公网端口，再由线路机送往落地机服务”的场景。它使用内核 nftables 对 TCP/UDP 做 DNAT，默认通过 scoped masquerade 保证回程仍经过线路机；不会解析 TLS 或其他应用层内容，转发开销远低于再启动一个用户态代理。

```text
客户端 → 线路机 IP:监听端口 → DNAT/SNAT → 落地机 IP:服务端口
```

这里的“透传”是四层 NAT，不是 VPN 或整机默认路由：它不会自动让线路机自己的全部出站流量经过落地机，也不会提供加密、线路选择、负载均衡或目标健康切换。默认 masquerade 下，落地机看到的客户端地址是线路机；选择“保留客户端 IP”时，落地机必须通过静态路由、策略路由或隧道把客户端网段的回程交还线路机，否则连接会因为非对称路由失败。

| 能力 | 行为 |
|------|------|
| 协议选择 | 每条规则独立选择 TCP、UDP 或两者，不再无条件开放两个协议 |
| 端口映射 | 单端口、端口段 1:1、最多 4096 个端口的偏移映射 |
| 地址范围 | IPv4/IPv6 分族管理；可监听全部地址或指定本机 IP，不做隐式 NAT64 |
| 目标地址 | 接受固定 IP 或域名；域名可立即刷新或由 systemd timer 每 10 秒至 24 小时重解析 |
| 回程模式 | 默认 scoped masquerade；高级模式可保留原始客户端地址 |
| 来源控制 | 每条规则独立关闭、设置白名单或黑名单，支持 IP/CIDR |
| 生命周期 | 规则可启停、修改、删除、重新应用，并显示路由、目标端口、服务和规则计数器诊断 |

安全和共存边界：

- Quench 只维护 `quench_nft4` / `quench_nft6` 表；应用时先运行 `nft -c`，再以单个 netlink batch 替换自己的表，不执行 `flush ruleset`。
- masquerade 只匹配带 Quench conntrack 标记的连接，不会再对 Docker、firewalld 或用户其他 DNAT 连接执行全局 SNAT。
- 检测到活动 UFW 时写入带网卡、目标和端口约束的 `ufw route` 规则；检测到 firewalld 时使用其 rich `forward-port` 接口。新增规则先写入，旧规则后删除；失败会尝试恢复数据库、内核参数和防火墙状态。
- 不接管 `/etc/nftables.conf`，也不启用或重载全局 `nftables.service`。Quench 使用独立 systemd/OpenRC 服务在 UFW、firewalld 和系统 nftables 之后恢复自己的表。
- 只为实际启用的协议族打开内核转发。IPv6 同时设置当前出口和默认接口的 `accept_ra=2`，首次值保存在基线中；最后一条对应规则删除或模块卸载后恢复。
- 添加或启用规则前检查重复监听、端口重叠、本机已有监听、目标路由和 TCP 目标可达性。UDP 不用伪造“探测成功”，只确认路由并在诊断中明确其无连接特性。
- 本机防火墙联动不等于云安全组放行；线路机监听端口仍需在云厂商控制台开放。

域名刷新只重新解析目标并更新转发、防火墙规则，不会修改公网 DNS 记录。解析失败时保留最近一次有效地址。Linux CI 通过独立 client/relay/landing network namespace 验证 TCP masquerade、UDP 源地址保留和外部 nftables 表不被清理。

---

### t. 时间、时区与 NTP

| 功能 | 说明 |
|------|------|
| 时间与 NTP 诊断 | 显示本地时间、UTC、IANA 时区、活动后端、同步状态和 timesyncd/chrony 详细数据 |
| 开启或修复自动同步 | 优先继续使用现有 chrony 或 systemd-timesyncd；没有后端时优先启用已安装服务，必要时安装 chrony |
| 立即请求 NTP 同步 | 请求当前 Quench 管理的后端获取新样本并等待同步确认，不直接粗暴跳变系统时钟 |
| 设置时区 | 支持 UTC、Asia/Shanghai 和经系统时区数据库校验的其他 IANA 时区 |
| HTTPS 应急粗校时 | 仅在 UDP/123 受限且系统时间明显错误时手动使用；修改前展示偏差并要求明确确认 |

执行修复时，Quench 会保证 chrony 与 systemd-timesyncd 只保留一个活动后端；检测到 `ntpd`、`ntp` 或 OpenNTPD 等外部服务时只诊断，不覆盖其配置。时间健康状态同时出现在首次开荒向导、系统资源健康检查和脱敏诊断包中。

HTTPS 应急校时保持证书验证开启，不使用 `curl -k`；依次探测 Cloudflare、阿里云、Microsoft、GitHub、Google，最多采纳 3 个有效来源，至少需要两个相差不超过 10 秒的来源才允许改时。它不会安装 `ntpdate`，也不会创建 systemd timer 或 root crontab；如果系统时间偏差大到 TLS 证书无法验证，应先通过 VPS 控制台粗略校时。

---

### s. Swap 管理

| 功能 | 说明 |
|------|------|
| 创建 / 更换 Swap | 使用独立 `/swapfile.quench`，支持 512MB / 1G / 2G / 4G / 动态推荐 / 自定义，并保留至少 512MB 磁盘空间 |
| 删除 Swap | 只删除有 Quench 管理记录的文件，不触碰 Swap 分区、zram 或第三方 Swap |
| Swappiness | 10 / 60 / 100 / 133 / 自定义 0–200，写入独立 sysctl 文件并回读验证 |

创建、更换与删除会一起事务式处理 Swap 文件和 `/etc/fstab`，任一步失败都会恢复原文件与启用状态。Btrfs 使用专用 `btrfs filesystem mkswapfile` 路径；LXC / OpenVZ 会提示宿主机可能禁止 `swapon`。

---

### h. 安全与诊断工具箱

| 功能 | 说明 |
|------|------|
| 系统安全体检 | 检查 SSH 登录策略、配置语法、防火墙、Fail2ban、UID 0 账户、监听端口及待更新软件包 |
| 登录安全日志 | 查看成功/失败登录、当前会话、SSH 日志和 Fail2ban 状态 |
| 网络诊断 | 地址、路由、DNS、Ping、公网出口和路径 MTU 检测 |
| STUN / NAT 检测 | 多 STUN 端点与 UDP 443 / 3478 / 19302 探测，输出公网 IPv4 映射、Mapping / Filtering Behavior、传统 NAT 类型及动态结果解释；支持自定义主机与多端口 |
| 配置备份恢复 | 统一备份 SSH、防火墙、DNS、sysctl、Caddy 和 NFT 配置 |
| 操作记录 | 将关键操作、来源 IP 和结果写入 `/var/log/quench-audit.log` |
| 系统资源健康 | CPU、负载、内存、磁盘、inode、连接、进程及失败服务 |
| 系统与软件更新 | 转到主菜单 `u` 的更新中心，保留原 `h → 7` 入口 |
| 修改系统 Hostname | 修改系统 hostname，并同步 `/etc/hostname` 与 `/etc/hosts`；用于改变 `root@主机名` 里的系统名 |
| 配置体检中心 | 汇总检查本地脚本、SSH、Fail2ban、备份与历史版本 |
| 生成诊断包 | 导出脱敏诊断包，包含系统概览、服务状态、路由、资源、最近审计记录和关键配置快照 |

SSH、防火墙、DNS、glibc 地址选择、IPv6 内核状态及临时多 IP 出口修改会启动 180 秒防断联保护。用户未确认新连接正常时，脚本自动恢复修改前配置、逐接口运行时状态或完整默认路由。

高风险配置修改会先显示变更计划或逐行差异；配置备份默认保留最近 20 份，可通过环境变量 `QUENCH_BACKUP_KEEP` 调整。

DNS 管理会识别 `systemd-resolved`、NetworkManager、resolvconf 或静态 `/etc/resolv.conf`，只修改实际生效的作用域，并在直连预检、后端生效检查和系统解析测试全部通过后保留配置。

---

### u. 系统与软件更新

主菜单 `u` 或 `--system-update-menu`；原 `h → 7` 也进入同一中心。Debian 12/13 的更新会明确保持当前发行版代号：12.x 更新到仓库最新 12.x、13.x 更新到最新 13.x，不因点版本较旧而重装或跨大版本。该模块的 APT 源检查需要 `python3`，缺少时先从常用软件管理安装。

| 入口 | 行为 |
|------|------|
| `1` 检查更新 | 刷新索引并模拟升级，显示当前/候选版本、仓库来源和保留包 |
| `2` 更新当前系统（推荐） | 允许必要的新依赖、禁止删除已安装包；不更改软件源，不强制处理锁定包 |
| `3` 仅安全更新 | 使用已有的 `unattended-upgrades`；临时隔离配置，只允许当前 Debian `*-security`，先 dry-run，再确认执行；禁止自动重启和自动清理依赖 |
| `4` 按包更新 | 输入一个或多个已安装包名；允许依赖更新，不允许顺手删除其他包、强制降级或切换仓库 |
| `5` 自动安全更新 | 查看、启用、关闭；Debian 仅允许 security 来源，使用当前代号宏，禁止自动重启；关闭只停止后续 timer，不杀正在执行的包管理任务 |
| `6` 更新后检查 | dpkg/APT 状态、sshd 配置、systemd 失败服务、运行内核和重启提示 |
| `7 / 8` 清理 | 下载缓存和删除不再需要的依赖分开，后者必须先看计划并确认 |
| `f` 完整依赖更新 | 允许解决需要增删包的依赖变化；拒绝自动删除 SSH、sudo、引导、内核及包管理关键包 |
| `v` 大版本升级向导 | 独立的 Debian 12 → 13 高风险流程，不会由开荒或自动更新触发 |

日常更新会检查传统 `.list` 和 deb822 `.sources`，拒绝浮动 `stable` / `testing`、混合 Debian 发行版和绕过签名校验的源；刷新失败、模拟失败、安装失败或后检查异常都不会记为成功。第三方仓库保持原样，不自动添加源追逐上游最新版；APT 源位置自定义、Ubuntu 等其他 APT 发行版暂不使用此受控流程。DNF/YUM 保留交互式普通/安全更新，Alpine 保留交互式普通更新；OpenWrt 不执行全量升级。

Debian 日常更新及开荒更新会在安装依赖前记录 systemd 失败单元，并在更新后对比：原有且仍失败的单元会明确警告，需单独排查，但不据此将本次软件包更新判为失败；新增失败单元、状态读取失败、dpkg/APT 异常或 SSH 配置验证失败仍会阻止继续。记录位于本次更新目录的 `services-before.txt`、`services-after.txt` 和 `services-new.txt`。独立健康检查与 Debian 大版本升级保持严格检查，不借用以往记录忽略现有故障。

独立更新中心需交互终端，并在 `tmux` / `screen` 中进行（开荒向导的当前版本更新例外，直接在原终端执行）。在更新中心选定实际更新、移除依赖或 Debian 大版本升级后，若尚未进入会话，会在当前流程中按需安装 tmux（支持 APT/DNF/YUM/APK）并进入独立的 `quench-update` 会话；已有 tmux/screen 会话直接沿用，无需重复安装。检测不依赖 SSH 环境变量，控制台和面板终端同样适用。自动安装仅引导 tmux 及必要依赖，不执行整机升级，仍可能运行安装钩子；正式升级仍保留预检、预览和确认。

若 `quench-update` 已存在，只询问并重新连接，不重复执行新选择的操作。可按 **Ctrl+B，再按 D** 临时离开；重新登录后以同一 root 身份运行 `tmux -L quench attach -t quench-update` 继续查看。专用会话使用独立 socket，首次创建不加载用户 tmux 配置；退出更新菜单会结束该会话。断线保护不等于升级回滚，也不能跨服务器重启保留任务。本地启动会使用当前脚本；通过 `bash <(curl …)` 在线启动时，确认后在流程内下载锁定到仓库提交并通过 SHA256 校验的脚本，保存到 `/var/lib/quench/updates/quench-session.*` 作为私有会话副本，无需先安装 Quench。若副本版本与当前版本不同，会单独提示确认；已安装的 Quench 保持原样，分离会话时不会删除续接副本。

软件包安装可能重启服务，配置文件冲突由管理员选择，正式升级不全局使用 `-y` 或强制覆盖现有配置。不会自动重启服务器；没有 `reboot-required` 标记也不代表一定无需重启。容器镜像、1Panel 自身、Quench 脚本以及手动安装的二进制不属于 APT 包更新范围，请使用各自管理入口。

**自动安全更新的配置冲突处理（Debian/systemd）：** 启用前按内容扫描 `apt.conf.d` 下符合 APT 文件名规则的配置及主配置 `apt.conf`，不依赖厂商文件名（包括 `99-template-no-auto-upgrades`、`99zz-ppflight-no-auto-upgrades` 等）。只有普通文件、仅包含已识别的平铺式 `APT::Periodic::* "0";` 禁用开关及可选的禁止自动重启设置、`Unattended-Upgrade "0";` 根节点赋值，并且确实关闭周期总开关、索引刷新或自动更新之一，才会列入接管清单；确认后备份到本次记录的 `templates-before/` 并移出生效配置。根节点赋值本身不是定时更新开关，单独出现时不会触发接管。仅禁止重启/自动清理的文件保留；混有代理、安装钩子、其他策略的文件不自动移除，符号链接和未知语法不接管。确认期间或安装依赖后，清单或文件内容有变化则停止，要求重新预览。

候选配置由 APT 实际加载验证，检查周期总开关、索引刷新、安全更新来源、禁止重启与自动清理策略；错误列出具体键值及相关文件。同时检查 `unattended-upgrades.service`、两个 `apt-daily*` service 和 timer 的屏蔽状态。上述变更需再次确认，取消不会安装依赖或改服务状态；失败时尝试恢复本次配置及服务变更，不覆盖外部改动，不终止运行中的 APT/dpkg 任务，也不卸载本次安装的软件包。

确认后暂停 timer、按需安装 `unattended-upgrades`，写入并验证仅安全更新策略后才解除列出的屏蔽，最后启用调度；成功要求配置有效、服务可加载且 timer 已启用并处于运行状态。依赖安装期间暂保留屏蔽，安装器可能显示 `masked` 提示，脚本会说明这是待处理状态。失败会尝试恢复配置和原屏蔽/调度状态，保留 `/var/lib/quench/updates/run-*` 下的备份；不卸载本次已安装的软件包。若 APT 已开始执行或状态不明，则只暂停后续 timer，不打断任务、不强行回写配置，并提示人工核对。启用调度后可能很快安装安全补丁并重启相关服务，但不自动重启服务器。

**Debian 12 → 13 的支持边界：** 当前只接管 amd64/arm64、systemd、运行标准 Debian 12 内核的非容器系统；启用的 Debian 源需集中在一个普通文件，支持传统 `.list` 和 deb822 `.sources`。确认供应商快照、独立业务备份、控制台和维护窗口，核对 1Panel、Docker、数据库等兼容性后，可由向导先准备 Debian 12，再进行跨版本升级。

**自动准备 Debian 12：** 向导按运行内核的版本、软件包归属及元数据识别普通版/cloud 版，缺少匹配的 `linux-image-amd64`、`linux-image-cloud-amd64` 或对应 arm64 元包时，在展示计划并确认后补装；随后执行 bookworm 的完整更新（`apt-get dist-upgrade`），APT 保留最终计划确认与配置文件选择。准备阶段不切换软件源，不删除旧内核，不自动安装 backports 或更换自定义内核。先完成当前版本更新，再检查剩余包的来源，避免旧版本退出仓库索引导致提前阻断。包管理异常、关键包删除计划、状态检查失败或仍有待更新包会停止流程。

准备结束会读取元包实际依赖的内核并核对软件包安装状态与内核文件。新内核尚未启动或系统要求重启时，显示“等待手动重启”，此时 Debian 13 升级尚未开始；重启并确认 SSH/业务正常后重新进入同一向导，会从当前实际状态复检，已完成的准备无需重复执行。若仍启动旧内核，需要检查引导设置，不会绕过检查继续。准备日志、计划、配置与软件包状态备份保存在本次更新目录的 `bookworm-preparation/` 中；它们不是可撤销软件包升级的系统快照。

向导会处理常见云镜像的以下情况，预检本身不改动系统源或卸载软件包：

- **本地镜像列表：** 识别 `mirror+file:/etc/apt/mirrors/…`（也支持三斜杠写法）。列表必须是普通文件，且只包含 `deb.debian.org` / `security.debian.org` 的对应官方仓库地址。通过检查后，升级候选配置改用官方 HTTPS 直接地址；镜像列表原文件保留。空列表、链接、第三方地址或带选择条件的复杂列表会明确指出文件和原因。
- **未使用的 backports：** 未发现已安装的 `~bpo12` 软件包时，从混合 `Suites:` 中去掉 `bookworm-backports`，或停用独立 backports 条目；不自动启用 `trixie-backports`。如果已安装相关软件包，则列出包名和版本，等待人工核对迁移路径，不卸载或降级。
- **退出仓库索引的旧内核：** 根据包名、源包、维护者和版本信息识别比当前运行内核更旧、同架构同类型的 Debian 12 标准备用内核，提示后保留并继续。此判断基于本机包元数据，不是来源真实性认证；当前运行内核、元包、自定义内核和其他无法确认来源的包不享受该例外，仍会给出包名及排查命令。

第三方源、APT pinning、锁定包、自定义内核及未完成的 dpkg 事务仍会拦截，不替你自动卸载或迁移。源变更保留组件、签名设置、`deb-src`、注释和原本禁用的条目。

向导按[Debian 官方升级说明](https://www.debian.org/releases/trixie/release-notes/upgrading.en.html)分阶段执行：环境与源检查 → 确认并准备 Debian 12 → 必要时重启后复检 → 源差异预览 → 确认并备份 → 原子切换 trixie → 刷新并预览软件包计划 → 再确认 → 最小升级 → 完整升级 → 健康检查。确认期间源文件变化会停止操作。切源后但尚未开始 Debian 13 软件包升级时取消/失败，只在文件未被外部改动时恢复原源（包括原镜像列表引用和 backports 设置）；开始后失败不切回旧源，不尝试降级，保留记录并暂停已由本次停止的自动更新 timer，等待人工恢复。成功后恢复原先活动的 timer，重启仍需你自行安排。

记录及配置/包状态备份保存在 `/var/lib/quench/updates/run-*`（仅 root 可访问）。**这不是完整系统快照，不能用 Quench 的配置回滚或 180 秒防断联保护撤销系统升级。** 真正的跨版本失败恢复依赖供应商快照/救援控制台；大版本路径仍应先在可丢弃的 VPS 克隆上演练。

### a. 常用软件管理

**常用软件安装：**

| 分类 | 主要软件 |
|------|----------|
| 基础工具 | curl、wget、git、jq、压缩工具、编辑器、tmux、screen |
| 网络诊断 | iproute、DNS 工具、mtr、traceroute、tcpdump、socat、nmap |
| 系统监控 | htop、iftop、iotop、sysstat、lsof、ncdu |
| 开发环境 | 编译工具、Python、pip |

支持 apt、dnf、yum、apk、opkg 和 pacman，可同时选择多个分类。每次选择会先刷新索引，再在单个包管理器事务中批量安装并准确记录成功或失败；Arch Linux 使用完整 `pacman -Syu`，不会执行不受支持的部分升级。

安装后逐包查询包数据库，分别显示“原已安装，现仍就绪”“安装已确认”“未安装”和“状态异常/无法确认”。只有事务返回成功且所有请求包均确认安装才记录成功。APT 索引有下载错误时停止；部分安装失败时，在交互终端且无状态异常的情况下，先检查 `dpkg --audit`、APT 依赖健康及不删包的模拟计划，再询问是否仅重试未安装项一次（默认不重试，实际重试使用 `--no-remove`）。其余包管理器显示结果供人工处理，不自动重复事务或卸载软件包。

Quench 不提供 DD 或系统重装。整盘擦除、引导切换和云平台网络重建需要独立、可验证且针对供应商救援环境设计的流程，不适合混入日常 VPS 管理入口。

---

### d. Docker 生产环境与容器管理

| 功能 | 说明 |
|------|------|
| 安装 / 修复 | Debian、Ubuntu、CentOS、RHEL、Fedora 使用 Docker 官方软件仓库并安装 Engine、Compose、Buildx；Alpine 明确使用发行版包 |
| 生产基线 | 合并而非覆盖现有 `daemon.json`，使用 `local` 日志驱动、20MB × 5 轮转与 `live-restore`，预检、重启、回读失败时恢复 |
| 权限 | 不自动把登录用户加入 `docker` 组；单独授权时明确提示该组具备 root 级能力并要求确认短语 |
| Compose 部署 | 仅接受无内嵌凭据的 HTTPS URL，固定保存到 `/opt/quench/compose/<项目>/compose.yaml`，展开完整配置并检查特权、宿主网络、设备、敏感挂载和发布端口 |
| 容器维护 | 查看、启停、日志、Shell、删除与镜像升级；Compose 服务升级会等待健康状态并在失败时尝试恢复旧镜像 |

Docker 发布端口可能绕过 UFW 的常规 `INPUT` 规则。诊断入口会提示当前防火墙状态；含发布端口的远程 Compose 必须输入独立确认短语，部署后仍应检查绑定地址、云安全组和 `DOCKER-USER` 链。

---

### m. 脚本管理

| 功能 | 说明 |
|------|------|
| 安装 + 设置快捷键 | `/usr/local/bin/vps-quench` + `v` / `V` 软链接 |
| 从 GitHub 更新 | 锁定 main commit 后下载同一提交的脚本与 SHA256，执行身份和 Bash 语法校验，保存旧版本并原子替换 |
| 回滚脚本版本 | 从 `/var/lib/quench/versions` 选择更新前版本恢复 |
| 删除本地脚本 | 默认取消；只删除本地脚本和 Quench 管理的软链接，保留数据、备份和系统配置 |

**快捷键设计：**
- 只用 `/usr/local/bin/v` 和 `/V` 软链接
- **不写 alias**，避免拦截 `v` 开头的其他命令（如 `volss`）

**自动检测新版本：** 后台请求 GitHub，新版本时主界面显示 🔔 提示。

---

## 安全增强

| 项 | 说明 |
|----|------|
| 防火墙卸载警告 | 清空规则会暴露主机，2 秒延迟 + 警告 |
| pf_flush 警告 | 清空所有 NAT 规则会影响其他应用 |
| HTTPS 应急校时 | 强制校验证书并使用多来源时间共识，来源不足或差异过大时拒绝改时；仅允许人工确认，不创建定时任务 |
| 内核支持检测 | BBR 应用前检测内核版本和模块 |
| 容器权限检测 | 自动识别无特权容器，sysctl 操作受限时友好提示 |
| 防断联保护 | 高风险网络修改 180 秒未确认自动回滚 |
| 确认输入 | y/n 确认统一校验，支持大小写及 yes/no；`yy` 等无效输入会提示并重新询问，回车沿用提示中的默认值。EOF / 输入中断不会自动接受默认值，重试不延长自动回滚倒计时；RESTORE 等强确认口令不变 |
| 局部回滚 | SSH 登录策略仅恢复 `sshd_config` 并验证 / 重启 SSH；UFW 操作仅恢复 UFW 配置、默认策略、SSH 防火墙模式及原启停状态，不连带重载 DNS / sysctl / 其他防火墙 |
| 回滚诊断 | 新生成的 SSH / UFW / 通用配置回滚脚本将步骤、原始错误与结果写入 `/var/lib/quench/rollback_*.sh.log`（600）；UFW 安装 / 修复的命令输出另存为 `.sh.apply.log`，界面区分未确认、恢复标记未清除与回滚失败 |
| 更新完整性 | 下载脚本必须匹配仓库中的 SHA256 校验文件 |

更新 Quench **不会改写已有回滚脚本**。旧事务仍按创建时的逻辑恢复；请保留快照与失败材料，先检查当前配置并用新 SSH 连接验证，再处置遗留事务。文件比对成功不代表所有服务运行态恢复成功，不要仅为清掉提示而反复执行回滚。

---

## 兼容性

| 特性 | 说明 |
|------|------|
| 发行版 | Debian / Ubuntu / CentOS / Alpine / OpenWrt |
| 架构 | x86_64 / aarch64 / armv7 |
| 服务管理 | systemd / OpenRC / SysV init |
| 容器 | KVM / LXC / OpenVZ / 无特权容器 |
| 终端 | 36-76 列响应式布局；标准 / dumb / tmux / OpenWrt；支持 `NO_COLOR=1` |
| Shell | **bash 必需**（Alpine: `apk add bash`，OpenWrt: `opkg install bash`；非 bash 环境自动切换 / fail-fast 提示） |

---

## 关键文件路径

| 文件 | 说明 |
|------|------|
| `/usr/local/bin/vps-quench` | 主脚本 |
| `/usr/local/bin/v` `/V` | 快捷命令（软链接） |
| `/var/lib/quench/backups` | 统一配置备份与防断联快照 |
| `/var/lib/quench/versions` | 更新前的历史脚本版本 |
| `/var/lib/quench/updates/run-*` | 系统包更新计划、输出、退出状态、APT 配置及包状态备份；不是整机回滚镜像 |
| `/var/lib/quench/mirrors` | APT/DNF 软件源事务快照、最近恢复点和当前源状态（仅 root 可读） |
| `/var/lib/quench/ip` | IPv6 持久化配置与逐接口运行时状态快照（仅 root 可读） |
| `/var/lib/quench/ssh-port-migration.state` | 尚未完成的 SSH 双端口迁移状态（600） |
| `/etc/quench/ssh-firewall-mode` | UFW 的 SSH 规则模式：`limit` / `panel`；参与配置备份与自动回滚（600） |
| `/var/log/quench-audit.log` | 脚本操作审计日志（600） |
| `/etc/sudoers.d/90-quench-admins` | Quench 管理员组授权（440，写入前经 `visudo` 校验） |
| `/etc/sudoers.d/91-quench-nopasswd-<用户名>` | 按用户管理的免密 sudo 授权（440，写入后执行无密码提权验证） |
| `vps-quench.sh.sha256` | 自更新完整性校验值 |
| `/etc/sysctl.d/99-quench-bbr.conf` | 基础 BBR/FQ 与可选网络调优参数，分范围合并 |
| `/etc/sysctl.d/99-quench-ipv6.conf` | Quench 管理的内核 IPv6 禁用配置 |
| `/etc/gai.conf` | glibc 地址选择策略；Quench 只维护带边界标记的独立区块 |
| `/etc/sysctl.d/98-vps-quench-network-security.conf` | 首次开荒内核网络安全基线 |
| `/var/lib/quench/bbr-sysctl-baseline.conf` | BBR 首次调优前运行参数基线（600） |
| `/var/lib/quench/tc-calibration.state` | 最近一次线路实测结果（600） |
| `/var/lib/quench/performance/run-*` | 每轮性能实测样本、上下文、参数建议和前后快照（目录 700） |
| `/swapfile.quench` | Quench 独立管理的 Swap 文件；不会复用或删除其他 Swap |
| `/var/lib/quench/swap/managed-file` | Quench Swap 所有权记录（600） |
| `/etc/sysctl.d/99-quench-swap.conf` | 独立的 swappiness 持久化策略 |
| `/etc/docker/daemon.json` | Docker 守护进程配置；Quench 生产基线只合并自己管理的键 |
| `/opt/quench/compose/<项目>/compose.yaml` | 经完整展开和风险确认后部署的 Compose 项目 |
| `/var/lib/quench/docker` | Docker 配置事务的即时备份与状态文件 |
| `/etc/quench/nft-forward` | 线路转发规则、每规则访问名单及防火墙联动状态（仅 root 可读） |
| `/var/lib/quench/nft-forward/sysctl-baseline` | 启用转发前的 IPv4/IPv6 forwarding 与 RA 参数基线（600） |
| `/etc/nftables.d/quench-nft-forward.nft` | Quench 独立的 `quench_nft4` / `quench_nft6` 规则文件，不加入主 ruleset |
| `/etc/sysctl.d/98-quench-nft-forward.conf` | 按实际规则协议族生成的内核转发参数 |
| `/usr/local/libexec/quench-nft-forward-apply` | 只原子替换 Quench NFT 表的启动应用助手 |
| `/etc/systemd/system/quench-nft-forward.service` | Quench 独立线路转发持久服务 |
| `/etc/systemd/system/quench-nft-target-refresh.timer` | NFT 域名目标自动刷新 timer |
| `/etc/systemd/system/quench-nft-target-refresh.service` | NFT 域名目标刷新任务 |
| `/etc/fail2ban/jail.local` | Quench / 1Panel 共享的 `[sshd]` 基础参数，保留其他 jail |
| `/etc/fail2ban/jail.d/90-quench-sshd.local` | SSH 递增封禁等高级参数，不重复覆盖面板基础参数 |
| `/var/lib/quench/fail2ban` | 共享配置迁移备份及未完成事务标记（仅 root 可读） |
| `/etc/caddy/Caddyfile` | Caddy 主配置；Quench 只维护带边界标记的 `sites.d` import |
| `/etc/caddy/sites.d/*.caddy` | 每个 Quench 托管站点的独立配置文件 |
| `/var/lib/caddy` | Caddy 持久数据与证书缓存（卸载时保留） |
| `/var/log/caddy/*.access.log` | 各托管站点的 JSON 访问日志与轮转文件 |
| `/var/lib/quench/caddy` | Caddy 安装来源记录、配置锁与即时事务文件（仅 root 可读） |

---

## 项目地址

```
https://github.com/boyang-hu/vps-quench
```

```bash
# 一行安装
bash <(curl -fsSL https://raw.githubusercontent.com/boyang-hu/vps-quench/refs/heads/main/vps-quench.sh)
```

### 开发与构建

仓库源码位于 `src/lib/` 和 `src/modules/`。用户安装的 `vps-quench.sh` 是由模块生成的完整单文件，运行时不下载任何模块：

```bash
./build.sh          # 生成单文件并刷新 SHA256
./build.sh --check  # 检查发行文件是否与模块源码一致
tests/smoke.sh
tests/fault-injection.sh
bash tests/firewall-ssh-mode.sh  # SSH 面板兼容迁移、双栈验证及失败恢复
```

GitHub Actions 还会在 Debian 12/13、Ubuntu、Alpine、Rocky Linux 容器中加载生成脚本并执行冒烟测试，并在 Linux network namespace 中实际验证 TCP/UDP 线路转发。`bash tests/system-updates.sh` 覆盖更新预检、取消、失败审计、跨版本源恢复和禁止错误降级；Debian 容器另运行真实 APT 配置解析测试，不在 CI runner 上升级系统。容器测试不等价于整台 VPS 的引导/跨版本演练。

### BBR 模块维护

BBR、FQ、tc 与 initcwnd 由 `src/modules/bbr.sh` 管理；`src/modules/bbr-measure.sh` 负责一键向导、节点筛选、参数推导和验证；`src/modules/bbr-sweep.sh` 负责共用扫描引擎。修改后需要重新生成单文件发行版，并执行 Bash 语法、冒烟、故障注入、`tests/bbr-separation.sh`、`tests/bbr-measure.sh`、`tests/bbr-aligned.sh` 和离线安装测试。CI 另在隔离 Linux network namespace 中运行真实 FQ/HTB 与 iperf3 测试，不向公共节点压测。

---

## 更新日志

| 版本 | Quench 主要变更 |
|------|----------------|
| **V0.1.22** | 修复已禁用的 cloud-init 实例缓存阻止用户改名的问题。核对禁用标记和状态，单独确认后保留缓存，执行前复核并继续检查系统配置。 |
| **V0.1.21** | 修复删除公钥保护范围过宽：仍有多把公钥时允许逐把删除，仅在会删掉最后一把、且是最后一个可接管管理员、密码登录关闭时拦截并提示先添加并验证新公钥；补充 5 项公钥删除保护测试。 |
| **V0.1.20** | 创建 sudo/wheel 管理员时默认询问免密 sudo（默认 Y）；登录密码作为独立 VNC/控制台应急通道，普通 sudo 下无密码强制设置，免密下可选设置并明确警告；新增 7 项创建流程矩阵测试。 |
| **V0.1.19** | 网络调优新增 `e` 参数演练及 `c` sysctl 来源/冲突报告，菜单入口保持只读；常用软件安装逐包核实结果，APT 在健康检查及确认后仅重试未安装项一次；新增 27 项回归测试，实测流程与 TCP 参数保持不变。 |
| **V0.1.18** | 普通管理员交互启动自动通过 sudo 提权，保留原登录身份和会话信息；在线入口完整加载后下载校验副本续接，修复无效 `/dev/fd/63` 提示及提前退出导致的下载写入错误；新增提权边界和真实 sudo/终端输入测试。 |
| **V0.1.17** | 用户改名同步 cloud-init `chpasswd.users[].name`，密码、其他账号和格式保持原样；支持标准实例目录链接并复核真实目标；增加 YAML 结构、敏感内容保护、外部修改和失败恢复测试。 |
| **V0.1.16** | 自动安全更新兼容禁用模板中的 `Unattended-Upgrade "0";` 根节点赋值，确认后备份接管；单独根节点赋值及混有其他策略的文件保留；补充识别边界、失败恢复与真实 APT 候选配置测试。 |
| **V0.1.15** | 修复用户改名将 cloud-init LVM 扩容设备路径误判为旧用户名的问题，磁盘配置保持原样；公钥缺失、为空或校验失败时提示目标账号、路径和处理入口；新增真实公钥解析及改名回归测试。 |
| **V0.1.14** | Debian 12→13 向导新增自动准备：匹配并补齐普通/cloud 内核元包，确认后完成 bookworm 全部更新；新内核尚未启动时等待手动重启，重新进入后复检继续；更新后再检查剩余包来源，保留独立准备日志与备份；新增失败路径和内核识别测试。 |
| **V0.1.13** | TCP 调优、独立校准及性能验证结束显示结果汇总并保存 summary.txt；开荒性能步骤按 Enter 后才进入最终体检，独立菜单保持一次确认；区分估计带宽与实测结果，失败或未验证明确标记；新增报告和暂停流程回归测试。 |
| **V0.1.12** | 日常及开荒更新记录并对比 systemd 失败单元；已有故障明确警告但不误判本次更新失败，新增故障、状态读取异常及 APT/dpkg、SSH 配置错误仍阻止继续；独立健康检查和大版本升级保持严格检查；新增 20 项回归测试。 |
| **V0.1.11** | 开荒软件更新改为当前终端直接执行，不强制安装或进入 tmux；精简 Debian 镜像在流程内补齐 Python 依赖后继续原操作；独立更新中心保留会话保护，在线启动时可校验下载私有续接脚本；增加全新 Debian 镜像与更新入口边界测试。 |
| **V0.1.10** | 首次开荒新增系统与软件更新步骤及独立 `u` 入口；默认刷新索引并执行不删包升级，可选完整依赖更新；复用更新中心预检、计划确认与 tmux 保护，更新失败或分离会话时暂停后续开荒，新增 25 项回归测试。 |
| **V0.1.9** | 一键网络调优统一完整 TCP 参数、18 个公共候选并行筛选与端口重试、粗细扫描和自动整形；首次开荒与独立线路校准共用扫描引擎；增加小内存机器的可选 Swap 建议，保留独立 BBR/FQ 入口和外部 QoS 保护；补充参数一致性、低速对端、路径丢包及恢复失败测试。 |
| **V0.1.8** | 自动安全更新按内容识别不同厂商的禁用配置，确认后逐文件备份接管并支持失败恢复，保留复杂策略和外部修改；y/n 确认输入错误时重新询问，保持默认选项且不延长回滚计时；SSH/UFW 回滚按变更范围恢复，增加逐步骤日志、UFW 命令诊断与失败状态检查；新增 UFW SSH 的 1Panel 兼容 `ALLOW` 模式及已有规则迁移。 |
| **V0.1.7** | 实测网络调优与独立 BBR/FQ、tc 操作，首次开荒接入性能方案选择；Fail2ban 与 1Panel 共享基础配置；系统与软件更新中心、Debian 12 → 13 受控升级、云镜像源预检及自动安全更新冲突处理；升级支持 tmux 安装与会话接续；系统概览显示发行版与内核；Debian 12/13 用户改名保留 UID/GID，提供临时维护账号、清理及失败恢复入口。 |
| **V0.1.6** | 回滚脚本按快照时的 DNS 后端刷新运行态（resolvconf -u / 重启 systemd-resolved / 重启 NetworkManager，失败计入回滚结果），并用与 DNS 模块相同的读取逻辑核对实际生效的上游；safety_arm 新增 --sysctl-runtime=FILE，首次开荒内核安全基线把旧运行值随事务保存，延迟回滚逐项 sysctl -w 恢复并回读核对。 |
| **V0.1.5** | 回滚中心接管遗留记录改为在事务锁内进行，并在锁内重新核对记录状态，原会话仍在运行或持锁时拒绝接管；事务记录新增 SNAPSHOT 字段，备份轮换跳过未完成事务依赖的快照；initcwnd 设置/移除接入事务锁（默认路由会被出口源地址回滚整条替换），盘点脚本识别 ip route 等运行时写入；配置导入拒绝目录与非目录之间的类型变化（校验与解包各查一次），回滚在目标已变成目录时也能把文件换回来。 |
| **V0.1.4** | 三个回滚脚本生成器（通用配置、IPv6、出口源地址）共用一套状态协议：.restoring/.failed 标记、恢复阶段忽略 TERM/INT、EXIT 兜底让快照损坏等提前退出也记为失败而不是永远“正在恢复”；取消时恢复进程已死而标记仍在直接判失败，不再等满超时；NFT 启停/重新应用、BBR 基线恢复/快照还原接入事务锁；新增 tests/txn-inventory.py 调用图盘点并纳入 smoke，菜单可达的快照范围写入必须受事务保护。 |
| **V0.1.3** | 回滚事务状态明确化：回滚脚本进入恢复阶段后留下 .restoring 标记并忽略 TERM/INT，取消与停止在恢复阶段只等待不打断，systemd 计时器单元设 SendSIGKILL=no；恢复执行失败留下 .failed 标记，确认时不再当作“已取消”删掉材料；普通文件回滚改为单次 rename 覆盖，快照外的根删除失败计入回滚结果；BBR 内核参数、端口转发规则与服务、hostname、自动安全更新、Fail2ban 编辑、Caddy 安装接入事务锁；SSH 策略与首次开荒基线的基准哈希改为取自未改动的候选副本，算不出即拒绝。 |
| **V0.1.2** | 安全回滚收口：自动回滚改为与配置导入一致的精确恢复（事务新增的文件回滚时删除）；Caddy 写入接入事务锁；SSH 策略与首次开荒基线在取锁后核对原文件未被改动；确认输入前计时器已到期时如实报告已回滚而非“已取消”；BBR 子菜单入口不再自动应用保存的限速。 |
| **V0.1.1** | 安全回滚与事务修复：回滚计时器改用 system 级 transient unit，取消/回滚前确认计时器已停，恢复未验证时保留安全网；事务锁覆盖全部写入路径并在无 flock 时退回 mkdir 锁，遗留事务落盘并阻断新变更；配置恢复改为原子替换与精确目录恢复；兼容 busybox（flock 无 -w、构建 SIGPIPE）；中文列宽在 bash 4+ 上修正；测试改为具名用例。 |
| **V0.1.0** | 首个完整版本：提供可重复执行的 VPS 开荒向导、用户与 SSH 安全接管、Fail2ban、防火墙、BBR/FQ 与线路实测、DNS、软件源、IP 出口、Caddy、NFT 四层转发、时间同步、Swap、Docker、常用软件、系统诊断、配置备份和脚本更新；关键配置变更包含预检、确认、验证、审计与失败恢复。 |
