#!/usr/bin/env bash
# Real sudo + PTY + process substitution, only in an opted-in disposable container.
set -euo pipefail
[ "${QUENCH_TEST_PRIVILEGE_CONTAINER:-}" = 1 ] && [ -f /.dockerenv ] && [ "$(id -u)" = 0 ] \
    || { echo 'Run only in an explicit disposable Docker container.' >&2; exit 1; }
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d /tmp/quench-privilege-integration.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
useradd -m -s /bin/bash quench-bootstrap-test
printf '%s\n' 'quench-bootstrap-test ALL=(root) NOPASSWD: ALL' > /etc/sudoers.d/90-quench-bootstrap-test
chmod 440 /etc/sudoers.d/90-quench-bootstrap-test
visudo -c
python3 - "$ROOT" "$WORK" <<'PY'
import errno, os, pathlib, pty, select, subprocess, sys, time
root, work = map(pathlib.Path, sys.argv[1:])
script = (root / 'vps-quench.sh').read_text()
suffix = 'quench_main "$@"\n'
assert script.endswith(suffix)
# Override only network download and the selected UI action. The actual
# privilege guard, sudo wrapper, descriptor handling and cleanup remain real.
payload = work / 'probe.sh'
payload.write_text(script[:-len(suffix)] + r'''
self_fetch_script() { cp "$QUENCH_TEST_BOOTSTRAP_PAYLOAD" "$1"; }
user_management_menu() {
    [ "$EUID" = 0 ] || return 91
    [ "$HOME" = /root ] || return 92
    [ "$SUDO_USER" = quench-bootstrap-test ] || return 93
    [ "$(user_current_actor)" = quench-bootstrap-test ] || return 94
    [ "$SSH_CONNECTION" = '192.0.2.1 1234 192.0.2.2 22' ] || return 95
    [ "$TMUX" = fixture-tmux ] || return 96
    [ -t 0 ] || return 97
    read -r -p 'QUENCH_PROBE_ENTER: ' answer || return 98
    [ "$answer" = continue ] || return 99
    echo QUENCH_ROOT_HANDOFF_OK
    return 17
}
quench_main "$@"
''')
os.chmod(work, 0o755)
os.chmod(payload, 0o644)
before = set(pathlib.Path('/tmp').glob('quench-elevate.*'))
for stream in (False, True):
    master, slave = pty.openpty()
    # Slow chunks reproduce the original curl broken-pipe failure if startup
    # terminates before the script has been consumed. No external network.
    command = ('bash <(python3 -c \'import sys,time; f=open(sys.argv[1],"rb"); '
               '[(sys.stdout.buffer.write(b),sys.stdout.buffer.flush(),time.sleep(.001)) '
               'for b in iter(lambda:f.read(4096),b"")]\' "$1") --user-menu'
               if stream else 'bash "$1" --user-menu')
    env = dict(os.environ, QUENCH_TEST_BOOTSTRAP_PAYLOAD=str(payload),
               SSH_CONNECTION='192.0.2.1 1234 192.0.2.2 22', TMUX='fixture-tmux', QUENCH_TEST_MODE='0', TERM='dumb')
    proc = subprocess.Popen(['runuser', '-u', 'quench-bootstrap-test', '--', 'bash', '-c', command, '_', str(payload)],
                            stdin=slave, stdout=slave, stderr=slave, env=env)
    os.close(slave)
    output, replied, deadline = b'', False, time.monotonic()+30
    try:
        while time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], .2)
            if ready:
                try: chunk = os.read(master, 65536)
                except OSError as e:
                    if e.errno == errno.EIO: break
                    raise
                if not chunk: break
                output += chunk
            if b'QUENCH_PROBE_ENTER:' in output and not replied:
                os.write(master, b'continue\n'); replied = True
            if proc.poll() is not None and not ready: break
        proc.wait(timeout=3)
    finally:
        if proc.poll() is None: proc.kill(); proc.wait()
        os.close(master)
    text = output.decode(errors='replace')
    assert proc.returncode == 17, text
    assert 'QUENCH_ROOT_HANDOFF_OK' in text, text
    assert 'BrokenPipe' not in text, text
    assert set(pathlib.Path('/tmp').glob('quench-elevate.*')) == before, 'bootstrap leaked'
    print('Real sudo handoff passed:', 'stream' if stream else 'local')
PY
