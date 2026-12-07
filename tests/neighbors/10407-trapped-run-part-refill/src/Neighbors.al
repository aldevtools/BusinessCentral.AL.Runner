// The shapes next to the cells of the probe PartRefillTrappedRun.al (al-runner issue 10407): each sets up a measured shape
// (the test filters the part and calls First, the host's action refills the part, the test sets its filter again) and
// changes one fact the cell reads: a route no cell of that host measured, a write no cell made, another filter field, a
// call after First no cell made, or a host step other than an action that asked the part's Update (a header SetValue on the
// header card, GoToRecord on the Card of PartRefillCardAction.al). Main and the head refuse them alike, except the Card's
// GoToRecord, which main served.
codeunit 79089 "LT PFT Neighbors"
{
    Subtype = Test;

    local procedure Initialize()
    var
        Host: Record "LT PFU Host";
    begin
        Host.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
    end;

    local procedure RunHeaderCardTrapped(var Card: TestPage "LT PFT Card")
    var
        Host: Record "LT PFU Host";
        CardPage: Page "LT PFT Card";
    begin
        Host.SetRange("No.", 'KIT');
        CardPage.SetTableView(Host);
        Host.FindFirst();
        CardPage.SetRecord(Host);
        Card.Trap();
        CardPage.Run();
    end;

    local procedure SetHeader(var Card: TestPage "LT PFT Card")
    begin
        Card.DemandQty.SetValue(5);
        Card.DemandDate.SetValue(DMY2Date(1, 3, 2030));
    end;

    local procedure Refilled(var Card: TestPage "LT PFT Card")
    begin
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
    end;

    [Test]
    procedure RoundCardTrappedPageVarRun()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
        CardPage: Page "LT PFU Round Card";
    begin
        Initialize();
        Host.SetRange("No.", 'KIT');
        CardPage.SetTableView(Host);
        Host.FindFirst();
        CardPage.SetRecord(Host);
        Card.Trap();
        CardPage.Run();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure CardTrappedPageVarRunWithoutSetTableView()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Card";
        CardPage: Page "LT PFU Card";
    begin
        Initialize();
        Host.Get('KIT');
        CardPage.SetRecord(Host);
        Card.Trap();
        CardPage.Run();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure HeaderCardTrappedStaticRun()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFT Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.Trap();
        Page.Run(Page::"LT PFT Card", Host);
        SetHeader(Card);
        Refilled(Card);
        Card.Lines.First();
    end;

    [Test]
    procedure HeaderCardOpenView()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFT Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        SetHeader(Card);
        Refilled(Card);
        Card.Lines.First();
    end;

    [Test]
    procedure HeaderCardSelectedSetToFalse()
    var
        Card: TestPage "LT PFT Card";
    begin
        Initialize();
        RunHeaderCardTrapped(Card);
        SetHeader(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.Lines.Selected.SetValue(false);
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure HeaderCardFilterOnLineNo()
    var
        Card: TestPage "LT PFT Card";
    begin
        Initialize();
        RunHeaderCardTrapped(Card);
        SetHeader(Card);
        Card.Lines.Filter.SetFilter("Line No.", '20000');
        Card.Lines.First();
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Line No.", '20000');
        Card.Lines.First();
    end;

    [Test]
    procedure HeaderCardNextAfterFirst()
    var
        Card: TestPage "LT PFT Card";
    begin
        Initialize();
        RunHeaderCardTrapped(Card);
        SetHeader(Card);
        Refilled(Card);
        Card.Lines.First();
        Card.Lines.Next();
    end;

    [Test]
    procedure HeaderCardValueOfLineNoAfterFirst()
    var
        Card: TestPage "LT PFT Card";
    begin
        Initialize();
        RunHeaderCardTrapped(Card);
        SetHeader(Card);
        Refilled(Card);
        Card.Lines.First();
        Card.Lines."Line No.".Value();
    end;

    [Test]
    procedure HeaderCardDateSetValueInPlaceOfAction()
    var
        Card: TestPage "LT PFT Card";
    begin
        Initialize();
        RunHeaderCardTrapped(Card);
        SetHeader(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.DemandDate.SetValue(DMY2Date(2, 3, 2030));
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure CardGoToRecordInPlaceOfAction()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;
}
