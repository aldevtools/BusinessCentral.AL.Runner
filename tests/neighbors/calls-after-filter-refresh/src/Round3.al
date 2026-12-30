// Round 3: how often OnAfterGetCurrRecord runs after an action that deletes rows, few rows after the row after Next, an empty
// view after Next, and the calls after an error on the new-row line.
codeunit 77403 "CFR Round3 Tests"
{
    Subtype = Test;

    // 71 rows. The page moves Nexts rows on; the action deletes rows 1..Del and moves rows From..Upto out of the filter.
    local procedure Work(Nexts: Integer; Del: Integer; From: Integer; Upto: Integer; Expected: Text)
    var
        P: TestPage "CFR Work";
        Log: Codeunit "CFR Log";
        I: Integer;
    begin
        Seed(71);
        Log.Plan(Del, From, Upto, 0);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        for I := 1 to Nexts do
            P.Next();
        Log.Clean();
        P.Work.Invoke();
        Shows(Log.Read(), Expected);
    end;

    local procedure Seed(Rows: Integer)
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Rows do begin
            Row."No." := I;
            Row.Batch := 1;
            Row.Insert();
        end;
        Commit();
    end;

    local procedure Open(var P: TestPage "CFR Measured"; Rows: Integer)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
    end;

    local procedure Shows(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1, want %2', Actual, Expected);
    end;

    [Test]
    procedure Delete1()
    begin
        Work(0, 1, 0, -1, 'C2;C2;');
    end;

    [Test]
    procedure Delete4()
    begin
        Work(0, 4, 0, -1, 'C5;C5;C5;C5;C5;');
    end;

    [Test]
    procedure Delete5()
    begin
        Work(0, 5, 0, -1, 'C6;C6;C6;C6;C6;C6;');
    end;

    [Test]
    procedure Delete6()
    begin
        Work(0, 6, 0, -1, 'C7;');
    end;

    [Test]
    procedure Delete15()
    begin
        Work(0, 15, 0, -1, 'C16;');
    end;

    [Test]
    procedure Delete31()
    begin
        Work(0, 31, 0, -1, 'C32;');
    end;

    [Test]
    procedure NextThenDelete1()
    begin
        Work(1, 1, 0, -1, 'C2;');
    end;

    [Test]
    procedure NextThenDelete2()
    begin
        Work(1, 2, 0, -1, 'C3;C3;');
    end;

    [Test]
    procedure NextThenDelete5()
    begin
        Work(1, 5, 0, -1, 'C6;C6;C6;C6;C6;');
    end;

    [Test]
    procedure NextThenDelete31()
    begin
        Work(1, 31, 0, -1, 'C32;');
    end;

    // The refusals. The expected values are those of real BC where a cell has them.
    [Test]
    procedure Delete60_NextRowNotHeld()
    begin
        Work(0, 60, 0, -1, 'C61;C61;');
    end;

    [Test]
    procedure Delete1_Modify4()
    begin
        Work(0, 1, 2, 5, 'C6;C6;');
    end;

    [Test]
    procedure Delete1_Modify6()
    begin
        Work(0, 1, 10, 15, 'C2;');
    end;

    [Test]
    procedure ModifyFirst()
    begin
        Work(0, 0, 1, 1, 'C2;');
    end;

    [Test]
    procedure DeleteThreeFromTheLast()
    begin
        // Not measured.
        Work(0, -3, 0, -1, 'C4;C4;');
    end;

    [Test]
    procedure Next20ThenInsert6()
    var
        P: TestPage "CFR Work";
        Log: Codeunit "CFR Log";
        I: Integer;
    begin
        Seed(41);
        Log.Plan(0, 0, -1, 6);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        for I := 1 to 20 do
            P.Next();
        P.Work.Invoke();
        Shows(P.NoCtl.Value(), '21');
    end;

    [Test]
    procedure EmptyViewAfterNext()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 41);
        P.Next();
        P.BatchCtl.SetValue(3);
        Shows(P.NoCtl.Value(), '0');
        Shows(P.BatchCtl.Value(), '3');
        P.Close();
    end;

    local procedure ErrorValueClose(Rows: Integer; Expected: Text)
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, Rows);
        asserterror P.Fail.Invoke();
        Shows(P.NoCtl.Value(), Expected);
        P.Close();
    end;

    [Test]
    procedure ErrorValueClose_3Rows()
    begin
        ErrorValueClose(3, '0');
    end;

    [Test]
    procedure ErrorValueClose_39Rows()
    begin
        ErrorValueClose(39, '0');
    end;

    [Test]
    procedure ErrorValueClose_41Rows()
    begin
        ErrorValueClose(41, '1');
    end;

    [Test]
    procedure ErrorThenValue_3Rows()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 3);
        asserterror P.Fail.Invoke();
        Shows(P.NoCtl.Value(), '0');
    end;

    [Test]
    procedure ErrorWriteClose_3Rows()
    var
        Row: Record "CFR Row";
        P: TestPage "CFR Measured";
    begin
        // Not measured: a write between the error and Close.
        Open(P, 3);
        asserterror P.Fail.Invoke();
        Row.Get(3);
        Row.Delete();
        P.Close();
    end;
}

codeunit 77404 "CFR Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Del: Integer;
        From: Integer;
        Upto: Integer;
        Ins: Integer;
        High: Integer;

    procedure Plan(NewDel: Integer; NewFrom: Integer; NewUpto: Integer; NewIns: Integer)
    begin
        Del := NewDel;
        From := NewFrom;
        Upto := NewUpto;
        Ins := NewIns;
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line;
    end;

    procedure Clean()
    begin
        Lines := '';
        High := 0;
    end;

    procedure Seen(No: Integer)
    begin
        if No > High then
            High := No;
    end;

    procedure Highest(): Integer
    begin
        exit(High);
    end;

    procedure Read(): Text
    begin
        exit(Lines);
    end;

    // A negative Del deletes the same rows from the last one to the first.
    procedure WriteRows()
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        for I := 1 to Del do begin
            Row.Get(I);
            Row.Delete();
        end;
        for I := -Del downto 1 do begin
            Row.Get(I);
            Row.Delete();
        end;
        for I := From to Upto do begin
            Row.Get(I);
            Row.Batch := 9;
            Row.Modify();
        end;
        for I := 1 to Ins do begin
            Row.Init();
            Row."No." := -I;
            Row.Batch := 1;
            Row.Insert();
        end;
    end;
}

page 77410 "CFR Work"
{
    PageType = List;
    SourceTable = "CFR Row";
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
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                trigger OnAction()
                begin
                    Log.WriteRows();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Seen(Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "CFR Log";
        BatchFilter: Integer;
}
