#!/usr/bin/env python3
"""Exercise the shipped embedded engine on fake account DBs; no host mutations."""
import contextlib
import datetime
import io
import os
import pathlib
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import yaml

ROOT = pathlib.Path(__file__).resolve().parents[1]
MODULE = (ROOT / 'src/modules/user-rename.sh').read_text()
CODE = MODULE.split("<<'QUENCH_RENAME_PY'\n", 1)[1].split('\nQUENCH_RENAME_PY\n', 1)[0]
NS = {'__name__': 'quench_rename_fixture'}
exec(compile(CODE, str(ROOT / 'src/modules/user-rename.sh'), 'exec'), NS)
Rename, RenameError = NS['Rename'], NS['RenameError']

class Fixture(Rename):
    def __init__(self, root):
        super().__init__(root)
        self.calls, self.busy, self.leftovers = [], [], []
        self.failure = None
        self.after_failure = None
        self.hook = None
        for path in ('/etc/sudoers.d', '/etc/ssh/sshd_config.d', '/etc/cloud/cloud.cfg.d',
                     '/etc/systemd/system', '/home/alice/.ssh', '/var/lib/quench'):
            self.p(path).mkdir(parents=True)
        self.put('/etc/passwd', 'root:x:0:0:root:/root:/bin/bash\nalice:x:1000:1000:Alice:/home/alice:/bin/bash\n')
        self.put('/etc/shadow', 'root:!:19000:0:99999:7:::\nalice:$hash:19000:0:99999:7:::\n', 0o600)
        self.put('/etc/group', 'root:x:0:\nsudo:x:27:alice\nalice:x:1000:\n')
        self.put('/etc/gshadow', 'root:*::\nsudo:*::alice\nalice:!::\n', 0o600)
        self.put('/etc/subuid', 'alice:100000:65536\n')
        self.put('/etc/subgid', 'alice:100000:65536\n')
        self.put('/etc/login.defs', 'UID_MIN 1000\nUID_MAX 60000\n')
        self.put('/etc/sudoers', 'root ALL=(ALL:ALL) ALL\n%sudo ALL=(ALL:ALL) ALL\n@includedir /etc/sudoers.d\n', 0o440)
        self.put('/etc/sudoers.d/90-cloud-init-users', '# Created by cloud-init\nalice ALL=(ALL) NOPASSWD:ALL\n', 0o440)
        self.put('/etc/ssh/sshd_config', 'Include /etc/ssh/sshd_config.d/*.conf\nUsePAM yes\nPubkeyAuthentication yes\n')
        self.put('/etc/cloud/cloud.cfg', 'users:\n  - default\nsystem_info:\n  default_user:\n    name: alice\n    lock_passwd: true\n')
        self.put('/home/alice/.ssh/authorized_keys', 'ssh-ed25519 Zml4dHVyZQ== test\n', 0o600)
        self.ssh_cfg = 'usepam yes\npubkeyauthentication yes\nauthorizedkeysfile .ssh/authorized_keys .ssh/authorized_keys2\nauthorizedkeyscommand none\nauthenticationmethods any\n'
        self.setup()

    def put(self, name, data, mode=0o644):
        path = self.p(name)
        path.parent.mkdir(parents=True, exist_ok=True)
        if path.exists():
            path.chmod(path.stat().st_mode | 0o200)
        path.write_text(data)
        path.chmod(mode)

    def rows(self, db):
        return [l.split(':') for l in self.p('/etc/' + db).read_text().splitlines()]

    def write_rows(self, db, rows):
        self.p('/etc/' + db).write_text(''.join(':'.join(r) + '\n' for r in rows))

    def home_owner(self, home, uid):
        # Test files belong to the developer/CI user; IDs in fake passwd do not.
        self.plain(self.p(home), directory=True)

    def mailbox(self, old, new, uid):
        # Same fixture ownership distinction as home_owner, while exercising
        # the real mailbox validation/move logic on real temporary files.
        return super().mailbox(old, new, self.owner)

    def run(self, *args, missing=False):
        self.calls.append(args)
        if self.hook:
            self.hook(args)
        if self.failure and args[:len(self.failure)] == self.failure:
            self.failure = None
            raise RenameError('injected before ' + args[0])
        result = self.fake_run(args)
        if self.after_failure and args[:len(self.after_failure)] == self.after_failure:
            self.after_failure = None
            raise RenameError('injected after ' + args[0])
        return result

    def fake_run(self, args):
        if args == ('cloud-init', 'status', '--long'):
            return self.cloud_status
        if args[0] == 'getent':
            rows = self.rows(args[1])
            if len(args) == 3:
                rows = [r for r in rows if r[0] == args[2]]
            return ''.join(':'.join(r) + '\n' for r in rows)
        if args[0] == 'id':
            row = next(r for r in self.rows('passwd') if r[0] == args[2])
            return ' '.join(sorted({row[3]} | {r[2] for r in self.rows('group') if args[2] in r[3].split(',')}))
        if args[0] == 'ps':
            return ''.join('123 %s %s bash\n' % (u, u) for u in self.busy)
        if args[0] == 'sshd':
            return self.ssh_cfg if '-T' in args else ''
        if args[0] in ('ssh-keygen', 'visudo', 'runuser', 'sudo'):
            return ''
        if args[0] == 'find':
            return '\n'.join(str(self.p(p)) for p in self.leftovers)
        if args[0] == 'usermod':
            user = args[-1]
            if args[1] == '-e':
                rows = self.rows('shadow')
                for row in rows:
                    if row[0] == user:
                        row[7] = args[2]
                self.write_rows('shadow', rows)
            else:
                new, home = args[2], args[4]
                # Debian 12's usermod does not rename subordinate ID entries.
                for db in ('passwd', 'shadow'):
                    rows = self.rows(db)
                    for row in rows:
                        if row[0] == user:
                            row[0] = new
                            if db == 'passwd':
                                row[5] = home
                    self.write_rows(db, rows)
                for db in ('group', 'gshadow'):
                    rows = self.rows(db)
                    for row in rows:
                        row[3] = ','.join(new if member == user else member for member in row[3].split(','))
                    self.write_rows(db, rows)
            return ''
        if args[0] == 'groupmod':
            for db in ('group', 'gshadow'):
                rows = self.rows(db)
                for row in rows:
                    if row[0] == args[-1]:
                        row[0] = args[2]
                self.write_rows(db, rows)
            return ''
        if args[0] == 'useradd':
            name = args[-1]
            uid = max(int(r[2]) for r in self.rows('passwd')) + 1
            comment = args[args.index('-c') + 1]
            expiry = str((datetime.date.fromisoformat(args[args.index('-e') + 1]) - datetime.date(1970, 1, 1)).days)
            for db, row in [('passwd', [name, 'x', str(uid), str(uid), comment, '/home/' + name, '/bin/bash']),
                            ('shadow', [name, '!', '19000', '0', '99999', '7', '', expiry, '']),
                            ('group', [name, 'x', str(uid), '']), ('gshadow', [name, '!', '', ''])]:
                self.write_rows(db, self.rows(db) + [row])
            rows = self.rows('group')
            next(r for r in rows if r[0] == 'sudo')[3] += ',' + name
            self.write_rows('group', rows)
            self.p('/home/' + name).mkdir()
            return ''
        if args[0] == 'userdel':
            name = args[-1]
            for db in ('passwd', 'shadow', 'subuid', 'subgid'):
                self.write_rows(db, [r for r in self.rows(db) if r[0] != name])
            for db in ('group', 'gshadow'):
                rows = self.rows(db)
                for row in rows:
                    row[3] = ','.join(m for m in row[3].split(',') if m != name)
                self.write_rows(db, rows)
            shutil.rmtree(self.p('/home/' + name))
            return ''
        if args[0] == 'groupdel':
            for db in ('group', 'gshadow'):
                self.write_rows(db, [r for r in self.rows(db) if r[0] != args[-1]])
            return ''
        raise AssertionError('Unmocked host command: ' + repr(args))

class Tests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='quench-test-rename-')
        self.addCleanup(self.tmp.cleanup)
        self.e = Fixture(self.tmp.name)
        self.out = io.StringIO()
        redirect = contextlib.redirect_stdout(self.out)
        redirect.__enter__()
        self.addCleanup(redirect.__exit__, None, None, None)

    def plan(self, move=True):
        return self.e.plan('alice', 'boyang', move, 'root')

    def temp(self):
        with patch.object(NS['os'], 'chown'):
            self.e.temp_create('alice', 'ssh-ed25519 Zml4dHVyZQ== test')
        return next(r for r in self.e.records() if r['id'].startswith('maint-'))

    def assert_original(self, ident):
        rec = self.e.load(ident)
        self.assertEqual(rec['status'], 'rolled-back')
        self.e.verify(rec, restored=True)
        self.assertIn('name: alice', self.e.p('/etc/cloud/cloud.cfg').read_text())

    def test_uid_gid_password_keys_and_cloud_sudo_preserved(self):
        ident = self.plan()
        before = self.e.load(ident)['account']
        self.e.apply(ident, 'root')
        self.assertEqual(self.e.account('boyang'), dict(before, name='boyang', home='/home/boyang'))
        self.assertFalse(self.e.p('/home/alice').exists())
        self.assertIn('name: boyang', self.e.p('/etc/cloud/cloud.cfg').read_text())
        self.assertIn('boyang ALL=(ALL)', self.e.p('/etc/sudoers.d/90-cloud-init-users').read_text())
        self.assertEqual(self.e.p('/etc/subuid').read_text(), 'boyang:100000:65536\n')

    def test_keep_home(self):
        ident = self.plan(False)
        self.e.apply(ident, 'root')
        self.assertEqual(self.e.account('boyang')['home'], '/home/alice')

    def test_missing_or_empty_keys_explain_next_step_without_mutation(self):
        key = self.e.p('/home/alice/.ssh/authorized_keys')
        for content in (None, '', '\n # comment only\n\t\n'):
            with self.subTest(content=content):
                if content is None:
                    key.unlink()
                else:
                    key.write_text(content)
                with self.assertRaisesRegex(RenameError, '管理用户公钥'):
                    self.plan()
                self.assertIsNone(self.e.entry('boyang'))
                self.assertEqual(self.e.records(), [])
        key.unlink()
        key.parent.rmdir()
        with self.assertRaisesRegex(RenameError, '缺少公钥文件'):
            self.plan()

    @unittest.skipUnless(shutil.which('ssh-keygen'), 'needs real OpenSSH parser')
    def test_real_key_parser_and_actionable_invalid_key_message(self):
        pair = pathlib.Path(self.tmp.name) / 'test-key'
        subprocess.run(['ssh-keygen', '-q', '-t', 'ed25519', '-N', '', '-f', str(pair)], check=True)
        original = self.e.fake_run
        def real_parser(args):
            if args[0] == 'ssh-keygen':
                return Rename.run(self.e, *args)
            return original(args)
        key = self.e.p('/home/alice/.ssh/authorized_keys')
        with patch.object(self.e, 'fake_run', side_effect=real_parser):
            for data in (pair.with_suffix('.pub').read_text(),
                         'restrict,command="echo hello" ' + pair.with_suffix('.pub').read_text()):
                key.write_text(data)
                self.e.keys(self.e.account('alice'))
            key.write_text('not-a-public-key\n')
            with self.assertRaisesRegex(RenameError, '公钥是否完整') as caught:
                self.plan()
            self.assertNotIn('not-a-public-key', str(caught.exception))
            self.assertIsNone(self.e.entry('boyang'))

    def test_linked_key_is_still_rejected(self):
        key = self.e.p('/home/alice/.ssh/authorized_keys')
        key.unlink()
        key.symlink_to(self.e.p('/etc/passwd'))
        with self.assertRaisesRegex(RenameError, '符号链接'):
            self.plan()

    def test_key_change_during_validation_refused(self):
        def replace_key(args):
            if args[0] == 'ssh-keygen':
                self.e.put('/home/alice/.ssh/authorized_keys', 'changed while validating\n', 0o600)
        self.e.hook = replace_key
        with self.assertRaisesRegex(RenameError, '校验期间公钥文件发生变化'):
            self.plan()
        self.assertEqual(self.e.records(), [])

    def test_shared_primary_group_not_renamed(self):
        rows = self.e.rows('group')
        next(r for r in rows if r[0] == 'alice')[3] = 'someone'
        self.e.write_rows('group', rows)
        ident = self.plan()
        self.assertFalse(self.e.load(ident)['group'])
        self.e.apply(ident, 'root')
        self.assertIsNotNone(self.e.entry('alice', 'group'))

    def test_quench_nopasswd_filename_migrates(self):
        self.e.put('/etc/sudoers.d/91-quench-nopasswd-alice', '# Managed by Quench: passwordless sudo\nalice ALL=(ALL:ALL) NOPASSWD: ALL\n', 0o440)
        ident = self.plan()
        self.e.apply(ident, 'root')
        self.assertFalse(self.e.p('/etc/sudoers.d/91-quench-nopasswd-alice').exists())
        self.assertIn('boyang ALL', self.e.p('/etc/sudoers.d/91-quench-nopasswd-boyang').read_text())

    def test_sudo_collision(self):
        self.e.put('/etc/sudoers.d/91-quench-nopasswd-alice', 'alice ALL=(ALL) ALL\n', 0o440)
        self.e.put('/etc/sudoers.d/91-quench-nopasswd-boyang', 'root ALL=(ALL) ALL\n', 0o440)
        with self.assertRaises(RenameError): self.plan()

    def test_refuse_current_user(self):
        with self.assertRaises(RenameError): self.e.plan('alice', 'boyang', True, 'alice')

    def test_refuse_root(self):
        with self.assertRaises(RenameError): self.e.plan('root', 'boyang', True, 'alice')

    def test_refuse_destination(self):
        with self.assertRaises(RenameError): self.e.plan('alice', 'sudo', True, 'root')

    def test_refuse_busy(self):
        self.e.busy = [1000]
        with self.assertRaises(RenameError): self.plan()

    def test_busy_after_confirmation(self):
        ident = self.plan()
        self.e.busy = [1000]
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assertEqual(self.e.load(ident)['status'], 'prepared')

    def test_database_concurrent_change(self):
        ident = self.plan()
        self.e.p('/etc/passwd').write_text(self.e.p('/etc/passwd').read_text() + 'someone:x:1010:1010::/home/someone:/bin/bash\n')
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assertIsNotNone(self.e.entry('someone'))

    def test_config_concurrent_change(self):
        ident = self.plan()
        self.e.put('/etc/sudoers.d/98-other', 'bob ALL=(ALL) ALL\n', 0o440)
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')

    def test_home_symlink(self):
        home = self.e.p('/home/alice')
        home.rename(self.e.p('/home/elsewhere'))
        home.symlink_to(self.e.p('/home/elsewhere'))
        with self.assertRaises(RenameError): self.plan()

    def test_home_destination_exists(self):
        self.e.p('/home/boyang').mkdir()
        with self.assertRaises(RenameError): self.plan()

    def test_mount_in_home(self):
        self.e.put('/proc/self/mountinfo', '1 2 0:1 / /home/alice/data rw - ext4 /dev/test rw\n')
        with self.assertRaises(RenameError): self.plan()

    def test_empty_mailbox_moves(self):
        self.e.put('/var/mail/alice', '', 0o600)
        ident = self.plan()
        self.e.apply(ident, 'root')
        self.assertTrue(self.e.p('/var/mail/boyang').is_file())
        self.assertFalse(self.e.p('/var/mail/alice').exists())

    def test_empty_mailbox_restores(self):
        self.e.put('/var/mail/alice', '', 0o600)
        ident = self.plan()
        self.e.after_failure = ('groupmod',)
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assert_original(ident)
        self.assertTrue(self.e.p('/var/mail/alice').is_file())

    def test_mailbox_with_mail_refused(self):
        self.e.put('/var/mail/alice', 'keep this mail\n', 0o600)
        with self.assertRaises(RenameError): self.plan()

    def test_custom_mailbox_layout_refused(self):
        self.e.put('/etc/login.defs', 'UID_MIN 1000\nMAIL_DIR /custom/mail\n')
        with self.assertRaises(RenameError): self.plan()

    def test_wrong_home_owner(self):
        self.e.home_owner = lambda home, uid: Rename.home_owner(self.e, home, uid)
        self.e.p('/home/alice').chmod(0o777)
        with self.assertRaises(RenameError): self.plan()

    def test_unknown_service_reference(self):
        self.e.put('/etc/systemd/system/app.service', '[Service]\nUser=alice\n')
        with self.assertRaises(RenameError): self.plan()

    def test_systemd_masks_preserved_through_rename(self):
        masks = ['/etc/systemd/system/disabled.service',
                 '/usr/lib/systemd/system/cryptdisks-early.service']
        for name in masks:
            path = self.e.p(name)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.symlink_to('/dev/null')
        ident = self.plan()
        self.e.apply(ident, 'root')
        for name in masks:
            self.assertEqual(os.readlink(self.e.p(name)), '/dev/null')

    def test_systemd_unmask_during_confirmation_refused(self):
        path = self.e.p('/etc/systemd/system/disabled.service')
        path.symlink_to('/dev/null')
        ident = self.plan()
        path.unlink()
        self.e.put('/etc/systemd/system/disabled.service', '[Service]\nUser=nobody\n')
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assertEqual(self.e.load(ident)['status'], 'prepared')

    def test_other_special_config_still_refused(self):
        self.e.p('/etc/systemd/system/invalid.service').symlink_to('/dev/zero')
        with self.assertRaises(RenameError): self.plan()

    def test_custom_sudo_rule(self):
        self.e.put('/etc/sudoers.d/custom', 'alice ALL=(root) /bin/ls\n', 0o440)
        with self.assertRaises(RenameError): self.plan()

    def test_external_sudo_include(self):
        self.e.put('/etc/sudoers.d/custom', '@include /opt/other-sudo\n', 0o440)
        with self.assertRaises(RenameError): self.plan()

    def test_cloud_custom_user_list(self):
        self.e.put('/etc/cloud/cloud.cfg.d/custom.cfg', 'users:\n  - name: alice\n')
        with self.assertRaises(RenameError): self.plan()

    def chpasswd_fixture(self, text=None, linked=False):
        rel = '/var/lib/cloud/instance/vendor-data.txt'
        if linked:
            directory = self.e.p('/var/lib/cloud/instances/i-quench-test')
            directory.mkdir(parents=True)
            self.e.p('/var/lib/cloud/instance').symlink_to('instances/i-quench-test')
        if text is None:
            text = ('#cloud-config\nchpasswd:\n  expire: false\n  users:\n'
                    '    - name: alice\n      password: "fixture-secret-do-not-log"\n      type: text\n'
                    '    - name: someone\n      password: "unrelated-secret"\n      type: text\n')
        self.e.put(rel, text, 0o600)
        return rel, text

    def disabled_cache(self):
        self.e.put('/etc/cloud/cloud-init.disabled', '')
        self.e.cloud_status = 'status: disabled\nextended_status: disabled\nboot_status_code: disabled-by-marker-file\n'
        vendor, original = self.chpasswd_fixture(linked=True)
        user = '/var/lib/cloud/instance/user-data.txt'
        data = ('#cloud-config\nusers:\n  - name: alice\nwrite_files:\n  - path: /usr/local/sbin/firstboot.sh\n'
                '    content: |\n      U=alice; P=fixture-secret\n      # login as alice\n      chgrp alice /srv/radio\n')
        self.e.put(user, data, 0o600)
        return {user: data, vendor: original}

    def test_disabled_cache_ack_required_and_no_secrets(self):
        files = self.disabled_cache()
        ident = self.plan()
        rec = self.e.load(ident)
        self.assertEqual(rec['inventory']['retained-cache'], dict(zip(files, [3, 1])))
        for rel in files:
            self.assertIn('保留缓存：' + rel, self.out.getvalue())
        self.assertNotIn('fixture-secret', self.out.getvalue())
        self.assertFalse(any(p['path'] in files for p in rec['patches']))
        with self.assertRaisesRegex(RenameError, '尚未确认'):
            self.e.apply(ident, 'root')
        self.assertFalse(any(c[0] == 'usermod' for c in self.e.calls))
        self.e.apply(ident, 'root', 'y')
        self.assertEqual(self.e.account('boyang')['uid'], 1000)
        self.assertIn('boyang ALL=', self.e.p('/etc/sudoers.d/90-cloud-init-users').read_text())
        self.assertIn('name: boyang', self.e.p('/etc/cloud/cloud.cfg').read_text())
        for rel, data in files.items():
            self.assertEqual(self.e.p(rel).read_bytes(), data.encode())

    def test_cache_prompt_requires_both_confirmations(self):
        # Exercise the shipped UI with fake account operations and real input parsing.
        shell = r"""
            export QUENCH_TEST_MODE=1
            source ./vps-quench.sh
            quench_rename_supported() { return 0; }
            user_current_actor() { echo maint; }
            user_select() { echo alice; }
            txn_write_begin() { return 0; }
            txn_write_end() { return 0; }
            audit_action() { return 0; }
            quench_rename_engine() {
                case "$1" in
                    plan) printf '%s\n' "$PREVIEW" '记录：rename-123456789abc' ;;
                    apply) echo "APPLIED $*" ;;
                esac
            }
            quench_rename_change rename
        """
        for preview, answers, expected in (
            ('保留缓存：user-data.txt', '', None),
            ('保留缓存：user-data.txt', '\nRENAME alice TO boyang\n', None),
            ('保留缓存：user-data.txt', 'y\nwrong\n', None),
            ('保留缓存：user-data.txt', 'y\nRENAME alice TO boyang\n', 'y'),
            ('普通预览', 'RENAME alice TO boyang\n', 'n'),
        ):
            with self.subTest(preview=preview, answers=answers):
                result = subprocess.run(['bash', '-c', shell], cwd=ROOT, capture_output=True,
                                        input='boyang\n\n' + answers, text=True, timeout=10, check=True,
                                        env=dict(os.environ, PREVIEW=preview))
                self.assertIn('记录：rename-', result.stdout)
                if expected:
                    self.assertIn('APPLIED apply rename-123456789abc maint ' + expected, result.stdout)
                else:
                    self.assertNotIn('APPLIED', result.stdout)

    def test_disabled_cache_unchanged_on_rollback(self):
        files = self.disabled_cache()
        ident = self.plan()
        self.e.after_failure = ('usermod', '-l')
        with self.assertRaises(RenameError): self.e.apply(ident, 'root', 'y')
        self.assert_original(ident)
        for rel, data in files.items():
            self.assertEqual(self.e.p(rel).read_bytes(), data.encode())

    def test_disabled_cache_rechecked_before_apply(self):
        files = self.disabled_cache()
        ident = self.plan()
        status = self.e.cloud_status
        for invalid in ('status: running\n', '', 'status: disabled\nboot_status_code: enabled-by-generator\n'):
            self.e.cloud_status = invalid
            with self.assertRaisesRegex(RenameError, '禁用标记'): self.e.apply(ident, 'root', 'y')
        self.e.cloud_status = status
        self.e.failure = ('cloud-init',)
        with self.assertRaisesRegex(RenameError, '无法核实'): self.e.apply(ident, 'root', 'y')
        marker = self.e.p('/etc/cloud/cloud-init.disabled')
        marker.unlink()
        with self.assertRaisesRegex(RenameError, '引用了旧用户名'): self.e.apply(ident, 'root', 'y')
        self.e.put('/etc/cloud/cloud-init.disabled', '')
        user = next(iter(files))
        self.e.put(user, files[user] + '# external edit\n')
        with self.assertRaisesRegex(RenameError, '配置变化'): self.e.apply(ident, 'root', 'y')
        self.assertFalse(any(c[0] == 'usermod' for c in self.e.calls))

    def test_disabled_cache_does_not_exempt_active_configs(self):
        self.disabled_cache()
        for rel in ('/etc/cloud/cloud.cfg.d/users.cfg', '/etc/systemd/system/app.service',
                    '/etc/sudoers.d/custom', '/etc/ssh/sshd_config.d/allow.conf', '/etc/cron.d/app'):
            self.e.put(rel, 'owner: alice\n')
            with self.assertRaisesRegex(RenameError, rel): self.plan()
            self.e.p(rel).unlink()

    def test_unsafe_disable_marker_refused(self):
        self.disabled_cache()
        marker = self.e.p('/etc/cloud/cloud-init.disabled')
        marker.chmod(0o666)
        with self.assertRaisesRegex(RenameError, '权限不安全'): self.plan()
        marker.unlink()
        marker.symlink_to('cloud.cfg')
        with self.assertRaisesRegex(RenameError, '符号链接'): self.plan()

    def test_chpasswd_username_only_migrates_preserving_bytes(self):
        for linked in (False, True):
            with self.subTest(linked=linked):
                if linked:
                    self.e.p('/var/lib/cloud/instance/vendor-data.txt').unlink()
                    self.e.p('/var/lib/cloud/instance').rmdir()
                    # Previous subtest restored the original account.
                rel, before = self.chpasswd_fixture(linked=linked)
                ident = self.plan()
                self.e.apply(ident, 'root')
                self.assertEqual(self.e.p(rel).read_text(), before.replace('name: alice', 'name: boyang'))
                self.assertNotIn('fixture-secret', self.out.getvalue())
                if linked:
                    self.assertTrue(self.e.p('/var/lib/cloud/instance').is_symlink())
                self.e.restore(self.e.load(ident))
                self.assertEqual(self.e.p(rel).read_text(), before)

    def test_chpasswd_style_variants_and_sibling_users_preserved(self):
        for text in (
            '#cloud-config\nchpasswd:\n  users:\n  - name: "alice" # login\n    password: "hash"\n',
            "#cloud-config\nchpasswd: {users: [{name: 'alice', password: 'hash'}], expire: false}\n",
            '#cloud-config\r\nchpasswd:\r\n  users:\r\n    - name: alice\r\n      password: "hash"\r\n',
        ):
            with self.subTest(text=text):
                rel, _ = self.chpasswd_fixture(text)
                ident = self.plan()
                self.e.apply(ident, 'root')
                self.assertEqual(self.e.p(rel).read_bytes(), text.replace('alice', 'boyang').encode())
                self.e.restore(self.e.load(ident))

    def test_chpasswd_unsafe_yaml_is_redacted_and_not_applied(self):
        for value in (
            'chpasswd:\n  users: [{name: alice, name: someone, password: "secret"}]\n',
            'chpasswd:\n  users: [{name: alice}, {name: boyang}]\n',
            'chpasswd:\n  users: [{name: alice}, {name: alice}]\n',
            'chpasswd:\n  users: [{name: &n alice}]\nruncmd: [*n]\n',
            'chpasswd:\n  users: [{name: alice, unsupported: secret}]\n',
            'chpasswd:\n  users: [ {name: alice, password: "secret}\n',
            'chpasswd: {users: [{name: alice}]}\nchpasswd: {users: []}\n',
        ):
            with self.subTest(value=value):
                rel, before = self.chpasswd_fixture('#cloud-config\n' + value)
                with self.assertRaises(RenameError) as caught:
                    self.plan()
                self.assertNotIn('secret', str(caught.exception))
                self.assertEqual(self.e.p(rel).read_text(), before)
                self.assertIsNone(self.e.entry('boyang'))

    def test_chpasswd_nested_text_and_other_username_references_not_migrated(self):
        for text in (
            'write_files:\n- path: /tmp/test\n  content: |\n    chpasswd:\n      users:\n        - name: alice\n',
            'chpasswd: {users: [{name: alice, password: hash}]}\nusers: [{name: alice}]\n',
            'chpasswd: {users: [{name: alice, password: /home/alice/secret}]}\n',
        ):
            with self.subTest(text=text):
                rel, before = self.chpasswd_fixture(text)
                with self.assertRaises(RenameError): self.plan()
                self.assertEqual(self.e.p(rel).read_text(), before)

    def test_chpasswd_external_edit_or_instance_retarget_stops_before_rename(self):
        rel, before = self.chpasswd_fixture(linked=True)
        ident = self.plan()
        self.e.put(rel, before + '# external edit\n')
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.e.put(rel, before)
        other = self.e.p('/var/lib/cloud/instances/i-quench-other')
        other.mkdir()
        (other / 'vendor-data.txt').write_text(before)
        instance = self.e.p('/var/lib/cloud/instance')
        instance.unlink()
        instance.symlink_to('instances/i-quench-other')
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assertIsNone(self.e.entry('boyang'))

    def test_chpasswd_escape_link_is_not_followed(self):
        target = self.e.p('/outside-cloud')
        target.mkdir()
        (target / 'vendor-data.txt').write_text('chpasswd: {users: [{name: alice}]}\n')
        link = self.e.p('/var/lib/cloud/instance')
        link.parent.mkdir(parents=True)
        link.symlink_to(target)
        with self.assertRaisesRegex(RenameError, '标准 instances'):
            self.plan()

    def test_chpasswd_missing_parser_stops_with_dependency_hint(self):
        self.chpasswd_fixture()
        with patch.dict('sys.modules', {'yaml': None}):
            with self.assertRaisesRegex(RenameError, 'python3-yaml'):
                self.plan()
        self.assertIsNone(self.e.entry('boyang'))

    def test_chpasswd_rollback_preserves_original_cache_and_password(self):
        rel, before = self.chpasswd_fixture(linked=True)
        ident = self.plan()
        self.e.failure = ('usermod', '-e', self.e.load(ident)['account']['shadow'][6], 'boyang')
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assert_original(ident)
        self.assertEqual(self.e.p(rel).read_text(), before)
        self.assertTrue(self.e.p('/var/lib/cloud/instance').is_symlink())

    def test_chpasswd_retarget_after_apply_does_not_overwrite_other_instance(self):
        rel, before = self.chpasswd_fixture(linked=True)
        ident = self.plan()
        self.e.apply(ident, 'root')
        other = self.e.p('/var/lib/cloud/instances/i-another')
        other.mkdir()
        (other / 'vendor-data.txt').write_text(before)
        link = self.e.p('/var/lib/cloud/instance')
        link.unlink()
        link.symlink_to('instances/i-another')
        with self.assertRaisesRegex(RenameError, '实例目标已变化'):
            self.e.write_patches(self.e.load(ident), restore=True)
        self.assertEqual((other / 'vendor-data.txt').read_text(), before)

    def test_cloud_debian_name_does_not_change_distro(self):
        self.e.put('/etc/cloud/cloud.cfg', 'system_info:\n  distro: debian\n  default_user:\n    name: debian\n  package_mirrors:\n    - uri: https://deb.debian.org/debian\n')
        patches, _ = self.e.references('debian', 'boyang')
        import base64
        text = base64.b64decode(next(p for p in patches if p['path'] == '/etc/cloud/cloud.cfg')['after']).decode()
        self.assertIn('name: boyang', text)
        self.assertIn('distro: debian', text)
        self.assertIn('https://deb.debian.org/debian', text)

    def test_cloud_lvm_device_name_is_not_a_user_reference(self):
        for rel in ('/var/lib/cloud/instance/user-data.txt', '/var/lib/cloud/instance/vendor-data.txt',
                    '/etc/cloud/cloud.cfg.d/disk.cfg'):
            for command in ('- [ lvextend, -l, +100%FREE, /dev/debian/root ]',
                            '- [ "lvextend", "-l", "+100%FREE", "/dev/debian/root" ]',
                            "- [ '/sbin/lvextend', '-l', '+100%FREE', '/dev/debian/root' ]"):
                with self.subTest(rel=rel, command=command):
                    data = '#cloud-config\nbootcmd:\n  ' + command + '\n'
                    self.e.put(rel, data)
                    patches, inventory = self.e.references('debian', 'boyang')
                    self.assertFalse(any(p['path'] == rel for p in patches))
                    self.assertIn(rel, inventory)
                    self.assertEqual(self.e.p(rel).read_text(), data)

    def test_lvm_exception_does_not_hide_real_user_references(self):
        rel = '/var/lib/cloud/instance/user-data.txt'
        for line in ('- [ su, debian, -c, /dev/debian/root ]',
                     '- lvextend -l +100%FREE /dev/debian/root; su debian',
                     '- [ lvextend, -l, +100%FREE, /dev/debian/root, debian ]',
                     '- [ lvextend, -l, +100%FREE, /dev/debian/root/../../home/debian ]',
                     '- [ lvextend, -l, +100%FREE, /home/debian/root ]',
                     '- [ lvextend, -l, +100%FREE, "/dev/debian/$(id)" ]',
                     '- name: debian', 'owner: debian:debian', 'path: /home/debian/start.sh'):
            with self.subTest(line=line):
                self.e.put(rel, 'bootcmd:\n  - [ lvextend, -l, +100%FREE, /dev/debian/root ]\n  ' + line + '\n')
                with self.assertRaisesRegex(RenameError, '引用了旧用户名'):
                    self.e.references('debian', 'boyang')

    def test_lvm_command_not_exempt_outside_cloud_config(self):
        self.e.put('/etc/cron.d/storage', '- [ lvextend, -l, +100%FREE, /dev/alice/root ]\n')
        with self.assertRaisesRegex(RenameError, '引用了旧用户名'):
            self.plan()

    def test_lvm_record_is_preserved_and_edits_invalidate_plan(self):
        rel = '/var/lib/cloud/instance/user-data.txt'
        data = '#cloud-config\nbootcmd:\n  - [ lvextend, -l, +100%FREE, /dev/alice/root ]\n'
        self.e.put(rel, data)
        ident = self.plan()
        self.e.put(rel, data + '# changed during confirmation\n')
        with self.assertRaisesRegex(RenameError, '配置变化'):
            self.e.apply(ident, 'root')
        self.e.put(rel, data)
        self.e.apply(ident, 'root')
        self.assertEqual(self.e.p(rel).read_text(), data)

    def test_subid_lock_not_stolen(self):
        ident = self.plan()
        self.e.put('/etc/subuid.lock', '99999\0', 0o600)
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assertEqual(self.e.p('/etc/subuid.lock').read_bytes(), b'99999\0')
        self.assertEqual(self.e.load(ident)['status'], 'recovery-required')
        self.e.p('/etc/subuid.lock').unlink()
        self.e.recover(ident, 'root')
        self.assert_original(ident)

    def test_subid_target_stale_allocation_refused(self):
        self.e.put('/etc/subuid', 'alice:100000:65536\nboyang:200000:65536\n')
        with self.assertRaises(RenameError): self.plan()

    def test_key_change_after_confirmation_refused(self):
        ident = self.plan()
        self.e.put('/home/alice/.ssh/authorized_keys', 'ssh-ed25519 Y2hhbmdlZA==\n', 0o600)
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assertEqual(self.e.load(ident)['status'], 'prepared')

    def test_crontab_blocks(self):
        self.e.put('/var/spool/cron/crontabs/alice', '* * * * * true\n')
        with self.assertRaises(RenameError): self.plan()

    def test_linger_blocks(self):
        self.e.put('/var/lib/systemd/linger/alice', '')
        with self.assertRaises(RenameError): self.plan()

    def test_ssh_match_blocks(self):
        self.e.put('/etc/ssh/sshd_config.d/match.conf', 'Match User alice\n  PasswordAuthentication no\n')
        with self.assertRaises(RenameError): self.plan()

    def test_ssh_effective_restriction(self):
        self.e.ssh_cfg += 'allowusers alice\n'
        with self.assertRaises(RenameError): self.plan()

    def test_rollback_partial_usermod(self):
        ident = self.plan()
        self.e.after_failure = ('usermod', '-l')
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assert_original(ident)

    def test_rollback_groupmod(self):
        ident = self.plan()
        self.e.after_failure = ('groupmod',)
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assert_original(ident)

    def test_rollback_config_partial_write(self):
        ident = self.plan()
        real = self.e.atomic
        def atomic(path, *args):
            if pathlib.Path(path) == self.e.p('/etc/sudoers.d/90-cloud-init-users'):
                self.e.atomic = real
                raise RenameError('write failed')
            return real(path, *args)
        self.e.atomic = atomic
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assert_original(ident)

    def test_rollback_expiration_failure(self):
        ident = self.plan()
        self.e.failure = ('usermod', '-e', '', 'boyang')
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assert_original(ident)

    def test_external_edit_preserved_and_manual_recovery(self):
        ident = self.plan()
        def hook(args):
            if args == ('usermod', '-e', '', 'boyang'):
                self.e.hook = None
                self.e.put('/etc/sudoers.d/90-cloud-init-users', 'external ALL=(ALL) ALL\n', 0o440)
                raise RenameError('concurrent edit')
        self.e.hook = hook
        with self.assertRaises(RenameError): self.e.apply(ident, 'root')
        self.assertEqual(self.e.load(ident)['status'], 'recovery-required')
        self.assertIn('external', self.e.p('/etc/sudoers.d/90-cloud-init-users').read_text())
        with self.assertRaises(RenameError): self.e.pending()
        self.e.put('/etc/sudoers.d/90-cloud-init-users', '# Created by cloud-init\nboyang ALL=(ALL) NOPASSWD:ALL\n', 0o440)
        self.e.recover(ident, 'root')
        self.assert_original(ident)

    def test_hard_interruption_recovery(self):
        ident = self.plan()
        rec = self.e.load(ident)
        rec['status'] = 'applying'
        self.e.save(rec)
        self.e.run('usermod', '-e', '1', 'alice')
        self.e.p('/home/alice').rename(self.e.p('/home/boyang'))
        self.e.recover(ident, 'root')
        self.assert_original(ident)

    def test_private_record_and_backup(self):
        ident = self.plan()
        self.e.apply(ident, 'root')
        self.assertEqual((self.e.state / (ident + '.json')).stat().st_mode & 0o777, 0o600)
        self.assertEqual((self.e.state / (ident + '-backup/shadow')).stat().st_mode & 0o777, 0o600)

    def test_temp_prepare_and_cleanup_preserve_original_uid(self):
        rec = self.temp()
        self.assertEqual(rec['uid'], 1001)
        self.e.temp_clean(rec['id'], 'alice')
        self.assertIsNone(self.e.entry(rec['name']))
        self.assertIsNone(self.e.entry(rec['name'], 'group'))
        self.assertFalse(self.e.p(rec['home']).exists())
        self.assertFalse(self.e.p(rec['rule']).exists())
        self.assertEqual(self.e.account('alice')['uid'], 1000)
        self.assertEqual(self.e.load(rec['id'])['status'], 'deleted')
        self.assertEqual(self.temp()['uid'], 1001)  # no UID high-water counter

    def test_temp_cleanup_after_rename(self):
        rec = self.temp()
        ident = self.e.plan('alice', 'boyang', True, rec['name'])
        self.e.apply(ident, rec['name'])
        self.e.temp_clean(rec['id'], 'boyang')
        self.assertEqual(self.e.account('boyang')['uid'], 1000)

    def test_temp_duplicate_refused(self):
        self.temp()
        with self.assertRaises(RenameError): self.temp()

    def test_temp_self_cleanup_refused(self):
        rec = self.temp()
        with self.assertRaises(RenameError): self.e.temp_clean(rec['id'], rec['name'])

    def test_temp_busy_cleanup_refused(self):
        rec = self.temp()
        self.e.busy = [rec['uid']]
        with self.assertRaises(RenameError): self.e.temp_clean(rec['id'], 'alice')
        self.assertIsNotNone(self.e.entry(rec['name']))

    def test_temp_external_files_refused(self):
        rec = self.temp()
        self.e.leftovers = ['/opt/owned-by-temp']
        with self.assertRaises(RenameError): self.e.temp_clean(rec['id'], 'alice')
        self.assertIsNotNone(self.e.entry(rec['name']))

    def test_temp_changed_grant_refused(self):
        rec = self.temp()
        self.e.put(rec['rule'], 'external ALL=(ALL) ALL\n', 0o440)
        with self.assertRaises(RenameError): self.e.temp_clean(rec['id'], 'alice')

    def test_temp_failed_create_keeps_record(self):
        self.e.after_failure = ('useradd',)
        with self.assertRaises(RenameError): self.temp()
        rec = self.e.records()[0]
        self.assertEqual(rec['status'], 'creation-incomplete')
        self.e.temp_clean(rec['id'], 'alice')
        self.assertEqual(self.e.load(rec['id'])['status'], 'deleted')

    def test_temp_failed_delete_revokes_grant_and_can_retry(self):
        rec = self.temp()
        self.e.failure = ('userdel',)
        with self.assertRaises(RenameError): self.e.temp_clean(rec['id'], 'alice')
        self.assertFalse(self.e.p(rec['rule']).exists())
        self.e.temp_clean(rec['id'], 'alice')
        self.assertIsNone(self.e.entry(rec['name']))

    def test_record_path_traversal_refused(self):
        with self.assertRaises(RenameError): self.e.load('../../etc/passwd')

    def test_engine_wired_into_build_and_menu(self):
        self.assertIn('src/modules/user-rename.sh', (ROOT / 'build.sh').read_text())
        self.assertIn('r|R) quench_user_rename_menu', (ROOT / 'src/modules/user-menu.sh').read_text())
        self.assertIn('txn_write_begin', MODULE)
        self.assertIn('quench_rename_change rename', MODULE)

if __name__ == '__main__':
    unittest.main(verbosity=2)
