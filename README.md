# RHEL Bootstrap

Register and manage RHEL 8–10 with Red Hat CDN, Satellite or SUSE Manager. RHEL 6–7 compatibility is opt-in and experimental.

## Workflow

```mermaid
flowchart TD
    A[Single host] --> C[Bootstrap]
    B[Host inventory via SSH] --> C
    C --> D[Detect RHEL version and CPU architecture]
    D --> E[Validate FQDN, DNS and hosts file]
    E --> F{Provider preflight passed?}
    F -->|No| X[Stop and report failure]
    F -->|Yes| G{Dry run?}
    G -->|Yes| Y[Report preflight result]
    G -->|No| H{Subscription provider}
    H --> I[Red Hat CDN]
    H --> J[Satellite or Capsule]
    H --> K[SUSE Manager]
    I --> L[Register or verify RHSM identity]
    J --> L
    K --> M[Bootstrap or validate Salt identity]
    L --> N[Check repositories]
    N --> O[Optional Insights and enterprise packages]
    O --> P[Optional vendor security updates]
    M --> Q[Central patch management]
    P --> R[Exit status and fleet logs]
    Q --> R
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
