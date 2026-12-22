// al-runner issue 10256, the reporter's repro (part-filter-update and part-filter-update-test) as filed, without its namespace line.
// The host's source table: one row per assembled item.

table 51080 "Repro Filter Upd Host"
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

// The part's temporary rows: one per component of the host's item.

table 51081 "Repro Filter Upd Line"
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

// A ListPart over a temporary table. Its host fills it through Refill: Refill drops every row, inserts one row per
// component of the host's item, filters on the item and updates the part with CurrPage.Update(false).
//
// This mirrors a partner ListPart on a temporary BOM table whose host action calls the part's procedures: one does
// Rec.Reset(), Rec.SetRange("Item No.", ...) and Rec.DeleteAll(false) and inserts the rows again, another ends with
// Rec.SetRange(...) and CurrPage.Update(false).

page 51082 "Repro Filter Upd Lines"
{
    PageType = ListPart;
    SourceTable = "Repro Filter Upd Line";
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

// A Card host that fills its ListPart when it reads its row, and again from an action, as a partner planning card
// calls its part's refill procedures from OnAfterGetRecord and from its "Update" action.

page 51083 "Repro Filter Upd Card"
{
    PageType = Card;
    SourceTable = "Repro Filter Upd Host";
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
            part(Lines; "Repro Filter Upd Lines")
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

// What First() finds on a ListPart after the test filtered the part, the host's action refilled it (ending with the
// part's own CurrPage.Update(false)), and the test set the same filter again.
//
// Business Central finds the filtered row. The last test is the control: the same action and filter, without the
// test's filter before the action.
codeunit 51090 "Repro Part Filter Update Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";

    [Test]
    procedure FirstFindsTheFilteredRowAfterTheActionWhenThePartWasFilteredBefore()
    var
        ReproFilterUpdCard: TestPage "Repro Filter Upd Card";
    begin
        OpenTheCard(ReproFilterUpdCard);
        ReproFilterUpdCard.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(ReproFilterUpdCard.Lines.First(), 'A row for SADDLE before the action');

        ReproFilterUpdCard.UpdateLines.Invoke();

        ReproFilterUpdCard.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(ReproFilterUpdCard.Lines.First(), 'A row for SADDLE after the action');
        Assert.AreEqual('SADDLE', ReproFilterUpdCard.Lines."Component No.".Value(), 'The row First() found after the action');
        ReproFilterUpdCard.Close();
    end;

    [Test]
    procedure FirstFindsTheFilteredRowAfterTheActionWhenThePartWasNotFilteredBefore()
    var
        ReproFilterUpdCard: TestPage "Repro Filter Upd Card";
    begin
        OpenTheCard(ReproFilterUpdCard);

        ReproFilterUpdCard.UpdateLines.Invoke();

        ReproFilterUpdCard.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(ReproFilterUpdCard.Lines.First(), 'A row for SADDLE after the action');
        Assert.AreEqual('SADDLE', ReproFilterUpdCard.Lines."Component No.".Value(), 'The row First() found after the action');
        ReproFilterUpdCard.Close();
    end;

    local procedure OpenTheCard(var ReproFilterUpdCard: TestPage "Repro Filter Upd Card")
    var
        ReproFilterUpdHost: Record "Repro Filter Upd Host";
    begin
        if not ReproFilterUpdHost.Get('KIT') then begin
            ReproFilterUpdHost."No." := 'KIT';
            ReproFilterUpdHost.Insert();
        end;
        ReproFilterUpdCard.OpenEdit();
        ReproFilterUpdCard.GoToRecord(ReproFilterUpdHost);
    end;
}

