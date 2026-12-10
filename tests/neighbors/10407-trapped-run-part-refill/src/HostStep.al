// A copy of the corpus probe pages/parts/PartRefillHostStep.al (al-runner issue 10407, corpus PR 2031), for the neighbor
// check and the Rust test crates/al-test-cli/tests/suite/part_refill_trapped_run.rs.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-gotorecord-method
// Scope: in-scope
// local object: the host step that asks a Card's temporary ListPart to refresh, in place of the host's action, is what is
//   under test
// Fixtures used: shared Assert (60021); table 79070 "LT PFU Host" and page 79074 "LT PFU Card" with its part of
//   PartRefillCardAction.al; page 79086 "LT PFT Card" with its part of PartRefillTrappedRun.al; own test codeunit 79089
// Probe (al-runner issue 10407, follow-up of PartRefillCardAction.al and PartRefillTrappedRun.al): what First() finds on a
//   Card's temporary ListPart after the test filtered the part and called First, a host step other than the host's action
//   asked the part's Update, and the test set the same filter again.
//   On "LT PFU Card", whose OnAfterGetRecord refills the part, the step is the test's GoToRecord on the host, on OpenEdit and
//   OpenView. On "LT PFT Card", whose Demand Date OnValidate calls the part's SetDemandDate and ShowData (which asks the
//   part's own CurrPage.Update(false)), the step is a second Demand Date SetValue after the header SetValues, on OpenEdit and
//   on a Page variable's SetTableView, SetRecord and Run() caught by TestPage.Trap.
//   Results are `name=Found:Component No.` (and `:Round`, `:Selected` on "LT PFT Card").
//   GoToRecord: the filter finds SADDLE before and after the step. Demand Date: SADDLE round 2 before the step and SADDLE
//   round 3 after it, Selected No; with Selected set true on the held row before the step, Selected Yes, and the filter
//   on WHEEL then finds round 3, Selected No.
// Not measured (a runner must refuse these, not serve them on this file's authority): any other host step in place of the
//   action (GoToKey, a move, a filter, a SetValue on another control); GoToRecord on a trapped route, on the Round Card or on
//   the Select Card; whether GoToRecord refills the part at all ("LT PFU Card" shows no round); the Demand Date SetValue
//   on another route or with another write on the part.
// BC versions: 27-29
codeunit 79089 "LT PFS Host Step Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Host: Record "LT PFU Host";
    begin
        Host.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
    end;

    local procedure CardFact(Name: Text; Found: Boolean; Shown: Text): Text
    begin
        if Found then
            exit(Name + '=T:' + Shown + ';');
        exit(Name + '=F:' + Shown + ';');
    end;

    local procedure Fact(Name: Text; Found: Boolean; var Card: TestPage "LT PFT Card"): Text
    var
        Shown: Text;
    begin
        Shown := Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ':' + Card.Lines.Selected.Value();
        if Found then
            exit(Name + '=T:' + Shown + ';');
        exit(Name + '=F:' + Shown + ';');
    end;

    local procedure OpenCardForEdit(var Card: TestPage "LT PFT Card")
    var
        Host: Record "LT PFU Host";
    begin
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
    end;

    local procedure RunCardTrapped(var Card: TestPage "LT PFT Card")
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

    [Test]
    procedure OpenEdit_CardGoToRecordInPlaceOfAction_FirstFindsFilteredRow()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := CardFact('before', Found, Card.Lines."Component No.".Value());
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += CardFact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE;after=T:SADDLE;', Seen, 'the filtered row after a host GoToRecord in place of the action');
    end;

    [Test]
    procedure OpenView_CardGoToRecordInPlaceOfAction_FirstFindsFilteredRow()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := CardFact('before', Found, Card.Lines."Component No.".Value());
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += CardFact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE;after=T:SADDLE;', Seen, 'the filtered row after a host GoToRecord in place of the action');
    end;

    [Test]
    procedure OpenEdit_HeaderSetValues_DemandDateInPlaceOfAction_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFT Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        OpenCardForEdit(Card);
        SetHeader(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('before', Found, Card);
        Card.DemandDate.SetValue(DMY2Date(2, 3, 2030));
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:No;after=T:SADDLE:3:No;', Seen, 'the filtered row after a Demand Date SetValue in place of the action');
    end;

    [Test]
    procedure TrappedPageVarRun_HeaderSetValues_DemandDateInPlaceOfAction_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFT Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        SetHeader(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('before', Found, Card);
        Card.DemandDate.SetValue(DMY2Date(2, 3, 2030));
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:No;after=T:SADDLE:3:No;', Seen, 'the filtered row after a Demand Date SetValue in place of the action');
    end;

    [Test]
    procedure OpenEdit_HeaderSetValues_SelectedThenDemandDate_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFT Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        OpenCardForEdit(Card);
        SetHeader(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Card.Lines.Selected.SetValue(true);
        Seen := Fact('before', Found, Card);
        Card.DemandDate.SetValue(DMY2Date(2, 3, 2030));
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Found := Card.Lines.First();
        Seen += Fact('other', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:Yes;after=T:SADDLE:3:Yes;other=T:WHEEL:3:No;', Seen, 'the selected row after a Demand Date SetValue in place of the action, then the other component');
    end;

    [Test]
    procedure TrappedPageVarRun_HeaderSetValues_SelectedThenDemandDate_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFT Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        SetHeader(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Card.Lines.Selected.SetValue(true);
        Seen := Fact('before', Found, Card);
        Card.DemandDate.SetValue(DMY2Date(2, 3, 2030));
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Found := Card.Lines.First();
        Seen += Fact('other', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:Yes;after=T:SADDLE:3:Yes;other=T:WHEEL:3:No;', Seen, 'the selected row after a Demand Date SetValue in place of the action, then the other component');
    end;
}
