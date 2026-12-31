# Code map

Read this before a source file. One line per module: the path, what it owns, the entry point.
The full description of a module is the `//!` header of its file. Read it before you change the file.
Call chains of the main flows: `docs/flows.md`. Test layout and the ratchets:
`docs/agents/workflow.md`.

Other crates: `docs/codemap/<crate>.md` for
`al-bcdb`, `al-bcdb-cli`, `al-bcdb-std`, `al-cache`, `al-data`, `al-deps`, `al-host`, `al-ir`,
`al-link`, `al-sema`, `al-syntax`, `al-test-cli`, `alrunner-cli`, `al-version`.

A test (`crates/al-test-cli/tests/suite/codemap.rs`) fails when a listed file or folder no longer
exists, when a crate has a section in two files, when this file passes 32,000 bytes and when a file in
`docs/codemap/` passes 5,000 bytes. A new module gets a short line in its crate's section; detail goes in its
`//!` header, never here. Line numbers drift, so none are listed: find an entry with `grep -n "fn name"`.

Line format: `- \`path\`: what it owns. Entry: \`symbol\`.` A directory line ends in `/`, counts its files and
lists them after `Files:`. A line without `Entry:` means that the symbol has the name of its file.

## Layers

Dependencies point down. Core crates do no OS access (ADR-006); the host seam is `al-host`.

```
al-test-cli    corpus job: oracle, corpus, not-passing lists, pass-rate report           alrunner-cli  user command line `al-runner test`
al-testrun     test runner (runtime), install baseline, dependency loading, sidecar host, explain, refusal ranking
al-vm          interpreter over the IR: Engine (immutable), Session (all mutable state), test client
al-sema        workspace -> members -> check (+ demand) -> lower; produces al-ir; compile cache: provided.rs
al-cache       the compile cache file (ADR-022): key, per-object zstd blocks, index; bytes in, bytes out
al-builtins    values, builtin functions by catalog overload id, filters, JSON/XML, platform table registry
al-data        Store trait and the in-memory store         al-host   clock, identity, files, DotNet seam
al-ir          the typed IR (plain data)                   al-version  BC versions, run target, gates
al-syntax      lexer, preprocessor, parser, rowan tree, AST views, cheap declaration scan
al-deps        dependency apps: .alpackages, Microsoft artifact feed, cache, package/zip reading
al-testkit     dev only: compile AL from a string and run a routine     al-testfiles  dev only: Microsoft's files for tests
```

## Crates and modules
### al-builtins

- `array_builtins.rs`: CompressArray and CopyArray. Entry: `compress_array`.
- `catalog.rs`: Generating the signature catalog from the docs scrape.
- `collation.rs`: Text order for `<`, `>`, `<=` and `>=`. Entry: `compare`.
- `collections.rs`: List and Dictionary methods.
- `describe.rs`: How a value or type reads in a refusal reason… Entry: `Describe`.
- `refusal.rs`: Refusals as key and text. Entry: `Refusal`.
- `datatransfer.rs`: DataTransfer (install and upgrade code only). Entry: `native_for`.
- `datefns.rs`: Date, Time and DateTime builtins. Entry: `formula_text`.
- `datefns/brackets.rs`: Angle brackets inside a term of a date formula. Entry: `open`.
- `datefns/numbers.rs`: Formula that is only a number above 9999. Entry: `too_large`.
- `datefns/range.rs`: CalcDate at the ends of the date range. Entry: `low_base`.
- `autoformat11.rs`: `Format` in code of an AutoFormatType 11 field… Entry: `format`.
- `errorinfo.rs`: ErrorInfo, collected errors. Entry: `raise`.
- `errorinfo/add_action.rs`: AddAction (`add_action/types.rs`). Entry: `check`.
- `features.rs`: `catalog/alc-features.txt`. Entry: `feature`.
- `evaluate.rs`: `Evaluate(var Variable, String [, Number])`.
- `evaluate/short_us_date.rs`: `Evaluate` of a short US date. Entry: `measured`.
- `evaluate/option_blank.rs`: `Evaluate` of a blank text into an Option field. Entry: `blank_text`.
- `evaluate/filter_text.rs`: `Evaluate` of a filter text into a number.
- `evaluate/guid_hex_groups.rs`: `Evaluate` into a Guid from hex-group text.
- `evaluate/table_filter_names.rs`: `Evaluate` into a TableFilter: a condition's field.
- `evaluate/table_filter_value.rs`: `Evaluate` into a TableFilter: a filter value.
- `evaluate/translated_caption.rs`: `Evaluate` into an Option field with translated captions.
- `evaluate/separated_time.rs`: Clock texts with separated fields. Entries: `separated_time`, `clock_after_date`.
- `evaluate/separated_time/after_date.rs`: The statement error after a date, by measured text. Entry: `statement_error`.
- `metadata_not_found.rs`: MetadataNotFound error text. Entry: `metadata_not_found_text`.
- `file.rs`: `File` data type, on the host file system. Entry: `FileState`.
- `filter.rs`: Record filters as data. Entry: `FilterExpr`.
- `filter_option_caption.rs`: Captions an Option filter value may name. Entries: `with_captions`, `member`.
- `filter_at_sign.rs`: `@` alone and `<>@` alone answer as BC reads the rows. Entry: `AtSignRows`.
- `filter_date.rs`: Date and DateFormula filter texts that are words. Entry: `date_filter_value`.
- `filter_collation.rs`: Filters on unmeasured letters. Entry: `collation_refusal`.
- `format.rs`: `Format(Value [, Length] [, FormatNumber])`. Entry: `FormatCtx`.
- `format/date_names.rs`: Month and weekday names per language. Entries: `standard_month`, `code_name`.
- `format/decimal_range.rs`: Range error text of a Decimal per language. Entry: `range_error_message`.
- `format/length.rs`: What a length does in `Format`.
- `format_json.rs`: `Format` of a JsonObject, JsonArray, JsonValue or JsonToken. Entry: `format_json`.
- `formatstr.rs`: `Format(Value, Length, FormatString)`. Entry: `format_with_string`.
- `formatstr/comma_point.rs`: `<Comma,x>` at the end of a string.
- `formatstr/field_places.rs`: a Decimal field's places in `<Standard Format,N>`. Entry: `standard_format`.
- `formatstr/region.rs`: the separators a report format region gives a format string on a Decimal. Entry: `measured`.
- `http/mod.rs`: HttpClient, HttpRequestMessage, HttpResponseMessage. Entry: `native_for`.
- `iso.rs`: ISO 8601 text to AL date/time values. Entry: `days_in_month`.
- `json.rs`: JsonObject, JsonArray, JsonToken and JsonValue: their methods on the node of a variable. Entry: `Handle`, `JsonCell`.
- `json/var.rs`: A Json variable's object and its node. Entry: `handle_of`, `object_on`, `repoint`, `array_element_copy`.
- `json/`: JSON. Entry: `parse_read_from`. `parse.rs`, `tolerant.rs`, `resource.rs`, `scalars.rs`, `yaml.rs`, `search_eq.rs`, `unassigned_null.rs`
- `lib.rs`: Crate root of the AL standard library: values.
- `decimal_scale.rs`: Decimals a Decimal shows where its scale is seen. Entry: `shown`.
- `mathfns.rs`: Round and Power. Entry: `round`.
- `media.rs`: `Media` and `MediaSet` fields. Entry: `Id`.
- `media_image_mime.rs`: MIME check. Entry: `check`.
- `media_export.rs`: Media `Media.ExportStream` keeps byte for byte. Entry: `exports_unchanged`.
- `media_nothing_left.rs`: ImportStream of a source with nothing left. Entry: `check`.
- `media_word_package.rs`: What the ImportFile and ImportStream of Media… Entry: `media_import_file`.
- `moduleinfo.rs`: `NavApp.GetCurrentModuleInfo` and friends. Entry: `native_for`.
- `native/mod.rs`: Native builtin implementations.
- `ops.rs`: Value operations: conversion, arithmetic, comparison. Entry: `convert`.
- `ops_marked_text_tests.rs`: Tests of `ops::compare` on marked texts. Entry: none.
- `ops/quotient.rs`: `/` of two numbers; `/`, `div`, `mod` with a Duration. Entry: `whole_quotient`, `duration_divide`.
- `option_members.rs`: Memberless Option lists. Entry: `memberless`.
- `closing_date_days.rs`: A closing date plus or minus a whole number. Entry: `closing_date_moved`.
- `date_difference.rs`: Difference of two Dates or DateTimes…
- `conv/`: Implicit conversions at run time from the run…
- `conv/variant_raises.rs`: The TypeConversion of a Variant that holds no text. Entry: `raise`, `argument_conversion_error`.
- `conv/variant_records.rs`: Variant holding a RecordId, Record or RecordRef. Entry: `record_slot_code`.
- `conv/option_field_variant.rs`: a Variant holding an Option field with captions. Entry: `format`, `read`.
- `conv/text_constant.rs`: TextConstant reads. Entry: `read`.
- `page_handle.rs`: Opaque handles `Value::TestPage`…
- `pagebuiltins.rs`: `TestPage`, `TestPart`, `TestField`.
- `pagefmt.rs`: Text a page control shows for a value, en-US. Entry: `Blank`.
- `platform.rs`: Native platform tables. Entry: `Provider`.
- `query_column_filter.rs`: Filter state of a query column. Entry: `ColumnFilterState`.
- `query_run.rs`: Open query state. Entry: `QueryRun::opened`.
- `querybuiltins.rs`: `Query` variable methods.
- `refs.rs`: `RecordRef`, `FieldRef` and `KeyRef` methods, and the FieldNotFound text. Entry: `field_not_found_text`.
- `recordref_closed.rs`: RecordRef that is not open, never opened or closed. Entry: `not_open`.
- `sessionfns.rs`: Builtins that act on session state.
- `sessiontypes.rs`: `SessionSettings` and `Notification`. Entry: `native_for`.
- `sqlcount.rs`: Taint of `Value::SqlCount`. Entry: `arith`.
- `signature.rs`: Builtin signature parsing. Entry: `Param`.
- `stream.rs`: Blob field streams. Entry: `BlobBuf`.
- `stream_bigtext.rs`: BigText.Read and Write. Entry: `read_all_text`, `write_bigtext`.
- `stream_borrowed.rs`: .NET position in a Blob. Entry: `open`, `write_routed`.
- `stream_copy.rs`: CopyStream, plain and same-Blob. Entry: `copy_stream`.
- `stream_copy_cut.rs`: Where CopyStream ends the Blob. Entry: `cut`.
- `stream_position.rs`: Stream offset. Entry: `Position`.
- `stream_self_copy.rs`: Position of one Blob's streams. Entry: `shared_start`.
- `stream_state.rs`: Position rule states. Entry: `state`, `use_stream`.
- `blob_replaced.rs`: How a Blob buffer came into its record field. Entry: `Replaced`.
- `stream_write_len.rs`: OutStream.Write(Text, Length). Entry: `text`.
- `blob_form.rs`: All fields of a Blob buffer. Entry: `put`.
- `buffer_assumption.rs`: A record buffer's assumption mark and its fields. Entry: `BufferAssumption::mark`.
- `placeholder_output.rs`: Mark of a placeholder report output. Entry: `mark`.
- `stored_size.rs`: Stored size of a compressed Blob before CalcFields. Entry: `of`.
- `unknown_number.rs`: Arithmetic on its unknown size. Entry: `arith`.
- `rendered_text.rs`: Rendered Html content in a Text value.
- `sysenum.rs`: Platform option types whose values AL writes… Entry: `members`.
- `textfns.rs`: Text functions and methods, TextBuilder and BigText. Entry: `secret_or_text`.
- `instance_cycles.rs`: Frees the object instances only a reference cycle…
- `record_fields.rs`: `Fields`, a record's field buffer. Entry: `Fields`.
- `temp_table.rs`: The identity of a temporary record's table and the notes on it. Entry: `TempId`.
- `marks.rs`: Marks of a state, their transfer and event tables (ADR-088).
- `load_list.rs`: SetLoadFields list. Entry: `LoadList::request`.
- `load_write_mark.rs`: whether AL wrote to a record variable. Entry: `WriteMark`.
- `value.rs`: Runtime values (ADR-010).
- `value_version_entry_tests.rs`: Tests of `VersionEntry`. Entry: none.
- `version.rs`: Version type. Entry: `native_for`.
- `wsac.rs`: `WebServiceActionContext`. Entry: `native_for`.
- `xml/mod.rs`: The XML types. Entry: `native_for`. Also `search_eq.rs`
- `xml/attr_context.rs`: Select* from an attribute. Entry: `select_from_attribute`.
- `xml/read_stream_states.rs`: ReadFrom of streams. Entry: `never_opened`.
- `xml/first_stops.rs`: WriteTo calls that raise. Entry: `row`.
- `xml/lone_halves.rs`: half of a surrogate pair in a node. Entries: `value_arg`, `write_to`.
- `xml/write_to_position.rs`: Where WriteTo(OutStream) writes. Entry: `write_at_position`.
- `xmlport.rs`: Document side of XmlPort import and export. Entry: `Elem`.
- `xport_view.rs`: The view each pass of a linked export element starts with. Entry: `ViewStart`.

### al-testrun

- `affected.rs`: `--affected` selection. Entry: `Stored`.
- `baseline.rs`: Runs the install baseline. Entry: `BaselineRun`.
- `baseline_roots.rs`: One root of the dependency baseline. Entry: `RootRun`.
- `company_data.rs`: Company built by a dependency codeunit…
- `compile_cache.rs`: OS side of the compile cache: the key of a run.
- `cache_gc.rs`: Cleanup of the compile cache folder. Entry: `prune`.
- `workspace_cache.rs`: Compile cache's workspace layer. Entry: `WorkspaceKey`.
- `crash.rs`: Names the test a crashed process was running. Entry: `install`.
- `effect_check.rs`: Effect log check. Entry: `checked`.
- `deps.rs`: Dependency apps for a corpus run (ADR-013). Entry: `Dependencies`.
- `discover.rs`: Finds test codeunits. Entry: `test_codeunits`.
- `discover/objects.rs`: Objects of an AL text, members.
- `dotnet.rs`: .NET sidecar host: one process per session. Entry: `SidecarConfig`.
- `dotnet_runtime.rs`: Which `Microsoft.NETCore.App` the sidecar runs on. Entry: `ServiceRuntime`.
- `emit_version.rs`: Emit version of the run's build for al-vm… Entry: `of_build`.
- `report_render.rs`: Report render process. Entry: `RenderHost`.
- `report_render_pieces.rs`: `PrepareFn` of a run. Entry: `prepare`.
- `explain.rs`: --explain: where a test was refused or failed. Entry: `describe`.
- `runtime/refusal_sites.rs`: where a not-run test was refused. Entry: `RefusalSites::note`.
- `host.rs`: CLI session host (ADR-006), run clock. Entry: `SystemClock`, `RunClock`.
- `impact_trace.rs`: The impact index's keys, their numbering. Entry: `keys`.
- `install.rs`: Each app's install code. Entry: `plan`.
- `install_orders.rs`: Install groups in sorted order (ADR-082). Entry: `split_microsoft`, `install_partner_apps`.
- `install_ranks.rs`: App install ranks (ADR-082). Entry: `install_ranks`, `arranged_ranks`.
- `install_reliance.rs`: Install writes relying on earlier code. Entry: `relying_writes`.
- `write_reach.rs`: Tables a static reach writes. Entry: `tables_written`.
- `impact_static.rs`: Static selection: routine and object graph. Entry: `Graph`.
- `login.rs`: The test session's login. Entry: `decide`.
- `company_open_marks.rs`: Install marks of the company-open step. Entry: `Followed::finish`.
- `open_order_apps.rs`: App order of Company Triggers subscribers. Entry: `by_apps`.
- `login_replay.rs`: Checks that replaying the raised login would… Entry: `Key::of`, `StartKey`.
- `login_replay/` (3 files): Login replay report. Entry: `differences`, `KeyParts::of`. `difference.rs`, `key_parts.rs`, `rows_digest.rs`
- `login_start.rs`: Replaying the raised login from a kept start (opt-in). Entry: `replay`.
- `partner_login.rs`: Partner dependency apps' "System… Entry: `subscribers`.
- `login_ask_cache.rs`, `login_enum_list_cache.rs`, `login_wrapper_cache.rs`: Login setup caches.
- `license.rs`: Which BC license a run uses: `--license FILE`. Entry: `LicenseUse`.
- `isolation.rs`: TestIsolation of the runner codeunit. Entry: `TestIsolation`.
- `isolation/failed_test.rs`: What a failed test under TestIsolation = Codeunit… Entry: `CodeunitSequences`.
- `lib.rs`: Running test codeunits and reading the result. Entry: `Outcome`.
- `install_reach.rs`: Whether an incremental compile of `al-runner serve`… Entry: `before`.
- `observe.rs`: Whether a selected test can observe the install… Entry: `may_observe_baseline`.
- `profiling/mod.rs`: `alcpuprofile.rs`, `record_ops.rs`, `summary.rs`, `write.rs`. Entry: `start`.
- `reach.rs`: The reach report. Entry: `report`.
- `refusals.rs`: Ranks not-run reasons, names and numbers folded. Entry: `normalise_reason`.
- `stability.rs`: Stability mode: the config (`parse_config`. Entry: `parse_config`.
- `started_open.rs`: Company-open subscribers of a `StartSession` session. Entry: `plan`.
- `stopped_state.rs`: State a stopped run leaves. Entry: `roll_back_refused_test`.
- `test_suites.rs`: `--test-suites` file.
- `runtime/` (30 files): Runs test codeunits the way BC's test runner does. Entry: `CorpusRuntime`.
- `runtime/onrun.rs`: the call of a test codeunit's OnRun, and which codeunits BC runs it twice for. Entry: `call_test_onrun`, `runs_twice`.
- `runtime/written/also_written.rs`: tables a reach changes, with the runtime's own writes. Entry: `ReachIndex::changed_tables`.
- `runtime/written/own_entries.rs`: entry points outside Microsoft's apps. Entry: `ReachIndex::own_entries_take`.
- `target.rs`: Reads the version fields of an app.json. Entry: `build_query`.

### al-vm

- `also_written.rs`: Tables the runtime writes itself along with an AL write or call. Entry: `also_written_by_row`.
- `app_graph.rs`: Which app of the program depends on which. Entry: `AppGraph::answer`.
- `field_error_flag.rs`: `GetLastErrorText(true)` of a `FieldError`. Entry: `Shape`.
- `module_dependencies.rs`: What `ModuleInfo.Dependencies` lists for an app. Entry: `module_dependencies`.
- `option_captions.rs`: captions.
- `autoinc.rs`: AutoIncrement fields: taking the next value, explicit keys. Entry: `auto_increment_field`.
- `autoinc/refusal.rs`: why a `Truncate` cannot run, and what AL sees of it. Entry: `truncate_refusal`.
- `baseline.rs`: Install baseline. Entry: `Baseline`.
- `rename_value.rs`: a `Rename` argument converted to its key field.
- `stop_left.rs`: What a run of code left in the session. Entry: `before_code`.
- `setup_ask_left.rs`: Whether an ask of the database event setup left anything. Entry: `BeforeAsk::left_nothing`.
- `callstack.rs`: AL call stacks: an error's and the live one. Entry: `add_frame`.
- `caption_in_force.rs`: The caption every reader gets under GlobalLanguage 1031.
- `caught_errors.rs`: Count of errors AL code caught: asserterror. Entry: `catch_error`.
- `effect_log.rs`: Effect log (ADR-087). Entry: `EffectLog`.
- `clear_shared_codeunit.rs`: Clear/ClearAll of a shared codeunit variable.
- `clear_shared_codeunit/` (6 files): by what the variable holds. `uncalled_tree.rs`, `self_tree.rs`, `temp_rows.rs`, `tableno_temp_store.rs`, `walk.rs`, `shared_instance.rs` (`ClearAll()` resets a held instance in place)
- `crm.rs`: `TableType = CRM` table through the `@@test@@`… Entry: `connection_check`.
- `companies.rs`: Company a record works in, ChangeCompany. Entry: `find_company`.
- `dataset.rs`: Dataset XML `Report.SaveAs` writes: header. Entry: `dataset_name`.
- `dispatch.rs`: Event dispatch: publishers run their subscribers. Entry: `publish`.
- `emit_version.rs`: Emit version of the run's build… Entry: `EmitVersion`.
- `ext_validate_order.rs`: Order of table extension triggers. Entry: `Session::ext_lists`.
- `pages/` (190 files): Test client for pages (ADR-012), page state. Entry: `page_call`.
- `pages/action_save.rs`: Whether the client saves around a page action. Entry: `client_saves_after_action`.
- `pages/close_without_row.rs`: Page close without a row. Entry: `close_without_row`.
- `pages/closed_on_no_row.rs`: Modal page closed on no row. Entry: `select_after_close_on_no_row`.
- `pages/filter_new_line/client_list.rs`: List moves after SaveRecord only. Entry: `list_move`.
- `pages/filter_new_line/` `opened_row.rs`, `opened_fill.rs`, `read_rule.rs`: Header filter on the opening row. Entry: `opened_row_refresh`.
- `page_held_bindings.rs`: Manual bindings a page's globals hold (issue 6924). Entry: `note_page_instance`.
- `dotnet/` (36 files): `DotNet` calls (ADR-014): router and marshalling. Entry: `DotNetConfig`.
- `errorcollect.rs`: ErrorBehavior::Collect scopes. Entry: `declares_collect`.
- `object_ids.rs`: Declared object ids. Entry: `declared_id`.
- `events.rs`, `events/by_id_codeunit.rs`: Event publishers and subscribers; bare-id shapes. Entry: `Registry`.
- `auto_format_writer.rs`: Non-Microsoft subscriber that can… Entry: `auto_format_writer_refusal`.
- `faultsite.rs`: Where a refusal or failure was raised. Entry: `FaultFrame`, `Session::forget_refusal`.
- `filterpage.rs`: FilterPageBuilder. Entry: `filter_page_builder_op`.
- `flowfield_readers.rs`: Signed reads. `reader_of`.
- `flowfield_validate.rs`: `Validate`.
- `flowfields.rs`: FlowFields, `CalcFields`.
- `group1_sessions.rs`: Filters in filter group 1 a session holds. Entry: `set_global_group_filter`.
- `group1_sessions/forms.rs`: Group 1 forms of corpus PR 2446. Entry: `Session::forms_read`.
- `group1_sessions/key_entry.rs`: Another record's read of a group 1 entry on a Code key. Entry: `Session::key_entry_use`.
- `group1_sessions/main_rows.rs`: Rows read without the group 1 set, beside a refused call. Entry: `Session::keep_main_rows`.
- `group1_sessions/running_export.rs`: The group 1 set changes while an XmlPort reads the table. Entry: `Session::group1_export_view`.
- `group1_sessions/worker.rs`: What a page background task's worker may do… Entry: `Session::worker_call_measured`.
- `geturl.rs`: `GetUrl` for all client types. Entry: `Session::get_url`.
- `geturl/base.rs`: The base of a `GetUrl` address. Entry: `Session::url_base`.
- `geturl/address.rs`: One public base address setting, parsed. Entry: `Address::parse`.
- `geturl/api_company.rs`: The Api address of a company with public base addresses. Entry: `Session::api_company`.
- `geturl/service_forms.rs`: SOAP, OData and Api cells no web service row names. Entry: `Session::service_object_form`.
- `geturl/published.rs`: SOAP, OData and Api of an object a web service row names. Entry: `Session::published_service_form`.
- `delete_mask.rs`: The writes of a table with the global trigger mask 4. Entry: `as_database_write`.
- `globaltriggers.rs`: Events of the platform codeunit `Global Triggers`. Entry: `global_setup`.
- `setup_ask_cells.rs`: Setup-ask cells of a partner table's first Insert. Entry: `Session::insert_setup`.
- `hostvalues.rs`: Builtins that answer from the host. Entry: `datetime_of_unix_millis`.
- `assigned_audit.rs`: Assigned audit fields. Entry: `audit_write`.
- `impact.rs`: Per-test record for the impact index.
- `observer_tap.rs`: `Expect` cell tap. Entry: `compare`.
- `interfaces.rs`: Interface variables: dispatch through… Entry: `interface_test`.
- `lib.rs`: Engine and Session, construction…
- `interp.rs`: Helpers the bytecode calls: `read`, `write`, `element`.
- `blob_transfer.rs`: Blob values on a move. Entry: `moved`.
- `table_facts.rs`: Per-table facts. Entry: `of_heads`, `extensions_of`.
- `table_keys.rs`: which keys a table has, and their numbers. Entry: `TableKeys::of`.
- `tables.rs`: Table definitions by object index, with the mark of an assumed table. Entry: `Tables`.
- `table_filter_captions.rs`: CaptionML captions `Evaluate` into a TableFilter reads. Entries: `table`, `field`.
- `isolated_commit.rs`: What an isolated subscriber's error undoes. Entry: `isolated_subscriber_failed`.
- `isolated_storage_reads.rs`: What an `IsolatedStorage` read answers beyond…
- `bg_readisolation_lock.rs`: A page background task's record read under… Entry: `Session::row_locks_read`.
- `by_value.rs`: By-value copies of records and arrays (ADR-010)… Entry: `Session::record_by_value`.
- `returned_array.rs`: returned arrays' elements. Entry: `Session::returned_array`.
- `json_vars.rs`: Arrays of a Json type; which handles of a Json object are no name of it (`var` arguments). Entry: `ReceiverHandles`.
- `exec/mod.rs`: `exec/compile.rs`, `exec/run.rs`, `exec/open_branch.rs`, `exec/types.rs`. Entry: `ExecProgram::chunk`.
- `profile.rs`: The AL profiler's call tree. Entry: `ProfileMode`.
- `capture.rs`: Value capture (ADR-030). Entry: `Session::enable_capture`.
- `profile_ops.rs`: Record operations per statement and shape. Entry: `OpStat`.
- `debug.rs`: Debugger seam: `DebugHook`, `DebugView`. Entry: `DebugHook`.
- `ctx.rs`: `Session` as the context natives call back into.
- `single_track.rs`: Notes of a session that watches SingleInstance…
- `single_unmeasured.rs`: SingleInstance codeunits whose state the run found…
- `var_decimal_field.rs`: A record field as a `var` argument: write mark, Decimal range. Entry: `var_param_store`.
- `var_option.rs`: An Option handed to a `var` parameter whose… Entry: `var_binding`.
- `var_option/carried.rs`: A `var` Option parameter handed on between parameters. Entry: `carried_args`, `hand_on_args`.
- `session_language.rs`: Session language and its one writer…
- `state.rs`: Sub-states of `Session`: `TxState` (what ends…
- `pages.rs`: Page test client: shared helpers.
- `permissions.rs`: Session's permission sets. Entry: `SetModel::compose`.
- `permissions/` (4 files): Entry: `decide`. `permission_probed/`: `inherent_letter.rs`, `reads.rs`, `runner_sets_insert.rs`, `extension_code.rs`, `bulk_by_row.rs` (row-by-row bulk writes)
- `permission_trigger_setup.rs`: Trigger setup's read… Entry: `trigger_setup_read_unchecked`.
- `permission_system_flowfield.rs`: Tenant Visible's read… Entry: `system_flowfield_reads_unchecked`.
- `permission_temporary_flowfield.rs`: Temporary FlowFields… Entry: `temporary_holder_reads`.
- `permission_system_table_reads.rs`: Denied system reads. Entry: `system_table_read_answer`.
- `license_ceiling.rs`: License as a ceiling of the permission check. Entry: `license_verdict`.
- `lock_table_wait.rs`: Errors LockTable raises before it locks. Entry: `lock_table_wait_check`.
- `partial.rs`: Partial records (SetLoadFields, LoadFields). Entry: `note_partial_fetch`.
- `query_cache.rs`: Background task query cache. Entry: `cached_get`.
- `query_captions.rs`: Captions of query columns. Entry: `column_caption`.
- `query_group_key.rs`: Whole group key of an aggregated query, compared at the scan. Entry: `ScanKeys::of`.
- `platform/` (36 files): Platform system table rows. Entry: `Providers`.
- `queries.rs`: Query objects. Entry: `query_op`.
- `query_getter_pins.rs`: Pinned query getter states. Entry: `read_after`.
- `query_save_as.rs`: Bytes Query.SaveAsXml and SaveAsJson write. Entry: `render`.
- `query_join.rs`: Joins of a query and the filters on the joined rows. Entry: `Session::joined_rows`.
- `query_opening.rs`: OnBeforeOpen and the virtual-table error of Query.Open and the saves. Entry: `query_save_read`.
- `query_reopen.rs`: Query.Open on an open query. Entry: `query_open_started`.
- `recmeta.rs`: Table metadata builtins. Entry: `string_literal`.
- `records/transfer_errors.rs`: The errors of a failing TransferFields.
- `records.rs`: Record.* on the store: Insert, Modify, Delete, Get. Entry: `record_op`.
- `get_key_value.rs`: `Record.Get` key values. Entry: `get_key`.
- `records/` (68 files): `blob_in_hand.rs`: CalcFields and an unsaved Blob. `changed_system_id.rs`. `non_member_filter.rs`. `caption.rs`: table caption, `Get(RecordId)` error text. `xrec_operation.rs`: xRec shapes. `followed_target.rs`: failed Inserts. `running_ops.rs`. `insert_buffer.rs`: the insert queue. `stale.rs`: row versions. `system_id_unique.rs`. `no_company.rs`. `handed_back.rs`: record from a closed page. `read_only_writes.rs`.
- `refs.rs`: `RecordRef`, `FieldRef` and `KeyRef` on the VM. Entry: `record_ref_value`.
- `key_enabled.rs`: is a key with Enabled = false disabled. Entry: `key_enabled`.
- `unopened_refs.rs`: Members of a RecordRef that is not open… Entry: `record_not_open`.
- `fieldref_media_filter.rs`: FieldRef filters on Media. Entry: `media_fieldref_filter_argument`.
- `fieldref_media_text.rs`: GUID text into Media by FieldRef.
- `fieldref_option_text.rs`: FieldRef.Validate member text of an Option/Enum field.
- `recordid_key_values.rs`: Key text of `Evaluate(RecordId, ...)`. Entry: `split_key_text`.
- `recordid_table_name.rs`: Table a RecordId text names. Entry: `record_id_tables_bracketed`, `record_id_of_no_table`.
- `relations.rs`: TableRelation: lookups, Validate checks… Entry: `field_relation`.
- `rename.rs`: Rename propagation to related tables. Entry: `rename_references`.
- `rename_blank_key.rs`: Rename of a database record in which a primary…
- `row_writes.rs`: Rows written since a write mark. Entry: `row_written_at`.
- `stale_rename.rs`: Rename through a stale record.
- `stale_own_modify.rs`: Modify of a stale buffer or after a failed Insert. Entry: `check_failed_insert_stale`.
- `version_entry.rs`: A buffer's row version source. Entry: `version_after_table_write`.
- `reports.rs`: Report objects at run time: dataset walk, triggers. Entry: `report_builtin`.
- `reports/` (8 files): `dataset_limit.rs`, `item_view.rs`, `dependency_items.rs`, `transaction_world.rs`, `property_gates.rs`, `permission_gates.rs`, `request_handler.rs`, `end_of_run.rs`
- `report_placeholder/`: `mod.rs` writes the output of a rendering save.
- `report_render/`: The Html of a Word layout made by BC's own merger…
- `report_save/`: Save answers; `document_ready.rs`: its event.
- `sessionops.rs`: Builtins that act on session state. Entry: `Sequence`.
- `raise_to.rs`: `Session::raise_to`, an event raised to some…
- `storage_checkpoint.rs`: Isolated storage and number sequences at a test…
- `storage_checkpoint/` (2 files): what Function rollback leaves. `runner_rollback.rs`, `hub_rollback.rs`
- `sequence_start.rs`: Number sequences as a test codeunit's tests…
- `storage_kind.rs`: Sequences and isolated storage kept apart. Entry: `StorageKinds`, `StorageSet`.
- `sequence_tx.rs`: Number sequences as transactional state.
- `sequence_tx/commit_site.rs`: Measured sites of a test-body commit. Entry: `CommitSite::fit`.
- `setrange_convert.rs`: SetRange/SetFilter values of another type. Entry: `record_setrange_convert`.
- `setrange_convert/no_number.rs`: a text with a letter in a filter on a number field.
- `state_stamp.rs`: Session language, WorkDate.
- `state_render.rs`: One owner of how a value reads… Entry: `Render::new`.
- `state_facts.rs`: Login replay session facts. Entry: `Session::fact_lines`.
- `sleep_budget.rs`: Time the `Sleep` calls of one test asked for, and its limit. Entry: `Session::start_sleep_budget`.
- `slot_default.rs`: A variable's start value. Entry: `slot_default`.
- `install_facts.rs`: what install code leaves that the runtime cannot know (ADR-046). Entry: `InstallFacts`.
- `install_left.rs`: `reads.rs`: later reads. Entry: `Session::install_left`.
- `session_fields.rs`: Each `Session` field's class, one table. Entry: `Session::at_rest_why`.
- `login_image.rs`: Session image after the raised login; a session holding it.
- `login_image/json.rs`: JSON tree in the login image, node by node. Entry: `Walker::json`, `Maker::json`.
- `resource_reads.rs`: Resource files a session read; changed texts. Entry: `resource_reads`, `TextsRead`.
- `test_object.rs`: Session's test codeunit; one noting accessor.
- `started_open.rs`: Runs the company open of a `StartSession` session. Entry: `run_started_open`.
- `sqlcount.rs`: Model behind `SqlStatementsExecuted` /… Entry: `SqlCounters::read`.
- `tasks.rs`: `TaskScheduler.CreateTask`, `TaskExists`, `CancelTask`. Entry: `task_scheduler_op`.
- `temp_blob_impl_field.rs`: Blob fields of a temp record streamed. Entry: `note_temp_blob_impl_field`.
- `tenant_set_delete.rs`: Delete or DeleteAll of a stored Tenant… Entry: `tenant_set_delete_one`.
- `testdata.rs`: Restored company rows. Entry: `TestBacking`.
- `transaction_type.rs`: `Database.CurrentTransactionType`. Entry: `current_transaction_type`.
- `transactions.rs`: Transactions as AL code sees them. Entry: `TxModel`.
- `used_try_name.rs`: Name in a TryFunctionWrite. Entry: `used_try_scope`.
- `missing_object.rs`: Missing-object error text.
- `consistent_marks.rs` (+ folder): Consistent marks; a run or Commit ends on one. Entry: `set_consistent`.
- `ui.rs` (+ ui/shadowed): Dialogs, test handlers. Entry: `UiKind`.
- `dev_endpoint_ui.rs`: Dev-endpoint UI answers. Entry: `answer`.
- `clientless.rs`: Dialogs in a clientless session.
- `typed_boolean.rs`: Boolean into a FieldRef of another type. Entry: `typed_boolean_write`.
- `variant_copy.rs`: Temporary record going from a Variant into a Variant. Entry: `source_of`.
- `views.rs`: Filter and view text: SetView, GetFilters. Entry: `parse_filter_text`.
- `xmlports/group1_reads.rs`: One pass of an export over a table with a group 1 set. Entry: `xp_in_pass`.
- `xmlports/mod.rs`: XmlPort import and export (Format = Xml).
- `xmlports/linked_rows.rs`: Whether a read of a linked export element gets other rows without its two rules. Entry: `xp_noted_read`.
- `xmlports/pass.rs`: Table element passes of an export: row loop, start view, link filters.
- `xmlports/root_lines.rs`: Once/zero export root with a linked line. Entry: `measured`.
- `xmlports/linked_view.rs`: Import of a linked element with one `const`. Entry: `xp_linked_view_entry`.
