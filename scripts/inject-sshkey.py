#!/usr/bin/env python3
"""Append an SSH pubkey to root's authorized_keys on each PVE guest via serial console."""
import socket, sys, time

PUBKEY = open(sys.argv[1]).read().strip()
VMIDS = sys.argv[2].split(",")
PASSWORD = "Vm@Lab123"

def recv_until(sock, needles, timeout=30):
    sock.settimeout(0.5)
    buf = b""
    end = time.time() + timeout
    while time.time() < end:
        try:
            data = sock.recv(4096)
            if not data:
                break
            buf += data
            for n in needles:
                if n.encode() in buf:
                    return buf
        except socket.timeout:
            pass
    return buf

def send(sock, s):
    sock.sendall(s.encode())

for vmid in VMIDS:
    path = f"/var/run/qemu-server/{vmid}.serial0"
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.connect(path)
        # wake the getty / drain banner
        recv_until(s, ["login:"], 15)
        send(s, "root\n")
        out = recv_until(s, ["Password:"], 15)
        if b"Password:" not in out:
            print(f"{vmid}: no password prompt, retrying login")
            recv_until(s, ["login:"], 10)
            send(s, "root\n")
            recv_until(s, ["Password:"], 15)
        send(s, PASSWORD + "\n")
        out = recv_until(s, ["#", "$", "~ $", "lab:~"], 25)
        if b"#" not in out and b"$" not in out:
            print(f"{vmid}: login failed: {out[-200:]!r}")
            s.close()
            continue
        cmd = (
            "mkdir -p /root/.ssh && "
            f"echo '{PUBKEY}' >> /root/.ssh/authorized_keys && "
            "chmod 700 /root/.ssh && chmod 600 /root/.ssh/authorized_keys && "
            "echo __KEY_OK__\n"
        )
        send(s, cmd)
        out = recv_until(s, ["__KEY_OK__"], 20)
        print(f"{vmid}: {'OK' if b'__KEY_OK__' in out else 'FAIL ' + repr(out[-200:])}")
        # also install qemu-guest-agent if present, enable sshd
        send(s, "systemctl enable --now qemu-guest-agent ssh 2>/dev/null; echo __DONE__\n")
        recv_until(s, ["__DONE__"], 15)
        s.close()
    except Exception as e:
        print(f"{vmid}: error {e}")
