table 50100 "NCR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[50]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50101 "NCR Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[50]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 50100 "NCR Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        ErrorKey: Code[10];
        FailByGet: Boolean;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ' ';
    end;

    procedure Read(Tag: Text; RowNo: Code[10])
    var
        Row: Record "NCR Row";
    begin
        Add(Tag + RowNo);
        if (ErrorKey <> '') and (ErrorKey = RowNo) then begin
            if FailByGet then
                Row.Get('NONE');
            Error('Raised for %1', RowNo);
        end;
    end;

    procedure FailByGetOn(RowNo: Code[10])
    begin
        ErrorKey := RowNo;
        FailByGet := true;
    end;

    procedure Forget()
    begin
        Entries := '';
    end;

    procedure Take() Taken: Text
    begin
        Taken := Entries.TrimEnd(' ');
        Entries := '';
    end;

    procedure FailOn(RowNo: Code[10])
    begin
        ErrorKey := RowNo;
        FailByGet := false;
    end;
}

page 50100 "NCR List"
{
    PageType = List;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CloseIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Read('R', Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

page 50101 "NCR List No Trigger"
{
    PageType = List;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

page 50102 "NCR List Ext"
{
    PageType = List;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

pageextension 50100 "NCR List Ext Ext" extends "NCR List Ext"
{
    var
        ExtLog: Codeunit "NCR Log";

    trigger OnAfterGetRecord()
    begin
        ExtLog.Read('X', Rec."No.");
    end;
}

page 50103 "NCR List Curr"
{
    PageType = List;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Read('R', Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('U' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

page 50104 "NCR List Temp"
{
    PageType = List;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnOpenPage()
    var
        Row: Record "NCR Row";
    begin
        Row.FindSet();
        repeat
            Rec := Row;
            Rec.Insert();
        until Row.Next() = 0;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Read('R', Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

page 50105 "NCR Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Read('R', Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

page 50106 "NCR Card"
{
    PageType = Card;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Read('R', Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

page 50107 "NCR Part"
{
    PageType = ListPart;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Read('P', Rec."No.");
    end;
}

page 50108 "NCR Part 2"
{
    PageType = ListPart;
    SourceTable = "NCR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Read('S', Rec."No.");
    end;
}

page 50109 "NCR Host One"
{
    PageType = ListPlus;
    SourceTable = "NCR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NCR Part") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

page 50110 "NCR Host Two"
{
    PageType = ListPlus;
    SourceTable = "NCR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NCR Part") { ApplicationArea = All; }
            part(Lines2; "NCR Part 2") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "NCR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;
}

// Outside the measured shapes of the new line on a stored Worksheet opened with OpenView: an empty view, and a host of a part
// that declares Visible. Both keep main's answer.
page 50112 "NCR Worksheet Host Vis"
{
    PageType = Worksheet;
    SourceTable = "NCR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Hosts)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "NCR Part") { ApplicationArea = All; Visible = ShowLines; }
        }
    }

    var
        ShowLines: Boolean;
}
