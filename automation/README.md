# Fleet bootstrap

Use one FQDN per line in hosts.txt. Pre-provision SSH host keys, SSH key authentication, noninteractive sudo and trusted CA files at the configured remote paths. Use one inventory/config per provider and activation key. Run `bash automation/run.sh automation/hosts.txt satellite.conf admin --dry-run` then remove dry-run after review. Sequential execution limits blast radius. Logs are private and include per-host status. Existing registration names, reverse DNS, Salt Bundle identity and server-side duplicate detection still need validation. No automatic renaming or migration.
