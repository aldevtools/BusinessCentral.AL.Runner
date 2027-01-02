// Neighbors of the Post arm of assumption guarded-run-consistent-write-db (runner issue 10623, corpus PR 2125 at cd8cd0fed,
// WM_Post_<kind>_<holder><table>_HeldErr). The objects 78400-78413 are the probe's, copied unchanged next to this file.
// The cells of PR 2125 run on the probe's Invoice card (Post action: a table procedure runs the guarded Codeunit.Run on Rec).
// "Served" tests are those cells. Every other test changes ONE fact of them and only runs the shape (its result is not
// measured by any cell, so the test asserts nothing about it): a runner that refuses the shape does not run the test.
//
// Facts changed here, by the steps of the inner codeunit (commit, mf = the mark, ml = its lift, err = Error()):
//   Preview card (the other arm), HeldEnd, LiftedErr, no Commit, two Commits, a Commit after the mark, a second marker table,
//   a use of the marker variable, Rename, record assignment, compound assignment, var write-back, RecordRef.SetTable,
//   Evaluate, a method no cell runs (CalcSums), a run end by a record error, the Order card, a page opened by OpenView,
//   the run called by a page trigger, CommitBehavior Ignore, a run on a copy of Rec.
table 78420 "NB D"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc Kind"; Enum "GWM Kind") { }
        field(2; "No."; Code[20]) { }
        field(3; Name; Text[30]) { }
        field(4; "Date Filter"; Date) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; "Doc Kind", "No.") { Clustered = true; }
    }

    procedure PostAllow()
    begin
        RunOn(Rec);
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure PostIgnore()
    begin
        RunOn(Rec);
    end;

    procedure PostCopy()
    var
        Copy: Record "NB D";
    begin
        Copy := Rec;
        Copy.Name := 'copy';
        RunOn(Copy);
    end;

    local procedure RunOn(var D: Record "NB D")
    var
        Mode: Codeunit "GWM Mode";
        Ok: Boolean;
    begin
        Ok := Codeunit.Run(Codeunit::"NB Inner", D);
        Mode.RunLog('run=' + Format(Ok));
        Mode.RunLog('text=' + GetLastErrorText());
        ClearLastError();
        Error('END');
    end;
}

page 78421 "NB Invoice Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB D";
    SourceTableView = where("Doc Kind" = filter(Invoice));

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Post)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.PostAllow();
                end;
            }
            action(PostIgnore)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.PostIgnore();
                end;
            }
            action(PostCopy)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.PostCopy();
                end;
            }
            action(PostTrigger)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Mode: Codeunit "GWM Mode";
                    Ok: Boolean;
                begin
                    Ok := Codeunit.Run(Codeunit::"NB Inner", Rec);
                    Mode.RunLog('run=' + Format(Ok));
                    Mode.RunLog('text=' + GetLastErrorText());
                    ClearLastError();
                    Error('END');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

page 78422 "NB Order Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB D";
    SourceTableView = where("Doc Kind" = filter(Order));

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Post)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.PostAllow();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

// The marker variables: GlobalV is the mark of the probe (table GWM V), GlobalU a second marker table.
codeunit 78423 "NB GL"
{
    var
        GlobalV: Record "GWM V";
        GlobalU: Record "GWM U";

    procedure Mark()
    begin
        GlobalV.Consistent(false);
    end;

    procedure MarkU()
    begin
        GlobalU.Consistent(false);
    end;

    procedure Lift()
    begin
        GlobalV.Consistent(true);
    end;

    procedure ModifyAllV()
    begin
        GlobalV.ModifyAll(Amount, 8);
    end;

    procedure UseFieldV()
    begin
        GlobalV.Name := 'marker';
    end;

    procedure UseModifyV()
    begin
        GlobalV.Get(1);
        GlobalV.Name := 'marker';
        GlobalV.Modify();
    end;
}

table 78428 "NB K"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; A; Integer) { }
        field(2; B; Integer) { }
    }

    keys
    {
        key(PK; A, B) { Clustered = true; }
    }
}

codeunit 78427 "NB Single"
{
    SingleInstance = true;

    var
        V: Record "GWM V";

    procedure DeleteAllV()
    begin
        V.DeleteAll();
    end;
}

// A codeunit variable held by a SingleInstance codeunit: its global keeps the filter that Preset set before the run.
codeunit 78429 "NB Holder"
{
    var
        V: Record "GWM V";

    procedure Preset()
    begin
        V.SetRange(Amount, 10);
    end;

    procedure DeleteAllV()
    begin
        V.DeleteAll();
    end;
}

codeunit 78430 "NB Keeper"
{
    SingleInstance = true;

    var
        Holder: Codeunit "NB Holder";

    procedure Preset()
    begin
        Holder.Preset();
    end;

    procedure DeleteAllV()
    begin
        Holder.DeleteAllV();
    end;
}

// A holder whose own Rec (TableNo) is of the written table. A procedure cannot name that Rec (corpus must-not-compile
// 3140), so the write is through its declared local.
codeunit 78431 "NB Rec Owner"
{
    TableNo = "GWM V";

    trigger OnRun()
    begin
        Sweep();
    end;

    local procedure Sweep()
    var
        Declared: Record "GWM V";
    begin
        Declared.DeleteAll();
    end;
}

codeunit 78424 "NB Inner"
{
    TableNo = "NB D";

    trigger OnRun()
    var
        Mode: Codeunit "GWM Mode";
        GL: Codeunit "NB GL";
        OpsL: Codeunit "GWM Ops L";
        Single: Codeunit "NB Single";
        Keeper: Codeunit "NB Keeper";
        ParamV: Record "GWM V";
        Step: Text;
        Parts: List of [Text];
    begin
        foreach Step in Mode.GetSteps().Split(',') do
            case Step of
                'commit':
                    Commit();
                'err':
                    Error('inner failed');
                'mf':
                    GL.Mark();
                'ml':
                    GL.Lift();
                'mf2':
                    GL.MarkU();
                'mkfield':
                    GL.UseFieldV();
                'mkmodify':
                    GL.UseModifyV();
                'rassign':
                    RecordAssign();
                'compound':
                    CompoundAssign();
                'eval':
                    EvaluateField();
                'wback':
                    WriteBack();
                'setto':
                    SetTableOf();
                'calc':
                    CalcOf();
                'fassign':
                    FieldAssign();
                'badget':
                    BadGet();
                'owndel':
                    OwnTableDeleteAll();
                'ownmod':
                    OwnTableModifyAll();
                'refdel':
                    RefDeleteAll();
                'validate':
                    ValidateField();
                'transfer':
                    Transfer();
                'delete':
                    DeleteOne();
                'tempdel':
                    TempDeleteAll();
                'param':
                    ParamDeleteAll(ParamV);
                'array':
                    ArrayDeleteAll();
                'errtrig':
                    DeleteAllRaises();
                'mkbefore':
                    GL.ModifyAllV();
                'nonkey':
                    NonKeyFilter();
                'compkey':
                    CompositeKeyDeleteAll();
                'single':
                    Single.DeleteAllV();
                'keeper':
                    Keeper.DeleteAllV();
                'ownrec':
                    Codeunit.Run(Codeunit::"NB Rec Owner", ParamV);
                else begin
                    // w-<kind>-<holder><table>-<pos>, holder L (a local of the codeunit "GWM Ops L") only; table x: isolated storage
                    Parts := Step.Split('-');
                    case CopyStr(Parts.Get(3), 2, 1) of
                        'v':
                            OpsL.DoV(Parts.Get(2), Parts.Get(4));
                        'x':
                            OpsL.DoMisc(Parts.Get(2), Parts.Get(4));
                        else
                            OpsL.DoU(Parts.Get(2), Parts.Get(4));
                    end;
                end;
            end;
    end;

    local procedure CompositeKeyDeleteAll()
    var
        K: Record "NB K";
    begin
        K.DeleteAll();
    end;

    local procedure NonKeyFilter()
    var
        V: Record "GWM V";
    begin
        V.SetRange(Amount, 10);
        V.ModifyAll(Amount, 5);
    end;

    local procedure RecordAssign()
    var
        A: Record "GWM V";
        B: Record "GWM V";
    begin
        A.Get(2);
        B := A;
    end;

    local procedure CompoundAssign()
    var
        A: Record "GWM V";
    begin
        A.Get(2);
        A.Amount += 1;
    end;

    local procedure EvaluateField()
    var
        A: Record "GWM V";
    begin
        A.Get(2);
        Evaluate(A.Amount, '3');
    end;

    local procedure WriteBack()
    var
        A: Record "GWM V";
    begin
        A.Get(2);
        Bump(A.Amount);
    end;

    local procedure Bump(var Value: Decimal)
    begin
        Value := Value + 1;
    end;

    local procedure SetTableOf()
    var
        A: Record "GWM V";
        RecRef: RecordRef;
    begin
        A.Get(2);
        RecRef.GetTable(A);
        RecRef.SetTable(A);
    end;

    local procedure CalcOf()
    var
        A: Record "GWM V";
    begin
        A.CalcSums(Amount);
    end;

    local procedure FieldAssign()
    var
        A: Record "GWM V";
    begin
        A.Get(2);
        A.Name := 'changed';
    end;

    local procedure BadGet()
    var
        A: Record "GWM V";
    begin
        A.Get(999);
    end;

    local procedure OwnTableDeleteAll()
    var
        N: Record "NB D";
    begin
        N.DeleteAll();
    end;

    local procedure OwnTableModifyAll()
    var
        N: Record "NB D";
    begin
        N.SetRange("No.", '1');
        N.ModifyAll(Name, 'own');
    end;

    local procedure RefDeleteAll()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"GWM U");
        RecRef.DeleteAll();
    end;

    local procedure ValidateField()
    var
        A: Record "GWM V";
    begin
        A.Get(2);
        A.Validate(Amount, 3);
    end;

    local procedure Transfer()
    var
        A: Record "GWM V";
        B: Record "GWM V";
    begin
        A.Get(2);
        B.TransferFields(A);
    end;

    local procedure DeleteOne()
    var
        A: Record "GWM V";
    begin
        A.Get(2);
        A.Delete(true);
    end;

    local procedure TempDeleteAll()
    var
        TempA: Record "GWM V" temporary;
    begin
        TempA.DeleteAll();
    end;

    local procedure ParamDeleteAll(var A: Record "GWM V")
    begin
        A.DeleteAll();
    end;

    local procedure ArrayDeleteAll()
    var
        A: array[2] of Record "GWM V";
    begin
        A[1].DeleteAll();
    end;

    local procedure DeleteAllRaises()
    var
        E: Record "NB E";
    begin
        E.DeleteAll(true);
    end;
}

// A table whose OnDelete raises the error that ends the run.
table 78426 "NB E"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Error('inner failed');
    end;
}

codeunit 78425 "NB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "GWM Mode";

    // Rows as the probe seeds them: GWM D (Invoice, 1) i1, (Invoice, 2) i2, (Order, 1) o1 and the same rows of NB D; GWM V and
    // GWM U rows 1 to 4 (Amount 10 and 20), committed.
    local procedure Initialize(Steps: Text)
    var
        X: Record "GWM X";
        V: Record "GWM V";
        U: Record "GWM U";
        D: Record "GWM D";
        N: Record "NB D";
        i: Integer;
    begin
        X.Consistent(true);
        V.Consistent(true);
        U.Consistent(true);
        X.DeleteAll();
        V.DeleteAll();
        U.DeleteAll();
        D.DeleteAll();
        N.DeleteAll();
        InsertDocs(D, N, D."Doc Kind"::Invoice, '1', 'i1');
        InsertDocs(D, N, D."Doc Kind"::Invoice, '2', 'i2');
        InsertDocs(D, N, D."Doc Kind"::Order, '1', 'o1');
        for i := 1 to 4 do begin
            V.Init();
            V.Id := i;
            V.Name := 'v' + Format(i);
            V.Amount := 10;
            V.Insert();
            U.Init();
            U.Id := i;
            U.Name := 'u' + Format(i);
            U.Amount := 20;
            U.Insert();
        end;
        Commit();
        ClearLastError();
        Mode.Set(Steps);
    end;

    local procedure InsertDocs(var D: Record "GWM D"; var N: Record "NB D"; DocKind: Enum "GWM Kind"; No: Code[20]; NewName: Text[30])
    begin
        D.Init();
        D."Doc Kind" := DocKind;
        D."No." := No;
        D.Name := NewName;
        D.Insert();
        N.Init();
        N."Doc Kind" := DocKind;
        N."No." := No;
        N.Name := NewName;
        N.Insert();
    end;

    // The state a Commit makes durable after the run: an unrelated error undoes every write since the last commit.
    local procedure Durable(): Text
    var
        V: Record "GWM V";
        U: Record "GWM U";
        Result: Text;
    begin
        asserterror Error('unrelated');
        ClearLastError();
        if V.FindSet() then
            repeat
                Result += StrSubstNo('%1:%2/%3 ', V.Id, V.Name, V.Amount);
            until V.Next() = 0;
        Result += '|';
        if U.FindSet() then
            repeat
                Result += StrSubstNo('%1:%2/%3 ', U.Id, U.Name, U.Amount);
            until U.Next() = 0;
        exit(Result);
    end;

    local procedure OpenAndInvoke(Card: Text; Action: Text; ByView: Boolean)
    var
        D: Record "GWM D";
        N: Record "NB D";
        ProbeCard: TestPage "GWM Invoice Card";
        InvoiceCard: TestPage "NB Invoice Card";
        OrderCard: TestPage "NB Order Card";
    begin
        case Card of
            'probe':
                begin
                    D.Get(D."Doc Kind"::Invoice, '1');
                    if Action = 'Preview' then begin
                        ProbeCard.Trap();
                        Page.Run(Page::"GWM Invoice Card", D);
                        ProbeCard.Preview.Invoke();
                    end else begin
                        ProbeCard.OpenEdit();
                        ProbeCard.GoToRecord(D);
                        ProbeCard.Post.Invoke();
                    end;
                end;
            'invoice':
                begin
                    N.Get(N."Doc Kind"::Invoice, '1');
                    if ByView then
                        InvoiceCard.OpenView()
                    else
                        InvoiceCard.OpenEdit();
                    InvoiceCard.GoToRecord(N);
                    case Action of
                        'Post':
                            InvoiceCard.Post.Invoke();
                        'PostIgnore':
                            InvoiceCard.PostIgnore.Invoke();
                        'PostCopy':
                            InvoiceCard.PostCopy.Invoke();
                        'PostTrigger':
                            InvoiceCard.PostTrigger.Invoke();
                    end;
                end;
            'order':
                begin
                    N.Get(N."Doc Kind"::Order, '1');
                    OrderCard.OpenEdit();
                    OrderCard.GoToRecord(N);
                    OrderCard.Post.Invoke();
                end;
        end;
        Error('NOT REACHED');
    end;

    // The cell: the run under asserterror, the run log, a later Commit, the durable rows. The caller's Error('END') reaches
    // the test; the run is the guarded Codeunit.Run of the card's Post action.
    local procedure Run(Card: Text; Action: Text; ByView: Boolean; Steps: Text)
    begin
        Initialize(Steps);
        asserterror OpenAndInvoke(Card, Action, ByView);
        Commit();
    end;

    // The one result every HeldErr cell of corpus PR 2125 shares (same on the three measured majors): the run returned false with
    // the inner error, the caller's Error('END') reached the test, the Commit after the run works, every write of the run is undone.
    local procedure AssertHeldErr()
    begin
        if StrPos(Mode.GetRunLog(), 'run=No;text=inner failed;') = 0 then
            Error('run log: %1', Mode.GetRunLog());
        if GetLastErrorText() <> 'END' then
            Error('error: %1', GetLastErrorText());
        if Durable() <> '1:v1/10 2:v2/10 3:v3/10 4:v4/10 |1:u1/20 2:u2/20 3:u3/20 4:u4/20 ' then
            Error('durable: %1', Durable());
    end;

    local procedure Served(Steps: Text)
    begin
        Initialize(Steps);
        asserterror OpenAndInvoke('probe', 'Post', false);
        if GetLastErrorText() <> 'END' then
            Error('error: %1', GetLastErrorText());
        ClearLastError();
        if StrPos(Mode.GetRunLog(), 'run=No;text=inner failed;') = 0 then
            Error('run log: %1', Mode.GetRunLog());
        if Durable() <> '1:v1/10 2:v2/10 3:v3/10 4:v4/10 |1:u1/20 2:u2/20 3:u3/20 4:u4/20 ' then
            Error('durable: %1', Durable());
    end;

    // The Post cells of corpus PR 2125 (probe objects, probe steps). The first is the None control (PINNED by corpus PR 1709).
    [Test]
    procedure Served_None_HeldErr()
    begin
        Served('commit,mf,mf,err');
    end;

    [Test]
    procedure Served_ModifyAll_Local_Marked_HeldErr()
    begin
        Served('commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,w-mall-Lv-a,err');
    end;

    [Test]
    procedure Served_ModifyAllTrigger_Local_Marked_HeldErr()
    begin
        Served('commit,w-mallt-Lv-p,mf,w-mallt-Lv-b,mf,w-mallt-Lv-a,err');
    end;

    [Test]
    procedure Served_DeleteAllTrigger_Local_Other_HeldErr()
    begin
        Served('commit,w-dallt-Lu-p,mf,w-dallt-Lu-b,mf,w-dallt-Lu-a,err');
    end;

    [Test]
    procedure Served_ModifyAllNoFilter_Deep_Marked_HeldErr()
    begin
        Served('commit,mf,w-mallu-Dv-b,mf,w-mallu-Dv-a,err');
    end;

    [Test]
    procedure Served_DeleteAllNoFilter_Deep_Other_HeldErr()
    begin
        Served('commit,mf,w-dallu-Du-b,mf,w-dallu-Du-a,err');
    end;

    // The rest changes one fact of the served cell 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,w-mall-Lv-a,err' and only runs.
    [Test]
    procedure Preview_ModifyAll_Local_Marked_HeldErr()
    begin
        Initialize('startx,w-mall-Lv-p,mf,w-mall-Lv-b,mf,w-mall-Lv-a,err');
        asserterror OpenAndInvoke('probe', 'Preview', false);
    end;

    [Test]
    procedure Post_ModifyAll_HeldEnd()
    begin
        Run('invoice', 'Post', false, 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf');
    end;

    [Test]
    procedure Post_ModifyAll_LiftedErr()
    begin
        Run('invoice', 'Post', false, 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,ml,err');
    end;

    [Test]
    procedure Post_ModifyAll_NoCommit()
    begin
        Run('invoice', 'Post', false, 'w-mall-Lv-p,mf,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_TwoCommits()
    begin
        Run('invoice', 'Post', false, 'commit,commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_CommitAfterMark()
    begin
        Run('invoice', 'Post', false, 'commit,mf,commit,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_SecondMarkerTable()
    begin
        Run('invoice', 'Post', false, 'commit,mf,mf2,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_MarkerFieldWrite()
    begin
        Run('invoice', 'Post', false, 'commit,mf,mkfield,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_MarkerModify()
    begin
        Run('invoice', 'Post', false, 'commit,mf,mkmodify,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_Rename()
    begin
        Run('invoice', 'Post', false, 'commit,mf,w-ren-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_RecordAssign()
    begin
        Run('invoice', 'Post', false, 'commit,mf,rassign,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_CompoundAssign()
    begin
        Run('invoice', 'Post', false, 'commit,mf,compound,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_Evaluate()
    begin
        Run('invoice', 'Post', false, 'commit,mf,eval,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_VarWriteBack()
    begin
        Run('invoice', 'Post', false, 'commit,mf,wback,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_SetTable()
    begin
        Run('invoice', 'Post', false, 'commit,mf,setto,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_CalcSums()
    begin
        Run('invoice', 'Post', false, 'commit,mf,calc,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_FieldAssignOnly()
    begin
        Run('invoice', 'Post', false, 'commit,mf,fassign,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_RunEndsByRecordError()
    begin
        Run('invoice', 'Post', false, 'commit,mf,w-mall-Lv-b,mf,badget');
    end;

    [Test]
    procedure Post_ModifyAll_InvoiceCardOfOwnTable()
    begin
        Run('invoice', 'Post', false, 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,w-mall-Lv-a,err');
        AssertHeldErr();
    end;

    [Test]
    procedure Post_ModifyAll_OrderCard()
    begin
        Run('order', 'Post', false, 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_PageOpenedByOpenView()
    begin
        Run('invoice', 'Post', true, 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_CalledByPageTrigger()
    begin
        Run('invoice', 'PostTrigger', false, 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_CommitBehaviorIgnore()
    begin
        Run('invoice', 'PostIgnore', false, 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_ModifyAll_RunOnCopyOfRec()
    begin
        Run('invoice', 'PostCopy', false, 'commit,w-mall-Lv-p,mf,w-mall-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_TempRecordKinds()
    begin
        Run('invoice', 'Post', false, 'commit,mf,w-tmp-Lv-b,mf,err');
    end;

    [Test]
    procedure Post_IsolatedStorage()
    begin
        Run('invoice', 'Post', false, 'commit,mf,w-iso-Lx-b,mf,err');
    end;

    // The same uses before the first mark (bot review round 1, HIGH 1).
    [Test]
    procedure Before_Rename()
    begin
        Run('invoice', 'Post', false, 'commit,w-ren-Lv-p,mf,mf,err');
    end;

    [Test]
    procedure Before_RecordAssign()
    begin
        Run('invoice', 'Post', false, 'commit,rassign,mf,mf,err');
    end;

    [Test]
    procedure Before_CompoundAssign()
    begin
        Run('invoice', 'Post', false, 'commit,compound,mf,mf,err');
    end;

    [Test]
    procedure Before_Evaluate()
    begin
        Run('invoice', 'Post', false, 'commit,eval,mf,mf,err');
    end;

    [Test]
    procedure Before_VarWriteBack()
    begin
        Run('invoice', 'Post', false, 'commit,wback,mf,mf,err');
    end;

    [Test]
    procedure Before_SetTable()
    begin
        Run('invoice', 'Post', false, 'commit,setto,mf,mf,err');
    end;

    [Test]
    procedure Before_FieldAssign()
    begin
        Run('invoice', 'Post', false, 'commit,fassign,mf,mf,err');
    end;

    [Test]
    procedure Before_IsolatedStorage()
    begin
        Run('invoice', 'Post', false, 'commit,w-iso-Lx-p,mf,mf,err');
    end;

    [Test]
    procedure Before_MarkingVariable()
    begin
        Run('invoice', 'Post', false, 'commit,mkbefore,mf,mf,err');
    end;

    // A filter on another field than the key, and the global of a SingleInstance codeunit: no cell.
    [Test]
    procedure Before_SetRangeNonKey()
    begin
        Run('invoice', 'Post', false, 'commit,nonkey,mf,mf,err');
    end;

    [Test]
    procedure Before_SingleInstanceGlobal()
    begin
        Run('invoice', 'Post', false, 'commit,single,mf,mf,err');
    end;

    // A global that holds a filter at its first use in the run.
    [Test]
    procedure Before_FilterSetOnHeldGlobal()
    var
        Keeper: Codeunit "NB Keeper";
    begin
        Keeper.Preset();
        Run('invoice', 'Post', false, 'commit,mf,keeper,mf,err');
    end;

    // A holder codeunit with a TableNo Rec of the written table.
    [Test]
    procedure Before_TableNoHolderOfTheTable()
    begin
        Run('invoice', 'Post', false, 'commit,mf,ownrec,mf,err');
    end;

    // A written table with a two-field primary key: no cell.
    [Test]
    procedure Before_CompositeKey()
    begin
        Run('invoice', 'Post', false, 'commit,compkey,mf,mf,err');
    end;

    // Number sequences (MED 1).
    [Test]
    procedure Before_NumberSequence()
    begin
        Run('invoice', 'Post', false, 'commit,w-seq-Lx-p,mf,mf,err');
    end;

    [Test]
    procedure Post_NumberSequenceDelete()
    begin
        Run('invoice', 'Post', false, 'commit,w-seqdel-Lx-p,mf,w-seqdel-Lx-b,mf,err');
    end;

    // The table, the trigger and the carrier of the other variable (HIGH 2).
    [Test]
    procedure Post_OwnTableDeleteAll()
    begin
        Run('invoice', 'Post', false, 'commit,mf,owndel,mf,err');
    end;

    [Test]
    procedure Post_OwnTableModifyAll()
    begin
        Run('invoice', 'Post', false, 'commit,mf,ownmod,mf,err');
    end;

    [Test]
    procedure Post_RecordRefDeleteAll()
    begin
        Run('invoice', 'Post', false, 'commit,mf,refdel,mf,err');
    end;

    [Test]
    procedure Post_TempDeleteAll()
    begin
        Run('invoice', 'Post', false, 'commit,mf,tempdel,mf,err');
    end;

    [Test]
    procedure Post_ParameterDeleteAll()
    begin
        Run('invoice', 'Post', false, 'commit,mf,param,mf,err');
    end;

    [Test]
    procedure Post_ArrayDeleteAll()
    begin
        Run('invoice', 'Post', false, 'commit,mf,array,mf,err');
    end;

    [Test]
    procedure Post_DeleteAllTriggerRaises()
    var
        E: Record "NB E";
    begin
        E.DeleteAll();
        E.Id := 1;
        E.Insert();
        Run('invoice', 'Post', false, 'commit,mf,mf,errtrig');
    end;

    // Methods only other cells run (HIGH 3).
    [Test]
    procedure Post_Validate()
    begin
        Run('invoice', 'Post', false, 'commit,mf,validate,mf,err');
    end;

    [Test]
    procedure Post_TransferFields()
    begin
        Run('invoice', 'Post', false, 'commit,mf,transfer,mf,err');
    end;

    [Test]
    procedure Post_DeleteOne()
    begin
        Run('invoice', 'Post', false, 'commit,mf,delete,mf,err');
    end;
}
