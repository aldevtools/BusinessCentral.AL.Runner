Code map of the crate `al-deps`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-deps

- `artifact.rs`: Dependency apps from Microsoft's artifact feed. Entry: `Cdn`.
- `build.rs`: Which Business Central build supplies the Microsoft apps. Entry: `BuildId`.
- `test_apps.rs`: Microsoft test apps of a build. Entry: `list`.
- `demo.rs`: Demo database backup of a build. Entry: `ensure_demo_backup`.
- `cache.rs`: Artifact cache (ADR-013 decision 3). Entry: `cache_root`.
- `lib.rs`: Dependency apps for the runtime (ADR-013).
- `installed.rs`: Name rule of installed apps (ADR-076 section 4). Entry: `BuildPackages::identify`.
- `license.rs`: Artifact license. Entry: `artifact_license`.
- `service_tier.rs`: BC service-tier assemblies a DotNet type needs. Entry: `ServiceTier::ensure`.
- `service_runtime.rs`: `Microsoft.NETCore.App` major a build's service… Entry: `netcore_major`.
- `render_set.rs`: What the report render process needs.
- `assembly_refs.rs`: `AssemblyRef` names of a .NET assembly.
- `emit_version.rs`: Emit version of a BC build.
- `lazy.rs`: Package whose files are not read yet. Entry: `read_lazy`.
- `load.rs`: Finding, choosing and reading the dependency apps… Entry: `parse_app_json`.
- `package.rs`: Reading an .app package: manifest, sources, resources. Entry: `Manifest`.
- `remote.rs`: ZIP archive read by byte ranges. Entry: `RemoteError`.
- `select.rs`: Which package satisfies each dependency. Entry: `DepDecl`.
- `version.rs`: App version numbers.
- `zip.rs`: Small ZIP reader over a byte slice. Entry: `ZipError`.
