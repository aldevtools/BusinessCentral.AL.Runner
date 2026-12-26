//! Which reads of a later subscriber's by-value copy record assumption `by-value-record-copy`: only those that take a value
//! the first copy did not hold (al-vm `Fields::otherwise`). The first subscriber changed the caller's record, so the second
//! copy holds other values (tests/neighbors/by-value-record-copy, the two-subscriber events).

use super::record_copy_reports::{dump, run_ids};
use al_builtins::assumptions::Assumption;

const SRC: &str = r##"
table 50100 "BRR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; SameQty; Integer) { FieldClass = FlowField; CalcFormula = count("BRR Row" where(Qty = field(Qty))); }
        field(5; SameTxt; Integer) { FieldClass = FlowField; CalcFormula = count("BRR Row" where(Txt = field(Txt))); }
        field(6; Note; Text[30]) { }
        field(7; Rel; Integer) { TableRelation = if (Qty = const(1)) "BRR Other" else "BRR Row"; }
    }
    keys { key(PK; Id) { Clustered = true; } key(ByQty; Qty) { } }
}

table 50101 "BRR Other"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50100 "BRR Card"
{
    PageType = Card;
    SourceTable = "BRR Row";
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } }
}

report 50100 "BRR Links"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Parent; "BRR Row")
        {
            DataItemTableView = where(Id = const(1));
            dataitem(Child; "BRR Row")
            {
                DataItemLink = Id = field(Qty);
                trigger OnAfterGetRecord()
                begin
                    Found += Format(Child.Id);
                end;
            }
            trigger OnAfterGetRecord()
            begin
                Parent := Saved;
            end;
        }
    }

    var
        Saved: Record "BRR Row";
        Found: Text;

    procedure Give(var From: Record "BRR Row")
    begin
        Saved := From;
    end;

    procedure Answer(): Text
    begin
        exit('children ' + Found);
    end;
}

xmlport 50100 "BRR Export"
{
    Direction = Export;
    schema
    {
        textelement(Root)
        {
            tableelement(Line; "BRR Row")
            {
                SourceTableView = where(Id = const(1));
                fieldelement(Qty; Line.Qty) { }
                trigger OnAfterGetRecord()
                begin
                    Line := Saved;
                end;
            }
        }
    }

    var
        Saved: Record "BRR Row";

    procedure Give(var From: Record "BRR Row")
    begin
        Saved := From;
    end;
}

codeunit 50100 "BRR Log"
{
    SingleInstance = true;

    var
        Act: Text;
        Change: Text;
        Result: Text;
        Turn: Integer;

    procedure Start(NewChange: Text; NewAct: Text)
    begin
        Change := NewChange;
        Act := NewAct;
        Turn := 0;
    end;

    procedure Answer(): Text
    begin
        exit(Result);
    end;

    procedure Handle(var Given: Record "BRR Row"; var Got: Record "BRR Row")
    var
        Other: Record "BRR Row";
        Links: Report "BRR Links";
        Card: Page "BRR Card";
        Ref: RecordRef;
    begin
        Turn += 1;
        if Turn = 1 then begin
            if Change = 'Qty' then
                Given.Qty := 9
            else
                Given.Get(2);
            exit;
        end;
        case Act of
            'ReadQty': Result := Format(Got.Qty);
            'ReadTxt': Result := Got.Txt;
            'FindFirst': begin Got.FindFirst(); Result := Format(Got.Qty); end;
            'FindLast': begin Got.FindLast(); Result := Format(Got.Qty); end;
            'FindSet': begin Got.FindSet(); Got.Next(); Result := Format(Got.Qty); end;
            'FindMinus': begin Got.Find('-'); Result := Format(Got.Qty); end;
            'FindEqual': begin Got.Find('='); Result := Format(Got.Qty); end;
            'Next': begin Got.Next(-1); Result := Format(Got.Qty); end;
            'Filter':
                begin
                    Got.SetCurrentKey(Txt);
                    Got.SetRange(Id, 1);
                    Got.SetFilter(Txt, 'a');
                    Result := Format(Got.Count());
                end;
            'Assign': begin Got.Qty := 5; Result := Format(Got.Qty); end;
            'CopyQty': begin Other := Got; Result := Format(Other.Qty); end;
            'CopyTxt': begin Other := Got; Result := Other.Txt; end;
            'RecordCopyQty': begin Other.Copy(Got); Result := Format(Other.Qty); end;
            'TransferQty': begin Other.TransferFields(Got); Result := Format(Other.Qty); end;
            'TransferTxt': begin Other.TransferFields(Got); Result := Other.Txt; end;
            'RefQty': begin Ref.GetTable(Got); Result := Format(Ref.Field(3).Value); end;
            'RefTxt': begin Ref.GetTable(Got); Result := Format(Ref.Field(2).Value); end;
            'SetTableQty': begin Ref.GetTable(Got); Ref.SetTable(Other); Result := Format(Other.Qty); end;
            'CalcByQty': begin Got.CalcFields(SameQty); Result := Format(Got.SameQty); end;
            'CalcByTxt': begin Got.CalcFields(SameTxt); Result := Format(Got.SameTxt); end;
            'RecordId': Result := Format(Got.RecordId());
            'Position': Result := Got.GetPosition(false);
            'RecFilter': begin Got.SetRecFilter(); Result := Got.GetFilters(); end;
            'TestQty': begin Got.TestField(Qty); Result := 'ok'; end;
            'TestTxt': begin Got.TestField(Txt); Result := 'ok'; end;
            'Modify': begin Got.Modify(); Other.Get(Got.Id); Result := Format(Other.Qty); end;
            'NoteKey': begin if not TryNote(Got) then; Result := GetLastErrorText(); end;
            'NoteIsKey': begin if not TryNoteIs(Got) then; Result := GetLastErrorText(); end;
            'Url':
                begin
                    Other.Get(2);
                    Result := Format(Url(Got) = Url(Other));
                end;
            'RefDirty': begin Ref.GetTable(Got); Result := Format(Ref.IsDirty()); end;
            'RefRecordId': begin Ref.GetTable(Got); Result := Format(Ref.RecordId()); end;
            'RefPosition': begin Ref.GetTable(Got); Result := Ref.GetPosition(false); end;
            'RefRecFilter': begin Ref.GetTable(Got); Ref.SetRecFilter(); Result := Ref.GetFilters(); end;
            'RelationOfRel': Result := Format(Got.Relation(Rel));
            'RefRelation': begin Ref.GetTable(Got); Result := Format(Ref.Field(7).Relation()); end;
            'PageRun': Page.RunModal(Page::"BRR Card", Got);
            'PageSetRecord': begin Card.SetRecord(Got); Card.RunModal(); end;
            'ReportLink': begin Links.Give(Got); Links.Run(); Result := Links.Answer(); end;
            'XmlExport': Result := Exported(Got);
        end;
    end;

    procedure Shown(Value: Text)
    begin
        Result := Value;
    end;

    [TryFunction]
    local procedure TryNote(var Got: Record "BRR Row")
    begin
        Got.TestField(Note);
    end;

    [TryFunction]
    local procedure TryNoteIs(var Got: Record "BRR Row")
    begin
        Got.TestField(Note, 'x');
    end;

    local procedure Url(var Given: Record "BRR Row"): Text
    begin
        exit(GetUrl(ClientType::Web, CompanyName(), ObjectType::Page, Page::"BRR Card", Given));
    end;

    local procedure Exported(var Got: Record "BRR Row") All: Text
    var
        Other: Record "BRR Other";
        Export: XmlPort "BRR Export";
        Into: OutStream;
        From: InStream;
        Part: Text;
    begin
        Other.Data.CreateOutStream(Into);
        Export.Give(Got);
        Export.SetDestination(Into);
        Export.Export();
        Other.Data.CreateInStream(From);
        while not From.EOS() do begin
            From.ReadText(Part);
            All += Part;
        end;
        All := CopyStr(All, StrPos(All, '<Qty>') + 5);
        All := CopyStr(All, 1, StrPos(All, '<') - 1);
    end;
}

codeunit 50101 "BRR Raiser"
{
    procedure Raise(var Given: Record "BRR Row")
    begin
        OnRaise(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Given: Record "BRR Row"; Got: Record "BRR Row")
    begin
    end;
}

codeunit 50102 "BRR Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BRR Raiser", 'OnRaise', '', false, false)]
    local procedure TakeOne(var Given: Record "BRR Row"; Got: Record "BRR Row")
    var
        Log: Codeunit "BRR Log";
    begin
        Log.Handle(Given, Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BRR Raiser", 'OnRaise', '', false, false)]
    local procedure TakeTwo(var Given: Record "BRR Row"; Got: Record "BRR Row")
    var
        Log: Codeunit "BRR Log";
    begin
        Log.Handle(Given, Got);
    end;
}
"##;

/// What the first subscriber changed, the act, its answer, and whether the act takes a value the first copy did not hold.
const CELLS: &[(&str, &str, &str, bool)] = &[
    ("Qty", "ReadQty", "9", true),
    ("Qty", "ReadTxt", "a", false),
    ("Qty", "FindFirst", "1", false),
    ("Qty", "FindLast", "2", false),
    ("Qty", "FindSet", "2", false),
    ("Qty", "FindMinus", "1", false),
    ("Qty", "FindEqual", "1", false),
    ("Qty", "Filter", "1", false),
    ("Qty", "Assign", "5", false),
    ("Qty", "CopyQty", "9", true),
    ("Qty", "CopyTxt", "a", false),
    ("Qty", "RecordCopyQty", "9", true),
    ("Qty", "TransferQty", "9", true),
    ("Qty", "TransferTxt", "a", false),
    ("Qty", "RefQty", "9", true),
    ("Qty", "RefTxt", "a", false),
    ("Qty", "SetTableQty", "9", true),
    ("Qty", "CalcByQty", "0", true),
    ("Qty", "CalcByTxt", "1", false),
    ("Qty", "RecordId", "BRR Row: 1", false),
    ("Qty", "TestQty", "ok", true),
    ("Qty", "TestTxt", "ok", false),
    ("Qty", "Modify", "9", true),
    ("Row", "ReadQty", "2", true),
    ("Row", "FindFirst", "1", false),
    ("Row", "FindEqual", "2", true),
    ("Row", "Next", "1", true),
    ("Row", "Filter", "1", false),
    ("Row", "RecordId", "BRR Row: 2", true),
    ("Row", "Position", "Field1=0(2)", true),
    ("Row", "RecFilter", "Id: 2", true),
    (
        "Qty",
        "NoteKey",
        "Note must have a value in BRR Row: Id=1. It cannot be zero or empty.",
        false,
    ),
    (
        "Row",
        "NoteKey",
        "Note must have a value in BRR Row: Id=2. It cannot be zero or empty.",
        true,
    ),
    (
        "Qty",
        "NoteIsKey",
        "Note must be equal to 'x'  in BRR Row: Id=1. Current value is ''.",
        false,
    ),
    (
        "Row",
        "NoteIsKey",
        "Note must be equal to 'x'  in BRR Row: Id=2. Current value is ''.",
        true,
    ),
    ("Qty", "Url", "No", false),
    ("Row", "Url", "Yes", true),
    ("Qty", "RefDirty", "Yes", true),
    ("Row", "RefDirty", "No", true),
    ("Qty", "RefRecordId", "BRR Row: 1", false),
    ("Row", "RefRecordId", "BRR Row: 2", true),
    ("Row", "RefPosition", "Field1=0(2)", true),
    ("Row", "RefRecFilter", "Id: 2", true),
    ("Qty", "RelationOfRel", "50100", true),
    ("Qty", "RefRelation", "50100", true),
    ("Qty", "PageRun", "1", true),
    ("Row", "PageRun", "2", true),
    ("Row", "PageSetRecord", "2", true),
    ("Qty", "ReportLink", "children ", true),
    ("Row", "ReportLink", "children ", true),
    ("Qty", "XmlExport", "9", true),
    ("Row", "XmlExport", "2", true),
];

#[test]
fn only_a_read_of_a_value_the_first_copy_did_not_hold_records_the_assumption() {
    let mut src = String::from(SRC);
    src += "codeunit 50103 \"BRR Tests\"\n{\n    Subtype = Test;\n";
    for (change, act, _, _) in CELLS {
        let handler = if act.starts_with("Page") {
            "    [HandlerFunctions('Card')]\n"
        } else {
            ""
        };
        src += &format!(
            "\n    [Test]\n{handler}    procedure {change}_{act}()\n    var\n        Row: Record \"BRR Row\";\n        \
            Raiser: Codeunit \"BRR Raiser\";\n        Log: Codeunit \"BRR Log\";\n    begin\n        Row.DeleteAll();\n        \
            Row.Id := 1; Row.Txt := 'a'; Row.Qty := 1; Row.Insert();\n        \
            Row.Id := 2; Row.Txt := 'b'; Row.Qty := 2; Row.Insert();\n        Commit();\n        Row.Get(1);\n        \
            Log.Start('{change}', '{act}');\n        Raiser.Raise(Row);\n        \
            Error('<' + Log.Answer() + '>');\n    end;\n"
        );
    }
    src += "\n    [ModalPageHandler]\n    procedure Card(var Card: TestPage \"BRR Card\")\n    var\n        \
        Log: Codeunit \"BRR Log\";\n    begin\n        Log.Shown(Card.Qty.Value());\n    end;\n}\n";
    let got = run_ids(&src, "BRR Tests", |_| {});
    got.iter().for_each(|(n, o, i)| dump("BRR", n, o, i));
    let wrong: Vec<_> = (CELLS.iter())
        .filter_map(|(change, act, answer, id)| {
            let name = format!("{change}_{act}");
            let cell = got.iter().find(|(n, ..)| *n == name);
            let right = cell.is_some_and(|(_, outcome, ids)| {
                outcome.contains(&format!("<{answer}>")) && ids.contains(&Assumption::ByValueRecordCopy) == *id
            });
            (!right).then(|| format!("{name}: {cell:?}, expected {answer:?} {id}"))
        })
        .collect();
    assert!(wrong.is_empty(), "{} cells:\n{}", wrong.len(), wrong.join("\n"));
}
