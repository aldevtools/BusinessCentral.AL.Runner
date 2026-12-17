// The shapes next to corpus PR 2359 (NreOpenModes.al): OnNewRecord at the open of a page over a view with no row.
table 79900 "NB Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 79901 "NB Log"
{
    SingleInstance = true;

    var
        RaiseMode: Text;
        NewRecordCount: Integer;

    procedure Start(NewRaiseMode: Text)
    begin
        RaiseMode := NewRaiseMode;
        NewRecordCount := 0;
    end;

    procedure Seed(NewRaiseMode: Text)
    var
        Row: Record "NB Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Start(NewRaiseMode);
        ClearLastError();
    end;

    procedure NewRecords(): Integer
    begin
        exit(NewRecordCount);
    end;

    procedure NewRecordRan()
    var
        Row: Record "NB Row";
    begin
        NewRecordCount += 1;
        case RaiseMode of
            'error':
                Error('NB new record raised');
            'write':
                begin
                    Row.Id := 500 + NewRecordCount;
                    Row.Insert();
                    Error('NB new record raised after a write');
                end;
            'get':
                Row.Get(-1);
        end;
    end;
}

page 79902 "NB List"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79903 "NB Card"
{
    PageType = Card;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79904 "NB Document"
{
    PageType = Document;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79905 "NB List Ext Base"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
}

pageextension 79906 "NB List Ext" extends "NB List Ext Base"
{
    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79907 "NB List Event"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
}

codeunit 79908 "NB Event Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB List Event", 'OnNewRecordEvent', '', false, false)]
    local procedure OnNewRecordSub(var Rec: Record "NB Row")
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79909 "NB List Agcr"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79910 "NB List NoFilter"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79911 "NB Card Agcr"
{
    PageType = Card;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 79912 "NB Card RO"
{
    PageType = Card;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79913 "NB List RO"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79914 "NB List RO NoInsert"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}
