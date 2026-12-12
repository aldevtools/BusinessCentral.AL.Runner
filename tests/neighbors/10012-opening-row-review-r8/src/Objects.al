// Starts next to the cells corpus PR 1902 measures (al-runner issue 10012, review round 8): each differs from a measured cell
// in one fact. Rows: 1 B d1, 2 A d2, 3 A d3, 4 A d4, 5 B d5.
table 81430 "ORE Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Grp; Code[10]) { }
        field(3; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByGrp; Grp, Id) { }
    }
}

codeunit 81431 "ORE Seed"
{
    procedure Seed()
    var
        Row: Record "ORE Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 5 do begin
            Row.Id := i;
            if i in [2, 3, 4] then
                Row.Grp := 'A'
            else
                Row.Grp := 'B';
            Row.Descr := 'd' + Format(i);
            Row.Insert();
        end;
        Commit();
    end;
}

// Measured cell (ListDbKey): the base OnOpenPage leaves Rec on a primary key no row has.
page 81432 "ORE List MissingKey"
{
    PageType = List;
    SourceTable = "ORE Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DescrCtl; Rec.Descr) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

// Other start state: a stored key with a value its row does not hold.
page 81433 "ORE List Unsaved"
{
    PageType = List;
    SourceTable = "ORE Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DescrCtl; Rec.Descr) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.Get(3);
        Rec.Descr := 'unsaved';
    end;
}

page 81434 "ORE TempList Unsaved"
{
    PageType = List;
    SourceTable = "ORE Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DescrCtl; Rec.Descr) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Add(1, 'B');
        Add(2, 'A');
        Add(3, 'A');
        Add(4, 'C');
        Rec.SetCurrentKey(Grp, Id);
        Rec.Get(3);
        Rec.Descr := 'unsaved';
    end;

    local procedure Add(NewId: Integer; NewGrp: Code[10])
    begin
        Rec.Init();
        Rec.Id := NewId;
        Rec.Grp := NewGrp;
        Rec.Descr := 'd' + Format(NewId);
        Rec.Insert();
    end;
}

// Other OnOpenPage owner: the base page has none, an extension leaves Rec on the missing key.
page 81435 "ORE List ExtOnly"
{
    PageType = List;
    SourceTable = "ORE Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}

pageextension 81436 "ORE List ExtOnly Ext" extends "ORE List ExtOnly"
{
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

page 81437 "ORE Card ExtOnly"
{
    PageType = Card;
    SourceTable = "ORE Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout { area(Content) { group(General) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}

pageextension 81438 "ORE Card ExtOnly Ext" extends "ORE Card ExtOnly"
{
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

// The base trigger leaves a stored row, the extension then leaves the missing key.
page 81439 "ORE List BaseAndExt"
{
    PageType = List;
    SourceTable = "ORE Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 98;
        Rec.Grp := 'A';
    end;
}

pageextension 81440 "ORE List BaseAndExt Ext" extends "ORE List BaseAndExt"
{
    trigger OnOpenPage()
    begin
        Rec.Id := 99;
    end;
}

// Other filter state: the start row (5, Grp B) is a stored row outside the filter Grp = A.
report 81441 "ORE Req OutsideFilter"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "ORE Row";
        layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

        trigger OnOpenPage()
        begin
            Rec.SetRange(Grp, 'A');
            Rec.Get(5);
        end;
    }
}

// Measured cell (Req_Filtered): the start row (4, Grp A) is inside the filter.
report 81442 "ORE Req InsideFilter"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "ORE Row";
        layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

        trigger OnOpenPage()
        begin
            Rec.SetRange(Grp, 'A');
            Rec.Get(4);
        end;
    }
}
