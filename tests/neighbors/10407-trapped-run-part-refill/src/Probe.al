// A copy of the corpus probe pages/parts/PartRefillTrappedRun.al (al-runner issue 10407), one copy for the neighbor check and
// the Rust test crates/al-test-cli/tests/suite/part_refill_trapped_run.rs. The controls, which never reach the gate (no test
// filter before the action, the reads after each header SetValue on both routes, the filter without an action and Propose
// without a header SetValue), are in codeunits of their own, "LT PFT Route Controls" and "LT PFT Header Controls", so no
// test that main refuses runs before them.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-trap-method
// Scope: in-scope
// local object: a part that fills itself from its host's header fields and keeps the rows it finds again, and a Card host
//   whose header fields and actions call it, are what is under test
// Fixtures used: shared Assert (60021); the Card cells of PartRefillCardAction.al (table 79070 "LT PFU Host", pages 79074
//   "LT PFU Card" and 79083 "LT PFU Select Card" with their parts and tables); own table 79084, pages 79085 and 79086, test
//   codeunits 79087 and 79088
// Probe (al-runner issue 10407, follow-up of PartRefillCardAction.al and al-runner issue 10256): what First() finds on a
//   Card's temporary ListPart after the test filtered the part, the host's action refilled it and asked the part's Update, and
//   the test set the same filter again, when the host was opened another way or the part was filled another way than the cells
//   of PartRefillCardAction.al measure.
//   "LT PFT Route Tests" changes one fact of those cells, the route: the host opened by a Page variable with SetTableView and
//   SetRecord, then TestPage.Trap() and Run(), and by a static Page.Run(Id, Rec) behind Trap.
//   "LT PFT Header Tests" uses a Card whose part is empty at the open and fills itself only from the host: the Demand field's
//   OnValidate calls the part's SetDemand (which fills without an Update), the Demand Date field's OnValidate calls
//   SetDemandDate and ShowData (which filters the part's Rec on the item and asks its own CurrPage.Update(false)). Every fill
//   resets the part's Rec, increments the part's round, and keeps a row it finds again (Get and Modify of Round only), so a
//   Selected the test set stays unless the client dropped it. The Propose action calls SetDemand and ShowData and ends with
//   the host's CurrPage.Lines.Page.Update(false); the Propose Host Update action calls SetDemand and only the host's Update.
//   Results are `name=Found:Component No.` (and `:Round`, `:Selected`).
//   Route cells: on both trapped routes First() finds the filtered row after the action, without and with a write of a code
//   outside the filter into Component No. before it (SEAT, then SADDLE again), and the test's later filter on the other
//   component finds it. On the Select Card both trapped routes give round 1 before the action and round 4 after it with
//   Selected No (OpenEdit with GoToRecord gave rounds 2 and 5 in PartRefillCardAction.al).
//   Header cells, on OpenEdit and on the trapped Page variable Run(): the part shows no row at the open, WHEEL round 1 after
//   the Demand SetValue and WHEEL round 2 after the Demand Date SetValue; the test's filter finds SADDLE round 2 before
//   either action and SADDLE round 3 after it, with Selected Yes when the test set it before the action and No otherwise;
//   after Propose the filter on the other component finds WHEEL round 3, Selected No. Without an action the test's filter
//   finds SADDLE round 2; Propose without a header SetValue first finds no row before it and SADDLE round 1 after it.
// Not measured (a runner must refuse these, not serve them on this file's authority): the header cells on a static
//   Page.Run(Id, Rec) behind Trap and on OpenView; the Round Card of PartRefillCardAction.al on a trapped route; a trapped
//   Page variable Run() without SetTableView; Selected set to false; the test's filter on another field than Component No.;
//   Next, or a field read, after the probe's last First; a host step other than an action between the test's two filters.
// BC versions: 27-29
table 79084 "LT PFT Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Item No."; Code[20])
        {
            DataClassification = CustomerContent;
        }
        field(2; "Line No."; Integer)
        {
            DataClassification = CustomerContent;
        }
        field(3; "Component No."; Code[20])
        {
            DataClassification = CustomerContent;
        }
        field(4; Round; Integer)
        {
            DataClassification = CustomerContent;
        }
        field(5; Selected; Boolean)
        {
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Item No.", "Line No.")
        {
            Clustered = true;
        }
    }
}

page 79085 "LT PFT Lines"
{
    PageType = ListPart;
    SourceTable = "LT PFT Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Component No."; Rec."Component No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Round; Rec.Round)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Selected; Rec.Selected)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    var
        ItemNo: Code[20];
        Demand: Decimal;
        DemandDate: Date;
        Rounds: Integer;

    procedure SetDemand(NewItemNo: Code[20]; NewDemand: Decimal)
    begin
        ItemNo := NewItemNo;
        Demand := NewDemand;
        Rounds += 1;
        Rec.Reset();
        KeepLine(10000, 'WHEEL');
        KeepLine(20000, 'SADDLE');
    end;

    procedure SetDemandDate(NewDemandDate: Date)
    begin
        DemandDate := NewDemandDate;
        Rounds += 1;
        Rec.Reset();
        KeepLine(10000, 'WHEEL');
        KeepLine(20000, 'SADDLE');
    end;

    procedure ShowData()
    begin
        Rec.SetRange("Item No.", ItemNo);
        CurrPage.Update(false);
    end;

    local procedure KeepLine(LineNo: Integer; ComponentNo: Code[20])
    begin
        if Rec.Get(ItemNo, LineNo) then begin
            Rec.Round := Rounds;
            Rec.Modify();
            exit;
        end;
        Rec.Init();
        Rec."Item No." := ItemNo;
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Round := Rounds;
        Rec.Insert();
    end;
}

page 79086 "LT PFT Card"
{
    PageType = Card;
    SourceTable = "LT PFU Host";
    ApplicationArea = All;
    UsageCategory = Administration;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.")
                {
                    ApplicationArea = All;
                }
                field(DemandQty; DemandQty)
                {
                    ApplicationArea = All;
                    Caption = 'Demand';

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetDemand(Rec."No.", DemandQty);
                    end;
                }
                field(DemandDate; DemandDate)
                {
                    ApplicationArea = All;
                    Caption = 'Demand Date';

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetDemandDate(DemandDate);
                        CurrPage.Lines.Page.ShowData();
                    end;
                }
            }
            part(Lines; "LT PFT Lines")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Propose)
            {
                ApplicationArea = All;
                Caption = 'Propose';

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.SetDemand(Rec."No.", DemandQty);
                    CurrPage.Lines.Page.ShowData();
                    CurrPage.Lines.Page.Update(false);
                end;
            }
            action(ProposeHostUpdate)
            {
                ApplicationArea = All;
                Caption = 'Propose Host Update';

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.SetDemand(Rec."No.", DemandQty);
                    CurrPage.Lines.Page.Update(false);
                end;
            }
        }
    }

    var
        DemandQty: Decimal;
        DemandDate: Date;
}

codeunit 79087 "LT PFT Route Tests"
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

    local procedure Fact(Name: Text; Found: Boolean; Shown: Text): Text
    begin
        if Found then
            exit(Name + '=T:' + Shown + ';');
        exit(Name + '=F:' + Shown + ';');
    end;

    local procedure RunCardTrapped(var Card: TestPage "LT PFU Card")
    var
        Host: Record "LT PFU Host";
        CardPage: Page "LT PFU Card";
    begin
        Host.SetRange("No.", 'KIT');
        CardPage.SetTableView(Host);
        Host.FindFirst();
        CardPage.SetRecord(Host);
        Card.Trap();
        CardPage.Run();
    end;

    local procedure RunSelectCardTrapped(var Card: TestPage "LT PFU Select Card")
    var
        Host: Record "LT PFU Host";
        CardPage: Page "LT PFU Select Card";
    begin
        Host.SetRange("No.", 'KIT');
        CardPage.SetTableView(Host);
        Host.FindFirst();
        CardPage.SetRecord(Host);
        Card.Trap();
        CardPage.Run();
    end;

    [Test]
    procedure TrappedPageVarRun_FilterBeforeAction_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFU Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('before', Found, Card.Lines."Component No.".Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE;after=T:SADDLE;', Seen, 'the filtered row before and after the action');
    end;

    [Test]
    procedure TrappedStaticRun_FilterBeforeAction_FirstFindsFilteredRow()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        Host.Get('KIT');
        Card.Trap();
        Page.Run(Page::"LT PFU Card", Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('before', Found, Card.Lines."Component No.".Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE;after=T:SADDLE;', Seen, 'the filtered row before and after the action');
    end;

    [Test]
    procedure TrappedPageVarRun_OtherComponentAfterAction_FirstFindsIt()
    var
        Card: TestPage "LT PFU Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('before', Found, Card.Lines."Component No.".Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Found := Card.Lines.First();
        Seen += Fact('other', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE;after=T:SADDLE;other=T:WHEEL;', Seen, 'the filtered row, then the other component');
    end;

    [Test]
    procedure TrappedPageVarRun_SelectedBeforeAction_FirstFindsRefilledRow()
    var
        Card: TestPage "LT PFU Select Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunSelectCardTrapped(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Card.Lines.Selected.SetValue(true);
        Seen := Fact('before', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ':' + Card.Lines.Selected.Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ':' + Card.Lines.Selected.Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:1:Yes;after=T:SADDLE:4:No;', Seen, 'the selected row before the action and the filtered row after it');
    end;

    [Test]
    procedure TrappedStaticRun_SelectedBeforeAction_FirstFindsRefilledRow()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Select Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        Host.Get('KIT');
        Card.Trap();
        Page.Run(Page::"LT PFU Select Card", Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Card.Lines.Selected.SetValue(true);
        Seen := Fact('before', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ':' + Card.Lines.Selected.Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ':' + Card.Lines.Selected.Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:1:Yes;after=T:SADDLE:4:No;', Seen, 'the selected row before the action and the filtered row after it');
    end;
    [Test]
    procedure TrappedPageVarRun_SetValueBeforeAction_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFU Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Card.Lines."Component No.".SetValue('SEAT');
        Seen := Fact('set', Found, Card.Lines."Component No.".Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('set=T:SEAT;after=T:SADDLE;', Seen, 'a write to the held row before the action');
    end;

    [Test]
    procedure TrappedStaticRun_SetValueBeforeAction_FirstFindsFilteredRow()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        Host.Get('KIT');
        Card.Trap();
        Page.Run(Page::"LT PFU Card", Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Card.Lines."Component No.".SetValue('SEAT');
        Seen := Fact('set', Found, Card.Lines."Component No.".Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('set=T:SEAT;after=T:SADDLE;', Seen, 'a write to the held row before the action');
    end;
}

codeunit 79088 "LT PFT Header Tests"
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
    procedure OpenEdit_HeaderSetValues_FilterBeforeAction_FirstFindsFilteredRow()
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
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:No;after=T:SADDLE:3:No;', Seen, 'the filtered row before and after the action');
    end;

    [Test]
    procedure TrappedPageVarRun_HeaderSetValues_FilterBeforeAction_FirstFindsFilteredRow()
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
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:No;after=T:SADDLE:3:No;', Seen, 'the filtered row before and after the action');
    end;

    [Test]
    procedure OpenEdit_HeaderSetValues_SelectedBeforeAction_SelectedKept()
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
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Found := Card.Lines.First();
        Seen += Fact('other', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:Yes;after=T:SADDLE:3:Yes;other=T:WHEEL:3:No;', Seen, 'the selected row after the action, then the other component');
    end;

    [Test]
    procedure TrappedPageVarRun_HeaderSetValues_SelectedBeforeAction_SelectedKept()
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
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Found := Card.Lines.First();
        Seen += Fact('other', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:Yes;after=T:SADDLE:3:Yes;other=T:WHEEL:3:No;', Seen, 'the selected row after the action, then the other component');
    end;

    [Test]
    procedure TrappedPageVarRun_HeaderSetValues_HostUpdateOnly_SelectedKept()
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
        Card.ProposeHostUpdate.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:Yes;after=T:SADDLE:3:Yes;', Seen, 'the selected row after an action that asks only the host''s Update');
    end;

    [Test]
    procedure TrappedPageVarRun_HeaderSetValues_HostUpdateOnly_FirstFindsFilteredRow()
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
        Card.ProposeHostUpdate.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:No;after=T:SADDLE:3:No;', Seen, 'the filtered row after an action that asks only the host''s Update');
    end;

    [Test]
    procedure OpenEdit_HeaderSetValues_HostUpdateOnly_SelectedKept()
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
        Card.ProposeHostUpdate.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:Yes;after=T:SADDLE:3:Yes;', Seen, 'the filtered row after an action that asks only the host''s Update');
    end;

    [Test]
    procedure OpenEdit_HeaderSetValues_HostUpdateOnly_FirstFindsFilteredRow()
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
        Card.ProposeHostUpdate.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2:No;after=T:SADDLE:3:No;', Seen, 'the filtered row after an action that asks only the host''s Update');
    end;

}

codeunit 79090 "LT PFT Route Controls"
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

    local procedure Fact(Name: Text; Found: Boolean; Shown: Text): Text
    begin
        if Found then
            exit(Name + '=T:' + Shown + ';');
        exit(Name + '=F:' + Shown + ';');
    end;

    local procedure RunCardTrapped(var Card: TestPage "LT PFU Card")
    var
        Host: Record "LT PFU Host";
        CardPage: Page "LT PFU Card";
    begin
        Host.SetRange("No.", 'KIT');
        CardPage.SetTableView(Host);
        Host.FindFirst();
        CardPage.SetRecord(Host);
        Card.Trap();
        CardPage.Run();
    end;

    [Test]
    procedure TrappedPageVarRun_NoFilterBeforeAction_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFU Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('after=T:SADDLE;', Seen, 'the filtered row after the action');
    end;
}

codeunit 79091 "LT PFT Header Controls"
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
    procedure TrappedPageVarRun_HeaderSetValues_NoFilterBeforeAction_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFT Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        SetHeader(Card);
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('after=T:SADDLE:3:No;', Seen, 'the filtered row after the action');
    end;

    [Test]
    procedure TrappedPageVarRun_HeaderSetValues_ReadAtEachStep()
    var
        Card: TestPage "LT PFT Card";
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        Seen := 'open=' + Format(Card.Lines.First()) + ';';
        Card.DemandQty.SetValue(5);
        Seen += 'qty=' + Format(Card.Lines.First()) + ':' + Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ';';
        Card.DemandDate.SetValue(DMY2Date(1, 3, 2030));
        Seen += 'date=' + Format(Card.Lines.First()) + ':' + Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ';';
        Card.Close();
        Assert.AreEqual('open=No;qty=Yes:WHEEL:1;date=Yes:WHEEL:2;', Seen, 'the part after each header SetValue');
    end;

    [Test]
    procedure OpenEdit_HeaderSetValues_ReadAtEachStep()
    var
        Card: TestPage "LT PFT Card";
        Seen: Text;
    begin
        Initialize();
        OpenCardForEdit(Card);
        Seen := 'open=' + Format(Card.Lines.First()) + ';';
        Card.DemandQty.SetValue(5);
        Seen += 'qty=' + Format(Card.Lines.First()) + ':' + Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ';';
        Card.DemandDate.SetValue(DMY2Date(1, 3, 2030));
        Seen += 'date=' + Format(Card.Lines.First()) + ':' + Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value() + ';';
        Card.Close();
        Assert.AreEqual('open=No;qty=Yes:WHEEL:1;date=Yes:WHEEL:2;', Seen, 'the part after each header SetValue');
    end;

    [Test]
    procedure OpenEdit_HeaderSetValues_FilterWithoutAction_FirstFindsFilteredRow()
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
        Seen := Fact('first', Found, Card);
        Card.Close();
        Assert.AreEqual('first=T:SADDLE:2:No;', Seen, 'the filtered row after the header SetValues, without an action');
    end;

    [Test]
    procedure TrappedPageVarRun_HeaderSetValues_FilterWithoutAction_FirstFindsFilteredRow()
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
        Seen := Fact('first', Found, Card);
        Card.Close();
        Assert.AreEqual('first=T:SADDLE:2:No;', Seen, 'the filtered row after the header SetValues, without an action');
    end;

    [Test]
    procedure OpenEdit_NoHeaderSetValue_FilterBeforeAction_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFT Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        OpenCardForEdit(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Seen := 'before=' + Format(Card.Lines.First()) + ';';
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=No;after=T:SADDLE:1:No;', Seen, 'the filtered row after Propose without a header SetValue');
    end;

    [Test]
    procedure TrappedPageVarRun_NoHeaderSetValue_FilterBeforeAction_FirstFindsFilteredRow()
    var
        Card: TestPage "LT PFT Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        RunCardTrapped(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Seen := 'before=' + Format(Card.Lines.First()) + ';';
        Card.Propose.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card);
        Card.Close();
        Assert.AreEqual('before=No;after=T:SADDLE:1:No;', Seen, 'the filtered row after Propose without a header SetValue');
    end;
}
