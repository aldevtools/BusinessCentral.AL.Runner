// Neighbors of review rounds 5 to 7 of runner PR 9719 (round 7: uses of variables that never mark; the other
// objects are the round-3 app's) (corpus PR 1709 at 3c4f215ee, ConsistentGuardedRunPreviewArgs.al, copied
// unchanged next to this file). The cells hand the page's Rec on through Variant parameters to a subscriber that copies it;
// every variable that marks and lifts is a declared local of the step procedure (or a holder's global) that no method used,
// or, in the two-row cell, one that did Init, field assignments and Insert, and it lifts on the row it set with. Each test
// here changes one of those facts.
table 50140 "SGV D"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc Kind"; Enum "GRV Kind") { }
        field(2; "No."; Code[20]) { }
        field(3; Name; Text[30]) { }
        field(4; "Date Filter"; Date) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; "Doc Kind", "No.") { Clustered = true; }
    }

    // The probe's SendToPosting shape, with an inner codeunit that runs the steps of SGV Steps.
    procedure SendToPosting()
    var
        Mode: Codeunit "GRV Mode";
        Ok: Boolean;
    begin
        Ok := Codeunit.Run(Codeunit::"SGV Inner RD", Rec);
        Mode.Log('run=' + Format(Ok));
        Error('END');
    end;
}

// A table whose own procedure marks and lifts its table twice on its implicit Rec.
table 50141 "SGV W"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure LiftTwice()
    var
        Dummy: Record "SGV W";
    begin
        Consistent(false);
        Consistent(true);
        Consistent(false);
        Consistent(true);
        Dummy.Id := 0;
    end;
}

// The probe's steps plus: nwa = a field write on WA; cwb = WB.ChangeCompany to the own company; swa = WA.SetRange(Id, 1);
// mwa = WA.Modify(); hna = a field write on HA's global W; gwa, vwa, kwa = a compound write, a var argument's write-back
// and an Evaluate into WA.Name; awa = WA := WC; nya, nyc = a field write on YA, YC; qwa, qvwb = FieldRef.Value on WA and
// FieldRef.Validate on WB through a RecordRef, written back with RecordRef.SetTable.
codeunit 50142 "SGV Steps"
{
    procedure DoSteps()
    var
        Mode: Codeunit "GRV Mode";
        YA: Record "GRV Y";
        YC: Record "GRV Y";
        ZN: Record "GRV Y";
        WA: Record "GRV W";
        WB: Record "GRV W";
        WC: Record "GRV W";
        RR: RecordRef;
        FR: FieldRef;
        HA: Codeunit "SGV Holder";
        HB: Codeunit "SGV Holder";
        ZM: Record "GRV Y";
        TZ: Record "GRV Y" temporary;
        TB: Record "SGV B" temporary;
        BA: Record "SGV B";
        BC: Record "SGV B";
        OS: OutStream;
        Step: Text;
    begin
        foreach Step in Mode.GetSteps().Split(',') do
            case Step of
                'startx':
                    StartX();
                'fya':
                    YA.Consistent(false);
                'fyc':
                    YC.Consistent(false);
                'fwa':
                    WA.Consistent(false);
                'twa':
                    WA.Consistent(true);
                'fwb':
                    WB.Consistent(false);
                'twb':
                    WB.Consistent(true);
                'iwa1':
                    InsertW(WA, 1);
                'iwb2':
                    InsertW(WB, 2);
                'nwa':
                    WA.Name := 'x';
                'gwa':
                    WA.Name += 'y';
                'awa':
                    WA := WC;
                'vwa':
                    SetText(WA.Name);
                'kwa':
                    Evaluate(WA.Name, 'e');
                'nya':
                    YA.Name := 'x';
                'nyc':
                    YC.Name := 'x';
                'qwa':
                    begin
                        RR.GetTable(WA);
                        RR.Field(2).Value := 'r';
                        RR.SetTable(WA);
                    end;
                'qvwb':
                    begin
                        RR.GetTable(WB);
                        FR := RR.Field(2);
                        FR.Validate('q');
                        RR.SetTable(WB);
                    end;
                'cwb':
                    WB.ChangeCompany(CompanyName());
                'swa':
                    WA.SetRange(Id, 1);
                'mwa':
                    WA.Modify();
                'rwa':
                    WA.Rename(9);
                'lwa':
                    WA.LockTable();
                'lwb':
                    WB.LockTable();
                'lya':
                    YA.LockTable();
                'lyc':
                    YC.LockTable();
                'lzn':
                    ZN.LockTable();
                'hla':
                    HA.LockW();
                'ewa':
                    if WA.IsEmpty() then;
                'hfa':
                    HA.Mark();
                'hta':
                    HA.Lift();
                'hna':
                    HA.Write();
                'hfb':
                    HB.Mark();
                'htb':
                    HB.Lift();
                'commit':
                    Commit();
                'err':
                    Error('inner failed');
                'ferr':
                    begin
                        YA.Get(1);
                        YA.FieldError(Name);
                    end;
                // Round 7: uses of variables that never mark (ZN, ZM, TZ, TB of DoSteps, W of a holder).
                'gzn':
                    ZN.Get(1);
                'nzn':
                    ZN.Name := 'x';
                'czn':
                    ZN.CalcFields(Name);
                'kzn':
                    ZN.SetLoadFields(Name);
                'rzn':
                    begin
                        ZN.Get(1);
                        ZN.Rename(7);
                    end;
                'fsn':
                    if ZN.FindSet(true) then;
                'izt':
                    begin
                        TZ.Init();
                        TZ.Id := 5;
                        TZ.Insert();
                    end;
                'gzc':
                    ZN.Name += 'c';
                'azn':
                    ZN := ZM;
                'hrg':
                    HA.ReadW();
                'otb':
                    TB.Blob.CreateOutStream(OS);
                'oba':
                    BA.Blob.CreateOutStream(OS);
                'fba':
                    BA.Consistent(false);
                'fbc':
                    BC.Consistent(false);
                'owt':
                    OS.WriteText('x');
            end;
    end;

    local procedure SetText(var T: Text[30])
    begin
        T := 'v';
    end;

    local procedure InsertW(var W: Record "GRV W"; Id: Integer)
    begin
        W.Init();
        W.Id := Id;
        W.Name := 'w';
        W.Insert();
    end;

    local procedure StartX()
    var
        X: Record "GRV X";
    begin
        X.Init();
        X.Id := 50;
        X.Name := 'state';
        X.Insert();
        X.Consistent(false);
    end;
}

// The probe's GRV W Holder plus a field write on its global.
codeunit 50143 "SGV Holder"
{
    var
        W: Record "GRV W";

    procedure Mark()
    begin
        W.Consistent(false);
    end;

    procedure Lift()
    begin
        W.Consistent(true);
    end;

    procedure Write()
    begin
        W.Name := 'x';
    end;

    procedure LockW()
    begin
        W.LockTable();
    end;

    procedure ReadW()
    begin
        if W.IsEmpty() then;
    end;
}

// A table with a Blob field (round 7: a stream write after the marks).
table 50156 "SGV B"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Blob; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// The inner codeunit for GRV D: with a first step tp, pg, nr or ar its OnRun first marks and lifts twice
// through the table procedure LiftTwice on its own local, a page's procedure, a nested Codeunit.Run or an array element.
codeunit 50144 "SGV Inner D"
{
    TableNo = "GRV D";

    trigger OnRun()
    var
        Mode: Codeunit "GRV Mode";
        Steps: Codeunit "SGV Steps";
        W: Record "SGV W";
        StepsPage: Page "SGV Steps Page";
        ArraySteps: Codeunit "SGV Array Steps";
    begin
        if Mode.GetSteps().StartsWith('tp,') then
            W.LiftTwice();
        if Mode.GetSteps().StartsWith('pg,') then
            StepsPage.LiftTwice();
        if Mode.GetSteps().StartsWith('nr,') then
            Codeunit.Run(Codeunit::"SGV Nested Run");
        if Mode.GetSteps().StartsWith('ar,') then
            ArraySteps.LiftTwice();
        Steps.DoSteps();
    end;
}

codeunit 50145 "SGV Inner RD"
{
    TableNo = "SGV D";

    trigger OnRun()
    var
        Steps: Codeunit "SGV Steps";
    begin
        Steps.DoSteps();
    end;
}

// The probe's preview flow (CommitBehavior Error, an event with Variant parameters, a bound subscriber that copies RecVar).
codeunit 50146 "SGV Preview"
{
    [CommitBehavior(CommitBehavior::Error)]
    procedure Preview(Subscriber: Variant; RecVar: Variant)
    var
        Mode: Codeunit "GRV Mode";
        Result: Boolean;
    begin
        OnRunPreview(Result, Subscriber, RecVar);
        Mode.Log('run=' + Format(Result));
        Error('END');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;
}

codeunit 50147 "SGV YesNo"
{
    EventSubscriberInstance = Manual;

    procedure Preview(var D: Record "GRV D")
    var
        SPreview: Codeunit "SGV Preview";
        YesNo: Codeunit "SGV YesNo";
    begin
        BindSubscription(YesNo);
        SPreview.Preview(YesNo, D);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SGV Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        D: Record "GRV D";
        Inner: Codeunit "SGV Inner D";
    begin
        D.Copy(RecVar);
        Result := Inner.Run(D);
    end;
}

// The preview flow without a Variant: the publisher and the subscriber take the record as a var Record parameter.
codeunit 50148 "SGV Var Preview"
{
    [CommitBehavior(CommitBehavior::Error)]
    procedure Preview(var D: Record "GRV D")
    var
        Mode: Codeunit "GRV Mode";
        Sub: Codeunit "SGV Var Sub";
        Result: Boolean;
    begin
        BindSubscription(Sub);
        OnRunPreview(Result, D);
        Mode.Log('run=' + Format(Result));
        Error('END');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunPreview(var Result: Boolean; var D: Record "GRV D")
    begin
    end;
}

codeunit 50149 "SGV Var Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SGV Var Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; var D: Record "GRV D")
    var
        Inner: Codeunit "SGV Inner D";
    begin
        Result := Inner.Run(D);
    end;
}

page 50150 "SGV Order Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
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
            action(Preview)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    YesNo: Codeunit "SGV YesNo";
                begin
                    YesNo.Preview(Rec);
                end;
            }
            // The action copies Rec and hands the copy on as a var Record (no Variant parameter).
            action(CopyPreview)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    D: Record "GRV D";
                    VarPreview: Codeunit "SGV Var Preview";
                begin
                    D.Copy(Rec);
                    VarPreview.Preview(D);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

page 50151 "SGV Invoice Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
    SourceTableView = where("Doc Kind" = filter(Invoice));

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
            action(Preview)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    YesNo: Codeunit "SGV YesNo";
                begin
                    YesNo.Preview(Rec);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

page 50152 "SGV RD Invoice Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "SGV D";
    SourceTableView = where("Doc Kind" = filter(Invoice));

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
                    Rec.SendToPosting();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

// A page without a source table whose procedure marks and lifts twice on its own declared local.
page 50154 "SGV Steps Page"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;

    procedure LiftTwice()
    var
        WA: Record "GRV W";
    begin
        WA.Consistent(false);
        WA.Consistent(true);
        WA.Consistent(false);
        WA.Consistent(true);
    end;
}

// A codeunit whose OnRun trigger marks and lifts twice on its own declared local.
codeunit 50155 "SGV Nested Run"
{
    trigger OnRun()
    var
        WA: Record "GRV W";
    begin
        WA.Consistent(false);
        WA.Consistent(true);
        WA.Consistent(false);
        WA.Consistent(true);
    end;
}

// A codeunit procedure that declares a local and a local array of GRV W and marks and lifts twice on an element.
codeunit 50139 "SGV Array Steps"
{
    procedure LiftTwice()
    var
        WA: Record "GRV W";
        WR: array[2] of Record "GRV W";
    begin
        WR[1].Consistent(false);
        WR[1].Consistent(true);
        WR[1].Consistent(false);
        WR[1].Consistent(true);
        WA.Id := 0;
    end;
}

codeunit 50153 "SGV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "GRV Mode";

    local procedure Initialize(Steps: Text)
    var
        X: Record "GRV X";
        Y: Record "GRV Y";
        W: Record "GRV W";
        SW: Record "SGV W";
        D: Record "GRV D";
        SD: Record "SGV D";
    begin
        X.Consistent(true);
        Y.Consistent(true);
        W.Consistent(true);
        SW.Consistent(true);
        X.DeleteAll();
        Y.DeleteAll();
        W.DeleteAll();
        SW.DeleteAll();
        D.DeleteAll();
        SD.DeleteAll();
        D.Init();
        D."Doc Kind" := D."Doc Kind"::Order;
        D."No." := '1';
        D.Insert();
        D."Doc Kind" := D."Doc Kind"::Invoice;
        D.Insert();
        SD.Init();
        SD."Doc Kind" := SD."Doc Kind"::Invoice;
        SD."No." := '1';
        SD.Insert();
        Y.Init();
        Y.Id := 1;
        Y.Name := 'y1';
        Y.Insert();
        Commit();
        ClearLastError();
        Mode.Set(Steps, 'd');
    end;

    // The run returned false and the caller's Error('END') reached the test.
    local procedure AssertRunFalse()
    begin
        if StrPos(Mode.GetLog(), 'run=No') = 0 then
            Error('run did not return false: %1', Mode.GetLog());
    end;

    local procedure PreviewOrder(Steps: Text)
    var
        Card: TestPage "SGV Order Card";
        D: Record "GRV D";
    begin
        Initialize(Steps);
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"SGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    local procedure PreviewInvoice(Steps: Text)
    var
        Card: TestPage "SGV Invoice Card";
        D: Record "GRV D";
    begin
        Initialize(Steps);
        D.Get(D."Doc Kind"::Invoice, '1');
        Card.Trap();
        Page.Run(Page::"SGV Invoice Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    // A record method on a variable after its last Consistent call: refused on main (the run ends with marks) and refused
    // here until a probe measures it.
    [Test]
    procedure Doc_Order_TwoVarsLockTableAfterLift()
    begin
        PreviewOrder('startx,fwa,twa,lwa,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_TwoVarsLockTableAfterLastLift()
    begin
        PreviewOrder('startx,fwa,twa,fwb,twb,lwb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_LiftedTwiceLockTableAfterLastLift()
    begin
        PreviewOrder('startx,fwa,twa,fwa,twa,lwa,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_TwoHoldersLockTableAfterLift()
    begin
        PreviewOrder('startx,hfa,hta,hla,hfb,htb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_AgainLockTableOnSetter()
    begin
        // The setter of an end mark (no lift).
        PreviewOrder('startx,fya,fyc,lya,err');
    end;

    [Test]
    procedure Doc_Order_AgainLockTableOnAgainVariable()
    begin
        // The variable that marked the end mark again (no lift).
        PreviewOrder('startx,fya,fyc,lyc,err');
    end;

    [Test]
    procedure Post_InvoiceCard_LockTableAfterLift()
    var
        Card: TestPage "SGV RD Invoice Card";
        SD: Record "SGV D";
    begin
        Initialize('commit,fwa,twa,lwa,fwb,ferr');
        SD.Get(SD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(SD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InvoiceCard_LockTableOnEndSetter()
    var
        Card: TestPage "SGV RD Invoice Card";
        SD: Record "SGV D";
    begin
        Initialize('commit,fwa,twa,fwb,lwb,ferr');
        SD.Get(SD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(SD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    // A record method on a variable that never calls Consistent.
    [Test]
    procedure Doc_Order_TwoVarsLockTableOnOtherVariable()
    begin
        PreviewOrder('startx,fwa,twa,lzn,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_AgainLockTableOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,lzn,err');
    end;

    // A field write on a variable after its last Consistent call.
    [Test]
    procedure Doc_Order_TwoVarsWriteAfterLift()
    begin
        PreviewOrder('startx,fwa,twa,nwa,fwb,twb,fya,fyc,err');
    end;

    // A field write on a variable after its last Consistent call (round 6): the := path, a compound assignment, a var
    // argument's write-back, Evaluate, a record assignment, and the FieldRef path (FieldRef.Value and FieldRef.Validate on
    // a RecordRef copy, written back by RecordRef.SetTable). Refused on main (the run ends with marks) and refused here.
    [Test]
    procedure Doc_Order_TwoVarsCompoundWriteAfterLift()
    begin
        PreviewOrder('startx,fwa,twa,gwa,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_TwoVarsVarArgWriteAfterLift()
    begin
        PreviewOrder('startx,fwa,twa,vwa,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_TwoVarsEvaluateAfterLift()
    begin
        PreviewOrder('startx,fwa,twa,kwa,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_TwoVarsRecordAssignAfterLift()
    begin
        PreviewOrder('startx,fwa,twa,awa,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_TwoVarsFieldRefValueAfterLift()
    begin
        PreviewOrder('startx,fwa,twa,qwa,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_TwoVarsFieldRefValidateAfterLastLift()
    begin
        PreviewOrder('startx,fwa,twa,fwb,twb,qvwb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_TwoHoldersWriteAfterLift()
    begin
        PreviewOrder('startx,hfa,hta,hna,hfb,htb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Order_AgainWriteOnSetter()
    begin
        PreviewOrder('startx,fya,fyc,nya,err');
    end;

    [Test]
    procedure Doc_Order_AgainWriteOnAgainVariable()
    begin
        PreviewOrder('startx,fya,fyc,nyc,err');
    end;

    // Measured cells, unchanged: still pass flagged.
    [Test]
    procedure Doc_Order_TwoVars()
    begin
        PreviewOrder('startx,fwa,twa,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Invoice_TwoVarsTwoRows()
    begin
        PreviewInvoice('startx,iwa1,iwb2,fwa,twa,fwb,twb,fya,fyc,err');
    end;

    // Round 7: the setters' Init and Insert before their first mark are judged as the two-row cell's (Setters::of), not
    // as uses of other variables; a Modify between the Insert and the mark, or a use of a variable that never marks, refuses.
    [Test]
    procedure Doc_Invoice_TwoVarsTwoRowsModifyBeforeMark()
    begin
        PreviewInvoice('startx,iwa1,iwb2,mwa,fwa,twa,fwb,twb,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Invoice_TwoVarsTwoRowsGetOnOtherVariable()
    begin
        PreviewInvoice('startx,iwa1,iwb2,fwa,twa,fwb,twb,gzn,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Invoice_Interleaved()
    begin
        PreviewInvoice('startx,hfa,hfb,hta,htb,fya,fyc,err');
    end;

    [Test]
    procedure Post_InvoiceCard_OtherVariable()
    var
        Card: TestPage "SGV RD Invoice Card";
        SD: Record "SGV D";
    begin
        Initialize('commit,fwa,twa,fwb,ferr');
        SD.Get(SD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(SD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;
    // Round 7: record methods and field writes on variables that never mark, after the run's first mark. Served only for the
    // kinds the OV cells of corpus PR 1709 at 3c4f215ee measure, on the Order card's Preview and the Invoice card's Post path.
    [Test]
    procedure Doc_Order_AgainGetOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,gzn,err');
    end;

    [Test]
    procedure Doc_Order_AgainFieldAssignOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,nzn,err');
    end;

    [Test]
    procedure Doc_Order_AgainCalcFieldsOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,czn,err');
    end;

    [Test]
    procedure Doc_Order_AgainSetLoadFieldsOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,kzn,err');
    end;

    [Test]
    procedure Doc_Order_AgainRenameOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,rzn,err');
    end;

    [Test]
    procedure Doc_Order_AgainFindSetForUpdateOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,fsn,err');
    end;

    [Test]
    procedure Doc_Order_AgainInsertOnTemporaryRecord()
    begin
        PreviewOrder('startx,fya,fyc,izt,err');
    end;

    [Test]
    procedure Doc_Order_AgainCompoundWriteOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,gzc,err');
    end;

    [Test]
    procedure Doc_Order_AgainRecordAssignOnOtherVariable()
    begin
        PreviewOrder('startx,fya,fyc,azn,err');
    end;

    [Test]
    procedure Doc_Order_AgainReadOnHolderGlobal()
    begin
        PreviewOrder('startx,fya,fyc,hrg,err');
    end;

    [Test]
    procedure Doc_Order_AgainStreamWriteAfterMarks()
    begin
        // The stream is made on a temporary record's Blob before any mark and written after the marks.
        PreviewOrder('otb,startx,fya,fyc,owt,err');
    end;

    [Test]
    procedure Doc_Order_StreamWriteIntoSetterBlob()
    begin
        // The stream is made on the setter's Blob field before its mark and written after the marks.
        PreviewOrder('oba,fba,fbc,owt,err');
    end;

    [Test]
    procedure Doc_Order_CalcFieldsBeforeFirstMark()
    begin
        // Before the run's first mark: not a use the window counts (kept as in round 6).
        PreviewOrder('czn,fya,fyc,err');
    end;

    [Test]
    procedure Doc_Invoice_AgainGetOnOtherVariable()
    begin
        PreviewInvoice('startx,fya,fyc,gzn,err');
    end;

    [Test]
    procedure A3_ThreeKey_ReleasedThenHeldReadOnOtherVariable()
    var
        A3: Record "GRV A3";
        V: Record "GRV V";
        U: Record "GRV U";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,txb,fya,o-read-u-b,err');
        Mode.Set('startx,txb,fya,o-read-u-b,err', 'a3');
        V.DeleteAll();
        U.DeleteAll();
        A3.DeleteAll();
        V.Id := 1;
        V.Insert();
        U.Id := 1;
        U.Insert();
        A3."Activity Type" := A3."Activity Type"::"Put-away";
        A3."No." := '1';
        A3."Line No." := 10000;
        A3."Source Type" := 39;
        A3."Source No." := 'S1';
        A3.Insert();
        Commit();
        A3.SetRange("Source Type", 39);
        A3.SetRange("Source No.", 'S1');
        A3.SetRange("Activity Type", A3."Activity Type"::"Put-away");
        A3.FindFirst();
        asserterror YesNo.PreviewA3(A3);
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InvoiceCard_GetOnOtherVariable()
    var
        Card: TestPage "SGV RD Invoice Card";
        SD: Record "SGV D";
    begin
        Initialize('commit,fwa,twa,fwa,gzn,ferr');
        SD.Get(SD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(SD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InvoiceCard_CalcFieldsOnOtherVariable()
    var
        Card: TestPage "SGV RD Invoice Card";
        SD: Record "SGV D";
    begin
        Initialize('commit,fwa,twa,fwa,czn,ferr');
        SD.Get(SD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(SD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    // The CodeKeyFirst and NoFilter arms with a read on a variable that never marks, opened from the probe's own subscriber
    // (not a posting entry point of the Microsoft tests, `posting_entry.rs`): refused.
    [Test]
    procedure S2_KeyFirst_StartAgainThenHeldReadOnOtherVariable()
    var
        S2: Record "GRV S2";
        V: Record "GRV V";
        U: Record "GRV U";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,txb,fxc,fya,o-read-u-b,err');
        Mode.Set('startx,txb,fxc,fya,o-read-u-b,err', 's2');
        V.DeleteAll();
        U.DeleteAll();
        S2.DeleteAll();
        V.Id := 1;
        V.Insert();
        U.Id := 1;
        U.Insert();
        S2."No." := '1';
        S2."Line No." := 10000;
        S2.Insert();
        Commit();
        S2.SetRange("No.", '1');
        S2.FindFirst();
        asserterror YesNo.PreviewS2(S2);
        AssertRunFalse();
    end;

    [Test]
    procedure D_NoFilter_CommitProhibitedReadOnOtherVariable()
    var
        D: Record "GRV D";
        V: Record "GRV V";
        U: Record "GRV U";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,fya,o-read-u-b,commit');
        Mode.Set('startx,fya,o-read-u-b,commit', 'd');
        V.DeleteAll();
        U.DeleteAll();
        V.Id := 1;
        V.Insert();
        U.Id := 1;
        U.Insert();
        Commit();
        D.Get(D."Doc Kind"::Invoice, '1');
        asserterror YesNo.Preview(D);
        AssertRunFalse();
    end;

    // The ThreeKey arm with a read on a variable that never marks, opened from look-alikes of the 7323 posting entry
    // (`LookAlike.al`): not Microsoft's objects, refused as on main; Put-away (ordinal 1) has no posting entry at all.
    [Test]
    procedure A3_InvtPutAway_LookAlikeEntryReadOnOtherVariable()
    begin
        PreviewLookAlike("GRV Act Type"::"Invt. Put-away");
    end;

    [Test]
    procedure A3_PutAway_LookAlikeEntryReadOnOtherVariable()
    begin
        PreviewLookAlike("GRV Act Type"::"Put-away");
    end;

    local procedure PreviewLookAlike(ActivityType: Enum "GRV Act Type")
    var
        A3: Record "GRV A3";
        V: Record "GRV V";
        U: Record "GRV U";
        WhseActPostYesNo: Codeunit "Whse.-Act.-Post (Yes/No)";
    begin
        Initialize('startx,txb,fya,o-read-u-b,err');
        Mode.Set('startx,txb,fya,o-read-u-b,err', 'a3');
        V.DeleteAll();
        U.DeleteAll();
        A3.DeleteAll();
        V.Id := 1;
        V.Insert();
        U.Id := 1;
        U.Insert();
        A3."Activity Type" := ActivityType;
        A3."No." := '1';
        A3."Line No." := 10000;
        A3."Source Type" := 39;
        A3."Source No." := 'S1';
        A3.Insert();
        Commit();
        A3.SetRange("Source Type", 39);
        A3.SetRange("Source No.", 'S1');
        A3.SetRange("Activity Type", ActivityType);
        A3.FindFirst();
        asserterror WhseActPostYesNo.Preview(A3);
        AssertRunFalse();
    end;
}
