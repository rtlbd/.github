## Release

**Version:** <!-- e.g. v1.5.0 -->

## Changelog

<!-- User-facing changes, grouped. Link PRs/issues. -->
### Added
-

### Changed
-

### Fixed
-

### Breaking / upgrade notes
<!-- Env/config changes, migrations, compose changes operators must apply. Write "None" if none. -->
-

## Deploy order

<!-- Which servers, in which order, and what to check between steps. -->
1. Staging:
2. Canary server:
3. Remaining servers:

## Post-deploy checks

- [ ] Containers healthy (`docker compose ps`), no restart loops
- [ ] Health endpoint / smoke test OK on every server
- [ ] Logs free of new errors (`docker compose logs --since 15m`)
- [ ] Metrics / monitoring normal (latency, error rate)
- [ ] Git tag + GitHub release created

## Rollback plan

<!-- Previous version/image tag to redeploy, and any migration to revert. -->
