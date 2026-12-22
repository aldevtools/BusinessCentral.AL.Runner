# ADR-062: Permission enforcement: the session's permission sets, object grants and inherent permissions decide every access, in stages, refused where a denial is not pinned

- Status: Accepted (owner, 2026-10-31)
- Date: 2026-10-31
- Related: ADR-005 (access context on every data operation), ADR-007 (corpus is the oracle), ADR-009 (match BC where
  observable), ADR-013 (Microsoft's apps from their real source), ADR-027 (scope; section 2 "Permissions", owner
  decision 2, open decisions 3 and 15), ADR-031 (VM speed budget), ADR-060 (license-backed permissions; this ADR is the
  "later phase" of its section 6)

## Context

### What the runtime does today

- Every access is granted. The store's `AccessContext` holds company and user only; the permissions field ADR-005
  named was never built (`al-data/src/lib.rs:67`).
- `PermissionTestHelper.AddEffectivePermissionSet` (the platform class behind codeunit 131006 "Permissions Mock") is
  refused: a test that lowers its own permissions is not run (`al-vm/src/dotnet/server_classes.rs`
  `permission_helper_add_set`). Two exceptions:
  - the sets BC's test runner assigns before each test (`runner_permission_step`) are assumed to grant everything
    (assumption `runner-permission-sets-grant-all`);
  - `--ignore-permission-mock` runs the test with every access granted (assumption `permissions-not-enforced`).
- `ReadPermission` and `WritePermission` are always true (`al-vm/src/recmeta.rs:596`).
- Permission set objects are already read from source: Metadata Permission Set, Permission Set, Aggregate Permission
  Set, Metadata Permission and Expanded Permission (`al-vm/src/platform/permissions.rs`). `IncludedPermissionSets` is
  expanded. Wildcard grants (`tabledata * = RIMD`), `ExcludedPermissionSets` and tenant sets are refused.
- The license is read (ADR-060 phase 1). The Cronus license of the BC artifacts grants all five permissions directly on
  every object below the system range, so in the corpus CI and in Microsoft's CI it never denies anything.
- A few permission errors that do not come from permission sets are already raised and pinned: `TestPage.OpenNew` on a
  page that cannot insert (`pages/draft.rs`, `corpus:"LT CF Page Leads"/ApiPage_OnInsertRecordInsertsAndReturnsFalse`), writes in a page background task
  (`pages/background.rs`).

### What this costs (2026-10-31 gap queue, `decision table` row 1)

- **2,339 tests are not run** because they lower their permissions: 2,155 Microsoft tests (BC 29 run of all buckets;
  most in Tests-SMB 451, Tests-ERM 328, Tests-ERM-Finance 217, Tests-Fixed_Asset 187, Tests-Bank 126), 70 corpus tests
  per major, and 116 more through a cascade.
- **14 corpus test-library cases fail** (`al-language-testlibraries/test-framework/testpermissions`): with Tests-TestLibraries
  installed, BC lowers every test whose TestPermissions is not Disabled to D365 Full Access, and the runtime grants
  everything (BiTpDefault, BiTpRestr, BiTpNonRestr, BiTpDisMRestr, BiTpDisMNonRestr: `_Permissions` and `_Insert`;
  BiInherentPerms: InsertPlain, InherentR, ScopeEntitlements, PermissionFunctions).
- **3,568 Microsoft tests pass today only under `runner-permission-sets-grant-all`** (110 more fail). These are the
  tests that could start to fail when the runner sets are enforced.
- Outside issue 6296: `Permissions Mock.Set('SUPER')` is refused, though SUPER narrows nothing. 273 and 38 tests of two
  closed-source suites are not run for this reason only.

### How a test lowers its permissions (Microsoft's source)

- `Permissions Mock` (131006, AL, compiled from source per ADR-013): `Start` creates the `PermissionTestHelper`;
  `Assign(RoleId)` does `"Permission Set".Get(RoleId)` and then `AddEffectivePermissionSet(RoleId)`; `Set(RoleId)` is
  `Clear` + `Assign('All Objects')` + `Assign(RoleId)`; `SetExactPermissionSet(RoleId)` is `Clear` + `Assign(RoleId)`;
  `ClearAssignments` is `Clear`; `Stop` is `Dispose`. "All Objects" (131006) grants `X` on every table, report,
  codeunit, page, xmlport and query by wildcard.
- `Library - Lower Permissions` (132217) and its `SetXxx`/`AddXxx` procedures push Base Application sets (D365 BASIC,
  D365 BANKING, ...) through the mock.
- The test runner (Tests-TestLibraries 130302 "Set State Test Run" -> 132218 "Permission Test Catalog"): a method whose
  TestPermissions is Disabled starts the mock with no set (the user's own permissions); every other value starts it
  with `Set('D365 Full Access')`, then `Assign` of TEST TABLES, D365 BASIC and LOCAL where they exist
  (`the file header of corpus:"LT QC Runner Sets Tests"`). After the test it stops the mock.
- So the runtime needs only four members of the platform class: constructor, `Clear`, `Dispose`,
  `AddEffectivePermissionSet`. Everything else is Microsoft's AL.

### What the corpus pins (citations are `tests/al-language/` unless the path says otherwise)

**The model.**

1. With no set assigned (mock not started, started with none, or `ClearAssignments`), the user's own permissions
   apply, and the test user is SUPER: everything is allowed (`corpus:"Test Perm Mock Enforcement"/ClearedAssignments_TheSameInsertIsAllowed`,
   `corpus:"LT QC Runner Sets Tests"/RunnerSets_TestAppTable_NoMock`, `corpus:"Test Session Comp Info Close"/EffectivePermissions_SuperSession_HoldsTheFourDataRightsButNotExecute`).
2. With sets assigned, the session has exactly the union of those sets: an access they do not grant raises the
   permission error, one they grant goes through (`corpus:"Test Perm Mock Enforcement"/MockedSet_WithoutTheGrant_RefusesInsert, corpus:"Test Perm Mock Enforcement"/MockedSet_WithTheGrant_AllowsInsert`,
   `corpus:"LT P116 Mock Basics"/P116_ReadOnlySet, corpus:"LT P116 Mock Basics"/P116_FullSet`). The runner sets grant what D365 Full Access, D365 Basic and
   LOCAL name plus Execute on everything, nothing else (`the file header of corpus:"LT QC Runner Sets Tests", corpus:"LT QC Runner Sets Tests"/RunnerSets_TestAppTable`).
3. `Set` of a set that does not exist fails in Microsoft's AL (`"Permission Set".Get`: `The Permission Set does not
   exist. ...`, DB:RecordNotFound) and leaves the session with All Objects only (`corpus:"LT P116 Mock Basics"/P116_UnknownSet`). A tenant
   permission set cannot be assigned this way (`corpus:"LT AV Set Permission Filter"`, header).
4. **Object grants (`Permissions` property).** An object's `Permissions` property lets the code of that object use an
   indirect grant of the user. It applies to code of that object only, not to the objects it calls, and not to
   subscribers of its events:
   - codeunit with `i`, user with nothing: `IndirectInsert` error; codeunit without the property: `Insert` error
     (`corpus:"LT P116 Indirect"/P116_CodeunitWithPermissionsProperty, corpus:"LT P116 Indirect"/P116_CodeunitWithoutPermissionsProperty`);
   - codeunit with `rim`, user with `rim`: Insert, Modify and Count go through; a direct Insert or Modify from the test
     fails with `Insert`/`Modify`; a codeunit with only `r` fails the Insert with `Insert`
     (`corpus:"LT CP Permission Leads"/Indirect_WriterInsert, corpus:"LT CP Permission Leads"/Indirect_WriterModify, corpus:"LT CP Permission Leads"/Indirect_WriterCount, corpus:"LT CP Permission Leads"/Indirect_ReadOnlyWriterInsert, corpus:"LT CP Permission Leads"/Indirect_DirectInsert, corpus:"LT CP Permission Leads"/Indirect_DirectModify, corpus:"LT CP Permission Leads"/Indirect_DirectCount, corpus:"LT CP Permission Leads"/Indirect_DirectCount_EmptyTable, corpus:"LT CP Permission Leads"/Indirect_EmptySet_WriterInsert`);
   - a subscriber with the property reads; a codeunit it calls without the property fails with `Read`; one with the
     property reads (`corpus:"LT CP Permission Leads"/Subscriber_ReadInSubscriber, corpus:"LT CP Permission Leads"/Subscriber_ReadInCodeunitWithoutPermissions, corpus:"LT CP Permission Leads"/Subscriber_ReadInCodeunitWithPermissions, corpus:"LT CP Permission Leads"/Subscriber_ReadInInherentPermissionsMethod, corpus:"LT CP Permission Leads"/Subscriber_EmptySet_ReadInSubscriber, corpus:"LT CP Permission Leads"/Subscriber_ReaderCalledDirectly`);
   - the publisher table's `Permissions` property does not cover its subscriber; the subscriber's property does when
     the user has the indirect grant (`corpus:"LT CO Permission Leads"/Subscriber_NoPermissionsProperty_UserReadOnly_CO, corpus:"LT CO Permission Leads"/Subscriber_WithPermissionsProperty_UserReadOnly_CO, corpus:"LT CO Permission Leads"/Subscriber_PublisherTableHasPermissions_UserReadOnly_CO, corpus:"LT CO Permission Leads"/Subscriber_NoPermissionsProperty_UserMayModify_CO, corpus:"LT CO Permission Leads"/Subscriber_NoPermissionsProperty_NoMock_CO, corpus:"LT CO Permission Leads"/CreateTaskThenStop, corpus:"LT CO Permission Leads"/TaskScheduler_UnderMock_WithoutTaskRights_CO, corpus:"LT CO Permission Leads"/WildcardPagePermission_MetadataPermissionRows_CO, corpus:"LT CO Permission Leads"/Subscriber_WithPermissionsProperty_UserIndirectModify_CO, corpus:"LT CO Permission Leads"/Subscriber_NoPermissionsProperty_UserIndirectModify_CO`);
   - the same rule for a page action (`corpus:"LT P116 Page Perms"/P116_PageWithPermissions, corpus:"LT P116 Page Perms"/P116_PageWithoutPermissions`, code `TestWrapped:Permission` out of `Invoke`)
     and a report (`corpus:"LT P116 Rpt Qry Tests"/P116_ReportWithPermissions, corpus:"LT P116 Rpt Qry Tests"/P116_ReportWithoutPermissions`).
5. **Inherent permissions.**
   - Table property `InherentPermissions = RIMD` grants; `= R` grants read only; `InherentEntitlements` alone grants
     nothing; both together grant (`corpus:"LT P116 Inherent Perms"/P116_InherentRIMD, corpus:"LT P116 Inherent Perms"/P116_InherentR, corpus:"LT P116 Inherent Perms"/P116_NoInherent`, `corpus:"LT P116 Inherent Ents"/P116_InherentEntitlements, corpus:"LT P116 Inherent Ents"/P116_BothInherent`).
   - The `[InherentPermissions]` attribute on a procedure grants for that call and every call made from it, and ends
     when the procedure returns; scope Permissions and Both grant, Entitlements does not; `ReadPermission` and
     `WritePermission` inside it report it (`corpus:"LT CP Permission Leads"/Inherent_PlainMethod, corpus:"LT CP Permission Leads"/Inherent_PlainMethod_EmptyTable, corpus:"LT CP Permission Leads"/Inherent_AttributeMethod, corpus:"LT CP Permission Leads"/Inherent_AttributeThenPlain, corpus:"LT CP Permission Leads"/Inherent_NestedSameCodeunit, corpus:"LT CP Permission Leads"/Inherent_NestedOtherCodeunit`,
     `the file header of corpus:"LT BI IP Tests", corpus:"LT BI IP Tests"`).
   - `RequiredPermissions` on an external business event has no run-time effect (`corpus:"LT BI IP Tests"/BiIp_RequiredPermissionsRaise`).
6. **FlowFields.** `CalcFields` of a FlowField whose CalcFormula table the user cannot read fails with an
   `IndirectRead` error (code DB:ClientReadDenied), also inside `if`; a user with `r` on that table gets the value
   (`corpus:"LT CP Permission Leads"/CalcField_FieldRefIf_NoRead, corpus:"LT CP Permission Leads"/CalcField_RecordIf_NoRead, corpus:"LT CP Permission Leads"/CalcField_TryFunction_NoRead, corpus:"LT CP Permission Leads"/CalcField_RecordIf_NoRead_EmptyTable, corpus:"LT CP Permission Leads"/CalcField_IndirectRead, corpus:"LT CP Permission Leads"/CalcField_NoMock`).
7. **A read of a table with no rows raises no permission error** (Count, CalcFields, a plain read:
   `the file header of corpus:"LT CP Permission Leads", corpus:"LT CP Permission Leads"/CalcField_RecordIf_NoRead_EmptyTable, corpus:"LT CP Permission Leads"/Indirect_DirectCount_EmptyTable, corpus:"LT CP Permission Leads"/Inherent_PlainMethod_EmptyTable`). With rows, Count and FindFirst fail with `Read`
   (`corpus:"LT CP Permission Leads"/Indirect_DirectCount`, `corpus:"LT QC Runner Sets Tests"/RunnerSets_TestAppTable`). `Get` of an existing row with read granted works
   (`corpus:"LT P116 Mock Basics"/P116_ReadOnlySet`).
8. `DeleteAll` and `ModifyAll` under a read-only set raise nothing **on an empty table**; with rows they are not pinned
   (`corpus:"LT P116 Mock Basics"/P116_ReadOnlySet`; the earlier `asserterror` rolled the seed back, `:65`).
9. **ExcludedPermissionSets** subtracts per permission: Full (RIMD) excluding a set with `R` keeps Insert and loses Read
   (`corpus:"LT CP Permission Leads"/Excluded_FullSetCount, corpus:"LT CP Permission Leads"/Excluded_ExclSetCount, corpus:"LT CP Permission Leads"/Excluded_ExclSetInsert, corpus:"LT CP Permission Leads"/Excluded_EmptySetCount`).
10. **Wildcards.** `page * = X` is one Metadata Permission row with object id 0 (`corpus:"LT CO Permission Leads"/WildcardPagePermission_MetadataPermissionRows_CO`).
11. **TestPermissions** with Tests-TestLibraries: Default, Restrictive and NonRestrictive give the same D365 Full Access
    session; Disabled (on the codeunit or the method) gives the full session; the method attribute wins
    (`lt-bi-testpermissions/BiTp*.al`). Without Tests-TestLibraries nothing is lowered (the `lt-ba-testpermissions`
    variant is a Linux suspect and not asserted, `the file header of corpus:"LT BA TP Default"`).
12. **AccessByPermission**: under a read-only set, a guarded field or action is not on the TestPage (`The field with ID
    = n is not found on the page.`) (`corpus:"LT CO Permission Leads"/AccessByPermission_TestPageControls_CO`).
13. `ReadPermission`/`WritePermission`: Tenant Media under the runner sets reads Yes/No (only indirect write); a table
    no set names reads No/No (`corpus:"LT QC Runner Sets Tests"/RunnerSets_SystemTable, corpus:"LT QC Runner Sets Tests"/RunnerSets_TestAppTable`).

**Error texts and codes.** One text shape is pinned:

`Sorry, the current permissions prevented the action. (<Kind> <Id> <Name> <Operation>: <App name>)`

| Part | Pinned values | Where |
|---|---|---|
| Kind | `TableData`; `Page` (page insert, not from sets); `System` | `corpus:"LT P116 Mock Basics"/P116_ReadOnlySet`, `corpus:"LT CF Page Leads"/ApiPage_OnInsertRecordInsertsAndReturnsFalse`, `corpus:"LT P109 CheckLicenseFile"/P109_CheckLicenseFile_UnknownKeys` |
| Operation | `Read`, `Insert`, `Modify`, `Delete`, `IndirectRead`, `IndirectInsert`, `IndirectModify`; `Execute` (System only) | `corpus:"LT P116 Mock Basics"/P116_ReadOnlySet`, `corpus:"LT CP Permission Leads"/CalcField_FieldRefIf_NoRead, corpus:"LT CP Permission Leads"/Indirect_EmptySet_WriterInsert`, `corpus:"LT CO Permission Leads"/Subscriber_WithPermissionsProperty_UserReadOnly_CO` |
| App name | the app whose code makes the access: the test app for its own and system tables, `Base Application` when Base Application code reads Company Information | `corpus:"LT QC Runner Sets Tests"/RunnerSets_SystemTable`, `corpus:"LT U Property Tests"/Report_RequestPagePermissions_AndInherentPermissions` |
| Code | `DB:ClientReadDenied`, `DB:ClientInsertDenied`, `DB:ClientModifyDenied`, `DB:ClientDeleteDenied`; `DB:ExecuteObjDenied` (System); `TestWrapped:Permission` from a TestPage action | `corpus:"LT P116 Mock Basics"/P116_ReadOnlySet, corpus:"LT P116 Mock Basics"/P116_FullSet`, `corpus:"LT P109 CheckLicenseFile"/P109_CheckLicenseFile_UnknownKeys`, `corpus:"LT P116 Page Perms"/P116_PageWithPermissions` |

The operation word is `Indirect<Op>` when the object whose code runs grants `<Op>` in its `Permissions` property (the
user lacks even the indirect grant), and `<Op>` otherwise. A FlowField calculation counts as an indirect read.

**Not pinned** (needs probes, section 6): `IndirectDelete`; Rename; DeleteAll/ModifyAll with rows; RecordRef writes;
temporary records; Get of a missing key, IsEmpty, Find, FindSet, Next and CalcSums without read; reads by pages,
reports, queries and xmlports; Execute on any object kind except System (Codeunit.Run, Report.Run, Page.Run, XmlPort,
Query; never observed because `Set` always adds All Objects); the app name when one app's code touches another app's
table; whether a mock assignment survives into the next test method and through an `asserterror` rollback; role ids
declared by two apps; permission set extensions at run time; non-assignable sets assigned through the mock; any
license-caused denial (ADR-060 decision 6).

## Decision

### 1. What is enforced

**Option A: only TableData writes under test-lowered sets.** Small, all pinned, but leaves reads, Execute and the
runner sets granting everything.

**Option B: the whole model, with a per-access-kind gate.** One decision function for every access; each access kind
is switched on only when its denial shape is pinned (section 5).

**Option C: model only SUPER (issue 6296) and keep refusing the rest.** Fixes the outside issue; does not move the
2,339 tests.

**Recommendation: B.** The decision function, for an access with operation `p` on object `(kind, id)`, made by the code
of object `O` with the active inherent grants `H`:

1. **License level** `L` (ADR-060): Yes, Indirect or blank. A license denial stays refused until pinned (ADR-060
   decision 6). With the Cronus license `L` is Yes everywhere below the system range.
2. **Session level** `U`:
   - no set assigned: the user's own permissions. The test user is SUPER: `U = Yes` for everything (pin 1). Sets
     assigned to the user through Access Control other than SUPER, and other users, stay refused (ADR-027 open
     decision 15).
   - sets assigned through `PermissionTestHelper`: the best level any assigned set gives after composition (section 3),
     merged with the table's `InherentPermissions` (pin 5) and the active `[InherentPermissions]` attributes in `H`
     (scope Permissions or Both). `InherentEntitlements` and scope Entitlements add nothing (pin 5).
3. **Object grant** `G`: whether `O`'s own `Permissions` property names `p` on `(kind, id)` (any level). `O` is the
   object of the current frame only (pin 4). A FlowField calculation always counts as `G` held (pin 6).
4. **Result:** allowed when `L` allows and `U = Yes`, or when `U` is Yes or Indirect and `G` holds. Otherwise the
   pinned error: operation word `Indirect<Op>` when `G` holds, `<Op>` when not; app name = the app of `O`.

SUPER needs no special case: SUPER expands from System Application's source to `tabledata * = RIMD` plus Execute on
everything, so a session whose sets include it has `U = Yes` everywhere. When the composed sets of a session grant
every object at Yes (SUPER among them), the session is marked **unrestricted** and checks nothing; this closes issue
6296 without a flag and without guessing (pin 2 gives the union; the source gives SUPER's content).

### 2. Which access points check

| Access kind | Points | Pinned denial | Stage |
|---|---|---|---|
| TableData Insert | `Insert`, `Insert(true)`, a trigger's insert | yes (`Insert`, `IndirectInsert`) | 1 |
| TableData Modify | `Modify`, `Modify(true)` | yes (`Modify`, `IndirectModify`) | 1 |
| TableData Delete | `Delete`, `Delete(true)` | yes (`Delete`); `IndirectDelete` text not pinned | 1 (direct), 1 after probe (indirect) |
| Rename, ModifyAll, DeleteAll with rows | | no | 1 after probes P1, P2 |
| RecordRef writes, temporary records | | no | 1 after probe P6 |
| TableData Read | Count, FindFirst on a table with rows | yes (`Read`) | 2 |
| Read, other shapes | Get, Find, FindSet/Next, IsEmpty, CalcSums, SetAutoCalcFields, page/report/query/xmlport reads | no | 2 after probes P14-P18 |
| FlowField | CalcFields, FieldRef.CalcField | yes (`IndirectRead`) | 2 |
| ReadPermission / WritePermission | | partly (pins 5, 13) | 2 after probe P19 |
| Execute | Codeunit, Report, Page, XmlPort, Query, Table | only System (`DB:ExecuteObjDenied`) | 3 after probe P20 |
| AccessByPermission on page controls | | one shape (pin 12) | 3 after probe P21 |
| Effective-permission queries (`GetEffectivePermissionForObject`) | | runner sets and SUPER on TableData | 3 after probe P22 |
| Runner sets (Tests-TestLibraries) | every test whose TestPermissions is not Disabled | yes (pin 11) | 4 |
| License level with `--license` | | no | 5 (ADR-060) |

**The safety rule for every stage:** an access the decision function allows needs no probe (a direct or pinned
indirect grant allows on BC as well). A **denial** is raised only in a pinned shape; a denial in an unpinned shape is
`Signal::Unsupported` naming the access and the missing permission, so the test is not run. A guessed error text is
never raised (CLAUDE.md rule 3).

The check sits in the VM at the record, page, report and object entry points, after the store has answered where the
"no rows, no error" rule (pin 7) needs the answer. The store stays permission-free: ADR-005's `AccessContext {
permissions }` is withdrawn by this ADR, because the decision needs the call stack (`O` and `H`), which only the VM
has. This is the one seam change here.

### 3. Where each permission set's content comes from

**Option A: from source.** The permission set and permission set extension objects of every app in the run (System
Application, Base Application, Permissions Mock, test libraries, the user's apps), compiled from their real source
(ADR-013). **Option B: a table of set contents extracted once from a BC database.** Faster to start, but it would
ship Microsoft content and go stale per major.

**Recommendation: A.** The existing reader in `platform/permissions.rs` is extended:

- **Wildcards** (`tabledata * = RIMD`, `page * = X`): a per-kind default level, shown as object id 0 in Metadata
  Permission (pin 10). Needed for All Objects, SUPER (DATA) and most D365 sets.
- **IncludedPermissionSets**: already expanded; level merge is "Yes beats Indirect beats blank".
- **ExcludedPermissionSets**: subtracted per permission after the includes (pin 9); nested cases after probe P11.
- **Permission set extensions** (about 720 files in Microsoft's apps): their `Permissions` and
  `IncludedPermissionSets` merge into the extended set, for the apps in the run, after probe P10.
- **Role id lookup** for `AddEffectivePermissionSet(RoleId)`: by upper-cased Role ID among the sets of the run; a
  Role ID that two apps declare is refused until probe P9.
- **Tenant permission sets** stay out: the mock cannot assign them (pin 3); Expanded Permission keeps refusing them.
- Expanded Permission and Metadata Permission read the same composed sets, so a test that reads them and a test that
  is checked against them agree.

Composition runs once per distinct list of sets and is cached in the engine, shared by every test of the run (the
runner assigns the same five sets before thousands of tests).

### 4. Performance

- **Unrestricted session (the default, SUPER, a test that does not lower): one branch per access.** The session holds
  `Option<Rc<EffectivePermissions>>`; `None` means unrestricted. No hash, no stack walk.
- **Restricted session:** `EffectivePermissions` holds, per object kind, a wildcard level and a sorted `Vec<(u32 id,
  u16 levels)>` (5 permissions x 2 bits), looked up by binary search; for TableData of the run's own tables a dense
  array indexed by the engine's table index, built on first use. Built once per set list and cached in the engine
  (`HashMap<sorted set ids, Rc<EffectivePermissions>>`).
- **Object grants:** each object's `Permissions` property is parsed at link time into the same packed form; the frame
  already holds its object index, so `G` is one lookup, and only after `U` was not Yes.
- **Inherent attributes:** a routine with `[InherentPermissions]` pushes its grants on a small session stack on entry
  and pops them on return; routines without the attribute pay nothing. Table `InherentPermissions` is a field of the
  table definition.
- **Reads:** checked once per statement that returns a row (or a count above zero), not per row of a `Next` loop.
- Budget check before each stage merges: the perf budgets of CLAUDE.md (full corpus run, the VM test) must not move
  for an unrestricted run, and `--timings` on Tests-SMB (the bucket with the most lowered tests) is recorded in the PR.

### 5. Rollout

**Option A: an opt-in flag for everything** (ADR-027 owner decision 2). No test changes outcome unless asked; the 2,339
tests stay "not run" for every user who does not pass it.

**Option B: default on at once.** Risks false failures in the 3,568 runner-set passes on day one.

**Option C: staged, default on per stage once its gate is met.** Recommended.

Why C is safe: stages 1 to 3 change only tests that lower their own permissions, and those are **not run today**. A
test that passes today cannot start failing in those stages. Only stage 4 (the runner sets) touches tests that pass
today.

| Stage | What turns on | Tests affected | Gate before default on |
|---|---|---|---|
| 0 | Composition (wildcards, excluded, extensions); unrestricted marking; `Set('SUPER')` and any all-granting set list run as normal passes; ADR-060 license stays as is | issue 6296 suites; nothing else changes | Expanded Permission and Metadata Permission corpus cases still pass; probe P0 |
| 1 | TableData writes under test-lowered sets | the 2,339 not-run tests (partly) | probes P1-P13 merged; zero denials in an unpinned shape raised as errors |
| 2 | TableData reads, FlowFields, ReadPermission/WritePermission | same | probes P14-P19 |
| 3 | Execute, AccessByPermission, effective-permission queries | same, plus `SetExactPermissionSet` users | probes P20-P22 |
| 4 | Runner sets enforced; `runner-permission-sets-grant-all` retired | the 3,568 + 110 runner-set tests; 14 corpus test-library cases | probes P23-P25, then one **shadow run** (below) with zero unexplained differences |
| 5 | License level from `--license` | partner runs with a customer license | ADR-060 decision 6 probes (restricted license in the corpus CI) |

- **Shadow run (stage 4 gate):** the runner evaluates every check under the runner sets but grants anyway, and records
  "would deny" with the test, object, operation and which input denied. Every Microsoft test that passes in
  Microsoft's CI and would be denied is a composition or model bug, fixed before default on. A test that expects the
  denial (`asserterror` + the permission text) is the only legitimate "would deny".
- **Escape hatch:** `--permissions off` (serve: `permissions: "off"`) restores today's behavior for a run, and
  `--ignore-permission-mock` keeps its meaning (the sets a test assigns are ignored; the license and the runner
  sets still apply once their stages are on). Both are reported in the run summary.
- **Flagged passes:** a check that relies on an unprobed but Microsoft-required behavior (rule 3 exception) registers
  an assumption id, and the test is a flagged pass, as for other assumptions.
- **Reporting a denial:** BC's text unchanged, plus the diagnostic line ADR-060 section 6 describes (which input denied:
  license, sets, missing `Permissions` property).

### 6. Probes the corpus needs, by stage

Shape for all: the `corpus:"LT CP Permission Leads"` pattern (seed rows, `Permissions Mock.Start` + `Set` or `SetExactPermissionSet`,
one operation inside `asserterror` ending with an own `Error('LT .. ok <value>')`, observe text and code, restore the
mock). Own tables and own permission sets only; `TestPermissions = Disabled` on the codeunit so the runner does not
lower first. Observe on 27, 28 and 29.

**Stage 0**

- **P0 SUPER through the mock.** `Set('SUPER')` and `SetExactPermissionSet('SUPER')`: insert into an own table, direct
  insert into G/L Entry, insert into Tenant Media, `ReadPermission`/`WritePermission` of each, and
  `"User Permissions".GetEffectivePermission` for TableData, Codeunit, Page and Report. Observe: no error, Yes
  everywhere (or the differences).

**Stage 1 (writes)**

- **P1 Rename.** Set with R; RIM; RIMD on a table with rows: `Rename`. Observe text, code, the row after.
- **P2 DeleteAll/ModifyAll with rows.** Set with R; with RI: `DeleteAll()`, `DeleteAll(true)`, `ModifyAll(f, v)`,
  `ModifyAll(f, v, true)` on 2 rows, and on a filter that matches 0 rows of a non-empty table. Observe error or not,
  rows after.
- **P3 Trigger writes.** Table A with `OnInsert`/`OnModify`/`OnDelete` writing table B; A with and without
  `Permissions = tabledata B = imd`; user set RIMD on A, `imd` on B, nothing on B: `Insert(true)`, `Modify(true)`,
  `Delete(true)` of A. Observe text, code.
- **P4 IndirectDelete and the levels.** Codeunit with `Permissions = tabledata T = d`; user with `d`, with nothing:
  `Delete`. Same for `m` with user `M` (direct) to confirm direct beats the property. Observe text, code.
- **P5 App name across apps.** Code of xapp-b reading and inserting a table of xapp-a without grant, called from a test
  in xapp-c; and a test calling xapp-b that writes its own table. Observe the `: <App name>` part.
- **P6 RecordRef and temporary.** Under a set without the grant: `RecordRef.Insert/Modify/Delete`, and the same on a
  temporary record (`Temporary = true` variable and `TableType = Temporary` table). Observe error or not.
- **P7 Frame rule for nested object code.** A codeunit with `Permissions` calling its own local procedure, a procedure
  of another codeunit through an interface, and a method of a table (table procedure) that inserts. Observe which
  frames the property covers.
- **P8 Mock state lifetime.** Test method 1 does `Start` + `Set(narrow)` and never stops; method 2 of the same codeunit
  and the first method of the next codeunit insert into the narrowed table. Also `Set` inside `asserterror`: does the
  assignment survive the rollback? Run without and with Tests-TestLibraries. Observe insert outcome, `IsStarted`.
- **P9 Role id resolution.** A role id declared in two apps (xapp-a and xapp-b) with different grants; a lower-case
  role id; a non-assignable set: `Set(...)` then an insert each grants differently. Observe which grants apply or the
  error.
- **P10 Permission set extensions.** An own `permissionsetextension` adding `tabledata T = RIMD` to an own set and to
  D365 BASIC: `Set` of each, insert into T; and the Expanded Permission rows of the extended set. Observe.
- **P11 Composition corners.** An excluded set that itself includes a set; excluding `rimd` from `RIMD`; one included
  set with `R` and another with `r` on the same table. Observe Expanded Permission rows and read/insert outcome.
- **P12 Wildcard user sets.** Own sets `tabledata * = R`, `tabledata * = r`, `tabledata * = RIMD`: read and insert an
  own table, directly and from a codeunit with `Permissions`. Observe.
- **P13 System tables under a narrow set.** `Set(own set without system grants)`: insert into Tenant Media, Isolated
  Storage (through the `IsolatedStorage` API and as a record), read AllObj, Field, Company. Observe which system
  tables are always allowed.

**Stage 2 (reads)**

- **P14 Read shapes.** Set without R, with rows and on an empty table: `Get` of an existing key and of a missing key,
  `Find('=')`, `Find('-')`, `FindLast`, `FindSet` + `Next`, `IsEmpty`, `CountApprox`, `CalcSums`, `SetLoadFields` +
  `FindFirst`, `RecordRef.FindFirst`. Observe text, code, or the RecordNotFound error.
- **P15 FlowField shapes.** `SetAutoCalcFields` + `FindFirst`; CalcFormula Lookup, Exist, Sum, Count; a FlowField read
  through a TestPage field; with `r` and with nothing on the source table.
- **P16 Queries and xmlports.** A set without R on the data item table (the existing P116 query test grants R): with
  and without the object's `Permissions = r`: `Query.Open/Read`, `XmlPort.Export`. Observe.
- **P17 Reports.** `Report.Run`/`SaveAs` whose data item table the set cannot read, with and without the report's
  `Permissions`; with a request page. Observe text, code, dataset.
- **P18 Pages.** `TestPage.OpenView`/`OpenEdit` on a source table without R (with rows); a field read; a `SetValue`
  that writes without M. Observe text and code (TestWrapped or DB).
- **P19 ReadPermission/WritePermission.** With `r`, `rimd`, `I`, `IM`, `IMD`, `RIMD`; inside an object whose
  `Permissions` names the table. Observe the two Booleans.

**Stage 3 (Execute and page effects)**

- **P20 Execute.** `SetExactPermissionSet(set with tabledata grants only, no All Objects)`: `Codeunit.Run`, a call on a
  codeunit variable, `Report.Run`, `Page.Run` and `TestPage.OpenView`, `XmlPort.Export`, `Query.Open`, a table
  procedure call; then the same with a codeunit whose `Permissions` has `codeunit X = x`. Observe text and code per
  kind, or no error.
- **P21 AccessByPermission.** Field `AccessByPermission = tabledata T = R` and `= I`, action `= codeunit C = X`, a
  request page field: under sets granting and not granting. Observe visible / not found.
- **P22 Effective-permission answers.** `"User Permissions".GetEffectivePermission` and
  `NavUserAccountHelper.GetEffectivePermissionForObject` for TableData, Table, Codeunit, Page, Report under a narrow
  mocked set and under no set (closes the `docs/probes-needed.md` row for non-TableData kinds).

**Stage 4 (runner sets, test-libraries CI leg)**

- **P23 TEST TABLES.** With Tests-TestLibraries installed: read and insert a table of a Microsoft test library and of
  the corpus test app under the runner sets (the "still wanted" part of `runner-permission-sets-grant-all`).
- **P24 D365 Full Access in practice.** Under the runner sets: direct insert into G/L Entry (text, code), a post
  through "Gen. Jnl.-Post Line" (allowed by its `Permissions`), a read of Company Information.
- **P25 Lowering on top of the runner.** A Restrictive and a default test calling `Library - Lower
  Permissions.SetO365Basic` then `AddO365Setup`: insert outcomes on a table each set grants.

Total: **26 probes** (P0-P25), 14 before stage 1 can be default on.

### 7. Out of scope

- Security filters and `SetPermissionFilter` (stay a no-op; tenant sets cannot be mocked).
- Entitlements and plans of a SaaS tenant (InherentEntitlements has no observable effect in tests, pin 5).
- Permissions of users other than the session user, and Access Control changes for the session user mid-run (ADR-027
  open decision 15 stays refused).
- License-caused denials until ADR-060 decision 6 is pinned.

## Consequences

- About 2,300 tests move from "not run" toward running in stages 1-3, without any test that passes today changing
  outcome.
- Issue 6296 closes in stage 0.
- Stage 4 fixes the 14 test-library corpus cases and retires `runner-permission-sets-grant-all`; it is the one stage
  that can turn passes into failures, so it waits for the shadow run.
- `permissions-not-enforced` stays as the meaning of `--ignore-permission-mock`.
- The store stays free of permissions; ADR-005's `permissions` field is withdrawn.
- Permission set composition from source becomes a correctness dependency for thousands of Microsoft tests; a
  composition bug shows up as a permission failure, which the shadow run and the diagnostic line (which input denied)
  make visible.
- 26 probes for the corpus writer, which must land before stages turn on.

## Decisions for the owner

1. **Scope of what is enforced:** the whole model behind per-access-kind gates (recommended), or only TableData writes,
   or only SUPER.
2. **Rollout:** staged, default on per stage once its gate is met, with `--permissions off` as the escape
   (recommended); or an opt-in flag for all stages (ADR-027 owner decision 2 as written).
3. **Stage 0 before probe P0:** ship the SUPER / unrestricted marking now, derived from the pinned union of sets and
   SUPER's source (recommended), or wait for P0.
4. **Unpinned denials:** refuse the test (recommended), or allow the access and flag the test.
5. **Seam:** withdraw ADR-005's `AccessContext { permissions }` and check in the VM (recommended), or carry
   permissions into the store.
6. **Stage 4 gate:** a shadow run over all Microsoft buckets with zero unexplained "would deny" (recommended), or
   probes P23-P25 alone.

## Stage 1 (2026-10-31)

Stage 1 is on by default: probes P1-P13 are merged in the corpus (master, PR 914, folder
`permissions/lt-y19-perm-probes/`; BC 27.5, 28.5 and 29.0 agree). What it does (`al-vm/src/permissions.rs`):

- **Write denials raise BC's error in the pinned shapes only:** Insert, Modify, Delete, Rename (as Modify), DeleteAll and
  ModifyAll (on a table with rows, whatever the filter matches; without triggers on an empty table nothing), from a
  Record or RecordRef method AL code calls, on a non-temporary record, by code of a non-extension object; Insert of a new
  key, Modify/Delete/Rename of a stored row. `Indirect<Op>` when the code's object grants the access; the app name is the
  app of the code. A temporary record is never checked (P6).
- **Every other denial refuses the test:** reads and FlowFields (stage 2), Execute (stage 3), writes the runtime makes for a
  page, report, xmlport or validation, system tables other than Tenant Media, a session whose sets are not fully composed
  (an unknown role, sets assigned on top of the test runner's sets: P25), and code of extension objects.
- **Composition:** permission set extensions merge into their set (P10); `ExcludedPermissionSets` subtracts per permission
  after the includes, an excluded set's own includes too, an excluded Indirect leaving Indirect of a Yes (P11). Unpinned
  corners (Indirect minus Indirect, a wildcard minus one object, an included set that excludes, one assigned set excluding
  what another grants) keep a lower bound and mark the session incomplete, so their denials refuse.
- **Inherent permissions** (pin 5): the table property and the `[InherentPermissions]` attributes of the routines on the
  stack merge into the session level; only Yes levels are pinned.
- The end-of-test refusal of a test that is still lowered applies only under `--permissions off`.

## Stage 2 (2026-11-02)

Reads is on by default for the shapes the corpus pins (corpus:"LT Y24 Perm Reads", corpus:"LT Y24 Perm Object Reads"; BC 27.5, 28.5, 29.0 agree):

- **ReadPermission / WritePermission** (`Session::permission_query`) answer from the sets: Read is the Read permission, Write needs
  Insert, Modify and Delete. Y24_P19_ReadWritePermission; the R, RI, RIM, RIMD and RecordRef values come from the Y75 probe
  (`corpus:"LT Y75 Perm ReadWrite"`, corpus PR 1031, not in the pin yet). A false answer for a temporary record, a system
  table, an extension object's code or a session that is not fully composed refuses the test.
- **Record reads** (`read_denied`): on a table with rows, Get of an existing key, Find, FindFirst, FindLast, FindSet, IsEmpty,
  Count and CountApprox raise `Read`, CalcSums raises `IndirectRead` (code `DB:ClientReadDenied` for both). Get of a missing key
  raises RecordNotFound as usual. On an empty table nothing raises a permission error. A read that finds no row on a table that
  has rows, Next, GetBySystemId and an indirect CalcSums are not pinned and refuse.
- **FlowFields** (`permission_gate_flowfield`): CalcFields over a source table the session cannot read raises `IndirectRead` when
  the source table has rows; the fields of SetAutoCalcFields are calculated without a check. A page control over such a FlowField
  refuses (BC leaves the control off the page, Y24_P15 `testpage_field`).
- **Query.Read and XmlPort.Export** (`permission_gate_object_read`): the object's own `Permissions` property and app decide, as for
  code: without a property it needs Read (`Read` error), with `Permissions = r` the indirect grant (`IndirectRead` error).
- **A denied read in a test that reaches a part the analysis cannot follow** (a report the runtime refuses, `InherentPermissions` on a
  report for now) is refused at the read, for a test that holds a `Permissions Mock` variable. Going on would refuse the test later,
  after it changed state a later test of the codeunit reads (corpus:"LT U Property Tests"
  Report_RequestPagePermissions_AndInherentPermissions, then Query_InherentPermissions_UnderTheMock).
- **A read of an empty table of a dependency app** is refused: BC's Cronus database may hold rows there (corpus:"LT Y69 System Grants"
  Y69_SY_ReporterShapes reads Customer). The empty-table rule is pinned for tables of the app under test only.
- **Still refused**: reports (P17: BC 29 fails first on a read of Company Information by Base Application code), pages (P18:
  FormAbort:Permission on open, the SetValue save error), reads the runtime makes for validation, relations and lookups, and
  everything of stage 3.

### Decided without owner review (2026-10-31)

- **An access the sets allow runs in every stage**, also a read or a call while stages 2 and 3 are off. Section 2's safety
  rule says an allowed access needs no probe; without this, stage 1 would change no test that reads after lowering, which
  is nearly every test. Only the denials of a stage wait for its probes. Internal reads the runtime makes without a record
  method (a TableRelation check, a page's lookup) are not checked in a restricted session; BC may deny some of them, which
  would show as a failure of a test BC passes, never as a false pass of a test that expects the denial to be raised in AL.

## Amendment 1: the measured permission model (2026-11-03)

- Status: Accepted (owner, 2026-11-03). Where it differs from section 1, this amendment is the rule.
- Evidence: corpus writers Y90 (`permissions/permission-sets/`, merged in the corpus, PR 1088) and Y93
  (`permissions/wildcard-scope/`, branch `al-runtime-rs-staging-y93`, corpus PR 1095). Windows BC 27.5 and 28.5 agree on
  every asserted case; Linux 28.5 and 29.0 match. Citations are `tests/al-language/permissions/` unless the path says otherwise.
- Owner input of 2026-11-03 (points 1-5 of the permission model, and the license ceiling).

### The model, point by point

1. **No permissions means no permissions.** A user holds only what its permission sets grant. SUPER is an ordinary set that
   reaches the user through an Access Control row; it is not a property of the test user. The corpus container's session user
   has exactly one Access Control row, SUPER with scope System (`corpus:"LT Y90 Perm More2"/Y90_AccessControl_Tables`, `own_rows`). Pin 1
   of this ADR ("the test user is SUPER") is true only because of that row. The runtime should derive the session's sets from
   the Access Control rows of the user, not assume SUPER. Not measurable in the corpus today: removing the SUPER row in a test
   ends the session ("An error occurred and the transaction is stopped", then a WebSocket time-out; hand-off of writer Y90,
   not asserted). It needs a second user, which the containers do not have.
2. **Execute applies to every object kind on first touch, tables included.** Under an exact set that grants table data only:
   a table procedure gives `(Table <id> <name> Execute: <app>)`, a codeunit variable call and `Codeunit.Run` give `CodeUnit`, a
   query open `Query`, an xmlport export `XmlPort`, all with `DB:ExecuteObjDenied`; a TestPage open gives `Page <caption> has to
   close.` with `FormAbort:Permission` (`corpus:"LT Y90 Perm More1"/Y90_Exec_TableCodeunit, corpus:"LT Y90 Perm More1"/Y90_Exec_ReportPage, corpus:"LT Y90 Perm More1"/Suspect_Exec_ReportRun_FirstReportInSession`). `Report.Run` is denied first on the
   platform codeunit 44 ReportManagement, with an empty app name (`corpus:"LT Y90 Perm More1"/Y90_Exec_ReportPage`); a report therefore also needs
   `codeunit *` or Execute on codeunit 44 (`corpus:"LT Y93 Wild Scope"/Y93_Main_PerKind_B_1`, `report|W Report+Cu`).
   **Checked once per session:** the check runs when the session first loads the object. Once loaded, it is not checked
   again, whatever the sets say later. Y93 shows this through codeunit 44: after a report ran once in the session, a report
   under a set without it names the report itself, not codeunit 44 (`corpus:"LT Y93 Wild Scope"/Y93_Cross_SetInMain_A_2`, corpus:"LT Y93 Wild Scope"/Y93_Cross_SetInXapp_B_2). Which object a
   first denial names therefore depends on what ran earlier in the session (`corpus:"LT Y93 Wild Scope"/Y93_Main_PerKind_B_1`, not asserted). The
   runtime models "loaded" only for an instance made before the sets were lowered. It does not model loads across test
   codeunits. A first touch whose outcome depends on that (codeunit 44 on a report run, the global trigger subscriber of
   another app on an insert) stays refused.
3. **Tenant permission sets and changes made on the client or tenant are not modelled.** A set that exists only as Tenant
   Permission Set and Tenant Permission rows cannot be assigned through the mock: `The Permission Set does not exist.`
   (`corpus:"LT Y90 Perm More2"/Y90_TenantSet_Mock`). Adding, revoking or reducing permissions through tenant sets is out of scope (section 7).
4. **An object's `Permissions` property only lifts indirect grants.** It never adds a grant the user does not hold at least
   indirectly. Under `tabledata * = rimd` a direct insert is denied for the main app's, another app's and Base Application's
   tables; a codeunit whose `Permissions` names the table inserts (`corpus:"LT Y93 Wild Scope"/Y93_IndirectWildcard_1, corpus:"LT Y93 Wild Scope"/Y93_IndirectWildcard_2`). Without the indirect grant the
   codeunit's insert fails with `IndirectInsert` (corpus:"LT Y93 Wild Scope"/Y93_IndirectWildcard_2). The indirect level can come from the user's sets or from the
   license.
5. **The license is a ceiling (owner, 2026-11-03).** The effective level is the lower of the license level and the user's
   level, before the object grant step: `L` caps `U`, then `G` may turn an Indirect into an allowed access. A set that grants
   direct Modify on a table the license grants only indirectly has no effect. Measured so far: SUPER and a set with direct M
   modify G/L Entry directly on the Cronus container license, and an indirect-only set needs the codeunit's `Permissions`
   (`corpus:"LT Y90 Perm More2"/Y90_License_GLEntryModify`). No license entry with an indirect-only level was found yet, so the ceiling itself is not
   measured. Open: the customer-license probe (sections C2 and C3 of that request).
6. **`[InherentPermissions]` on a procedure covers only objects of its own extension.** Naming a table of another app does
   not compile: AL0720 (`tests/must-not-compile/cases/2820-inherentpermissions-base-table.al`). On an own table it grants for
   the call (`corpus:"LT Y90 Perm More1"/Y90_Exec_QueryXmlPort, corpus:"LT Y90 Perm More1"/Y90_Inherent_Procedure, corpus:"LT Y90 Perm More1"/Suspect_Inherent_Procedure`; a Linux 27.5 suspect, so a test on BC 28 and up only).
7. **Object-level `InherentPermissions`.** A codeunit with `InherentPermissions = X` runs without an Execute grant, one without
   it is denied (`corpus:"LT Y90 Perm More1"/Suspect_Inherent_Procedure`). System Application's Base64 Convert runs under any set for the same reason
   (`corpus:"LT Y93 Wild Scope"/Y93_Cross_SetInMain_B_2`), and `GetEffectivePermission` reports its Execute under every exact set
   (`corpus:"LT Y93 Wild Effective"/Y93_Eff_Exact_1`). The other object kinds with the property are not measured.
8. **A wildcard applies to the whole installation.** A wildcard grant in a set applies to every object of every app,
   whatever app declares the set: codeunit, page, table, table data, report, query, xmlport, and `system *` on system objects
   (`corpus:"LT Y93 Wild Scope"`). Base Application objects included (Calendar Management, Format Address, Units of Measure,
   Payment Terms). One kind alone works for each kind except reports (point 2).
9. **Grants add up.** An explicit lower grant next to a wildcard does not narrow it: `tabledata * = RIMD` plus `R` on one
   table still inserts; `codeunit * = X` plus `x` on one codeunit still calls it (`corpus:"LT Y93 Wild Scope"/Y93_Main_Mixed_1`).
10. **`ExcludedPermissionSets` removes one grant from a wildcard.** A set that includes all wildcards at Yes and excludes Execute
    on one codeunit and Insert on one table: that codeunit is denied, that table cannot insert but reads, every other object
    keeps the wildcard (`corpus:"LT Y93 Wild Scope"/Y93_Main_Mixed_2`); `GetEffectivePermission` gives `R-MD` on that table (`corpus:"LT Y93 Wild Effective"/Y93_Eff_Exact_7`).
    Measured: a Yes taken from a Yes wildcard. Not measured: an Indirect taken from a wildcard.
11. **A wildcard in an object's `Permissions` property does not compile** (`tests/must-not-compile/cases/2830-*`, `2831-*`).
12. **`Set`, `Assign` and `SetExactPermissionSet`.** `Set` adds Execute on all objects (All Objects), not table data; `Assign`
    adds only the named set; `SetExactPermissionSet` gives only the named set (`corpus:"LT Y93 Wild Scope"/Y93_SetAndAssign_1, corpus:"LT Y93 Wild Scope"/Y93_SetAndAssign_2`).
13. **D365 BASIC holds wildcard Execute on every object kind**, and table data only for Base Application tables
    (`corpus:"LT Y93 Wild Effective"/Y93_Eff_MicrosoftSets`). So a page whose OnOpenPage calls a codeunit of the test app opens under `Set('D365
    BASIC')`, under `SetExactPermissionSet('D365 BASIC')` alone, and with a wildcard set added (`corpus:"LT Y93 Wild Scope"/Y93_OpenPage_Neighbour`;
    runner issue 6867).
14. **A codeunit call from a page trigger under an exact set without a wildcard** ends the open (`corpus:"LT Y84 Perm Execute"`
    Y84_Exec_PageOpen; `corpus:"LT Y90 Perm OpenPage"/Suspect_Open_CodeunitStarSystemStarSet`, `cu_star_only`), even with the callee granted by name, unless the session
    also holds `codeunit *` or `system *` (`corpus:"LT Y90 Perm OpenPage"/Y90_Open_CaptionAndGrants, corpus:"LT Y90 Perm OpenPage"/Suspect_Open_CaptionAndGrants`, corpus:"LT Y90 Perm OpenPage"/Suspect_Open_CodeunitStarSystemStarSet). The text names the page's Caption
    (`corpus:"LT Y90 Perm OpenPage"/Suspect_Open_CaptionAndGrants`).
15. **Parts.** An unguarded part needs Execute on the part page and on the part page's source table (`corpus:"LT Y90 Perm Parts"/Y90_Part_ExactA, corpus:"LT Y90 Perm Parts"/Suspect_Part_ExactA, corpus:"LT Y90 Perm Parts"/Y90_Part_ExactB, corpus:"LT Y90 Perm Parts"/Suspect_Part_ExactB, corpus:"LT Y90 Perm Parts"/Y90_Part_ExactC, corpus:"LT Y90 Perm Parts"/Y90_Part_Set`,
    BC 28 and up; Windows 27.5 agrees).
16. **System tables.** Language Selection, Report Layout List and Table Relations Metadata read without a grant; NAV App
    Installed App needs `R` (`corpus:"LT Y90 Perm System"/Y90_Sys_ExactNone, corpus:"LT Y90 Perm System"/Y90_Sys_ExactR`).

### What changes in section 1

- Step 2 (session level `U`), "no set assigned": the user's own sets, from Access Control, not "the test user is SUPER".
  Until the runtime reads Access Control for the session user, it keeps the SUPER answer and names the reason
  (container user's Access Control row, point 1).
- New step between 1 and 2: `U` is capped by `L` (point 5). It matters only with `--license` (stage 5).
- Inherent permissions: the object's own `InherentPermissions = X` grants Execute for codeunits (point 7).
- Composition: exclusions may cut one object out of a Yes wildcard (point 10).
- Execute: checked once per object per session (point 2). Within one test codeunit the runtime treats an object whose instance
  was made before the sets were lowered as loaded. Everything else that depends on load order is refused.

### What it means for stage 4 (runner sets enforced)

The stage 4 shadow run (2026-11-03, 31 Microsoft buckets, hand-off of rt-perm-1103d) gave 2,142 lines and **zero** "would
deny" verdicts that the runtime can prove. Every line was "unknown":

| Unknown | Lines | What this amendment settles |
|---|---|---|
| Page open: AccessByPermission on something other than an own field or action | 1,339 | Y90 shows an actionref changes nothing (`corpus:"LT Y90 Perm ActionRef"/Y90_ActionRef_NoSetAndNone, corpus:"LT Y90 Perm ActionRef"/Y90_ActionRef_RimdIndirectCodeunit, corpus:"LT Y90 Perm ActionRef"/Y90_ActionRef_NotExact`); the runtime still refuses this shape. Next step for stage 4. |
| Page open: control and table field both state a guard | 591 | Fixed when the guards are equal (runner PR 6832, merged). |
| Record: system-table reads | 91 | Three system tables read without a grant, NAV App Installed App needs R (point 16). The rest stays unknown. |
| Record: read of an empty dependency table | 32 | Not changed. |
| Record: access the runtime makes itself, other | 23 | Not changed. |
| FlowField over a system table | 33 | Partly (point 16, `corpus:"LT Y90 Perm System"/Y90_Sys_ExactNone`). |
| Effective permission | 10 | System objects under wildcards and object-level InherentPermissions (points 7, 8). |
| WritePermission on a system table | 8 | Not changed. |

Stage 4 stays off. Two things in this amendment raise its risk, not lower it:

- With point 1, the runner sets of a test with TestPermissions other than Disabled are the whole session (D365 Full Access,
  TEST TABLES, D365 BASIC, LOCAL), not something on top of SUPER. That is what section 1 already says for stage 4.
- With point 2, a first-touch denial depends on load order across tests in BC. The runtime cannot reproduce that order, so
  stage 4 must refuse (not fail) any test whose outcome rests on a first touch that BC may have done earlier.

Gate before stage 4 goes on, in this order: (1) the 1,339 page-open shape pinned and implemented; (2) a second shadow run with
zero unexplained lines; (3) the runner reads the session user's Access Control rows (point 1).

## Conformance

- Unit tests of the decision function against every pinned case in section "What the corpus pins" (table-driven, one
  row per corpus citation).
- The corpus pass-rate report: the 70 mock cases per major and the 14 test-library cases move to passing at their stage;
  no baseline case regresses.
- `--top-refusals` shows no "permissions not enforced" reason once stage 3 is on; remaining permission refusals name an
  unpinned shape and a probe id.
- The perf budgets of CLAUDE.md unchanged for an unrestricted run.
- Stage 4: the shadow run report is attached to the PR that turns it on.

## Stage 3 (2026-11-02)

Execute is on for the shapes corpus:"LT Y24 Perm Execute" pins (BC 27.5, 28.5, 29.0 agree):

- **Codeunit.Run, a call on a codeunit variable, a report run, XmlPort.Export, Query.Open and a call of a table procedure** without
  Execute raise `Sorry, the current permissions prevented the action. (<Kind> <id> <name> Execute: <app of the calling code>)`, code
  `DB:ExecuteObjDenied` (kinds `CodeUnit`, `Report`, `XmlPort`, `Query`, `Table`). Execute on the calling codeunit does not cover
  the objects it runs (Y24_P20_ExecuteThroughGranter).
- **When it is checked:** when code of another object uses an instance made while the permissions were lowered (`Instance::born`).
  Calls inside the object's own code are free, so the test codeunit's own local procedures never refuse. An instance made before
  the set was assigned is not checked: a global of the test codeunit, the Permissions Mock (`Mock.ClearAssignments()` runs under an
  exact set that grants it no Execute). `Set` adds All Objects, so Execute is denied only under `SetExactPermissionSet`.
- **Pages:** opening a page (`Page.Run`, `TestPage.OpenView`, `OpenEdit`, `OpenNew`) without Execute ends with `Page <name> has to close.`,
  code `FormAbort:Permission`.
- **AccessByPermission** (corpus:"LT Y24 Perm Execute" Y24_P21_AccessByPermissionPage and ...RequestPage): a field or action of the page's own
  layout (also of a request page) with `AccessByPermission = tabledata T = R`, `= I` or `codeunit C = X` is left off the page when the
  session's level of that permission is blank: `Value`, `Visible` and `Enabled` of it raise `The field|action with ID = n is not
  found on the page.` It is there when the level is Yes (`Set` adds All Objects, so the codeunit guard holds after any `Set` and fails
  only under `SetExactPermissionSet` without Execute). The decision is made when the control is used, against the sets the session
  held when the page opened. Refused: any other guard (other letters, other object types), an Indirect level, sets that are not
  fully composed, a change of the assigned sets while the page is open, other methods of a hidden control, a group or part with the
  property, a page-level mention, an action reference to a guarded action. Not modelled: the control still appears in the Page
  Control Field table.
- **GetEffectivePermission** (Y24_P22_EffectivePermission): `NavUserAccountHelper.GetEffectivePermissionForObject` answers from the
  assigned sets for TableData, Table, Report, Codeunit and Page (the session's five levels on that object). With no set assigned the
  user is SUPER: Yes on the four data rights for table data and Execute only for the four object types. Other object types, an
  Indirect level and sets that are not fully composed are refused.
- **Still refused:** a denial on a trigger of a table or page, or on an event subscriber (not pinned).

## Stage 4 shadow run (2026-11-02)

The shadow run is a diagnostic; stage 4 stays off. `al-test-cli --permission-shadow FILE` (or `AL_PERMISSION_SHADOW=FILE` for
`al-runner`) composes the sets the test runner assigns (`runner_permission_step`: All Objects, D365 Full Access, Test Tables, D365 Basic,
LOCAL) as a restricted session for every test that does not disable TestPermissions, evaluates every check, and turns each denial into
a grant. Each line of FILE is `codeunit id`, `test`, `would deny` or `unknown`, the check (`record`, `flowfield`, `object read`,
`execute`, `call`, `page open`, `permission query`, `accessbypermission`), the BC error text and code (or the reason it is unknown), the
sets, and `lower bound` when a set was not composed in full. A test that assigns a set of its own ends the evaluation (probe P25).
`permission_shadow.rs` in `al-vm` wraps the gates of `permissions.rs`; test outcomes are the same with the switch on.

## Stage 5, part 1: the license caps table data (2026-11-06)

`al-vm/src/license_ceiling.rs`. Amendment 1 point 5 for TableData below 2000000000: an access the sets allow (in an
unrestricted session too) is checked against the license level.

- Yes: allowed. Indirect: allowed when the code's object grants the access in its `Permissions` property (a FlowField
  counts as granted); otherwise the denial of the existing paths with the operation word without `Indirect`. The Insert
  denial is a license fact (BC 28.5, a customer license, SUPER user, 2026-11-06, owner decision): text
  `Sorry, the current permissions prevented the action. (TableData <id> <name> Insert: <app>)`, code `DB:ClientInsertDenied`.
  Read, Modify and Delete reuse the user-level indirect pins (corpus:"LT CP Permission Leads"/Indirect_DirectInsert, corpus:"LT CP Permission Leads"/Indirect_DirectModify, corpus:"LT CP Permission Leads"/Indirect_DirectCount, corpus:"LT Y19 Perm Writes"/Y19_P4_IndirectDeleteAndModify); the shapes
  those paths do not pin (CalcSums, empty dependency tables, runtime-made writes) stay refused.
- Refused: a blank license level (ADR-060 decision 6), an unpinned mask, an inherent permission on the accessed table or
  on the stack meeting a level below Yes, an extension object's code, `--permissions off`.
- Not applied: Execute, system objects. With the license of the BC artifacts nothing is checked in an unrestricted
  session (`Engine::license_caps` is false when every table of the program is licensed Yes on all four).
