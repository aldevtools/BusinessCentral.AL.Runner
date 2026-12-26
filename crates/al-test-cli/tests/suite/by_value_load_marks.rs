//! The assumption id of the loaded fields and the SetLoadFields request of a by-value record copy
//! (`by-value-record-copy`): every route of a copy, times the state of the caller's record, times what the callee does.
//! An id is due exactly where the answer is not the one the runner gives without the assumption ([`ANSWERS`]).

use super::record_copy_reports::{dump, run_ids};
use std::collections::HashMap;
use std::fmt::Write;

const OBJECTS: &str = r##"
table 50100 "BLM Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50100 "BLM Log"
{
    SingleInstance = true;

    var
        Act: Text;
        First: Text;
        Last: Integer;
        Turn: Integer;
        Answer: Text;

    procedure Start(NewAct: Text; NewFirst: Text; NewLast: Integer)
    begin
        Act := NewAct;
        First := NewFirst;
        Last := NewLast;
        Turn := 0;
        Answer := 'none';
    end;

    procedure Result(): Text
    begin
        exit(Answer);
    end;

    /// The first subscriber changes the record the event was raised with, the last one uses its own copy.
    procedure Sub(var Given: Record "BLM Row"; var Got: Record "BLM Row")
    begin
        Turn += 1;
        if Turn = Last then
            Use(Got)
        else
            if Turn = 1 then
                case First of
                    'Read':
                        if Given.Qty = 0 then;
                    'NoArgs':
                        Given.SetLoadFields();
                    'Full':
                        begin
                            Given.SetLoadFields();
                            Given.Get(1);
                        end;
                end;
    end;

    procedure Use(var Got: Record "BLM Row")
    var
        Other: Record "BLM Row";
        Taker: Codeunit "BLM Taker";
        Ref: RecordRef;
    begin
        case Act of
            'Ask':
                Ask(Got);
            'Read':
                begin
                    if Got.Qty = 0 then;
                    Ask(Got);
                end;
            'GetReset':
                begin
                    Got.Get(1);
                    Got.Reset();
                    Ask(Got);
                end;
            'ResetGet':
                begin
                    Got.Reset();
                    Got.Get(1);
                    Ask(Got);
                end;
            'NoArgs':
                begin
                    Got.SetLoadFields();
                    Ask(Got);
                end;
            'NoArgsGet':
                begin
                    Got.SetLoadFields();
                    Got.Get(1);
                    Ask(Got);
                end;
            'GetNoArgs':
                begin
                    Got.Get(1);
                    Got.SetLoadFields();
                    Ask(Got);
                end;
            'GetNoteGet':
                begin
                    Got.Get(1);
                    Got.SetLoadFields(Note);
                    Got.Get(1);
                    Ask(Got);
                end;
            'GetNoteFind':
                begin
                    Got.Get(1);
                    Got.SetLoadFields(Note);
                    Got.FindFirst();
                    Ask(Got);
                end;
            'GetClear':
                begin
                    Got.Get(1);
                    Clear(Got);
                    Got.SetLoadFields(Note);
                    Got.Get(1);
                    Ask(Got);
                end;
            'GetAssign':
                begin
                    Got.Get(1);
                    Other := Got;
                    Ask(Other);
                end;
            'GetTake':
                begin
                    Got.Get(1);
                    Other.Get(1);
                    Got := Other;
                    Ask(Got);
                end;
            'GetCopy':
                begin
                    Got.Get(1);
                    Other.Copy(Got);
                    Ask(Other);
                end;
            'CopyGet':
                begin
                    Other.Copy(Got);
                    Other.Get(1);
                    Ask(Other);
                end;
            'GetHand':
                begin
                    Got.Get(1);
                    Taker.Again(Got);
                end;
            'HandGet':
                Taker.GetAgain(Got);
            'GetRef':
                begin
                    Got.Get(1);
                    Ref.GetTable(Got);
                    Answer := Format(Ref.AreFieldsLoaded(2)) + Format(Ref.AreFieldsLoaded(3)) + Format(Ref.AreFieldsLoaded(4));
                end;
            'GetRefBack':
                begin
                    Got.Get(1);
                    Ref.GetTable(Got);
                    Ref.SetTable(Other);
                    Ask(Other);
                end;
            'RefBackGet':
                begin
                    Ref.GetTable(Got);
                    Ref.SetTable(Other);
                    Other.Get(1);
                    Ask(Other);
                end;
            'SetSame':
                Answer := Format(Got.SetLoadFields(Txt));
            'SetNote':
                Answer := Format(Got.SetLoadFields(Note));
            'AddSame':
                Answer := Format(Got.AddLoadFields(Txt));
            'AddNote':
                Answer := Format(Got.AddLoadFields(Note));
            'Base':
                Answer := Format(Got.SetBaseLoadFields());
            'Stale':
                begin
                    Got.Get(1);
                    Other.Get(1);
                    Other.Qty := 9;
                    Other.Modify();
                    Answer := Format(Got.Qty);
                end;
            'StaleModify':
                begin
                    Got.Get(1);
                    Other.Get(1);
                    Other.Qty := 9;
                    Other.Modify();
                    Got.Txt := 'new';
                    if Got.Modify() then;
                    Other.Get(1);
                    Answer := Format(Other.Qty);
                end;
            'StaleRequested':
                begin
                    Got.Get(1);
                    Other.Get(1);
                    Other.Qty := 9;
                    Other.Modify();
                    Answer := Got.Txt + 'x';
                end;
            'ReadStale':
                begin
                    Got.Get(1);
                    if Got.Qty = 0 then;
                    Other.Get(1);
                    Other.Qty := 9;
                    Other.Modify();
                    Answer := Format(Got.Qty);
                end;
            'Gone':
                begin
                    Got.Get(1);
                    Other.Get(1);
                    Other.Delete();
                    Answer := Format(Got.Qty);
                end;
            'RenameGone':
                begin
                    Got.Get(1);
                    Other.Get(1);
                    Other.Delete();
                    if Got.Rename(2) then;
                    Answer := 'renamed';
                end;
            'RefDirtySame':
                begin
                    Got.Get(1);
                    Got.Qty := 0;
                    Ref.GetTable(Got);
                    Answer := Format(Ref.IsDirty());
                end;
            'LoadAssigned':
                begin
                    Got.Get(1);
                    Got.Qty := 5;
                    Answer := Format(Got.LoadFields(Qty));
                    Answer += Format(Got.Qty);
                end;
        end;
    end;

    procedure Ask(var Got: Record "BLM Row")
    begin
        Answer := Format(Got.AreFieldsLoaded(Txt)) + Format(Got.AreFieldsLoaded(Qty)) + Format(Got.AreFieldsLoaded(Note));
    end;
}

interface "BLM Face"
{
    procedure Take(Got: Record "BLM Row");
}

codeunit 50101 "BLM Taker" implements "BLM Face"
{
    procedure Take(Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Use(Got);
    end;

    procedure Again(Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Ask(Got);
    end;

    procedure GetAgain(Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Got.Get(1);
        Log.Ask(Got);
    end;

    procedure Raise(var Given: Record "BLM Row")
    begin
        OnRaise(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Given: Record "BLM Row"; Got: Record "BLM Row")
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BLM Taker", 'OnRaise', '', false, false)]
    local procedure SubOne(var Given: Record "BLM Row"; Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Sub(Given, Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BLM Taker", 'OnRaise', '', false, false)]
    local procedure SubTwo(var Given: Record "BLM Row"; Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Sub(Given, Got);
    end;
}

page 50100 "BLM Page"
{
    SourceTable = "BLM Row";

    procedure Take(Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Use(Got);
    end;

    procedure Raise(var Given: Record "BLM Row")
    begin
        OnRaise(Given, Given);
    end;

    /// The event is raised with a record that is itself a by-value copy.
    procedure RaiseCopy(Given: Record "BLM Row")
    begin
        OnRaise(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Given: Record "BLM Row"; Got: Record "BLM Row")
    begin
    end;
}

report 50100 "BLM Report"
{
    ProcessingOnly = true;

    procedure Take(Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Use(Got);
    end;
}

xmlport 50100 "BLM Port"
{
    schema { textelement(Root) { tableelement(L; "BLM Row") { fieldelement(Id; L.Id) { } } } }

    procedure Take(Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Use(Got);
    end;
}

query 50100 "BLM Query"
{
    elements { dataitem(L; "BLM Row") { column(Id; Id) { } } }

    procedure Take(Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Use(Got);
    end;
}

codeunit 50102 "BLM Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"BLM Page", 'OnRaise', '', false, false)]
    local procedure SubOne(var Given: Record "BLM Row"; Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Sub(Given, Got);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BLM Page", 'OnRaise', '', false, false)]
    local procedure SubTwo(var Given: Record "BLM Row"; Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Sub(Given, Got);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BLM Page", 'OnRaise', '', false, false)]
    local procedure SubThree(var Given: Record "BLM Row"; Got: Record "BLM Row")
    var
        Log: Codeunit "BLM Log";
    begin
        Log.Sub(Given, Got);
    end;
}
"##;

/// What the callee does with its copy (`BLM Log`.Use), in the order of the cells of [`ANSWERS`].
const ACTS: [&str; 32] = [
    "Ask",
    "Read",
    "GetReset",
    "ResetGet",
    "NoArgs",
    "NoArgsGet",
    "GetNoArgs",
    "GetNoteGet",
    "GetNoteFind",
    "GetClear",
    "GetAssign",
    "GetTake",
    "GetCopy",
    "CopyGet",
    "GetHand",
    "HandGet",
    "GetRef",
    "GetRefBack",
    "RefBackGet",
    "SetSame",
    "SetNote",
    "AddSame",
    "AddNote",
    "Base",
    "Stale",
    "StaleModify",
    "StaleRequested",
    "ReadStale",
    "Gone",
    "RenameGone",
    "RefDirtySame",
    "LoadAssigned",
];

/// Name, the call that hands `Row` over, what the first subscriber does, the subscriber that uses its copy.
const ROUTES: [(&str, &str, &str, u8); 17] = [
    ("Codeunit", "Taker.Take(Row)", "", 0),
    ("Interface", "Face.Take(Row)", "", 0),
    ("Page", "Pag.Take(Row)", "", 0),
    ("Report", "Rep.Take(Row)", "", 0),
    ("XmlPort", "Port.Take(Row)", "", 0),
    ("Query", "Que.Take(Row)", "", 0),
    ("CodeunitEvent1", "Taker.Raise(Row)", "", 1),
    ("CodeunitEvent2", "Taker.Raise(Row)", "", 2),
    ("CodeunitEvent2Read", "Taker.Raise(Row)", "Read", 2),
    ("Event1", "Pag.Raise(Row)", "", 1),
    ("Event2", "Pag.Raise(Row)", "", 2),
    ("Event2Read", "Pag.Raise(Row)", "Read", 2),
    ("Event3Full", "Pag.Raise(Row)", "Full", 3),
    ("CopyEvent1", "Pag.RaiseCopy(Row)", "", 1),
    ("CopyEvent2Read", "Pag.RaiseCopy(Row)", "Read", 2),
    ("CopyEvent2NoArgs", "Pag.RaiseCopy(Row)", "NoArgs", 2),
    ("CopyEvent3Full", "Pag.RaiseCopy(Row)", "Full", 3),
];

/// The caller's record before the hand-over.
const STATES: [(&str, &str); 5] = [
    ("None", "Row.Get(1);"),
    ("Pending", "Row.SetLoadFields(Txt);"),
    ("Load", "Row.SetLoadFields(Txt); Row.Get(1);"),
    (
        "LoadFilter",
        "Row.SetLoadFields(Txt); Row.SetRange(Id, 1); Row.FindFirst();",
    ),
    (
        "LoadGroup4",
        "Row.SetLoadFields(Txt); Row.FilterGroup(4); Row.SetRange(Id, 1); Row.FilterGroup(0); Row.FindFirst();",
    ),
];

/// Per route and state the answer to each of [`ACTS`], `Y` and `N` for Yes and No, `-` for a refusal and `!` for an error: the
/// one of the runner without the assumption (main 09b4f41c0f, each test alone; `*` where it marked an id of its own), then
/// after `>` the one of Business Central (28.5 in a container, each test with its own record variable) where it is another
/// one. State `None` was not measured there: the answers stay.
const ANSWERS: [(&str, &str); 11] = [
    (
        "Codeunit_None Interface_None Page_None Report_None XmlPort_None Query_None CodeunitEvent1_None \
         CodeunitEvent2_None CodeunitEvent2Read_None Event1_None Event2_None Event2Read_None Event3Full_None \
         CopyEvent1_None CopyEvent2Read_None CopyEvent2NoArgs_None CopyEvent3Full_None",
        "YYY YYY YYY YYY YYY YYY YYY YYY NNY YYY YYY YYY YYY YYY YYY YYY YYY YYY YYY Y Y N N N 0 0 x 0 0 renamed N Y5",
    ),
    (
        "Codeunit_Pending",
        "NNN NNN YYY YYY NNN YYY YYY YYY NNY YYY YYY YYY YYY YYY YYY YYY YYY YYY YYY Y Y N N N 0 0 x 0 0 renamed N Y5",
    ),
    (
        "Codeunit_Load Codeunit_LoadFilter Interface_LoadFilter CodeunitEvent1_Load CodeunitEvent1_LoadFilter \
         CodeunitEvent1_LoadGroup4 CodeunitEvent2_Load CodeunitEvent2_LoadFilter CodeunitEvent2_LoadGroup4",
        "YNN* YYY* YYY YYY YNN* YYY* YYY* YYY* NNY* YYY YYY YYY* YYY* YYY* YYY* YYY* YYY* YYY* YYY* Y Y N N N* 0 0 \
         x 0 0 renamed N* Y5*",
    ),
    (
        "Codeunit_LoadGroup4 Interface_LoadGroup4 Page_LoadFilter Page_LoadGroup4 Report_LoadFilter \
         Report_LoadGroup4 XmlPort_LoadFilter XmlPort_LoadGroup4 Query_LoadFilter Query_LoadGroup4 Event1_Load \
         Event1_LoadFilter Event1_LoadGroup4 Event2_Load Event2_LoadFilter Event2_LoadGroup4 CopyEvent1_Load \
         CopyEvent1_LoadFilter CopyEvent1_LoadGroup4 CopyEvent2NoArgs_Load CopyEvent2NoArgs_LoadFilter \
         CopyEvent2NoArgs_LoadGroup4",
        "->YNN ->YYY YNN>YYY YYY ->YNN ->YYY ->YYY ->YYY ->NNY ->YYY YNN>YYY ->YYY ->YYY ->YYY ->YYY ->YYY ->YYY \
         ->YYY ->YYY N>Y Y N Y>N ->N 9>0 9>0 x 0 !>0 !>renamed ->N ->Y5",
    ),
    (
        "Interface_Pending Page_Pending XmlPort_Pending Query_Pending",
        "NNN NNN YNN>YYY YYY NNN YYY YNN>YYY YNY>YYY NNY NNY>YYY YNN>YYY YYY YNN>YYY YNN>YYY YNN*>YYY YYY YNN>YYY \
         YNN>YYY YNN*>YYY N>Y Y N Y>N ->N 9>0 9>0 x 0 !>0 !>renamed Y>N ->Y5",
    ),
    (
        "Interface_Load Page_Load Report_Load XmlPort_Load Query_Load",
        "YNN YYY YNN>YYY YYY YNN YYY YNN>YYY YNY>YYY NNY NNY>YYY YNN>YYY YYY YNN>YYY YNN>YYY YNN*>YYY YYY* YNN>YYY \
         YNN>YYY YNN*>YYY N>Y Y N Y>N ->N 9>0 9>0 x 0 !>0 !>renamed Y>N ->Y5",
    ),
    (
        "Report_Pending CodeunitEvent1_Pending CodeunitEvent2_Pending CodeunitEvent2Read_Pending",
        "NNN* NNN* YYY YYY NNN* YYY* YYY* YYY* NNY* YYY YYY YYY* YYY* YYY* YYY* YYY* YYY* YYY* YYY* Y Y N N N* 0 0 \
         x 0 0 renamed N* Y5*",
    ),
    (
        "CodeunitEvent2Read_Load CodeunitEvent2Read_LoadFilter CodeunitEvent2Read_LoadGroup4",
        "YNN*>YYY YYY* YYY YYY YNN*>YYY YYY* YYY* YYY* NNY* YYY YYY YYY* YYY* YYY* YYY* YYY* YYY* YYY* YYY* Y Y N \
         N N* 0 0 x 0 0 renamed N* Y5*",
    ),
    (
        "Event1_Pending Event2_Pending Event2Read_Pending CopyEvent1_Pending CopyEvent2Read_Pending \
         CopyEvent2NoArgs_Pending",
        "->NNN ->NNN YNN>YYY YYY ->NNN ->YYY ->YYY ->YYY ->NNY ->YYY YNN>YYY ->YYY ->YYY ->YYY ->YYY ->YYY ->YYY \
         ->YYY ->YYY N>Y Y N Y>N ->N 9>0 9>0 x 0 !>0 !>renamed ->N ->Y5",
    ),
    (
        "Event2Read_Load Event2Read_LoadFilter Event2Read_LoadGroup4 Event3Full_Load Event3Full_LoadFilter \
         Event3Full_LoadGroup4 CopyEvent2Read_Load CopyEvent2Read_LoadFilter CopyEvent2Read_LoadGroup4 \
         CopyEvent3Full_Load CopyEvent3Full_LoadFilter CopyEvent3Full_LoadGroup4",
        "->YYY ->YYY YNN>YYY YYY ->YYY ->YYY ->YYY ->YYY ->NNY ->YYY YNN>YYY ->YYY ->YYY ->YYY ->YYY ->YYY ->YYY \
         ->YYY ->YYY N>Y Y N Y>N ->N 9>0 9>0 x 0 !>0 !>renamed ->N ->Y5",
    ),
    (
        "Event3Full_Pending CopyEvent3Full_Pending",
        "->YYY ->YYY YYY* YYY ->YYY ->YYY ->YYY ->YYY ->NNY ->YYY YNN>YYY ->YYY ->YYY ->YYY ->YYY ->YYY ->YYY \
         ->YYY ->YYY N>Y Y N Y>N ->N 9>0 9>0 x 0 !>0 !>renamed ->N ->Y5",
    ),
];

fn source() -> String {
    let mut src = String::from(OBJECTS);
    src += "codeunit 50103 \"BLM Tests\"\n{\n    Subtype = Test;\n\n    var\n        Row: Record \"BLM Row\";\n        \
        Taker: Codeunit \"BLM Taker\";\n        Face: Interface \"BLM Face\";\n        Pag: Page \"BLM Page\";\n        \
        Rep: Report \"BLM Report\";\n        Port: XmlPort \"BLM Port\";\n        Que: Query \"BLM Query\";\n        \
        Log: Codeunit \"BLM Log\";\n\n    local procedure Fill()\n    begin\n        Row.Id := 1;\n        \
        Row.Insert();\n        Clear(Row);\n        Face := Taker;\n        SelectLatestVersion();\n    end;\n";
    for (route, call, first, last) in ROUTES {
        for (state, prepare) in STATES {
            for act in ACTS {
                write!(
                    src,
                    "\n    [Test]\n    procedure {route}_{state}_{act}()\n    begin\n        Fill();\n        \
                    Log.Start('{act}', '{first}', {last});\n        {prepare}\n        {call};\n        \
                    Error('<' + Log.Result() + '>');\n    end;\n"
                )
                .expect("a string");
            }
        }
    }
    src + "}\n"
}

/// The answer in a test's outcome, as [`ANSWERS`] writes it.
fn answer(outcome: &str) -> String {
    match outcome.split_once('<').and_then(|(_, rest)| rest.split_once('>')) {
        Some((answer, _)) => answer.replace("Yes", "Y").replace("No", "N"),
        None if outcome.starts_with("NotRun") => "-".into(),
        None => "!".into(),
    }
}

#[test]
fn an_id_where_the_answer_is_another_one_than_without_the_assumption() {
    let got: HashMap<_, _> = (run_ids(&source(), "BLM Tests", |_| {}).into_iter())
        .map(|(name, outcome, ids)| {
            dump("BLM", &name, &answer(&outcome), &ids);
            (name, (answer(&outcome), !ids.is_empty()))
        })
        .collect();
    let mut wrong = Vec::new();
    let mut cells = 0;
    for (records, answers) in ANSWERS {
        for record in records.split_whitespace() {
            for (act, cell) in ACTS.iter().zip(answers.split_whitespace()) {
                let (without, now) = cell.split_once('>').unwrap_or((cell, cell));
                let due = without != now || without.ends_with('*');
                let expected = (now.trim_end_matches('*').to_string(), due);
                let name = format!("{record}_{act}");
                if got[&name] != expected {
                    wrong.push(format!("{name}: {:?}, expected {expected:?}", got[&name]));
                }
                cells += 1;
            }
        }
    }
    assert_eq!(cells, got.len());
    assert!(wrong.is_empty(), "{} cells:\n{}", wrong.len(), wrong.join("\n"));
}
