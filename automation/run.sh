#!/bin/bash
set -eu
umask 077
export LC_ALL=C
root=$(cd "$(dirname "$0")/.." && pwd)
[ "$#" -ge 3 ] || { echo "Usage: bash automation/run.sh HOSTS CONFIG SSH_USER [bootstrap flags]"; exit 2; }
inventory=$1
config=$2
user=$3
shift 3
[[ "$user" =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]] || exit 2
[ -r "$inventory" ] && [ -r "$config" ] || exit 2
flags=()
for flag in "$@"; do
 case "$flag" in
 --legacy|--backport|--insights|--cdn|--enterprise|--dry-run) flags+=("$flag");;
 *) echo "Invalid flag: $flag"; exit 2;;
 esac
done
logs=$(mktemp -d "${TMPDIR:-/tmp}/rhel-bootstrap-results.XXXXXXXX")
echo "Results: $logs"
failed=0
ssh_opts=(-o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=15)
while IFS= read -r host || [ -n "$host" ]; do
 host=${host%$'\r'}
 case "$host" in ''|\#*) continue;; esac
 [[ "$host" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?)+$ ]] || { echo "Invalid inventory hostname: $host"; failed=1; continue; }
 target="$user@$host"
 if (
  set -e
  actual=$(ssh "${ssh_opts[@]}" "$target" hostname -f </dev/null)
  [ "$actual" = "$host" ] || { echo "FQDN mismatch: $actual"; exit 1; }
  remote=$(ssh "${ssh_opts[@]}" "$target" 'umask 077; mktemp -d /tmp/rhel-bootstrap.XXXXXXXX' </dev/null)
  [[ "$remote" =~ ^/tmp/rhel-bootstrap\.[a-zA-Z0-9]+$ ]] || exit 1
  trap 'ssh "${ssh_opts[@]}" "$target" "rm -rf -- $remote" </dev/null || true' EXIT
  scp "${ssh_opts[@]}" "$root/bootstrap.sh" "$target:$remote/bootstrap.sh" </dev/null
  # Config basename is not trusted as a shell argument; stage under a fixed name.
  scp "${ssh_opts[@]}" "$config" "$target:$remote/bootstrap.conf" </dev/null
  ssh "${ssh_opts[@]}" "$target" "sudo -n bash $remote/bootstrap.sh --config $remote/bootstrap.conf ${flags[*]}" </dev/null
 ) >"$logs/$host.log" 2>&1; then
  printf '%s\tOK\n' "$host" | tee -a "$logs/results.tsv"
 else
  printf '%s\tFAILED\n' "$host" | tee -a "$logs/results.tsv"
  failed=1
 fi
done < "$inventory"
exit "$failed"
