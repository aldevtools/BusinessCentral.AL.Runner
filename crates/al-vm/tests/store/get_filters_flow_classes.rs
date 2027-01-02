//! GetFilters of a filter on a FlowField and a filter on a FlowFilter field (al-runner issue 8296). In the one shape the
//! corpus pins (corpus:"BVV By Value View Tests"/ByValue_FlowFieldFilter_Codeunit, corpus:"BVV By Value View Tests"/ByValue_FlowFieldFilter_LocalProcedure: the FlowFilter, field 6, set first, then the
//! FlowField, field 5, both declared by the table in number order) BC lists the FlowFilter first. Every other shape
//! lists by field class too, under assumption `filter-list-class-order` (corpus PR 3085): fields declared out of number
//! order, a FlowFilter of a table extension, MarkedOnly, RecordRef.GetFilters and the filter list of a Find error.

use al_builtins::assumptions;
use al_builtins::native::Signal;
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50340 Line
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Integer) { }
        field(3; Day; Integer) { }
        field(4; Amt; Decimal) { }
    }
    keys { key(PK; Id) { } }
}

table 50341 Row
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(5; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id), Day = field("Day Filter")));
        }
        field(6; "Day Filter"; Integer) { FieldClass = FlowFilter; }
        field(7; Later; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id)));
        }
    }
    keys { key(PK; Id) { } }
}

table 50343 Swapped2
{
    fields
    {
        field(1; Id; Integer) { }
        field(6; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id), Day = field("Day Filter")));
        }
        field(5; "Day Filter"; Integer) { FieldClass = FlowFilter; }
    }
    keys { key(PK; Id) { } }
}

table 50344 Swapped
{
    fields
    {
        field(1; Id; Integer) { }
        field(6; "Day Filter"; Integer) { FieldClass = FlowFilter; }
        field(5; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id), Day = field("Day Filter")));
        }
    }
    keys { key(PK; Id) { } }
}

table 50345 Base
{
    fields
    {
        field(1; Id; Integer) { }
        field(5; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id)));
        }
    }
    keys { key(PK; Id) { } }
}

tableextension 50346 BaseX extends Base
{
    fields { field(50000; "Day Filter"; Integer) { FieldClass = FlowFilter; } }
}

codeunit 50342 C
{
    procedure Measured(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure FlowFieldSetFirst(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange(Total, 0);
        Row.SetRange("Day Filter", 1);
        exit(Row.GetFilters());
    end;

    procedure WithANormalField(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange(Name, 'a');
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure InGroup2(): Text
    var
        Row: Record Row;
    begin
        Row.FilterGroup(2);
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure ThroughRecordRef(): Text
    var
        Row: Record Row;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        R.GetTable(Row);
        exit(R.GetFilters());
    end;

    procedure FlowFilterBeforeFlowField(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange(Later, 0);
        Row.SetRange("Day Filter", 1);
        exit(Row.GetFilters());
    end;

    procedure OutOfNumberOrderFlowFilterSetFirst(): Text
    var
        Row: Record Swapped2;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure FlowFieldDeclaredLaterSetFirst(): Text
    var
        Row: Record Swapped;
        R: RecordRef;
    begin
        Row.SetRange(Total, 0);
        Row.SetRange("Day Filter", 1);
        exit(Row.GetFilters());
    end;

    procedure FlowFieldDeclaredLaterFlowFilterSetFirst(): Text
    var
        Row: Record Swapped;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure FlowFieldDeclaredLaterThroughRecordRef(): Text
    var
        Row: Record Swapped;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        R.GetTable(Row);
        exit(R.GetFilters());
    end;

    procedure FlowFieldDeclaredLaterInAFindError(): Text
    var
        Row: Record Swapped;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        Row.FindFirst();
    end;

    procedure FlowFilterOfATableExtension(): Text
    var
        Row: Record Base;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure MeasuredOnMarkedOnly(): Text
    var
        Row: Record Row;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        Row.MarkedOnly(true);
        exit(Row.GetFilters());
    end;

    procedure MeasuredInAFindError(): Text
    var
        Row: Record Row;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        Row.FindFirst();
    end;

    procedure NormalAndFlowField(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange(Total, 0);
        Row.SetRange(Name, 'a');
        exit(Row.GetFilters());
    end;
}
"#;

fn run(routine: &str) -> (String, bool) {
    assumptions::clear_hits();
    let out = text(run_in(SRC, "C", routine));
    let flagged = !assumptions::take_hits().is_empty();
    (out, flagged)
}

#[test]
fn the_pinned_shape_lists_the_flowfilter_first() {
    assert_eq!(run("Measured"), ("Day Filter: 1, Total: 0".to_string(), false));
}

/// The values are those of corpus PR 3085, "GFO Filter Order Tests" (assumption `filter-list-class-order`).
#[test]
fn other_shapes_with_a_flowfield_filter_and_a_flowfilter_filter_list_by_class() {
    for routine in [
        "FlowFieldSetFirst",
        "InGroup2",
        "ThroughRecordRef",
        "OutOfNumberOrderFlowFilterSetFirst",
        "FlowFieldDeclaredLaterSetFirst",
        "FlowFieldDeclaredLaterFlowFilterSetFirst",
        "FlowFieldDeclaredLaterThroughRecordRef",
        "FlowFilterOfATableExtension",
    ] {
        assert_eq!(run(routine), ("Day Filter: 1, Total: 0".to_string(), true), "{routine}");
    }
    assert_eq!(
        run("WithANormalField"),
        ("Name: a, Day Filter: 1, Total: 0".to_string(), true)
    );
    assert_eq!(
        run("MeasuredOnMarkedOnly"),
        ("Marked: Yes, Day Filter: 1, Total: 0".to_string(), true)
    );
    for routine in ["FlowFieldDeclaredLaterInAFindError", "MeasuredInAFindError"] {
        match run_in(SRC, "C", routine) {
            Err(Signal::Error(e)) => assert!(
                e.message.ends_with("Filters: Day Filter: 1, Total: 0"),
                "{routine}: {}",
                e.message
            ),
            other => panic!("{routine}: {other:?}"),
        }
    }
}

#[test]
fn without_the_pair_getfilters_keeps_field_order() {
    assert_eq!(
        run("FlowFilterBeforeFlowField"),
        ("Day Filter: 1, Later: 0".to_string(), false)
    );
    assert_eq!(run("NormalAndFlowField"), ("Name: a, Total: 0".to_string(), false));
}

const SYSTEM_AND_BARE: &str = r#"
table 50347 Named
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Bare; Decimal) { FieldClass = FlowField; }
        field(3; Name; Text[20]) { }
        field(4; "Day Filter"; Integer) { FieldClass = FlowFilter; }
    }
    keys { key(PK; Id) { } }
}

codeunit 50348 U
{
    procedure UserNameListing(): Text
    var
        Row: Record Named;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(SystemCreatedByUserName, 'u');
        Row.SetRange(SystemCreatedAt, 0DT);
        Row.SetRange(Name, 'a');
        exit(Row.GetFilters());
    end;

    procedure BareInAFindError()
    var
        Row: Record Named;
    begin
        Row.SetRange(Name, 'a');
        Row.SetRange(Bare, 0);
        Row.FindFirst();
    end;
}
"#;

/// The BC 29 series: a user-name system field stands with the system fields, behind the stored fields and before the
/// FlowFilters, in field number order (assumption `filter-list-class-order`, corpus PR 3097).
#[test]
fn a_user_name_system_field_lists_with_the_system_fields() {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.0").unwrap());
    let apps = vec![al_testkit::app(SYSTEM_AND_BARE)];
    let (ws, l) = al_sema::lower::compile_for(apps, &Default::default(), &target);
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let mut built = al_testkit::Built::with(l, |e| e.target = Some(target));
    assumptions::clear_hits();
    let out = text(built.run_in("U", "UserNameListing"));
    assert!(!assumptions::take_hits().is_empty());
    let at = |name: &str| out.find(name).unwrap_or_else(|| panic!("{name} in {out}"));
    let order = [at("Name: a"), at("Created At"), at("(User Name)"), at("Day Filter")];
    assert!(order.is_sorted(), "{out}");
}

/// corpus PR 3097, "GFS Bare Find Form Tests"/BareFind_ObjectZero_OtherFilters: a stored field filter does not stop the
/// error for the table with the ID 0.
#[test]
fn a_stored_filter_does_not_stop_the_id_0_error() {
    match run_in(SYSTEM_AND_BARE, "U", "BareInAFindError") {
        Err(Signal::Error(e)) => assert_eq!(e.code, "AL:MetadataNotFound", "{}", e.message),
        other => panic!("{other:?}"),
    }
}

/// `filters`, then a Find with `form` that meets no row, on `BareKeyed`: the error's code and text.
fn bare_find(filters: &str, form: &str) -> (String, String) {
    bare_find_keyed("Integer", filters, form)
}

/// [`bare_find`] with a key `Id` of the type `key`.
fn bare_find_keyed(key: &str, filters: &str, form: &str) -> (String, String) {
    bare_find_on(key, "key(PK; Id) { } key(Other; \"Stored Code\") { }", filters, form)
}

/// [`bare_find_keyed`] with the keys `keys`.
fn bare_find_on(key: &str, keys: &str, filters: &str, form: &str) -> (String, String) {
    let call = match form {
        "First" => "Row.FindFirst();".to_string(),
        _ => format!("Row.Find('{form}');"),
    };
    let source = format!(
        r#"
table 50361 BareKeyed
{{
    fields
    {{
        field(1; Id; {key}) {{ }}
        field(2; Bare; Integer) {{ FieldClass = FlowField; }}
        field(3; "Day Filter"; Integer) {{ FieldClass = FlowFilter; }}
        field(4; "Stored Code"; Code[10]) {{ }}
        field(5; Loose; Integer) {{ }}
    }}
    keys {{ {keys} }}
}}

codeunit 50362 K
{{
    procedure Run() var Row: Record BareKeyed; G: Guid; begin Row.SetRange(Bare, 7); {filters} {call} end;
}}
"#
    );
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.0").unwrap());
    let (ws, l) = al_sema::lower::compile_for(vec![al_testkit::app(&source)], &Default::default(), &target);
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let mut built = al_testkit::Built::with(l, |e| {
        e.target = Some(target);
        e.emit_version = al_vm::emit_version::EmitVersion::known(29022);
    });
    match built.run_in("K", "Run") {
        Err(Signal::Error(e)) => (e.code, e.message),
        Err(Signal::Unsupported(why)) => ("refused".into(), format!("{why:?}")),
        other => panic!("{filters} {form}: {other:?}"),
    }
}

/// corpus PR 3097, "GFS Bare Find Form Tests": BareFind_ObjectZero, _ObjectZero_OtherFilters, _SingleRecordFilter and
/// _MarkedOnly, one row per Find form and filter state.
#[test]
fn the_find_forms_answer_by_whether_one_record_is_fixed() {
    let forms = [">", "<", "=", "=>", ">=", "<=", "=<", "=><", "+", "-", "First"];
    let guid = "'{7E57C0DE-0000-4000-8000-00000000A0A0}'";
    let open = [
        String::new(),
        "Row.SetRange(\"Stored Code\", 'S');".into(),
        "Row.SetRange(Id, 1, 100);".into(),
        "Row.SetFilter(Id, '<>%1', 55);".into(),
        "Row.SetFilter(SystemId, '<>%1', G);".into(),
    ];
    let single = [
        "Row.SetRange(Id, 55);".to_string(),
        format!("Row.SetRange(SystemId, {guid});"),
        "Row.MarkedOnly(true);".into(),
    ];
    let mut wrong = Vec::new();
    for (filters, fixed) in open.iter().map(|f| (f, false)).chain(single.iter().map(|f| (f, true))) {
        for form in forms {
            let (code, message) = bare_find(filters, form);
            let plain = "The BareKeyed does not exist. Identification fields and values: Id='0'";
            let directed =
                format!("The BareKeyed does not exist. {form}\\\\Identification fields and values:\\\\Id='0'");
            let ok = match (form, fixed) {
                ("=", _) | (">=" | "<=", true) => code == "DB:RecordNotFound" && message == plain,
                (_, false) => code == "AL:MetadataNotFound",
                ("+" | "-" | "First", true) => code == "DB:NothingInsideFilter",
                (_, true) => code == "DB:RecordNotFound" && message == directed,
            };
            if !ok {
                wrong.push(format!("{filters} {form}: {code} {message}"));
            }
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// A filter on the key of a kind no cell holds: no ID 0 error.
#[test]
fn a_key_filter_no_cell_holds_keeps_the_answer() {
    for filters in [
        "Row.SetFilter(Id, '55..55|55..55');",
        "Row.SetFilter(Id, '55..55|56');",
        "Row.SetFilter(Id, '55|56..57');",
        "Row.SetFilter(Id, '>%1', 5);",
    ] {
        assert_eq!(bare_find(filters, "First").0, "DB:NothingInsideFilter", "{filters}");
    }
}

/// corpus PR 3097, "GFS Key Find Form Tests": OneValue_IntegerKey, OneValue_CodeKey and OneValue_SystemId; "GFS Key Find
/// Shape Tests": EqualAlternatives_GuidKey, TwoValues_RowMatchesTheSecond. Equal alternatives fix the record, whatever
/// their count; different values do not.
#[test]
fn equal_alternatives_fix_the_record_and_different_values_do_not() {
    let cases = [
        ("Integer", "Row.SetFilter(Id, '55|55');", true),
        ("Integer", "Row.SetFilter(Id, '55|55|55|55');", true),
        ("Integer", "Row.SetFilter(Id, '55..55|55');", true),
        ("Integer", "Row.SetFilter(Id, '55|55..55');", true),
        ("Integer", "Row.SetFilter(Id, '55|=55|55');", true),
        ("Integer", "Row.SetFilter(Id, '%1|%2|%3', 55, 55, 55);", true),
        ("Code[10]", "Row.SetFilter(Id, 'AB|=AB|ab');", true),
        ("Integer", "Row.SetFilter(Id, '55|56');", false),
        ("Integer", "Row.SetFilter(Id, '55|55|56');", false),
        ("Integer", "Row.SetFilter(Id, '56|55|55');", false),
        (
            "Integer",
            "Row.Id := 56; Row.Insert(); Row.SetFilter(Id, '55|56');",
            false,
        ),
    ];
    for (key, filters, fixed) in cases {
        let want = if fixed {
            "DB:NothingInsideFilter"
        } else {
            "AL:MetadataNotFound"
        };
        assert_eq!(bare_find_keyed(key, filters, "First").0, want, "{key} {filters}");
    }
}

/// corpus PR 3097, "GFS Key Find Shape Tests"/EqualAlternatives_CompositeKey: each field of the primary key needs one value.
#[test]
fn both_fields_of_a_primary_key_need_one_value() {
    let keys = "key(PK; Id, Loose) { }";
    let cases = [
        ("Row.SetFilter(Id, '1|1|1'); Row.SetFilter(Loose, '2|2');", true),
        ("Row.SetFilter(Id, '1|1');", false),
        ("Row.SetFilter(Id, '1|1'); Row.SetFilter(Loose, '2|3');", false),
    ];
    for (filters, fixed) in cases {
        let want = if fixed {
            "DB:NothingInsideFilter"
        } else {
            "AL:MetadataNotFound"
        };
        assert_eq!(bare_find_on("Integer", keys, filters, "First").0, want, "{filters}");
    }
}

/// corpus PR 3097, "GFS Key Find Shape Tests": CurrentKey_TwoFieldKey, _SharesPrimaryKeyFieldAtEnd,
/// _SharesPrimaryKeyFieldAtStart, _TwoKeysWithTheSameStart and _LongerKeyDeclaredBeforeExactKey. The key text names the
/// first declared key that starts with the sort fields, else the sort fields, then the missing primary key fields.
#[test]
fn the_key_text_names_the_first_key_that_starts_with_the_sort_fields() {
    let one = "key(PK; Id) { }";
    let two = "key(PK; Id, Loose) { }";
    let cases: [(&str, &str, &str); 9] = [
        // (keys, sort fields, the fields the text names)
        (
            "key(K; \"Stored Code\", Loose) { }",
            "\"Stored Code\"",
            "Stored Code='',Loose='0',Id='0'",
        ),
        ("key(K; \"Stored Code\", Loose) { }", "Loose", "Loose='0',Id='0'"),
        (
            "key(K; \"Stored Code\", Loose) { }",
            "Loose, \"Stored Code\"",
            "Loose='0',Stored Code='',Id='0'",
        ),
        (
            "key(K; \"Stored Code\", Loose) { } key(E; \"Stored Code\") { }",
            "\"Stored Code\"",
            "Stored Code='',Loose='0',Id='0'",
        ),
        (
            "two:key(K; \"Stored Code\", Loose) { }",
            "\"Stored Code\"",
            "Stored Code='',Loose='0',Id='0'",
        ),
        (
            "two:key(K; Loose, \"Stored Code\") { }",
            "Loose",
            "Loose='0',Stored Code='',Id='0'",
        ),
        ("two:", "Loose", "Loose='0',Id='0'"),
        ("two:", "Loose, Id", "Loose='0',Id='0'"),
        ("two:", "\"Stored Code\", Loose", "Stored Code='',Loose='0',Id='0'"),
    ];
    for (keys, sort, named) in cases {
        let (primary, rest) = match keys.strip_prefix("two:") {
            Some(rest) => (two, rest),
            None => (one, keys),
        };
        let filters = format!("Row.SetCurrentKey({sort});");
        assumptions::clear_hits();
        let (_, message) = bare_find_on("Integer", &format!("{primary} {rest}"), &filters, "=");
        assert_eq!(
            message,
            format!("The BareKeyed does not exist. Identification fields and values: {named}"),
            "{keys} {sort}"
        );
        assert!(!assumptions::take_hits().is_empty(), "{keys} {sort}");
    }
}

/// corpus PR 3097, "GFS Key Find Form Tests": OneValue_IntegerKey, OneValue_CodeKey and OneValue_AtSignRefusedBySetFilter.
/// One value written as `=V`, `V` or `%1` fixes the record; `V..V` and `@V` do not.
#[test]
fn one_value_fixes_the_record_and_a_range_or_at_sign_does_not() {
    let cases = [
        ("Integer", "Row.SetFilter(Id, '=55');", true),
        ("Integer", "Row.SetFilter(Id, '55');", true),
        ("Integer", "Row.SetFilter(Id, '%1', 55);", true),
        ("Integer", "Row.SetFilter(Id, '55..55');", false),
        ("Code[10]", "Row.SetFilter(Id, 'AB');", true),
        ("Code[10]", "Row.SetFilter(Id, 'AB..AB');", false),
        ("Code[10]", "Row.SetFilter(Id, '@AB');", false),
    ];
    for (key, filters, fixed) in cases {
        let want = if fixed {
            "DB:NothingInsideFilter"
        } else {
            "AL:MetadataNotFound"
        };
        assert_eq!(bare_find_keyed(key, filters, "First").0, want, "{key} {filters}");
    }
    // `=` next to `@AB` depends on what ran before on BC: the answer stays.
    assert_eq!(
        bare_find_keyed("Code[10]", "Row.SetFilter(Id, '@AB');", "=").0,
        "DB:RecordNotFound"
    );
}

/// corpus PR 3097, "GFS Key Find Form Tests"/CurrentKeyAndDirection: the key text lists the current key, then the primary
/// key; the text with the search string lists the primary key alone.
#[test]
fn the_key_text_lists_the_current_key_before_the_primary_key() {
    let filters = "Row.SetCurrentKey(\"Stored Code\"); Row.Ascending(false); Row.SetRange(Id, 55);";
    for form in ["=", ">=", "<="] {
        assert_eq!(
            bare_find(filters, form).1,
            "The BareKeyed does not exist. Identification fields and values: Stored Code='',Id='0'",
            "{form}"
        );
    }
    assert!(
        bare_find(filters, ">")
            .1
            .ends_with("Identification fields and values:\\\\Id='0'")
    );
}

/// The earlier key text, the primary key alone, and no mark on the pass: a key type no cell holds, and a sort that names
/// a system field or one field twice.
#[test]
fn unmeasured_key_states_keep_the_key_text() {
    let other = "Row.SetCurrentKey(\"Stored Code\");";
    let cases = [
        ("Text[10]", format!("{other} Row.SetRange(Id, 'AB');"), "Id=''"),
        ("Integer", "Row.SetCurrentKey(SystemCreatedAt);".to_string(), "Id='0'"),
        ("Integer", "Row.SetCurrentKey(Loose, Loose);".to_string(), "Id='0'"),
    ];
    for (key, filters, named) in cases {
        assumptions::clear_hits();
        let (_, message) = bare_find_keyed(key, &filters, "=");
        assert_eq!(
            message,
            format!("The BareKeyed does not exist. Identification fields and values: {named}"),
            "{filters}"
        );
        assert!(assumptions::take_hits().is_empty(), "{filters}");
    }
    // Fixed or not, no other form of a Find under such a sort gets an answer either.
    for form in [">=", "<=", ">", "First"] {
        for filters in [
            "Row.SetCurrentKey(SystemCreatedAt);",
            "Row.SetCurrentKey(SystemCreatedAt); Row.SetRange(Id, 55);",
        ] {
            assumptions::clear_hits();
            assert_ne!(bare_find(filters, form).0, "AL:MetadataNotFound", "{filters} {form}");
            assert!(assumptions::take_hits().is_empty(), "{filters} {form}");
        }
    }
}

/// corpus PR 3097, "GFS Key Find Form Tests"/MarkedOnly_MatchingRow: a marked row that meets the stored filters raises the
/// error with the ID 0 under MarkedOnly. With one record fixed by the key, BC raises a .NET error: the answer stays.
#[test]
fn a_marked_row_that_meets_the_filters_is_not_fixed_by_marked_only() {
    let marked = "Row.Id := 55; Row.Insert(); Row.Mark(true); Row.Id := 0; Row.MarkedOnly(true);";
    for form in ["First", "-", "+", ">", "<=", "=>"] {
        assert_eq!(bare_find(marked, form).0, "AL:MetadataNotFound", "{form}");
    }
    assert_ne!(bare_find(marked, "=").0, "AL:MetadataNotFound");
    let fixed = format!("{marked} Row.SetRange(Id, 55);");
    let (_, kept) = bare_find(&fixed, "First");
    assert_eq!(
        kept,
        "You must define a CalcFormula for the Bare FlowField in the BareKeyed table."
    );
    // The row is marked, but the stored filters leave it out: not measured, the answer stays.
    let outside = format!("{marked} Row.SetRange(\"Stored Code\", 'S');");
    assert_eq!(bare_find(&outside, "First").0, "DB:NothingInsideFilter");
    let (_, message) = bare_find(&format!("{outside} Row.SetCurrentKey(\"Stored Code\");"), "=");
    assert!(message.ends_with("values: Id='0'"), "{message}");
    // Not marked: MarkedOnly answers as a fixed record.
    let unmarked = "Row.Id := 55; Row.Insert(); Row.Id := 0; Row.MarkedOnly(true);";
    assert_eq!(bare_find(unmarked, "First").0, "DB:NothingInsideFilter");
}

const BARE: &str = r#"
table 50351 BareLine
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amt; Decimal) { }
    }
    keys { key(PK; Id) { } }
}

table 50352 BareRow
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Bare; Decimal) { FieldClass = FlowField; }
        field(3; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(BareLine.Amt where(Id = field(Id)));
        }
        field(4; "Day Filter"; Integer) { FieldClass = FlowFilter; }
    }
    keys { key(PK; Id) { } }
}

codeunit 50353 B
{
    local procedure Filters(var Row: Record BareRow; Pair: Boolean)
    begin
        Row.SetRange(Bare, 0);
        if Pair then begin
            Row.SetRange(Total, 0);
            Row.SetRange("Day Filter", 1);
        end;
    end;

    procedure First() var Row: Record BareRow; begin Filters(Row, false); Row.FindFirst(); end;
    procedure PairFirst() var Row: Record BareRow; begin Filters(Row, true); Row.FindFirst(); end;
    procedure PairLast() var Row: Record BareRow; begin Filters(Row, true); Row.FindLast(); end;
    procedure PairSet() var Row: Record BareRow; begin Filters(Row, true); Row.FindSet(); end;
    procedure PairMinus() var Row: Record BareRow; begin Filters(Row, true); Row.Find('-'); end;
    procedure PairGreater() var Row: Record BareRow; begin Filters(Row, true); Row.Find('>'); end;
    procedure WithARow() var Row: Record BareRow; begin Row.Id := 1; Row.Insert(); Filters(Row, false); Row.FindFirst(); end;
    procedure PairEquals() var Row: Record BareRow; begin Filters(Row, true); Row.Find('='); end;
    procedure UsedResult(): Text var Row: Record BareRow; begin Filters(Row, false); exit(Format(Row.FindFirst())); end;

    procedure Marked()
    var
        Row: Record BareRow;
    begin
        Row.SetRange(Bare, 0);
        Row.SetRange("Day Filter", 1);
        Row.MarkedOnly(true);
        Row.FindFirst();
    end;

    procedure MarkedPair()
    var
        Row: Record BareRow;
    begin
        Filters(Row, true);
        Row.MarkedOnly(true);
        Row.FindSet();
    end;

    procedure TemporaryPair()
    var
        Row: Record BareRow temporary;
    begin
        Filters(Row, true);
        Row.FindFirst();
    end;
}
"#;

fn bare(routine: &str) -> Result<al_builtins::value::Value, Signal> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.0").unwrap());
    let apps = vec![al_testkit::app(BARE)];
    let (ws, l) = al_sema::lower::compile_for(apps, &Default::default(), &target);
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let mut built = al_testkit::Built::with(l, |e| {
        e.target = Some(target);
        e.emit_version = al_vm::emit_version::EmitVersion::known(29022);
    });
    assumptions::clear_hits();
    built.run_in("B", routine)
}

fn error(routine: &str) -> (String, String) {
    match bare(routine) {
        Err(Signal::Error(e)) => (e.code, e.message),
        other => panic!("{routine}: {other:?}"),
    }
}

/// corpus PR 3097, "GFS Bare FlowField Tests"/BareFlowField_FindMethods_Plain; `>` with "GFS Bare Find Form Tests"/BareFind_ObjectZero.
#[test]
fn a_find_with_a_formula_less_flowfield_filter_names_the_table_with_the_id_0() {
    for routine in [
        "First",
        "PairFirst",
        "PairLast",
        "PairSet",
        "PairMinus",
        "PairGreater",
        "WithARow",
    ] {
        let (code, message) = error(routine);
        assert_eq!(code, "AL:MetadataNotFound", "{routine}: {message}");
        assert_eq!(
            message,
            "You tried to invoke the Table object with the ID 0 from the object B. An object with that ID does not exist \
             in the current application compiled with emit version 29022.",
            "{routine}"
        );
        assert!(!assumptions::take_hits().is_empty(), "{routine}");
    }
}

/// corpus PR 3097, "GFS Bare Find Form Tests"/BareFind_ObjectZero: `=` answers with the key, also next to the pair,
/// which main refused. A used result keeps its answer.
#[test]
fn find_equals_next_to_the_pair_answers_with_the_key_as_a_flagged_pass() {
    assert_eq!(error("PairEquals").0, "DB:RecordNotFound");
    assert!(!assumptions::take_hits().is_empty());
    assert_eq!(text(bare("UsedResult")), "No");
}

/// corpus PR 3097, "GFS Bare FlowField Tests"/BareFlowField_FindMethods_MarkedOnly: the list is in class order.
#[test]
fn under_marked_only_the_find_error_lists_by_class() {
    for (routine, list) in [
        ("Marked", "Day Filter: 1, Bare: 0"),
        ("MarkedPair", "Day Filter: 1, Bare: 0, Total: 0"),
    ] {
        let (code, message) = error(routine);
        assert_eq!(code, "DB:NothingInsideFilter", "{routine}");
        assert!(message.ends_with(&format!("Filters: {list}")), "{routine}: {message}");
        assert!(!assumptions::take_hits().is_empty(), "{routine}");
    }
}

/// A temporary record was not measured, and no list was for the pair: refused, as before.
#[test]
fn a_temporary_record_with_the_pair_is_refused() {
    match bare("TemporaryPair") {
        Err(Signal::Unsupported(..)) => {}
        other => panic!("{other:?}"),
    }
}
