# Unreleased notes

Changes a user or a tool must know about, for the next numbered release. Each item is a "- " line under its heading.
The Release workflow (`release-tag.yml`) adds this file, at the tag, to the release notes when it lists an item. After
the release, a pull request empties the lists (`docs/releasing.md`, section 2).

## Behavior changes under protocol v2

`al-runner serve` keeps `protocolVersion` 2. The `capabilities` command names each change (ADR-028, amendment
2026-12-04).

## Behavior changes

- `Session.ApplicationIdentifier()` now answers 'FIN' by default, and `Environment Information`'s `IsOnPrem()` answers No. That is what a Business Central sandbox answers. With `--environment onprem` they answer 'NAV' and Yes (issue 12168).
