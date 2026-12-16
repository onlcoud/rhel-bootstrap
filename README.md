# RHEL Satellite bootstrap

Initial implementation (pre-release). Targets RHEL 8–10 and opt-in legacy RHEL 6–7. Actual support depends on Satellite/Capsule version, client packages, TLS compatibility and entitlements. No live integration testing has been performed.

Copy satellite.conf.example to a root-only configuration file, supply a trusted Satellite CA obtained out of band, then run `sudo bash bootstrap.sh --config satellite.conf --dry-run`. Remove `--dry-run` to register. Existing registration to another server is refused. The initial implementation uses the consumer RPM and subscription-manager path; modern global registration is not yet implemented. Verify this path against your Satellite version before use.

`--legacy` permits older clients; it does not restore vendor support. `--backport` applies available vendor security updates from configured repositories, not custom source patches. Review Content Views, errata, maintenance windows and backups before enabling it. No TLS bypass is provided. Never commit real activation keys or internal configuration. RHEL 6 is experimental and may require an older compatible Satellite.

Production acceptance requires VM tests for each major version, live Satellite registration, repository validation, and security review. Dry-run checks connectivity but does not validate activation keys.
