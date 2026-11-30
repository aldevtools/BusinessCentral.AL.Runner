//! What install code that ran in a session of its own left besides its data (al-testrun `install_once.rs`, al-runner
//! issue 8144). A test codeunit's session that starts from it must start exactly as the session in which the install code
//! ran would go on: the data ([`crate::Baseline`]) and [`InstallLeft`] are carried, and every other field of [`Session`]
//! must still hold what a new session holds ([`Session::install_left`] checks each, by name).
//!
//! , `install_left/clients.rs` (~260): What install code that ran in a session of its own left (al-
//! testrun `install_once.rs`): `Session::install_left` names every `Session` field (carried in
//! `Baseline` or `InstallLeft`, checked against a new session's value, or not written by install code
//! with the reason) and returns `None` when one differs; the sub-states answer `as_new` in their
//! owners (`SqlCounters::left_inactive`, `DotNetState::as_new`, al-host `FileSystem::changed`, ...).
//! `restore_install_left` starts a new session from it. Entry points: `Session::install_left`,
//! `restore_install_left`, `InstallLeft`.

use crate::Session;

pub(crate) mod clients;

/// The state besides the data that a session starting from the install code's session takes over
/// ([`Session::install_left`], [`Session::restore_install_left`]).
#[derive(Clone)]
pub struct InstallLeft {
    /// GlobalLanguage and WorkDate.
    carried: crate::CarriedState,
    /// How far the install code moved the session's clock (`Sleep`, clock readings, stamps: `waited_ms`), and how many
    /// stamp draws it made (`clock_draws`).
    clock_ms: i64,
    clock_draws: u64,
    /// The isolated storage keys it set (`Session::isolated_written_in_codeunit`, isolated_storage_reads.rs).
    isolated_written: std::collections::HashSet<(String, String)>,
    /// Its last Commit made writes durable (`TxState::last_commit_wrote`, min_row_version.rs).
    last_commit_wrote: bool,
    /// `Database.CurrentTransactionType` after its last Commit (`TxState::transaction_type`; an AL `Commit` keeps it), and
    /// what it rests on when no case pins it (`TxState::type_origin`): code that reads it before the first test method starts
    /// sees both.
    transaction_type: i32,
    type_origin: crate::transaction_type::TypeOrigin,
    /// What the SQL counters it never read noted (`SqlCounters::left_inactive`).
    sql: crate::sqlcount::SqlLeft,
    /// `EventState::caption_context_revision`: moved by a GlobalLanguage change and a binding; compared only with the value a
    /// page noted when it opened, so it is carried as it is.
    caption_context_revision: u64,
    /// How many events each subscriber handled (`EventStats::calls`, counted at dispatch.rs:322). Its one reader is the
    /// Event Subscription row's "Number of Calls" and the active-instances column next to it (platform/mod.rs:358
    /// `with_event_stats`); nothing clears it, so a session in which the install code ran reads these counts.
    subscriber_calls: std::collections::HashMap<(usize, usize), i64>,
}

impl Session {
    /// What the install code left besides its data, when every other field of the session holds what a new session
    /// holds; otherwise the first term that does not, by its field name (the caller then runs the install code in each
    /// test codeunit's own session, and its `--timings` line names the term). Called after the install code ran and
    /// before [`Session::capture_baseline`], which commits and clears what it captures.
    ///
    /// Every field is named: a new field of `Session` does not compile here until it is decided. Each is one of
    /// - carried: in the `Baseline` the caller captures, or in [`InstallLeft`] (the comment says which);
    /// - not written by install code, or the same in every session of the run (the comment gives the reason);
    /// - checked, a field without a comment: [`Session::at_rest_why`] (what runs now, the `rest` class of the session field
    ///   table, `session_fields.rs`) or [`Session::not_as_new_why`] (what a test reads, and the owners' sub-states)
    ///   require a new session's value.
    ///
    /// The terms, in the order they are tried: [`Session::at_rest_why`], `error_raised_in`,
    /// [`Session::not_as_new_why`], then `sql` (`SqlCounters::left_inactive`).
    pub fn install_left(&self) -> Result<InstallLeft, &'static str> {
        let Session {
            // Same engine: the caller keys what it keeps by `Engine::uid`.
            engine: _,
            last_error: _,
            // Counts read only as a difference around one call (pages/modal_handler_error.rs).
            caught_errors: _,
            depth: _,
            // Spare allocations, no AL value.
            spare_vecs: _,
            xp_pass_views: _,
            frames: _,
            next_interface_call: _,
            next_own_locals: _,
            xp_unlinked_passes: _,
            xp_link_hidden: _,
            call_stack: _,
            error_raised_in: _,
            runner_frames: _,
            // Diagnostics of the run (`--explain`), set from the caller before any code runs.
            fault_trace: _,
            fault_site: _,
            fault_site_lost: _,
            // Carried: the Baseline (storage), committed = storage after the last Commit (checked below).
            isolated_storage: _,
            isolated_committed: _,
            isolated_set_in_test: _,
            // Carried in InstallLeft.
            isolated_written_in_codeunit: _,
            // Checked (`not_as_new_why`): nothing is noted before a test codeunit's first test
            // (`begin_codeunit_row_locks`).
            row_locks: _,
            unmeasured: _,
            tasks: _,
            install_scope: _,
            company_build: _,
            // Set from the run's session flags before any code runs, the same in every session of the run.
            no_client: _,
            background_session: _,
            sessions_started: _,
            install_without_client: _,
            // Carried: `Baseline::company_built`.
            company_built: _,
            // Carried: `Baseline::held_logins`.
            held_logins: _,
            // Carried: `Baseline::codeunit_left`.
            codeunit_left: _,
            demo_written: _,
            gl_setup_written: _,
            setup_caption_read_early: _,
            table_connections: _,
            default_table_connection: _,
            crm_stores: _,
            // Carried: the Baseline.
            sequences: _,
            sequences_changed: _,
            // Counts and insert stamps al-testrun compares within one test only (`sequence_start.rs`).
            access_notes: _,
            // Set by the caller after the install code, from the run's order (al-testrun `order_hint.rs`).
            numbers_unmeasured: _,
            singletons: _,
            // Set by the caller after the install code, from the run's lane (`single_lane.rs`).
            si_track: _,
            singles_unclaimed: _,
            // Carried: the Baseline.
            store: _,
            // Tables of temporary records: no AL value of the install code outlives it (its instances end, and the
            // single instances are reset, al-testrun install.rs `run_apps_under_test`), so none is reachable.
            temps: _,
            next_temp: _,
            temp_release: _,
            // Carried: the Baseline.
            next_guid: _,
            guid_key: _,
            unseeded_base: _,
            randomized_with_seed: _,
            // The Random stream: moved only by a draw or a reseed, which `random_draws`, `randomized_with_seed` and
            // `unseeded_randomizes` count.
            rng: _,
            random_draws: _,
            // Counts read only as a difference around one call (isdirty.rs, globaltriggers.rs, records.rs).
            calls_made: _,
            sql: _,
            dirty_ops_open: _,
            dirty_frames: _,
            live_xrecs: _,
            reseeded_in_test: _,
            inherited_draws: _,
            run_seeded_in_test: _,
            carried_draws: _,
            unseeded_randomizes: _,
            // Carried: the Baseline.
            next_row_version: _,
            // Counts read only as a difference around one call (pages.rs, pages/empty_part_rec.rs).
            deletes: _,
            rollbacks: _,
            install_row_version: _,
            // Made from the engine's test data, the same in every session of the run.
            restored_row_version: _,
            session_id_override: _,
            // Carried: the Baseline.
            autoinc: _,
            truncate_undo: _,
            validating: _,
            stamp_validating: _,
            validate_events: _,
            validate_site: _,
            validate_sites: _,
            write_trigger_runs: _,
            plain_proc_xrec: _,
            ext_xrec_triggers: _,
            ext_before_watch: _,
            row_code_unmeasured: _,
            shared_proc_xrec: _,
            iface_frames: _,
            run_callers: _,
            cx: _,
            // Carried: `Baseline::install_rows` (the session has no baseline, so it is empty).
            baseline_rows: _,
            baseline_origin: _,
            seed_refusal: _,
            // Set before each builtin call and each routine return that reads it.
            ret_used: _,
            exited_with_value: _,
            field_error_form: _,
            showing_row_version: _,
            error_finals: _,
            var_alias_watch: _,
            tx_model: _,
            in_test_codeunit: _,
            isolation_from_hub: _,
            hub_disabled: _,
            blob_saves: _,
            iso_min: _,
            runner_permission_step: _,
            runner_host: _,
            // Set from the run's session flags before any code runs.
            ignore_permission_mock: _,
            permissions_off: _,
            permission_roles: _,
            permissions: _,
            runner_permission_sets: _,
            shadow_roles: _,
            shadow_active: _,
            shadow_lower_bound: _,
            permission_from_al: _,
            permission_from_recordref: _,
            record_calls: _,
            setfilter_from_al: _,
            permission_autocalc: _,
            permission_page_calc: _,
            find_first_read: _,
            al_record_call: _,
            permission_opening_source: _,
            report_refusal_after_denial: _,
            permission_caller: _,
            permission_run_object: _,
            query_receiver: _,
            keyref_receiver_local: _,
            test_object: _,
            http_policy: _,
            scratch_messages: _,
            test_local_blob_fields: _,
            tdd_reached: _,
            global_group1: _,
            // Set by the caller after the install code (al-testrun run.rs: capture, debugger).
            capture: _,
            form: _,
            debug: _,
            // Constants of the program built on first use: the same values in every session.
            constants: _,
            // The stop flag of the session's own time limit, set from another thread.
            stop: _,
            // Compared only with a count noted earlier in the same session, by code that runs then: a record's row origin
            // (stale_buffer_origin.rs:55, assigned_audit.rs:327), a blob (blob_transfer.rs:977), a query (query_reopen.rs:43),
            // a page run (pages/page_run_close.rs:631), the SQL counters (sqlcount.rs:886, reset by `left_inactive`).
            commits: _,
            // Says only whether a live record of the session may carry a Blob-source mark. The codeunit's session starts
            // from what install code left with none of its records: `InstallLeft` and the Baseline carry rows and values,
            // and the test session does not see the install run's SingleInstance state (al-testrun `install.rs`). So the
            // new session's `Sources::default()` is exact after any install code (issue 9227).
            blob_sources: _,
            // Checked (`not_as_new_why`).
            error_scopes: _,
            // Caches of what the program defines: the same values in every session.
            initial_cache: _,
            adhoc_tables: _,
            media: _,
            media_removed: _,
            bulk_modify: _,
            variant_refs: _,
            set_value_from_variant: _,
            host_new_running: _,
            part_open_running: _,
            host_move_running: _,
            // Set only by a test page call (`pages/part_update_left_view.rs`), which install code never makes.
            test_filter_steps: _,
            part_sync_keeps_same_link: _,
            dotnet: _,
            application_areas: _,
            // Its files are checked below (`FileSystem::changed`); its clock, identity and seeds are made from the same
            // scratch settings in every session of the run (al-testrun `install_once.rs` `Key`).
            host: _,
            // Made from the host's identity, the same in every session of the run.
            companies: _,
            // Made from the shared test-data provider, the same in every session of the run.
            backed_companies: _,
            // Carried: the Baseline.
            company_unknown: _,
            full_copies: _,
            restamped_rows: _,
            // Versions of temporary rows, which end with the install session.
            held_versions: _,
            copy_company_insert: _,
            package_load: _,
            // Carried in InstallLeft.
            waited_ms: _,
            // Read by the caller (`Session::resource_reads`).
            resource_reads: _,
            // Checked (`not_as_new_why`).
            sleep_budget: _,
            slept_in_test: _,
            encrypted: _,
            encryption_key: _,
            temp_files: _,
            render_pending_files: _,
            placeholder_files: _,
            temp_blob_impl_fields: _,
            // Carried: the Baseline.
            last_stamp: _,
            clock_key: _,
            // Carried in InstallLeft.
            clock_draws: _,
            work_date: _,
            global_language: _,
            caption_translations: _,
            ui_caption_translated: _,
            get_load: _,
            whole_get_row: _,
            sysid_load: _,
            find_load: _,
            find_through_recordref: _,
            through_recordref: _,
            relation_field_no_refs: _,
            tx: _,
            ui_state: _,
            pages: _,
            events: _,
            coverage: _,
            report: _,
        } = self;
        // The object that raised the last error is a `plain` field of the table (it goes with `last_error`); install code
        // may not leave one.
        if let Some(why) = (self.at_rest_why())
            .or_else(|| self.error_raised_in.is_some().then_some("error_raised_in"))
            .or_else(|| self.not_as_new_why())
        {
            return Err(why);
        }
        Ok(InstallLeft {
            carried: crate::CarriedState {
                language: self.global_language(),
                work_date: self.work_date,
            },
            clock_ms: self.waited_ms,
            clock_draws: self.clock_draws,
            isolated_written: self.isolated_written_in_codeunit.clone(),
            last_commit_wrote: self.tx.last_commit_wrote,
            transaction_type: self.tx.transaction_type,
            type_origin: self.tx.type_origin,
            sql: self.sql.left_inactive().ok_or("sql")?,
            caption_context_revision: self.events.caption_context_revision,
            subscriber_calls: self.events.event_stats.calls.borrow().clone(),
        })
    }

    /// The first of the fields a test reads, and of the owners' sub-states, that does not hold what a new session
    /// holds, by its name; `None` when each does: the `refuse` predicates of the session field table
    /// (`session_fields.rs`, [`Session::install_refused_field`]), and the fields the table holds by value or by hand
    /// but install code may not leave changed.
    fn not_as_new_why(&self) -> Option<&'static str> {
        let fresh_guid_key = al_host::seed::fixed_guid_key(self.host.guid_seed.unwrap_or(self.host.random_seed));
        // State a test reads that a new session holds, by the reviewer's table of PR 8153 and the field list above.
        let by_value = || {
            [
                (self.last_error == al_builtins::native::AlError::default(), "last_error"),
                (self.isolated_committed == self.isolated_storage, "isolated_committed"),
                (self.demo_written.is_empty(), "demo_written"),
                (!self.gl_setup_written, "gl_setup_written"),
                (!self.setup_caption_read_early, "setup_caption_read_early"),
                (self.table_connections.is_empty(), "table_connections"),
                (self.default_table_connection.is_empty(), "default_table_connection"),
                (self.sequences_changed.is_empty(), "sequences_changed"),
                (self.singletons.is_empty(), "singletons"),
                (self.guid_key == fresh_guid_key, "guid_key"),
                (self.unseeded_base == self.host.random_seed, "unseeded_base"),
                (!self.randomized_with_seed, "randomized_with_seed"),
                (self.random_draws == 0, "random_draws"),
                (!self.reseeded_in_test, "reseeded_in_test"),
                (self.inherited_draws == 0, "inherited_draws"),
                (!self.run_seeded_in_test, "run_seeded_in_test"),
                (self.carried_draws == 0, "carried_draws"),
                (self.unseeded_randomizes == 0, "unseeded_randomizes"),
                (
                    self.install_row_version == self.restored_row_version,
                    "install_row_version",
                ),
                (self.baseline_origin.is_none(), "baseline_origin"),
                (!self.in_test_codeunit, "in_test_codeunit"),
                (!self.isolation_from_hub, "isolation_from_hub"),
                (!self.hub_disabled, "hub_disabled"),
                (self.blob_saves.is_default(), "blob_saves"),
                (self.test_object.is_none(), "test_object"),
                (self.http_policy.is_none(), "http_policy"),
                (self.tdd_reached.is_empty(), "tdd_reached"),
                (self.media.objects.borrow().is_empty(), "media.objects"),
                (self.media.sets.borrow().is_empty(), "media.sets"),
                (self.media.removed.borrow().is_empty(), "media.removed"),
                (self.media.outside_tenant.borrow().is_empty(), "media.outside_tenant"),
                (self.media.unmeasured.borrow().is_empty(), "media.unmeasured"),
                (
                    self.media_removed.0.is_empty() && self.media_removed.1.is_empty(),
                    "media_removed",
                ),
                (self.application_areas.is_empty(), "application_areas"),
                (self.encrypted.is_empty(), "encrypted"),
                (self.encryption_key == crate::EncryptionKey::Present, "encryption_key"),
                (
                    self.clock_key == al_host::seed::clock_key(self.host.run_seed, 0, ""),
                    "clock_key",
                ),
                (self.caption_translations.is_empty(), "caption_translations"),
                (self.ui_caption_translated.is_empty(), "ui_caption_translated"),
            ]
            .into_iter()
            .find_map(|(holds, field)| (!holds).then_some(field))
        };
        let owned = || {
            [
                (self.variant_refs.as_new(), "variant_refs"),
                (self.temp_blob_impl_fields.as_new(), "temp_blob_impl_fields"),
                (self.global_group1.is_empty(), "global_group1"),
            ]
            .into_iter()
            .find_map(|(holds, field)| (!holds).then_some(field))
        };
        (self.install_refused_field())
            .or_else(by_value)
            .or_else(|| self.tx_after_commit_why())
            .or_else(owned)
            .or_else(|| clients::ui_why(&self.ui_state))
            .or_else(|| clients::events_why(&self.events))
    }

    /// The first field (`tx.<field>`) of the transaction state after the install's last Commit that does not hold what
    /// a new session holds ([`tx_not_as_new`]); `None` when each does. Not checked: what the Commit sets
    /// (`committed_row_version`, carried in the Baseline; `last_commit_wrote`, `transaction_type` and `type_origin`,
    /// carried), and `commit_counter` is the store's change counter, which [`Session::restore_install_left`] sets
    /// again.
    fn tx_after_commit_why(&self) -> Option<&'static str> {
        let fresh = crate::state::TxState::fresh();
        let tx = &self.tx;
        [
            (tx.phase == fresh.phase, "tx.phase"),
            (tx.lock_timeout == fresh.lock_timeout, "tx.lock_timeout"),
            (
                tx.lock_timeout_duration == fresh.lock_timeout_duration,
                "tx.lock_timeout_duration",
            ),
            (tx.commit_counter == self.store.change_counter(), "tx.commit_counter"),
            (!tx.rolled_back, "tx.rolled_back"),
        ]
        .into_iter()
        .find_map(|(holds, field)| (!holds).then_some(field))
        .or_else(|| tx_not_as_new(tx))
    }

    /// Starts this new session from what install code left in a session of its own: the clock first (the restore keeps
    /// no row stamp ahead of it), the data, then [`InstallLeft`]. Like the session in which the install code ran, it has
    /// no baseline origin (`Session::baseline_origin`).
    pub fn restore_install_left(&mut self, data: &crate::Baseline, left: &InstallLeft) {
        self.waited_ms += left.clock_ms;
        self.restore_baseline(data);
        self.baseline_origin = None;
        self.restore_carried(left.carried);
        self.clock_draws = left.clock_draws;
        self.isolated_written_in_codeunit = left.isolated_written.clone();
        self.tx.last_commit_wrote = left.last_commit_wrote;
        self.tx.transaction_type = left.transaction_type;
        self.tx.type_origin = left.type_origin;
        self.tx.commit_counter = self.store.change_counter();
        self.sql.restore_left(&left.sql);
        self.events.caption_context_revision = left.caption_context_revision;
        self.events
            .event_stats
            .calls
            .borrow_mut()
            .clone_from(&left.subscriber_calls);
    }
}

/// The first field of the transaction state, as `tx.<field>`, that does not hold what a new session holds
/// ([`crate::state::TxState::fresh`]); `None` when each does. Not checked: what a Commit leaves for a later test to read
/// (`phase`, `transaction_type`, `type_origin`, `lock_timeout`, `lock_timeout_duration`, `committed_row_version`,
/// `commit_counter`, `write_counts`, `ended`, `rolled_back`, `last_commit_wrote`), which the callers decide: no transaction is
/// open and no call left anything behind.
pub(crate) fn tx_not_as_new(tx: &crate::state::TxState) -> Option<&'static str> {
    let crate::state::TxState {
        tx_world,
        commit_behavior,
        phase: _,
        transaction_type: _,
        type_origin: _,
        test_ended,
        saved_types,
        runner_tx_rolled_back,
        lock_timeout: _,
        lock_timeout_duration: _,
        committed_row_version: _,
        commit_counter: _,
        write_counts: _,
        ended: _,
        rolled_back: _,
        rollback_unpinned,
        rollback_kind,
        last_commit_wrote: _,
        open,
        failed_sql_rename,
        insert_from_al,
        rename_from_al,
        get_from_al,
        write_of_al,
        deferred_by,
        queue_pending,
        queue_counted,
        deferred_raised,
        immediate_errors,
        try_depth,
        assert_depth,
        used_tries,
        guarded_runs,
        guarded_bodies,
        xp_export_try_world,
    } = tx;
    let fresh = crate::state::TxState::fresh();
    [
        (*tx_world == fresh.tx_world, "tx.tx_world"),
        (!test_ended, "tx.test_ended"),
        (saved_types.is_empty(), "tx.saved_types"),
        (!runner_tx_rolled_back, "tx.runner_tx_rolled_back"),
        (*commit_behavior == fresh.commit_behavior, "tx.commit_behavior"),
        (rollback_unpinned.is_none(), "tx.rollback_unpinned"),
        (rollback_kind.is_none(), "tx.rollback_kind"),
        (failed_sql_rename.is_none(), "tx.failed_sql_rename"),
        (!insert_from_al, "tx.insert_from_al"),
        (!rename_from_al, "tx.rename_from_al"),
        (!get_from_al, "tx.get_from_al"),
        (write_of_al.is_none(), "tx.write_of_al"),
        (deferred_by.is_none(), "tx.deferred_by"),
        (queue_pending.is_none(), "tx.queue_pending"),
        (queue_counted.is_empty(), "tx.queue_counted"),
        (*deferred_raised == 0, "tx.deferred_raised"),
        (!immediate_errors, "tx.immediate_errors"),
        (*try_depth == 0, "tx.try_depth"),
        (*assert_depth == 0, "tx.assert_depth"),
        (used_tries.is_empty(), "tx.used_tries"),
        (guarded_runs.is_empty(), "tx.guarded_runs"),
        (guarded_bodies.is_empty(), "tx.guarded_bodies"),
        (xp_export_try_world.is_none(), "tx.xp_export_try_world"),
        (open.is_clear(), "tx.open"),
    ]
    .into_iter()
    .find_map(|(holds, field)| (!holds).then_some(field))
}
