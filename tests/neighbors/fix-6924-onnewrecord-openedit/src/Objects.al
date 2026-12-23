// The shapes next to corpus PR 2359 (NreOpenModes.al): an error that leaves OnNewRecord while a page lands on its blank row at OpenEdit.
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
        ActionCount: Integer;
        Hidden: Boolean;

    procedure HideRows()
    begin
        Hidden := true;
    end;

    procedure RowsHidden(): Boolean
    begin
        exit(Hidden);
    end;

    procedure Acted()
    begin
        ActionCount += 1;
    end;

    procedure Actions(): Integer
    begin
        exit(ActionCount);
    end;

    procedure Start(NewRaiseMode: Text)
    begin
        RaiseMode := NewRaiseMode;
        NewRecordCount := 0;
        ActionCount := 0;
        Hidden := false;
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

    procedure Mode(): Text
    begin
        exit(RaiseMode);
    end;

    procedure NewRecordRan()
    begin
        NewRecordCount += 1;
        if RaiseMode = 'error' then
            Error('NB new record raised');
    end;
}

// The wide cases: an error of another code and a write before the error. Not the probe's body (corpus PR 2359 NRE Log).
codeunit 79917 "NB Log Wide"
{
    procedure NewRecordRan()
    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";
    begin
        Log.NewRecordRan();
        case Log.Mode() of
            'write':
                begin
                    Row.Id := 500 + Log.NewRecords();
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

page 79940 "NB List Wide"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Wide: Codeunit "NB Log Wide";
    begin
        Wide.NewRecordRan();
    end;
}

page 79941 "NB List Assign"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Wide: Codeunit "NB Log Wide";
    begin
        Rec.Name := 'x';
        Log.NewRecordRan();
    end;
}

page 79942 "NB List Message"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Wide: Codeunit "NB Log Wide";
    begin
        Message('NB message');
        Log.NewRecordRan();
    end;
}

page 79943 "NB List Find"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    
    begin
        Rec.SetRange(Id, 100, 200);
        if Rec.FindFirst() then;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Wide: Codeunit "NB Log Wide";
    begin
        Log.NewRecordRan();
    end;
}

page 79944 "NB List TestField"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Wide: Codeunit "NB Log Wide";
    begin
        Rec.TestField(Id, 1);
        Log.NewRecordRan();
    end;
}

page 79945 "NB Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    actions
    {
        area(Processing)
        {
            action(One) { ApplicationArea = All; trigger OnAction() begin end; }
            action(Two) { ApplicationArea = All; trigger OnAction() begin end; }
            action(Three) { ApplicationArea = All; trigger OnAction() begin end; }
        }
    }

    trigger OnInit()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Deep: Codeunit "NB Deep 1";
    begin
        Log.NewRecordRan();
    end;
}

page 79946 "NB List Deep"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Deep: Codeunit "NB Deep 1";
    begin
        Rec.Id := 7;
        Rec.Name := 'deep';
        Deep.Run(1);
    end;
}

page 79947 "NB List SourceView"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = where(Id = filter(100..200));

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Deep: Codeunit "NB Deep 1";
    begin
        Log.NewRecordRan();
    end;
}

page 79948 "NB List Action"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act) { ApplicationArea = All; trigger OnAction() var Log: Codeunit "NB Log"; begin Log.Acted(); end; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Deep: Codeunit "NB Deep 1";
    begin
        Log.NewRecordRan();
    end;
}

page 79949 "NB List Rows"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
        Deep: Codeunit "NB Deep 1";
    begin
        Log.NewRecordRan();
    end;
}

codeunit 79950 "NB Deep 1" { procedure Run(N: Integer) var D: Codeunit "NB Deep 2"; begin D.Run(N + 1); end; }
codeunit 79951 "NB Deep 2" { procedure Run(N: Integer) var D: Codeunit "NB Deep 3"; begin D.Run(N + 1); end; }
codeunit 79952 "NB Deep 3" { procedure Run(N: Integer) var D: Codeunit "NB Deep 4"; begin D.Run(N + 1); end; }
codeunit 79953 "NB Deep 4" { procedure Run(N: Integer) var D: Codeunit "NB Deep 5"; begin D.Run(N + 1); end; }
codeunit 79954 "NB Deep 5" { procedure Run(N: Integer) var Log: Codeunit "NB Log"; begin Log.NewRecordRan(); end; }

page 79955 "NB List Sub"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.NewRecordRan();
    end;
}

codeunit 79956 "NB Open Page Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB List Sub", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenPageSub(var Rec: Record "NB Row")
    begin
        Rec.SetRange(Id, 100, 200);
    end;
}

page 79957 "NB Part Page"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }
}

page 79958 "NB Card Part"
{
    PageType = Card;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General) { field(Id; Rec.Id) { ApplicationArea = All; } }
            part(Lines; "NB Part Page") { ApplicationArea = All; }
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
