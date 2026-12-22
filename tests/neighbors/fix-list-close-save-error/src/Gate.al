// One test per choice of the gate that no other test of this app reaches: each keeps main's answer.
table 52180 "NLC GateRow"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "Code") { } }

    trigger OnModify()
    var
        Other: Record "NLC GateRow2";
    begin
        if Rec.Name = 'EMPTY' then
            Error('');
        if Rec.Name = 'DUP' then begin
            Other."Code" := 'X';
            Other.Insert();
            Other.Insert();
        end;
    end;

    trigger OnInsert()
    begin
        Rec.TestField(Note);
    end;
}

table 52181 "NLC GateRow2"
{
    fields { field(1; "Code"; Code[10]) { } }
    keys { key(PK; "Code") { } }
}

page 52182 "NLC GateWs"
{
    PageType = Worksheet;
    SourceTable = "NLC GateRow";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

codeunit 52183 "NLC Gate Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "NLC GateRow";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert(false);
        Commit();
    end;

    local procedure Failing(NewName: Text)
    var
        Row: Record "NLC GateRow";
        P: TestPage "NLC GateWs";
        First: Text;
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        First := GetLastErrorText() + '|' + GetLastErrorCode();
        ClearLastError();
        P.Close();
        Row.Get('R1');
        Error(First + '|' + Row.Name);
    end;

    [Test]
    procedure Worksheet_EmptyError()
    begin
        Failing('EMPTY');
    end;

    [Test]
    procedure Worksheet_DuplicateKeyOnModify()
    begin
        Failing('DUP');
    end;

    [Test]
    procedure Worksheet_TestFieldOnInsert()
    var
        P: TestPage "NLC GateWs";
    begin
        Seed();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        asserterror P.Close();
        Error(GetLastErrorCode());
    end;

    [Test]
    procedure Confirm_CleanRow_Close()
    var
        Row: Record "NLC Row";
        P: TestPage "NLC Confirm";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Close();
        Row.Get('R1');
        Error(Row.Name);
    end;
}
