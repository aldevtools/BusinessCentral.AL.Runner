// GoToKey and Close on the stored list of clause (8) of assumption list-validate-filter-get-record-only, when OnAfterGetRecord
// sets a variable that the header shows, or a field of Rec. Not measured on Business Central; both pages keep the result of main.
page 50160 "WR4 GoTo Variable"
{
    PageType = List;
    SourceTable = "WR4 Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HV; HeaderTxt) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    var
        Log: Codeunit "WR4 Log";
        HeaderTxt: Text;
}

page 50161 "WR4 GoTo RecField"
{
    PageType = List;
    SourceTable = "WR4 Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HV; Rec.Note) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Rec.Note := 'N' + Rec.Tag;
    end;

    var
        Log: Codeunit "WR4 Log";
}

codeunit 50122 "WR4 GoTo Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "WR4 Log";
        Out: Text;
        Wrong: Text;

    // A header control over a variable that OnAfterGetRecord sets.
    [Test]
    procedure GoToVariable()
    begin
        VariableRow(21, 'view', 20, 'open=A1/A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go=A20/A1:|close=:A20');
        VariableRow(21, 'edit', 20, 'open=A1/A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go=A20/A1:|close=:A20');
        VariableRow(45, 'view', 23, 'open=A1/A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go=A23/A40:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|close=:');
        VariableRow(45, 'edit', 44, 'open=A1/A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go=A44/A45:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40 A39 A40 A41 A42 A43 A44 A45|close=:');
        Check();
    end;

    // A header control over a field of Rec that OnAfterGetRecord sets.
    [Test]
    procedure GoToRecField()
    begin
        RecFieldRow(21, 'view', 20, 'open=A1/NA1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go=A20/NA20:|close=:A20');
        RecFieldRow(21, 'edit', 20, 'open=A1/NA1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go=A20/NA20:|close=:A20');
        RecFieldRow(45, 'view', 23, 'open=A1/NA1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go=A23/NA23:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|close=:');
        RecFieldRow(45, 'edit', 44, 'open=A1/NA1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go=A44/NA44:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40 A39 A40 A41 A42 A43 A44 A45|close=:');
        Check();
    end;

    local procedure VariableRow(Rows: Integer; Mode: Text; GoTo: Integer; Expected: Text)
    var
        P: TestPage "WR4 GoTo Variable";
    begin
        Fill(Rows);
        if Mode = 'view' then
            P.OpenView()
        else
            P.OpenEdit();
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        P.GoToKey('P1', GoTo * 10000);
        Note('|go=', P.Tag.Value() + '/' + P.HV.Value());
        P.Close();
        Note('|close=', '');
        Compare('Variable ' + Format(Rows) + ' ' + Mode + ' ' + Format(GoTo), Expected);
    end;

    local procedure RecFieldRow(Rows: Integer; Mode: Text; GoTo: Integer; Expected: Text)
    var
        P: TestPage "WR4 GoTo RecField";
    begin
        Fill(Rows);
        if Mode = 'view' then
            P.OpenView()
        else
            P.OpenEdit();
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        P.GoToKey('P1', GoTo * 10000);
        Note('|go=', P.Tag.Value() + '/' + P.HV.Value());
        P.Close();
        Note('|close=', '');
        Compare('RecField ' + Format(Rows) + ' ' + Mode + ' ' + Format(GoTo), Expected);
    end;

    local procedure Fill(Rows: Integer)
    var
        Line: Record "WR4 Line";
        N: Integer;
    begin
        Line.DeleteAll();
        for N := 1 to Rows do begin
            Line.Init();
            Line."Document No." := 'P1';
            Line."Line No." := N * 10000;
            Line.Tag := 'A' + Format(N);
            Line.Insert();
        end;
        Out := '';
        Log.Take();
    end;

    local procedure Note(Before: Text; Shown: Text)
    begin
        Out += Before + Shown + ':' + Log.Take();
    end;

    local procedure Compare(Name: Text; Expected: Text)
    begin
        if Out <> Expected then
            Wrong += Name + ' GOT ' + Out + '#';
    end;

    local procedure Check()
    var
        Rows: Text;
    begin
        Rows := Wrong;
        Wrong := '';
        if Rows <> '' then
            Error(Rows);
    end;
}
