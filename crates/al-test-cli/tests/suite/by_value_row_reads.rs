//! Which reads of a later subscriber's by-value copy record assumption `by-value-record-copy`: only those that take a value
//! the first copy did not hold (al-vm `Fields::otherwise`). The first subscriber changed the caller's record, so the second
//! copy holds other values (tests/neighbors/by-value-record-copy, the two-subscriber events).

use super::record_copy_reports::run;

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
    }
    keys { key(PK; Id) { Clustered = true; } key(ByQty; Qty) { } }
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
        end;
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
];

#[test]
fn only_a_read_of_a_value_the_first_copy_did_not_hold_records_the_assumption() {
    let mut src = String::from(SRC);
    src += "codeunit 50103 \"BRR Tests\"\n{\n    Subtype = Test;\n";
    for (change, act, _, _) in CELLS {
        src += &format!(
            "\n    [Test]\n    procedure {change}_{act}()\n    var\n        Row: Record \"BRR Row\";\n        \
            Raiser: Codeunit \"BRR Raiser\";\n        Log: Codeunit \"BRR Log\";\n    begin\n        \
            Row.Id := 1; Row.Txt := 'a'; Row.Qty := 1; Row.Insert();\n        \
            Row.Id := 2; Row.Txt := 'b'; Row.Qty := 2; Row.Insert();\n        Row.Get(1);\n        \
            Log.Start('{change}', '{act}');\n        Raiser.Raise(Row);\n        \
            Error('<' + Log.Answer() + '>');\n    end;\n"
        );
    }
    let got = run(&(src + "}\n"), "BRR Tests");
    let wrong: Vec<_> = (CELLS.iter())
        .filter_map(|(change, act, answer, id)| {
            let name = format!("{change}_{act}");
            let cell = got.iter().find(|(n, ..)| *n == name);
            let right = cell.is_some_and(|(_, outcome, i)| outcome.contains(&format!("<{answer}>")) && i == id);
            (!right).then(|| format!("{name}: {cell:?}, expected {answer:?} {id}"))
        })
        .collect();
    assert!(wrong.is_empty(), "{} cells:\n{}", wrong.len(), wrong.join("\n"));
}
