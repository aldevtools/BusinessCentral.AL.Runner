table 81300 "ORS Row"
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

codeunit 81301 "ORS Seen"
{
    SingleInstance = true;

    var
        Values: Dictionary of [Text, Integer];

    procedure Put(Name: Text; Value: Integer)
    begin
        Values.Set(Name, Value);
    end;

    procedure Get(Name: Text): Integer
    var
        Value: Integer;
    begin
        if Values.Get(Name, Value) then
            exit(Value);
        exit(-1);
    end;

    procedure Reset()
    begin
        Clear(Values);
    end;

    procedure Seed()
    var
        Row: Record "ORS Row";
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

// Request pages over the database table (al-runner issue 10012, corpus PR 1902 Req_*).
report 81302 "ORS Req NoRow"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "ORS Row";
        layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

        trigger OnOpenPage()
        begin
            Rec.Init();
            Rec.Id := 99;
            Rec.Descr := 'nostored';
        end;
    }

    trigger OnPreReport()
    var
        Seen: Codeunit "ORS Seen";
    begin
        Seen.Put('pre', Rec.Id);
    end;
}

report 81303 "ORS Req Changed"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "ORS Row";
        layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

        trigger OnOpenPage()
        begin
            Rec.Get(3);
            Rec.Descr := 'unsaved';
        end;
    }

    trigger OnPreReport()
    var
        Seen: Codeunit "ORS Seen";
    begin
        Seen.Put('pre', Rec.Id);
    end;
}

report 81304 "ORS Req Filtered"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "ORS Row";
        layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

        trigger OnOpenPage()
        begin
            Rec.SetRange(Grp, 'A');
            Rec.Get(4);
        end;
    }

    trigger OnPreReport()
    var
        Seen: Codeunit "ORS Seen";
    begin
        Seen.Put('pre', Rec.Id);
    end;
}

// Not measured: a request page in another key, over a temporary source, with a row trigger.
report 81305 "ORS Req Key"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "ORS Row";
        layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

        trigger OnOpenPage()
        begin
            Rec.SetCurrentKey(Grp, Id);
            Rec.Init();
            Rec.Id := 99;
            Rec.Grp := 'A';
        end;
    }

    trigger OnPreReport()
    var
        Seen: Codeunit "ORS Seen";
    begin
        Seen.Put('pre', Rec.Id);
    end;
}

report 81306 "ORS Req NoRow Trigger"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "ORS Row";
        layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

        trigger OnOpenPage()
        begin
            Rec.Init();
            Rec.Id := 99;
        end;

        trigger OnAfterGetRecord()
        begin
        end;
    }

    trigger OnPreReport()
    var
        Seen: Codeunit "ORS Seen";
    begin
        Seen.Put('pre', Rec.Id);
    end;
}

// The cards and lists of corpus PR 1902 (OrNoStoredRowPages.al): OnOpenPage leaves Rec on (A, 99), a row no table row has.
page 81310 "ORS Card DbKey"
{
    PageType = Card;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout { area(Content) { group(General) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(GrpCtl; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

page 81311 "ORS List DbKey"
{
    PageType = List;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(GrpCtl; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

page 81312 "ORS Card DbSetKey"
{
    PageType = Card;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(General) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(GrpCtl; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.SetCurrentKey(Grp, Id);
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

page 81313 "ORS List DbSetKey"
{
    PageType = List;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(GrpCtl; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.SetCurrentKey(Grp, Id);
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

page 81314 "ORS Ws TempKey"
{
    PageType = Worksheet;
    SourceTable = "ORS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(GrpCtl; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Add(1, 'B');
        Add(2, 'A');
        Add(3, 'A');
        Add(4, 'C');
        Rec.SetCurrentKey(Grp, Id);
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;

    local procedure Add(NewId: Integer; NewGrp: Code[10])
    begin
        Rec.Init();
        Rec.Id := NewId;
        Rec.Grp := NewGrp;
        Rec.Insert();
    end;
}

// Not measured: a Worksheet over the database table in such a key.
page 81315 "ORS Ws DbKey"
{
    PageType = Worksheet;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(GrpCtl; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.SetCurrentKey(Grp, Id);
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

// Not measured: a page with a part, a row trigger, and a lookup-mode open.
page 81316 "ORS Card DbKey Trigger"
{
    PageType = Card;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout { area(Content) { group(General) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 81317 "ORS Row Part"
{
    PageType = ListPart;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}

page 81318 "ORS Card DbKey Part"
{
    PageType = Card;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Grp, Id);

    layout
    {
        area(Content)
        {
            group(General) { field(IdCtl; Rec.Id) { ApplicationArea = All; } }
            part(Lines; "ORS Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}

page 81319 "ORS List TempKey"
{
    PageType = List;
    SourceTable = "ORS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(GrpCtl; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Add(1, 'B');
        Add(2, 'A');
        Add(3, 'A');
        Add(4, 'C');
        Rec.SetCurrentKey(Grp, Id);
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;

    local procedure Add(NewId: Integer; NewGrp: Code[10])
    begin
        Rec.Init();
        Rec.Id := NewId;
        Rec.Grp := NewGrp;
        Rec.Insert();
    end;
}

// Not measured: a modal List in such a key with a filter on Rec.
page 81320 "ORS List DbKey Filtered"
{
    PageType = List;
    SourceTable = "ORS Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(GrpCtl; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.SetCurrentKey(Grp, Id);
        Rec.SetRange(Grp, 'B');
        Rec.Init();
        Rec.Id := 99;
        Rec.Grp := 'A';
    end;
}
