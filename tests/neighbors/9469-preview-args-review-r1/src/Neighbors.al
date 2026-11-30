// Neighbors of review round 1 of runner PR 9719 (corpus PR 1709, ConsistentGuardedRunPreviewArgs.al, copied unchanged next to
// this file). Each test changes one fact of a measured cell: where the view and the No. filter come from (code, a List page,
// the page's own OnOpenPage), whether the run's argument comes from a page at all, and which variable sets the lifted marks.
// The PageView_* tests read the page view mark of the older entry guarded-run-consistent-page-view with the opens this PR
// now marks.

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
        Steps: Codeunit "RGV Steps";
    begin
        Steps.DoSteps();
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

    // The view and the No. filter: from code or another page instead of the measured pages.

    [Test]
    procedure Doc_Order_CodeViewSetFilter_Again()
    var
        D: Record "GRV D";
        YesNo: Codeunit "GRV YesNo";
    begin
        // The page's view and OnOpenPage filter, set in code on a plain record; the preview called from the test.
        Initialize('startx,fya,fyc,err');
        D.FilterGroup(2);
        D.SetFilter("Doc Kind", '%1', D."Doc Kind"::Order);
        D.FilterGroup(0);
        D.SetRange("Date Filter", 0D, WorkDate());
        asserterror YesNo.Preview(D);
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_CodeViewSetView_Again()
    var
        D: Record "GRV D";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,fya,fyc,err');
        D.FilterGroup(2);
        D.SetView('WHERE("Doc Kind"=FILTER(Order))');
        D.FilterGroup(0);
        D.SetRange("Date Filter", 0D, WorkDate());
        asserterror YesNo.Preview(D);
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_ListPage_Again()
    var
        List: TestPage "RGV Order List";
        D: Record "GRV D";
    begin
        // The same view and Preview action on a List page.
        Initialize('startx,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        List.Trap();
        Page.Run(Page::"RGV Order List", D);
        asserterror List.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Invoice_SetFilterNo_Again()
    var
        Card: TestPage "RGV Invoice No Card";
    begin
        // The No. filter set by the page's OnOpenPage instead of the TestPage filter.
        Initialize('startx,fya,fyc,err');
        Card.OpenEdit();
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Invoice_TpFilterTwice_Again()
    var
        Card: TestPage "GRV Invoice Card";
    begin
        // Two TestPage filters on No. instead of one.
        Initialize('startx,fya,fyc,err');
        Card.OpenEdit();
        Card.Filter.SetFilter("No.", '2');
        Card.Filter.SetFilter("No.", '1');
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_CodeView_FromTest_CommitThenFieldError()
    var
        D: Record "GRV D";
    begin
        // The Post cell's record with its view set in code, SendToPosting called from the test.
        Initialize('commit,fwa,twa,fwa,ferr');
        D.Get(D."Doc Kind"::Invoice, '1');
        D.FilterGroup(2);
        D.SetFilter("Doc Kind", '%1', D."Doc Kind"::Invoice);
        D.FilterGroup(0);
        D.SetRange("Date Filter", 0D, WorkDate());
        asserterror D.SendToPosting();
        AssertRunFalse();
    end;

    // The variable that sets the lifted marks.

    [Test]
    procedure Doc_Order_LiftedTwiceOneVariable()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        // The measured AgainLifted shape through other objects of the same kinds.
        Initialize('startx,fwa,twa,fwa,twa,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_LiftedTwiceTwoVariables()
    var
        Card: TestPage "RGV Order Card";
        D: Record "GRV D";
    begin
        Initialize('startx,fwa,twa,fwb,twb,fya,fyc,err');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_OwnTable_CommitThenFieldError()
    var
        Card: TestPage "RGV RD Invoice Card";
        RD: Record "RGV D";
    begin
        // The measured Post shape through other objects of the same kinds.
        Initialize('commit,fwa,twa,fwa,ferr');
        RD.Get(RD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(RD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitThenOtherVariableFieldError()
    var
        Card: TestPage "RGV RD Invoice Card";
        RD: Record "RGV D";
    begin
        Initialize('commit,fwa,twa,fwb,ferr');
        RD.Get(RD."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(RD);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    // The page view entry reads the mark only for OpenView.

    [Test]
    procedure PageView_OpenView_Succeeds()
    var
        Card: TestPage "RGV Runner Card";
    begin
        Initialize('fwa');
        Card.OpenView();
        asserterror Card.RunRec.Invoke();
    end;

    [Test]
    procedure PageView_OpenEdit_Succeeds()
    var
        Card: TestPage "RGV Runner Card";
    begin
        Initialize('fwa');
        Card.OpenEdit();
        asserterror Card.RunRec.Invoke();
    end;

    [Test]
    procedure PageView_RunTrapped_Succeeds()
    var
        Card: TestPage "RGV Runner Card";
        D: Record "GRV D";
    begin
        Initialize('fwa');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"RGV Runner Card", D);
        asserterror Card.RunRec.Invoke();
    end;
}
