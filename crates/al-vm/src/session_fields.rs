//! Every field of [`Session`], each in exactly one class (al-runner issue 8211). The table is the one place a field's
//! class is written, and each check of a class is written next to its field: [`session_classes!`] makes from it a pattern
//! that names every field without `..` (a field left out does not compile, E0027; a field in two classes does not either,
//! E0025), the check that the `refuse` fields hold a new session's value ([`Session::install_refused_field`]) and the
//! rule of a session at rest ([`Session::at_rest_why`]).
//!
//! The classes:
//! - `plain`: a value the session's own code sets, held by value; the type is written next to the name, so a wrong one
//!   does not compile.
//! - `runner`: set by the runner before the login from the run's plan (al-testrun `enter_test_codeunit`); a session
//!   image of the login keeps the target's own value.
//! - `counter`: a count read only as a difference around one call and never by AL code (the readers are cited next to
//!   each): no input or output of the login, so neither imaged nor rendered nor in the login replay key; a later
//!   difference around a call is the same.
//! - `linked`: state that holds handles or is shared between owners (the store, the transaction, the events): a copy of
//!   it is made by hand.
//! - `fresh`: caches and scratch with no AL value; a new session's value serves.
//! - `refuse`: must hold a new session's value (the predicate next to it), else a session image of the login (issue
//!   8211, `login_image.rs`) is not made ([`Session::image_refused_field`]). Install code that ran in a session of its
//!   own is held to the same predicates ([`Session::install_refused_field`], [`Session::install_left`]), except those
//!   marked `[image_only]`, which only the image requires, for the reason next to each. One marked `[install => ...]`
//!   holds the image to its predicate and install code to the stricter one in the brackets besides.
//! - `rest`: no code runs and nothing of a call is left (the predicate next to it); [`Session::at_rest_why`] names the
//!   first that does not hold.
//! - `own`: made from the engine, the host or the run's session flags before any code runs; each session keeps its own.
//!   A predicate next to one is what a session that takes over another's state requires of it.
//!
//! # Session state outside `Session`'s fields
//!
//! The table names every field, but some of what a session holds is kept elsewhere: by the store besides its rows, and
//! in thread-local or process tables (some keyed by a handle's address). Each owner is listed here with what it is:
//! **session** (state of this session that a copy of it must carry), **checked** (the check of the login replay sees it,
//! al-testrun `login_replay.rs`), **follows** (written again by a setter or a constructor from state a copy carries),
//! **run** (one value for the whole thread or process run, not of one session: an id counter, a cache of the program, a
//! diagnostic counter) or **transient** (set and taken within one call; empty at rest). Each is written `static NAME`
//! after its file. al-test-cli `tests/outside_session_state.rs` fails for a `static` of al-vm, al-builtins or al-data
//! (generated files and test code left out) that is not listed here, and for a listed one that is no longer there.
//!
//! The store, besides its rows:
//! - emptied marks (`MemStore::committed_marks`): session.
//! - company copies (`committed_copies`): follows, `restore_baseline` puts them back from `full_copies` (plain).
//! - deleted companies (`committed_dropped_backed_companies`, in `MemStore::committed_marks`): session; the image takes
//!   no login that changes them (al-data `committed_row_changes_from`), and the base shape holds them; a baseline's
//!   bytes and its frozen copy carry them (issue 9233, `MemStore::committed_deleted_companies`).
//! - held columns (`unknown_cols`, `accent_cols`): follows, `MemStore::from_exported` notes every row
//!   (test `baseline::tests::a_baseline_read_back_from_bytes_refuses_what_the_captured_one_refuses`).
//! - stamps, `moves`, `shapes`, the read caches: run (a stamp only says whether a table changed, and the facts that
//!   compare with one are carried as facts: `tx.commit_counter`, `own_read`'s "current", `baseline_origin`).
//!
//! Thread-local and process tables:
//! - `crates/al-builtins/src/errorinfo.rs` `static CALLSTACKS`: session, an ErrorInfo's call stack; checked,
//!   state_render.rs ErrorInfo line.
//! - `crates/al-builtins/src/assumptions.rs` `static HITS`: checked, the check keeps the login's marks next to its state
//!   (`LoginState::of`); a login that is not run again must raise them again.
//! - `crates/al-builtins/src/filter.rs` `static FILTER_LANGUAGE`, `crates/al-builtins/src/ops.rs` `static TURKIC_CODE`:
//!   follows, `Session::restore_carried`.
//! - `crates/al-builtins/src/value.rs` `static BORN_RESTRICTED`: follows, each instance's `born`.
//! - `crates/al-builtins/src/value.rs` `static NEXT` (`FilterGeneration::next`): run (an id counter: a write of a record's filters
//!   takes the next value, and a value is only compared with the one a page reading recorded; the text of a record state
//!   shows none).
//! - `crates/al-builtins/src/key_walk.rs` `static NEXT` (`ReadId::fresh`): run (an id counter: the row buffer and the walk
//!   mark of a record variable take the same id, and the two are only compared with each other).
//! - `crates/al-builtins/src/instance_cycles.rs` `static MADE`, `static PRUNE_AT`, `static GUARDS`, `static LIVE`:
//!   follows, an instance is made by `instance_cycles::shared`, and a thread frees its cycles at its end (`RunEnd`).
//!   `static PAGE_INSTANCES`: run (a function registered once).
//! - `crates/al-builtins/src/xml/cycles.rs` `static NOTED`, `static SWEEP_AT`: run, weak handles of XML nodes that got a
//!   parent and the registry length of the next sweep; a sweep frees only nodes no variable reaches, so AL never sees it.
//! - `crates/al-builtins/src/shared_elements.rs` `static NOTED`: run, per array of a type whose elements are one object a weak
//!   handle and the default object `Clear` gives back, noted before an element is replaced; the login image refuses a noted
//!   array, and the notes of dropped arrays go at a sweep, so AL never sees them.
//! - `crates/al-builtins/src/xml/emptied.rs` `static EMPTIED`, `static PRUNE_AT`: run, weak handles of the empty XmlNode
//!   cells that Clear, ClearAll or a SelectSingleNode that found nothing left, and the length at which dead ones are dropped.
//! - `crates/al-data/src/memory.rs` `static STORE_OPS`: follows, `SqlCounters::restore_left` reads it again.
//! - `crates/al-data/src/memory/row_marks.rs` `static HELD`: transient (scoped by `hold_row_marks` to the code that opens
//!   the company; what nobody took is raised into `HITS` when it ends, also after a panic).
//! - `crates/al-builtins/src/filter.rs` `static DATE_CONTEXT`, `crates/al-builtins/src/placeholder_output.rs`
//!   `static UNANSWERED`, `crates/al-builtins/src/stream.rs` `static OBSERVED`, `static OBSERVED_ANY`,
//!   `crates/al-builtins/src/text.rs` `static UNAUDITED`: transient (scoped by `with_date_context`; taken by the builtin
//!   call, the statement or the procedure end that set it).
//! - `crates/al-builtins/src/filter_option_caption.rs` `static CAPTIONS`, `static MATCHES`: transient (scoped by
//!   `with_captions` to the parse of one filter text, and put back after it).
//! - `crates/al-builtins/src/rendered_text.rs` `static RENDERS`, `static ACTIVE`, `static ALLOWED`,
//!   `static DOTNET_ALLOWED`: run (a marked text keeps its number in the process; a text value keeps its mark).
//! - `crates/al-builtins/src/placeholder_output.rs` `static SIZE_MADE`, `crates/al-vm/src/temp_blob_share.rs`
//!   `static STREAMS_KEPT`: run (process flags that switch a guard on, never off).
//! - `crates/al-builtins/src/permission_shadow.rs` `static ENABLED`, `static ALL`, `static LINES`: run (the shadow
//!   permission log, diagnostics).
//! - `crates/al-builtins/src/inherited.rs` `static INHERITED`: run (the pairs of BC version and measured version for
//!   the summary line, diagnostics; the flagged mark itself is `assume`, kept in `HITS`).
//! - `crates/al-builtins/src/text.rs` `static EMPTY`: run (the buffer the empty texts of a thread share; a write copies it).
//! - `crates/al-data/src/memory/held_cols.rs` `static BACKED_COLS`: run (per identity of a backing, company and table the
//!   columns its rows hold unknown or with a text outside ASCII; equal identities offer equal rows, `Backing::identity`).
//! - `crates/al-data/src/memory.rs` `static STAMPS`, `static NO_COMPANY`, `static ORDER_BUILDS`,
//!   `crates/al-builtins/src/text.rs` `static MARKER_SCANS`, `static UNIT_COUNTS`, `crates/al-vm/src/exec/mod.rs`
//!   `static ON`, `static STATS`: run (stamps and diagnostic counters).
//! - `crates/al-vm/src/lib.rs` `static NEXT_ENGINE_UID`, `crates/al-vm/src/baseline.rs` `static NEXT_ORIGIN`,
//!   `crates/al-data/src/memory/row_writes.rs` `static NEXT_CLOCK`,
//!   `crates/al-vm/src/dotnet/blob_stream.rs` `static NEXT_VIEW`: run (ids handed out once in the process).
//! - `crates/al-vm/src/report_placeholder/files.rs` `static HEADERS`: run (the constant headers of the placeholder files,
//!   built once).
//! - `crates/al-builtins/src/catalog.rs` `static CATALOG`, `crates/al-builtins/src/collation.rs` `static ASCII_WEIGHTS`,
//!   `crates/al-builtins/src/conv/mod.rs` `static CELLS`, `crates/al-builtins/src/features.rs` `static TABLE`,
//!   `crates/al-builtins/src/native/registry.rs` `static TABLE`, `crates/al-builtins/src/page_handle.rs`
//!   `static CLOSED_PAGE`, `crates/al-builtins/src/sysenum.rs` `static LIST`, `crates/al-vm/src/auto_format_writer.rs`
//!   `static EVENTS`, `crates/al-vm/src/platform/fields.rs` `static WHY`, `static PACKAGE_WHY`,
//!   `crates/al-vm/src/platform/mod.rs` `static SHARED`, `crates/al-vm/src/refs.rs` `static C`,
//!   `crates/al-vm/src/report_save/cells.rs` `static CELLS`, `crates/al-vm/src/dotnet/graph_mock.rs` `static CLASSES`:
//!   run (tables of the program and the platform, the same for every session).
//!
//! Every `Session` field in one class of one table (al-runner issue 8211): `plain`, `linked`,
//! `fresh`, `refuse` (a new session's value, the predicate next to the field), `rest` (no code runs,
//! the predicate next to the field) and `own`. The table makes the pattern that names every field,
//! `Session::install_refused_field` (read by `install_left`) and `Session::at_rest_why`; its module
//! comment lists every owner of session state outside the fields (al-test-cli
//! `tests/outside_session_state.rs` keeps it complete). Entry points: `Session::at_rest_why`,
//! `Session::install_refused_field`.

use crate::Session;
use std::collections::{BTreeSet, HashMap, HashSet};

/// The table, handed whole to `$with!`.
macro_rules! session_fields {
    ($with:ident) => {
        $with! {
            plain {
                // A caught error of the login stays GetLastErrorText (state_stamp.rs `last error`).
                last_error: crate::LastError,
                // The object that raised the last error; goes with `last_error`. AL code reads it: a failed save of a page
                // close names TestField only for the page's own error (`pages/close_save_failed.rs`). An install routine
                // that ended with an uncaught error puts it back ([`Session::forget_uncaught_raise`]).
                error_raised_in: Option<usize>,
                raised_before: Option<usize>,
                isolated_storage: HashMap<(String, String), (String, bool, bool)>,
                isolated_committed: HashMap<(String, String), (String, bool, bool)>,
                isolated_written_in_codeunit: HashSet<(String, String)>,
                login_storage: crate::login_left_storage::LoginStorage,
                // The session's baseline bookkeeping (`restore_baseline`).
                company_built: bool,
                // What the session's own code wrote or resolved (lib.rs).
                demo_written: crate::records::demo_written::DemoWritten,
                gl_setup_written: bool,
                setup_caption_read_early: bool,
                table_connections: HashSet<(i32, String)>,
                default_table_connection: HashMap<i32, String>,
                sequences: HashMap<(String, String), crate::sessionops::Sequence>,
                sequences_changed: HashMap<(String, String), crate::sessionops::SequenceChange>,
                // Guid and SystemId draws and their key (state_stamp.rs `counters`).
                next_guid: u64,
                guid_key: u64,
                // `Random`: the sequence itself and every count next to it (state_stamp.rs `random`).
                unseeded_base: i32,
                randomized_with_seed: bool,
                rng: al_host::random::NetRandom,
                random_draws: u64,
                reseeded_in_test: bool,
                inherited_draws: u64,
                run_seeded_in_test: bool,
                carried_draws: u64,
                unseeded_randomizes: i32,
                // Row-version counters (state_stamp.rs `counters`; `install_row_version`: `mark_install_end`).
                next_row_version: i64,
                install_row_version: i64,
                autoinc: crate::autoinc::Counters,
                baseline_rows: BTreeSet<u32>,
                http_policy: Option<&'static str>,
                tdd_reached: BTreeSet<String>,
                // A record's own read is current against it (state_render.rs `own_read`).
                commits: u64,
                blob_sources: crate::blob_transfer::Sources,
                marks: crate::tables::SessionMarks,
                application_areas: String,
                login_areas: Option<crate::login_areas::LoginAreas>,
                company_unknown: HashMap<(String, u32), String>,
                full_copies: BTreeSet<String>,
                // Kept until the session's data is replaced (`crate::state::RestampedRows`).
                restamped_rows: Vec<crate::state::RestampedRows>,
                // The clock: offset, last system stamp, key and draws (state_stamp.rs `counters`).
                waited_ms: i64,
                encrypted: HashMap<String, String>,
                encryption_key: crate::EncryptionKey,
                last_stamp: i64,
                clock_key: u64,
                clock_draws: u64,
                caption_translations: Vec<(String, i32, String)>,
                full_get_rows: crate::partial::FullGetRows,
                ui_caption_translated: Vec<(String, i32)>,
            }
            runner {
                // Set by al-testrun `enter_test_codeunit` before the login, from the run's plan: the number sequences'
                // refusal mark (al-runner issue 8152) and the codeunit's isolation settings.
                numbers_unmeasured,
                in_test_codeunit,
                isolation_from_hub,
                on_test_runner_hub,
                hub_disabled,
                // A function of the program and the isolation, both in the login replay key (al-testrun `started_open::plan`),
                // besides `wrong_read`, which the image carries next to these fields (`Session::take_wrong_read`).
                started_open [own_key_field],
                // TestIsolation = Codeunit (`records/blob_saves.rs`).
                blob_saves,
                // The login replay key holds the codeunit only when the login read it (`StartKey::codeunit`, ADR-073
                // amendment 2026-12-19), not in the state lines; `Key::test_codeunit` is a detail the lookup reads.
                test_object [own_key_field],
                // The run's one login a Disabled codeunit on the hub carried, and the login of the session runner 130450
                // runs its codeunits in after it (`held_login.rs` `HeldLogins`): set by al-testrun `open_company` and
                // carried by the baselines; an image keeps the target's own.
                held_logins,
                // The session's data is what a test codeunit left (`Baseline::codeunit_left`): set by the baseline.
                codeunit_left,
                // The sequences a later codeunit gets from the number sequence rule (`Baseline::later_codeunit_sequences`).
                later_codeunit_sequences,
            }
            counter {
                // Read only as a difference around one call, never by AL code: `page_run_close.rs`,
                // `pages/rows.rs`, `pages/document_handler_error.rs` (written by `caught_errors.rs`).
                caught_errors,
                // Report text only, never read by AL code (`trapped_errors.rs`); emptied when a test starts.
                trapped,
                // The effect log (ADR-087, `effect_log.rs`): read only as the window since a mark of the same session. No
                // gate reads it yet; al-testrun `effect_check.rs` compares it with the counters above.
                effect_log,
                // `records.rs` (`SqlCounters::enter`), `isdirty.rs`, `globaltriggers.rs` (written by `lib.rs`). Real
                // logins of one key differ in it: the WorkDate step's recorded run (al-testrun `install::LoginMemo`)
                // answers without the call.
                calls_made,
                // `pages.rs` (`write_mark`, compared before and after: `page_run_close.rs`, `pages/next_held_row_read.rs`,
                // `pages/part_save_swallowed.rs`, `pages/list_factbox_new_line.rs`, `pages/code_inserted_new_line.rs`).
                // The stores keep the marks it gave their rows (`row_writes.rs`), compared with a mark of the same clock
                // only: a new session's clock has an id of its own, and the marks of another reach it as 0 (al-data
                // `row_writes.rs`), so a session that takes over a store or a temporary table needs no value of it.
                writes,
                // `pages/empty_part_rec.rs` (`landing_store_state`).
                rollbacks,
                // `records/flowfield_place.rs`: around the loop over one record's rows. A record that holds such a read is
                // not imaged (`login_image/record.rs`).
                latest_selects,
            }
            linked {
                singletons,
                store,
                temps,
                sql,
                baseline_origin,
                media,
                media_removed,
                work_date,
                global_language,
                tx,
                ui_state,
                events,
                // The live Temp Blob records; install code is held to `as_new` (`install_left`).
                temp_blob_impl_fields,
                // The group 1 entries: the image carries those no record refers to (`Group1Filters::image`), the thaw's
                // target holds a new session's (`unwritten_fact_why`); install code leaves no table a group 1 filter
                // (main's rule for it, `install_left`).
                global_group1,
            }
            fresh {
                spare_vecs,
                // Reset at the start of each method on such a record and read at its end (`records/lookup_walk.rs`).
                lookup_served,
                // Reset at each StartSession and read only by the end of that call (`bgsession.rs`).
                background_measured_at,
                background_notes,
                // Read only by table procedure calls on a record variable a Rename left its xRec on (kept by a weak handle),
                // and by RecordRef.GetTable of a served xRec (`records/xrec_operation.rs`).
                xrec_operation,
                // Read only for the call whose serial it notes (`clear_shared_codeunit/walk.rs`).
                walk_test_locals,
                // Weak handles of this session's own arrays (`returned_array.rs`).
                array_origins,
                // Reset at each `Ctx::auto_format_field_places` and read right after it (`pages/format.rs`).
                auto_format_procedure_returned,
                ret_used,
                receiver,
                exited_with_value,
                constants,
                initial_cache,
                adhoc_tables,
                resource_reads,
                // Counts and insert stamps al-testrun compares within one test only (`sequence_start.rs`; install_left.rs
                // keeps none of them either): a test's differences of the counts are the same from any start, and the
                // insert stamps are asked only for sequences inserted since the test's start, so none from the login. The
                // number sequence steps of the open transaction (`sequence_start/tx_changes.rs`) are that session's
                // transaction's.
                access_notes,
            }
            refuse {
                // `--explain`: the fault sites of the login code are that session's. Set from the caller before install
                // code runs.
                fault_trace [image_only] => |s: &Session| !s.fault_trace,
                // The keys the login set stay noted in `isolated_written_in_codeunit` (plain), and the first test method
                // empties this set (`start_test_method`): the image takes a login that set keys (corpus PR 1869,
                // LoginA.al:396, read by LoginSession.al:1542 "pre istore" in "ML T WS Disabled"). Before that first test only a page
                // background task reads it (`worker_sees`), which, without the set, refuses where the login's own
                // session answers. Install code is held to an empty set besides.
                isolated_set_in_test [install => |s: &Session| s.isolated_set_in_test.is_empty()]
                    => |s: &Session| s.isolated_set_in_test.is_subset(&s.isolated_written_in_codeunit),
                // Nothing is noted before a test codeunit's first test (`begin_codeunit_row_locks`).
                row_locks => |s: &Session| s.row_locks.as_new(),
                // Nothing is noted before a test codeunit's transaction begins (`sequence_tx.rs`).
                sequence_tx => |s: &Session| !s.sequence_tx_active(),
                unmeasured => |s: &Session| s.unmeasured.as_new(),
                // A task holds code to run.
                tasks => |s: &Session| s.tasks.as_new();
                    stop => |_| Stop::Value(|s| s.tasks.stop_form()),
                sessions_started => |s: &Session| s.sessions_started == 0;
                    stop => |_| Stop::Value(|s| crate::state_render::content(&s.sessions_started)),
                crm_stores => |s: &Session| s.crm_stores.as_new();
                    stop => |_| Stop::Value(|s| s.crm_stop_form()),
                // Set by al-testrun after install code ran (`start_singles`), not held of it.
                si_track [image_only] => |s: &Session| s.si_track.is_none(),
                singles_unclaimed => |s: &Session| s.singles_unclaimed.is_empty(),
                seed_refusal => |s: &Session| s.seed_refusal.is_none(),
                tx_model => |s: &Session| s.tx_model == crate::TxModel::default(),
                iso_min => |s: &Session| s.iso_min.as_new(),
                runner_permission_step => |s: &Session| !s.runner_permission_step,
                test_method_permissions => |s: &Session| s.test_method_permissions.is_none(),
                runner_host => |s: &Session| s.runner_host.as_new(),
                permission_roles => |s: &Session| s.permission_roles.is_empty(),
                permissions => |s: &Session| s.permissions.is_none(),
                runner_permission_sets => |s: &Session| !s.runner_permission_sets,
                shadow_roles => |s: &Session| s.shadow_roles.is_empty(),
                shadow_active => |s: &Session| !s.shadow_active,
                shadow_lower_bound => |s: &Session| !s.shadow_lower_bound,
                report_refusal_after_denial => |s: &Session| s.report_refusal_after_denial.is_none(),
                scratch_messages => |s: &Session| s.scratch_messages.is_none(),
                // Noted only under a `[Test]` method (`temp_blob_impl_field.rs`); the image carries none.
                test_local_blob_fields => |s: &Session| s.test_local_blob_fields.as_new(),
                capture => |s: &Session| s.capture.is_none(),
                form => |s: &Session| s.form == crate::Form::Plain,
                debug => |s: &Session| s.debug.is_none(),
                error_scopes => |s: &Session| s.error_scopes.as_new(),
                // A buffer holding the appended-key mark (`records/appended_key.rs`) is one the image and install code do not carry.
                appended_key_marked => |s: &Session| !s.appended_key_marked,
                // Install code is held to `as_new` (`install_left`); a list of gone handles answers as an empty one.
                variant_refs [image_only] => |s: &Session| s.variant_refs.holds_no_live_handle(),
                // The .NET host process is the session's own.
                dotnet => |s: &Session| s.dotnet.as_new();
                    // What a later call can still reach; a stop that made a host call differs.
                    stop => |_| Stop::Value(|s| s.dotnet.stop_form()),
                sleep_budget => |s: &Session| s.sleep_budget.is_none(),
                slept_in_test => |s: &Session| s.slept_in_test == 0,
                // Files and placeholders live outside the session.
                temp_files => |s: &Session| s.temp_files == 0;
                    // The count names the next temporary file (`File.CreateTempFile`).
                    stop => |_| Stop::Value(|s| crate::state_render::content(&s.temp_files)),
                render_pending_files => |s: &Session| s.render_pending_files.is_empty();
                    stop => |_| Stop::Value(|s| crate::login_image::fields::Canon::canon(&s.render_pending_files)),
                placeholder_files => |s: &Session| s.placeholder_files.as_new();
                    stop => |_| Stop::Value(|s| s.placeholder_files.stop_form()),
                // What the run saw of a RecordRef over the database Field table lives with its buffer. Not held of
                // install code, whose RecordRefs end with it.
                relation_field_no_refs [image_only] => |s: &Session| s.relation_field_no_refs.as_new(),
                // The marks of the stored rows of temporary Field tables live beside those tables: an image takes a login
                // that left none. Not held of install code, whose temporary tables end with it.
                assumed_values_stored [image_only] => |s: &Session| s.assumed_values_stored.is_empty(),
                // Set only by a test page call (`pages/part_update_left_view.rs`), which install code never makes.
                test_filter_steps [image_only] => |s: &Session| s.test_filter_steps.is_none(),
                pages => |s: &Session| crate::install_left::clients::pages_as_new(&s.pages, crate::install_left::reads::Weaks::All);
                    // What code can still reach of its lists of weak references.
                    stop => |s: &Session| {
                        Stop::AsNew(crate::install_left::clients::pages_as_new(&s.pages, crate::install_left::reads::Weaks::Live))
                    },
                // The cell tap is report only and set from the run's flags (`observer_tap.rs`): the image takes a login
                // whose tap recorded nothing, and the thaw's target keeps its own. Install code is held to a tap that is
                // off besides.
                coverage [install => |s: &Session| s.coverage.cells.is_none()]
                    => |s: &Session| crate::install_left::clients::coverage_at_rest(&s.coverage);
                    // What AL code reads of it; the runner's own records keep the rest from a new session's value.
                    stop => |_| Stop::Value(|s| crate::install_left::clients::coverage_read_by_al(&s.coverage)),
                report => |s: &Session| crate::install_left::clients::report_as_new(&s.report, crate::install_left::reads::Weaks::All);
                    // What code can still reach of its lists of weak references, and two flags by value.
                    stop => |s: &Session| crate::install_left::clients::report_stop(&s.report),
            }
            rest {
                depth => |s: &Session| s.depth == 0,
                xp_pass_views => |s: &Session| s.xp_pass_views.is_empty(),
                xp_last_starts => |s: &Session| s.xp_last_starts.iter().all(|(w, _)| w.strong_count() == 0),
                frames => |s: &Session| s.frames.is_empty(),
                runner_steps => |s: &Session| s.runner_steps == 0,
                // Set and cleared around one interface call (`run_iface`): false whenever no call runs.
                next_interface_call => |s: &Session| !s.next_interface_call,
                // Set by `run_call` and taken by the callee's frame or cleared after the call: empty and false whenever no
                // call runs.
                next_call => |s: &Session| {
                    s.next_call.origins.is_empty() && !s.next_call.receiver && s.next_call.own_records.is_empty()
                },
                xp_unlinked_passes => |s: &Session| s.xp_unlinked_passes.is_empty(),
                xp_link_hidden => |s: &Session| s.xp_link_hidden.is_empty(),
                call_stack => |s: &Session| s.call_stack.is_empty(),
                runner_frames => |s: &Session| s.runner_frames.is_empty(),
                // Set around one Validate or Modify (records/flowfield_key.rs): None whenever no call runs.
                lookup_write => |s: &Session| s.lookup_write.is_none(),
                // Diagnostics of a refusal (`--explain`, the reason text): AL code cannot read `fault_site`, `fault_site_lost` or
                // `error_finals`. An install routine the runner stopped clears them ([`Session::forget_refusal`]).
                fault_site => |s: &Session| s.fault_site.is_empty(),
                fault_site_lost => |s: &Session| !s.fault_site_lost,
                install_scope => |s: &Session| !s.install_scope,
                company_build => |s: &Session| !s.company_build,
                // Set around the test session's company open (al-testrun `install::test_session_company_open`).
                opening_company => |s: &Session| !s.opening_company,
                // Set around one test method's call (al-testrun `run.rs`).
                test_method => |s: &Session| s.test_method == Default::default(),
                company_open_assumed => |s: &Session| s.company_open_assumed.get() == al_builtins::assumptions::HitBits::EMPTY,
                background_session => |s: &Session| !s.background_session,
                install_without_client => |s: &Session| !s.install_without_client,
                dirty_ops_open => |s: &Session| s.dirty_ops_open == 0,
                dirty_frames => |s: &Session| s.dirty_frames.is_empty(),
                live_xrecs => |s: &Session| s.live_xrecs.iter().all(|w| w.strong_count() == 0),
                session_id_override => |s: &Session| s.session_id_override.is_none(),
                truncate_undo => |s: &Session| s.truncate_undo.is_empty(),
                validating => |s: &Session| s.validating.is_empty(),
                stamp_validating => |s: &Session| s.stamp_validating.is_empty(),
                validate_site => |s: &Session| s.validate_site.is_none(),
                validate_sites => |s: &Session| s.validate_sites.is_empty(),
                shared_views => |s: &Session| s.shared_views.at_rest(),
                write_trigger_runs => |s: &Session| s.write_trigger_runs.is_empty(),
                plain_proc_xrec => |s: &Session| s.plain_proc_xrec.is_empty(),
                ext_xrec_triggers => |s: &Session| s.ext_xrec_triggers == 0,
                ext_before_watch => |s: &Session| s.ext_before_watch.borrow().is_empty(),
                insert_delete_calls => |s: &Session| s.insert_delete_calls.borrow().is_empty(),
                write_calls => |s: &Session| s.write_calls.borrow().is_empty(),
                running_ops => |s: &Session| s.running_ops.borrow().is_empty(),
                statement_table_triggers => |s: &Session| s.statement_table_triggers.is_empty(),
                modify_all_pk_xrec => |s: &Session| !s.modify_all_pk_xrec,
                // Pushed and popped around one row of a descending DeleteAll (`records/delete_all_order.rs`).
                row_code_unmeasured => |s: &Session| s.row_code_unmeasured.borrow().is_empty(),
                shared_xrecs => |s: &Session| s.shared_xrecs.is_empty(),
                iface_frames => |s: &Session| s.iface_frames.is_empty(),
                run_callers => |s: &Session| s.run_callers.is_empty(),
                field_error_form => |s: &Session| s.field_error_form.is_none(),
                error_finals => |s: &Session| s.error_finals.is_none(),
                var_alias_watch => |s: &Session| s.var_alias_watch.is_empty(),
                permission_from_al => |s: &Session| !s.permission_from_al,
                permission_from_recordref => |s: &Session| !s.permission_from_recordref,
                record_calls => |s: &Session| s.record_calls.is_empty(),
                setfilter_from_al => |s: &Session| !s.setfilter_from_al,
                setfilter_from_fieldref => |s: &Session| !s.setfilter_from_fieldref,
                permission_autocalc => |s: &Session| !s.permission_autocalc,
                permission_page_calc => |s: &Session| !s.permission_page_calc,
                find_first_read => |s: &Session| !s.find_first_read,
                al_record_call => |s: &Session| s.al_record_call.is_none(),
                permission_opening_source => |s: &Session| s.permission_opening_source.is_none(),
                permission_caller => |s: &Session| s.permission_caller.is_none(),
                permission_run_object => |s: &Session| s.permission_run_object.is_none(),
                ref_receiver_local => |s: &Session| !s.ref_receiver_local,
                bulk_modify => |s: &Session| s.bulk_modify.is_none(),
                event_writes => |s: &Session| s.event_writes.is_fresh(),
                set_value_from_variant => |s: &Session| !s.set_value_from_variant,
                written_arg => |s: &Session| s.written_arg.is_none(),
                lone_assert => |s: &Session| s.lone_assert.is_none(),
                host_new_running => |s: &Session| s.host_new_running.is_none(),
                part_open_running => |s: &Session| !s.part_open_running,
                host_move_running => |s: &Session| s.host_move_running.is_none(),
                part_sync_keeps_same_link => |s: &Session| s.part_sync_keeps_same_link.is_none(),
                copy_company => |s: &Session| s.copy_company.is_none(),
                package_load => |s: &Session| !s.package_load,
                get_load => |s: &Session| !s.get_load,
                sysid_load => |s: &Session| !s.sysid_load,
                find_load => |s: &Session| s.find_load.is_none(),
                find_through_recordref => |s: &Session| s.find_through_recordref.is_none(),
                through_recordref => |s: &Session| !s.through_recordref,
            }
            own {
                // The same engine: al-testrun keys what it keeps by `Engine::uid`.
                engine,
                // Set by the run's session flags before any code runs (al-testrun `SessionFlags::apply`).
                no_client,
                // A temporary table's id is never observable: each session takes new ids from its own counter.
                next_temp,
                temp_release,
                // Made from the engine's test data.
                restored_row_version,
                // Made from the host's identity: code may not change the company or the user.
                cx => |s: &Session| {
                    *s.cx.company == *s.host.identity.company_name() && *s.cx.user == *s.host.identity.user_id()
                },
                ignore_permission_mock,
                permissions_off,
                // The session's own stop flag, set from another thread.
                stop,
                // Clock, identity, seeds and files, made from the run's settings; the files are the session's own.
                host => |s: &Session| !s.host.files.changed();
                    // The writes and removals since the file system was made, where it counts them.
                    stop => |s: &Session| match s.host.files.change_count() {
                        Some(_) => Stop::Value(|s| crate::state_render::content(&s.host.files.change_count())),
                        None => Stop::AsNew(!s.host.files.changed()),
                    },
                // Made from the host's identity and the engine's test data.
                companies,
                // Made from the shared test-data provider, the same in every session of the run.
                backed_companies,
            }
        }
    };
}

/// The table, for a module that makes more of it (`login_image/fields.rs` makes the image's copy of the `plain` fields).
pub(crate) use session_fields;

/// Makes, from the table: the pattern that names every field, the type check of the `plain` fields,
/// [`Session::image_refused_field`], [`Session::install_refused_field`] and [`Session::at_rest_why`].
macro_rules! session_classes {
    (
        plain { $($p:ident: $pt:ty,)* }
        runner { $($n:ident $([$nk:ident])?,)* }
        counter { $($c:ident,)* }
        linked { $($l:ident,)* }
        fresh { $($f:ident,)* }
        refuse { $($r:ident $([$tag:ident $(=> $ip:expr)?])? => $rp:expr $(; stop => $rs:expr)?,)* }
        rest { $($s:ident => $sp:expr,)* }
        own { $($o:ident $(=> $op:expr $(; stop => $os:expr)?)?,)* }
    ) => {
        // Every field in exactly one class, and each `plain` field of the type written next to it.
        const _: fn(&Session) = |session| {
            let Session { $($p: _,)* $($n: _,)* $($c: _,)* $($l: _,)* $($f: _,)* $($r: _,)* $($s: _,)* $($o: _,)* } =
                session;
            $(let _: &$pt = &session.$p;)*
        };

        impl Session {
            /// The first field of the `refuse` class, or of the `own` class with a requirement, that does not hold what
            /// the session image of the login requires (`login_image.rs`); `None` when each does. Each predicate of the
            /// class, those marked `[image_only]` included, the install code's stricter ones of `[install => ...]` left
            /// out.
            pub(crate) fn image_refused_field(&self) -> Option<&'static str> {
                $(image_check!(self, $r $([$tag $(=> $ip)?])? => $rp);)*
                $($(
                    let holds: fn(&Session) -> bool = $op;
                    if !holds(self) {
                        return Some(stringify!($o));
                    }
                )?)*
                None
            }

            /// The first field of the `refuse` class (those marked `[image_only]` left out), or of the `own` class with
            /// a requirement, that does not hold what a new session holds; `None` when each does. What install code
            /// that ran in a session of its own must leave as a new session holds it (`Session::install_left`).
            pub(crate) fn install_refused_field(&self) -> Option<&'static str> {
                self.install_refused_fields().into_iter().next()
            }

            /// Each field [`Session::install_refused_field`] checks, as stopped Company Triggers must leave it
            /// (`stop_left.rs`): by the form written after `; stop =>` (a value, what code can still reach, or left to
            /// the owner it names), else held to a new session's value.
            pub(crate) fn refused_reads(&self) -> Vec<crate::install_left::reads::Read> {
                use crate::install_left::reads::{Stop, with_stop};
                let mut rows = Vec::new();
                $(refused_read!(self, rows, $r $([$tag $(=> $ip)?])? => $rp $(; $rs)?);)*
                $($({
                    let holds: fn(&Session) -> bool = $op;
                    let holds = holds(self);
                    #[allow(unused_variables)]
                    let stop = Stop::AsNew(holds);
                    $(let form: fn(&Session) -> Stop = $os; let stop = form(self);)?
                    rows.push(with_stop(holds, stringify!($o), stop));
                })?)*
                rows
            }

            /// Every field [`Session::install_refused_field`] checks that does not hold, in the order of the table.
            fn install_refused_fields(&self) -> Vec<&'static str> {
                let mut fields = Vec::new();
                $(install_check!(self, fields, $r $([$tag $(=> $ip)?])? => $rp);)*
                $($(
                    let holds: fn(&Session) -> bool = $op;
                    if !holds(self) {
                        fields.push(stringify!($o));
                    }
                )?)*
                fields
            }

            /// The first field of the `rest` class that does not hold a session at rest, by its name; `None` at rest:
            /// no code runs and nothing of a call is left.
            pub(crate) fn at_rest_why(&self) -> Option<&'static str> {
                $(
                    let holds: fn(&Session) -> bool = $sp;
                    if !holds(self) {
                        return Some(stringify!($s));
                    }
                )*
                None
            }
        }
    };
}

/// One `refuse` predicate in [`Session::install_refused_fields`]: a predicate marked `[image_only]` is only type checked;
/// the field of one with `[install => ...]` does not hold when its predicate or the stricter one fails.
macro_rules! install_check {
    ($s:expr, $out:ident, $r:ident [image_only] => $rp:expr) => {
        let _: fn(&Session) -> bool = $rp;
    };
    ($s:expr, $out:ident, $r:ident [install => $ip:expr] => $rp:expr) => {
        let (holds, stricter): (fn(&Session) -> bool, fn(&Session) -> bool) = ($rp, $ip);
        if !holds($s) || !stricter($s) {
            $out.push(stringify!($r));
        }
    };
    ($s:expr, $out:ident, $r:ident => $rp:expr) => {
        let holds: fn(&Session) -> bool = $rp;
        if !holds($s) {
            $out.push(stringify!($r));
        }
    };
}

/// One `refuse` row of [`Session::refused_reads`]: none for a predicate marked `[image_only]`; the stricter predicate of
/// `[install => ...]` besides; the stop form after `; stop =>`, else [`Stop::AsNew`](crate::install_left::reads::Stop).
macro_rules! refused_read {
    ($s:expr, $out:ident, $r:ident [image_only] => $rp:expr $(; $rs:expr)?) => {
        let _: fn(&Session) -> bool = $rp;
        $(let _: fn(&Session) -> Stop = $rs;)?
    };
    ($s:expr, $out:ident, $r:ident [install => $ip:expr] => $rp:expr $(; $rs:expr)?) => {
        let (holds, stricter): (fn(&Session) -> bool, fn(&Session) -> bool) = ($rp, $ip);
        refused_read!(@row $s, $out, $r, holds($s) && stricter($s) $(; $rs)?);
    };
    ($s:expr, $out:ident, $r:ident => $rp:expr $(; $rs:expr)?) => {
        let holds: fn(&Session) -> bool = $rp;
        refused_read!(@row $s, $out, $r, holds($s) $(; $rs)?);
    };
    (@row $s:expr, $out:ident, $r:ident, $holds:expr) => {
        let holds = $holds;
        $out.push(with_stop(holds, stringify!($r), Stop::AsNew(holds)));
    };
    (@row $s:expr, $out:ident, $r:ident, $holds:expr; $rs:expr) => {
        let form: fn(&Session) -> Stop = $rs;
        $out.push(with_stop($holds, stringify!($r), form($s)));
    };
}

/// One `refuse` entry in [`Session::image_refused_field`]: its predicate; the install code's one of `[install => ...]` is
/// only type checked.
macro_rules! image_check {
    ($s:expr, $r:ident [image_only] => $rp:expr) => {
        image_check!($s, $r => $rp);
    };
    ($s:expr, $r:ident [install => $ip:expr] => $rp:expr) => {
        let _: fn(&Session) -> bool = $ip;
        image_check!($s, $r => $rp);
    };
    ($s:expr, $r:ident => $rp:expr) => {
        let holds: fn(&Session) -> bool = $rp;
        if !holds($s) {
            return Some(stringify!($r));
        }
    };
}

session_fields!(session_classes);

#[cfg(test)]
pub(crate) mod tests;
