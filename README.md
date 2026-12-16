# RHEL Bootstrap

Register and manage RHEL 8–10 with Red Hat CDN, Satellite or SUSE Manager. RHEL 6–7 compatibility is opt-in and experimental.

## Workflow

```text
Single host / SSH inventory
            |
            v
Detect RHEL version and CPU architecture
            |
Validate FQDN, DNS and /etc/hosts
            |
Provider preflight ---- Failed --> Stop
            |
         Passed
            |
Dry run? ---- Yes --> Report and exit
            |
            No
            |
   +--------+---------+
   |        |         |
  CDN   Satellite   SUSE Manager
   |        |         |
   +---+----+      Salt identity
       |              |
 RHSM registration    |
       |              |
 Repository checks    |
       |              |
 Optional Insights    |
 and security updates |
       |              |
       |       Central patching
       +------+-------+
              |
       Execution results
```

## Usage

Copy the appropriate `*.conf.example` to a private configuration file, configure trusted CA paths where required, then run:

```bash
sudo bash bootstrap.sh --config satellite.conf --dry-run
sudo bash bootstrap.sh --config satellite.conf
```

Use `cdn.conf` or `suse-manager.conf` for other providers.

| Option | Purpose |
|---|---|
| `--legacy` | Older RHEL clients |
| `--insights` | Red Hat Insights (CDN/Satellite) |
| `--enterprise` | Insights and enterprise packages (CDN/Satellite) |
| `--backport` | Vendor security updates; SUSE Manager patches centrally |
| `--dry-run` | Preflight only |

## Fleet

```bash
bash automation/run.sh automation/hosts.txt satellite.conf admin --dry-run
```

See [automation](automation/README.md) for prerequisites. Requires Bash, trusted SSH keys for fleet runs, valid FQDN and provider-specific DNS, CA and client packages. Never commit credentials.

**Status:** Pre-release; live provider and version compatibility testing pending.
