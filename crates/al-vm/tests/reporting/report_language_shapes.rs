//! The words of `Format` follow the report's language and its patterns the FormatRegion in force, for every start (corpus PR 3103
//! "Test Report Language Shapes"). `K0` to `K3` are the texts of 25 March 2026 (formats 0 and 4), true and 1234.5.

use al_builtins::native::Signal;
use al_testkit::text;

const K0: &str = "03/25/26 March 25, 2026 Yes 1,234.5";
const K1: &str = "03/25/26 M\u{E4}rz 25, 2026 Ja 1,234.5";
const K2: &str = "25.03.26 25. M\u{E4}rz 2026 Ja 1.234,5";
const K3: &str = "25.03.26 25. March 2026 Yes 1.234,5";

const FIXTURE: &str = r#"
table 50980 "RS Row"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}

codeunit 50981 "RS Log"
{
    SingleInstance = true;
    var
        Entries: Text;
        InitLang: Integer;
        PreLang: Integer;
        GetLang: Integer;
        PreRegion: Text;
        InnerStart: Text;
    procedure Setup(I: Integer; P: Integer; G: Integer; R: Text) begin InitLang := I; PreLang := P; GetLang := G; PreRegion := R; end;
    procedure SetInner(S: Text) begin InnerStart := S; end;
    procedure Inner(): Text begin exit(InnerStart); end;
    procedure Init(): Integer begin exit(InitLang); end;
    procedure Pre(): Integer begin exit(PreLang); end;
    procedure Get(): Integer begin exit(GetLang); end;
    procedure Region(): Text begin exit(PreRegion); end;
    procedure Note(Name: Text) begin Entries += Name + '=' + Texts() + ';'; end;
    procedure NoteLang(Name: Text; L: Integer) begin Entries += Name + '=' + Texts() + '[' + Format(L) + '];'; end;
    procedure Texts(): Text begin exit(Format(DMY2Date(25, 3, 2026)) + ' ' + Format(DMY2Date(25, 3, 2026), 0, 4) + ' ' + Format(true) + ' ' + Format(1234.5)); end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}

report 50982 "RS Plain"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(T; "RS Row")
        {
            trigger OnAfterGetRecord()
            begin
                if L.Get() <> 0 then
                    CurrReport.Language := L.Get();
                L.NoteLang('get', CurrReport.Language);
            end;
        }
    }
    var L: Codeunit "RS Log";
    trigger OnInitReport() begin if L.Init() <> 0 then CurrReport.Language := L.Init(); end;
    trigger OnPreReport()
    begin
        if L.Pre() <> 0 then
            CurrReport.Language := L.Pre();
        if L.Region() <> '' then
            CurrReport.FormatRegion := L.Region();
        L.NoteLang('pre', CurrReport.Language);
    end;
}

report 50983 "RS Rdlc"
{
    DefaultLayout = RDLC;
    RDLCLayout = './rs.rdl';
    dataset
    {
        dataitem(T; "RS Row")
        {
            column(IdC; Id) { }
            trigger OnAfterGetRecord()
            begin
                if L.Get() <> 0 then
                    CurrReport.Language := L.Get();
                L.NoteLang('get', CurrReport.Language);
            end;
        }
    }
    var L: Codeunit "RS Log";
    trigger OnInitReport() begin if L.Init() <> 0 then CurrReport.Language := L.Init(); end;
    trigger OnPreReport()
    begin
        if L.Pre() <> 0 then
            CurrReport.Language := L.Pre();
        if L.Region() <> '' then
            CurrReport.FormatRegion := L.Region();
        L.NoteLang('pre', CurrReport.Language);
    end;
}

report 50984 "RS Property"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    FormatRegion = 'de-DE';
    dataset { dataitem(T; "RS Row") { } }
    var L: Codeunit "RS Log";
    trigger OnPreReport()
    begin
        if L.Pre() <> 0 then
            CurrReport.Language := L.Pre();
        L.NoteLang('pre', CurrReport.Language);
    end;
}

report 50985 "RS Expr"
{
    DefaultLayout = RDLC;
    RDLCLayout = './rs.rdl';
    dataset { dataitem(T; "RS Row") { column(ColC; Format(Id + 1)) { } } }
    var L: Codeunit "RS Log";
    trigger OnPreReport() begin L.NoteLang('pre', CurrReport.Language); end;
}

report 50986 "RS Outer"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    trigger OnPreReport()
    var
        L: Codeunit "RS Log";
        T: Codeunit "RS Tests";
    begin
        T.StartPlain(L.Inner());
        L.NoteLang('outer', CurrReport.Language);
    end;
}

report 50988 "RS Bare"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(T; "RS Row")
        {
            trigger OnAfterGetRecord()
            var L: Codeunit "RS Log";
            begin
                if L.Get() <> 0 then
                    CurrReport.Language := L.Get();
            end;
        }
    }
}

codeunit 50987 "RS Tests"
{
    // `Language` of the variable after `Start`: of a report without OnInitReport ("B..."), else of "RS Plain".
    procedure After(Start: Text; I: Integer; P: Integer; G: Integer): Text
    var
        Row: Record "RS Row";
        L: Codeunit "RS Log";
        A: Report "RS Plain";
        B: Report "RS Bare";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        L.Setup(I, P, G, '');
        if Start.StartsWith('B') then begin
            B.Language := 1031;
            B.UseRequestPage(false);
            case Start of
                'BR': B.Run();
                'BM': B.RunModal();
                'BE': B.Execute('');
            end;
            exit(Format(B.Language, 0, 9));
        end;
        A.Language := 1031;
        case Start of
            'R': A.Run();
            'M': A.RunModal();
            'E': A.Execute('');
        end;
        exit(Format(A.Language, 0, 9));
    end;

    procedure Again(Start: Text): Text
    var
        Row: Record "RS Row";
        B: Report "RS Bare";
    begin
        B.Language := 1031;
        B.UseRequestPage(false);
        B.Run();
        if Start = 'set' then
            B.Language := 2057
        else
            B.Run();
        exit(Format(B.Language, 0, 9));
    end;

    procedure Row()
    var B: Record "RS Row";
    begin
        if not B.Get(1) then begin
            B.Id := 1;
            B.Insert();
        end;
    end;

    // V: the variable has Language 1031.
    procedure StartPlain(Start: Text)
    var
        P: Report "RS Plain";
    begin
        if Start.StartsWith('V') then
            P.Language := 1031;
        case Start of
            'R', 'VR': P.Run();
            'E', 'VE': P.Execute('');
        end;
    end;

    procedure Plain(Start: Text; I: Integer; P: Integer; G: Integer; R: Text): Text
    var L: Codeunit "RS Log";
    begin
        Row();
        L.Setup(I, P, G, R);
        StartPlain(Start);
        L.Note('after');
        exit(L.Take());
    end;

    // Two variables with their own Language, both initialized (OnInitReport sets `I1`, `I2`) before either runs.
    procedure Two(I1: Integer; I2: Integer; Reverse: Boolean; Between: Boolean): Text
    var
        L: Codeunit "RS Log";
        A: Report "RS Plain";
        C: Report "RS Plain";
    begin
        Row();
        A.Language := 1031;
        C.Language := 1031;
        L.Setup(I1, 0, 0, '');
        A.UseRequestPage(false);
        L.Setup(I2, 0, 0, '');
        C.UseRequestPage(false);
        L.Setup(0, 0, 0, '');
        if Between then
            StartPlain('R');
        if Reverse then begin
            C.Run();
            A.Run();
        end else begin
            A.Run();
            C.Run();
        end;
        L.Note('after');
        exit(L.Take());
    end;

    // The document is not read: its contents are not measured in these shapes.
    procedure Save(Variable: Integer; Region: Text; I: Integer; P: Integer; G: Integer; R: Text): Text
    var
        B: Record "RS Row";
        L: Codeunit "RS Log";
        Rpt: Report "RS Rdlc";
        OutS: OutStream;
    begin
        Row();
        L.Setup(I, P, G, R);
        if Variable <> 0 then
            Rpt.Language := Variable;
        if Region <> '' then
            Rpt.FormatRegion := Region;
        B.Data.CreateOutStream(OutS);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
        L.Note('after');
        exit(L.Take());
    end;

    procedure Property(Start: Text; P: Integer): Text
    var
        L: Codeunit "RS Log";
        Rpt: Report "RS Property";
    begin
        Row();
        L.Setup(0, P, 0, '');
        if Start.StartsWith('V') then
            Rpt.Language := 1031;
        if Start.EndsWith('R') then
            Rpt.Run()
        else
            Rpt.Execute('');
        L.Note('after');
        exit(L.Take());
    end;

    procedure Expr(Start: Text): Text
    var
        L: Codeunit "RS Log";
        Rpt: Report "RS Expr";
    begin
        Row();
        Rpt.Language := 1031;
        Rpt.UseRequestPage(false);
        if Start = 'VR' then
            Rpt.Run()
        else
            Rpt.Execute('');
        exit(L.Take());
    end;

    procedure Nested(Start: Text; I: Integer; P: Integer): Text
    var
        L: Codeunit "RS Log";
        O: Report "RS Outer";
    begin
        Row();
        L.Setup(I, P, 0, '');
        L.SetInner(Start);
        O.Run();
        L.Note('after');
        exit(L.Take());
    end;
}
"#;

fn run(call: &str) -> Result<al_builtins::value::Value, Signal> {
    let source = format!(
        "{FIXTURE}\ncodeunit 50988 \"RS Call\"\n{{\n    procedure Go(): Text\n    var T: Codeunit \"RS Tests\";\n    begin\n        exit(T.{call});\n    end;\n}}\n"
    );
    al_testkit::run_in(&source, "RS Call", "Go")
}

/// The calls whose answer is not `expected`, all of them at once.
fn check(cells: &[(&str, String)]) {
    let wrong: Vec<String> = cells
        .iter()
        .filter_map(|(call, expected)| {
            let got = match run(call) {
                Ok(v) => text(Ok(v)),
                Err(e) => format!("{e:?}"),
            };
            (got != *expected).then(|| format!("{call}\n  want {expected}\n  got  {got}"))
        })
        .collect();
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

fn all(k: &str, language: i32) -> String {
    format!("pre={k}[{language}];get={k}[{language}];after={K0};")
}

/// `ExecuteVariable1031_GetAssigns1036`, `SaveAsVariable1031_PreAssigns2057`: the variable's 1031 holds for the whole run.
#[test]
fn a_variable_with_a_language_ignores_later_assignments() {
    check(&[
        ("Plain('VR', 0, 2057, 0, '')", all(K1, 1031)),
        ("Plain('VE', 0, 2057, 0, '')", all(K1, 1031)),
        ("Plain('VE', 0, 1033, 0, '')", all(K1, 1031)),
        ("Plain('VE', 0, 0, 1036, '')", all(K1, 1031)),
        ("Save(1031, '', 0, 2057, 0, '')", all(K1, 1031)),
        ("Save(1031, '', 0, 0, 2057, '')", all(K1, 1031)),
    ]);
}

/// `ExecuteVariable1031_Init1036`: in a Run or Execute of a variable with a Language, the caller has its own language back.
/// Every other start keeps the refusal it had: the OnInitReport language stays the caller's.
#[test]
fn an_oninitreport_language_leaves_with_a_run_of_a_variable_only() {
    check(&[
        ("Plain('VR', 1036, 0, 0, '')", all(K1, 1031)),
        ("Plain('VE', 2067, 0, 0, '')", all(K1, 1031)),
    ]);
    for (call, language) in [
        ("Save(1031, '', 1036, 0, 0, '')", "1036"),
        ("Plain('E', 1036, 0, 0, '')", "1036"),
    ] {
        match run(call) {
            Err(Signal::Unsupported(m)) if m.contains(language) => {}
            other => panic!("{call}: {other:?}"),
        }
    }
}

/// `ExecuteVariable1031_Init1036`, `TwoVariablesInitThenRun`: OnInitReport of two variables before either runs, in both
/// orders and with another start between them. The caller keeps its own language after both.
#[test]
fn two_variables_initialized_before_they_run_leave_the_caller_its_language() {
    let after = format!("after={K0};");
    for call in [
        "Two(1036, 2057, false, false)",
        "Two(1036, 2057, true, false)",
        "Two(2057, 2057, false, false)",
        "Two(1036, 2057, false, true)",
    ] {
        match run(call) {
            Ok(v) => assert!(text(Ok(v.clone())).ends_with(&after), "{call}: {}", text(Ok(v))),
            Err(e) => panic!("{call}: {e:?}"),
        }
    }
}

/// `RunRegionProperty_Pre2057`, `ExecuteRegionProperty_Pre3079`, `ExecuteVariable1031_RegionProperty`.
#[test]
fn a_language_under_the_region_property_changes_the_words_only() {
    let pre = |k: &str, l: i32| format!("pre={k}[{l}];after={K0};");
    check(&[
        ("Property('R', 1031)", pre(K2, 1031)),
        ("Property('R', 2057)", pre(K3, 2057)),
        ("Property('R', 3079)", pre(K2, 3079)),
        ("Property('E', 1031)", pre(K2, 1031)),
        ("Property('E', 2057)", pre(K3, 2057)),
        ("Property('E', 3079)", pre(K2, 3079)),
        ("Property('VR', 0)", pre(K2, 1031)),
        ("Property('VE', 0)", pre(K2, 1031)),
    ]);
}

/// `SaveAs_Pre1031_ThenRegionEnUS`, `Execute_Pre3079_ThenRegionEnUS`: `en-US` after the language changes nothing.
#[test]
fn the_session_region_after_a_language_changes_nothing() {
    check(&[
        ("Save(0, '', 0, 1031, 0, 'en-US')", all(K1, 1031)),
        ("Plain('R', 0, 1031, 0, 'en-US')", all(K1, 1031)),
        ("Plain('R', 0, 2057, 0, 'en-US')", all(K0, 2057)),
        ("Plain('R', 0, 3079, 0, 'en-US')", all(K1, 3079)),
        ("Plain('E', 0, 1031, 0, 'en-US')", all(K1, 1031)),
        ("Plain('E', 0, 2057, 0, 'en-US')", all(K0, 2057)),
        ("Plain('E', 0, 3079, 0, 'en-US')", all(K1, 3079)),
        ("Plain('VR', 0, 0, 0, 'en-US')", all(K1, 1031)),
        ("Save(1031, '', 0, 0, 0, 'en-US')", all(K1, 1031)),
    ]);
}

/// `NestedExecute_Pre1031`, `NestedExecuteVariable1031`: the inner run has its language and the outer report keeps its own.
#[test]
fn a_nested_run_has_its_own_language() {
    let nested = |k: &str, l: i32| format!("pre={k}[{l}];get={k}[{l}];outer={K0}[1033];after={K0};");
    check(&[
        ("Nested('R', 0, 1031)", nested(K1, 1031)),
        ("Nested('E', 0, 3079)", nested(K1, 3079)),
        ("Nested('VR', 0, 0)", nested(K1, 1031)),
        ("Nested('VE', 0, 0)", nested(K1, 1031)),
    ]);
}

/// `Language` of the variable after the run that used it: -1 after Run, which leaves a new instance; after RunModal and
/// Execute the last value a trigger or the caller set, also one that changed no formatting.
#[test]
fn the_language_of_a_variable_reads_back_after_its_run() {
    check(&[
        ("After('BR', 0, 0, 0)", "-1".to_string()),
        ("After('BR', 0, 0, 1036)", "-1".to_string()),
        ("After('BM', 0, 0, 0)", "1031".to_string()),
        ("After('BE', 0, 0, 0)", "1031".to_string()),
        ("After('BE', 0, 0, 1036)", "1036".to_string()),
        ("After('M', 0, 0, 0)", "1031".to_string()),
        ("After('E', 2057, 0, 0)", "1031".to_string()),
        ("After('E', 0, 1036, 0)", "1036".to_string()),
        ("After('E', 0, 1036, 2057)", "2057".to_string()),
    ]);
}

/// Business Central runs OnInitReport again on the instance a Run leaves (measured with a constant language only), and the
/// runner does not. A second run and a later assignment are not served either.
#[test]
fn what_is_not_measured_after_a_run_is_refused() {
    for call in ["After('R', 0, 0, 0)", "Again('set')", "Again('run')"] {
        match run(call) {
            Err(Signal::Unsupported(_)) => {}
            other => panic!("{call}: expected a refusal, got {other:?}"),
        }
    }
}

/// The dataset of a SaveAs in 2057 or 3079 while a FormatRegion is in force, or set to `en-US` after it, is not measured.
/// Business Central evaluates the column expression of `ExecuteVariable1031_ColumnExpression` in 1031 and the runner leaves it
/// out (al-runner issue 12591).
#[test]
fn unmeasured_datasets_and_left_out_columns_keep_their_refusal() {
    for (call, needle) in [
        ("Save(0, 'de-DE', 0, 2057, 0, '')", "SaveAs dataset"),
        ("Save(0, '', 0, 2057, 0, 'en-US')", "SaveAs dataset"),
        ("Expr('VR')", "column"),
        ("Expr('VE')", "column"),
    ] {
        match run(call) {
            Err(Signal::Unsupported(m)) if m.contains(needle) => {}
            other => panic!("{call}: expected a refusal containing {needle:?}, got {other:?}"),
        }
    }
}
