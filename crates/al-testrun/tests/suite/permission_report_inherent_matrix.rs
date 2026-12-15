//! The gate of an unlowered session as a table (assumption `report-inherent-permissions-execute`, corpus PR 2136,
//! `corpus-pr2136:"LT RIT Twin Tests"`, tests/al-language/permissions/report-substitute/ReportInherentTwins.al at 9da23f6361): one
//! representative report per kind of `report_features::Starts` and one test per start form and letter (X = InherentPermissions,
//! E = InherentEntitlements, B = both). A start form is served for a kind only where `SERVED` lists it, with the cell that ran that
//! form on a report of that kind; every other form of that kind is refused. A widening of the gate has to change this table.

use super::permission_writes::run_main;
use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions};

/// A report kind: the report body with `{L}` where the property lines go, and whether it has a request page (K2).
struct Kind {
    key: &'static str,
    page: bool,
    body: &'static str,
}

const ITEM: &str = r#"dataset { dataitem(Row; "MX Row") { column(Id; Id) { } } }"#;
const LOG: &str =
    r#"trigger OnPreReport() var Log: Record "MX Log"; begin Log.Name := 'a'; if Log.Insert() then; end;"#;
const RDLC: &str = "rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }";

/// Earlier RDLC (a subset of "LT RIT Main"), the same with an OnInitReport that quits (FIQ), Earlier ProcessingOnly with an item and a
/// request page (like "LT RIT PO"), without an item (the Pin cells), then the kinds of round 6 and 7: StaticRun (P cells), VariableRun
/// (P2), StaticAndVariableRun (C1), StaticSaveXml (R1 to R4, C2, S1).
fn kinds() -> Vec<Kind> {
    let rdlc = format!("UseRequestPage = false; DefaultRenderingLayout = L; {{L}} {ITEM} {RDLC} ");
    vec![
        Kind {
            key: "K1",
            page: false,
            body: leak(format!("{rdlc}{LOG}")),
        },
        Kind {
            key: "K1q",
            page: false,
            body: leak(format!(
                "{rdlc}trigger OnInitReport() begin CurrReport.Quit(); end; {LOG}"
            )),
        },
        Kind {
            key: "K2",
            page: true,
            body: leak(format!(
                "ProcessingOnly = true; {{L}} dataset {{ dataitem(Row; \"MX Row\") {{ }} }} requestpage {{ layout {{ area(Content) {{ field(ReqText; ReqText) {{ ApplicationArea = All; }} }} }} }} var ReqText: Text; {LOG}"
            )),
        },
        Kind {
            key: "K3",
            page: false,
            body: leak(format!("ProcessingOnly = true; UseRequestPage = false; {{L}} {LOG}")),
        },
        Kind {
            key: "K4",
            page: false,
            body: "ProcessingOnly = true; UseRequestPage = false; {L} dataset { dataitem(Row; \"MX Row\") { } } trigger OnPreReport() begin Prep(); end; local procedure Prep() var Log: Record \"MX Log\"; begin Log.Name := 'a'; if Log.Insert() then; end;",
        },
        Kind {
            key: "K5",
            page: false,
            body: "ProcessingOnly = true; {L} trigger OnPreReport() var Log: Record \"MX Log\"; begin Log.Name := Gl; if Log.Insert() then; end; procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end; var Gl: Text[30];",
        },
        Kind {
            key: "K6",
            page: false,
            body: "ProcessingOnly = true; UseRequestPage = false; {L} trigger OnPreReport() begin Prep(); end; procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end; local procedure Prep() var Log: Record \"MX Log\"; begin Log.Name := Gl; if Log.Insert() then; end; var Gl: Text[30];",
        },
        Kind {
            key: "K7",
            page: false,
            body: leak(format!(
                "UseRequestPage = false; DefaultLayout = RDLC; RDLCLayout = './src/Rx.rdlc'; {{L}} {ITEM} {LOG}"
            )),
        },
    ]
}

fn leak(s: String) -> &'static str {
    Box::leak(s.into_boxed_str())
}

/// A start form: the statements after `{R}` is `Report::"<name>"` and `V` a variable of the report. `page`: the form opens the request
/// page of K2 (its test needs the handler).
struct Form {
    name: &'static str,
    page: bool,
    body: &'static str,
}

const FORMS: &[Form] = &[
    Form {
        name: "RunId",
        page: true,
        body: "Report.Run({R});",
    },
    Form {
        name: "RunModalId",
        page: true,
        body: "Report.RunModal({R});",
    },
    Form {
        name: "RunIdFalse",
        page: false,
        body: "Report.Run({R}, false);",
    },
    Form {
        name: "RunModalIdFalse",
        page: false,
        body: "Report.RunModal({R}, false);",
    },
    Form {
        name: "RunIdFalseFalse",
        page: false,
        body: "Report.Run({R}, false, false);",
    },
    Form {
        name: "RunIdFalseFalseRec",
        page: false,
        body: "Report.Run({R}, false, false, Row);",
    },
    Form {
        name: "RunIdTrue",
        page: true,
        body: "Report.Run({R}, true);",
    },
    Form {
        name: "RunSystemPrinter",
        page: false,
        body: "Report.Run({R}, false, true);",
    },
    Form {
        name: "VarRun",
        page: true,
        body: "V.Run();",
    },
    Form {
        name: "VarRunModal",
        page: true,
        body: "V.RunModal();",
    },
    Form {
        name: "VarUrpFalseRun",
        page: false,
        body: "V.UseRequestPage(false); V.Run();",
    },
    Form {
        name: "VarSetViewUrpFalseRun",
        page: false,
        body: "V.SetTableView(Row); V.UseRequestPage(false); V.Run();",
    },
    Form {
        name: "VarProcThenRun",
        page: false,
        body: "V.SetGlobal('a'); V.UseRequestPage(false); V.Run();",
    },
    Form {
        name: "ExecEmpty",
        page: false,
        body: "Report.Execute({R}, '');",
    },
    Form {
        name: "ExecParams",
        page: false,
        body: "Report.Execute({R}, Params);",
    },
    Form {
        name: "ExecRef",
        page: false,
        body: "Ref.GetTable(Row); Report.Execute({R}, '', Ref);",
    },
    Form {
        name: "ExecParamsRef",
        page: false,
        body: "Ref.GetTable(Row); Report.Execute({R}, Params, Ref);",
    },
    Form {
        name: "ExecVarEmpty",
        page: false,
        body: "V.Execute('');",
    },
    Form {
        name: "ExecVarParams",
        page: false,
        body: "V.Execute(Params);",
    },
    Form {
        name: "SaveXmlStatic",
        page: false,
        body: "Res := Report.SaveAs({R}, '', ReportFormat::Xml, OutS);",
    },
    Form {
        name: "SaveXmlRef",
        page: false,
        body: "Ref.GetTable(Row); Res := Report.SaveAs({R}, '', ReportFormat::Xml, OutS, Ref);",
    },
    Form {
        name: "SaveXmlRefDropped",
        page: false,
        body: "Ref.GetTable(Row); Report.SaveAs({R}, '', ReportFormat::Xml, OutS, Ref);",
    },
    Form {
        name: "SaveXmlDropped",
        page: false,
        body: "Report.SaveAs({R}, '', ReportFormat::Xml, OutS);",
    },
    Form {
        name: "SavePdfStatic",
        page: false,
        body: "Res := Report.SaveAs({R}, '', ReportFormat::Pdf, OutS);",
    },
    Form {
        name: "SavePdfParams",
        page: false,
        body: "Res := Report.SaveAs({R}, Params, ReportFormat::Pdf, OutS);",
    },
    Form {
        name: "SaveHtmlStatic",
        page: false,
        body: "Res := Report.SaveAs({R}, '', ReportFormat::Html, OutS);",
    },
    Form {
        name: "SaveWordStatic",
        page: false,
        body: "Res := Report.SaveAs({R}, '', ReportFormat::Word, OutS);",
    },
    Form {
        name: "SaveExcelStatic",
        page: false,
        body: "Res := Report.SaveAs({R}, '', ReportFormat::Excel, OutS);",
    },
    Form {
        name: "SaveXmlVar",
        page: false,
        body: "Res := V.SaveAs('', ReportFormat::Xml, OutS);",
    },
    Form {
        name: "SavePdfVar",
        page: false,
        body: "Res := V.SaveAs('', ReportFormat::Pdf, OutS);",
    },
    Form {
        name: "SaveHtmlVar",
        page: false,
        body: "Res := V.SaveAs('', ReportFormat::Html, OutS);",
    },
    Form {
        name: "SaveWordVar",
        page: false,
        body: "Res := V.SaveAs('', ReportFormat::Word, OutS);",
    },
    Form {
        name: "SaveExcelVar",
        page: false,
        body: "Res := V.SaveAs('', ReportFormat::Excel, OutS);",
    },
    Form {
        name: "RunRequestPageStatic",
        page: true,
        body: "Ans := Report.RunRequestPage({R});",
    },
    Form {
        name: "RunRequestPageParams",
        page: true,
        body: "Ans := Report.RunRequestPage({R}, Params);",
    },
    Form {
        name: "RunRequestPageVar",
        page: true,
        body: "Ans := V.RunRequestPage();",
    },
    Form {
        name: "PrintStatic",
        page: false,
        body: "Report.Print({R}, '');",
    },
    Form {
        name: "PrintVar",
        page: false,
        body: "V.Print('');",
    },
    Form {
        name: "SetTableViewVar",
        page: false,
        body: "V.SetTableView(Row);",
    },
    Form {
        name: "ObjectIdVar",
        page: false,
        body: "Ans := V.ObjectId(false);",
    },
    Form {
        name: "UrpGetter",
        page: false,
        body: "Bl := V.UseRequestPage();",
    },
    Form {
        name: "UrpSetter",
        page: false,
        body: "V.UseRequestPage(false);",
    },
    Form {
        name: "WordXmlPartStatic",
        page: false,
        body: "Ans := Report.WordXmlPart({R});",
    },
    Form {
        name: "WordXmlPartVar",
        page: false,
        body: "Ans := V.WordXmlPart();",
    },
    Form {
        name: "RdlcLayoutVar",
        page: false,
        body: "V.RdlcLayout(InS);",
    },
    Form {
        name: "WordLayoutVar",
        page: false,
        body: "V.WordLayout(InS);",
    },
    Form {
        name: "ExcelLayoutVar",
        page: false,
        body: "V.ExcelLayout(InS);",
    },
    Form {
        name: "DefaultLayoutVar",
        page: false,
        body: "Ans := Format(V.DefaultLayout());",
    },
    Form {
        name: "LanguageVar",
        page: false,
        body: "V.Language(1031); Ans := Format(V.Language());",
    },
    Form {
        name: "FormatRegionVar",
        page: false,
        body: "V.FormatRegion('de-DE'); Ans := V.FormatRegion();",
    },
];

/// One served row: the kind, the start form, the letters it is served for and the cell that ran it (ReportInherentTwins.al at 9da23f6361,
/// the cells' lines of the X, E and B tests; where a form is X only, only that cell exists). Every (kind, form, letter) not listed is refused.
/// A form of a "step" row is served for its letters only as a step of the cells named.
const SERVED: &[(&str, &str, &str, &str)] = &[
    // Earlier, RDLC with an item (Main): every start form of the earlier rounds.
    (
        "K1",
        "RunId",
        "XEB",
        ":2602/:2613/:2624 Run, :2698/:2709/:2720 RunModal",
    ),
    ("K1", "RunModalId", "XEB", ":2698/:2709/:2720"),
    ("K1", "RunIdFalse", "XEB", ":3953/:3963/:3973"),
    ("K1", "RunModalIdFalse", "XEB", ":4043/:4053/:4063"),
    ("K1", "RunIdFalseFalse", "XEB", ":3983/:3993/:4003"),
    ("K1", "RunIdFalseFalseRec", "XEB", ":4013/:4023/:4033"),
    ("K1", "VarRun", "XEB", ":2656/:2666/:2676"),
    ("K1", "VarRunModal", "XEB", ":2753/:2764/:2775"),
    ("K1", "VarUrpFalseRun", "XEB", "step of :3028 (X), :4133/:4143 (E, B)"),
    (
        "K1",
        "VarSetViewUrpFalseRun",
        "XEB",
        ":3028 X, :4133 E, :4143 B, RunModal :4153/:4163/:4173",
    ),
    ("K1", "ExecEmpty", "X", ":2785"),
    ("K1", "ExecParams", "XEB", ":4183 X, :7508/:7518/:7528"),
    ("K1", "ExecRef", "XEB", ":7478/:7488/:7498"),
    ("K1", "ExecParamsRef", "XEB", ":7538/:7548/:7558"),
    ("K1", "ExecVarParams", "X", ":4193"),
    ("K1", "SaveXmlStatic", "XEB", ":2805/:2815/:2825"),
    ("K1", "SaveXmlRef", "X", ":4233"),
    ("K1", "SavePdfStatic", "XEB", ":2865/:2875/:2885"),
    ("K1", "SavePdfParams", "X", ":4223"),
    ("K1", "SaveHtmlStatic", "X", ":2925"),
    ("K1", "SaveWordStatic", "X", ":2945"),
    ("K1", "SaveExcelStatic", "X", ":2965"),
    ("K1", "SaveXmlVar", "XEB", ":2835/:2845/:2855"),
    ("K1", "SavePdfVar", "XEB", ":2895/:2905/:2915"),
    ("K1", "SaveHtmlVar", "X", ":2935"),
    ("K1", "SaveWordVar", "X", ":2955"),
    ("K1", "SaveExcelVar", "X", ":2975"),
    ("K1", "RunRequestPageStatic", "X", ":2986"),
    ("K1", "RunRequestPageVar", "X", ":2997"),
    ("K1", "SetTableViewVar", "XEB", "step of :3018 (X), :4133-:4173"),
    ("K1", "ObjectIdVar", "X", ":3038"),
    ("K1", "UrpGetter", "X", ":3048"),
    ("K1", "UrpSetter", "XEB", "step of :3048 (X), :4133-:4173"),
    ("K1", "WordXmlPartStatic", "X", ":3058"),
    ("K1", "WordXmlPartVar", "X", ":3068"),
    ("K1", "RdlcLayoutVar", "X", ":3108"),
    ("K1", "WordLayoutVar", "X", ":3118"),
    ("K1", "ExcelLayoutVar", "X", ":3128"),
    ("K1", "DefaultLayoutVar", "X", ":4253"),
    ("K1", "LanguageVar", "X", ":3158"),
    ("K1", "FormatRegionVar", "X", ":3158"),
    // Earlier with an OnInitReport that quits: the static starts of FIQ (chain with the forms of Main), no variable start, no SaveAs to a stream.
    ("K1q", "RunId", "XEB", "chain: :2602-:2775 with FIQ :6749/:6759/:6769"),
    ("K1q", "RunModalId", "XEB", "chain: :2698-:2775 with FIQ"),
    ("K1q", "RunIdFalse", "XEB", "FIQ :6749/:6759/:6769"),
    ("K1q", "RunModalIdFalse", "XEB", "chain: :4043-:4063 with FIQ"),
    ("K1q", "RunIdFalseFalse", "XEB", "chain: :3983-:4003 with FIQ"),
    ("K1q", "RunIdFalseFalseRec", "XEB", "chain: :4013-:4033 with FIQ"),
    ("K1q", "ExecEmpty", "XEB", "FIQ :7349/:7359/:7369"),
    ("K1q", "ExecParams", "XEB", "chain: :7508-:7528 with FIQ"),
    ("K1q", "ExecRef", "XEB", "chain: :7478-:7498 with FIQ"),
    ("K1q", "ExecParamsRef", "XEB", "chain: :7538-:7558 with FIQ"),
    ("K1q", "SaveXmlStatic", "XEB", "FIQ :6779/:6789/:6799"),
    ("K1q", "SaveXmlRef", "X", "chain: :4233 with FIQ"),
    ("K1q", "SavePdfStatic", "XEB", "chain: :2865-:2885 with FIQ"),
    ("K1q", "SavePdfParams", "X", "chain: :4223 with FIQ"),
    ("K1q", "SaveWordStatic", "X", "chain: :2945 with FIQ"),
    ("K1q", "SaveExcelStatic", "X", "chain: :2965 with FIQ"),
    ("K1q", "RdlcLayoutVar", "X", "chain: :3108 with FIQ"),
    ("K1q", "WordLayoutVar", "X", "chain: :3118 with FIQ"),
    ("K1q", "ExcelLayoutVar", "X", "chain: :3128 with FIQ"),
    ("K1q", "DefaultLayoutVar", "X", "chain: :4253 with FIQ"),
    ("K1q", "SaveHtmlStatic", "X", "chain: :2925 with FIQ"),
    ("K1q", "WordXmlPartStatic", "X", "chain: :3058 with FIQ"),
    ("K1q", "LanguageVar", "X", "chain: :3158 with FIQ"),
    ("K1q", "FormatRegionVar", "X", "chain: :3158 with FIQ"),
    // Earlier ProcessingOnly with an item and a request page (PO cells).
    ("K2", "RunId", "XEB", ":4747-:4802"),
    ("K2", "RunModalId", "XEB", ":4813-:4868"),
    ("K2", "RunIdFalse", "XEB", ":4878/:4888/:4898"),
    ("K2", "RunModalIdFalse", "XEB", ":4938/:4948/:4958"),
    (
        "K2",
        "RunIdFalseFalseRec",
        "XEB",
        ":4908/:4918/:4928, :4968/:4978/:4988",
    ),
    ("K2", "VarUrpFalseRun", "XEB", "step of :4998-:5048"),
    (
        "K2",
        "VarSetViewUrpFalseRun",
        "XEB",
        ":4998/:5008/:5018, :5028/:5038/:5048",
    ),
    ("K2", "ExecParams", "XEB", ":5058/:5068/:5078"),
    ("K2", "SetTableViewVar", "XEB", "step of :4998-:5048"),
    ("K2", "UrpSetter", "XEB", "step of :4998-:5048"),
    // Earlier ProcessingOnly without an item (Pin cells).
    ("K3", "RunIdFalse", "XEB", ":5088/:5098/:5108"),
    ("K3", "RunModalIdFalse", "XEB", ":5118/:5128/:5138"),
    // StaticRun (P1, P3, P4, P5): Report.Run by id, (Id, false) and, with a request page, (Id).
    (
        "K4",
        "RunIdFalse",
        "XEB",
        "P1 :10771/:10781/:10791, P3 :10832-:10887, P4 :10963-:10983, P5 :10993-:11013",
    ),
    // VariableRun (P2): the procedure first, then UseRequestPage(false) and Run.
    ("K5", "VarProcThenRun", "XEB", "P2 :10801/:10811/:10821"),
    ("K5", "UrpSetter", "XEB", "step of P2 :10801-:10821"),
    // StaticAndVariableRun (C1).
    ("K6", "RunIdFalse", "XEB", "C1_RunIdFalse :12359/:12370/:12381"),
    (
        "K6",
        "VarProcThenRun",
        "XEB",
        "C1_Var_ConfirmYes :12392/:12403/:12414, C1_Var_ConfirmNo :12425/:12436/:12447",
    ),
    ("K6", "UrpSetter", "XEB", "step of C1_Var :12392-:12447"),
    // StaticSaveXml (R1 to R4, C2, S1).
    (
        "K7",
        "SaveXmlStatic",
        "XEB",
        "R1-R4 NoRef :10321-:10761, C2 :12457/:12467/:12477",
    ),
    (
        "K7",
        "SaveXmlRef",
        "XEB",
        "R1-R4 :10291-:10751, C2 :12487/:12497/:12507",
    ),
    (
        "K7",
        "SaveXmlRefDropped",
        "XEB",
        "S1_Plain_ResultDropped :12577/:12587/:12597",
    ),
];

const LETTERS: [(char, &str); 3] = [
    ('X', "InherentPermissions = X;"),
    ('E', "InherentEntitlements = X;"),
    ('B', "InherentPermissions = X; InherentEntitlements = X;"),
];

fn params(name: &str, id: u32) -> String {
    format!(
        r#"<?xml version="1.0" standalone="yes"?><ReportParameters name="{name}" id="{id}"><Options /><DataItems /></ReportParameters>"#
    )
}

/// The app: two tables, one report per kind and letter, one test codeunit per kind and letter with one test per form (K5 and K6 only
/// have the procedure form `VarProcThenRun`).
fn app() -> String {
    let mut out = vec![
        r#"table 53000 "MX Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }"#.to_string(),
        r#"table 53001 "MX Log" { fields { field(1; Name; Text[50]) { } } keys { key(PK; Name) { Clustered = true; } } }"#.to_string(),
    ];
    let (mut rid, mut cid) = (53100u32, 53500u32);
    for k in kinds() {
        for (letter, property) in LETTERS {
            let name = format!("MX {} {letter}", k.key);
            out.push(format!(
                "report {rid} \"{name}\" {{ {} }}",
                k.body.replace("{L}", property)
            ));
            let mut tests = String::new();
            for f in FORMS
                .iter()
                .filter(|f| f.name != "VarProcThenRun" || matches!(k.key, "K5" | "K6"))
            {
                let attrs = if k.page && f.page {
                    "[Test] [HandlerFunctions('PageH')]"
                } else {
                    "[Test]"
                };
                tests.push_str(&format!(
                    "{attrs} procedure {key}_{letter}_{form}() var V: Report \"{name}\"; Row: Record \"MX Row\"; Ref: RecordRef; OutS: OutStream; InS: InStream; Res: Boolean; Bl: Boolean; Ans: Text; Params: Text; begin Row.Id := 1; if Row.Insert() then; Commit(); Row.Data.CreateOutStream(OutS); Params := '{xml}'; Row.SetRange(Id, 1); {body} end; ",
                    key = k.key,
                    form = f.name,
                    xml = params(&name, rid),
                    body = f.body.replace("{R}", &format!("Report::\"{name}\"")),
                ));
            }
            let handler = if k.page {
                format!(
                    "[RequestPageHandler] procedure PageH(var R: TestRequestPage \"{name}\") begin R.OK().Invoke(); end;"
                )
            } else {
                String::new()
            };
            out.push(format!(
                "codeunit {cid} \"MX T {} {letter}\" {{ Subtype = Test; TestPermissions = Disabled; {tests}{handler} }}",
                k.key
            ));
            rid += 1;
            cid += 1;
        }
    }
    out.join("\n")
}

static RUN_LOCK: std::sync::Mutex<()> = std::sync::Mutex::new(());

fn run_app(app: &str) -> CorpusRuntime {
    let _one_at_a_time = RUN_LOCK.lock();
    al_builtins::value::set_born_restricted(false);
    run_main(app, &RunOptions::default())
}

/// The gate served the form for this kind and letter: the start passed it and recorded the assumption. What the run does after it is
/// the twin's (it may fail the way its twin fails, as an `Unhandled UI` of a request page without a handler does, or the runner
/// refuses what it refuses for the twin, such as the layout of a Word file). A refused form is not run and ends with main's text for
/// the report's property; an earlier step of it (a `UseRequestPage(false)` before the refused `Run`) may have recorded the assumption.
fn served(rt: &CorpusRuntime, test: &str) -> bool {
    let r = rt
        .results()
        .iter()
        .find(|r| r.test == test)
        .unwrap_or_else(|| panic!("{test} did not run"));
    let main_text = |why: &str| why.contains("report property") && why.contains("is not supported yet");
    if matches!(&r.outcome, Outcome::NotRun(why) if main_text(why)) {
        return false;
    }
    assert!(
        r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute),
        "{test}: neither refused with main's text nor under the assumption: {:?}",
        r.outcome
    );
    true
}

#[test]
fn every_start_form_is_served_for_the_kinds_and_letters_of_its_cells_and_refused_otherwise() {
    let rt = run_app(&app());
    let mut wrong = Vec::new();
    for k in kinds() {
        for f in FORMS
            .iter()
            .filter(|f| f.name != "VarProcThenRun" || matches!(k.key, "K5" | "K6"))
        {
            let row = SERVED.iter().find(|(key, form, ..)| *key == k.key && *form == f.name);
            for (letter, _) in LETTERS {
                let expected = row.is_some_and(|(_, _, letters, _)| letters.contains(letter));
                let test = format!("{}_{letter}_{}", k.key, f.name);
                if served(&rt, &test) != expected {
                    wrong.push(format!(
                        "{test}: {}",
                        if expected {
                            "refused, a cell served it"
                        } else {
                            "served, no cell of this kind"
                        }
                    ));
                }
            }
        }
    }
    assert!(
        wrong.is_empty(),
        "{} forms differ from the table:\n{}",
        wrong.len(),
        wrong.join("\n")
    );
}
