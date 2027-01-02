//! Behavior that differs between BC versions in an open corpus probe, before a corpus bump pins it. Not a [`crate::Gate`]: a gate
//! needs its `#if BCnnPLUS` guard in the pinned corpus (al-test-cli `tests/gate_completeness.rs`). When the bump pins the probe's file, that
//! test fails until the function here becomes a gate. A version the probe did not measure inherits the nearest measured one
//! ([`resolve_for`], owner decision 2026-12-01). No target means the newest behavior, as [`crate::has`] does; a probe measured
//! on some versions alone gives `None` there, as main refused it ([`measured_on`]).
//!
//! A must-not-compile difference is the exception: its cases carry `@from`/`@until`, not `#if` guards, so no gate can
//! hold it and its function stays here after the bump, citing the pinned cases (`section_order_al0926`).
//!
//! Entry points: one function per probe, e.g. `journal_temp_part_reads_after_refresh`, `runner_function_storage_measured`.

use crate::Target;
use crate::inherit::{Key, Resolved, Span, resolve, resolve_for};

/// Where a target stands to the versions one probe measured alone, all with the same answer: `Some` measured, or inheriting
/// the nearest measured version at or below it (the oldest when it is older than all); `None` with no target, which main
/// refused (no version to inherit from).
fn measured_on(spans: &[(Span, ())], target: Option<&Target>) -> Option<Resolved<()>> {
    target.map(|t| resolve(spans, Key::of(t, 0)))
}

/// Whether a guarded `Codeunit.Run` inside a TryFunction whose result is used keeps the held Consistent(false) mark after it
/// raises before OnRun, so that a later Commit still finds it: `false` on 27 and 28, `true` on 29 (open corpus PR 2622,
/// tests/al-language/datatypes/record/consistent/GCMStart.Codeunit.al `T_tryused_*`, in its CI on BC 27.5, 28.5 and 29.0).
/// Consumed by `al-vm` consistent_marks/held.rs.
pub fn try_used_run_keeps_held_mark(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}
/// Whether the cells of corpus PR 2020 that serve a subscriber leaving out trailing parameters (record/validate/
/// XRecEventFromTableProcHandOn.al:682, :698, assumption `xrec-innermost-operation`, al-vm `left_out_params_unmeasured`) are
/// measured on the target's major: the CI legs of 28 and 29 ran them, the leg of 27 did not finish, and no local run of 27
/// covers them. Not an inherited answer (owner decision 2026-12-11): major 27 keeps main's refusal; any other major, and no
/// target, serve them.
pub fn xrec_leading_params_measured(target: Option<&Target>) -> bool {
    target.is_none_or(|t| t.bc.major != 27)
}

/// Whether the row of an API page or API query with ObsoleteState = Pending in Api Web Service is measured (al-vm
/// `platform/api_web_service.rs`, assumption `api-web-service-rows`, corpus PR 3006, open): on the 28 series alone, by a
/// local run. Every other version, and no target, refuse it (owner decision for al-runner pull request 12288).
pub fn api_obsolete_pending_measured(target: Option<&Target>) -> bool {
    target.is_some_and(|t| t.bc.major == 28)
}

/// Whether a `Clear(xRec)` in a delete trigger of a row of a filtered `DeleteAll(true)` lets the statement go on to the rows
/// after the filtered ones (al-vm `records/insert_delete_xrec.rs` `row_view_cleared`, assumption `xrec-insert-delete-call`,
/// corpus PR 2478, open): it does on the 28 series, minor 5, and on the 29 series, minor 0. On the 27 series, minor 5, the
/// statement ends after that row, which no cell of the al-runner neighbor app describes further: major 27 keeps main's
/// refusal. Any other major, and no target, serve it.
pub fn xrec_clear_in_cursor_row_goes_on(target: Option<&Target>) -> bool {
    target.is_none_or(|t| t.bc.major != 27)
}

/// Whether the pinned cases of what an `[HttpClientHandler]` leaves on the response assert their values on the target's major:
/// the Content-Type of a content it did not touch, `HttpHeaders.Contains('')` on its headers and content
/// (corpus:"LT HtT Handler Response Shapes", under `#if BC29PLUS`). On 27 and 28 the cases discard what they observe, because
/// the Linux images of those majors never call the handler, so they keep the default Content-Type and the refusals the
/// runner had before the cases were pinned. No target runs as the newest major.
pub fn http_handler_response_measured(target: Option<&Target>) -> bool {
    target.is_none_or(|t| t.bc.major >= 29)
}

/// Whether a Text or Code inside a Variant, written into a Media or MediaSet field through a FieldRef, raises the Evaluate error
/// (code `Evaluate:Argument`): `false` on 27, which raises `Invalid Conversion. Source: NavVariant, Destination: Nav<Type>.` with
/// code `Argument`, `true` on 28 and 29 (open corpus PR 2531,
/// tests/al-language/recordref-fieldref/fieldref/FieldRefMediaWrittenForms.al `AssertEvaluate`). A major the probe did not
/// measure inherits the nearest one ([`resolve_for`]).
pub fn fieldref_media_variant_evaluate_error(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether a temporary part that a Visible expression hid, on the Worksheet or List host of the journal shape, reads its rows
/// once more after the host's refresh that follows an action, and runs OnAfterGetCurrRecord on its blank row when a host move
/// emptied it and left it hidden (corpus:"PG6 HJ Journal Shape", the `#if BC29PLUS` guards of corpus:"PG6 HJ Journal Shape"/Worksheet_OpenViewGoToRecord_SendByValueThenNextClose, corpus:"PG6 HJ Journal Shape"/Worksheet_OpenViewGoToRecord_SendByVarThenNextClose, corpus:"PG6 HJ Journal Shape"/List_OpenViewGoToRecord_SendByValueThenNextClose,
/// corpus:"PG6 HJ Journal Shape"/List_OpenViewGoToRecord_SendByVarThenNextClose, corpus:"PG6 HJ Journal Shape"/Worksheet_RequestBeforeOpen_OpenViewGoToRecordNextClose): `false` on 27 and 28, `true` on 29.
pub fn journal_temp_part_reads_after_refresh(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether `NavUserAccountHelper.GetPermissionSetRelations` ignores an App ID argument that is not the app of a Metadata
/// permission set and answers its relations (the root items echo the argument): `true` on 27 and 28, `false` on 29, which
/// answers none. Open corpus PR 2029, permission-set-relations/LtPsPermSetRelations.al M_AppMismatch (27.5, 28.5, 29.0);
/// assumption `permission-set-relations`, al-vm `dotnet/permission_set_relations.rs`.
pub fn permission_set_relations_ignore_app_id(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), true),
        (Span::major(28), true),
        (Span::major(29), false),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether a text that names a member, into an Option or Enum field through `FieldRef.Validate` (and `FieldRef.Value :=` of an
/// Enum field), raises the Evaluate error `The value "<text>" can't be evaluated into type Option.` (code Evaluate:Format):
/// `true` on 28 and 29; on 27 it raises `The type NavOption is unknown.` (code NotSupportedType). Open corpus PR 1861,
/// format-evaluate/OptionEnumTextConversion.al:563-860, the `#if BC28PLUS` guards (al-vm `fieldref_option_text`).
pub fn member_text_into_option_evaluate_error(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether the OnAfterGetCurrRecord a reportextension declares on its request page runs, on a report whose request page has no
/// source table and does not declare it: `true` on 28 and 29, `false` on 27. Corpus PR 2391 (merged, not pinned yet),
/// reports/extensions/ErqRequestPageMatrix.al, the `#if BC28PLUS` guards (al-vm `pages/request_ext_triggers.rs`).
pub fn request_page_extension_current_record(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether the test session under `al-runner test --no-client` (a web-service session: Microsoft's test runner called over
/// OData) is measured on the target's major: the reporter's cells of al-runner issues 8154, 8158 and 8028 ran on BC 28.4, and
/// the probe that measures them on each major (open corpus PR 1420, tests/al-language-webservice-probe/src/WsSessionDialogs.al)
/// cannot run in corpus CI. Measured on 28; another major inherits it ([`measured_on`]); no target is `None` (assumption
/// `no-client-session`, al-vm `clientless.rs`).
pub fn web_service_session_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(&[(Span::major(28), ())], target)
}

/// Whether the denied reads of system tables under a permission set that names none of them (al-runner issue 7854) are
/// measured on the target's major: open corpus PR 1762 (tests/al-language/metadata/SystemTableReadsNarrowSet.al and
/// tests/al-language-onprem/permissions/SystemTableReadsNarrowSetOnPrem.al) on a local BC 29.0 and by the corpus CI on 27.5,
/// 28.5 and 29.0, and an outside reporter's sweep on BC 28.4, the same answer in every cell. Measured on 27, 28 and 29; another
/// major inherits the nearest one ([`measured_on`]); no target is `None` (assumption `system-table-read-narrow-set`, al-vm
/// `permission_system_table_reads.rs`).
pub fn system_table_reads_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(
        &[(Span::major(27), ()), (Span::major(28), ()), (Span::major(29), ())],
        target,
    )
}

/// Whether the cells of open corpus PR 1749 (tests/al-language-isolation-probe/src/SqNextNoCommit.al, al-runner issue 8002)
/// are measured on the target's major: what a test runner codeunit with TestIsolation = Function leaves of a number sequence
/// or an isolated storage key a test changed without a Commit(), the same in every cell on BC 28.4 and BC 29.0, on BC on
/// Linux with an OData test-suite driver (corpus PR 1749, its comment of 2026-12-01 with the runner readings,
/// https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1749#issuecomment-7301977897). Measured on 28 and
/// 29; another major inherits the nearest one ([`measured_on`]); no target is `None` (assumption `runner-function-no-commit`,
/// al-vm `storage_checkpoint/runner_rollback.rs`).
pub fn runner_function_no_commit_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(&[(Span::major(28), ()), (Span::major(29), ())], target)
}

/// Whether a word given to `RecordRef.Rename` for an Integer key field raises the Evaluate error (code Evaluate:Format):
/// `true` on 28 and 29; on 27 it raises `The type NavInteger is unknown.` (code NotSupportedType). Open corpus PR 2462,
/// errors/last-error/LTExRaiseSitesExcludeFlag.al `RecRefRename_text_for_integer`, the `#if BC28PLUS` guard (al-vm
/// `recordref_rename_value`).
pub fn recordref_rename_text_into_integer_evaluates(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether AllObjWithCaption holds the whole name in "Object Caption" of an enum, an enum extension and a permission set
/// extension with a name longer than 30 characters: `false` on 27 and 28, `true` on 29. Open corpus PR 3162,
/// record/table-properties/TestLongObjectNames.al, the `#if BC29PLUS` guards (al-vm `platform/object_names.rs`, assumption
/// `long-object-name`).
pub fn long_object_caption_is_whole(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Where the target stands to the majors on which the cells of corpus PR 2030 ran (al-runner issue 10450): what the end of a
/// test under TestIsolation = Function leaves of the values a SaveValues page stored, the same in every cell on local 27.5,
/// 28.5 and 29.0 under a runner codeunit with TestIsolation = Function, and (`hub`) on local 28.5 and 29.0 under the
/// TestRunnerHub with RequiredTestIsolation = Function, which the test route does not use on BC 27 (`TestRunnerHubRequiredIsolationFrom28`). Another major inherits the nearest
/// one ([`measured_on`]); no target is `None` (assumption `page-save-values-function-isolation`, al-vm
/// `pages/open/values_test_end.rs`).
pub fn page_save_values_function_measured(target: Option<&Target>, hub: bool) -> Option<Resolved<()>> {
    const RUNNER: &[(Span, ())] = &[(Span::major(27), ()), (Span::major(28), ()), (Span::major(29), ())];
    measured_on(if hub { &RUNNER[1..] } else { RUNNER }, target)
}

/// Whether the cells of corpus PRs 2260 and 2286 (tests/al-language-isolation-probe/src/SqRangeCommitFunction.al and
/// SqRangeSpreadFunction.al, al-runner issue 10628) are measured on the target's major: what the end of a test under
/// Function isolation leaves of a number sequence after draws (Next, Range) and AL Commit() statements, under runner codeunit
/// 61300, the same on BC 27.5, 28.5 and 29.0; and those of corpus PR 2341 (SqCodeunitRunFunction.al, the same with a
/// Codeunit.Run) and 2342 (SqTrappedErrorFunction.al, with a trapped error), on the same versions. Another major inherits the nearest one ([`measured_on`]); no target is `None`
/// (assumptions `runner-function-range-commit`, `runner-function-codeunit-run`, `runner-function-trapped-error` and, with a report run,
/// corpus PR 2437, `runner-function-report-run`, al-vm
/// `storage_checkpoint/runner_rollback.rs`).
pub fn runner_function_range_commit_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(
        &[(Span::major(27), ()), (Span::major(28), ()), (Span::major(29), ())],
        target,
    )
}

/// Whether the NumberSequence.Next chains of open corpus PR 1884 (tests/al-language/codeunits/run-onrun/SeqCompanyChain.al,
/// al-runner issue 10157) are measured on the target's major: a Next on a sequence there before the codeunit is never undone
/// by the end of a test, the same on BC 27.5, 28.5 and 29.0 (the probe's file header). With a commit in the test, under a
/// copy of runner 61300 (TestIsolation = Function): tests/al-language-isolation-probe/src/SqCommitKindFunction.al, seven
/// commit kinds after the Next (positions A, B) and before the first Next (P), identical on 27.5, 28.5 and 29.0 (cells
/// "LT SQK <kind> <C|F> <A|B|P>" :202-2116, file header). Measured on 27, 28 and 29; another
/// major inherits the nearest one ([`measured_on`]); no target is `None` (assumption `runner-function-next-kept`, al-vm
/// `storage_checkpoint/runner_rollback.rs`).
pub fn runner_function_next_kept_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(
        &[(Span::major(27), ()), (Span::major(28), ()), (Span::major(29), ())],
        target,
    )
}

/// The measured versions of the client type of the test session under `al-runner test --no-client`: the probe of al-runner issue
/// 9707 (corpus PR 1718, tests/al-language-webservice-geturl/src/WsGetUrlCurrentTests.al) read CurrentClientType and
/// GetUrl(ClientType::Current, ...) in a web-service action on local 27.5, 28.5 and 29.0, the same cells on each. Measured on 27,
/// 28 and 29; a newer major inherits (the caller marks it, `al_builtins::assumptions::inherited_in`); no target is the newest measured
/// major. The probe cannot run in corpus CI (assumption `no-client-current-is-odata`, al-vm `clientless.rs`).
pub fn web_service_client_type_measured(target: Option<&Target>) -> Resolved<()> {
    const TABLE: &[(Span, ())] = &[(Span::major(27), ()), (Span::major(28), ()), (Span::major(29), ())];
    resolve_for(TABLE, target, 0)
}

/// Whether `Base64Convert.ToBase64(InStream, true)` of a temporary table's own Blob field is measured on the target's major:
/// the line breaks of corpus:"STR B64 Blob Holders"/ToBase64_TempTableLocalNotInserted_LineBreaks (a CR LF at position 77,
/// 138 characters) are the same on BC 27.5, 28.5 and 29.0. Another major inherits the nearest one ([`measured_on`]); no target is `None`
/// (al-builtins `Ctx::temporary_table_blob_line_breaks_measured`, which has no reader today).
pub fn temporary_table_blob_line_breaks_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(
        &[(Span::major(27), ()), (Span::major(28), ()), (Span::major(29), ())],
        target,
    )
}

/// Whether .NET stands after `Base64Convert.ToBase64(InStream ...)` where the stream stood before the call (`true` on 28 and 29) or
/// at its end (27): what a DotNet `GZipStream` on the same Blob reads next. Open corpus PR 2641, GZipDotNetBadTrailer.al
/// `GZipDotNet_CopyToOutStream_AfterToBase64`, the `#if BC28PLUS` guard (assumption `gzip-read-content`, al-builtins `stream_borrowed`).
pub fn to_base64_leaves_dotnet_in_place(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether the end of a test under al-runner's own runner with TestIsolation = Function is measured on the target's major:
/// open corpus PR 1624 ran on BC 28.4 alone (assumption `runner-function-storage`, al-vm `storage_checkpoint.rs`). Measured
/// on 28; another major inherits it ([`measured_on`]); no target is `None`.
pub fn runner_function_storage_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(&[(Span::major(28), ())], target)
}

/// Whether `target` is a major on which open corpus PR 1594 (tests/al-language-onprem/session-system/UsAppLogoJpegSizes.al,
/// al-runner issue 9111) measured the Published Application logo of a JPEG of another size than 8 x 8 on Windows BC: 27
/// (27.5) and 29 (29.0), and no target (the newest major, 29): `true`. BC 28 ran it only on Linux in corpus CI, whose Mime Type
/// (image/png) and icon bytes differ from Windows on 27.5: `false` there, it keeps the earlier answer. Every other major
/// inherits the nearest measured one ([`resolve_for`]).
pub fn app_logo_jpeg_sizes_measured(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), true),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether `Media.ImportStream` and `MediaSet.ImportStream` (3 arguments, and `Media.ImportStream` with 4) load the
/// bytes as a picture when the MIME type is an `image/*` one, and raise "The media object could not be loaded because
/// it is not a valid image type, such as JPEG, GIF, or PNG." for bytes that are none: `true` on 27 and 28 (corpus PR
/// 2216, tests/al-language/streams/media/MediaImportMimeValidation.al
/// `Media_ImportStream_ImageMime_NotAPicture_Raises`, `#if not BC29PLUS`; bc-linux 27.5 and 28.5, and the reporter's Windows
/// BC 27.0.38460 and 28.0.54819 for image/webp, al-runner issue 10777), `false` on 29, where the probe's `#if BC29PLUS` test pins
/// only that image/webp is not validated. bc-linux 29.0 imports every non-picture bytes under every `image/*` MIME type, SaaS BC 29
/// does not (Y48TenantMediaRows.al Suspect_TM_RowOfOwnImport_ImageMimeOnText): a Linux suspect, so 29 keeps main's answer. A
/// major the probe did not measure inherits the nearest one ([`resolve_for`]).
pub fn media_image_mime_validated(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), true),
        (Span::major(28), true),
        (Span::major(29), false),
    ];
    resolve_for(TABLE, target, 0)
}

/// What a TestPage does with a Card's field control bound to no field of the source table whose own Visible names a field of
/// the record (`ir::Control::visible_row_field`; open corpus PR 1504, tests/al-language/pages/controls/VisibleExpressionSource.al,
/// al-runner issue 8660): `Some(true)` on 29, where its Visible reads Yes whatever the row holds; `Some(false)` on 27 and 28,
/// where a TestPage's OpenEdit, OpenView or OpenNew of the page raises "The identifier '<field>' could not be found."
/// (the probe's `#if not BC29PLUS` tests); a major the probe did not measure inherits the nearest one below it.
pub fn visible_names_row_field_reads_yes(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether the compiler of BC `major` gives AL0926 for a metadata section out of its place: `true` on 29 (AL 18.0);
/// `false` on 27 and 28 (AL 16.4, AL 17.0), whose compilers end the object at the first such section with AL0104 and
/// AL0198 (open corpus PR 1982, must-not-compile cases 4200-4310 `@from 29` and their twins 4780-4887 `@until 28`; open
/// corpus PR 1992, cases 4381-4395 and 4408 and their twins 4900-4915). Another major inherits the nearest measured
/// one; with no major it is the newest, 29 (al-sema `alcodes/member_order.rs`). A must-not-compile case holds no `#if`
/// guard, so this one stays here after the bump (see the module header).
pub fn section_order_al0926(major: Option<u16>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    match major {
        Some(m) => resolve(TABLE, Key::new(m, 0, 0)),
        None => resolve_for(TABLE, None, 0),
    }
}

/// Whether the compiler of BC `major` knows the page `analysisviews` section: `true` from 28 (AL 17.0); `false` on 27
/// (AL 16.4), which reads it as a property (open corpus PR 1982, must-not-compile cases 4255, 4256, 4311-4320, 5014 and
/// 5047-5049 `@until 27`, beside 4783, 4784, 4835, 4836, 4840-4843, 4847, 4850-4852 and 5015 `@from 28 @until 28`).
/// Another major inherits the nearest measured one; with no major it is the newest, 29 (al-sema
/// `alcodes/member_order.rs`). It stays here after the bump, as [`section_order_al0926`] does.
pub fn analysisviews_is_a_section(major: Option<u16>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), true),
    ];
    match major {
        Some(m) => resolve(TABLE, Key::new(m, 0, 0)),
        None => resolve_for(TABLE, None, 0),
    }
}

/// Whether `Next` on a list with a header filter reads the row after the current one and stays when `CurrPage.SaveRecord`
/// stored the line and a filter change then took that row, the last one the page holds, out of the view: `true` on 28, `false`
/// on 27 and 29, where the page goes to the new line (corpus-pr2937:"NLA After Store Tests", b_SSetRank and b_NSSetRank).
/// Another major inherits the nearest measured one ([`resolve_for`]); no target is the newest.
pub fn list_new_line_next_stays_on_left_row(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), false),
    ];
    resolve_for(TABLE, target, 0)
}

/// What open corpus PR 1706 (tests/al-language/pages/controls/ControlExpressionArithmetic.al, al-runner issues 9694 and 9695)
/// measured for a control expression with a binary arithmetic operator on the target's major. An Editable or Enabled fails the
/// open with code Expression:Parse on 27, 28 and 29. A field control's Visible: `true` on 29, where it reads Yes on a Card and
/// No in a List page's repeater; `false` on 27 and 28, where it fails the open as an Editable does. Another major inherits
/// the nearest measured one ([`resolve_for`]); no target is the newest, 29. Open corpus PR 2921
/// (ControlExpressionXor.al) measured the same split for a Visible with `xor` (al-runner issue 12096).
pub fn control_expr_arithmetic_visible_reads(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// A bulk write of a table that a commit carried (al-runner issue 8467, [`bulk_commit_ends_cached_row`]).
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum BulkWrite {
    ModifyAll,
    DeleteAll,
    Truncate,
}

/// Whether a commit of a `kind` write of another row of a table ends the query cache entry of a row a page background task read,
/// when the test then changes the row without reading it (al-runner issue 8467, open corpus PR 1495, tests/al-language/pages/
/// background-tasks/BgTaskQueryCache.al:7035 ModifyAll, :7042 DeleteAll; the cells tell the minors apart at run time, which the
/// preprocessor cannot): `Some(true)` on 27.5, 28.5 and 29.0 (the corpus CI), `Some(false)` on 29.1 (a local container). A
/// Truncate has no cell (after it, a ModifyAll of the row made the worker's read wait on a lock on the local container): `None`.
/// An unmeasured minor inherits the nearest measured one at or below it; no target is the newest.
pub fn bulk_commit_ends_cached_row(target: Option<&Target>, kind: BulkWrite) -> Option<Resolved<bool>> {
    const TABLE: &[(Span, bool)] = &[
        (Span::minor(27, 5), true),
        (Span::minor(28, 5), true),
        (Span::minor(29, 0), true),
        (Span::minor(29, 1), false),
    ];
    (kind != BulkWrite::Truncate).then(|| resolve_for(TABLE, target, 0))
}

/// Whether the cells of corpus PR 2399 (tests/al-language/session-system/background-session/BgSessionRollback.al BR03 to BR06),
/// corpus PR 2405 (BgSessionBoundaries.al S01 to S17) and corpus PR 2471 (BgSessionMatrix.al and BgSessionRecordLink.al;
/// al-runner issue 10993) are measured on the target's major: what a background session that fails leaves of its writes (all
/// of them since its last Commit are rolled back, for the kinds of write the cells run; what it committed stays), the same on
/// BC 28.5 and 29.0. BC 27 has no reading of its own (its corpus harness refuses StartSession in a test): it inherits the row of
/// 28 and its passes are flagged `version-inherits-nearest-measured` ([`measured_on`], al-vm `bgsession.rs`); no target is `None` (assumption `failed-session-rolls-back`, al-vm `bgsession.rs`).
pub fn failed_session_rollback_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(&[(Span::major(28), ()), (Span::major(29), ())], target)
}

/// Whether the end of a failed background session ended by `Error('literal')` is measured on the target's major, for a session
/// started without a Record (corpus PR 2618, ModuleInfoUncatchable.al E1, E2 and ModuleInfoUncatchableNumbers.al
/// `NoRecord_*_Error`) and for one started with a Timeout, with or without a Record (corpus PR 3254,
/// StartSessionTimeoutTests.al). Both ran on a local BC 28.5 only: every other major inherits it, flagged ([`measured_on`]);
/// no target is `None` (assumption `failed-session-rolls-back`, al-vm `bgsession.rs`).
pub fn failed_session_no_record_error_measured(target: Option<&Target>) -> Option<Resolved<()>> {
    measured_on(&[(Span::major(28), ())], target)
}

/// Whether an allowed request to `https://127.0.0.1:1` fails with `ConnectionError`: measured on Windows on 29 only, answered
/// "Allow Once" at the outbound-request prompt (al-runner issue 10323, 29.0.54011.56057). `false` on 27 and 28, where no run
/// measured it and the runner keeps its earlier answer without asking the prompt (assumption `http-outbound-prompt`).
pub fn prompt_allow_connection_error(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::Source;

    fn target(v: &str) -> Target {
        Target::for_bc(crate::BcVersion::parse(v).unwrap())
    }

    #[test]
    fn a_variant_into_a_media_field_raises_the_evaluate_error_from_28() {
        let at = |v: &str| {
            let r = fieldref_media_variant_evaluate_error(Some(&target(v)));
            (r.value, r.source.is_inherited())
        };
        assert_eq!(at("27.5"), (false, false));
        assert_eq!(at("28.5"), (true, false));
        assert_eq!(at("29.0"), (true, false));
        assert_eq!(at("30.0"), (true, true));
        assert!(fieldref_media_variant_evaluate_error(None).value);
    }

    #[test]
    fn the_journal_temp_part_read_follows_the_measured_majors() {
        let at = |v: &str| journal_temp_part_reads_after_refresh(Some(&target(v)));
        assert_eq!((at("27.5").value, at("27.5").source), (false, Source::Measured));
        assert!(!at("28.5").value);
        assert_eq!((at("29.0").value, at("29.0").source), (true, Source::Measured));
        let none = journal_temp_part_reads_after_refresh(None);
        assert_eq!((none.value, none.source), (true, Source::Measured));
        let r = at("30.0");
        assert_eq!((r.value, r.source.is_inherited()), (true, true));
    }

    #[test]
    fn the_member_text_into_option_error_splits_at_28() {
        let at = |v: &str| member_text_into_option_evaluate_error(Some(&target(v)));
        assert_eq!((at("27.5").value, at("27.5").source), (false, Source::Measured));
        assert_eq!((at("28.5").value, at("29.0").value), (true, true));
        let r = at("30.0");
        assert_eq!((r.value, r.source.is_inherited()), (true, true));
    }

    #[test]
    fn the_visible_row_field_read_inherits_the_nearest_major() {
        let r = visible_names_row_field_reads_yes(Some(&target("30.0")));
        assert_eq!((r.value, r.source.is_inherited()), (true, true));
        assert!(!visible_names_row_field_reads_yes(Some(&target("28.5"))).value);
    }

    #[test]
    fn the_bulk_commit_of_the_query_cache_follows_the_measured_minors() {
        use BulkWrite::*;
        let at = |v: &str, kind| bulk_commit_ends_cached_row(Some(&target(v)), kind).unwrap();
        for kind in [ModifyAll, DeleteAll] {
            for v in ["27.5", "28.5", "29.0"] {
                assert_eq!(
                    (at(v, kind).value, at(v, kind).source),
                    (true, Source::Measured),
                    "{v} {kind:?}"
                );
            }
            assert_eq!(
                (at("29.1", kind).value, at("29.1", kind).source),
                (false, Source::Measured)
            );
            // An unmeasured minor takes the nearest measured one at or below it, the oldest when it is older than all.
            for (v, ends) in [("27.0", true), ("28.4", true), ("29.2", false), ("30.0", false)] {
                assert_eq!(at(v, kind).value, ends, "{v} {kind:?}");
                assert!(at(v, kind).source.is_inherited(), "{v} {kind:?}");
            }
            let none = bulk_commit_ends_cached_row(None, kind).unwrap();
            assert_eq!((none.value, none.source), (false, Source::Measured));
        }
        for v in ["27.5", "28.5", "29.0", "29.1"] {
            assert_eq!(bulk_commit_ends_cached_row(Some(&target(v)), Truncate), None, "{v}");
        }
    }

    /// A target on a measured version is measured; another inherits the nearest measured one at or below it (the oldest when it
    /// is older than all); no target is `None` where main refused it.
    fn is(r: Option<Resolved<()>>) -> Option<bool> {
        r.map(|r| r.source.is_inherited())
    }

    #[test]
    fn the_leading_parameter_cells_are_not_measured_on_27_and_inherit_nowhere() {
        let at = |v: &str| xrec_leading_params_measured(Some(&target(v)));
        for v in ["27.0", "27.5"] {
            assert!(!at(v), "{v}");
        }
        for v in ["28.0", "28.5", "29.1", "30.0"] {
            assert!(at(v), "{v}");
        }
        assert!(xrec_leading_params_measured(None));
    }

    #[test]
    fn the_system_table_reads_are_measured_on_27_28_and_29_and_others_inherit() {
        let at = |v: &str| is(system_table_reads_measured(Some(&target(v))));
        for v in ["27.5", "28.4", "28.5", "29.0", "29.1"] {
            assert_eq!(at(v), Some(false), "{v}");
        }
        for v in ["26.5", "30.0"] {
            assert_eq!(at(v), Some(true), "{v}");
        }
        assert_eq!(is(system_table_reads_measured(None)), None);
    }

    #[test]
    fn the_reporter_measured_majors_inherit_to_the_others() {
        type Measured = fn(Option<&Target>) -> Option<Resolved<()>>;
        let tables: [(Measured, &str); 2] = [
            (web_service_session_measured, "web service"),
            (runner_function_storage_measured, "runner storage"),
        ];
        for (f, name) in tables {
            assert_eq!(is(f(Some(&target("28.4")))), Some(false), "{name}");
            assert_eq!(is(f(Some(&target("28.5")))), Some(false), "{name}");
            for v in ["27.5", "29.0", "30.0"] {
                assert_eq!(is(f(Some(&target(v)))), Some(true), "{name} {v}");
            }
            assert_eq!(is(f(None)), None, "{name}");
        }
    }

    #[test]
    fn the_temporary_table_blob_line_breaks_are_measured_on_27_28_and_29_and_others_inherit() {
        let at = |v: &str| is(temporary_table_blob_line_breaks_measured(Some(&target(v))));
        for v in ["27.5", "28.4", "28.5", "29.0"] {
            assert_eq!(at(v), Some(false), "{v}");
        }
        assert_eq!(at("30.0"), Some(true));
        assert_eq!(is(temporary_table_blob_line_breaks_measured(None)), None);
    }

    #[test]
    fn the_app_logo_majors_are_measured_and_others_inherit() {
        let at = |v: &str| {
            let r = app_logo_jpeg_sizes_measured(Some(&target(v)));
            (r.value, r.source.is_inherited())
        };
        assert_eq!(at("27.5"), (true, false));
        assert_eq!(at("28.5"), (false, false));
        assert_eq!(at("29.0"), (true, false));
        assert_eq!(at("30.0"), (true, true));
        assert_eq!(at("26.0"), (true, true));
        let none = app_logo_jpeg_sizes_measured(None);
        assert_eq!((none.value, none.source), (true, Source::Measured));
    }

    #[test]
    fn the_media_image_mime_check_is_on_27_and_28_and_others_inherit() {
        let at = |v: &str| {
            let r = media_image_mime_validated(Some(&target(v)));
            (r.value, r.source.is_inherited())
        };
        assert_eq!(at("27.5"), (true, false));
        assert_eq!(at("28.5"), (true, false));
        assert_eq!(at("29.0"), (false, false));
        assert_eq!(at("30.0"), (false, true));
        let none = media_image_mime_validated(None);
        assert_eq!((none.value, none.source), (false, Source::Measured));
    }

    #[test]
    fn the_save_values_test_end_cells_are_measured_per_runner_and_others_inherit() {
        let at = |v: &str, hub: bool| is(page_save_values_function_measured(Some(&target(v)), hub));
        for v in ["27.5", "28.5", "29.0", "29.1"] {
            assert_eq!(at(v, false), Some(false), "{v}");
        }
        for v in ["28.5", "29.0"] {
            assert_eq!(at(v, true), Some(false), "{v}");
        }
        assert_eq!((at("26.0", false), at("30.0", false)), (Some(true), Some(true)));
        assert_eq!((at("27.5", true), at("30.0", true)), (Some(true), Some(true)));
        assert_eq!(is(page_save_values_function_measured(None, false)), None);
        assert_eq!(is(page_save_values_function_measured(None, true)), None);
    }

    #[test]
    fn the_next_chains_are_measured_on_27_28_and_29_and_others_inherit() {
        let at = |v: &str| is(runner_function_next_kept_measured(Some(&target(v))));
        for v in ["27.0", "27.5", "28.5", "29.0", "29.1"] {
            assert_eq!(at(v), Some(false), "{v}");
        }
        for v in ["26.5", "30.0"] {
            assert_eq!(at(v), Some(true), "{v}");
        }
        assert_eq!(is(runner_function_next_kept_measured(None)), None);
    }

    #[test]
    fn the_no_commit_runner_cells_are_measured_on_28_and_29_and_others_inherit() {
        let at = |v: &str| is(runner_function_no_commit_measured(Some(&target(v))));
        for v in ["28.4", "28.5", "29.0", "29.1"] {
            assert_eq!(at(v), Some(false), "{v}");
        }
        for v in ["27.5", "30.0"] {
            assert_eq!(at(v), Some(true), "{v}");
        }
        assert_eq!(is(runner_function_no_commit_measured(None)), None);
    }

    #[test]
    fn the_control_expr_arithmetic_majors_are_measured_and_others_inherit() {
        let at = |v: &str| {
            let r = control_expr_arithmetic_visible_reads(Some(&target(v)));
            (r.value, r.source.is_inherited())
        };
        assert_eq!(at("27.5"), (false, false));
        assert_eq!(at("28.5"), (false, false));
        assert_eq!(at("29.0"), (true, false));
        assert_eq!(at("26.0"), (false, true));
        assert_eq!(at("30.0"), (true, true));
        let none = control_expr_arithmetic_visible_reads(None);
        assert_eq!((none.value, none.source), (true, Source::Measured));
    }

    #[test]
    fn the_current_record_trigger_of_a_request_page_extension_runs_from_28() {
        let at = |v: &str| request_page_extension_current_record(Some(&target(v))).value;
        assert_eq!((at("27.5"), at("28.5"), at("29.0")), (false, true, true));
        assert!(request_page_extension_current_record(None).value);
    }

    #[test]
    fn the_web_service_client_type_is_measured_on_three_majors_and_inherited_above() {
        for v in ["27.0", "27.5", "28.4", "28.5", "29.0", "29.1"] {
            assert_eq!(
                web_service_client_type_measured(Some(&target(v))).source,
                Source::Measured,
                "{v}"
            );
        }
        assert!(matches!(
            web_service_client_type_measured(Some(&target("30.0"))).source,
            Source::Inherited { .. }
        ));
        assert_eq!(web_service_client_type_measured(None).source, Source::Measured);
    }
}
