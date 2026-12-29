codeunit 50160 "HR Move Trace"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Row(Kind: Text; No: Text)
    begin
        Entries += Kind + No + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

table 50160 "HR Ranked Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Rank; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 50160 "HR Ranked"
{
    PageType = List;
    SourceTable = "HR Ranked Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    FilterRows();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(KeepLast)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'Z9';
                    Rec.Batch := 1;
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                end;
            }
            action(KeepOut)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'Z9';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                end;
            }
            action(KeepSecond)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.SetRange(Rank, 2);
                end;
            }
            action(KeepSecondAndThird)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.SetRange(Rank, 2, 3);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
        Trace.Row('R', Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Row('C', Rec."No.");
    end;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    var
        Trace: Codeunit "HR Move Trace";
        BatchFilter: Integer;
}

page 50163 "HR Ranked New"
{
    PageType = List;
    SourceTable = "HR Ranked Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    FilterRows();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(KeepOnlyStored)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'K001A';
                    Rec.Batch := 1;
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.SetRange(Rank, 0);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
        Trace.Row('R', Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Trace.Row('N', Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Row('C', Rec."No.");
    end;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    var
        Trace: Codeunit "HR Move Trace";
        BatchFilter: Integer;
}

page 50161 "HR Typed Quiet"
{
    PageType = List;
    SourceTable = "HR Ranked Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."No." <> '' then
            Rec.Rank := 9;
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    var
        BatchFilter: Integer;
}

page 50162 "HR Typed XRec"
{
    PageType = List;
    SourceTable = "HR Ranked Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if xRec."No." <> '' then
            Rec.Rank := 9;
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    var
        BatchFilter: Integer;
}

codeunit 50161 "HR Move Tests"
{
    Subtype = Test;

    [Test]
    procedure TypedValueAfterNew_NoCodeSeesTheStartRow()
    var
        P: TestPage "HR Typed Quiet";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.New();
        P.NoteCtl.SetValue('zz');
        P.Close();
        Check(Stored(), '=zz;K001=;K002=;');
    end;

    [Test]
    procedure TypedValueAfterNew_ARowTriggerNamesXRec()
    var
        P: TestPage "HR Typed XRec";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.New();
        P.NoteCtl.SetValue('zz');
        P.Close();
        Check(Stored(), '=zz;K001=;K002=;');
    end;

    [Test]
    procedure PreviousFromTheStoredRow()
    var
        P: TestPage "HR Ranked";
        Trace: Codeunit "HR Move Trace";
    begin
        Seed(1);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepLast.Invoke();
        Trace.Take();
        P.Previous();
        Check(P.NoCtl.Value() + ':' + Trace.Take(), 'K003:RK003;RK003;CK003;');
    end;

    [Test]
    procedure FirstAfterAModifyOfARowThatStays()
    var
        P: TestPage "HR Ranked";
        Row: Record "HR Ranked Row";
        Trace: Codeunit "HR Move Trace";
    begin
        Seed(1);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepSecond.Invoke();
        Row.Get('K002');
        Row.Note := 'm';
        Row.Modify();
        Trace.Take();
        P.First();
        Check(P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Trace.Take(), 'K002/m:RK001;RK002;RK002;CK002;');
    end;

    [Test]
    procedure NextOntoARowAfterADrop()
    var
        P: TestPage "HR Ranked";
        Trace: Codeunit "HR Move Trace";
        Moved: Boolean;
    begin
        Seed(1);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepSecondAndThird.Invoke();
        P.First();
        Trace.Take();
        Moved := P.Next();
        Check(Format(Moved) + P.NoCtl.Value() + ':' + Trace.Take(), 'YesK003:RK003;RK003;CK003;');
    end;

    [Test]
    procedure FirstDropsToARow_TheNextRowStays()
    var
        P: TestPage "HR Ranked";
        Trace: Codeunit "HR Move Trace";
    begin
        Seed(1);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepSecondAndThird.Invoke();
        Trace.Take();
        P.First();
        Check(P.NoCtl.Value() + ':' + Trace.Take(), 'K002:RK001;RK002;RK002;CK002;');
    end;

    [Test]
    procedure FirstDropsThreeRowsToTheStoredRow()
    var
        P: TestPage "HR Ranked New";
        Trace: Codeunit "HR Move Trace";
    begin
        Seed(1);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepOnlyStored.Invoke();
        Trace.Take();
        P.First();
        Check(P.NoCtl.Value() + ':' + Trace.Take(), 'K001A:RK001;RK002;RK003;RK001A;RK001A;CK001A;');
    end;

    [Test]
    procedure PreviousAtTheTopAfterADrop()
    var
        P: TestPage "HR Ranked";
        Moved: Boolean;
    begin
        Seed(1);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepSecond.Invoke();
        P.First();
        Moved := P.Previous();
        Check(Format(Moved) + P.NoCtl.Value(), 'NoK002');
    end;

    local procedure Seed(Batch: Integer)
    var
        Row: Record "HR Ranked Row";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := Batch;
        for I := 1 to 2 + Batch mod 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Rank := I;
            Row.Insert();
        end;
    end;

    local procedure Stored() Result: Text
    var
        Row: Record "HR Ranked Row";
    begin
        if Row.FindSet() then
            repeat
                Result += Row."No." + '=' + Row.Note + ';';
            until Row.Next() = 0;
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;
}
