// A List that opens on 20 or 21 rows, with a row written between the open's fill and the filter. The page and the traces
// of the OnValidate inserts are those of corpus PR 3115, "LT ORX Tests" (`Opened20_FilterRemoved_*`). The expected values
// here are main's answers: BC's are in differences.tsv.
table 77460 "HFN Split Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 77460 "HFN Split Log"
{
    SingleInstance = true;

    var
        Trace: Text;
        Reading: Boolean;
        FromNo: Integer;
        ToNo: Integer;
        Step: Integer;
        InsertNo: Integer;

    procedure Start(ViewCount: Integer; NewInsertNo: Integer)
    var
        Row: Record "HFN Split Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 11 to 10 + ViewCount do
            Put(I, 1);
        for I := 101 to 160 do
            Put(I, 2);
        Commit();
        Trace := '';
        Reading := false;
        InsertNo := NewInsertNo;
    end;

    procedure InsertNew()
    begin
        if InsertNo <> 0 then
            Put(InsertNo, 1);
        InsertNo := 0;
    end;

    procedure DeleteRow(No: Integer)
    var
        Row: Record "HFN Split Row";
    begin
        Row.Get(No);
        Row.Delete();
    end;

    local procedure Put(No: Integer; Batch: Integer)
    var
        Row: Record "HFN Split Row";
    begin
        Row."No." := No;
        Row.Batch := Batch;
        Row.Insert();
    end;

    // Runs of consecutive rows of OnAfterGetRecord are written as R3-9.
    procedure Read(No: Integer)
    begin
        if Reading then
            if ((Step = 0) and (Abs(No - ToNo) = 1)) or ((Step <> 0) and (No = ToNo + Step)) then begin
                Step := No - ToNo;
                ToNo := No;
                exit;
            end;
        Flush();
        Reading := true;
        FromNo := No;
        ToNo := No;
        Step := 0;
    end;

    local procedure Flush()
    begin
        if not Reading then
            exit;
        Trace += 'R' + Format(FromNo);
        if ToNo <> FromNo then
            Trace += '-' + Format(ToNo);
        Trace += ';';
        Reading := false;
    end;

    procedure Add(T: Text)
    begin
        Flush();
        Trace += T + ';';
    end;

    procedure Get(): Text
    begin
        Flush();
        exit(Trace);
    end;
}

page 77460 "HFN Split List"
{
    PageType = List;
    SourceTable = "HFN Split Row";

    layout
    {
        area(Content)
        {
            field(SelCtl; Sel)
            {
                trigger OnValidate()
                begin
                    Log.Add('V' + Format(Rec."No."));
                    Log.InsertNew();
                    Rec.SetRange(Batch);
                    CurrPage.Update(false);
                    Log.Add('v' + Format(Rec."No."));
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
            action(Look)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Format(Rec."No."));
                end;
            }
            action(Add)
            {
                trigger OnAction()
                begin
                    Log.Add('I');
                    Log.InsertNew();
                end;
            }
            action(Drop)
            {
                trigger OnAction()
                begin
                    Log.Add('D');
                    Log.DeleteRow(31);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        Rec.SetRange(Batch, 1);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Read(Rec."No.");
    end;

    var
        Log: Codeunit "HFN Split Log";
        Sel: Integer;
}

codeunit 77461 "HFN Inserted Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HFN Split Log";

    [Test]
    procedure Opened20_NoInsert()
    begin
        Run(20, 0, '11>11>11 O;R11-30;R11;|F;V11;v11;R11-30;R11;R30;R101-120;=;|A;R11;R11;A11;R11;R11-30;R11;R30;R101-120;=;|X;R11;');
    end;

    [Test]
    procedure Opened20_InsertAfterView()
    begin
        Run(20, 50, '11>11>11 O;R11-30;R11;|F;V11;v11;R11;=;|A;R11;A11;R11;R11-30;R11;=;|X;');
    end;

    [Test]
    procedure Opened20_InsertAtTableEnd()
    begin
        Run(20, 999, '11>11>11 O;R11-30;R11;|F;V11;v11;R11;=;|A;R11;A11;R11;R11-30;R11;=;|X;');
    end;

    [Test]
    procedure Opened20_InsertBeforeFirst()
    begin
        Run(20, 5, '11>11>11 O;R11-30;R11;|F;V11;v11;R11;=;|A;R11;A11;R11;R11-30;R11;R5;=;|X;');
    end;

    [Test]
    procedure Opened20_ActionInsertsAfterView()
    begin
        Before := 'Add';
        Run(20, 50, '11>11>11 O;R11-30;R11;R11;I;R11;R11-30;R11;|F;V11;v11;R11;=;|A;R11;A11;R11;R11-30;R11;=;|X;');
    end;

    [Test]
    procedure Opened20_ActionInsertsBeforeView()
    begin
        Before := 'Add';
        Run(20, 5, '11>11>11 O;R11-30;R11;R11;I;R11;R11-30;R11;R5;|F;V11;v11;R11;=;|A;R11;A11;R11;R11-30;R11;R5;=;|X;');
    end;

    [Test]
    procedure Opened21_ActionDeletesFollowingRow()
    begin
        Before := 'Drop';
        Run(21, 0, '11>11>11 O;R11-30;R11;R11;D;R11;R11-30;R11;|F;V11;v11;R11;=;|A;R11;A11;R11;R11-30;R11;=;|X;');
    end;

    // The test writes the table itself between the open and the filter.
    [Test]
    procedure Opened20_TestInsertsAfterView()
    begin
        Before := 'Insert';
        Run(20, 50, '11>11>11 O;R11-30;R11;|F;V11;v11;R11;=;|A;R11;A11;R11;R11-30;R11;=;|X;');
    end;

    [Test]
    procedure Opened21_TestDeletesFollowingRow()
    begin
        Before := 'Delete';
        Run(21, 0, '11>11>11 O;R11-30;R11;|F;V11;v11;R11;=;|A;R11;A11;R11;R11-30;R11;=;|X;');
    end;

    var
        Before: Text;

    local procedure Run(ViewCount: Integer; InsertNo: Integer; Expected: Text)
    var
        P: TestPage "HFN Split List";
        Out: Text;
        Actual: Text;
    begin
        Log.Start(ViewCount, InsertNo);
        P.OpenEdit();
        Out := P.NoCtl.Value();
        if Before = 'Add' then
            P.Add.Invoke();
        if Before = 'Drop' then
            P.Drop.Invoke();
        if Before = 'Insert' then
            Log.InsertNew();
        if Before = 'Delete' then
            Log.DeleteRow(31);
        Log.Add('|F');
        P.SelCtl.SetValue(1);
        Log.Add('=');
        Out += '>' + P.NoCtl.Value();
        Log.Add('|A');
        P.Look.Invoke();
        Log.Add('=');
        Out += '>' + P.NoCtl.Value();
        Log.Add('|X');
        P.Close();
        Actual := Out + ' ' + Log.Get();
        if Actual <> Expected then
            Error('trace: %1', Actual);
    end;
}
