#!/usr/bin/env python3
"""Type commands into a PVE VM's VGA console via qm sendkey (for CHR/RouterOS)."""
import subprocess, sys, time

VMID = sys.argv[1]
CMDS = sys.argv[2:]

KEYMAP = {
    '/': 'slash', '.': 'dot', '-': 'minus', '=': 'equal', ':': 'shift-semicolon',
    '_': 'shift-minus', '?': 'shift-slash', '!': 'shift-1', '@': 'shift-2',
    '#': 'shift-3', '$': 'shift-4', '%': 'shift-5', '^': 'shift-6', '&': 'shift-7',
    '*': 'shift-8', '(': 'shift-9', ')': 'shift-0', '+': 'shift-equal',
    ';': 'semicolon', ',': 'comma', "'": 'apostrophe', '"': 'shift-apostrophe',
    '[': 'bracket_left', ']': 'bracket_right', '{': 'shift-bracket_left', '}': 'shift-bracket_right',
    '\\': 'backslash', '|': 'shift-backslash', '~': 'shift-backquote', '`': 'backquote',
    '<': 'shift-comma', '>': 'shift-dot', ' ': 'spc',
}

def key_for(ch):
    if ch.isalnum():
        return ch.lower()
    return KEYMAP.get(ch)

def send_keys(text):
    # qm sendkey accepts multiple keys in one call
    keys = []
    for ch in text:
        k = key_for(ch)
        if k is None:
            print(f"WARN: no keymap for {ch!r}")
            continue
        keys.append(k)
    keys.append('ret')
    for i in range(0, len(keys), 20):
        subprocess.run(['qm', 'sendkey', VMID] + keys[i:i+20], capture_output=True)
        time.sleep(0.15)

def press(*keys):
    subprocess.run(['qm', 'sendkey', VMID] + list(keys), capture_output=True)
    time.sleep(0.3)

if __name__ == '__main__':
    # wake console
    press('ret')
    time.sleep(2)
    # login: admin / blank password
    send_keys('admin')
    time.sleep(2)
    press('ret')   # blank password
    time.sleep(3)
    for cmd in CMDS:
        send_keys(cmd)
        time.sleep(3)
