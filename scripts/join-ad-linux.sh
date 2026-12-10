#!/bin/bash
# Ingresa uma VM Linux (Debian/Ubuntu) no domínio lab.local via adcli + SSSD.
# Uso: DC_IP=192.168.122.10 ADMIN_PASS='Lab@Win2026' ./join-ad-linux.sh
set -euo pipefail

DC_IP="${DC_IP:?defina DC_IP}"
DOMAIN="${DOMAIN:-lab.local}"
REALM="${REALM:-LAB.LOCAL}"
ADMIN="${ADMIN:-Administrator}"
ADMIN_PASS="${ADMIN_PASS:?defina ADMIN_PASS}"

echo "== DNS -> $DC_IP =="
IFACE=$(ip route get 1.1.1.1 2>/dev/null | awk '{print $5; exit}')
if command -v resolvectl >/dev/null && [ -n "${IFACE:-}" ]; then
  mkdir -p /etc/systemd/resolved.conf.d
  cat >/etc/systemd/resolved.conf.d/ad.conf <<EOF
[Resolve]
DNS=$DC_IP
Domains=~$DOMAIN
EOF
  systemctl restart systemd-resolved || true
  resolvectl dns "$IFACE" "$DC_IP" || true
  resolvectl domain "$IFACE" "~$DOMAIN" || true
fi

echo "== Pacotes =="
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq realmd sssd sssd-tools libnss-sss libpam-sss adcli krb5-user \
  packagekit samba-common-bin oddjob oddjob-mkhomedir

echo "== Join $DOMAIN =="
if ! echo "$ADMIN_PASS" | adcli testjoin -U "$ADMIN" --stdin-password >/dev/null 2>&1; then
  echo "$ADMIN_PASS" | adcli join "$DOMAIN" -U "$ADMIN" --stdin-password \
    --domain-controller "$DC_IP" --computer-name "$(hostname -s | tr '[:lower:]' '[:upper:]')"
fi

echo "== SSSD =="
cat >/etc/sssd/sssd.conf <<EOF
[sssd]
services = nss, pam
domains = $DOMAIN
config_file_version = 2

[domain/$DOMAIN]
id_provider = ad
auth_provider = ad
access_provider = ad
ad_domain = $DOMAIN
krb5_realm = $REALM
realmd_tags = manages-system joined-with-adcli
cache_credentials = True
krb5_store_password_if_offline = True
default_shell = /bin/bash
ldap_id_mapping = True
use_fully_qualified_names = False
fallback_homedir = /home/%u
EOF
chmod 600 /etc/sssd/sssd.conf
systemctl enable sssd
systemctl restart sssd
pam-auth-update --enable mkhomedir --force || true

echo "== Teste =="
id alice
getent passwd alice
echo "JOIN_OK"
