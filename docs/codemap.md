# Code map

Read before a source file. Per module: path, what it owns, entry point.
Full description: the file's `//!` header; read it before a change.
Main flows: `docs/flows.md`. Tests and ratchets:
`docs/agents/workflow.md`.

Other crates: `docs/codemap/<crate>.md` for
`al-bcdb`, `al-bcdb-cli`, `al-bcdb-std`, `al-cache`, `al-data`, `al-deps`, `al-host`, `al-ir`,
`al-link`, `al-sema`, `al-syntax`, `al-test-cli`, `al-testrun`, `alrunner-cli`, `al-version`.

A test (`crates/al-test-cli/tests/suite/codemap.rs`) fails when a listed file or folder no longer
exists, when a crate has a section in two files, when this file passes 32,000 bytes and when a file in
`docs/codemap/` passes 5,000 bytes. A new module gets a short line in its crate's section; detail goes in the
`//!` header, never here. Line numbers drift, so none are listed: find an entry with `grep -n "fn name"`.

Line format: `- \`path\`: what it owns. Entry: \`symbol\`.` A directory line ends in `/`, and
counts its files and lists them after `Files:`. No `Entry:`: the symbol has the name of the file.

## Layers

Dependencies point down. Core crates do no OS access (ADR-006; seam: `al-host`).

```
al-test-cli  corpus job: corpus, not-passing lists, pass rate    alrunner-cli  `al-runner test`
al-testrun   test runner, install baseline, dependencies, sidecar host, explain
al-vm        interpreter over the IR: Engine (immutable), Session (mutable state), test client
al-sema      members -> check (+ demand) -> lower; produces al-ir; compile cache: provided.rs
al-cache     compile cache file (ADR-022): key, zstd blocks per object, index
al-builtins  values, builtins by catalog overload id, filters, JSON/XML, platform tables
al-data      Store trait, in-memory store         al-host     clock, identity, files, DotNet seam
al-ir        typed IR (plain data)              al-version  BC versions, run target, gates
al-syntax    lexer, preprocessor, parser, rowan tree, AST views, declaration scan
al-deps      dependency apps: .alpackages, Microsoft artifact feed, cache, zip reading
al-testkit   dev only: run AL from a string      al-testfiles  dev only: Microsoft's files
```

## Crates and modules
### al-builtins

- `array_builtins.rs`: CompressArray, CopyArray. Entry: `compress_array`.
- `catalog.rs`: Generating the signature catalog from the docs scrape.
- `collation.rs`: Text order. Entry: `compare`, `text_key_order`.
- `collections.rs`: List and Dictionary methods.
- `describe.rs`: How a value or type reads in a refusal reason… Entry: `Describe`.
- `refusal.rs`: Refusals as key and text. Entry: `Refusal`.
- `datatransfer.rs`: DataTransfer (install, upgrade). Entry: `native_for`.
- `datefns.rs`: Date, Time and DateTime builtins. Entry: `formula_text`.
- `datefns/brackets.rs`: Angle brackets in a date formula term. Entry: `open`.
- `datefns/numbers.rs`: Bare number formula above 9999. Entry: `too_large`.
- `datefns/range.rs`: CalcDate at date range ends. Entry: `low_base`.
- `autoformat11.rs`: AutoFormatType 11 `Format`. Entry: `format`.
- `errorinfo.rs`: ErrorInfo, collection. Entry: `raise`.
- `errorinfo/add_action.rs`: AddAction (`add_action/types.rs`). Entry: `check`.
- `features.rs`: `catalog/alc-features.txt`. Entry: `feature`.
- `evaluate.rs`: `Evaluate(var Variable, String [, Number])`.
- `evaluate/short_us_date.rs`: `Evaluate` of a short US date. Entry: `measured`.
- `evaluate/option_blank.rs`: `Evaluate` of blank text to an Option field. Entry: `blank_text`.
- `evaluate/filter_text.rs`: `Evaluate` of filter text to a number.
- `evaluate/guid_hex_groups.rs`: `Evaluate` of hex groups to Guid.
- `evaluate/table_filter_names.rs`: TableFilter `Evaluate`: condition field.
- `evaluate/table_filter_value.rs`: TableFilter `Evaluate`: filter value.
- `evaluate/translated_caption.rs`: `Evaluate` into an Option field with translated captions.
- `evaluate/separated_time.rs`: Separated clock fields. Entries: `separated_time`, `clock_after_date`.
- `evaluate/separated_time/after_date.rs`: Statement error after a date. Entry: `statement_error`.
- `metadata_not_found.rs`: MetadataNotFound error text. Entry: `metadata_not_found_text`.
- `file.rs`: `File` on the host file system. Entry: `FileState`.
- `filter.rs`: Record filters as data. Entry: `FilterExpr`.
- `filter_member_text.rs`: Texts with `(` SetFilter rejects on an Enum or Option field. Entry: `member_text_error`.
- `filter_option_caption.rs`: Captions an Option filter value may name. Entries: `with_captions`, `member`.
- `filter_at_sign.rs`: `@` alone and `<>@` alone against read rows. Entry: `AtSignRows`.
- `filter_date.rs`: Word filters on Date and DateFormula. Entry: `date_filter_value`.
- `filter_collation.rs`: Filters on unmeasured letters. Entry: `collation_refusal`.
- `format.rs`: `Format(Value [, Length] [, FormatNumber])`. Entry: `FormatCtx`.
- `format/date_names.rs`: Month, weekday names. Entries: `standard_month`, `code_name`.
- `format/decimal_range.rs`: Localized Decimal range error. Entry: `range_error_message`.
- `format/length.rs`: What a length does in `Format`.
- `format_json.rs`: `Format` of JsonObject, JsonArray, JsonValue, JsonToken.
- `formatstr.rs`: `Format(Value, Length, FormatString)`. Entry: `format_with_string`.
- `formatstr/comma_point.rs`: `<Comma,x>` at the end of a string.
- `formatstr/field_places.rs`: Decimal field places in `<Standard Format,N>`. Entry: `standard_format`.
- `formatstr/region.rs`: report region separators for a Decimal format string. Entry: `measured`.
- `http/mod.rs`: HttpClient, HttpRequestMessage, HttpResponseMessage. Entry: `native_for`.
- `iso.rs`: ISO 8601 to date/time. Entry: `days_in_month`.
- `json.rs`: Json type methods on a variable's node. Entry: `Handle`, `JsonCell`.
- `json/var.rs`: Json variable object and node. Entry: `handle_of`, `object_on`, `repoint`, `array_element_copy`.
- `json/`: JSON. Entry: `parse_read_from`. `parse.rs`, `tolerant.rs`, `resource.rs`, `scalars.rs`, `yaml.rs`, `search_eq.rs`, `unassigned_null.rs`
- `lib.rs`: Crate root of the AL standard library: values.
- `decimal_scale.rs`: Shown scale of a Decimal. Entry: `shown`.
- `mathfns.rs`: Round and Power. Entry: `round`.
- `media.rs`: `Media` and `MediaSet` fields. Entry: `Id`.
- `media_image_mime.rs`: MIME check. Entry: `check`.
- `media_export.rs`: Media exported unchanged. Entry: `exports_unchanged`.
- `media_picture.rs`: App logos that are no PNG. Entry: `picture`.
- `media_nothing_left.rs`: ImportStream at the end. Entry: `check`.
- `media_word_package.rs`: Import of Word files into Media. Entry: `media_import_file`.
- `moduleinfo.rs`: `NavApp.GetCurrentModuleInfo` and friends. Entry: `native_for`.
- `native/mod.rs`: Native builtin implementations.
- `ops.rs`: Value conversion, arithmetic, comparison. Entry: `convert`.
- `ops_marked_text_tests.rs`: Tests of `ops::compare` on marked texts. Entry: none.
- `ops/quotient.rs`: Number `/`; Duration `/`, `div`, `mod`. Entry: `whole_quotient`, `duration_divide`.
- `option_members.rs`: Memberless Options. Entry: `memberless`.
- `closing_date_days.rs`: Closing date plus or minus a whole number. Entry: `closing_date_moved`.
- `date_difference.rs`: Difference of two Dates or DateTimes…
- `conv/`: Implicit conversions at run time from the run…
- `conv/variant_raises.rs`: TypeConversion of a non-text Variant. Entry: `raise`, `argument_conversion_error`.
- `conv/variant_records.rs`: RecordId, Record or RecordRef in a Variant. Entry: `record_slot_code`.
- `conv/option_field_variant.rs`: captioned Option field in a Variant. Entry: `format`, `read`.
- `conv/text_constant.rs`: TextConstant reads. Entry: `read`.
- `page_handle.rs`: Handles `Value::TestPage`…
- `pagebuiltins.rs`: `TestPage`, `TestPart`, `TestField`.
- `pagefmt.rs`: Text a page control shows for a value, en-US. Entry: `Blank`.
- `platform.rs`: Native platform tables. Entry: `Provider`.
- `query_column_filter.rs`: Query column filter state. Entry: `ColumnFilterState`.
- `query_run.rs`: Open query state. Entry: `QueryRun::opened`.
- `querybuiltins.rs`: `Query` methods.
- `refs.rs`: `RecordRef`, `FieldRef`, `KeyRef` methods; FieldNotFound text. Entry: `field_not_found_text`.
- `recordref_closed.rs`: Never opened or closed RecordRef. Entry: `not_open`.
- `sessionfns.rs`: Session-state builtins.
- `sessiontypes.rs`: `SessionSettings` and `Notification`. Entry: `native_for`.
- `shared_elements.rs`: Arrays whose elements are one object (TextBuilder, Notification, XmlDocument, ErrorInfo, XmlNamespaceManager)… Entry: `share`, `clear`.
- `sqlcount.rs`: Taint of `Value::SqlCount`. Entry: `arith`.
- `signature.rs`: Builtin signature parsing. Entry: `Param`.
- `stream.rs`: Blob field streams. Entry: `BlobBuf`.
- `blob_copies.rs`: Which Blob buffer fields a copy keeps. Entry: `copy_blob`.
- `stream_bigtext.rs`: BigText.Read and Write. Entry: `read_all_text`, `write_bigtext`.
- `stream_borrowed.rs`: .NET Blob position. Entry: `open`, `write_routed`.
- `stream_copy.rs`: CopyStream, plain and same-Blob. Entry: `copy_stream`.
- `stream_copy_cut.rs`: Where CopyStream ends the Blob. Entry: `cut`.
- `stream_position.rs`: Stream offset. Entry: `Position`.
- `stream_self_copy.rs`: Position of one Blob's streams. Entry: `shared_start`.
- `stream_state.rs`: Position rule states. Entry: `state`, `use_stream`.
- `blob_replaced.rs`: A record Blob buffer's origin. Entry: `Replaced`.
- `stream_write_len.rs`: OutStream.Write(Text, Length). Entry: `text`.
- `blob_form.rs`: All fields of a Blob buffer. Entry: `put`.
- `buffer_assumption.rs`: Assumption mark of a record buffer. Entry: `BufferAssumption::mark`.
- `placeholder_output.rs`: Placeholder report output mark. Entry: `mark`.
- `stored_size.rs`: Compressed Blob size before CalcFields. Entry: `of`.
- `unknown_number.rs`: Arithmetic on its unknown size. Entry: `arith`.
- `rendered_text.rs`: Rendered Html in a Text.
- `sysenum.rs`: Writable platform option types. Entry: `members`.
- `textfns.rs`: Text functions, TextBuilder, BigText. Entry: `secret_or_text`.
- `instance_cycles.rs`: Frees cycle-held instances.
- `record_fields.rs`: Record field buffer. Entry: `Fields`.
- `temp_table.rs`: Temporary table identity and notes. Entry: `TempId`.
- `marks.rs`: State marks, transfer and event tables (ADR-088).
- `load_list.rs`: SetLoadFields list. Entry: `LoadList::request`.
- `load_write_mark.rs`: whether AL wrote to a record variable. Entry: `WriteMark`.
- `value.rs`: Runtime values (ADR-010).
- `value_version_entry_tests.rs`: Tests of `VersionEntry`. Entry: none.
- `version.rs`: Version type. Entry: `native_for`.
- `wsac.rs`: `WebServiceActionContext`. Entry: `native_for`.
- `xml/mod.rs`: The XML types. Entry: `native_for`. Also `search_eq.rs`
- `xml/attr_context.rs`: Select* from an attribute. Entry: `select_from_attribute`.
- `xml/declaration.rs`: XML declarations ReadFrom refuses. Entry: `Check`.
- `xml/read_stream_states.rs`: Stream ReadFrom. Entry: `never_opened`.
- `xml/first_stops.rs`: WriteTo calls that raise. Entry: `row`.
- `xml/lone_halves.rs`: half of a surrogate pair in a node. Entries: `value_arg`, `write_to`.
- `xml/write_to_position.rs`: Where WriteTo(OutStream) writes. Entry: `write_at_position`.
- `xmlport.rs`: XmlPort document side. Entry: `Elem`.
- `xport_view.rs`: Start view of a linked export pass. Entry: `ViewStart`.

### al-vm

- `app_graph.rs`: Which app of the program depends on which. Entry: `AppGraph::answer`.
- `field_error_flag.rs`: `FieldError` in `GetLastErrorText(true)`. Entry: `Shape`.
- `module_dependencies.rs`: `ModuleInfo.Dependencies` of an app. Entry: `module_dependencies`.
- `option_captions.rs`: captions.
- `autoinc.rs`: AutoIncrement fields: taking the next value, explicit keys. Entry: `auto_increment_field`.
- `autoinc/refusal.rs`: refusals of `Truncate`. Entry: `truncate_refusal`.
- `baseline.rs`: Install baseline. Entry: `Baseline`.
- `rename_value.rs`: a `Rename` argument converted to its key field.
- `shared_elements.rs`: Reads, stores and clears an element of an array whose elements are one object; Notification `:=`… Entry: `Session::store_into_shared_element`.
- `shared_elements/held.rs`: A reset of globals that hold such an array further down… Entry: `Session::reset_held`.
- `stop_left.rs`: What a run of code left in the session. Entry: `before_code`.
- `setup_ask_left.rs`: Whether a database event setup ask left anything. Entry: `BeforeAsk::left_nothing`.
- `callstack.rs`: AL call stacks. Entry: `add_frame`.
- `caption_in_force.rs`: The caption every reader gets under GlobalLanguage 1031.
- `caught_errors.rs`: Count of caught errors. Entry: `catch_error`.
- `effect_log.rs`: Effect log (ADR-087). Entry: `EffectLog`.
- `clear_shared_codeunit.rs`: Clear/ClearAll, shared codeunit.
- `clear_shared_codeunit/`: by what the variable holds. `uncalled_tree.rs`, `self_tree.rs`, `temp_rows.rs`, `tableno_temp_store.rs`, `walk.rs`, `shared_instance.rs` (`ClearAll()` in place)
- `crm.rs`: `TableType = CRM` table through the `@@test@@`… Entry: `connection_check`.
- `companies.rs`: A record's company, ChangeCompany. Entry: `find_company`.
- `companies/company_rows.rs`: Delete, Rename of a Company row. Entry: `after_company_row_delete`.
- `companies/corpus_other_company.rs`: Tables empty in "My Company". Entry: `empty_in_corpus_other_company`.
- `dataset.rs`: `Report.SaveAs` dataset XML. Entry: `dataset_name`.
- `dispatch.rs`: Event dispatch to subscribers. Entry: `publish`.
- `emit_version.rs`: Emit version of the run's build… Entry: `EmitVersion`.
- `ext_validate_order.rs`: Table extension trigger order. Entry: `Session::ext_lists`.
- `pages/` (190 files): Page test client (ADR-012). Entry: `page_call`.
- `pages/action_save.rs`: Client saves around a page action. Entry: `client_saves_after_action`.
- `pages/close_without_row.rs`: Page close without a row. Entry: `close_without_row`.
- `pages/closed_on_no_row.rs`: Modal page closed on no row. Entry: `select_after_close_on_no_row`.
- `pages/create_blank_key_rows.rs`: Refusals left on a Create page with blank-key part rows. Entry: `note_blank_key_rows`.
- `pages/create_refused_step.rs`: First step of a Create page that other new hosts refuse. Entry: `note_create_step_refusal`.
- `pages/part_sibling_save.rs`: Parts over the table of a part that saved its row. Entry: `siblings_of_saved_row`.
- `pages/forced_close_events.rs`: Forced close events. Entry: `run_forced_close_code`.
- `pages/given_row_at_close.rs`: The given record a forced close returns to. Entry: `given_row_rule`.
- `pages/expr_set_value.rs`: expression control after `New`. Entry: `control_set_value_or_refuse`.
- `pages/filter_new_line/client_list.rs`: List moves after SaveRecord only. Entry: `list_move`.
- `pages/filter_new_line/` `opened_row.rs`, `opened_fill.rs`, `read_rule.rs`: Header filter on the opening row. Entry: `opened_row_refresh`.
- `pages/new_row_links.rs`: What parts link from a Create page's unsaved row. Entry: `started_value`.
- `pages/request_binding.rs`: Request control variable. Entry: `request_bound_type`.
- `pages/open/first_row_hosts.rs`: Further hosts whose part is asked `=>` first. Entry: `first_row_route`.
- `pages/request_source_table.rs`: Request page with a source table. Entry: `source_page_left_open_measured`.
- `page_held_bindings.rs`: Manual bindings a page's globals hold (issue 6924). Entry: `note_page_instance`.
- `partner_bindings.rs`: Partner login bindings. Entry: `keep_partner_bindings`.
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
- `group1_sessions/bulk.rs`: Rows and event RecordRef of writes with database events. Entry: `Session::bulk_rows`.
- `group1_sessions/bulk/flow_filters.rs`: `FieldRef.CalcField` after the set got another FlowFilter. Entry: `Session::calc_field_ref_in_set_of_now`.
- `group1_sessions/forms.rs`: Group 1 forms of corpus PR 2446. Entry: `Session::forms_read`.
- `group1_sessions/key_entry.rs`: Other record reads a group 1 Code key entry. Entry: `Session::key_entry_use`.
- `group1_sessions/main_rows.rs`: Rows without group 1, beside a refusal. Entry: `Session::keep_main_rows`.
- `group1_sessions/running_export.rs`: Group 1 changes during an XmlPort read. Entry: `Session::group1_export_view`.
- `group1_sessions/worker.rs`: Page background task workers. Entry: `Session::worker_call_measured`.
- `geturl.rs`: `GetUrl` for all client types. Entry: `Session::get_url`.
- `geturl/base.rs`: `GetUrl` address base. Entry: `Session::url_base`.
- `geturl/address.rs`: Public base address setting. Entry: `Address::parse`.
- `geturl/api_company.rs`: Company Api address on public bases. Entry: `Session::api_company`.
- `geturl/service_forms.rs`: SOAP, OData, Api without web service row. Entry: `Session::service_object_form`.
- `geturl/published.rs`: SOAP, OData, Api with web service row. Entry: `Session::published_service_form`.
- `delete_mask.rs`: Writes under global trigger mask 4. Entry: `as_database_write`.
- `globaltriggers.rs`: `Global Triggers` events. Entry: `global_setup`.
- `setup_ask_cells.rs`: Setup ask, partner table first Insert. Entry: `Session::insert_setup`.
- `hostvalues.rs`: Host-answered builtins. Entry: `datetime_of_unix_millis`.
- `assigned_audit.rs`: Assigned audit fields. Entry: `audit_write`.
- `impact.rs`: Per-test record for the impact index.
- `observer_tap.rs`: `Expect` cell tap. Entry: `compare`.
- `interfaces.rs`: Interface dispatch. Entry: `interface_test`.
- `lib.rs`: Engine and Session, construction…
- `interp.rs`: Helpers the bytecode calls: `read`, `write`, `element`.
- `blob_transfer.rs`: Blob values on a move. Entry: `moved`.
- `bulk_setup_ask.rs`: Setup ask of the first ModifyAll or DeleteAll. Entry: `Session::bulk_setup_asked`.
- `table_facts.rs`: Per-table facts. Entry: `of_heads`, `extensions_of`.
- `table_keys.rs`: table keys and numbers. Entry: `TableKeys::of`.
- `tables.rs`: Table definitions, assumed-table mark. Entry: `Tables`.
- `table_filter_captions.rs`: CaptionML of `Evaluate` to TableFilter. Entries: `table`, `field`.
- `isolated_commit.rs`: Undo on isolated subscriber error. Entry: `isolated_subscriber_failed`.
- `isolated_storage_reads.rs`: `IsolatedStorage` read answers.
- `bg_readisolation_lock.rs`: Page background task ReadIsolation. Entry: `Session::row_locks_read`.
- `by_value.rs`: By-value copies of records and arrays (ADR-010)… Entry: `Session::record_by_value`.
- `returned_array.rs`: returned arrays' elements.
- `json_vars.rs`: Json arrays; unnamed Json handles (`var` args). Entry: `ReceiverHandles`.
- `exec/mod.rs`: Bytecode. `compile.rs`, `run.rs`, `open_branch.rs`, `types.rs`. Entry: `ExecProgram::chunk`.
- `profile.rs`: The AL profiler's call tree. Entry: `ProfileMode`.
- `capture.rs`: Value capture (ADR-030). Entry: `Session::enable_capture`.
- `profile_ops.rs`: Record ops per statement, shape. Entry: `OpStat`.
- `debug.rs`: Debugger: `DebugHook`, `DebugView`. Entry: `DebugHook`.
- `ctx.rs`: `Session` as the context natives call back into.
- `single_track.rs`: Notes of a session that watches SingleInstance…
- `single_unmeasured.rs`: Unmeasured SingleInstance state.
- `var_decimal_field.rs`: Field as `var` arg: write mark, Decimal range. Entry: `var_param_store`.
- `var_option.rs`: Option passed to a `var` parameter. Entry: `var_binding`.
- `var_option/carried.rs`: `var` Option passed on. Entry: `carried_args`, `hand_on_args`.
- `session_language.rs`: Session language and its one writer…
- `records/get_miss_language.rs`: Language of the `Get` without a row error. Entry: `Session::word_get_miss`.
- `login_areas.rs`: The login's `ApplicationArea()` under Disabled isolation. Entry: `Session::start_test_areas`.
- `state.rs`: Sub-states of `Session`: `TxState` (what ends…
- `pages.rs`: Page helpers; `pages/key_spelling.rs`.
- `permissions.rs`: Session's permission sets. Entry: `SetModel::compose`.
- `permissions/`: Entry: `decide`. `permission_probed/`: `inherent_letter.rs`, `reads.rs`, `runner_sets_insert.rs`, `extension_code.rs`, `bulk_by_row.rs`
- `permission_trigger_setup.rs`: Trigger setup's read… Entry: `trigger_setup_read_unchecked`.
- `permission_system_flowfield.rs`: Tenant Visible's read… Entry: `system_flowfield_reads_unchecked`.
- `permission_temporary_flowfield.rs`: Temporary FlowFields… Entry: `temporary_holder_reads`.
- `permission_system_table_reads.rs`: Denied system reads. Entry: `system_table_read_answer`.
- `license_ceiling.rs`: License permission ceiling. Entry: `license_verdict`.
- `lock_table_wait.rs`: Errors LockTable raises before it locks. Entry: `lock_table_wait_check`.
- `partial.rs`: Partial records (SetLoadFields, LoadFields). Entry: `note_partial_fetch`.
- `query_cache.rs`: Background task query cache. Entry: `cached_get`.
- `query_captions.rs`: Query column captions. Entry: `column_caption`.
- `query_group_key.rs`: Aggregated query group key at scan. Entry: `ScanKeys::of`.
- `platform/` (36 files): Platform system table rows. Entry: `Providers`.
- `queries.rs`: Queries. Entry: `query_op`.
- `query_getter_pins.rs`: Pinned query getter states. Entry: `read_after`.
- `query_save_as.rs`: Query SaveAsXml, SaveAsJson bytes. Entry: `render`.
- `query_join.rs`: Query joins and joined-row filters. Entry: `Session::joined_rows`.
- `query_opening.rs`: OnBeforeOpen, virtual-table error on Open and saves. Entry: `query_save_read`.
- `query_reopen.rs`: Query.Open on an open query. Entry: `query_open_started`.
- `recmeta.rs`: Table metadata builtins. Entry: `string_literal`.
- `records/transfer_errors.rs`: The errors of a failing TransferFields.
- `records.rs`: Record.* on the store: Insert, Modify, Delete, Get. Entry: `record_op`.
- `get_key_value.rs`: `Record.Get` key values. Entry: `get_key`.
- `records/` (69 files): `blob_in_hand.rs`: CalcFields and an unsaved Blob. `changed_system_id.rs`. `non_member_filter.rs`. `member_filter_text.rs`: an Enum or Option caption in a filter text. `caption.rs`: table caption, `Get(RecordId)` error text. `xrec_operation.rs`. `followed_target.rs`. `running_ops.rs`. `insert_buffer.rs`: the insert queue. `stale.rs`: row versions. `bulk_written_stale.rs`. `system_id_unique.rs`. `no_company.rs`. `handed_back.rs`: record from a closed page. `read_only_writes.rs`.
- `refs.rs`: `RecordRef`, `FieldRef` and `KeyRef` on the VM. Entry: `record_ref_value`.
- `key_enabled.rs`: keys with Enabled = false. Entry: `key_enabled`.
- `unopened_refs.rs`: Members of a RecordRef that is not open… Entry: `record_not_open`.
- `fieldref_media_filter.rs`: FieldRef filters on Media. Entry: `media_fieldref_filter_argument`.
- `fieldref_media_text.rs`: GUID text into Media by FieldRef.
- `fieldref_option_text.rs`: FieldRef.Validate member text of an Option/Enum field.
- `recordid_key_values.rs`: Key text of `Evaluate(RecordId, ...)`. Entry: `split_key_text`.
- `recordid_table_name.rs`: A RecordId text's table. Entry: `record_id_tables_bracketed`, `record_id_of_no_table`.
- `relation_literal.rs`: A relation's `const(X)` in Validate and Rename is one value. Entry: `where_literal`, `rename_arm_takes`.
- `relations.rs`: TableRelation: lookups, Validate checks… Entry: `field_relation`.
- `rename.rs`: Rename of related tables. Entry: `rename_references`.
- `rename_blank_key.rs`: Rename with a blank key field.
- `row_writes.rs`: Rows written since a mark. Entry: `row_written_at`.
- `stale_rename.rs`: Stale Rename.
- `stale_own_modify.rs`: Stale Modify; Modify after failed Insert. Entry: `check_failed_insert_stale`.
- `version_entry.rs`: Buffer row version source. Entry: `version_after_table_write`.
- `reports.rs`: Report run: dataset walk, triggers. Entry: `report_builtin`.
- `reports/`: `dataset_limit.rs`, `item_view.rs`, `item_restart.rs`, `parameters_after_run.rs`, `run_setup.rs`, `dependency_items.rs`, `transaction_world.rs`, `property_gates.rs`, `permission_gates.rs`, `request_handler.rs`, `end_of_run.rs`
- `report_placeholder/`: `mod.rs` writes the output of a rendering save.
- `report_render/`: The Html of a Word layout made by BC's own merger…
- `report_save/`: Save answers; `document_ready.rs` event.
- `sessionops.rs`: Builtins that act on session state. Entry: `Sequence`.
- `raise_to.rs`: `Session::raise_to`, an event raised to some…
- `storage_checkpoint.rs`: Isolated storage and number sequences at a test…
- `storage_checkpoint/` (2 files): what Function rollback leaves. `runner_rollback.rs`, `hub_rollback.rs`
- `sequence_start.rs`: Number sequences as a test codeunit's tests…
- `storage_kind.rs`: Sequences vs isolated storage. Entry: `StorageKinds`, `StorageSet`.
- `sequence_tx.rs`: Number sequences as transactional state.
- `sequence_tx/commit_site.rs`: Test-body commit sites. Entry: `CommitSite::fit`.
- `setrange_convert.rs`: Other-typed SetRange/SetFilter values. Entry: `record_setrange_convert`.
- `setrange_convert/no_number.rs`: lettered text filtering a number field.
- `state_stamp.rs`: Session language, WorkDate.
- `state_render.rs`: State value rendering. Entry: `Render::new`.
- `state_facts.rs`: Replay facts. Entry: `Session::fact_lines`.
- `sleep_budget.rs`: A test's total `Sleep` time and limit. Entry: `Session::start_sleep_budget`.
- `slot_default.rs`: A variable's start value. Entry: `slot_default`.
- `install_facts.rs`: unknowable install results (ADR-046). Entry: `InstallFacts`.
- `install_left.rs`: `reads.rs`: later reads. Entry: `Session::install_left`.
- `install_session.rs`: Install sessions. Entry: `set_dependency_install_session`.
- `session_fields.rs`: Each `Session` field's class, one table. Entry: `Session::at_rest_why`.
- `login_image.rs`: Login session image.
- `login_image/json.rs`: JSON trees in the login image. Entry: `Walker::json`, `Maker::json`.
- `login_left_storage.rs`: Login storage; flagged reads. Entry: `note_login_storage_read`.
- `login_routines.rs`: Apps, tables and fields a login met. Entry: `note_login_routine`, `login_apps`.
- `login_touched.rs`: Allowlist of what a settled login may touch. Entry: `login_touched_other`.
- `resource_reads.rs`: Read resource files, changes. Entry: `resource_reads`, `TextsRead`.
- `test_object.rs`: Session's test codeunit; one noting accessor.
- `started_elsewhere.rs`: `StartSession` into another company. Entry: `start_session`.
- `started_open.rs`: Runs the company open of a `StartSession` session. Entry: `run_started_open`.
- `sqlcount.rs`: Model behind `SqlStatementsExecuted` /… Entry: `SqlCounters::read`.
- `tasks.rs`: `TaskScheduler.CreateTask`, `TaskExists`, `CancelTask`. Entry: `task_scheduler_op`.
- `temp_blob_impl_field.rs`: Streamed temp record Blobs. Entry: `note_temp_blob_impl_field`.
- `tenant_set_delete.rs`: Delete, DeleteAll of a stored Tenant set. Entry: `tenant_set_delete_one`.
- `testdata.rs`: Restored company rows. Entry: `TestBacking`.
- `transaction_type.rs`: `Database.CurrentTransactionType`. Entry: `current_transaction_type`.
- `transactions.rs`: AL-visible transactions. Entry: `TxModel`.
- `used_try_name.rs`: TryFunctionWrite name. Entry: `used_try_scope`.
- `missing_object.rs`: Missing-object error.
- `consistent_marks.rs` (+ folder): Consistent marks at run end and Commit. Entry: `set_consistent`.
- `ui.rs` (+ ui/shadowed): Dialogs, test handlers. Entry: `UiKind`.
- `dev_endpoint_ui.rs`: Dev-endpoint UI answers. Entry: `answer`.
- `clientless.rs`: Clientless dialogs.
- `typed_boolean.rs`: Boolean into a non-Boolean FieldRef. Entry: `typed_boolean_write`.
- `variant_copy.rs`: Temporary record, Variant to Variant. Entry: `source_of`.
- `views.rs`: SetView, GetFilters texts. Entry: `parse_filter_text`.
- `xmlports/group1_reads.rs`: Export pass over a group 1 table. Entry: `xp_in_pass`.
- `xmlports/mod.rs`: XmlPort import and export (Format = Xml).
- `xmlports/linked_rows.rs`: Do its two rules change a linked export read? Entry: `xp_noted_read`.
- `xmlports/pass.rs`: Export table passes: rows, start view, link filters.
- `xmlports/root_lines.rs`: Once/zero export root with a linked line. Entry: `measured`.
- `xmlports/linked_view.rs`: Linked element import, one `const`. Entry: `xp_linked_view_entry`.
