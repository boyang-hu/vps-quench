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
