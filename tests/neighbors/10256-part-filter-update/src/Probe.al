// A copy of the corpus probe pages/parts/PartRefillCardAction.al (al-runner issue 10256), one copy for the neighbor check and
// the Rust test crates/al-test-cli/tests/suite/part_left_view_test_filter.rs. The two controls without the test's filter before
// the action are in a codeunit of their own at the end ("LT PFU Controls"), so no test that main refuses runs before them.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testfilter/testfilter-setfilter-method
// Scope: in-scope
// local object: the part's own refill (Reset, DeleteAll, Insert, SetRange and CurrPage.Update(false)) called from a Card host's
//   OnAfterGetRecord and from its action is what is under test
// Fixtures used: shared Assert (60021); own tables 79070-79072, pages 79073-79076, test codeunit 79077
// Probe (al-runner issue 10256, follow-up of PartRefillTestFilter.al): a Card host whose OnAfterGetRecord and whose action call a
//   procedure of its ListPart on a temporary table. The procedure resets the part's Rec, deletes every row, inserts one row per
//   component (WHEEL at line 10000, SADDLE at 20000), filters Rec on the host's item and ends with CurrPage.Update(false). The
//   test filters the part on Component No. with Filter.SetFilter and calls First() before the action, invokes the action, sets
//   the same filter again and calls First() and reads the row. Cells: the host opened with OpenEdit and with OpenView; without
//   the test's filter and First() before the action (the control); and a part whose rows carry the round that inserted them
//   (the host's OnAfterGetRecord counts its calls and inserts that count, the action inserts 100), so the row First() finds
//   after the action tells the rows the part showed before it from the action's refill and from a later OnAfterGetRecord's.
//   Results are `name=Found:Component No.` (and `:Round`). First() finds the filtered row in every cell; on the Round Card the
//   row before the action is round 2 (OnAfterGetRecord's second call) and after it round 5: neither the row the part showed
//   before the action nor the action's own refill (100), but the refill of the host's OnAfterGetRecord calls after the action.
//   Measured on a local BC of each version the corpus CI requires, with that CI's builds, compiler and test runners.
// BC versions: 27, 28, 29
table 79070 "LT PFU Host"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20])
        {
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "No.")
        {
            Clustered = true;
        }
    }
}

table 79071 "LT PFU Line"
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
    }

    keys
    {
        key(PK; "Item No.", "Line No.")
        {
            Clustered = true;
        }
    }
}

table 79072 "LT PFU Round Line"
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
    }

    keys
    {
        key(PK; "Item No.", "Line No.")
        {
            Clustered = true;
        }
    }
}

page 79073 "LT PFU Lines"
{
    PageType = ListPart;
    SourceTable = "LT PFU Line";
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
                }
                field("Component No."; Rec."Component No.")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    procedure Refill(ItemNo: Code[20])
    begin
        Rec.Reset();
        Rec.DeleteAll();
        AddLine(ItemNo, 10000, 'WHEEL');
        AddLine(ItemNo, 20000, 'SADDLE');
        Rec.SetRange("Item No.", ItemNo);
        CurrPage.Update(false);
    end;

    local procedure AddLine(ItemNo: Code[20]; LineNo: Integer; ComponentNo: Code[20])
    begin
        Rec.Init();
        Rec."Item No." := ItemNo;
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Insert();
    end;
}

page 79074 "LT PFU Card"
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
            }
            part(Lines; "LT PFU Lines")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdateLines)
            {
                ApplicationArea = All;
                Caption = 'Update';

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Refill(Rec."No.");
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec."No.");
    end;
}

page 79075 "LT PFU Round Lines"
{
    PageType = ListPart;
    SourceTable = "LT PFU Round Line";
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
                }
                field("Component No."; Rec."Component No.")
                {
                    ApplicationArea = All;
                }
                field(Round; Rec.Round)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    procedure Refill(ItemNo: Code[20]; NewRound: Integer)
    begin
        Rec.Reset();
        Rec.DeleteAll();
        AddLine(ItemNo, 10000, 'WHEEL', NewRound);
        AddLine(ItemNo, 20000, 'SADDLE', NewRound);
        Rec.SetRange("Item No.", ItemNo);
        CurrPage.Update(false);
    end;

    local procedure AddLine(ItemNo: Code[20]; LineNo: Integer; ComponentNo: Code[20]; NewRound: Integer)
    begin
        Rec.Init();
        Rec."Item No." := ItemNo;
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Round := NewRound;
        Rec.Insert();
    end;
}

page 79076 "LT PFU Round Card"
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
            }
            part(Lines; "LT PFU Round Lines")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdateLines)
            {
                ApplicationArea = All;
                Caption = 'Update';

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Refill(Rec."No.", 100);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Reads += 1;
        CurrPage.Lines.Page.Refill(Rec."No.", Reads);
    end;

    var
        Reads: Integer;
}

codeunit 79077 "LT PFU Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Host: Record "LT PFU Host";
        Line: Record "LT PFU Line";
        RoundLine: Record "LT PFU Round Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        RoundLine.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
    end;

    local procedure Fact(Name: Text; Found: Boolean; ComponentNo: Text): Text
    begin
        if Found then
            exit(Name + '=T:' + ComponentNo + ';');
        exit(Name + '=F:' + ComponentNo + ';');
    end;

    [Test]
    procedure CardPartRefill_FilterBeforeActionOpenEdit_FirstFindsFilteredRow()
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
        Seen := Fact('before', Found, Card.Lines."Component No.".Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE;after=T:SADDLE;', Seen, 'the filtered row before and after the action');
    end;

    [Test]
    procedure CardPartRefill_FilterBeforeActionOpenView_FirstFindsFilteredRow()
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
        Seen := Fact('before', Found, Card.Lines."Component No.".Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE;after=T:SADDLE;', Seen, 'the filtered row before and after the action');
    end;

    [Test]
    procedure CardPartRefill_RoundsFilterBeforeActionOpenEdit_FirstFindsRefilledRow()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('before', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2;after=T:SADDLE:5;', Seen, 'the filtered row before and after the action');
    end;

    [Test]
    procedure CardPartRefill_RoundsFilterBeforeActionOpenView_FirstFindsRefilledRow()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('before', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value());
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen += Fact('after', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value());
        Card.Close();
        Assert.AreEqual('before=T:SADDLE:2;after=T:SADDLE:5;', Seen, 'the filtered row before and after the action');
    end;
}

codeunit 79080 "LT PFU Controls"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Host: Record "LT PFU Host";
        Line: Record "LT PFU Line";
        RoundLine: Record "LT PFU Round Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        RoundLine.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
    end;

    local procedure Fact(Name: Text; Found: Boolean; ComponentNo: Text): Text
    begin
        if Found then
            exit(Name + '=T:' + ComponentNo + ';');
        exit(Name + '=F:' + ComponentNo + ';');
    end;

    [Test]
    procedure CardPartRefill_NoFilterBeforeActionOpenEdit_FirstFindsFilteredRow()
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
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('after', Found, Card.Lines."Component No.".Value());
        Card.Close();
        Assert.AreEqual('after=T:SADDLE;', Seen, 'the filtered row after the action');
    end;

    [Test]
    procedure CardPartRefill_RoundsNoFilterBeforeActionOpenEdit_FirstFindsRefilledRow()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
        Found: Boolean;
        Seen: Text;
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Found := Card.Lines.First();
        Seen := Fact('after', Found, Card.Lines."Component No.".Value() + ':' + Card.Lines.Round.Value());
        Card.Close();
        Assert.AreEqual('after=T:SADDLE:5;', Seen, 'the filtered row after the action');
    end;
}
