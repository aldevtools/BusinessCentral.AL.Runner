// Neighbors of al-runner issue 10020: page code asks "was this row written since mark X" of the session's write clock
// (al-data row_writes.rs), not of the SystemRowVersion counter. Each test is a page interaction whose answer reads that
// question: a refill of a temporary source with the values it had (by a field's OnValidate and by an action), a Modify that
// changes nothing, a Rename, a delete of another row, a write of another table only, a temporary source with an SQLTimestamp
// field (its rows carry a row version no stamping write gave on the runner's head) and a database source modified through
// another record. The tests compare the runner's main and head binaries; they are not pins.
table 98200 "LT WC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 98201 "LT WC Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Text; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 98202 "LT WC Stamped Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[50]) { }
        field(3; Version; BigInteger) { SQLTimestamp = true; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

page 98203 "LT WC Temp Rows"
{
    PageType = Worksheet;
    SourceTable = "LT WC Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(GroupFilter; FilterText)
                {
                    Caption = 'Trigger';

                    trigger OnValidate()
                    begin
                        Refill();
                    end;
                }
            }
            repeater(Lines)
            {
                field(Name; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Recalculate)
            {
                trigger OnAction()
                begin
                    Refill();
                end;
            }
            action(TouchCurrent)
            {
                trigger OnAction()
                begin
                    Rec.Modify();
                end;
            }
            action(RenameCurrent)
            {
                trigger OnAction()
                begin
                    Rec.Rename(Rec."Entry No." + 100);
                end;
            }
            action(DeleteLast)
            {
                trigger OnAction()
                var
                    EntryNo: Integer;
                begin
                    EntryNo := Rec."Entry No.";
                    Rec.FindLast();
                    Rec.Delete();
                    Rec.Get(EntryNo);
                end;
            }
            action(WriteOther)
            {
                trigger OnAction()
                var
                    Other: Record "LT WC Other";
                begin
                    Other.Text := 'written';
                    Other.Insert();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Refill();
    end;

    var
        FilterText: Text;

    local procedure Refill()
    var
        i: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for i := 1 to 3 do begin
            Rec.Init();
            Rec."Entry No." := i;
            Rec.Name := StrSubstNo('R%1', i);
            Rec.Insert();
        end;
        Rec.Get(2);
    end;
}

page 98204 "LT WC Stamped Rows"
{
    PageType = Worksheet;
    SourceTable = "LT WC Stamped Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(GroupFilter; FilterText)
                {
                    Caption = 'Trigger';

                    trigger OnValidate()
                    begin
                        Refill();
                    end;
                }
            }
            repeater(Lines)
            {
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Refill();
    end;

    var
        FilterText: Text;

    local procedure Refill()
    var
        i: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for i := 1 to 3 do begin
            Rec.Init();
            Rec."Entry No." := i;
            Rec.Name := StrSubstNo('S%1', i);
            Rec.Insert();
        end;
        Rec.Get(2);
    end;
}

page 98205 "LT WC Db Rows"
{
    PageType = List;
    SourceTable = "LT WC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(TouchThroughOther)
            {
                trigger OnAction()
                var
                    Other: Record "LT WC Row";
                begin
                    Other.Get(Rec."Entry No.");
                    Other.Modify();
                end;
            }
            action(RenameThroughOther)
            {
                trigger OnAction()
                var
                    Other: Record "LT WC Row";
                begin
                    Other.Get(3);
                    Other.Rename(30);
                end;
            }
        }
    }
}
