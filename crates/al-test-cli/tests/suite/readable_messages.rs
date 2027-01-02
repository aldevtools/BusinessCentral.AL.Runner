//! Refusal reasons and internal errors read as AL, not as Rust. A message that formats a value with
//! `{:?}` prints internal structure (`Record(RefCell { .. })`) into the text a user reads, and the
//! reasons stop grouping in `--top-refusals`. Describe a value with `al_builtins::describe::Describe`.
//!
//! This scan covers the production code of every crate (the part of a file before its
//! `#[cfg(test)]` module, in a file that is not test code). A debug format that stays must be
//! listed in `KEPT` with the reason.

#[path = "../rust_scan/test_code.rs"]
mod test_code;

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

/// `(file suffix, the trimmed source line, why the debug format is fine here)`.
const KEPT: &[(&str, &str, &str)] = &[
    (
        "al-vm/src/query_join.rs",
        r#"let same = |(a, b): (&QueryRow, &QueryRow)| format!("{:?}", a.columns) == format!("{:?}", b.columns);"#,
        "the columns two results of one query are compared by (`Value` has no equality), not a message",
    ),
    (
        "al-vm/src/query_join.rs",
        r#"format!("{:?}", t.primary_key(row))"#,
        "the set key of a linked row, not a message",
    ),
    (
        "al-vm/src/pages/relation_lookup_variable.rs",
        r#"format!("{view:?}")"#,
        "the filters and record two instances of a lookup page are compared by, not a message",
    ),
    (
        "al-vm/src/platform/objects.rs",
        r#"Ok(()) => format!("{r:?}"),"#,
        "the metadata row of an object that `--affected` compares between two compiles, not a message",
    ),
    (
        "al-vm/src/platform/objects.rs",
        r#".map(|col| format!("{col}={:?};", value(col)))"#,
        "the row facts of an object that `--affected` compares between two compiles, not a message",
    ),
    (
        "al-sema/src/lower/tests/namespaced_receiver.rs",
        r#"format!("{:?}", l.program.objects).contains("Assume(NamespacedEnumReceiver)")"#,
        "a test helper that searches the lowered program's dump for the assumption mark, not a message",
    ),
    (
        "al-vm/src/permission_shadow.rs",
        r#"other => self.shadow_note("unknown", site, &format!("{other:?}")),"#,
        "a line of the shadow report (a developer diagnostic of the permission switch, off by default), not a message of a test",
    ),
    (
        "al-vm/src/permission_shadow.rs",
        r#"&format!("{method:?} of {table} would answer false"),"#,
        "a line of the shadow report (a developer diagnostic of the permission switch, off by default), not a message of a test",
    ),
    (
        "al-vm/src/permission_shadow.rs",
        r#"&format!("kind {kind} id {id} would answer {l:?}"),"#,
        "a line of the shadow report (a developer diagnostic of the permission switch, off by default), not a message of a test",
    ),
    (
        "al-test-cli/src/windows_language.rs",
        r#"s.push_str(&format!("    ({a}, {b}, {text:?}),\n"));"#,
        "a row text written as a Rust string literal into the generated windows_language_rows.rs, never shown",
    ),
    (
        "al-vm/src/server_reads.rs",
        r#"View::Filter => format!("{:?}", rec.borrow().filters),"#,
        "the filters of a read at company open, compared for equality with an earlier read's, never shown",
    ),
    (
        "al-vm/src/xmlports/pass.rs",
        r#"format!("{:?}", r.filters)"#,
        "the filters of a table element record at the end of an XmlPort pass, compared for equality with the next pass's, never shown",
    ),
    (
        "al-vm/src/xmlports/pass.rs",
        r#"first_key: format!("{:?}", (r.key, &r.adhoc, r.ascending, r.field_descending)),"#,
        "the key of a table element record at the first XmlPort pass, compared for equality with later passes', never shown",
    ),
    (
        "al-testrun/src/dotnet.rs",
        r#""dotnet {} runtimes {} on {} sidecar {} {:?} roll-forward {} assembly dirs {:?}","#,
        "the .NET host's identity in the key of the cached install state, hashed, never shown",
    ),
    (
        "al-vm/src/state_render.rs",
        r#"format!("{x:?}")"#,
        "the content of a session's state for the login replay check (ALRUNNER_LOGIN_REPLAY_CHECK), compared across sessions, never shown: the report names only the place of a differing line",
    ),
    (
        "al-testrun/src/login_replay.rs",
        r#".map(|(app, files)| format!("{app} {files:?}"))"#,
        "the resource texts in the login replay check's key, hashed, never shown",
    ),
    (
        "al-testrun/src/login_replay.rs",
        r#"open: format!("{wrote:?}"),"#,
        "what the company open noted for the tests, compared across sessions by the login replay check (ALRUNNER_LOGIN_REPLAY_CHECK), never shown",
    ),
    (
        "al-testrun/src/login_replay/difference.rs",
        r#"v => Cell::Value(format!("{v:?}").into()),"#,
        "a field of a committed row, compared across sessions by the login replay check (ALRUNNER_LOGIN_REPLAY_CHECK), never shown: the report names only where rows differ",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("internals_visible_to", format!("{internals_visible_to:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("logo", format!("{logo:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("description", format!("{description:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("symbols", format!("{symbols:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("id_ranges", format!("{id_ranges:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("translation_files", format!("{translation_files:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("runtime", format!("{runtime:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("web_services", format!("{web_services:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"put("app_json_keys", format!("{app_json_keys:?}").as_bytes());"#,
        "a cache key text, not a message",
    ),
    (
        "al-testrun/src/runtime/baseline_key.rs",
        r#"Some(c) => key.text("company_data", &format!("{c:?}")),"#,
        "a cache key text, not a message",
    ),
    (
        "alrunner-cli/src/run_inputs.rs",
        r#"let text = |v: &dyn std::fmt::Debug| format!("{v:?}");"#,
        "a cache key text, not a message",
    ),
    (
        "alrunner-cli/src/run_inputs.rs",
        r#"format!("{target:?} {}", self.compile_text())"#,
        "a cache key text, not a message",
    ),
    (
        "al-vm/src/group1_sessions.rs",
        r#".map(|f| format!("{}={:?}", f.field, f.expr))"#,
        "the filter group 1 filters of a record, compared for equality with the session's, never shown",
    ),
    (
        "al-testrun/src/runtime/corpus.rs",
        r#""{:?} {:p}","#,
        "the identity of a kept test-data backing, compared for equality between serve requests, never shown",
    ),
    (
        "al-testrun/src/runtime/corpus.rs",
        r#""target={target:?} dotnet={} test_data={:?} license={:?} skipped={:?} write_in_try={} deps_global={} installs={:?}","#,
        "the key of the engines kept between serve requests, compared for equality, never shown",
    ),
    (
        "al-testrun/src/stability.rs",
        r#"k.push(format!("installs={:?}", self.install_order));"#,
        "a part of the install baseline's host key (`Perturb::host_key`), compared for equality, never shown",
    ),
    (
        "alrunner-cli/src/run.rs",
        r#""{project:?} {workspace:?} {search:?} {:?} {} {:?} {:?} {:?} {:?} {lazy_sources}","#,
        "the key of the dependencies kept between serve requests, compared for equality, never shown",
    ),
    (
        "al-vm/src/pages/background.rs",
        r#""{}|{:?}|{method:?}|{args:?}|{:?}|{}|{}|{:?}|{}|{}|{marks:?}|{key:?}","#,
        "the question of a background worker's read, compared for equality with the run's earlier reads, never shown",
    ),
    (
        "al-vm/src/pages/background.rs",
        r#"R::Count | R::CountApprox | R::IsEmpty => format!("{value:?}"),"#,
        "the answer of a background worker's read, compared for equality with the first answer, never shown",
    ),
    (
        "al-vm/src/pages/background.rs",
        r#"_ => format!("{value:?}|{:?}", rec.borrow().fields),"#,
        "the answer of a background worker's read, compared for equality with the first answer, never shown",
    ),
    (
        "al-vm/src/pages/open/page_open.rs",
        r#"Ok(Some((r.key, r.ascending, format!("{:?}", r.filters), pk)))"#,
        "the filters of a page's Rec before and after OnOpenPage, compared for equality, never shown",
    ),
    (
        "alrunner-cli/src/affected.rs",
        r#""{:?}","#,
        "the run options of `--affected` as the input of a hash, never shown",
    ),
    (
        "alrunner-cli/src/affected.rs",
        r#"Err(_) => sha(format!("{:?} {:?} {:?}", i.json, i.manifest, i.symbols).as_bytes()),"#,
        "the manifest of a package as the input of a hash, never shown",
    ),
    (
        "alrunner-cli/src/affected.rs",
        r#"let key = sha(format!("{apps:?}").as_bytes());"#,
        "the workspace apps as the input of the stored result's file name, never shown",
    ),
    (
        "al-test-cli/src/behavior_coverage.rs",
        r#"format!("{k:?}")"#,
        "the grammar kind name as the catalog key of the behavior coverage map (SyntaxKind names are the item names)",
    ),
    (
        "al-test-cli/src/behavior_coverage.rs",
        r#"Some(t) => format!("Literal:{:?}", t.kind()),"#,
        "the literal kind as a catalog key of the behavior coverage map",
    ),
    (
        "al-vm/src/exec/mod.rs",
        r#"Some(c.code.iter().map(|op| format!("{op:?}")).collect())"#,
        "the listing of the instructions of a routine (tests of instruction selection): for the developers of the compiler",
    ),
    (
        "al-link/src/lib.rs",
        r#""source position {at}: {:?} against {:?} ({} and {} positions)","#,
        "the report of a defect of the link step (AL_CHECK_LINK, tests): for the developers of the compiler",
    ),
    (
        "al-link/src/lib.rs",
        r#"let (x, y) = (format!("{a:?}"), format!("{b:?}"));"#,
        "the report of a defect of the link step (AL_CHECK_LINK, tests): for the developers of the compiler",
    ),
    (
        "al-vm/src/exec/compile.rs",
        r#"eprintln!("  {i:3} {op:?}");"#,
        "the bytecode listing of AL_EXEC_DUMP, for the developers of the VM",
    ),
    (
        "al-vm/src/exec/compile.rs",
        r#"other => unreachable!("not a jump: {other:?}"),"#,
        "an internal error of the bytecode compiler, never shown to an AL user",
    ),
    (
        "al-testrun/src/runtime/compiled.rs",
        r#""the program differs (first object that differs: {:?}; positions equal: {}; counts {} and {})","#,
        "the report of a defect of the incremental update (ALRUNNER_CHECK_INCREMENTAL, tests): for the developers of the compiler",
    ),
    (
        "al-testrun/src/runtime/compiled.rs",
        r#""the diagnostics differ: {:?} and {:?}","#,
        "the report of a defect of the incremental update (ALRUNNER_CHECK_INCREMENTAL, tests): for the developers of the compiler",
    ),
    (
        "al-testrun/src/runtime/compiled.rs",
        r#""the baseline decision differs: {:?} {:?} and {:?} {:?}","#,
        "the report of a defect of the incremental update (ALRUNNER_CHECK_INCREMENTAL, tests): for the developers of the compiler",
    ),
    (
        "alrunner-cli/src/run.rs",
        r#"let target_key = format!("{:?} {}", chosen.target, a.execute);"#,
        "part of a hash key for the warm slot, never shown",
    ),
    (
        "al-data/src/memory.rs",
        r#".filter(|&i| format!("{:?}", n[i]) != format!("{:?}", old[i]))"#,
        "equality of two values (Value has no PartialEq) for the record of changes to restored rows, never shown",
    ),
    (
        "al-data/src/contract.rs",
        r#"other => panic!("{other:?}"),"#,
        "the conformance suite asserts on a store outcome; a failing test prints it",
    ),
    (
        "al-sema/src/queries.rs",
        r#""column {name}: a {class:?} field in this position (or with Method) is not supported yet""#,
        "`class` is a unit enum: the debug text is the variant name (Normal, FlowField)",
    ),
    (
        "al-sema/src/lower/stmt.rs",
        r#"other => Err(format!("statement {other:?} is not lowered yet")),"#,
        "`other` is a syntax kind: the debug text is its name",
    ),
    (
        "al-sema/src/lower/expr.rs",
        r#"other => Err(format!("expression {other:?} `{}` is not lowered yet", n.text())),"#,
        "`other` is a syntax kind: the debug text is its name",
    ),
    (
        "al-syntax/src/parser.rs",
        r#"self.error(&format!("expected {kind:?}"));"#,
        "a syntax kind: the debug text is its name",
    ),
    (
        "al-syntax/src/parser.rs",
        r#"s.push_str(&format!("{:?}", node.kind()));"#,
        "the tree dump of the parser tests: a syntax kind name",
    ),
    (
        "al-testrun/src/runtime/handlers.rs",
        r#""{} and {} are both {kind:?} handlers; which one BC would bind is not pinned","#,
        "`kind` is a unit enum (UiKind): the debug text is the variant name",
    ),
    (
        "al-vm/src/globaltriggers.rs",
        r#""{op:?} of a temporary record of {}, which has Global Triggers events enabled (whether BC raises them is not pinned)","#,
        "`op` is a unit enum (Insert, Modify, Delete, Rename)",
    ),
    (
        "al-vm/src/partial.rs",
        r#"format!("{:?}", t.primary_key(row))"#,
        "a comparison key, never shown",
    ),
    (
        "al-vm/src/partial.rs",
        r#"if format!("{:?}", fresh) != format!("{:?}", r.fields) {"#,
        "a comparison of two buffers, never shown",
    ),
    (
        "al-vm/src/platform/metadata.rs",
        r#""page '{}': the action '{}' is a {:?}{}, whose row is not pinned","#,
        "the argument is a control kind: a unit enum, the debug text is the variant name",
    ),
    (
        "al-vm/src/reports.rs",
        r#""CurrReport.{flow:?} outside the triggers where it is pinned (what it does there is not pinned)""#,
        "`flow` is a unit enum (Skip, Break, Quit): the debug text is the variant name",
    ),
    (
        "al-vm/src/pages/state/mod.rs",
        r#""PageState(page {}, open {}, mode {:?})","#,
        "the Debug impl of PageState prints facts only; `mode` is a unit enum",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "tdd_stubs {tdd_stubs:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "assumes {assumes:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#""lowered {o} dependency {} provided {} pos {:?} skipped {:?} left_out {:?} hash {:?}","#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "  unsupported {:?}", unsupported.get(o));"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "  refusal_at {:?}", refusal_at.get(o));"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "  unresolved_calls {:?}", unresolved_calls.get(o));"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "  calls {:?}", calls.of(o));"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "  calls_into {driven_calls:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "  direct_and_driven {split:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "driven {:?}", driven.as_ref().map(StoredDriven::of));"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "drivers {drivers:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "al_diagnostic {d:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "checker_diag {d:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "tdd_sites {tdd_sites:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/lower/stored.rs",
        r#"let _ = writeln!(out, "tdd_needs {tdd_needs:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#"format!("{v:?}")"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#"let _ = writeln!(out, "app {i} {id} {name} {dependencies:?} {:?} {paths:?}", kinds[i]);"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#"let _ = writeln!(out, "app {i} visible {:?} symbols {:?}", visible[i], symbols[i]);"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#""file {fi} {path} app {app} at {file_in_app} lazy {lazy} page {has_page} ns {namespace:?} usings {usings:?} synthetic {synthetic:?} problem {problem:?}""#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#"let _ = writeln!(out, "object {oi} {o:?} ext_target {:?}", ext_target.get(oi));"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#"let _ = writeln!(out, "dotnet {} {} {:?}", d.app, d.file, d.decl);"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#"let _ = writeln!(out, "diagnostic {d:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#"let _ = writeln!(out, "compiled {:?}", compiled.get());"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#"let _ = writeln!(out, "unreached {unreached:?}");"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-sema/src/workspace/dump.rs",
        r#""bc_major {bc_major:?} internals_granted {internals_granted:?} implied {:?}","#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-testrun/src/runtime/workspace_layer.rs",
        r#"let suites: Vec<String> = i.suites.iter().map(|s| format!("{s:?}")).collect();"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/runtime/workspace_layer.rs",
        r#"target: format!("{:?}", i.target),"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/runtime/workspace_layer.rs",
        r#""try_skip {} weighed {weighed} lean {} baseline_wanted {} n_cached {} suites {suites:?}","#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"put(&mut a, format!("{dependencies:?}").as_bytes());"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"put(&mut a, format!("{kind:?}").as_bytes());"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"("symbols", format!("{symbols:?}").into_bytes()),"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"("env", format!("{env:?}").into_bytes()),"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"("granted", format!("{granted:?}").into_bytes()),"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#""baseline {baseline} company_data {company_data:?} company_methods {company_methods:?} only_tests {only_tests:?} \"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"reach_only {reach_only} lean {lean} no_login_root {no_login_root} eager {eager} provided {provided:?} \"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"provided_queries {provided_queries:?} only_objects {only_objects:?} skipped_before {skipped_before:?} tdd {tdd} \"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"tdd_id_ranges {tdd_id_ranges:?} object_hashes {object_hashes} app_contexts {app_contexts:?} \"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"keep_demand {keep_demand} test_runners {test_runners:?} \"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"company_install_events {company_install_events}""#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"put(&mut h, format!("{summary:?}").as_bytes());"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#""compiled baseline_wanted {baseline_wanted} baseline {baseline} note {baseline_note:?} order {order:?} \"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"suites {suites:?} only {opts_only:?} skipped {compile_cache_skipped} source_index {source_index:?} lean {lean:?} \"#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#"grow_kept {} uncovered {uncovered:?}","#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "al-testrun/src/workspace_cache.rs",
        r#""incr {:?}","#,
        "a line of the canonical dump of a compile (the workspace layer's equality oracle), compared, never shown",
    ),
    (
        "alrunner-cli/src/workspace_layer.rs",
        r#"wc::warm_key(&apps, deps, symbols, &format!("{target:?}"), compile_options)"#,
        "a text of the workspace layer's key, hashed, never shown",
    ),
    (
        "alrunner-cli/src/workspace_layer.rs",
        r#""id {:?} name {:?} publisher {:?} version {:?} platform {:?} application {:?} symbols {:?}","#,
        "the app.json facts in the key of a kept compile and of the workspace layer, hashed, never shown",
    ),
];

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

fn rust_files(dir: &Path, out: &mut Vec<PathBuf>) {
    for e in std::fs::read_dir(dir).unwrap().flatten() {
        let p = e.path();
        if p.is_dir() {
            rust_files(&p, out);
        } else if p.extension().is_some_and(|x| x == "rs") {
            out.push(p);
        }
    }
}

#[test]
fn no_message_formats_a_value_with_the_debug_format() {
    // Test code (`rust_scan/test_code.rs`) prints values for a failing test. `al-testkit` is a dev-dependency: its
    // messages are what a failing test prints about a value.
    let mut files = BTreeMap::new();
    for k in std::fs::read_dir(root().join("crates")).unwrap().flatten() {
        let src = k.path().join("src");
        if !src.is_dir() || k.file_name() == "al-testkit" {
            continue;
        }
        let mut paths = Vec::new();
        rust_files(&src, &mut paths);
        let texts: BTreeMap<PathBuf, String> = (paths.into_iter())
            .map(|f| {
                let t = std::fs::read_to_string(&f).unwrap();
                (f, t)
            })
            .collect();
        let tests = test_code::test_code_files(&src, &texts);
        files.extend(texts.into_iter().filter(|(f, _)| !tests.contains(f)));
    }
    assert!(files.len() > 100, "found {} source files", files.len());
    let mut found = Vec::new();
    for (f, text) in &files {
        let rel = f.strip_prefix(root()).unwrap().to_string_lossy().replace('\\', "/");
        for (i, line) in text.lines().enumerate() {
            if line.starts_with("#[cfg(test)]") {
                break;
            }
            let t = line.trim();
            if t.starts_with("//") || !(t.contains("?}") && (t.contains("{:") || t.contains(":?}"))) {
                continue;
            }
            if !(t.contains(":?}") || t.contains(":#?}")) {
                continue;
            }
            if KEPT.iter().any(|(file, l, _)| rel.ends_with(file) && t == *l) {
                continue;
            }
            found.push(format!("{rel}:{}: {t}", i + 1));
        }
    }
    assert!(
        found.is_empty(),
        "{} message(s) use the debug format; use `Describe::describe` or list the line in KEPT:\n{}",
        found.len(),
        found.join("\n")
    );
}
