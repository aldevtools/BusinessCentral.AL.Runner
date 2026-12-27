Code map of the crate `al-host`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-host

- `inproc.rs`: In-process stand-ins for a closed set of .NET… Entry: `wrap`.
- `inproc/math.rs`: Exact decimal `System.Math` members and `TimeSpan.FromTicks`.
- `inproc/regex.rs`: Rebuilt Regex objects. Entry: `key`.
- `dotnet.rs`: `DotNet` provider seam (ADR-014 section 2). Entry: `DotNetType`.
- `render.rs`: Report renderer seam: `ReportRenderer`.
- `lib.rs`: Host seam: clock, identity, client type, file system. Entry: `Clock`.
- `testdata.rs`: Test data capability: `TableProvider`, `Cell`. Entry: `TableProvider`.
- `license.rs`: BC license file: `parse`. Entry: `parse`.
- `random.rs`: .NET's seeded `System.Random` for `Random` and `Randomize`. Entry: `NetRandom`.
- `seed.rs`: Run seed's derivations per test method: `derive`.
