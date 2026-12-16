# RHEL Satellite bootstrap

Initial implementation (pre-release). Targets RHEL 8–10 and opt-in legacy RHEL 6–7. Actual support depends on Satellite/Capsule version, client packages, TLS compatibility and entitlements. No live integration testing has been performed.

Copy satellite.conf.example to a root-only configuration file, supply a trusted Satellite CA obtained out of band, then run `sudo bash bootstrap.sh --config satellite.conf --dry-run`. Remove `--dry-run` to register. Existing registration to another server is refused. The initial implementation uses the consumer RPM and subscription-manager path; modern global registration is not yet implemented. Verify this path against your Satellite version before use.

`--legacy` permits older clients; it does not restore vendor support. `--backport` applies available vendor security updates from configured repositories, not custom source patches. Review Content Views, errata, maintenance windows and backups before enabling it. No TLS bypass is provided. Never commit real activation keys or internal configuration. RHEL 6 is experimental and may require an older compatible Satellite.

Production acceptance requires VM tests for each major version, live Satellite registration, repository validation, and security review. Dry-run checks connectivity but does not validate activation keys.

## Additional providers and subscription features

Use `suse-manager.conf.example` for SUSE Manager registration with a trusted CA and pinned manager-generated bootstrap script. Existing classic Salt clients can use the managed_minion_id setting; Salt Bundle validation remains pending. Patch these clients centrally.

Satellite clients can opt in to `--insights` to install and register insights-client where available. Confirm entitlement, supported client version, Satellite Insights connectivity and data-sharing approval first. SUSE Manager clients must configure Insights centrally; the script refuses this flag for that provider. Enabled repositories are listed after Satellite registration, but expected repository policy is not yet enforced. Simple Content Access does not require subscription attachment. Remote execution, compliance, live patching and ELS validation remain pending.

## Direct Red Hat CDN and enterprise profile

Copy cdn.conf.example to cdn.conf and restrict permissions to root. Run sudo bash bootstrap.sh --config cdn.conf --cdn --enterprise --backport --dry-run before removing dry-run. CDN registration uses the existing RHSM endpoint and activation key; it refuses migration from another endpoint. Repository enablement is governed by entitlement and activation-key configuration. expected_repos checks repository visibility, not package availability. The enterprise profile installs OpenSCAP content and RHEL system roles where available and opts into Insights telemetry; it does not apply a compliance policy or enable FIPS. Proxy setting affects HTTPS environment-aware clients only; configure RHSM and package-manager proxies separately. For Satellite, registration_script and registration_sha256 may specify a trusted locally stored manager-generated registration script; the existing consumer-RPM preflight is still required. Live patching, EUS/ELS, disconnected mode, remote execution and SUSE Manager central scheduling require separate server-side configuration and validation. No live tests have been performed.
