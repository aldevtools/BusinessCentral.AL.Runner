// Neighbors of the cells of corpus PR 1709 (ConsistentGuardedRunPreviewArgs.al, copied unchanged next to this file). Each test
// changes one fact of a measured cell. A neighbor keeps main's result: the runtime refuses it, or an older entry answers it
// on main and head alike. The tests reuse the probe's tables, Mode and Steps; the objects below add the facts the probe
// objects cannot change (another view member, a step on a table the run reads, another caller, no CommitBehavior).

page 50100 "NGV Quote Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
    SourceTableView = where("Doc Kind" = filter(Quote));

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
    end;
}

page 50101 "NGV Blanket Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
    SourceTableView = where("Doc Kind" = filter("Blanket Order"));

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
    end;
}

// The Order view with actions that take another route to the guarded run.
page 50102 "NGV Order Card"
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
                    YesNo: Codeunit "NGV YesNo";
                begin
                    YesNo.Preview(Rec);
                end;
            }
            action(PreviewDirect)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    NPreview: Codeunit "NGV Preview";
                begin
                    NPreview.PreviewDirect(Rec);
                end;
            }
            action(PreviewNoCommitBehavior)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    YesNo: Codeunit "NGV YesNo";
                begin
                    YesNo.PreviewNoCommitBehavior(Rec);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

page 50103 "NGV Invoice Card"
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
            action(PostByCodeunit)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Poster: Codeunit "NGV Poster";
                begin
                    Poster.SendToPosting(Rec);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

// The step interpreter of the neighbors: the probe's steps plus tya (Consistent(true) on YA) and startd (mark GRV D from a
// local variable that is gone when the step returns).
codeunit 50104 "NGV Steps"
{
    procedure DoSteps()
    var
        Mode: Codeunit "GRV Mode";
        XA: Record "GRV X";
        YA: Record "GRV Y";
        YC: Record "GRV Y";
        WA: Record "GRV W";
        Step: Text;
    begin
        foreach Step in Mode.GetSteps().Split(',') do
            case Step of
                'startx':
                    StartX();
                'startd':
                    StartD();
                'fya':
                    YA.Consistent(false);
                'fyc':
                    YC.Consistent(false);
                'tya':
                    YA.Consistent(true);
                'fwa':
                    WA.Consistent(false);
                'twa':
                    WA.Consistent(true);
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

    local procedure StartD()
    var
        D: Record "GRV D";
    begin
        D.Consistent(false);
    end;
}

codeunit 50105 "NGV Inner D"
{
    TableNo = "GRV D";

    trigger OnRun()
    var
        Steps: Codeunit "NGV Steps";
    begin
        Steps.DoSteps();
    end;
}

// A preview without the event (the guarded run is in the CommitBehavior Error procedure itself) and one without a
// CommitBehavior.
codeunit 50106 "NGV Preview"
{
    procedure PreviewDirect(var D: Record "GRV D")
    begin
        PreviewDirectStart(D);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure PreviewDirectStart(var D: Record "GRV D")
    var
        Copy: Record "GRV D";
        Mode: Codeunit "GRV Mode";
        Inner: Codeunit "NGV Inner D";
    begin
        Copy.Copy(D);
        Mode.Log('run=' + Format(Inner.Run(Copy)));
        Error('END');
    end;

    procedure PreviewNoCommitBehavior(Subscriber: Variant; RecVar: Variant)
    var
        Mode: Codeunit "GRV Mode";
        Result: Boolean;
    begin
        OnRunPreview(Result, Subscriber, RecVar);
        Mode.Log('run=' + Format(Result));
        Error('END');
    end;

    [CommitBehavior(CommitBehavior::Error)]
    procedure PreviewWithCommitBehavior(Subscriber: Variant; RecVar: Variant)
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

codeunit 50107 "NGV YesNo"
{
    EventSubscriberInstance = Manual;

    procedure Preview(var D: Record "GRV D")
    var
        NPreview: Codeunit "NGV Preview";
        YesNo: Codeunit "NGV YesNo";
    begin
        BindSubscription(YesNo);
        NPreview.PreviewWithCommitBehavior(YesNo, D);
    end;

    procedure PreviewNoCommitBehavior(var D: Record "GRV D")
    var
        NPreview: Codeunit "NGV Preview";
        YesNo: Codeunit "NGV YesNo";
    begin
        BindSubscription(YesNo);
        NPreview.PreviewNoCommitBehavior(YesNo, D);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NGV Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        D: Record "GRV D";
        Inner: Codeunit "NGV Inner D";
    begin
        D.Copy(RecVar);
        Result := Inner.Run(D);
    end;
}

// The SendToPosting shape from a codeunit procedure instead of a table procedure.
codeunit 50108 "NGV Poster"
{
    procedure SendToPosting(var D: Record "GRV D")
    var
        Mode: Codeunit "GRV Mode";
    begin
        Mode.Log('run=' + Format(Codeunit.Run(Codeunit::"GRV Inner D", D)));
        Error('END');
    end;
}

codeunit 50109 "NGV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "GRV Mode";

    local procedure Initialize(Steps: Text; Kind: Text)
    var
        X: Record "GRV X";
        Y: Record "GRV Y";
        W: Record "GRV W";
        D: Record "GRV D";
        A3: Record "GRV A3";
        S2: Record "GRV S2";
    begin
        X.Consistent(true);
        Y.Consistent(true);
        W.Consistent(true);
        X.DeleteAll();
        Y.DeleteAll();
        W.DeleteAll();
        D.DeleteAll();
        A3.DeleteAll();
        S2.DeleteAll();
        InsertD(D."Doc Kind"::Quote, '1');
        InsertD(D."Doc Kind"::Order, '1');
        InsertD(D."Doc Kind"::Invoice, '1');
        InsertD(D."Doc Kind"::"Blanket Order", '1');
        InsertA3(A3."Activity Type"::"Put-away", 37, 'caller');
        InsertA3(A3."Activity Type"::Pick, 39, 'pick');
        InsertA3(A3."Activity Type"::"Put-away", 39, 'line39');
        S2.Init();
        S2."No." := '1';
        S2."Line No." := 10000;
        S2.Insert();
        Y.Init();
        Y.Id := 1;
        Y.Name := 'y1';
        Y.Insert();
        Commit();
        ClearLastError();
        Mode.Set(Steps, Kind);
    end;

    local procedure InsertD(DocKind: Enum "GRV Kind"; No: Code[20])
    var
        D: Record "GRV D";
    begin
        D.Init();
        D."Doc Kind" := DocKind;
        D."No." := No;
        D.Insert();
    end;

    local procedure InsertA3(ActivityType: Enum "GRV Act Type"; SourceType: Integer; NewName: Text[30])
    var
        A3: Record "GRV A3";
    begin
        A3.Init();
        A3."Activity Type" := ActivityType;
        A3."No." := '1';
        A3."Line No." := SourceType;
        A3."Source Type" := SourceType;
        A3."Source No." := 'S1';
        A3.Name := NewName;
        A3.Insert();
    end;

    // The run returned false and the caller's Error('END') reached the test.
    local procedure AssertRunFalse()
    begin
        if StrPos(Mode.GetLog(), 'run=No') = 0 then
            Error('run did not return false: %1', Mode.GetLog());
    end;

    // Doc cells, one fact changed each.

    [Test]
    procedure Doc_Quote_Again()
    var
        Card: TestPage "NGV Quote Card";
        D: Record "GRV D";
    begin
        Initialize('startx,fya,fyc,err', 'd');
        D.Get(D."Doc Kind"::Quote, '1');
        Card.Trap();
        Page.Run(Page::"NGV Quote Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_BlanketOrder_Again()
    var
        Card: TestPage "NGV Blanket Card";
        D: Record "GRV D";
    begin
        Initialize('startx,fya,fyc,err', 'd');
        D.Get(D."Doc Kind"::"Blanket Order", '1');
        Card.Trap();
        Page.Run(Page::"NGV Blanket Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_FieldError()
    var
        Card: TestPage "GRV Order Card";
        D: Record "GRV D";
    begin
        Initialize('startx,fya,fyc,ferr', 'd');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"GRV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_LiftedOnce()
    var
        Card: TestPage "GRV Order Card";
        D: Record "GRV D";
    begin
        Initialize('startx,fwa,twa,fya,fyc,err', 'd');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"GRV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_LiftedTwiceEndTable()
    var
        Card: TestPage "NGV Order Card";
        D: Record "GRV D";
    begin
        Initialize('startx,fya,tya,fya,tya,fya,fyc,err', 'd');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"NGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_ArgTableMarked()
    var
        Card: TestPage "NGV Order Card";
        D: Record "GRV D";
    begin
        Initialize('startd,fya,fyc,err', 'd');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"NGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_RunNotFromSubscriber()
    var
        Card: TestPage "NGV Order Card";
        D: Record "GRV D";
    begin
        Initialize('startx,fya,fyc,err', 'd');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"NGV Order Card", D);
        asserterror Card.PreviewDirect.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_NoCommitBehavior()
    var
        Card: TestPage "NGV Order Card";
        D: Record "GRV D";
    begin
        Initialize('startx,fya,fyc,err', 'd');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"NGV Order Card", D);
        asserterror Card.PreviewNoCommitBehavior.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_Order_OwnSubscriberSameShape()
    var
        Card: TestPage "NGV Order Card";
        D: Record "GRV D";
    begin
        // The measured facts through other objects of the same kinds: the gate reads facts, not names.
        Initialize('startx,fya,fyc,err', 'd');
        D.Get(D."Doc Kind"::Order, '1');
        Card.Trap();
        Page.Run(Page::"NGV Order Card", D);
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Doc_OrderTpFilter_Again()
    var
        Card: TestPage "GRV Order Card";
    begin
        // The No. filter is measured with Invoice only.
        Initialize('startx,fya,fyc,err', 'd');
        Card.OpenEdit();
        Card.Filter.SetFilter("No.", '1');
        asserterror Card.Preview.Invoke();
        AssertRunFalse();
    end;

    // ThreeKey cells, one fact changed each.

    [Test]
    procedure A3_Pick_ReleasedThenHeld()
    var
        A3: Record "GRV A3";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,txb,fya,err', 'a3');
        A3.SetRange("Source Type", 39);
        A3.SetRange("Source No.", 'S1');
        A3.SetRange("Activity Type", A3."Activity Type"::Pick);
        A3.FindFirst();
        asserterror YesNo.PreviewA3(A3);
        AssertRunFalse();
    end;

    [Test]
    procedure A3_SourceType37_ReleasedThenHeld()
    var
        A3: Record "GRV A3";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,txb,fya,err', 'a3');
        A3.SetRange("Source Type", 37);
        A3.SetRange("Source No.", 'S1');
        A3.SetRange("Activity Type", A3."Activity Type"::"Put-away");
        A3.FindFirst();
        asserterror YesNo.PreviewA3(A3);
        AssertRunFalse();
    end;

    [Test]
    procedure A3_KeyFilterFirst_ReleasedThenHeld()
    var
        A3: Record "GRV A3";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,txb,fya,err', 'a3');
        A3.SetRange("Activity Type", A3."Activity Type"::"Put-away");
        A3.SetRange("Source Type", 39);
        A3.SetRange("Source No.", 'S1');
        A3.FindFirst();
        asserterror YesNo.PreviewA3(A3);
        AssertRunFalse();
    end;

    [Test]
    procedure A3_ThreeKey_AgainThenHeld()
    var
        A3: Record "GRV A3";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('fxa,txb,fxc,fya,err', 'a3');
        A3.SetRange("Source Type", 39);
        A3.SetRange("Source No.", 'S1');
        A3.SetRange("Activity Type", A3."Activity Type"::"Put-away");
        A3.FindFirst();
        asserterror YesNo.PreviewA3(A3);
        AssertRunFalse();
    end;

    // CodeKeyFirst cells, one fact changed each.

    [Test]
    procedure S2_LineNoFilter_AgainThenHeld()
    var
        S2: Record "GRV S2";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('fxa,txb,fxc,fya,err', 's2');
        S2.SetRange("Line No.", 10000);
        S2.FindFirst();
        asserterror YesNo.PreviewS2(S2);
        AssertRunFalse();
    end;

    [Test]
    procedure S2_KeyFirst_ReleasedThenHeld()
    var
        S2: Record "GRV S2";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,txb,fya,err', 's2');
        S2.SetRange("No.", '1');
        S2.FindFirst();
        asserterror YesNo.PreviewS2(S2);
        AssertRunFalse();
    end;

    // NoFilter cell, one fact changed each.

    [Test]
    procedure D_NoFilter_HeldOnly_CommitProhibited()
    var
        D: Record "GRV D";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,commit', 'd');
        D.Get(D."Doc Kind"::Invoice, '1');
        asserterror YesNo.Preview(D);
        AssertRunFalse();
    end;

    [Test]
    procedure D_KeyFilter_CommitProhibited()
    var
        D: Record "GRV D";
        YesNo: Codeunit "GRV YesNo";
    begin
        Initialize('startx,fya,commit', 'd');
        D.SetRange("No.", '1');
        D.FindFirst();
        asserterror YesNo.Preview(D);
        AssertRunFalse();
    end;

    // Post cells, one fact changed each.

    [Test]
    procedure Post_InvoiceCard_ThreeCommitsThenFieldError()
    var
        Card: TestPage "GRV Invoice Card";
        D: Record "GRV D";
    begin
        Initialize('commit,commit,commit,fwa,twa,fwa,ferr', 'd');
        D.Get(D."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(D);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitNoLiftThenFieldError()
    var
        Card: TestPage "GRV Invoice Card";
        D: Record "GRV D";
    begin
        Initialize('commit,fwa,ferr', 'd');
        D.Get(D."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(D);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_OrderCard_CommitThenFieldError()
    var
        Card: TestPage "GRV Order Card";
        D: Record "GRV D";
    begin
        Initialize('commit,fwa,twa,fwa,ferr', 'd');
        D.Get(D."Doc Kind"::Order, '1');
        Card.OpenEdit();
        Card.GoToRecord(D);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_ByCodeunit_CommitThenFieldError()
    var
        Card: TestPage "NGV Invoice Card";
        D: Record "GRV D";
    begin
        Initialize('commit,fwa,twa,fwa,ferr', 'd');
        D.Get(D."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(D);
        asserterror Card.PostByCodeunit.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitThenError()
    var
        Card: TestPage "GRV Invoice Card";
        D: Record "GRV D";
    begin
        Initialize('commit,fwa,twa,fwa,err', 'd');
        D.Get(D."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(D);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InvoiceCard_LiftThenCommitThenFieldError()
    var
        Card: TestPage "GRV Invoice Card";
        D: Record "GRV D";
    begin
        Initialize('fwa,twa,commit,fwa,ferr', 'd');
        D.Get(D."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(D);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;

    [Test]
    procedure Post_InvoiceCard_LiftThenTwoCommitsThenFieldError()
    var
        Card: TestPage "GRV Invoice Card";
        D: Record "GRV D";
    begin
        Initialize('fwa,twa,commit,commit,fwa,ferr', 'd');
        D.Get(D."Doc Kind"::Invoice, '1');
        Card.OpenEdit();
        Card.GoToRecord(D);
        asserterror Card.Post.Invoke();
        AssertRunFalse();
    end;
}
