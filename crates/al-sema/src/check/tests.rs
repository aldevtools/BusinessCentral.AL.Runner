// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::*;
use crate::workspace::AppSource;

fn ws(files: &[&str]) -> Workspace {
    Workspace::load(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: files
                .iter()
                .enumerate()
                .map(|(i, s)| (format!("f{i}.al"), s.to_string()))
                .collect(),
        }],
        &Default::default(),
    )
}

fn run(files: &[&str]) -> (Workspace, CheckResult) {
    let w = ws(files);
    assert!(w.diagnostics.is_empty(), "load diagnostics: {:?}", w.diagnostics);
    let m = crate::members::build(&w);
    let r = check(&w, &m, &Catalog::load());
    (w, r)
}

fn diags(files: &[&str]) -> Vec<String> {
    run(files)
        .1
        .diagnostics
        .iter()
        .map(|d| format!("{} {}", d.code, d.message))
        .collect()
}

/// Type of the expression in the first `exit(...)` of the last file.
fn ty_of(files: &[&str]) -> Ty {
    let (w, r) = run(files);
    let fi = w.files.len() - 1;
    let root = al_syntax::SyntaxNode::new_root(w.green(fi));
    let exit = root
        .descendants()
        .find(|n| n.kind() == al_syntax::SyntaxKind::ExitStmt)
        .expect("an exit");
    let e = exit.children().next().expect("exit has an expression");
    let range = e.text_range();
    let key = (fi, usize::from(range.start()), usize::from(range.end()));
    assert!(r.diagnostics.is_empty(), "{:?}", r.diagnostics);
    r.types
        .get(&key)
        .cloned()
        .unwrap_or_else(|| panic!("no type for `{}`", e.text()))
}

fn cu(body: &str) -> String {
    format!("codeunit 50100 C {{ {body} }}")
}

const TABLE: &str = "table 50900 \"ALT Universal\" { fields { field(1; \"No.\"; Code[20]) { } field(2; Amount; Decimal) { } field(3; Status; Option Open,Closed) { } } procedure Double(X: Integer): Integer begin exit(X * 2); end; }";

#[test]
fn literals() {
    assert_eq!(ty_of(&[&cu("procedure P(): Integer begin exit(1); end;")]), Ty::Integer);
    assert_eq!(
        ty_of(&[&cu("procedure P(): Decimal begin exit(1.5); end;")]),
        Ty::Decimal
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Text begin exit('ab'); end;")]),
        Ty::Text(None)
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Boolean begin exit(true); end;")]),
        Ty::Boolean
    );
    assert_eq!(ty_of(&[&cu("procedure P(): Date begin exit(0D); end;")]), Ty::Date);
}

#[test]
fn locals_params_and_globals() {
    assert_eq!(
        ty_of(&[&cu("procedure P(A: Decimal): Decimal begin exit(A); end;")]),
        Ty::Decimal
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Code[10] var L: Code[10]; begin exit(L); end;")]),
        Ty::Code(Some(10))
    );
    assert_eq!(
        ty_of(&[&cu("var G: Guid; procedure P(): Guid begin exit(G); end;")]),
        Ty::Guid
    );
}

#[test]
fn names_are_case_insensitive() {
    assert_eq!(
        ty_of(&[&cu(
            "procedure P(): Decimal var MyVar: Decimal; begin exit(myvar); end;"
        )]),
        Ty::Decimal
    );
}

#[test]
fn record_fields_and_table_procedures() {
    let src = cu("procedure P(): Decimal var R: Record \"ALT Universal\"; begin exit(R.Amount); end;");
    assert_eq!(ty_of(&[TABLE, &src]), Ty::Decimal);
    let src = cu("procedure P(): Integer var R: Record \"ALT Universal\"; begin exit(R.Double(2)); end;");
    assert_eq!(ty_of(&[TABLE, &src]), Ty::Integer);
}

#[test]
fn record_builtin_methods_come_from_the_catalog() {
    let src = cu("procedure P(): Boolean var R: Record \"ALT Universal\"; begin exit(R.Insert(true)); end;");
    assert_eq!(ty_of(&[TABLE, &src]), Ty::Boolean);
    let src = cu("procedure P(): Integer var R: Record \"ALT Universal\"; begin exit(R.Count()); end;");
    assert_eq!(ty_of(&[TABLE, &src]), Ty::Integer);
}

#[test]
fn global_builtins_and_own_procedures() {
    assert_eq!(
        ty_of(&[&cu("procedure P(): Text begin exit(Format(1)); end;")]),
        Ty::Text(None)
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Integer begin exit(StrLen('x')); end;")]),
        Ty::Integer
    );
    assert_eq!(ty_of(&[&cu("procedure P(): Date begin exit(Today()); end;")]), Ty::Date);
    assert_eq!(
        ty_of(&[&cu(
            "procedure Q(): Guid begin end; procedure P(): Guid begin exit(Q()); end;"
        )]),
        Ty::Guid
    );
}

#[test]
fn parameterless_calls_without_parentheses() {
    assert_eq!(ty_of(&[&cu("procedure P(): Date begin exit(Today); end;")]), Ty::Date);
    let src = cu("procedure P(): Integer var R: Record \"ALT Universal\"; begin exit(R.Count); end;");
    assert_eq!(ty_of(&[TABLE, &src]), Ty::Integer);
}

#[test]
fn codeunit_variable_procedures() {
    let other = "codeunit 50101 Other { procedure Get(): Text begin end; }";
    assert_eq!(
        ty_of(&[
            other,
            &cu("procedure P(): Text var O: Codeunit Other; begin exit(O.Get()); end;")
        ]),
        Ty::Text(None)
    );
}

#[test]
fn library_type_methods_and_generics() {
    assert_eq!(
        ty_of(&[&cu(
            "procedure P(): Integer var L: List of [Decimal]; begin exit(L.Count()); end;"
        )]),
        Ty::Integer
    );
    assert_eq!(
        ty_of(&[&cu(
            "procedure P(): Decimal var L: List of [Decimal]; begin exit(L.Get(1)); end;"
        )]),
        Ty::Decimal
    );
    assert_eq!(
        ty_of(&[&cu(
            "procedure P(): Boolean var J: JsonObject; begin exit(J.Contains('a')); end;"
        )]),
        Ty::Boolean
    );
    assert_eq!(
        ty_of(&[&cu(
            "procedure P(): Integer var T: Text; begin exit(T.IndexOf('a')); end;"
        )]),
        Ty::Integer
    );
}

#[test]
fn operators() {
    assert_eq!(
        ty_of(&[&cu("procedure P(): Boolean begin exit(1 < 2); end;")]),
        Ty::Boolean
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Decimal begin exit(1 + 1.5); end;")]),
        Ty::Decimal
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Text begin exit('a' + 'b'); end;")]),
        Ty::Text(None)
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Boolean begin exit(not true); end;")]),
        Ty::Boolean
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Boolean begin exit(1 in [1, 2..3]); end;")]),
        Ty::Boolean
    );
}

#[test]
fn implicit_rec_in_table_code() {
    let t =
        "table 50900 T { fields { field(1; Amount; Decimal) { } } procedure P(): Decimal begin exit(Amount); end; }";
    assert_eq!(ty_of(&[t]), Ty::Decimal);
    let t = "table 50900 T { fields { field(1; Amount; Decimal) { } } procedure P(): Decimal begin exit(Rec.Amount); end; }";
    assert_eq!(ty_of(&[t]), Ty::Decimal);
    let t = "table 50900 T { fields { field(1; A; Integer) { } } procedure P(): Integer begin exit(Count()); end; }";
    assert_eq!(ty_of(&[t]), Ty::Integer);
}

#[test]
fn enum_and_option_values() {
    let e = "enum 50900 \"ALT Status\" { value(0; Open) { } }";
    assert_eq!(
        ty_of(&[
            e,
            &cu("procedure P(): Enum \"ALT Status\" begin exit(Enum::\"ALT Status\"::Open); end;")
        ]),
        Ty::Enum("ALT Status".into())
    );
    assert_eq!(
        ty_of(&[
            e,
            &cu("procedure P(): Enum \"ALT Status\" begin exit(\"ALT Status\"::Open); end;")
        ]),
        Ty::Enum("ALT Status".into())
    );
    let src =
        cu("procedure P(): Boolean var R: Record \"ALT Universal\"; begin exit(R.Status = R.Status::Closed); end;");
    assert_eq!(ty_of(&[TABLE, &src]), Ty::Boolean);
}

#[test]
fn object_id_scope() {
    assert_eq!(
        ty_of(&[
            TABLE,
            &cu("procedure P(): Integer begin exit(Database::\"ALT Universal\"); end;")
        ]),
        Ty::Integer
    );
    assert_eq!(
        ty_of(&[&cu("procedure P(): Integer begin exit(Codeunit::C); end;")]),
        Ty::Integer
    );
}

#[test]
fn unresolved_name_member_and_call_are_diagnosed() {
    assert_eq!(
        diags(&[&cu("procedure P() begin Nope := 1; end;")]),
        vec![
            "AR1000 unresolved name `Nope`",
            "AL0118 The name 'Nope' does not exist in the current context."
        ]
    );
    assert_eq!(
        diags(&[
            TABLE,
            &cu("procedure P() var R: Record \"ALT Universal\"; begin R.Nope := 1; end;")
        ]),
        vec![
            "AR1002 no member `Nope` on Record \"ALT Universal\"; not known to the catalog (docs for runtime up to 30.0)",
            // And the compiler's own code for it (corpus must-not-compile 0060).
            "AL0132 'Record \"ALT Universal\"' does not contain a definition for 'Nope'"
        ]
    );
    assert_eq!(
        diags(&[&cu("procedure P() begin Format(); end;")]),
        vec!["AR1003 no overload of `Format` takes 0 argument(s)"]
    );
}

fn diags_for(bc: &str, files: &[&str]) -> Vec<String> {
    let w = ws(files);
    let m = crate::members::build(&w);
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    check(&w, &m, &Catalog::for_target(&target))
        .diagnostics
        .iter()
        .map(|d| format!("{} {}", d.code, d.message))
        .collect()
}

#[test]
fn a_member_from_a_newer_runtime_is_refused_with_al0666() {
    // Record.FullyQualifiedName is available from runtime 17.0 (BC 28); the text is the AL compiler's
    // (must-not-compile 0620-record-fullyqualifiedname-runtime-16.al:1).
    let src = cu("procedure P() var R: Record \"ALT Universal\"; T: Text; begin T := R.FullyQualifiedName(); end;");
    let on27 = diags_for("27.5", &[TABLE, &src]);
    assert_eq!(
        on27,
        vec![
            "AL0666 'FullyQualifiedName' is not available in runtime version '16.0'. The supported runtime versions are: '17.0' or greater."
        ]
    );
    assert_eq!(diags_for("28", &[TABLE, &src]), Vec::<String>::new());
}

fn diags_declared(bc: &str, runtime: &str, files: &[&str]) -> Vec<String> {
    let w = ws(files);
    let m = crate::members::build(&w);
    let mut target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    target.app_runtimes = vec![("a".into(), al_version::Runtime::parse(runtime).unwrap())];
    check(&w, &m, &Catalog::for_target(&target))
        .diagnostics
        .iter()
        .map(|d| format!("{} {}", d.code, d.message))
        .collect()
}

#[test]
fn an_app_declaring_an_older_runtime_than_the_target_gets_al0666_for_its_own_runtime() {
    // al-runner issue 5573: on BC 28 (runtime 17.0) an app that declares runtime 16.0 cannot call Codeunit.Run by name.
    let by_name = cu("procedure P() begin Codeunit.Run('Some Codeunit'); end;");
    assert_eq!(diags_for("28", &[&by_name]), Vec::<String>::new());
    assert_eq!(
        diags_declared("28", "16.0", &[&by_name]),
        vec![
            "AL0666 'Run' is not available in runtime version '16.0'. The supported runtime versions are: '17.0' or greater."
        ]
    );
    assert_eq!(diags_declared("28", "17.0", &[&by_name]), Vec::<String>::new());
}

#[test]
fn below_the_runtime_floor_the_al_compilers_table_decides() {
    // al-runner issue 5573: the AL compiler (30.0.42.60748) rejects NavApp.GetResourceAsText(Text, TextEncoding) below runtime 14.0
    // (catalog/alc-runtimes.txt). The sentence is the one must-not-compile 0620 pins; the versions part is alc's.
    let src =
        cu("procedure P() var T: Text; begin T := NavApp.GetResourceAsText('value.txt', TextEncoding::UTF8); end;");
    assert_eq!(
        diags_declared("28", "13.0", &[&src]),
        vec![
            "AL0666 'GetResourceAsText' is not available in runtime version '13.0'. The supported runtime versions are: '14.0' or greater."
        ]
    );
    assert_eq!(diags_declared("28", "14.0", &[&src]), Vec::<String>::new());
    // Message compiles at every runtime alc accepts.
    let msg = cu("procedure P() begin Message('x'); end;");
    assert_eq!(diags_declared("28", "1.0", &[&msg]), Vec::<String>::new());
    // Codeunit.Run by name is tagged 17.0: below the floor the table gives alc's text too.
    let by_name = cu("procedure P() begin Codeunit.Run('Some Codeunit'); end;");
    assert_eq!(
        diags_declared("28", "13.0", &[&by_name]),
        vec![
            "AL0666 'Run' is not available in runtime version '13.0'. The supported runtime versions are: '17.0' or greater."
        ]
    );
}

#[test]
fn below_the_runtime_floor_a_call_without_an_al0666_answer_is_refused_with_ar1007() {
    // Below runtime 4.0 an app cannot target OnPrem, so alc reports AL0296 (scope) for File.Exists, not AL0666.
    let src = cu("procedure P() var B: Boolean; begin B := File.Exists('x'); end;");
    let got = diags_declared("28", "3.0", &[&src]);
    assert!(
        got.len() == 1
            && got[0].starts_with("AR1007 `Exists` does not compile at runtime 3.0 with AL compiler 30.0.43.45776,"),
        "{got:?}"
    );
    assert_eq!(diags_declared("28", "4.0", &[&src]), Vec::<String>::new());
}

#[test]
fn a_method_removed_in_an_older_runtime_is_al0666_at_every_later_runtime() {
    // must-not-compile 0561-testpage-prev.al:1: `'Prev' is not available in runtime version '`; alc 30.0.42.60748:
    // "The supported runtime versions are: '3.0' until, but not including '13.0'."
    let src = "codeunit 50100 T { Subtype = Test; procedure P() var Pg: TestPage \"ALT Page\"; begin Pg.Prev(); end; }";
    let page = "page 50101 \"ALT Page\" { }";
    let want = |at: &str| {
        vec![format!(
            "AL0666 'Prev' is not available in runtime version '{at}'. The supported runtime versions are: '3.0' until, but not including '13.0'."
        )]
    };
    assert_eq!(diags_for("27", &[src, page]), want("16.0"));
    assert_eq!(diags_declared("28", "13.0", &[src, page]), want("13.0"));
    assert_eq!(diags_declared("28", "12.0", &[src, page]), Vec::<String>::new());
}

#[test]
fn an_overload_from_a_newer_runtime_is_refused_when_it_fits_better() {
    // Codeunit.Run(FullyQualifiedName: Text) is 17.0; Codeunit.Run(Number: Integer) is older.
    let by_name = cu("procedure P() begin Codeunit.Run('Some Codeunit'); end;");
    let on27 = diags_for("27", &[&by_name]);
    assert_eq!(on27.len(), 1, "{on27:?}");
    assert!(
        on27[0].starts_with("AL0666 'Run' is not available in runtime version '16.0'"),
        "{on27:?}"
    );
    assert_eq!(diags_for("28", &[&by_name]), Vec::<String>::new());
    // An integer id fits the older overload on every target.
    let by_id = cu("procedure P() begin Codeunit.Run(50100); end;");
    assert_eq!(diags_for("27", &[&by_id]), Vec::<String>::new());
    assert_eq!(diags_for("28", &[&by_id]), Vec::<String>::new());
}

#[test]
fn an_unknown_builtin_member_says_it_is_not_in_the_catalog() {
    let src = cu("procedure P() var J: JsonObject; begin J.Nope(); end;");
    let d = diags_for("27", &[&src]);
    // The AL compiler's own code comes with it (alcodes: AL0132).
    assert_eq!(d.len(), 2, "{d:?}");
    assert_eq!(d[1], "AL0132 'JsonObject' does not contain a definition for 'Nope'");
    assert!(d[0].starts_with("AR1002 no member `Nope` on JsonObject"), "{d:?}");
    assert!(
        d[0].contains("not known to the catalog") && d[0].contains("up to 30.0"),
        "{d:?}"
    );
}

#[test]
fn unknown_types_do_not_cascade() {
    // `Customer` is not in the workspace: AR0002 at load, nothing more here.
    let w = ws(&[&cu(
        "procedure P() var C: Record Customer; begin C.Name := 'x'; C.Foo(); end;",
    )]);
    let m = crate::members::build(&w);
    assert!(check(&w, &m, &Catalog::load()).diagnostics.is_empty());
}

#[test]
fn field_arguments_resolve_against_the_receiver_table() {
    let src = cu(
        "procedure P() var R: Record \"ALT Universal\"; begin R.SetRange(\"No.\", 'A'); R.CalcFields(Amount, Status); R.SetCurrentKey(Amount); R.TestField(\"No.\"); end;",
    );
    assert_eq!(diags(&[TABLE, &src]), Vec::<String>::new());
    let src = cu("procedure P(): Integer var R: Record \"ALT Universal\"; begin exit(R.FieldNo(Amount)); end;");
    assert_eq!(ty_of(&[TABLE, &src]), Ty::Integer);
}

#[test]
fn field_positions_do_not_capture_value_arguments() {
    // `Amount` here is the filter VALUE: it must resolve as a variable, so an
    // undeclared one is still an error.
    let src = cu("procedure P() var R: Record \"ALT Universal\"; begin R.SetRange(\"No.\", Nope); end;");
    assert_eq!(
        diags(&[TABLE, &src]),
        vec![
            "AR1000 unresolved name `Nope`",
            "AL0118 The name 'Nope' does not exist in the current context."
        ]
    );
}

const PAGES: &str = "page 50900 \"ALT List\" { SourceTable = \"ALT Universal\"; layout { area(Content) { field(\"No.\"; Rec.\"No.\") { } part(Lines; \"ALT Sub\") { } } } actions { area(Processing) { action(Go) { } } } }\npage 50901 \"ALT Sub\" { SourceTable = \"ALT Universal\"; layout { area(Content) { field(Amt; Rec.Amount) { } } } }";

#[test]
fn test_page_controls_parts_and_filter() {
    let src = cu(
        "procedure P() var TP: TestPage \"ALT List\"; begin TP.\"No.\".SetValue('x'); TP.Go.Invoke(); TP.Lines.Amt.SetValue(1); TP.Filter.SetFilter(Amount, '1'); end;",
    );
    assert_eq!(diags(&[TABLE, PAGES, &src]), Vec::<String>::new());
}

#[test]
fn field_arguments_on_an_unresolved_table_are_not_reported() {
    // `Date` is a platform table not in the workspace (AR0002 at load).
    let w = ws(&[&cu(
        "procedure P() var D: Record Date; begin D.SetRange(\"Period Type\", 1); end;",
    )]);
    let m = crate::members::build(&w);
    assert!(check(&w, &m, &Catalog::load()).diagnostics.is_empty());
}

#[test]
fn builtin_test_page_methods_win_over_controls_when_called() {
    let page = "page 50902 \"ALT Modal\" { layout { area(Content) { field(OK; X) { } } } }";
    let src = cu("procedure P() var TP: TestPage \"ALT Modal\"; begin TP.OK().Invoke(); end;");
    assert_eq!(diags(&[page, &src]), Vec::<String>::new());
}

#[test]
fn curr_field_no_in_table_code() {
    let t = "table 50900 T { fields { field(1; A; Integer) { trigger OnValidate() begin A := CurrFieldNo; end; } } }";
    assert_eq!(diags(&[t]), Vec::<String>::new());
}

#[test]
fn xmlport_text_elements_are_variables() {
    let x = "xmlport 50900 X { schema { textelement(Root) { textattribute(NoteAttr) { trigger OnBeforePassVariable() begin NoteAttr := UpperCase(NoteAttr); end; } } } }";
    assert_eq!(diags(&[x]), Vec::<String>::new());
}

#[test]
fn xmlport_bigtext_text_element_is_a_bigtext_variable() {
    // corpus:"LT XmlPort BigText": a text element with TextType = BigText is a BigText variable.
    let x = "xmlport 50901 X { schema { textelement(Root) { textelement(Big) { TextType = BigText; } } } trigger OnPreXmlPort() var N: Integer; begin Big.AddText('x'); N := Big.Length(); end; }";
    assert_eq!(diags(&[x]), Vec::<String>::new());
}

#[test]
fn page_extension_controls_are_test_page_members() {
    let ext =
        "pageextension 50903 E extends \"ALT List\" { layout { addlast(Content) { field(ExtCtl; Rec.Amount) { } } } }";
    let src = cu(
        "procedure P() var TP: TestPage \"ALT List\"; begin TP.ExtCtl.SetValue(1); TP.Lines.Filter.SetFilter(Amount, '1'); end;",
    );
    assert_eq!(diags(&[TABLE, PAGES, ext, &src]), Vec::<String>::new());
}

#[test]
fn unresolved_enum_type_before_scope_is_an_external_reference() {
    assert_eq!(
        diags(&[&cu(
            "procedure P() var X: Integer; begin X := \"Reservation From Stock\"::\" \"; end;"
        )]),
        vec!["AR0002 unresolved enum `Reservation From Stock`"]
    );
}

#[test]
fn namespace_qualified_object_after_scope() {
    let t = "namespace A.B;\ntable 50910 \"Ship\" { fields { field(1; Id; Integer) { } } }";
    assert_eq!(
        ty_of(&[
            t,
            &cu("procedure P(): Integer begin exit(Database::A.B.\"Ship\"); end;")
        ]),
        Ty::Integer
    );
    assert_eq!(
        diags(&[
            t,
            &cu("procedure P() var R: RecordRef; begin R.Open(Database::X.Y.\"Ship\"); end;")
        ]),
        vec!["AR0002 unresolved table `X.Y.Ship`"]
    );
}

#[test]
fn call_syntax_prefers_functions_over_fields_of_the_same_name() {
    let t = "table 50911 U { fields { field(1; UserSecurityId; Guid) { } } procedure P() begin UserSecurityId := UserSecurityId(); end; }";
    assert_eq!(diags(&[t]), Vec::<String>::new());
}

const REPORT: &str = "report 50920 \"ALT Rep\" { dataset { dataitem(Rows; \"ALT Universal\") { trigger OnAfterGetRecord() begin Amount := Amount + 1; end; } } }";

#[test]
fn data_item_triggers_see_the_data_item_record_unqualified() {
    assert_eq!(diags(&[TABLE, REPORT]), Vec::<String>::new());
}

#[test]
fn report_extensions_see_base_data_items() {
    let ext = "reportextension 50921 E extends \"ALT Rep\" { dataset { modify(Rows) { trigger OnAfterAfterGetRecord() begin Rows.Amount := Amount; end; } } }";
    assert_eq!(diags(&[TABLE, REPORT, ext]), Vec::<String>::new());
}

#[test]
fn test_request_page_data_item_is_a_filter_on_its_table() {
    let src = cu("procedure P(RP: TestRequestPage \"ALT Rep\") begin RP.Rows.SetFilter(Amount, '1'); end;");
    assert_eq!(diags(&[TABLE, REPORT, &src]), Vec::<String>::new());
}

#[test]
fn table_extension_of_an_external_table_still_has_rec() {
    let w = ws(&[
        "tableextension 50930 E extends Job { fields { field(50000; F; Integer) { trigger OnValidate() begin Rec.F := CurrFieldNo; end; } } }",
    ]);
    let m = crate::members::build(&w);
    assert!(check(&w, &m, &Catalog::load()).diagnostics.is_empty());
}

/// Resolution of `sub`, located inside the first occurrence of `context`.
fn res_in(files: &[&str], context: &str, sub: &str) -> Res {
    let (w, r) = run(files);
    let fi = w.files.len() - 1;
    let src = al_syntax::SyntaxNode::new_root(w.green(fi)).text().to_string();
    let start = src.find(context).unwrap_or_else(|| panic!("`{context}` not in source"))
        + context.find(sub).expect("sub in context");
    let key = (fi, start, start + sub.len());
    r.resolutions.get(&key).cloned().unwrap_or_else(|| {
        panic!(
            "no resolution for `{sub}`; have {:?}",
            r.resolutions.keys().filter(|k| k.0 == fi).collect::<Vec<_>>()
        )
    })
}

#[test]
fn resolutions_for_variables() {
    assert_eq!(
        res_in(
            &[&cu("var G: Integer; procedure P() var L: Integer; begin L := G; end;")],
            "L := G",
            "G"
        ),
        Res::Global("g".into())
    );
}

#[test]
fn resolutions_for_locals_and_params() {
    let src = cu("procedure P(A: Integer) var L: Integer; begin L := A; end;");
    assert_eq!(res_in(&[&src], "L := A", "L"), Res::Local("l".into()));
    assert_eq!(res_in(&[&src], "L := A", "A"), Res::Local("a".into()));
}

#[test]
fn resolutions_for_calls_pick_the_overload() {
    let r = res_in(
        &[&cu("procedure P() var T: Text; begin T := Format(1, 0, 2); end;")],
        "Format(1, 0, 2)",
        "Format(1, 0, 2)",
    );
    assert_eq!(r, Res::Builtin("System.Format#1".into()));
    let r = res_in(
        &[&cu(
            "procedure P() var T: Text; begin T := Format(1, 0, '<Integer>'); end;",
        )],
        "Format(1, 0, '<Integer>')",
        "Format(1, 0, '<Integer>')",
    );
    assert_eq!(r, Res::Builtin("System.Format#2".into()));
}

#[test]
fn resolutions_for_procedures() {
    let src = cu("procedure Q(): Integer begin end; procedure P() var I: Integer; begin I := Q(); end;");
    let Res::Proc { object, offset } = res_in(&[&src], "I := Q()", "Q()") else {
        panic!()
    };
    assert_eq!(object, 0);
    assert_eq!(offset, src.find("procedure Q").unwrap());
}

#[test]
fn resolutions_for_enum_and_option_values() {
    let e = "enum 50900 \"ALT Status\" { value(0; Open) { } value(5; Closed) { } }";
    let r = res_in(
        &[
            e,
            &cu("procedure P(): Enum \"ALT Status\" begin exit(\"ALT Status\"::Closed); end;"),
        ],
        "exit(\"ALT Status\"::Closed",
        "\"ALT Status\"::Closed",
    );
    assert!(matches!(r, Res::EnumValue { value: 5, .. }), "{r:?}");
    let src =
        cu("procedure P() var R: Record \"ALT Universal\"; B: Boolean; begin B := R.Status = R.Status::Closed; end;");
    assert_eq!(
        res_in(&[TABLE, &src], "= R.Status::Closed", "R.Status::Closed"),
        Res::OptionValue(1)
    );
}

#[test]
fn statements_are_walked() {
    assert_eq!(
        diags(&[&cu(
            "procedure P() var i: Integer; begin if X then; for i := 1 to Y do; case Z of 1: ; end; repeat until W; end;"
        )]),
        ["X", "Y", "Z", "W"]
            .iter()
            .flat_map(|n| {
                [
                    format!("AR1000 unresolved name `{n}`"),
                    format!("AL0118 The name '{n}' does not exist in the current context."),
                ]
            })
            .collect::<Vec<_>>()
    );
}

/// Parameter names the AL compiler rejects (30.0.42.60748-beta, the corpus CI's compiler; measured 2026-10-22 with one
/// probe file per word, `procedure P1(<word>: Integer)` and `procedure P1(var <word>: Integer)`): the first diagnostic
/// alc gives for each, at the name. A quoted name, and every other keyword (`local`, `if`, `fields`, ...), compiles.
#[test]
fn keywords_alc_rejects_as_parameter_names() {
    let one = |params: &str| diags(&[&cu(&format!("procedure P1({params}) begin end;"))]);
    for w in ["begin", "procedure", "trigger"] {
        assert_eq!(
            one(&format!("{w}: Integer")),
            vec!["AL0104 Syntax error, ')' expected"],
            "{w}"
        );
    }
    for w in [
        "end",
        "of",
        "true",
        "false",
        "event",
        "key",
        "area",
        "actions",
        "chartpart",
        "cuegroup",
        "extends",
        "fieldattribute",
        "fieldelement",
        "fieldgroups",
        "pageextension",
        "profileextension",
        "tableelement",
        "tableextension",
        "textattribute",
        "textelement",
    ] {
        assert_eq!(
            one(&format!("{w}: Integer")),
            vec![format!("AL0105 Syntax error, identifier expected; '{w}' is a keyword")],
            "{w}"
        );
    }
    // The word is named in lower case whatever its case in the source.
    assert_eq!(
        one("Key: Integer"),
        vec!["AL0105 Syntax error, identifier expected; 'key' is a keyword"]
    );
    let invalid =
        "AL0107 Syntax error, identifier expected. Provide a valid name (letters, digits, and underscores only).";
    for w in [
        "begin",
        "end",
        "of",
        "var",
        "procedure",
        "trigger",
        "true",
        "key",
        "textelement",
    ] {
        assert_eq!(one(&format!("var {w}: Integer")), vec![invalid], "var {w}");
    }
    // Accepted by alc: quoted names, `local`, and the other keywords.
    for params in [
        "\"key\": Integer; \"begin\": Integer",
        "local: Integer",
        "var local: Integer",
        "if: Integer",
        "exit: Integer",
        "fields: Integer",
        "layout: Integer",
        "keys: Integer",
        "var x: Integer; y: Integer",
    ] {
        assert_eq!(one(params), Vec::<String>::new(), "{params}");
    }
}

/// The full diagnostic lists alc gives (its recovery included) for the two shapes the must-not-compile corpus pins whole:
/// a file of two codeunits whose one procedure takes `<word>: Integer` and `var <word>: Integer` (cases 2016-2039), and a
/// variable declared `"If"` used unquoted (case 2040). Only the AL codes, sorted, as the corpus harness compares them.
#[test]
fn keyword_name_files_give_the_full_lists_alc_gives() {
    // Two of the shapes do not parse here (`var: Integer`, `If := 1`): the parse error stands, the AL codes come anyway.
    let al = |src: &str| {
        let w = ws(&[src]);
        let r = check(&w, &crate::members::build(&w), &Catalog::load());
        let mut v: Vec<String> = r
            .diagnostics
            .iter()
            .filter(|d| d.code.starts_with("AL"))
            .map(|d| format!("{} {}", d.code, d.message))
            .collect();
        v.sort();
        v
    };
    let pair = |w: &str| {
        format!(
            "codeunit 50000 \"A\"\n{{\n    procedure P1({w}: Integer)\n    begin\n    end;\n}}\n\ncodeunit 50001 \"B\"\n{{\n    procedure P2(var {w}: Integer)\n    begin\n    end;\n}}\n"
        )
    };
    let invalid =
        "AL0107 Syntax error, identifier expected. Provide a valid name (letters, digits, and underscores only).";
    let mut of = vec![
        "AL0105 Syntax error, identifier expected; 'of' is a keyword".to_string(),
        "AL0104 Syntax error, ':' expected".into(),
        invalid.into(),
        invalid.into(),
        "AL0104 Syntax error, ':' expected".into(),
        "AL0105 Syntax error, identifier expected; 'of' is a keyword".into(),
        "AL0104 Syntax error, ';' expected".into(),
    ];
    of.sort();
    assert_eq!(al(&pair("of")), of);
    assert_eq!(al(&pair("Of")), of, "the word is named in lower case");
    let mut var = vec![
        invalid.to_string(),
        invalid.into(),
        "AL0104 Syntax error, ':' expected".into(),
        "AL0105 Syntax error, identifier expected; 'var' is a keyword".into(),
        "AL0104 Syntax error, ';' expected".into(),
    ];
    var.sort();
    assert_eq!(al(&pair("var")), var);
    for (w, n) in [("begin", 15), ("procedure", 13), ("trigger", 15), ("textelement", 7)] {
        assert_eq!(al(&pair(w)).len(), n, "{w}");
    }
    let mut unquoted = vec![
        "AL0224 Expression expected. Provide a valid expression (variable, constant, calculation, or method call)."
            .to_string(),
        "AL0104 Syntax error, 'then' expected".into(),
    ];
    unquoted.sort();
    assert_eq!(
        al(
            "codeunit 50100 \"C\"\n{\n    procedure P()\n    var\n        \"If\": Integer;\n    begin\n        If := 1;\n    end;\n}\n"
        ),
        unquoted
    );
    // Another shape keeps the first diagnostic only: one codeunit, or a second statement.
    assert_eq!(
        al("codeunit 50000 \"A\" { procedure P1(of: Integer) begin end; }"),
        vec!["AL0105 Syntax error, identifier expected; 'of' is a keyword"]
    );
    assert_eq!(
        al("codeunit 50100 \"C\" { procedure P() var \"If\": Integer; begin If := 1; If := 2; end; }"),
        Vec::<String>::new()
    );
}

/// AL0398 for a Decimal constant where an Option ordinal is expected: a case label of an Option selector
/// (corpus tests/must-not-compile/cases/2008-case-option-decimal-label.al:1) and the `in` list of an Option
/// (2009-option-in-decimal-list.al:1-2). Comparing an Option with a Decimal compiles, and so does a Decimal
/// variable as a case label (corpus:"PR Option Integer Probe"/QsCompare, corpus:"PR Option Integer Probe"/QS_Case_OptionSelector_DecimalVariableLabel).
#[test]
fn al0398_decimal_constant_against_an_option() {
    let case = cu(
        "procedure P(): Boolean var O: Option None,Quantity,Amount; begin case O of 1.0: exit(true); end; exit(false); end;",
    );
    assert_eq!(
        diags(&[&case]),
        vec!["AL0398 Constant value '1.0' is outside of the valid ordinal range for this Option type"]
    );
    let list = cu("procedure P(): Boolean var O: Option None,Quantity,Amount; begin exit(O in [0.0, 1.5]); end;");
    assert_eq!(
        diags(&[&list]),
        vec![
            "AL0398 Constant value '0.0' is outside of the valid ordinal range for this Option type",
            "AL0398 Constant value '1.5' is outside of the valid ordinal range for this Option type",
        ]
    );
    let fine = cu(
        "procedure P(): Boolean var O: Option None,Quantity,Amount; D: Decimal; begin case O of D: exit(true); 1: exit(O = 1.5); end; exit(O < 1.0); end;",
    );
    assert_eq!(diags(&[&fine]), Vec::<String>::new());
}

// Language features by runtime (al-runner issue 5573): `al-builtins/catalog/alc-features.txt`, measured with the AL
// compiler. The sentence is the one the must-not-compile corpus pins; the name and the versions part are alc's.
const FT_TABLE: &str =
    "table 50900 \"FT T\" { fields { field(1; \"No.\"; Integer) { } } keys { key(PK; \"No.\") { } } }";

fn al0666(name: &str, at: &str, versions: &str) -> String {
    format!(
        "AL0666 '{name}' is not available in runtime version '{at}'. The supported runtime versions are: {versions}."
    )
}

#[test]
fn a_page_area_takes_no_obsolete_state_at_runtime_13_and_later() {
    // must-not-compile 0799-obsoletestate-on-page-areas.al:2 (16.1), 0778 (18.0).
    let page = "page 50901 \"FT P\" { PageType = Card; SourceTable = \"FT T\"; layout { area(Content) { ObsoleteState = Pending; field(F; Rec.\"No.\") { } } } actions { area(Processing) { ObsoleteTag = '1.0'; action(A) { } } } }";
    assert_eq!(
        diags_declared("29", "16.1", &[FT_TABLE, page]),
        vec![
            al0666("ObsoleteState", "16.1", "'4.0' until, but not including '13.0'"),
            al0666("ObsoleteTag", "16.1", "'4.3' until, but not including '13.0'"),
        ]
    );
    assert_eq!(diags_declared("29", "12.0", &[FT_TABLE, page]), Vec::<String>::new());
}

#[test]
fn importance_optional_is_refused_by_value() {
    // must-not-compile 1431-page-field-importance-optional.al:1: `'Optional' is not available in runtime version '`.
    let page = |imp: &str| {
        format!(
            "page 50901 \"FT P\" {{ PageType = Card; SourceTable = \"FT T\"; layout {{ area(Content) {{ field(F; Rec.\"No.\") {{ Importance = {imp}; }} }} }} }}"
        )
    };
    assert_eq!(
        diags_for("29", &[FT_TABLE, &page("Optional")]),
        vec![al0666("Optional", "18.0", "'1.0' until, but not including '3.0'")]
    );
    assert_eq!(diags_for("29", &[FT_TABLE, &page("Promoted")]), Vec::<String>::new());
}

#[test]
fn report_parts_need_runtime_18() {
    // must-not-compile 0800-report-defaultheaderfooterpart-bc27-28.al:1, 0803-layout-subtype-bc27-28.al:1.
    let report = "report 50902 \"FT R\" { DefaultRenderingLayout = L; DefaultHeaderFooterPart = HF; dataset { dataitem(D; \"FT T\") { column(No; \"No.\") { } } } rendering { layout(L) { Type = Word; LayoutFile = 'l.docx'; } layout(HF) { Type = Word; LayoutFile = 'hf.docx'; Subtype = HeaderFooter; } } }";
    assert_eq!(
        diags_declared("29", "17.1", &[FT_TABLE, report]),
        vec![
            al0666("DefaultHeaderFooterPart", "17.1", "'18.0' or greater"),
            al0666("Subtype", "17.1", "'18.0' or greater"),
        ]
    );
    assert_eq!(diags_for("29", &[FT_TABLE, report]), Vec::<String>::new());
}

#[test]
fn bc29_types_and_attributes_need_runtime_18() {
    // must-not-compile 0995-datasourcecontext-runtime-16.al:1, 0996-testhandlercontext-runtime-16.al:1,
    // 0997-requiredpending-runtime-16.al:1.
    let src = "codeunit 50903 \"FT C\" { [RequiredPending('x', '29.0')] procedure A() begin end; procedure B() var Ctx: DataSourceContext; begin end; }";
    assert_eq!(
        diags_declared("29", "16.0", &[src]),
        vec![
            al0666("RequiredPending", "16.0", "'18.0' or greater"),
            al0666("DataSourceContext", "16.0", "'18.0' or greater"),
        ]
    );
    assert_eq!(diags_for("29", &[src]), Vec::<String>::new());
}

#[test]
fn a_page_extension_cannot_modify_editable_of_a_part() {
    // must-not-compile 0684-pageext-modify-part-editable.al:1. Of a field it can (no row says otherwise).
    let part = "page 50904 \"FT LP\" { PageType = ListPart; SourceTable = \"FT T\"; layout { area(Content) { repeater(R) { field(No; Rec.\"No.\") { } } } } }";
    let card = "page 50905 \"FT P\" { PageType = Card; SourceTable = \"FT T\"; layout { area(Content) { field(No; Rec.\"No.\") { } part(Pt; \"FT LP\") { } } } }";
    let ext = |ctl: &str| {
        format!(
            "pageextension 50906 \"FT PE\" extends \"FT P\" {{ layout {{ modify({ctl}) {{ Editable = false; }} }} }}"
        )
    };
    assert_eq!(
        diags_for("29", &[FT_TABLE, part, card, &ext("Pt")]),
        vec![al0666(
            "Modifying Editable from Extensions",
            "18.0",
            "'1.0' until, but not including '10.1'"
        )]
    );
    assert_eq!(
        diags_for("29", &[FT_TABLE, part, card, &ext("No")]),
        Vec::<String>::new()
    );
}

// al-runner issue 5756: an xmlport whose request page states `SourceTable` has a `Rec` of that table in its triggers,
// procedures and request page (corpus:xmlport:"LT RS XP Rec", the ALCops example); without one, `Rec`
// does not exist (must-not-compile 2111: a request page without SourceTable; 2112: no request page).
#[test]
fn an_xmlport_request_page_source_table_gives_the_xmlport_a_rec() {
    let table = "table 50100 T { fields { field(1; Id; Guid) { } } keys { key(PK; Id) { } } }";
    let with = r#"xmlport 50101 X
{
    schema { textelement(Root) { } }
    requestpage
    {
        SourceTable = T;
        trigger OnOpenPage() begin Rec.Init(); end;
    }
    trigger OnPreXmlPort() begin Rec.Id := CreateGuid(); xRec := Rec; end;
    procedure P(): Guid begin exit(Rec.Id); end;
}"#;
    assert_eq!(diags(&[table, with]), Vec::<String>::new());
    for without in [
        "xmlport 50101 X { schema { textelement(Root) { } } requestpage { } trigger OnPreXmlPort() begin Rec.Init(); end; }",
        "xmlport 50101 X { schema { textelement(Root) { } } trigger OnPreXmlPort() begin Rec.Init(); end; }",
    ] {
        let d = diags(&[table, without]);
        assert!(
            d.iter().any(|m| m == "AR1000 unresolved name `Rec`"),
            "{without}: {d:?}"
        );
    }
}

#[test]
fn below_the_runtime_floor_a_call_compiles_when_its_overloads_are_the_floors() {
    // al-runner issue 6061: `TestField(OptionField, Rec.OptionField::Value)` picks the catalog's `(Any, Any)` line, which
    // no probe expresses. At runtime 15.0 every measured overload of TestField with two arguments compiles exactly as at
    // the floor, so alc binds the call as it does at the floor (the reporter's alc compiles it at 15.0).
    let table = "table 50100 \"Repro Table\" { fields { field(1; \"Entry No.\"; Integer) { } field(2; Status; Option) { OptionMembers = Open,Released,Closed; } } }";
    let src = cu("procedure P() var R: Record \"Repro Table\"; begin R.TestField(Status, R.Status::Released); end;");
    assert_eq!(diags_declared("28", "15.0", &[table, &src]), Vec::<String>::new());
    // Below 3.0 the Label and TextConst overloads are AL0196 at alc: the overload set is not the floor's.
    let got = diags_declared("28", "2.0", &[table, &src]);
    assert!(got.len() == 1 && got[0].starts_with("AR1007 `TestField`"), "{got:?}");
}

#[test]
fn a_local_procedure_of_a_table_does_not_hide_a_builtin_record_method_of_its_name() {
    // al-runner issue 6057: a `local procedure Get` of a table is not visible outside it, so `Rec.Get(Key)` from another
    // object is the built-in Record.Get (the reporter's alc compiles it). A local procedure with no built-in of its name
    // stays AL0161 (must-not-compile 0359-local-procedure-of-table-via-record.al:1).
    let table = "table 50100 \"Repro Table\" { fields { field(1; \"Code\"; Code[20]) { } field(2; Value; Text[100]) { } } keys { key(PK; \"Code\") { Clustered = true; } } local procedure Get(\"Key\": Text) Value: Text begin exit('local:' + \"Key\"); end; local procedure Secret() begin end; }";
    let src = cu("procedure P() var R: Record \"Repro Table\"; K: Code[20]; begin if not R.Get(K) then; end;");
    assert_eq!(diags(&[table, &src]), Vec::<String>::new());
    let secret = cu("procedure P() var R: Record \"Repro Table\"; begin R.Secret(); end;");
    assert_eq!(
        diags(&[table, &secret]),
        vec!["AL0161 'Secret()' is inaccessible due to its protection level"]
    );
}

#[test]
fn a_local_procedure_of_a_codeunit_does_not_hide_a_builtin_codeunit_method_of_its_name() {
    // al-runner issue 6057, the same for a codeunit variable: `C.Run()` from another object is the built-in
    // Codeunit.Run, not the codeunit's `local procedure Run`. Other local names stay AL0161 (must-not-compile 0356).
    let target = "codeunit 50101 Target { local procedure Run() begin end; local procedure Secret() begin end; }";
    let src = cu("procedure P() var C: Codeunit Target; begin C.Run(); end;");
    assert_eq!(diags(&[target, &src]), Vec::<String>::new());
    let secret = cu("procedure P() var C: Codeunit Target; begin C.Secret(); end;");
    assert_eq!(
        diags(&[target, &secret]),
        vec!["AL0161 'Secret()' is inaccessible due to its protection level"]
    );
}

/// codeunits/interfaces/ScOverloadRecordInterface.al:38-95: with a `var Record` and an `Interface`
/// overload, an enum or a codeunit that implements the interface takes the Interface one, a record the Record one.
#[test]
fn an_enum_or_codeunit_that_implements_the_interface_takes_the_interface_overload() {
    let i = "interface \"ALT I\" { procedure Name(): Text; }";
    let e = "enum 50901 \"ALT K\" implements \"ALT I\" { DefaultImplementation = \"ALT I\" = \"ALT Impl\"; value(0; Plain) { } }";
    let t = "table 50902 \"ALT Row\" { fields { field(1; Id; Integer) { } } }";
    let imp = "codeunit 50903 \"ALT Impl\" implements \"ALT I\" { procedure Name(): Text begin end; }";
    let src = cu(
        "procedure Get(var Rec: Record \"ALT Row\"; J: JsonObject): Text begin end; \
         local procedure Get(I: Interface \"ALT I\"; J: JsonObject): Text begin end; \
         procedure ByEnum(E: Enum \"ALT K\"; J: JsonObject): Text begin exit(Get(E, J)); end; \
         procedure ByCu(var C: Codeunit \"ALT Impl\"; J: JsonObject): Text begin exit(Get(C, J)); end; \
         procedure ByRec(var R: Record \"ALT Row\"; J: JsonObject): Text begin exit(Get(R, J)); end;",
    );
    let at = |call: &str| match res_in(&[i, e, t, imp, &src], call, call) {
        Res::Proc { offset, .. } => offset,
        other => panic!("{other:?}"),
    };
    let intf = src.find("local procedure Get").unwrap();
    let rec = src.find("procedure Get(var Rec").unwrap();
    assert_eq!(at("Get(E, J)"), intf);
    assert_eq!(at("Get(C, J)"), intf);
    assert_eq!(at("Get(R, J)"), rec);
}

// al-runner issue 8041: a Variant variable compared with an Integer literal by `=`, or with an enum value by `=` or `<>`, is
// AL0175 (corpus tests/must-not-compile/cases/0502-variant-comparison-operators.al:1-3). Other operators with a literal, and
// a Variant on the right of a literal, are not judged (main's result).
#[test]
fn a_variant_compared_with_an_integer_literal_or_an_enum_value() {
    let e = "enum 50996 K { value(0; Zero) { } value(1; One) { } }";
    let codes = |body: &str| -> Vec<String> {
        diags(&[e, &cu(&format!("procedure P() var V: Variant; begin {body} end;"))])
            .into_iter()
            .filter(|d| d.starts_with("AL"))
            .collect()
    };
    assert_eq!(
        codes("if V = 5 then;"),
        vec!["AL0175 Operator '=' cannot be applied to operands of type 'Variant' and 'Integer'"]
    );
    assert_eq!(codes("if V = K::One then;").len(), 1);
    assert_eq!(codes("if V <> K::One then;").len(), 1);
    assert_eq!(codes("if V <> 5 then;"), Vec::<String>::new());
    assert_eq!(codes("if V = 'a' then;"), Vec::<String>::new());
}

// al-runner issue 8082: the members of a RecordRef or a FieldRef subject of a `with` statement are names in its body, as
// Microsoft's AL compiler accepts them (the reporter's alc 17.0 run: warning AL0606 only). A name the type does not have
// stays unresolved.
#[test]
fn with_over_a_recordref_or_a_fieldref() {
    assert_eq!(
        diags(&[
            TABLE,
            &cu("procedure P(): Integer var RecRef: RecordRef; FRef: FieldRef; begin
                with RecRef do begin Open(Database::\"ALT Universal\"); FRef := Field(1); if FindFirst() then exit(1); Close(); end; end;")
        ]),
        Vec::<String>::new()
    );
    assert_eq!(
        diags(&[&cu(
            "procedure P(): Text var FRef: FieldRef; begin with FRef do exit(Name()); end;"
        )]),
        Vec::<String>::new()
    );
    assert_eq!(
        diags(&[&cu(
            "procedure P() var R: RecordRef; begin with R do NoSuchMember(); end;"
        )]),
        vec![
            "AR1000 unresolved name `NoSuchMember`",
            "AL0118 The name 'NoSuchMember' does not exist in the current context."
        ]
    );
}

/// Two apps, "a" and "b", each with one file at `path`.
fn two_apps_same_path(path: &str, text_a: &str, text_b: &str) -> Workspace {
    let app = |id: &str, text: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: vec![],
        files: vec![(path.into(), text.into())],
    };
    Workspace::load(vec![app("a", text_a), app("b", text_b)], &Default::default())
}

fn cloud() -> crate::alcodes::AppContext {
    crate::alcodes::AppContext {
        target: crate::alcodes::AppTarget::Cloud,
        runtime: None,
        app_json_keys: Vec::new(),
        bc_major: None,
    }
}

const SCOPED: &str = "codeunit 50100 \"Scoped A\"\n{\n    [Scope('OnPrem')]\n    procedure Foo()\n    begin\n    end;\n\n    procedure Run()\n    begin\n        Foo();\n    end;\n}\n";

#[test]
fn a_scope_error_at_the_same_position_of_two_apps_files_with_the_same_path_is_reported_for_each_app() {
    // Each app alone gets its AL0296 (must-not-compile 0981-scope-onprem-procedure-called-in-cloud-app.al:1); two apps
    // with the same path, offset and code are two errors.
    let w = two_apps_same_path(
        "src/Scoped.al",
        SCOPED,
        &SCOPED.replace("50100 \"Scoped A\"", "50200 \"Scoped B\""),
    );
    let m = crate::members::build(&w);
    let roots = Roots {
        app_contexts: vec![("a".into(), cloud()), ("b".into(), cloud())],
        ..Default::default()
    };
    let r = check_with(&w, &m, &Catalog::load(), roots);
    let apps: Vec<usize> = r
        .diagnostics
        .iter()
        .filter(|d| d.code == "AL0296")
        .map(|d| d.app)
        .collect();
    assert_eq!(apps, [0, 1], "{:?}", r.diagnostics);
}

const BROKEN_TESTS: &str = "codeunit 50101 \"Tests A\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure Broken()\n    begin\n        Missing();\n    end;\n}\n";

#[test]
fn a_left_out_test_codeunit_keeps_its_error_at_the_position_of_a_selected_ones_error_in_another_app() {
    // App b's test codeunit is left out of the selection; its error has the path, offset and code of the error of the
    // selected codeunit of app a, and is still an error of its own.
    let w = two_apps_same_path(
        "src/Tests.al",
        BROKEN_TESTS,
        &BROKEN_TESTS.replace("50101 \"Tests A\"", "50201 \"Tests B\""),
    );
    let m = crate::members::build(&w);
    let roots = Roots {
        only_tests: Some(vec![(0, 50101)]),
        ..Default::default()
    };
    let r = check_with(&w, &m, &Catalog::load(), roots);
    let apps: Vec<usize> = r
        .diagnostics
        .iter()
        .filter(|d| d.code == "AL0118")
        .map(|d| d.app)
        .collect();
    assert_eq!(apps, [0, 1], "{:?}", r.diagnostics);
}

/// The AL0122 checks of must-not-compile 3214 and 3215 bind only the pinned name: `Caption`, in a page (3214:4-17), with
/// a procedure that carries no access modifier (3215:16), or a name no builtin has. A name a builtin shares, or a
/// procedure with an access modifier, is not measured and keeps main's answer: no error (al-runner PR 9524 review).
#[test]
fn own_call_result_checks_skip_builtin_names_and_access_modifiers() {
    let caller = |page: &str, s: &str| {
        format!("codeunit 50110 K {{ procedure R() var P: Page \"{page}\"; S: Text; B: Boolean; begin {s} end; }}")
    };
    let protected = "page 50100 \"Prot\" { PageType = Card; protected procedure Caption() begin end; }";
    let editable = "page 50101 \"Edit\" { PageType = Card; procedure Editable() begin end; }";
    let user_id = "codeunit 50102 U { procedure UserId(): Integer begin exit(5); end; \
                   procedure Read(): Text var S: Text; begin S := UserId(); exit(S); end; }";
    let codeunit_caption = "codeunit 50103 V { procedure Caption(): Integer begin exit(5); end; \
                            procedure Read(): Text var S: Text; begin S := Caption(); exit(S); end; }";
    for files in [
        vec![protected.to_string(), caller("Prot", "S := P.Caption();")],
        vec![editable.to_string(), caller("Edit", "B := P.Editable();")],
        vec![user_id.to_string()],
        vec![codeunit_caption.to_string()],
    ] {
        let refs: Vec<&str> = files.iter().map(String::as_str).collect();
        let al0122: Vec<String> = diags(&refs).into_iter().filter(|d| d.starts_with("AL0122")).collect();
        assert!(al0122.is_empty(), "{files:?}\n{al0122:?}");
    }
}

/// The 3214 check fires only in code with no implicit Rec: a page with no SourceTable, a codeunit with no TableNo, outside
/// a `with`. Where a table procedure of the same name is in scope (the OnRun or another procedure of a TableNo codeunit, a
/// SourceTable page, for `Caption` too, a report data item, a `with` record) nobody measured which one BC binds: main's
/// answer, no error (al-runner PR 9524 review round 2).
#[test]
fn own_call_result_check_skips_code_with_an_implicit_rec() {
    let table = |name: &str| {
        format!(
            "table 50300 \"R Row\" {{ fields {{ field(1; No; Code[20]) {{ }} }} procedure {name}(): Text begin exit('T'); end; }}"
        )
    };
    let own = |name: &str| format!("procedure {name}(): Integer begin exit(5); end;");
    let read = |name: &str| {
        format!(
            "procedure Read(): Text var S: Text; begin S := {name}(); exit(S); end; {}",
            own(name)
        )
    };
    let tableno = "codeunit 50301 C { TableNo = \"R Row\";";
    let srctable = "page 50301 P { PageType = Card; SourceTable = \"R Row\";";
    let cases = [
        (
            "Zqxwv",
            format!(
                "{tableno} trigger OnRun() var S: Text; begin S := Zqxwv(); end; {} }}",
                own("Zqxwv")
            ),
        ),
        (
            "Zqxwv",
            format!("{tableno} trigger OnRun() begin end; {} }}", read("Zqxwv")),
        ),
        ("Zqxwv", format!("{srctable} {} }}", read("Zqxwv"))),
        ("Caption", format!("{srctable} {} }}", read("Caption"))),
        (
            "Zqxwv",
            format!(
                "report 50301 Q {{ dataset {{ dataitem(D; \"R Row\") {{ trigger OnAfterGetRecord() var S: Text; \
                 begin S := Zqxwv(); end; }} }} {} }}",
                own("Zqxwv")
            ),
        ),
        (
            "Zqxwv",
            format!(
                "page 50301 P {{ PageType = Card; trigger OnOpenPage() var R: Record \"R Row\"; S: Text; \
                 begin with R do S := Zqxwv(); end; {} }}",
                own("Zqxwv")
            ),
        ),
    ];
    for (name, src) in cases {
        let t = table(name);
        let al0122: Vec<String> = diags(&[&t, &src])
            .into_iter()
            .filter(|d| d.starts_with("AL0122"))
            .collect();
        assert!(al0122.is_empty(), "{src}\n{al0122:?}");
    }
}

/// A name no builtin has, in a page with no SourceTable or a codeunit with no TableNo, binds only the own procedure: the
/// 3214 and 3215 type rules hold for it.
#[test]
fn own_call_result_checks_judge_a_name_no_builtin_has() {
    let page = "page 50100 \"Own\" { PageType = Card; procedure ZzNothing() begin end; \
                procedure ZzNumber(): Integer begin exit(5); end; \
                trigger OnOpenPage() var S: Text; begin S := ZzNumber(); end; }";
    let caller = "codeunit 50110 K { procedure R() var P: Page \"Own\"; S: Text; begin S := P.ZzNothing(); end; \
                  procedure ZzCount(): Integer begin exit(5); end; procedure T() var S: Text; begin S := ZzCount(); end; }";
    let al0122: Vec<String> = diags(&[page, caller])
        .into_iter()
        .filter(|d| d.starts_with("AL0122"))
        .collect();
    assert_eq!(
        al0122,
        [
            "AL0122 Cannot implicitly convert type 'Integer' to 'Text'",
            "AL0122 Cannot implicitly convert type 'None' to 'Text'",
            "AL0122 Cannot implicitly convert type 'Integer' to 'Text'"
        ]
    );
}

/// The 3210 check (AL0129) requires every visible candidate of the bare `Caption` to be the page's own procedure. In a
/// SourceTable page whose table also declares a `Caption` procedure (`Caption(NewCaption: Text)` would make `Caption :=
/// 'X'` a call) nobody measured the binding: no AL0129, main's answer (al-runner PR 9524 review round 2).
#[test]
fn own_text_caption_assignment_check_skips_a_source_table_page() {
    for table_proc in [
        "procedure Caption(): Text begin exit('T'); end;",
        "procedure Caption(NewCaption: Text) begin end;",
    ] {
        let table = format!("table 50300 \"R Row\" {{ fields {{ field(1; No; Code[20]) {{ }} }} {table_proc} }}");
        let page = "page 50301 P { PageType = Card; SourceTable = \"R Row\"; trigger OnOpenPage() begin Caption := 'X'; end; \
                    procedure Caption(): Text begin exit('Own'); end; }";
        let al0129: Vec<String> = diags(&[&table, page])
            .into_iter()
            .filter(|d| d.starts_with("AL0129"))
            .collect();
        assert!(al0129.is_empty(), "{table_proc}\n{al0129:?}");
    }
}

/// A dependency's code is not judged: the 3210 shape (AL0129) in a dependency page the app calls gets no error, as the
/// sibling checks of a dependency get none.
#[test]
fn a_dependency_page_assigning_its_own_text_caption_gets_no_al0129() {
    let app = |id: &str, deps: Vec<String>, src: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps,
        files: vec![(format!("{id}.al"), src.to_string())],
    };
    let w = Workspace::load_apps(
        vec![
            app(
                "dep",
                vec![],
                "page 50100 \"Dep\" { PageType = Card; Caption = 'Static'; \
                 trigger OnOpenPage() begin Caption := 'X'; end; \
                 procedure Caption(): Text begin exit('Own'); end; \
                 procedure Show() begin Caption := 'Y'; end; }",
            ),
            app(
                "a",
                vec!["dep".into()],
                "codeunit 50110 K { procedure R() var P: Page \"Dep\"; begin P.Show(); P.Run(); end; }",
            ),
        ],
        vec![
            crate::workspace::AppKind::Dependency,
            crate::workspace::AppKind::default(),
        ],
        &Default::default(),
    );
    let m = crate::members::build(&w);
    let r = check(&w, &m, &Catalog::load());
    assert!(r.diagnostics.iter().all(|d| d.code != "AL0129"), "{:?}", r.diagnostics);
}

#[test]
fn a_dependency_app_sees_every_overload_whatever_the_target_runtime() {
    // alc compiled a dependency at its own runtime, so the tested apps' runtime gates nothing in it (al-runner issue
    // 10437: Microsoft's Test Runner calls the runtime 30.0 ModifyAll while the tested apps declare 18.0).
    // A newer overload that fits better (Run), a member that is only newer (FullyQualifiedName) and a newer data type.
    let dep = "codeunit 50190 D { procedure P() var R: Record \"ALT Universal\"; X: DataSourceContext; T: Text; \
               begin Codeunit.Run('E'); T := R.FullyQualifiedName(); \
               R.ModifyAll(\"No.\", 'a', Amount, 0); end; }\
               codeunit 50191 E { }";
    let app = |id: &str, deps: Vec<String>, files: Vec<&str>| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps,
        files: files
            .into_iter()
            .enumerate()
            .map(|(i, s)| (format!("{id}{i}.al"), s.to_string()))
            .collect(),
    };
    let tested = cu("procedure P() var D: Codeunit D; begin Codeunit.Run('E'); D.P(); end;");
    let w = Workspace::load_apps(
        vec![
            app("dep", vec![], vec![TABLE, dep]),
            app("a", vec!["dep".into()], vec![&tested]),
        ],
        vec![
            crate::workspace::AppKind::Dependency,
            crate::workspace::AppKind::default(),
        ],
        &Default::default(),
    );
    let m = crate::members::build(&w);
    // A BC 30 build whose tested apps declare 16.0: the dependency, which declares none, has the overloads up to 30.0.
    let mut target = al_version::Target::for_bc(al_version::BcVersion::parse("30").unwrap());
    target.runtime = al_version::Runtime::parse("16.0").unwrap();
    let r = check(&w, &m, &Catalog::for_target(&target));
    let got: Vec<String> = r
        .diagnostics
        .iter()
        .map(|d| format!("{} {}", d.code, d.message))
        .collect();
    assert_eq!(
        got,
        vec![
            "AL0666 'Run' is not available in runtime version '16.0'. The supported runtime versions are: '17.0' or greater."
        ],
        "only the tested app's own call"
    );
}

// Page.Run, Page.RunModal and Report.Run with a RecordRef in the place of the record do not compile (al-runner issue
// 9280): must-not-compile 1634-page-run-recordref.al:1-3 (runtime 17.1 and 18.0) and 1633-page-run-recordref-bc27.al:1-3
// (runtime 16.1).
const RECREF_RUN_OBJECTS: &str = "table 50910 \"RR Row\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } } \
     page 50910 \"RR List\" { PageType = List; SourceTable = \"RR Row\"; layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } } } \
     report 50910 \"RR Report\" { ProcessingOnly = true; dataset { dataitem(Row; \"RR Row\") { } } }";

fn recref_run_calls(var: &str, arg: &str) -> String {
    cu(&format!(
        "procedure P() var RecRef: RecordRef; {var} begin RecRef.Open(Database::\"RR Row\"); \
         Page.Run(Page::\"RR List\", {arg}); Page.RunModal(Page::\"RR List\", {arg}); \
         Report.Run(Report::\"RR Report\", false, false, {arg}); end;"
    ))
}

#[test]
fn a_recordref_as_the_record_of_page_run_is_al0133_from_runtime_17() {
    let src = recref_run_calls("", "RecRef");
    let want = vec![
        "AL0133 Argument 2: cannot convert from 'RecordRef' to 'Table'",
        "AL0133 Argument 2: cannot convert from 'RecordRef' to 'Table'",
        "AL0133 Argument 4: cannot convert from 'RecordRef' to 'var Table'",
    ];
    assert_eq!(diags_for("28", &[RECREF_RUN_OBJECTS, &src]), want);
    assert_eq!(diags_for("29", &[RECREF_RUN_OBJECTS, &src]), want);
    assert_eq!(diags_declared("29", "17.0", &[RECREF_RUN_OBJECTS, &src]), want);
}

#[test]
fn a_recordref_as_the_record_of_page_run_is_al0666_at_runtime_16() {
    let src = recref_run_calls("", "RecRef");
    let want = |at: &str| {
        ["Run", "RunModal", "Run"]
            .map(|m| {
                format!(
                    "AL0666 '{m}' is not available in runtime version '{at}'. The supported runtime versions are: '17.0' or greater."
                )
            })
            .to_vec()
    };
    assert_eq!(diags_declared("29", "16.1", &[RECREF_RUN_OBJECTS, &src]), want("16.1"));
}

#[test]
fn a_recordref_as_the_record_of_page_run_below_runtime_16_1_compiles_as_before() {
    // The cases run at 16.1, 17.0 and 18.0 only; below 16.1 the AL compilers disagree (AL 16 gives AL0133, AL 17 and 18
    // AL0666, corpus pull request 1645), so nothing is judged.
    let src = cu("procedure P() var RecRef: RecordRef; begin Page.Run(Page::\"RR List\", RecRef); end;");
    for at in ["16.0", "15.0", "4.1", "4.0"] {
        assert_eq!(
            diags_declared("29", at, &[RECREF_RUN_OBJECTS, &src]),
            Vec::<String>::new(),
            "{at}"
        );
    }
}

#[test]
fn a_recordref_record_of_page_run_is_reported_where_the_al_compiler_reports_it() {
    // al-runner issue 9280: AL0133 at the argument (column 43 of `Page.Run(Page::"Repro Item Card", RecRef)`), AL0666 at
    // the call (column 9).
    let src = cu("procedure P() var RecRef: RecordRef; begin Page.Run(Page::\"RR List\", RecRef); end;");
    let at = |runtime: &str| {
        let w = ws(&[RECREF_RUN_OBJECTS, &src]);
        let m = crate::members::build(&w);
        let mut target = al_version::Target::for_bc(al_version::BcVersion::parse("29").unwrap());
        target.app_runtimes = vec![("a".into(), al_version::Runtime::parse(runtime).unwrap())];
        let r = check(&w, &m, &Catalog::for_target(&target));
        assert_eq!(r.diagnostics.len(), 1, "{:?}", r.diagnostics);
        src[r.diagnostics[0].offset..].to_string()
    };
    assert!(at("18.0").starts_with("RecRef); end;"), "{}", at("18.0"));
    assert!(at("16.1").starts_with("Page.Run("), "{}", at("16.1"));
}

#[test]
fn a_variant_that_holds_a_recordref_as_the_record_of_page_run_compiles() {
    // al-runner issue 9280: the Variant form compiles at every runtime and runs on BC (tests/al-language/pages/lt-ce-page-run/
    // corpus:"LT CE Page Run Tests").
    let src = recref_run_calls("V: Variant;", "V");
    for runtime in ["16.0", "16.1", "17.0", "18.0"] {
        assert_eq!(
            diags_declared("29", runtime, &[RECREF_RUN_OBJECTS, &src]),
            Vec::<String>::new(),
            "{runtime}"
        );
    }
}

// An Integer += or -= the Value() of a FieldRef does not compile: the value is typed Joker (al-runner issue 9283).
fn fieldref_value_into_integer(stmt: &str) -> String {
    cu(&format!(
        "procedure P() var RecRef: RecordRef; FR: FieldRef; I: Integer; begin RecRef.Open(50900); FR := RecRef.Field(2); {stmt} end;"
    ))
}

#[test]
fn an_integer_plus_or_minus_assigned_a_fieldref_value_is_al0175() {
    for op in ["+=", "-="] {
        let src = fieldref_value_into_integer(&format!("I {op} FR.Value();"));
        let want = format!("AL0175 Operator '{op}' cannot be applied to operands of type 'Integer' and 'Joker'");
        for runtime in ["16.0", "18.0"] {
            assert_eq!(
                diags_declared("29", runtime, &[TABLE, &src]),
                vec![want.clone()],
                "{op} at {runtime}"
            );
        }
        // At the statement (al-runner issue 9283: column 9 of `        I += FR.Value();`).
        let w = ws(&[TABLE, &src]);
        let m = crate::members::build(&w);
        let r = check(&w, &m, &Catalog::load());
        assert_eq!(r.diagnostics.len(), 1, "{:?}", r.diagnostics);
        assert!(src[r.diagnostics[0].offset..].starts_with(&format!("I {op} FR.Value()")));
    }
}

#[test]
fn an_integer_assigned_a_fieldref_value_compiles() {
    // al-runner issue 9283: `I := FR.Value()` compiles.
    let src = fieldref_value_into_integer("I := FR.Value();");
    assert_eq!(diags_declared("29", "18.0", &[TABLE, &src]), Vec::<String>::new());
}

// The other forms the AL compilers of BC 27, 28 and 29 reject (corpus pull request 1645, must-not-compile 3850-3868).
const RECREF_RUN_MORE_OBJECTS: &str = "xmlport 50910 \"RR Port\" { schema { textelement(Root) { tableelement(Row; \"RR Row\") { fieldelement(Id; Row.Id) { } } } } }";

#[test]
fn a_recordref_parameter_var_parameter_or_global_as_the_record_of_page_run_is_al0133() {
    // must-not-compile 3862-3864.
    let three = "Page.Run(Page::\"RR List\", RecRef); Page.RunModal(Page::\"RR List\", RecRef); \
         Report.Run(Report::\"RR Report\", false, false, RecRef);";
    let want = vec![
        "AL0133 Argument 2: cannot convert from 'RecordRef' to 'Table'",
        "AL0133 Argument 2: cannot convert from 'RecordRef' to 'Table'",
        "AL0133 Argument 4: cannot convert from 'RecordRef' to 'var Table'",
    ];
    for src in [
        cu(&format!("procedure P(RecRef: RecordRef) begin {three} end;")),
        cu(&format!("procedure P(var RecRef: RecordRef) begin {three} end;")),
        cu(&format!("var RecRef: RecordRef; procedure P() begin {three} end;")),
    ] {
        assert_eq!(diags_for("29", &[RECREF_RUN_OBJECTS, &src]), want, "{src}");
    }
}

#[test]
fn a_recordref_as_the_record_of_the_other_run_calls_is_al0133_from_runtime_17() {
    // must-not-compile 3865-3868: Page.Run with a field number, Report.RunModal, Xmlport.Run and Codeunit.Run.
    let cases = [
        (
            "Page.Run(Page::\"RR List\", RecRef, 1);",
            "Argument 2: cannot convert from 'RecordRef' to 'Table'",
        ),
        (
            "Report.RunModal(Report::\"RR Report\", false, false, RecRef);",
            "Argument 4: cannot convert from 'RecordRef' to 'var Table'",
        ),
        (
            "Xmlport.Run(Xmlport::\"RR Port\", false, false, RecRef);",
            "Argument 4: cannot convert from 'RecordRef' to 'var Table'",
        ),
        (
            "Codeunit.Run(Codeunit::C, RecRef);",
            "Argument 2: cannot convert from 'RecordRef' to 'var Table'",
        ),
    ];
    for (call, text) in cases {
        let src = cu(&format!("procedure P() var RecRef: RecordRef; begin {call} end;"));
        let files = [RECREF_RUN_OBJECTS, RECREF_RUN_MORE_OBJECTS, &src];
        assert_eq!(diags_for("29", &files), vec![format!("AL0133 {text}")], "{call}");
        assert_eq!(diags_for("28", &files), vec![format!("AL0133 {text}")], "{call}");
        // Below runtime 17.0 the AL compilers give AL0666 for all but Xmlport.Run, which has no overload by name and
        // gives AL0133 at 16.1 (3867); the others compile as before, and nothing is judged below 16.1.
        let at_16_1 = diags_declared("29", "16.1", &files);
        if call.starts_with("Xmlport") {
            assert_eq!(at_16_1, vec![format!("AL0133 {text}")], "{call}");
        } else {
            assert_eq!(at_16_1, Vec::<String>::new(), "{call}");
        }
        assert_eq!(diags_declared("29", "16.0", &files), Vec::<String>::new(), "{call}");
        // 3865-3868 pin a local RecordRef only: a parameter compiles as before.
        let par = cu(&format!("procedure P(RecRef: RecordRef) begin {call} end;"));
        assert_eq!(
            diags_for("29", &[RECREF_RUN_OBJECTS, RECREF_RUN_MORE_OBJECTS, &par]),
            Vec::<String>::new(),
            "{call}"
        );
    }
}

fn joker_compound(decl: &str, globals: &str, stmt: &str) -> String {
    cu(&format!(
        "{globals}procedure P({decl}) var RecRef: RecordRef; FR: FieldRef; FieldRefs: array[2] of FieldRef; \
         I: Integer; D: Decimal; B: BigInteger; T: Text; begin RecRef.Open(50900); FR := RecRef.Field(2); \
         FieldRefs[1] := FR; {stmt} end;"
    ))
}

#[test]
fn every_compound_assignment_of_a_fieldref_value_is_al0175() {
    // must-not-compile 3850-3861: the left forms, the right forms and the contrasts.
    let cases = [
        ("Par: Integer", "", "Par += FR.Value();", "+=", "Integer"),
        ("var Par: Integer", "", "Par += FR.Value();", "+=", "Integer"),
        ("", "var G: Integer; ", "G += FR.Value();", "+=", "Integer"),
        ("", "", "I += RecRef.Field(2).Value();", "+=", "Integer"),
        ("", "", "I += FieldRefs[1].Value();", "+=", "Integer"),
        ("ParFR: FieldRef", "", "I += ParFR.Value();", "+=", "Integer"),
        ("", "", "D += FR.Value();", "+=", "Decimal"),
        ("", "", "B += FR.Value();", "+=", "BigInteger"),
        ("", "", "T += FR.Value();", "+=", "Text"),
        ("", "", "I += FR.Value;", "+=", "Integer"),
        ("", "", "I *= FR.Value();", "*=", "Integer"),
        ("", "", "I /= FR.Value();", "/=", "Integer"),
    ];
    for (decl, globals, stmt, op, left) in cases {
        let src = joker_compound(decl, globals, stmt);
        assert_eq!(
            diags_for("29", &[TABLE, &src]),
            vec![format!(
                "AL0175 Operator '{op}' cannot be applied to operands of type '{left}' and 'Joker'"
            )],
            "{stmt}"
        );
    }
}

#[test]
fn a_compound_assignment_of_a_fieldref_value_through_the_other_measured_receivers_is_al0175() {
    // must-not-compile 3869-3873 on corpus pull request 1645: RecRef.FieldIndex(1), KeyRef.FieldIndex(1), a procedure
    // that returns a FieldRef, a global FieldRef, and a named return value on the left.
    let want = vec!["AL0175 Operator '+=' cannot be applied to operands of type 'Integer' and 'Joker'".to_string()];
    let body = "RecRef.Open(50900); FR := RecRef.Field(2); KeyRef := RecRef.KeyIndex(1);";
    for (globals, sig, stmt) in [
        ("", "", "I += RecRef.FieldIndex(1).Value();"),
        ("", "", "I += KeyRef.FieldIndex(1).Value();"),
        ("", "", "I += GetFR().Value();"),
        ("var GFR: FieldRef; ", "", "GFR := RecRef.Field(2); I += GFR.Value();"),
        ("", " Result: Integer", "Result += FR.Value();"),
    ] {
        let src = cu(&format!(
            "{globals}procedure P(){sig} var RecRef: RecordRef; KeyRef: KeyRef; FR: FieldRef; I: Integer; begin {body} {stmt} end; \
             local procedure GetFR(): FieldRef var R: RecordRef; begin R.Open(50900); exit(R.Field(2)); end;"
        ));
        assert_eq!(diags_for("29", &[TABLE, &src]), want, "{stmt}");
    }
}

#[test]
fn a_compound_assignment_of_a_fieldref_value_in_an_unmeasured_form_compiles() {
    // Not measured, so not judged: other operators on Decimal and BigInteger, a Text or Code with a length, a field on
    // the left, and `RecRef.Field(<name>)` as the receiver. They compile as on main.
    for (decl, stmt) in [
        ("D: Decimal;", "D -= FR.Value();"),
        ("B: BigInteger;", "B *= FR.Value();"),
        ("T: Text[50];", "T += FR.Value();"),
        ("C: Code[20];", "C += FR.Value();"),
        ("I: Integer;", "I += RecRef.Field('Amount').Value();"),
        // Two facts that differ from the base shape (3834) at once: not pinned.
        (
            "D: Decimal; FieldRefs: array[2] of FieldRef;",
            "FieldRefs[1] := FR; D += FieldRefs[1].Value();",
        ),
        ("I: Integer;", "I -= FR.Value;"),
        ("B: BigInteger;", "B += RecRef.FieldIndex(1).Value();"),
    ] {
        let src = cu(&format!(
            "procedure P() var RecRef: RecordRef; FR: FieldRef; {decl} begin RecRef.Open(50900); FR := RecRef.Field(2); {stmt} end;"
        ));
        assert_eq!(diags_for("29", &[TABLE, &src]), Vec::<String>::new(), "{stmt}");
    }
    // A field of the table on the left, in a procedure of the table.
    let table = "table 50901 \"ALT Counter\" { fields { field(1; Id; Integer) { } field(2; Qty; Integer) { } } \
         procedure P() var RecRef: RecordRef; FR: FieldRef; begin RecRef.Open(50901); FR := RecRef.Field(2); Qty += FR.Value(); end; }";
    assert_eq!(diags_for("29", &[table]), Vec::<String>::new());
}

#[test]
fn a_field_left_that_shadows_a_same_named_global_compiles() {
    // The left name resolves to a field, not to the global `Qty`: a field on the left is not judged. In a page the source
    // table's field wins over the global (corpus:"LT Y71 Value Conversions"/ReportDataItem_FieldNamedLikeGlobal, corpus:"LT Y71 Value Conversions"/TableProcedure_FieldNamedLikeGlobal, corpus:"LT Y71 Value Conversions"/Page_FieldNamedLikeGlobal).
    let table = "table 50901 \"ALT Counter\" { fields { field(1; Id; Integer) { } field(2; Qty; Integer) { } } }";
    let page = "page 50901 \"ALT Counter Card\" { SourceTable = \"ALT Counter\"; var Qty: Integer; \
         procedure P() var RecRef: RecordRef; FR: FieldRef; begin RecRef.Open(50901); FR := RecRef.Field(2); Qty += FR.Value(); end; }";
    assert_eq!(diags_for("29", &[table, page]), Vec::<String>::new());
    // A field supplied by `with`, a global of the same name in the codeunit.
    let with = cu(
        "var Qty: Integer; procedure P() var Counter: Record \"ALT Counter\"; RecRef: RecordRef; FR: FieldRef; \
         begin RecRef.Open(50901); FR := RecRef.Field(2); with Counter do Qty += FR.Value(); end;",
    );
    assert_eq!(diags_for("29", &[table, &with]), Vec::<String>::new());
}

#[test]
fn a_named_or_var_fieldref_receiver_and_a_named_recordref_record_are_rejected() {
    // must-not-compile 3874-3876 on corpus pull request 1645: the Value() of a named FieldRef return value and of a var
    // FieldRef parameter, and a named RecordRef return value as the record of the three pinned calls.
    let joker = vec!["AL0175 Operator '+=' cannot be applied to operands of type 'Integer' and 'Joker'".to_string()];
    let named = cu(
        "procedure FieldOf() FldRef: FieldRef var RecRef: RecordRef; I: Integer; begin RecRef.Open(50900); \
         FldRef := RecRef.Field(2); I += FldRef.Value(); end;",
    );
    assert_eq!(diags_for("29", &[TABLE, &named]), joker);
    let var_param = cu("procedure P(var FR: FieldRef) var I: Integer; begin I += FR.Value(); end;");
    assert_eq!(diags_for("29", &[TABLE, &var_param]), joker);
    let record = cu(
        "procedure P() RR: RecordRef begin RR.Open(Database::\"RR Row\"); Page.Run(Page::\"RR List\", RR); \
         Page.RunModal(Page::\"RR List\", RR); Report.Run(Report::\"RR Report\", false, false, RR); end;",
    );
    assert_eq!(
        diags_for("29", &[RECREF_RUN_OBJECTS, &record]),
        vec![
            "AL0133 Argument 2: cannot convert from 'RecordRef' to 'Table'",
            "AL0133 Argument 2: cannot convert from 'RecordRef' to 'Table'",
            "AL0133 Argument 4: cannot convert from 'RecordRef' to 'var Table'",
        ]
    );
}

#[test]
fn a_compound_assignment_of_a_fieldref_value_through_a_non_local_receiver_compiles() {
    // 3853, 3854, 3869 and 3870 pin a local array, RecordRef and KeyRef only: a global or a parameter one is a second
    // fact and compiles as before.
    for (globals, sig, stmt) in [
        (
            "var GFRs: array[2] of FieldRef; ",
            "",
            "GFRs[1] := FR; I += GFRs[1].Value();",
        ),
        ("", "PFRs: array[2] of FieldRef", "I += PFRs[1].Value();"),
        (
            "var GRR: RecordRef; ",
            "",
            "GRR.Open(50900); I += GRR.Field(2).Value();",
        ),
        (
            "var GRR: RecordRef; ",
            "",
            "GRR.Open(50900); I += GRR.FieldIndex(1).Value();",
        ),
        ("", "PRR: RecordRef", "I += PRR.Field(2).Value();"),
        ("", "var PRR: RecordRef", "I += PRR.FieldIndex(1).Value();"),
        ("", "PKR: KeyRef", "I += PKR.FieldIndex(1).Value();"),
        ("var GKR: KeyRef; ", "", "I += GKR.FieldIndex(1).Value();"),
    ] {
        let src = cu(&format!(
            "{globals}procedure P({sig}) var RecRef: RecordRef; FR: FieldRef; I: Integer; begin RecRef.Open(50900); \
             FR := RecRef.Field(2); {stmt} end;"
        ));
        assert_eq!(diags_for("29", &[TABLE, &src]), Vec::<String>::new(), "{stmt}");
    }
}

#[test]
fn a_recordref_that_is_not_a_local_as_the_record_of_page_run_below_runtime_17_compiles() {
    // 1633 is the only pin at runtime 16.1 and has a local RecordRef: a parameter, `var` parameter, global or named
    // return value compiles as before (3862-3864 and 3876 are @from 28).
    let three = "Page.Run(Page::\"RR List\", RecRef); Page.RunModal(Page::\"RR List\", RecRef); \
         Report.Run(Report::\"RR Report\", false, false, RecRef);";
    for src in [
        cu(&format!("procedure P(RecRef: RecordRef) begin {three} end;")),
        cu(&format!("procedure P(var RecRef: RecordRef) begin {three} end;")),
        cu(&format!("var RecRef: RecordRef; procedure P() begin {three} end;")),
        cu(&format!("procedure P() RecRef: RecordRef begin {three} end;")),
    ] {
        assert_eq!(
            diags_declared("29", "16.1", &[RECREF_RUN_OBJECTS, &src]),
            Vec::<String>::new(),
            "{src}"
        );
    }
    let local = cu(&format!("procedure P() var RecRef: RecordRef; begin {three} end;"));
    assert_eq!(diags_declared("29", "16.1", &[RECREF_RUN_OBJECTS, &local]).len(), 3);
}

// The assumption `modifyall-several-pairs`: the field positions of a ModifyAll with several pairs (compiler 30.0.47).
/// Corpus PR 2498 cases 6093 to 6095: a field named through another variable does not compile, one pair or several;
/// another element of the receiver's array does.
#[test]
fn modify_all_takes_no_field_of_another_variable() {
    let table = r#"table 50000 "T" { fields { field(1; "No."; Integer) { } field(2; A; Integer) { } field(3; B; Integer) { } } }"#;
    let call = |bc: &str, call: &str| {
        let body =
            format!("procedure P() var R: Record T; Other: Record T; Rs: array[2] of Record T; begin {call}; end;");
        diags_for(bc, &[table, &cu(&body)])
    };
    for (bc, text) in [
        ("30.0", "R.ModifyAll(Other.A, 1)"),
        ("30.0", "R.ModifyAll(Other.A, 1, B, 2)"),
        ("30.0", "R.ModifyAll(A, 1, Other.B, 2)"),
        ("29.0", "R.ModifyAll(Other.A, 1)"),
        ("30.0", "Rs[1].ModifyAll(Other.A, 1)"),
    ] {
        let found = call(bc, text);
        assert!(found.iter().any(|d| d.contains("AL0166")), "{bc} {text}: {found:?}");
    }
    for text in [
        "R.ModifyAll(R.A, 1)",
        "R.ModifyAll(A, 1, R.B, 2)",
        "Rs[1].ModifyAll(Rs[2].A, 1, Rs[2].B, 2)",
        "with R do ModifyAll(R.A, 1)",
    ] {
        assert!(call("30.0", text).is_empty(), "{text}: {:?}", call("30.0", text));
    }
}

/// A `ModifyAll` field is a field of the receiver, named bare or through the receiver itself: every other route is
/// AL0166, also where the two tables differ (compilers 16.2, 17.0, 18.0 and 30.0, local compiles of al-runner issue
/// 10437: a variable or a function result of another table as base or as receiver, a `with` receiver, and a bare name
/// that only the enclosing table has). `U` has `B` at another position than `T`.
#[test]
fn modify_all_takes_only_a_field_of_its_receiver() {
    let tables = r#"table 50000 "T" { fields { field(1; "No."; Integer) { } field(2; A; Integer) { } field(3; B; Integer) { } } }
        table 50001 "U" { fields { field(1; "No."; Integer) { } field(2; Pad; Integer) { } field(3; A; Integer) { } field(4; B; Integer) { } field(5; OnlyU; Integer) { }
        procedure InU() var R: Record T; begin INU; end; } }"#;
    let call = |bc: &str, call: &str, in_u: &str| {
        let body = format!(
            "procedure GetT(): Record T begin end; procedure GetU(): Record U begin end;
             procedure P() var R: Record T; R2: Record T; O: Record U; begin {call}; end;"
        );
        diags_for(bc, &[&tables.replace("INU", in_u), &cu(&body)])
    };
    for (bc, text, in_u) in [
        ("30.0", "R.ModifyAll(O.B, 1, A, 2)", ""),
        ("30.0", "with R do ModifyAll(O.B, 1, A, 2)", ""),
        ("30.0", "with R do ModifyAll(R2.B, 1, A, 2)", ""),
        ("30.0", "GetT().ModifyAll(O.B, 1, A, 2)", ""),
        ("30.0", "GetT().ModifyAll(R.B, 1, A, 2)", ""),
        ("30.0", "R.ModifyAll(GetU().B, 1, A, 2)", ""),
        ("30.0", "R.ModifyAll(GetT().B, 1, A, 2)", ""),
        ("30.0", "with O do R.ModifyAll(OnlyU, 1, A, 2)", ""),
        ("30.0", "", "R.ModifyAll(OnlyU, 1, A, 2)"),
        ("30.0", "", "R.ModifyAll(Rec.B, 1, A, 2)"),
        ("30.0", "", "ModifyAll(R.B, 1, A, 2)"),
        ("27.0", "with R do ModifyAll(O.B, 1)", ""),
        ("27.0", "GetT().ModifyAll(O.B, 1)", ""),
        ("27.0", "R.ModifyAll(GetU().B, 1)", ""),
        ("27.0", "", "R.ModifyAll(OnlyU, 1)"),
        ("27.0", "R.ModifyAll(R2.B, 1)", ""),
    ] {
        let found = call(bc, text, in_u);
        assert!(
            found.iter().any(|d| d.contains("AL0166")),
            "{bc} {text} {in_u}: {found:?}"
        );
    }
    for (text, in_u) in [
        ("GetT().ModifyAll(B, 1, A, 2)", ""),
        ("GetT().ModifyAll(GetT().B, 1, A, 2)", ""),
        ("with R do ModifyAll(R.B, 1, A, 2)", ""),
        ("with R do ModifyAll(B, 1, A, 2)", ""),
        ("with O do R.ModifyAll(B, 1, A, 2)", ""),
        ("", "R.ModifyAll(B, 1, A, 2)"),
        ("", "ModifyAll(Rec.B, 1, A, 2)"),
        ("", "Rec.ModifyAll(B, 1, A, 2)"),
    ] {
        let found = call("30.0", text, in_u);
        assert!(!found.iter().any(|d| d.contains("AL0166")), "{text} {in_u}: {found:?}");
    }
}

#[test]
fn modify_all_with_several_pairs_takes_a_field_once_in_each_field_position() {
    let table = r#"table 50000 "T" { fields { field(1; "No."; Integer) { } field(2; A; Integer) { } field(3; B; Integer) { } } }"#;
    let call = |args: &str| {
        let body = format!("procedure P() var R: Record T; V: Integer; begin R.ModifyAll({args}); end;");
        diags_for("30.0", &[table, &cu(&body)])
    };
    assert!(call("A, 1, B, 2").is_empty(), "{:?}", call("A, 1, B, 2"));
    for (args, code) in [
        ("A, 1, A, 2", "AL0937"),
        ("A, 1, V, 2", "AL0166"),
        ("A, 1, 3, 2", "AL0166"),
        ("A, 1, 1 + 1, 2", "AL0166"),
        ("A, 1, Abs(1), 2", "AL0166"),
    ] {
        let found = call(args);
        assert!(found.iter().any(|d| d.contains(code)), "{args}: {found:?}");
    }
}
