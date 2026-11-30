// Neighbors of review round 2 of runner PR 9719 (corpus PR 1709 at 6c97a626e, ConsistentGuardedRunPreviewArgs.al, copied
// unchanged next to this file). The two-variable cells measure two locals of the step procedure and the globals of two
// holder instances that are its locals, on every Document page; interleaved holders and two rows only on the Invoice page;
// the Post cells only fresh variables, not interleaved. Each test here changes one of those facts on the Order card.
table 50120 "RGV D"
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

    // The probe's SendToPosting shape, with an inner codeunit that runs the steps of RGV Steps.
    procedure SendToPosting()
    var
        Mode: Codeunit "GRV Mode";
        Ok: Boolean;
    begin
        Ok := Codeunit.Run(Codeunit::"RGV Inner RD", Rec);
        Mode.Log('run=' + Format(Ok));
        Error('END');
    end;
}

// The probe's steps plus fwb and twb: Consistent(false) and Consistent(true) on WB, a second variable of GRV W.
codeunit 50121 "RGV Steps"
{
    procedure DoSteps()
    var
        Mode: Codeunit "GRV Mode";
        YA: Record "GRV Y";
        YC: Record "GRV Y";
        WA: Record "GRV W";
        WB: Record "GRV W";
        WC: Record "GRV W";
        HA: Codeunit "GRV W Holder";
        HB: Codeunit "GRV W Holder";
        SA: Codeunit "RGV SI Holder";
        SB: Codeunit "RGV SI Holder";
        Chain: Codeunit "RGV Chain";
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
                'fwc':
                    WC.Consistent(false);
                'twc':
                    WC.Consistent(true);
                'iwa1':
                    InsertW(WA, 1);
                'iwb2':
                    InsertW(WB, 2);
                'hfa':
                    HA.Mark();
                'hta':
                    HA.Lift();
                'hfb':
                    HB.Mark();
                'htb':
                    HB.Lift();
                'sfa':
                    SA.Mark();
                'sta':
                    SA.Lift();
                'sfb':
                    SB.Mark();
                'stb':
                    SB.Lift();
                'dfa':
                    Chain.MarkA();
                'dta':
                    Chain.LiftA();
                'dfb':
                    Chain.MarkB();
                'dtb':
                    Chain.LiftB();
                'commit':
                    Commit();
                'err':
                    Error('inner failed');
                'ferr':
                    begin
                        YA.Get(1);
                        YA.FieldError(Name);
                    end;
            end;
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
        X.Insert();
        X.Consistent(false);
    end;
}

codeunit 50122 "RGV Inner D"
{
    TableNo = "GRV D";

    trigger OnRun()
    var
        Mode: Codeunit "GRV Mode";
        Steps: Codeunit "RGV Steps";
        StepsG: Codeunit "RGV Steps G";
    begin
        if Mode.GetSteps().Contains('gfa') then
            StepsG.DoSteps()
        else
            Steps.DoSteps();
    end;
}

// The steps of Doc_Order_HoldersAsGlobals in their own codeunit: the holder instances are globals of the step codeunit
// (RGV Steps declares no global of GRV W Holder, as the probe's GRV Steps).
codeunit 50135 "RGV Steps G"
{
    var
        GA: Codeunit "GRV W Holder";
        GB: Codeunit "GRV W Holder";

    procedure DoSteps()
    var
        Mode: Codeunit "GRV Mode";
        YA: Record "GRV Y";
        YC: Record "GRV Y";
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
                'gfa':
                    GA.Mark();
                'gta':
                    GA.Lift();
                'gfb':
                    GB.Mark();
                'gtb':
                    GB.Lift();
                'err':
                    Error('inner failed');
            end;
    end;

    local procedure StartX()
    var
        X: Record "GRV X";
    begin
        X.Init();
        X.Id := 50;
        X.Insert();
        X.Consistent(false);
    end;
}

codeunit 50123 "RGV Inner RD"
{
    TableNo = "RGV D";

    trigger OnRun()
    var
        Steps: Codeunit "RGV Steps";
    begin
        Steps.DoSteps();
    end;
}

// The probe's preview flow (CommitBehavior Error, an event, a bound subscriber that copies RecVar), with RGV Inner D.
codeunit 50124 "RGV Preview"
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

codeunit 50125 "RGV YesNo"
{
    EventSubscriberInstance = Manual;

    procedure Preview(var D: Record "GRV D")
    var
        RPreview: Codeunit "RGV Preview";
        YesNo: Codeunit "RGV YesNo";
    begin
        BindSubscription(YesNo);
        RPreview.Preview(YesNo, D);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RGV Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        D: Record "GRV D";
        Inner: Codeunit "RGV Inner D";
    begin
        D.Copy(RecVar);
        Result := Inner.Run(D);
    end;
}

page 50126 "RGV Order Card"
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
                    YesNo: Codeunit "RGV YesNo";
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

page 50127 "RGV Order List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
    SourceTableView = where("Doc Kind" = filter(Order));

    layout
    {
        area(Content)
        {
            repeater(Lines)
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
                    YesNo: Codeunit "GRV YesNo";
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

page 50128 "RGV Invoice No Card"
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
                    YesNo: Codeunit "GRV YesNo";
                begin
                    YesNo.Preview(Rec);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
        Rec.SetFilter("No.", '1');
    end;
}

page 50129 "RGV RD Invoice Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RGV D";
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

page 50130 "RGV Runner Card"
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
            action(RunRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Runner: Codeunit "RGV Runner";
                begin
                    Runner.RunRec(Rec);
                end;
            }
        }
    }

}

// The page view entry's call path (corpus PR 1622): the page's action calls one codeunit method with a var Record, which
// runs the inner codeunit on it.
codeunit 50131 "RGV Runner"
{
    procedure RunRec(var PageRec: Record "GRV D")
    var
        Mode: Codeunit "GRV Mode";
    begin
        Mode.Log('run=' + Format(Codeunit.Run(Codeunit::"RGV Inner D", PageRec)));
    end;
}


// A SingleInstance holder: two variables of it are one instance with one global W.
codeunit 50133 "RGV SI Holder"
{
    SingleInstance = true;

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
}

// One frame deeper: the holder instances are globals of this codeunit, which DoSteps calls.
codeunit 50134 "RGV Chain"
{
    var
        HA: Codeunit "GRV W Holder";
        HB: Codeunit "GRV W Holder";

    procedure MarkA()
    begin
        HA.Mark();
    end;

    procedure LiftA()
    begin
        HA.Lift();
    end;

    procedure MarkB()
    begin
        HB.Mark();
    end;

    procedure LiftB()
    begin
        HB.Lift();
    end;
}

codeunit 50132 "RGV Tests"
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
        D: Record "GRV D";
        RD: Record "RGV D";
    begin
        X.Consistent(true);
        Y.Consistent(true);
        W.Consistent(true);
        X.DeleteAll();
        Y.DeleteAll();
        W.DeleteAll();
        D.DeleteAll();
        RD.DeleteAll();
        D.Init();
        D."Doc Kind" := D."Doc Kind"::Order;
        D."No." := '1';
        D.Insert();
        D."Doc Kind" := D."Doc Kind"::Invoice;
        D.Insert();
        D."No." := '2';
        D.Insert();
        RD.Init();
        RD."Doc Kind" := RD."Doc Kind"::Invoice;
        RD."No." := '1';
        RD.Insert();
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

    [Test]
    procedure Doc_Order_TwoVars()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // Measured on the Order page (Doc_Order_AgainLiftedTwoVars).
        Initialize('startx,fwa,twa,fwb,twb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_TwoHolders()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // Measured on the Order page (Doc_Order_AgainLiftedTwoHolders).
        Initialize('startx,hfa,hta,hfb,htb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_TwoHoldersInterleaved()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // Interleaved holders: measured on the Invoice page only.
        Initialize('startx,hfa,hfb,hta,htb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_TwoVarsTwoRows()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // Two rows: measured on the Invoice page only.
        Initialize('startx,iwa1,iwb2,fwa,twa,fwb,twb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_OneVarOnRow()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // One variable on a row it inserted: not measured.
        Initialize('startx,iwa1,fwa,twa,fwa,twa,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_CrossLift()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // A lift by a variable other than the setter.
        Initialize('startx,hfa,htb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_SingleInstanceHolders()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // A SingleInstance holder: one global of a codeunit, not a local.
        Initialize('startx,sfa,sta,sfb,stb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_HoldersAsGlobals()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // Holder instances that are globals of the step codeunit.
        Initialize('startx,gfa,gta,gfb,gtb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_DeeperHolders()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // Holder instances one codeunit deeper.
        Initialize('startx,dfa,dta,dfb,dtb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_ThreeVariables()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // Three variables.
        Initialize('startx,fwa,twa,fwb,twb,fwc,twc,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_TwoHoldersOtherHolder()
    var
        Card: TestPage "RGV RD Invoice Card";
        RD: Record "RGV D";
    begin
        // Measured (Post_InvoiceCard_CommitThenFieldErrorOtherHolder).
        Initialize('commit,hfa,hta,hfb,ferr');
        RD.Get(RD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(RD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_TwoRowsOtherVariable()
    var
        Card: TestPage "RGV RD Invoice Card";
        RD: Record "RGV D";
    begin
        // Two rows in a Post cell: not measured.
        Initialize('commit,iwa1,iwb2,fwa,twa,fwb,ferr');
        RD.Get(RD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(RD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InterleavedHolders()
    var
        Card: TestPage "RGV RD Invoice Card";
        RD: Record "RGV D";
    begin
        // Interleaved holders in a Post cell: not measured.
        Initialize('commit,hfa,hfb,hta,htb,ferr');
        RD.Get(RD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(RD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_DeeperHolders()
    var
        Card: TestPage "RGV RD Invoice Card";
        RD: Record "RGV D";
    begin
        // Holder instances one codeunit deeper in a Post cell.
        Initialize('commit,dfa,dta,dfb,ferr');
        RD.Get(RD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(RD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;
}
