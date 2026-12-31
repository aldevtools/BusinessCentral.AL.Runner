---
title: "What works and what is refused"
weight: 110
---

The goal is the whole AL language. How much runs today is in the status table
below.

## The rule

A feature AL Runner does not support is refused. The test is reported as **not
run**, with the reason, and the exit code is 7 unless you pass `--allow-not-run`.
A guessed or partial behavior is never used as a stand-in. Refusal happens before
the run where possible, and mid-run otherwise.

There are two kinds of reason:

- **By design.** The surface needs a process, a network or a service tier that AL
  Runner does not have. It will stay refused.
- **Not measured yet.** AL Runner will not guess behavior that no corpus test has
  measured on real Business Central. This group shrinks as tests are added.

## Status

Measured on 2026-10-30 against the AL language test corpus (commit `2db2dbd5`). A
test counts as passing only when it passes here and passed on real Business Central.

| Business Central | Passing | Failing | Not run |
|---|---|---|---|
| 27.5 | 17065 of 19125 (89.2%) | 2 | 2058 |
| 28.5 | 17140 of 19219 (89.2%) | 2 | 2077 |
| 29.0 | 17192 of 19320 (89.0%) | 2 | 2126 |

"Failing" is a case where real Business Central passed and AL Runner gave a
different result or an error. About 480 passes on each version run through an
unprobed assumption and are counted as flagged. The numbers change with every
build; treat them as a snapshot. Most of Microsoft's own Base
Application tests do not run yet; see [Running Microsoft's tests](microsoft-tests.md#how-many-of-microsofts-tests-run).

## Runs as Business Central does

- The AL language: parsing, `#if`, type checking, overload resolution, namespaces and extensions.
- Records: create, read, update and delete; filters; keys; FlowFields; `CalcSums`;
  `SetLoadFields`; rename propagation; `TransferFields`; `RecordRef` and `FieldRef`.
- Triggers and events: table, page and codeunit triggers; integration and business
  events; subscribers; manual binding; order.
- Errors: `asserterror`, `TryFunction`, `GetLastError*`, error text and code.
- Collections and data: `List`, `Dictionary`, JSON, XML, streams, BLOBs,
  `TextBuilder`, queries (the shapes the corpus checks), XmlPort import and export.
- Reports, processing only: `Run`, `RunModal`, `Execute`, `RunRequestPage`, data
  items, the triggers from `OnPreReport` to `OnPostReport`, and the dataset as XML.
- Pages, headless: the test client opens pages, sets values, validates, runs
  actions, navigates, and drives modal pages and handlers.
- Microsoft's apps, compiled from their own source. Posting routines, validation and
  System Application modules run as written.
- Outbound HTTP, answered by an `[HttpClientHandler]` in the test. A call with no
  handler raises the error Business Central raises under `BlockOutboundRequests`.

## Replaced by something equivalent

| Surface | What AL Runner does | Where it ends |
|---|---|---|
| Tables | An in-memory store | No row locks, no other session, no SQL errors. `LockTable(false)` is refused. |
| Transactions | Snapshots. A passing test commits at its boundary. `asserterror` rolls back. | Commit order across sessions is not modeled. |
| Test data | CRONUS from the artifact, loaded per table on first touch | Only the demo company. |
| Companies | One company by default. A read of the Company table that could list other companies (`FindSet`, `IsEmpty`) is not run unless `--companies` is passed. `--companies LIST` or `all` models several, like Business Central ([Writing tests](writing-tests.md#companies)). | Microsoft's per-company tables read in another company are not run, except a few empty setup tables. |
| Identity | User `TESTUSER`, tenant `default`, one company (the session company), session 1 | Tests that probe real authentication or other users. |
| Environment | `--environment saas` (default) or `onprem` | Server topology is fixed. |
| Clock | Starts at the system time and moves forward 1 ms on every read. `Sleep(n)` moves it n ms and does not wait. | A test sees a jump, not a delay. |
| Client UI | Handlers and the `TestPage` client | No pixels, no layout, no add-ins. |
| Permissions | Everything is granted, except table data writes in a session a test lowered | A test that expects "access denied" on a read fails here. A test that lowers its own permissions is checked for table data writes; a denial that is not pinned is not run. With `--ignore-permission-mock` nothing is checked and the test is a flagged pass. A test that assigns only sets that grant everything (`SUPER`) runs, flagged until probed. |
| Task scheduler | `CanCreateTask` is false. `CreateTask` returns an id and never runs the task. | A task never executes. |
| `StartSession` | Starts nothing during an install; raises Business Central's error in a test run under `codeunit` or `test` isolation; under `disabled` (or `RequiredTestIsolation = Disabled` with `--isolation required`) runs the session's codeunit to its end inside the call and commits what it wrote | No session runs at the same time as the test. A start while the test holds an uncommitted write, an error in the session, a Timeout, another company, and reads of WorkDate, GlobalLanguage, GuiAllowed or CurrentClientType in the session are reported as not run. |
| Isolated storage | One store per app | User scopes are refused. |
| Table connections | Bookkeeping, and the `@@test@@` CRM connection | Any other connection string is refused. |

## Refused by design

| Area | Instead |
|---|---|
| Email, SMTP and Exchange | Put the send behind an AL interface and fake it in the test. |
| Cloud storage, Key Vault, external data connections | Fake the interface. |
| File upload and download dialogs (a browser round trip) | Test with streams. |
| Report layouts are not rendered. A save to PDF, Word, Excel or HTML succeeds and writes a small placeholder file of the right type. Whether the file exists and whether its length is greater than 0 answer as on Business Central; any other use of the length (the number itself, a comparison with another number) is refused. Copying its bytes works (`CopyStream`, a file, a Blob field, an e-mail attachment). Reading its content (`ReadText`, Base64, a hash, XML, Excel Buffer, Data Compression) is refused, and the test is reported as not run. A format the layout cannot give answers `false` with Business Central's `ReportUnsupportedFormat` error, for example HTML of an RDLC layout. `Report.Run`, `RunModal` and `Execute` of a report with an RDLC or Word layout run the report and write nothing; with an Excel layout they raise Business Central's `ReportUnsupportedOperation` error. A run on the system printer is refused. The XML dataset works. One exception: the HTML of a Word layout saved into a stream is Business Central's own output, made with the Word merger and HTML converter of the BC artifact (AL Runner uses only the assemblies in the BC artifact and ships none; they are fetched with the artifact, about 7 MB plus 112 MB on disk per build). This holds only for the reports, calls and datasets a probe measured (today `Report.SaveAs(Number, '', ReportFormat::Html, OutStream)` into a new UTF-8 stream, a report with one data item, no caption, request page or trigger, and either an Integer and a Text field column with two rows, or those two with a Decimal and a Date expression and one or three rows) and for layouts made only of what the measured layouts are made of (no picture, header, footer, external link, field, tab or style part); any other HTML save keeps the placeholder. | Assert on the dataset. See [Writing tests](writing-tests.md#testing-reports). |
| Web service endpoints (OData, SOAP, API) | Call the page or codeunit directly, or use `TestPage`. |
| Background jobs and the job queue running tasks | Call the code the task would run. |
| Licensing and entitlement denial paths | Use a real service tier. |
| Multi-user locking, deadlocks, SQL error behavior | Use a real service tier. |
| Windows-only .NET libraries (`System.Drawing`, imaging) | Fake the image step. |
| Apps that ship without AL source | Provide an `.app` with source. The message names the app. |

## App files and BC 29 test framework

- An app's `app.json` with a UTF-8 byte-order mark, and `.al` files in UTF-16, are
  read as the AL compiler reads them.
- The `logo` of `app.json` (a PNG) is served as the Logo of the app's Published
  Application row. A logo that is not a PNG is refused.
- Data-driven tests (`[TestDataSource]`) run with one result per case.
  `TestHandlers` and `DefaultTestHandler` callbacks run around the tests. See [Writing tests](writing-tests.md#test-framework-features-of-bc-29).

## DotNet

The core needs no .NET. AL code that uses the `DotNet` type is served by an optional
.NET 8 helper process. A closed set of pure framework members runs inside
`al-runner` and needs no helper: `StringBuilder`, `byte[]` access, `Encoding`, SHA
and MD5 hashes, and Base64 conversion.

Tests that reach any other `DotNet` call need the .NET SDK 8 or newer. The binary carries the
helper sources and builds the helper into the cache on first use. The helper then runs on
the .NET runtime of the BC build's service tier, as its runtime configuration names it: .NET 10
for BC 29 and for the BC 27 and 28 builds published from 2026-11-17, .NET 8 for earlier BC 27
and 28 builds. Service-tier DLLs built for .NET 10 (OpenXml, `System.Drawing.Common`) do not
load into .NET 8. Install that runtime too. `--dotnet-allow-roll-forward` runs the
helper on a newer major only when the one the BC version needs is not installed. Without .NET those
tests are not run, with the reason, and the exit code is 8. `--require-dotnet` turns
a missing helper into an error, for CI. Arbitrary .NET that reaches the machine
(`System.IO.File`, `System.Net`, `Process`, the registry) is refused by a policy list.

`DotNet` types of the Business Central service tier, such as
`Microsoft.Dynamics.Nav.OpenXml` (Excel export), need the service-tier DLLs of the
BC build in use. AL Runner looks for them in this order:

1. The folders you pass with `--dotnet-assembly-dir DIR`.
2. An artifact that BcContainerHelper extracted to `~/.bcartifacts.cache/sandbox`, or on
   Windows, when that folder does not exist, to `C:\bcartifacts.cache\sandbox` (BcContainerHelper's
   default there).
3. Its own artifact cache, `<cache>/artifacts/<build>/service`.

The build of the run is, in this order:

1. The build Microsoft's apps came from, when the run took them from its cache or the feed.
2. The build `--bc-version` names with four numbers. It need not be extracted or cached:
   AL Runner fetches what it needs, and with `--no-download` it says what is missing.
   The .NET version of such a build is in its runtime configuration. When that file cannot
   be read (Microsoft withdrew the build, the download fails after its retries, or
   `--no-download` is set), AL Runner takes the .NET version of the nearest known build:
   of the same build line (the third number), else the nearest line of the same major. Known
   builds are the extracted and cached ones and the ones AL Runner has measured. A warning names
   both builds and the reason, and every test that uses DotNet is a flagged pass. A measured build
   is flagged only when another build's assemblies can serve it. `--dotnet-assembly-dir` does not
   change this: its folders are searched for assemblies only.
3. With a shorter `--bc-version` (`29`, `29.1`), or with Microsoft packages on disk, a build
   of that version whose service tier can serve the run. Without `--bc-version` the version is
   the run's major, not below the `application` version of `app.json`. `System.app` names no
   version: its minor is 0 in every build of a major. Without `--bc-version`, AL Runner takes
   the build of the Microsoft apps you carry, when it is of the run's major and not below that
   `application` version. Else it takes the newest of the cached builds, the extracted builds
   and the one a feed run would choose.
4. When no such build exists, the newest extracted build of the major, and a warning says so.

A service tier can serve the run when the build is extracted, when its runtime configuration
is cached, or when downloading is allowed and Microsoft still publishes the build. A cached
one that is neither extracted nor published must name the same .NET version as the newest
extracted build, if there is one.

The .NET version the helper runs on follows that build's service tier. When that build is
not extracted and cannot serve a DLL, another extracted build of the same major on the same
.NET version still serves it, and AL Runner prints a warning that names the folder.

When neither of the first two has the DLL, AL Runner downloads it into its cache the
first time a test uses the type. It takes only that DLL and the service-tier DLLs it
references, read from Microsoft's platform artifact like the apps. For
`WorkbookWriter` that is seven files: about 2.4 MB to download, 7.9 MB on disk.
`--no-download` turns this off. Then only a platform artifact already in the cache is used.

One exception is modeled instead of refused: `System.Environment.GetEnvironmentVariable`
answers "not set" for every variable, as a Business Central container that sets none.
AL reads the answer as an empty text. AL Runner never reads your machine's environment,
so code that falls back when a variable is missing takes its fallback on every machine.
It needs no .NET helper. Every other member of `System.Environment` is refused.

## Not available yet

What is deferred, experimental, not built yet or decided against is listed in the
[Roadmap](roadmap.md).

If you hit a "not run" that none of this explains, see [Reading results](results.md).
