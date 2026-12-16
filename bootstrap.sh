#!/bin/bash
set -eu
umask 077
export LC_ALL=C
unset CDPATH
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH
die() { printf '%s\n' "$*" >&2; exit 1; }
insights=0
legacy=0
backport=0
dry=0
config=
while [ "$#" -gt 0 ]; do
 case "$1" in
 --config) [ "$#" -ge 2 ] || die "Missing config"; config=$2; shift ;;
 --insights) insights=1 ;;
 --legacy) legacy=1 ;;
 --backport) backport=1 ;;
 --dry-run) dry=1 ;;
 --help) echo "bash bootstrap.sh --config FILE [--legacy] [--backport] [--insights] [--dry-run]"; exit 0 ;;
 *) die "Unknown option: $1" ;;
 esac
 shift
done
[ -n "$config" ] && [ -f "$config" ] || die "Config required"
[ "$(id -u)" = 0 ] || die "Run as root"
provider=satellite
manager= bootstrap_sha256= bootstrap_path= managed_minion_id=
satellite= org= activation_key= ca_file=
while IFS='=' read -r key value || [ -n "$key" ]; do
 case "$key" in
 provider) provider=$value ;;
 manager) manager=$value ;;
 bootstrap_sha256) bootstrap_sha256=$value ;;
 bootstrap_path) bootstrap_path=$value ;;
 managed_minion_id) managed_minion_id=$value ;;
 satellite) satellite=$value ;;
 org) org=$value ;;
 activation_key) activation_key=$value ;;
 ca_file) ca_file=$value ;;
 ''|\#*) ;;
 *) die "Unknown configuration key" ;;
 esac
done < "$config"
[ -f /etc/redhat-release ] || die "Not RHEL"
grep -q '^Red Hat Enterprise Linux' /etc/redhat-release || die "Not RHEL"
major=$(sed -n 's/.*release \([0-9][0-9]*\).*/\1/p' /etc/redhat-release)
case "$major" in
 8|9|10) pm=dnf ;;
 6|7) [ "$legacy" = 1 ] || die "Legacy mode required"; pm=yum ;;
 *) die "Unsupported RHEL major" ;;
esac
enable_insights() {
 [ "$insights" = 1 ] || return 0
 [ "$major" -ge 7 ] || die "Insights unavailable for RHEL 6"
 if ! command -v insights-client >/dev/null; then
  "$pm" -y install insights-client
 fi
 insights-client --register
 insights-client --status
}
case "$provider" in
 suse-manager)
  [ "$insights" = 0 ] || die "Configure Insights centrally for SUSE Manager clients after validating entitlement and connectivity"
  [[ "$manager" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]+$ ]] || die "Invalid manager hostname"
  [ -r "$ca_file" ] || die "Trusted CA required"
  command -v curl >/dev/null || die "Missing curl"
  command -v sha256sum >/dev/null || die "Missing sha256sum"
  getent hosts "$manager" >/dev/null || die "DNS failed"
  if [ -n "$managed_minion_id" ]; then
   [ -r /etc/salt/minion_id ] && [ "$(cat /etc/salt/minion_id)" = "$managed_minion_id" ] || die "Minion identity mismatch"
   command -v salt-call >/dev/null || die "Missing salt-call"
   # Existing clients are managed centrally; do not change registration or patch locally.
   echo "Existing SUSE Manager client: verify accepted key and manager assignment centrally"
   [ "$backport" = 0 ] || echo "Schedule vendor errata through SUSE Manager"
   exit 0
  fi
  [ ! -e /etc/salt/minion_id ] && [ ! -d /etc/venv-salt-minion ] && [ ! -e /etc/sysconfig/rhn/systemid ] || die "Existing management identity; use existing-client mode or migrate manually"
  [[ "$bootstrap_path" =~ ^/pub/bootstrap/[a-zA-Z0-9._-]+\.sh$ ]] || die "Invalid bootstrap path"
  [[ "$bootstrap_sha256" =~ ^[a-fA-F0-9]{64}$ ]] || die "Pinned bootstrap SHA256 required"
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  curl --fail --silent --show-error --connect-timeout 15 --max-time 120 --cacert "$ca_file" "https://$manager$bootstrap_path" -o "$tmp/bootstrap.sh"
  printf '%s  %s\n' "$bootstrap_sha256" "$tmp/bootstrap.sh" | sha256sum -c -
  bash -n "$tmp/bootstrap.sh"
  [ "$dry" = 0 ] || exit 0
  if command -v subscription-manager >/dev/null && subscription-manager identity >/dev/null 2>&1; then
   die "Existing RHSM registration; review entitlement and migration manually"
  fi
  bash "$tmp/bootstrap.sh"
  [ "$backport" = 0 ] || echo "Schedule vendor errata through SUSE Manager"
  exit 0 ;;
 satellite) ;;
 *) die "Unknown provider" ;;
esac
[[ "$satellite" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]+$ ]] || die "Invalid Satellite hostname"
[ -n "$org" ] && [ -n "$activation_key" ] && [ -r "$ca_file" ] || die "Missing organization, activation key or trusted CA"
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
subscription-manager repos --list-enabled
"$pm" repolist
enable_insights
if [ "$backport" = 1 ]; then
 "$pm" -y update --security
fi
