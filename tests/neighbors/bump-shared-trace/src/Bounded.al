// Two look-alikes of the shared trace whose Add raises on a long line: one with a bounded parameter, one with a
// bounded List element. The close read of the day list is not measured over them, so Close keeps reading nothing.
// Each walker is the cells' walker in Read and DayNo; Find and Next log nothing, so every logged line ('R30') fits.
codeunit 50130 "SH Trace T5"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure Add(Line: Text[5])
    var
        Entry: Record "SH Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Take() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        Clear(Lines);
    end;
}

codeunit 50131 "SH Trace L5"
{
    SingleInstance = true;

    var
        Lines: List of [Text[5]];
        AlsoToTable: Boolean;

    procedure Add(Line: Text)
    var
        Entry: Record "SH Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Take() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        Clear(Lines);
    end;
}

codeunit 50132 "LT CR Day Walker T5"
{
    SingleInstance = true;

    var
        Log: Codeunit "SH Trace T5";
        LastDayNo: Integer;
        StartDayNo: Integer;

    procedure SetDays(NewLastDayNo: Integer; NewStartDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        StartDayNo := NewStartDayNo;
    end;

    procedure DayNo(Day: Date): Integer
    begin
        if Day = 0D then
            exit(0);
        exit(Day - 20291231D);
    end;

    procedure Find(var Row: Record "LT SF Day Row" temporary; var Pos: Date; Which: Text): Boolean
    var
        i: Integer;
        Found: Boolean;
    begin
        if Pos = 0D then
            Pos := 20291231D + StartDayNo;
        for i := 1 to StrLen(Which) do
            if not Found then
                case Which[i] of
                    '=':
                        Found := (Pos >= 20300101D) and (Pos <= 20291231D + LastDayNo);
                    '>':
                        if Pos < 20291231D + LastDayNo then begin
                            Pos := Pos + 1;
                            Found := true;
                        end;
                    '<':
                        if Pos > 20300101D then begin
                            Pos := Pos - 1;
                            Found := true;
                        end;
                    '-':
                        begin
                            Pos := 20300101D;
                            Found := true;
                        end;
                    '+':
                        begin
                            Pos := 20291231D + LastDayNo;
                            Found := true;
                        end;
                end;
        if Found then
            Fill(Row, Pos);
        exit(Found);
    end;

    procedure Next(var Row: Record "LT SF Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        if Row.Day <> Pos then
            Pos := Row.Day;
        Target := Pos + Steps;
        if Target < 20300101D then
            Target := 20300101D;
        if Target > 20291231D + LastDayNo then
            Target := 20291231D + LastDayNo;
        Result := Target - Pos;
        if Result <> 0 then begin
            Pos := Target;
            Fill(Row, Pos);
        end;
        exit(Result);
    end;

    procedure Read(var Row: Record "LT SF Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    local procedure Fill(var Row: Record "LT SF Day Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;
}

codeunit 50133 "LT CR Day Walker L5"
{
    SingleInstance = true;

    var
        Log: Codeunit "SH Trace L5";
        LastDayNo: Integer;
        StartDayNo: Integer;

    procedure SetDays(NewLastDayNo: Integer; NewStartDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        StartDayNo := NewStartDayNo;
    end;

    procedure DayNo(Day: Date): Integer
    begin
        if Day = 0D then
            exit(0);
        exit(Day - 20291231D);
    end;

    procedure Find(var Row: Record "LT SF Day Row" temporary; var Pos: Date; Which: Text): Boolean
    var
        i: Integer;
        Found: Boolean;
    begin
        if Pos = 0D then
            Pos := 20291231D + StartDayNo;
        for i := 1 to StrLen(Which) do
            if not Found then
                case Which[i] of
                    '=':
                        Found := (Pos >= 20300101D) and (Pos <= 20291231D + LastDayNo);
                    '>':
                        if Pos < 20291231D + LastDayNo then begin
                            Pos := Pos + 1;
                            Found := true;
                        end;
                    '<':
                        if Pos > 20300101D then begin
                            Pos := Pos - 1;
                            Found := true;
                        end;
                    '-':
                        begin
                            Pos := 20300101D;
                            Found := true;
                        end;
                    '+':
                        begin
                            Pos := 20291231D + LastDayNo;
                            Found := true;
                        end;
                end;
        if Found then
            Fill(Row, Pos);
        exit(Found);
    end;

    procedure Next(var Row: Record "LT SF Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        if Row.Day <> Pos then
            Pos := Row.Day;
        Target := Pos + Steps;
        if Target < 20300101D then
            Target := 20300101D;
        if Target > 20291231D + LastDayNo then
            Target := 20291231D + LastDayNo;
        Result := Target - Pos;
        if Result <> 0 then begin
            Pos := Target;
            Fill(Row, Pos);
        end;
        exit(Result);
    end;

    procedure Read(var Row: Record "LT SF Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    local procedure Fill(var Row: Record "LT SF Day Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;
}

page 50134 "LT CR Day List T5"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "LT CR Day Walker T5";
        Pos: Date;
}

page 50135 "LT CR Day List L5"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "LT CR Day Walker L5";
        Pos: Date;
}

codeunit 50136 "LT CR Close Read Bounded"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Keeps main's answer: Close logs nothing.
    [Test]
    procedure CR_BoundedParameter_Close()
    var
        List: TestPage "LT CR Day List T5";
        Log: Codeunit "SH Trace T5";
        Walker: Codeunit "LT CR Day Walker T5";
        Observer: Codeunit "Probe Observer";
    begin
        Walker.SetDays(60, 30);
        Observer.Expect('close', '');
        List.OpenView();
        Log.Take();
        List.Close();
        Observer.Observe('close', Log.Take());
        Observer.Verify();
    end;

    [Test]
    procedure CR_BoundedElement_Close()
    var
        List: TestPage "LT CR Day List L5";
        Log: Codeunit "SH Trace L5";
        Walker: Codeunit "LT CR Day Walker L5";
        Observer: Codeunit "Probe Observer";
    begin
        Walker.SetDays(60, 30);
        Observer.Expect('close', '');
        List.OpenView();
        Log.Take();
        List.Close();
        Observer.Observe('close', Log.Take());
        Observer.Verify();
    end;
}
