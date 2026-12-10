table 81200 "OR Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Grp; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByGrp; Grp, Id) { }
    }
}

codeunit 81201 "OR Seen"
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
}

// The reporter's page (al-runner issue 10012): OnOpenPage marks the rows of group A, clears the filter and turns MarkedOnly on,
// leaving Rec on the last marked row.
page 81202 "OR Pick List"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(GrpCtl; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
        if BackToFirst then
            Rec.FindFirst();
    end;

    var
        BackToFirst: Boolean;

    procedure SetRows(var Src: Record "OR Row"; NewBackToFirst: Boolean)
    begin
        BackToFirst := NewBackToFirst;
        Rec.DeleteAll();
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;

    procedure CurrentId(): Integer
    begin
        exit(Rec.Id);
    end;
}

// The same page with OnAfterGetRecord: the open itself reads the opening row.
page 81203 "OR Pick List AGR"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    trigger OnAfterGetRecord()
    begin
        Reads += 1;
    end;

    var
        Reads: Integer;

    procedure SetRows(var Src: Record "OR Row")
    begin
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

// The same page with OnAfterGetCurrRecord.
page 81204 "OR Pick List AGCR"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Seen: Codeunit "OR Seen";
    begin
        Seen.Put('curr', Rec.Id);
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

// A page without row triggers whose page extension declares OnAfterGetRecord.
page 81205 "OR Pick List Ext"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

pageextension 81206 "OR Pick List Ext AGR" extends "OR Pick List Ext"
{
    trigger OnAfterGetRecord()
    var
        Seen: Codeunit "OR Seen";
    begin
        Seen.Put('ext', Rec.Id);
    end;
}

// A page without row triggers whose OnAfterGetCurrRecordEvent has a subscriber.
page 81207 "OR Pick List Sub"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

codeunit 81208 "OR Sub"
{
    EventSubscriberInstance = StaticAutomatic;

    [EventSubscriber(ObjectType::Page, Page::"OR Pick List Sub", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnCurr(var Rec: Record "OR Row")
    var
        Seen: Codeunit "OR Seen";
    begin
        Seen.Put('sub', Rec.Id);
    end;
}

// A List over the database table whose OnOpenPage changes the key and gets a row (run modally: not pinned on main).
page 81209 "OR Db List Key"
{
    PageType = List;
    SourceTable = "OR Row";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(GrpCtl; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetCurrentKey(Grp, Id);
        Rec.Get(4);
    end;
}

// A temporary List whose OnOpenPage fills it, changes the key and moves Rec (run modally: not pinned on main).
page 81210 "OR Temp List Key"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(GrpCtl; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Add(1, 'B');
        Add(2, 'A');
        Add(3, 'A');
        Add(4, 'C');
        Rec.SetCurrentKey(Grp, Id);
        Rec.Get(3);
    end;

    local procedure Add(NewId: Integer; NewGrp: Code[10])
    begin
        Rec.Init();
        Rec.Id := NewId;
        Rec.Grp := NewGrp;
        Rec.Insert();
    end;
}

// A Document page over the database table whose OnOpenPage gets a row other than the first (not a pinned page type).
page 81211 "OR Doc"
{
    PageType = Document;
    SourceTable = "OR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(GrpCtl; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Get(3);
    end;
}

// A list part over the database table, linked to the host's row.
page 81212 "OR Row Part"
{
    PageType = ListPart;
    SourceTable = "OR Row";
    Editable = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }
}

// The reporter's page with a part linked to the current row.
page 81213 "OR Pick List Part"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "OR Row Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

// A request page over the database table whose OnOpenPage filters and gets a row other than the first of its view.
report 81214 "OR Request Rec"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "OR Row";

        layout
        {
            area(Content)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }

        trigger OnOpenPage()
        begin
            Rec.SetRange(Grp, 'A');
            Rec.Get(4);
        end;
    }

    trigger OnPreReport()
    var
        Seen: Codeunit "OR Seen";
    begin
        Seen.Put('pre', Rec.Id);
    end;
}

// A page without row triggers whose OnOpenPageEvent has a subscriber: the subscriber reads Rec.
page 81215 "OR Pick List OpenSub"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

codeunit 81216 "OR Open Sub"
{
    EventSubscriberInstance = StaticAutomatic;

    [EventSubscriber(ObjectType::Page, Page::"OR Pick List OpenSub", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpen(var Rec: Record "OR Row")
    var
        Seen: Codeunit "OR Seen";
    begin
        Seen.Put('opensub', Rec.Id);
    end;
}

// Review round 1 of the opening-row PR: the close after a handler error, and reads after it.

page 81217 "OR Close Q"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        Rec.DeleteAll();
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

page 81218 "OR Close C"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    trigger OnClosePage()
    begin
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        Rec.DeleteAll();
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

page 81219 "OR Close S"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        Rec.DeleteAll();
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

page 81220 "OR Close X"
{
    PageType = List;
    SourceTable = "OR Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'A');
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.SetRange(Grp);
        Rec.MarkedOnly(true);
    end;

    procedure SetRows(var Src: Record "OR Row")
    begin
        Rec.DeleteAll();
        if Src.FindSet() then
            repeat
                Rec := Src;
                Rec.Insert();
            until Src.Next() = 0;
    end;
}

pageextension 81221 "OR Close X Ext" extends "OR Close X"
{
    trigger OnClosePage()
    begin
    end;
}

codeunit 81222 "OR Close Sub"
{
    EventSubscriberInstance = StaticAutomatic;

    [EventSubscriber(ObjectType::Page, Page::"OR Close S", 'OnClosePageEvent', '', false, false)]
    local procedure OnClose(var Rec: Record "OR Row")
    begin
    end;
}
