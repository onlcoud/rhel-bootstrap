#!/bin/bash
set -eu
umask 077
export LC_ALL=C
unset CDPATH
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH
die() { printf '%s\n' "$*" >&2; exit 1; }
legacy=0
backport=0
dry=0
config=
while [ "$#" -gt 0 ]; do
 case "$1" in
 --config) [ "$#" -ge 2 ] || die "Missing config"; config=$2; shift ;;
 --legacy) legacy=1 ;;
 --backport) backport=1 ;;
 --dry-run) dry=1 ;;
 --help) echo "bash bootstrap.sh --config FILE [--legacy] [--backport] [--dry-run]"; exit 0 ;;
 *) die "Unknown option: $1" ;;
 esac
 shift
done
[ -n "$config" ] && [ -f "$config" ] || die "Config required"
[ "$(id -u)" = 0 ] || die "Run as root"
satellite= org= activation_key= ca_file=
while IFS='=' read -r key value || [ -n "$key" ]; do
 case "$key" in
 satellite) satellite=$value ;;
 org) org=$value ;;
 activation_key) activation_key=$value ;;
 ca_file) ca_file=$value ;;
 ''|\#*) ;;
 *) die "Unknown configuration key" ;;
 esac
done < "$config"
[[ "$satellite" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]+$ ]] || die "Invalid Satellite hostname"
[ -n "$org" ] && [ -n "$activation_key" ] && [ -r "$ca_file" ] || die "Missing organization, activation key or trusted CA"
[ -f /etc/redhat-release ] || die "Not RHEL"
grep -q '^Red Hat Enterprise Linux' /etc/redhat-release || die "Not RHEL"
major=$(sed -n 's/.*release \([0-9][0-9]*\).*/\1/p' /etc/redhat-release)
case "$major" in
 8|9|10) pm=dnf ;;
 6|7) [ "$legacy" = 1 ] || die "Legacy mode required"; pm=yum ;;
 *) die "Unsupported RHEL major" ;;
esac
for cmd in curl rpm subscription-manager "$pm"; do command -v "$cmd" >/dev/null || die "Missing dependency: $cmd"; done
getent hosts "$satellite" >/dev/null || die "DNS failed"
curl --fail --silent --show-error --connect-timeout 15 --max-time 60 --cacert "$ca_file" "https://$satellite/pub/katello-ca-consumer-latest.noarch.rpm" -o /dev/null
printf 'RHEL %s; Satellite %s; legacy=%s; security updates=%s\n' "$major" "$satellite" "$legacy" "$backport"
[ "$dry" = 0 ] || exit 0
if subscription-manager identity >/dev/null 2>&1; then
 current=$(subscription-manager config --list | sed -n 's/^[[:space:]]*hostname[[:space:]]*=[[:space:]]*//p' | head -n 1)
 [ "$current" = "$satellite" ] || die "Already registered to another server; migration must be manual"
else
 tmp=$(mktemp -d)
 trap 'rm -rf "$tmp"' EXIT
 curl --fail --silent --show-error --connect-timeout 15 --max-time 120 --cacert "$ca_file" "https://$satellite/pub/katello-ca-consumer-latest.noarch.rpm" -o "$tmp/consumer.rpm"
 rpm -Uvh "$tmp/consumer.rpm"
 subscription-manager register --org="$org" --activationkey="$activation_key"
fi
subscription-manager identity
if [ "$backport" = 1 ]; then
 "$pm" -y update --security
fi
