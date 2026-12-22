// Neighbors of the TestPage.Close() of a page whose save of the changed row fails with an AL error (al-vm
// pages/close_save_failed.rs). Pinned on a Card by corpus testpage/lifecycle/Y67CloseSaveError.al:244-433; measured on the
// other page types by the probe of corpus PR 2066 (assumption close-save-error-page-types). Each test: OpenEdit on the stored
// row R1, a SetValue whose save fails, then Close() raises the error with the code TestWrapped, a second Close() succeeds and
// the row stays as stored.

table 51960 "NLC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        if Rec."Code" = 'BADINS' then
            Error('Table insert refused for %1.', Rec."Code");
    end;

    trigger OnModify()
    begin
        if (Rec.Name = 'FAILMOD') or (Rec.Note = 'FAILNOTE') then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}

page 51962 "NLC Card"
{
    PageType = Card;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51963 "NLC List"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51964 "NLC Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51965 "NLC ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51966 "NLC Document"
{
    PageType = Document;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51967 "NLC ListPart"
{
    PageType = ListPart;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51968 "NLC CardPart"
{
    PageType = CardPart;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51969 "NLC Navigate"
{
    PageType = NavigatePage;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51970 "NLC StdDialog"
{
    PageType = StandardDialog;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51971 "NLC Confirm"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51972 "NLC NoType"
{
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// A PromptDialog with a temporary source table and one field in area(Prompt): the layout the probe measured.
page 51975 "NLC Prompt"
{
    PageType = PromptDialog;
    SourceTable = "NLC Row";
    Extensible = false;
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Prompt)
        {
            field(Name; Rec.Name) { ApplicationArea = All; ShowCaption = false; }
        }
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51976 "NLC Headline"
{
    PageType = HeadlinePart;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51982 "NLC ApiPlain"
{
    PageType = API;
    SourceTable = "NLC Row";
    APIPublisher = 'nlc';
    APIGroup = 'nlc';
    APIVersion = 'v1.0';
    EntityName = 'nlcRowPlain';
    EntitySetName = 'nlcRowsPlain';
    ODataKeyFields = SystemId;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51984 "NLC ConfirmV"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Note := 'validated';
                    end;
                }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 51985 "NLC RowI"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Qty; Integer) { }
        field(3; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    begin
        if Rec.Qty = 99 then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}

table 51986 "NLC RowP"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

page 51987 "NLC ListV"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Note := 'validated';
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51988 "NLC ListI"
{
    PageType = List;
    SourceTable = "NLC RowI";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51989 "NLC ListT"
{
    PageType = List;
    SourceTable = "NLC Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51990 "NLC ConfirmP"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC RowP";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

codeunit 51991 "NLC Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;
}

table 51992 "NLC RowF"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table insert ' + Rec."Code" + ' name=' + Rec.Name);
        if (Rec.Name = 'FAILINS') or (Rec."Code" = 'BADINS') then
            Error('Table insert refused for %1.', Rec."Code");
    end;
}

page 51993 "NLC ConfirmF"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC RowF";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page insert ' + Rec."Code" + ' name=' + Rec.Name);
        if (Rec.Name = 'FAILPAGE') or (Rec."Code" = 'BADPAGE') then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51977 "NLC Api"
{
    PageType = API;
    SourceTable = "NLC Row";
    APIPublisher = 'nlc';
    APIGroup = 'nlc';
    APIVersion = 'v1.0';
    EntityName = 'nlcRow';
    EntitySetName = 'nlcRows';
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51978 "NLC ConfigDlg"
{
    PageType = ConfigurationDialog;
    SourceTable = "NLC Row";
    Extensible = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51979 "NLC ListD"
{
    PageType = List;
    SourceTable = "NLC Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// A PromptDialog over the stored table: not the layout the probe measured.
page 51980 "NLC PromptStored"
{
    PageType = PromptDialog;
    SourceTable = "NLC Row";
    Extensible = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Prompt)
        {
            field(Name; Rec.Name) { ApplicationArea = All; ShowCaption = false; }
        }
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// A PromptDialog with a temporary source table and no field in area(Prompt): not the layout the probe measured.
page 51981 "NLC PromptContent"
{
    PageType = PromptDialog;
    SourceTable = "NLC Row";
    Extensible = false;
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'BADPAGE' then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// The cells the probe measured (assumption close-save-error-page-types): the head's answer is the Card's.
table 51997 "NLC RowD"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table insert ' + Rec."Code" + ' name=' + Rec.Name);
        if (Rec.Name = 'FAILINS') or (Rec."Code" = 'BADINS') then
            Error('Table insert refused for %1.', Rec."Code");
    end;

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}

page 51994 "NLC ConfirmD"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC RowD";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page insert ' + Rec."Code" + ' name=' + Rec.Name);
        if (Rec.Name = 'FAILPAGE') or (Rec."Code" = 'BADPAGE') then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51995 "NLC ConfirmDX"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC RowD";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('other modify');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 51996 "NLC ConfirmDF"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC RowD";
    DelayedInsert = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

codeunit 51961 "NLC Tests"
{
    Subtype = Test;

    [Test]
    procedure Card_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Card";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure List_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure Worksheet_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Worksheet";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure ListPlus_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListPlus";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure Document_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Document";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure ListPart_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListPart";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure CardPart_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC CardPart";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure Navigate_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Navigate";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure StdDialog_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC StdDialog";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure List_PageModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILPAGE');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Page modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILPAGE');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure List_CleanSave()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('fine');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fine');
    end;

    [Test]
    procedure NoType_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC NoType";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure NoType_TextOnly()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC NoType";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('text only', GetLastErrorText(), 'Table modify refused for R1.');
        ClearLastError();
        P.Name.SetValue('fixed');
        P.Close();
    end;

    [Test]
    procedure Headline_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Headline";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure Headline_TextOnly()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Headline";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('text only', GetLastErrorText(), 'Table modify refused for R1.');
        ClearLastError();
        P.Name.SetValue('fixed');
        P.Close();
    end;

    [Test]
    procedure ConfigDlg_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfigDlg";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        Value := P.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure ConfigDlg_TextOnly()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfigDlg";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('text only', GetLastErrorText(), 'Table modify refused for R1.');
        ClearLastError();
        P.Name.SetValue('fixed');
        P.Close();
    end;

    [Test]
    procedure Prompt_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Prompt";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for N1.|TestWrapped');
        P.Close();
    end;

    [Test]
    procedure Prompt_TextOnly()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Prompt";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('text only', GetLastErrorText(), 'Table modify refused for N1.');
        ClearLastError();
        P.Name.SetValue('fixed');
        P.Close();
    end;

    [Test]
    procedure List_Insert_TableError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BADINS');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table insert refused for BADINS.|TestWrapped');
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'R1');
    end;

    [Test]
    procedure List_Insert_PageError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BADPAGE');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Page insert refused for BADPAGE.|TestWrapped');
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'R1');
    end;

    [Test]
    procedure List_ViewNoEdit_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenView();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure Document_EditAction_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Document";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenView();
        P.GoToRecord(Row);
        P.Edit().Invoke();
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure List_OtherField_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Note.SetValue('FAILNOTE');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Note.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;
    [Test]
    procedure Confirm_FailingEdit_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
        asserterror Value := P.Name.Value();
        Steps.Check('read after close', GetLastErrorCode(), 'TestPageNotOpened');
        ClearLastError();
    end;

    [Test]
    procedure Confirm_CleanEdit_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('changed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
        asserterror Value := P.Name.Value();
        Steps.Check('read after close', GetLastErrorCode(), 'TestPageNotOpened');
        ClearLastError();
    end;

    [Test]
    procedure Api_FailingEdit_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Api";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
        asserterror Value := P.Name.Value();
        Steps.Check('read after close', GetLastErrorCode(), 'TestPageNotOpened');
        ClearLastError();
    end;

    [Test]
    procedure Api_CleanEdit_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Api";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('changed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
        asserterror Value := P.Name.Value();
        Steps.Check('read after close', GetLastErrorCode(), 'TestPageNotOpened');
        ClearLastError();
    end;

    [Test]
    procedure Api_New_IsDenied()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Api";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        asserterror P.New();
        Steps.Check('code', CopyStr(GetLastErrorCode(), 1, 22), 'DB:ClientInsertDenied');
        ClearLastError();
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'R1');
    end;
    [Test]
    procedure ConfirmD_CleanEdit_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmD";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('x');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
        asserterror Value := P.Name.Value();
        Steps.Check('read after close', GetLastErrorCode(), 'TestPageNotOpened');
        ClearLastError();
    end;

    [Test]
    procedure ConfirmD_TableModifyError_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmD";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
        asserterror Value := P.Name.Value();
        Steps.Check('read after close', GetLastErrorCode(), 'TestPageNotOpened');
        ClearLastError();
    end;

    [Test]
    procedure ConfirmD_CleanInsert_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmD";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('x');
        P.Close();
        Steps.Check('stored', Format(Row.Count()), '1');
    end;

    [Test]
    procedure ConfirmD_TableInsertError_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmD";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('FAILINS');
        P.Close();
        Steps.Check('stored', Format(Row.Count()), '1');
    end;

}

// The states next to those cells that the probe did not measure, or measured as another answer: main's answer stays (the
// code Dialog). The tests pass on main and on the head with the same outcome.
codeunit 51973 "NLC Kept Tests"
{
    Subtype = Test;

    [Test]
    procedure List_GoToKey_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToKey('R1');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fixed');
    end;

    [Test]
    procedure List_TwoSetValues_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('x');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fixed');
    end;

    [Test]
    procedure List_OpenNew_TableInsertError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenNew();
        P."Code".SetValue('BADINS');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table insert refused for BADINS.|Dialog');
        P."Code".SetValue('N2');
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'N2 R1');
    end;

    [Test]
    procedure ListD_DelayedInsert_KeyOnly_TableInsertError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListD";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BADINS');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table insert refused for BADINS.|Dialog');
        P."Code".SetValue('N3');
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'N3 R1');
    end;

    [Test]
    procedure ListD_DelayedInsert_KeyThenName_TableInsertError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListD";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BADINS');
        P.Name.SetValue('x');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table insert refused for BADINS.|Dialog');
        P."Code".SetValue('N4');
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'N4 R1');
    end;

    [Test]
    procedure StdDialog_EditAction_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC StdDialog";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenView();
        P.GoToRecord(Row);
        P.Edit().Invoke();
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fixed');
    end;

    [Test]
    procedure Confirm_TwoSetValues_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('x');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fixed');
    end;

    [Test]
    procedure PromptStored_ModifyCell_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC PromptStored";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fixed');
    end;

    [Test]
    procedure PromptContent_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC PromptContent";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for N1.|Dialog');
        P.Name.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'R1');
    end;
    [Test]
    procedure Api_NoDelayedInsert_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ApiPlain";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fixed');
    end;

    [Test]
    procedure Api_NoDelayedInsert_New()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ApiPlain";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'N1 R1');
    end;

    [Test]
    procedure Confirm_NoteOnly_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Note.SetValue('FAILNOTE');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Note.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure Confirm_SameValue_Close()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('start');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure Confirm_KeyOnly_Insert_TableInsertError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BADINS');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table insert refused for BADINS.|Dialog');
        P."Code".SetValue('GOOD');
        P.Close();
    end;

    [Test]
    procedure ConfirmV_ValidateTrigger_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmV";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;
    [Test]
    procedure ListV_ValidateTrigger_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListV";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure ListI_IntegerField_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListI";
        Row: Record "NLC RowI";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.GoToKey('R1');
        P.Qty.SetValue(99);
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Qty.SetValue(1);
        P.Close();
    end;

    [Test]
    procedure ListD_Modify_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListD";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure ListT_TemporarySource_Close()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListT";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToKey('R1');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure List_SameValue_Close()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('start');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure Confirm_Insert_WithTriggers_InsertsAtSecondSetValue()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('x');
        P.Close();
        Steps.Check('stored', Steps.StoredCodes(), 'N1 R1');
    end;

    [Test]
    procedure Confirm_FailingInsert_WithTriggers()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BADINS');
        asserterror P.Name.SetValue('x');
        Steps.Check('set error', Steps.LastError(), 'Table insert refused for BADINS.|Dialog');
        P."Code".SetValue('GOOD');
        P.Close();
    end;

    [Test]
    procedure List_FailedClose_OpenAgain()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        ClearLastError();
        asserterror P.OpenEdit();
        Steps.Check('open error', Steps.LastError(), 'The TestPage is already open.|TestPageAlreadyOpen');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure List_FailedClose_AssertEquals()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        ClearLastError();
        P.Name.AssertEquals('FAILMOD');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure List_FailedClose_Next()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        ClearLastError();
        asserterror if P.Next() then;
        Steps.Check('next error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure List_FailedClose_GoToKey()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        ClearLastError();
        asserterror P.GoToKey('R1');
        Steps.Check('gotokey error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure List_FailedClose_ValidateSetValue()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListV";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        ClearLastError();
        P.Name.SetValue('x');
    end;

    [Test]
    procedure List_FailedClose_Editable()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        ClearLastError();
        Steps.Check('editable', Format(P.Name.Editable()), 'Yes');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure List_FailedClose_SetValueThenOpenAgain()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
        Value: Text;
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', CopyStr(GetLastErrorText(), 1, 28), 'Table modify refused for R1.');
        ClearLastError();
        P.Name.SetValue('x');
        asserterror P.OpenEdit();
        Steps.Check('open error', Steps.LastError(), 'The TestPage is already open.|TestPageAlreadyOpen');
    end;
    [Test]
    procedure Confirm_CleanInsert_NoTriggers_InsertsAsMain()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmP";
        Row: Record "NLC RowP";
    begin
        Row.DeleteAll();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('x');
        P.Close();
        Steps.Check('stored', Format(Row.Count()), '1');
    end;
    [Test]
    procedure Confirm_CleanInsert_ProbeBodies_SavesNothing()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmF";
        Row: Record "NLC RowF";
    begin
        Row.DeleteAll();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('x');
        P.Close();
        Steps.Check('stored', Format(Row.Count()), '0');
    end;

    [Test]
    procedure Confirm_FailingKey_ProbeBodies()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmF";
        Row: Record "NLC RowF";
    begin
        Row.DeleteAll();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BADINS');
        asserterror P.Name.SetValue('x');
        Steps.Check('set error', Steps.LastError(), 'Table insert refused for BADINS.|Dialog');
        P."Code".SetValue('GOOD');
        P.Close();
    end;

    [Test]
    procedure Confirm_FailingName_ProbeBodies()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmF";
        Row: Record "NLC RowF";
    begin
        Row.DeleteAll();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N2');
        P.Name.SetValue('FAILINS');
        P.Close();
        Steps.Check('stored', Format(Row.Count()), '1');
    end;
    [Test]
    procedure ConfirmD_FailPageModify()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmD";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILPAGE');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Page modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure ConfirmDX_OtherModifyBody()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmDX";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('x');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'x');
    end;

    [Test]
    procedure ConfirmDF_DelayedFalse()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmDF";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('x');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'x');
    end;

    [Test]
    procedure ConfirmD_BadKey_Insert()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmD";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BADINS');
        P.Name.SetValue('x');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table insert refused for BADINS.|Dialog');
        P."Code".SetValue('GOOD');
        P.Close();
    end;

    [Test]
    procedure ConfirmD_FailPageInsert()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmD";
        Row: Record "NLC RowD";
        Value: Text;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('FAILPAGE');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Page insert refused for N1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;

}

// The page variable lives in the test codeunit: the second test finds the page open as the first left it.
codeunit 51983 "NLC Global Tests"
{
    Subtype = Test;

    var
        GList: TestPage "NLC List";

    [Test]
    procedure A_FailedCloseLeavesTheGlobalPage()
    var
        Steps: Codeunit "NLC Steps";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        GList.OpenEdit();
        GList.GoToRecord(Row);
        GList.Name.SetValue('FAILMOD');
        asserterror GList.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
    end;

    [Test]
    procedure B_LaterTestReadsSetsAndCloses()
    var
        Steps: Codeunit "NLC Steps";
        Value: Text;
    begin
        Value := GList.Name.Value();
        Steps.Check('field read', Value, 'FAILMOD');
        GList.Name.SetValue('fixed');
        GList.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
        asserterror GList.Close();
        Steps.Check('second close', GetLastErrorCode(), 'TestPageNotOpened');
    end;
}

codeunit 51974 "NLC Steps"
{
    procedure Seed()
    var
        Row: Record "NLC Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        // asserterror rolls the transaction back: the seeded row is committed (as Seed of Y67CloseSaveError.al:142).
        Commit();
    end;

    procedure StoredName(): Text
    var
        Row: Record "NLC Row";
    begin
        Row.Get('R1');
        exit(Row.Name);
    end;

    procedure StoredCodes(): Text
    var
        Row: Record "NLC Row";
        Result: Text;
    begin
        if Row.FindSet() then
            repeat
                if Result <> '' then
                    Result += ' ';
                Result += Row."Code";
            until Row.Next() = 0;
        exit(Result);
    end;

    procedure LastError(): Text
    var
        Result: Text;
    begin
        Result := GetLastErrorText() + '|' + GetLastErrorCode();
        ClearLastError();
        exit(Result);
    end;

    procedure Check(What: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

// Round 4: one fact changed at a time against the pages above (review of aldevtools/BusinessCentral.AL.Runner#10522).

table 52001 "NLC RowS"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    begin
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}

codeunit 52002 "NLC Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"NLC RowS", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NLC RowS"; var xRec: Record "NLC RowS"; RunTrigger: Boolean)
    begin
        if Rec.Name = 'FAILSUB' then
            Error('Subscriber refused for %1.', Rec."Code");
    end;
}

table 52003 "NLC Side"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 52004 "NLC RowW"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Side: Record "NLC Side";
    begin
        Side.Id := 1;
        if Side.Insert() then;
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}

// The List of the cells without its close triggers: the one fact changed.
page 52005 "NLC ListNC"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 52006 "NLC ListS"
{
    PageType = List;
    SourceTable = "NLC RowS";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52007 "NLC ListW"
{
    PageType = List;
    SourceTable = "NLC RowW";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52008 "NLC PartPg"
{
    PageType = ListPart;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('part close');
    end;
}

page 52009 "NLC ListH"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
            part(Sub; "NLC PartPg")
            {
                ApplicationArea = All;
                Visible = false;
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52010 "NLC ListX"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

pageextension 52011 "NLC ListX Ext" extends "NLC ListX"
{
    layout
    {
        modify(Name)
        {
            trigger OnAfterValidate()
            begin
                Rec.Note := 'ext';
            end;
        }
    }
}

// A ConfirmationDialog whose OnQueryClosePage saves the row itself.
page 52012 "NLC ConfirmQS"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Rec.Note := 'qc';
        CurrPage.SaveRecord();
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52013 "NLC ConfirmQU"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Rec.Note := 'qc';
        CurrPage.Update(true);
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// A ConfirmationDialog whose OnQueryClosePage vetoes the close.
page 52014 "NLC ConfirmQF"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(false);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// A ConfirmationDialog with DelayedInsert whose table has a subscriber that raises.
page 52015 "NLC ConfirmDS"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC RowS";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// The log codeunit of the cells with a bounded Text.
codeunit 52016 "NLC LogB"
{
    SingleInstance = true;

    var
        Lines: Text[30];

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;
}

// The probe's ConfirmationDialog bodies with the bounded log in OnInsertRecord.
page 52017 "NLC ConfirmLB"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC RowF";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "NLC LogB";
    begin
        Log.Add('page insert ' + Rec."Code" + ' name=' + Rec.Name);
        if (Rec.Name = 'FAILPAGE') or (Rec."Code" = 'BADPAGE') then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// An API page that denies the new row itself: InsertAllowed = false.
page 52018 "NLC ApiIA"
{
    PageType = API;
    SourceTable = "NLC Row";
    APIPublisher = 'ltprobe';
    APIGroup = 'ltprobe';
    APIVersion = 'v1.0';
    EntityName = 'nlcIa';
    EntitySetName = 'nlcIas';
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    InsertAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// An API page over a temporary source.
page 52019 "NLC ApiT"
{
    PageType = API;
    SourceTable = "NLC Row";
    SourceTableTemporary = true;
    APIPublisher = 'ltprobe';
    APIGroup = 'ltprobe';
    APIVersion = 'v1.0';
    EntityName = 'nlcT';
    EntitySetName = 'nlcTs';
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// A PromptDialog whose prompt control shows a variable: the record-bound Name is in the content.
page 52020 "NLC PromptV"
{
    PageType = PromptDialog;
    SourceTable = "NLC Row";
    Extensible = false;
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Prompt)
        {
            field(NameV; NameVar) { ApplicationArea = All; ShowCaption = false; }
        }
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    var
        NameVar: Text[30];

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

// A PromptDialog whose prompt control shows another record field than the one the cell writes.
page 52021 "NLC PromptN"
{
    PageType = PromptDialog;
    SourceTable = "NLC Row";
    Extensible = false;
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Prompt)
        {
            field(Note; Rec.Note) { ApplicationArea = All; ShowCaption = false; }
        }
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

codeunit 52030 "NLC Round4 Tests"
{
    Subtype = Test;

    // HIGH 1: an explicit save from page code in OnQueryClosePage runs the ordinary save.
    [Test]
    procedure H1_QueryClose_SaveRecord()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmQS";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('changed');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name + '/' + Row.Note, 'changed/qc');
    end;

    [Test]
    procedure H1_QueryClose_UpdateTrue()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmQU";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('changed');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name + '/' + Row.Note, 'changed/qc');
    end;

    // HIGH 2: one fact changed at a time on the List of the cells.
    [Test]
    procedure H2_List_NoCloseTriggers()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListNC";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'ok');
    end;

    [Test]
    procedure H2_List_TableSubscriberRaises()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListS";
        Row: Record "NLC RowS";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.GoToKey('R1');
        P.Name.SetValue('FAILSUB');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Subscriber refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'ok');
    end;

    [Test]
    procedure H2_List_RoutineWritesBeforeRaising()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListW";
        Row: Record "NLC RowW";
        Side: Record "NLC Side";
    begin
        Row.DeleteAll();
        Side.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.GoToKey('R1');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name + '/' + Format(Side.Count()), 'ok/1');
    end;

    [Test]
    procedure H2_List_HiddenPart()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListH";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'ok');
    end;

    // HIGH 3: a page extension's validate trigger on the written control.
    [Test]
    procedure H3_List_ExtensionValidateWritesNote()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListX";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name + '/' + Row.Note, 'ok/ext');
    end;

    // HIGH 4: a subscriber of the table, a vetoing OnQueryClosePage.
    [Test]
    procedure H4_ConfirmDelayed_TableSubscriberRaises()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmDS";
        Row: Record "NLC RowS";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.GoToKey('R1');
        P.Name.SetValue('FAILSUB');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Subscriber refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'ok');
    end;

    [Test]
    procedure H4_Confirm_QueryCloseVetoes()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmQF";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('changed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'changed');
    end;

    // HIGH 5: the insert fingerprint: a bounded log, FAILINS in the key.
    [Test]
    procedure H5_ConfirmInsert_BoundedLog()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmLB";
        Row: Record "NLC RowF";
    begin
        Row.DeleteAll();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('x');
        P.Close();
        Steps.Check('stored', Format(Row.Count()), '1');
    end;

    [Test]
    procedure H5_ConfirmDelayed_FailinsInTheKey()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmD";
        Row: Record "NLC RowD";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('FAILINS');
        P.Name.SetValue('x');
        P.Close();
        Steps.Check('stored', Format(Row.Count()), '2');
    end;

    // HIGH 6: API New() with InsertAllowed = false, over a temporary source.
    [Test]
    procedure H6_Api_InsertAllowedFalse_New()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ApiIA";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        asserterror P.New();
        Steps.Check('new text', CopyStr(GetLastErrorText(), 1, 48), 'New method failed because Insert is not allowed.');
        Steps.Check('new code', CopyStr(GetLastErrorCode(), 1, 21), 'DB:ClientInsertDenied');
        ClearLastError();
        P.Close();
    end;

    [Test]
    procedure H6_Api_TemporarySource_New()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ApiT";
    begin
        P.OpenEdit();
        asserterror P.New();
        Steps.Check('api new', GetLastErrorCode(), 'DB:ClientInsertDenied');
        P.Close();
    end;

    // HIGH 7: the follow-up of the failed Close.
    [Test]
    procedure H7_List_TwoCorrections()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('a');
        P.Name.SetValue('fixed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fixed');
    end;

    [Test]
    procedure H7_List_CorrectionEditableClose()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('fixed');
        Steps.Check('editable', Format(P.Name.Editable()), 'Yes');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure H7_List_SetValueAfterTheFailureThenClose()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    // HIGH 9: a PromptDialog whose prompt control is not the written field.
    [Test]
    procedure H9_Prompt_VariableBoundPrompt()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC PromptV";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for N1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;

    [Test]
    procedure H9_Prompt_PromptShowsAnotherField()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC PromptN";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for N1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;
}

// Round 5 (review of c774ce3cbc and 4bfd0b3ed6): the bodies of corpus 2066 Y67CloseSaveErrorBodies.al, one fact at a time.
codeunit 52040 "NLC Helper"
{
    procedure Note(What: Text)
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('helper ' + What);
    end;

    procedure Fail(RowCode: Code[10])
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('helper fail ' + RowCode);
        Error('Helper refused for %1.', RowCode);
    end;
}

page 52041 "NLC ListMa"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52042 "NLC ListMe"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52043 "NLC ListMh"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Helper: Codeunit "NLC Helper";
    begin
        Helper.Note('page modify ' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52044 "NLC ListMg"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Counter += 1;
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;

    var
        Counter: Integer;
}

page 52045 "NLC ListMr"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Rec.Note := 'assigned';
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52046 "NLC ListQv"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose veto');
        exit(false);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52047 "NLC ListQe"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Error('QC refused.');
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52048 "NLC ListCg"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Counter += 1;
    end;

    var
        Counter: Integer;
}

page 52049 "NLC ListMf"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(false);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 52050 "NLC RowH"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
        Helper: Codeunit "NLC Helper";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Helper.Fail(Rec."Code");
    end;
}

page 52051 "NLC ListH2"
{
    PageType = List;
    SourceTable = "NLC RowH";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 52052 "NLC RowC"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
        Side: Record "NLC Side";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then begin
            Side.Id := 7;
            Side.Insert();
            Commit();
            Error('Table modify refused for %1.', Rec."Code");
        end;
    end;
}

page 52053 "NLC ListC"
{
    PageType = List;
    SourceTable = "NLC RowC";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 52054 "NLC RowX"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}

tableextension 52055 "NLC RowX Ext" extends "NLC RowX"
{
    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        if Rec.Name = 'FAILEXT' then begin
            Log.Add('ext modify ' + Rec."Code");
            Error('Extension refused for %1.', Rec."Code");
        end;
    end;
}

page 52056 "NLC ListXt"
{
    PageType = List;
    SourceTable = "NLC RowX";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 52057 "NLC RowCfg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Cfg: Codeunit "NLC Cfg";
    begin
        Cfg.TableModify(Rec);
    end;
}

codeunit 52058 "NLC Cfg"
{
    procedure TableModify(var Rec: Record "NLC RowCfg")
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('T-mod ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Cfg table modify refused for %1.', Rec."Code");
    end;

    procedure PageModify(var Rec: Record "NLC RowCfg"): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('M-page ' + Rec.Name);
        exit(true);
    end;
}

page 52059 "NLC ListCfg"
{
    PageType = List;
    SourceTable = "NLC RowCfg";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Cfg: Codeunit "NLC Cfg";
    begin
        exit(Cfg.PageModify(Rec));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 52060 "NLC RowE"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    begin
        if Rec.Name = 'FAILMOD' then
            Error('');
    end;
}

page 52061 "NLC ListE"
{
    PageType = List;
    SourceTable = "NLC RowE";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 52062 "NLC RowU"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    begin
        Error('Always refused for %1.', Rec."Code");
    end;
}

page 52063 "NLC ListU"
{
    PageType = List;
    SourceTable = "NLC RowU";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 52064 "NLC RowN"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    begin
        if Rec.Name = 'FAILMOD' then
            if Rec."Code" = 'R1' then
                Error('Table modify refused for %1.', Rec."Code");
    end;
}

page 52065 "NLC ListN"
{
    PageType = List;
    SourceTable = "NLC RowN";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

table 52066 "NLC RowK"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    begin
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec.Id);
    end;
}

page 52067 "NLC ListK"
{
    PageType = List;
    SourceTable = "NLC RowK";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Format(Rec.Id));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Format(Rec.Id));
    end;
}

table 52068 "NLC RowT"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table insert ' + Rec."Code" + ' name=' + Rec.Name);
        if (Rec.Name = 'FAILINS') or (Rec."Code" = 'BADINS') then
            Error('Table insert refused for %1.', Rec."Code");
    end;
}

table 52069 "NLC RowK2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code", Name) { Clustered = true; }
    }
}

page 52070 "NLC ListSP"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Hosted; "NLC PartPg") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52071 "NLC ConfirmT"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC RowT";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page insert ' + Rec."Code" + ' name=' + Rec.Name);
        if (Rec.Name = 'FAILPAGE') or (Rec."Code" = 'BADPAGE') then
            Error('Page insert refused for %1.', Rec."Code");
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

page 52072 "NLC ApiK2"
{
    PageType = API;
    SourceTable = "NLC RowK2";
    APIPublisher = 'ltprobe';
    APIGroup = 'ltprobe';
    APIVersion = 'v1.0';
    EntityName = 'nlcK2';
    EntitySetName = 'nlcK2s';
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}

codeunit 52090 "NLC Round5 Tests"
{
    Subtype = Test;

    [Test]
    procedure K4_OnModifyRecordFalse()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListMf";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('changed');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;

    [Test]
    procedure W1_MrAbsent()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListMa";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;


    [Test]
    procedure W2_MrExitOnly()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListMe";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;


    [Test]
    procedure W3_MrHelperCall()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListMh";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'ok');
    end;


    [Test]
    procedure W4_MrWritesGlobal()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListMg";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'ok');
    end;


    [Test]
    procedure W5_MrAssignsRecField()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListMr";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'ok');
    end;


    [Test]
    procedure W6_QueryCloseVeto()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListQv";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'ok');
    end;


    [Test]
    procedure W7_QueryCloseError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListQe";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        asserterror P.Close();
    end;


    [Test]
    procedure W8_CloseWritesGlobal()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListCg";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'ok');
    end;


    [Test]
    procedure W9_TableCallsFailingCodeunit()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListH2";
        Row: Record "NLC RowH";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Helper refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure W10_TableWritesOtherCommitsRaises()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListC";
        Row: Record "NLC RowC";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'ok');
    end;


    [Test]
    procedure W11_TableExtensionRaises()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListXt";
        Row: Record "NLC RowX";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILEXT');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Extension refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure W12_SubscriberRaises()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListS";
        Row: Record "NLC RowS";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILSUB');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Subscriber refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'ok');
    end;


    [Test]
    procedure W13_CfgDelegating()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListCfg";
        Row: Record "NLC RowCfg";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Cfg table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure K1_EmptyErrorText()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListE";
        Row: Record "NLC RowE";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), '|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure K2_UnguardedError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListU";
        Row: Record "NLC RowU";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Always refused for R1.|Dialog');

    end;


    [Test]
    procedure K3_NestedGuard()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListN";
        Row: Record "NLC RowN";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;



    [Test]
    procedure K5_ShownPart()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListSP";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure K6_IntegerKey()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListK";
        Row: Record "NLC RowK";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for 1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure K7_TemporaryTable_ConfirmInsert()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmT";
    begin
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('FAILINS');
        P.Close();
    end;


    [Test]
    procedure K8_TwoFieldKey_ApiNew()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ApiK2";
    begin
        P.OpenEdit();
        P.New();
        P.Close();
    end;


    [Test]
    procedure K9_ConfirmInsert_OccupiedKey()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmF";
        Row: Record "NLC RowF";
    begin
        Row.DeleteAll();
        Row."Code" := 'N1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('N1');
        asserterror begin
            P.Name.SetValue('x');
            P.Close();
        end;
        Steps.Check('error', CopyStr(GetLastErrorText(), 1, 30), 'The record in table NLC RowF a');
    end;


    [Test]
    procedure K10_ConfirmInsert_BlankKey()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ConfirmF";
        Row: Record "NLC RowF";
    begin
        Row.DeleteAll();
        Commit();
        P.OpenEdit();
        P.New();
        P."Code".SetValue('');
        P.Name.SetValue('x');
        P.Close();
        Steps.Check('stored', Format(Row.Count()), '1');
    end;


    [Test]
    procedure H1_OneAssignment()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.Value := 'fixed';
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'start');
    end;


    [Test]
    procedure H1_TwoAssignments()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.Value := 'a';
        P.Name.Value := 'fixed';
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fixed');
    end;


    [Test]
    procedure H1_AssignmentToAnotherControl()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Note.Value := 'n';
        asserterror P.Close();
        Steps.Check('second close', Steps.LastError(), 'Table modify refused for R1.|Dialog');
    end;
}








codeunit 52100 "NLC HelperBad"
{
    procedure Empty(RowCode: Code[10])
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('helper empty ' + RowCode);
        Error('');
    end;

    procedure Unguarded(RowCode: Code[10])
    begin
        Error('Unguarded refused for %1.', RowCode);
    end;

    procedure Write(RowCode: Code[10])
    var
        Log: Codeunit "NLC Log";
        Side: Record "NLC Side";
    begin
        Log.Add('helper write ' + RowCode);
        Side.Id := 7;
        if Side.Insert() then;
        Error('Write refused for %1.', RowCode);
    end;

    procedure Deep(RowCode: Code[10])
    var
        Helper: Codeunit "NLC Helper";
    begin
        Helper.Fail(RowCode);
    end;
}


table 52101 "NLC RowHE"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
        Bad: Codeunit "NLC HelperBad";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Bad.Empty(Rec."Code");
    end;
}


page 52102 "NLC ListHE"
{
    PageType = List;
    SourceTable = "NLC RowHE";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52103 "NLC RowHU"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
        Bad: Codeunit "NLC HelperBad";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Bad.Unguarded(Rec."Code");
    end;
}


page 52104 "NLC ListHU"
{
    PageType = List;
    SourceTable = "NLC RowHU";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52105 "NLC RowHW"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
        Bad: Codeunit "NLC HelperBad";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Bad.Write(Rec."Code");
    end;
}


page 52106 "NLC ListHW"
{
    PageType = List;
    SourceTable = "NLC RowHW";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52107 "NLC RowHD"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
        Bad: Codeunit "NLC HelperBad";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Bad.Deep(Rec."Code");
    end;
}


page 52108 "NLC ListHD"
{
    PageType = List;
    SourceTable = "NLC RowHD";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52109 "NLC WsC"
{
    PageType = Worksheet;
    SourceTable = "NLC RowC";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52110 "NLC DocMr"
{
    PageType = Document;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Rec.Note := 'x';
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52112 "NLC ListMn"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Rec.Name := 'assigned';
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52113 "NLC ListOe"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
        exit;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52115 "NLC Other2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Error('Other2 insert refused.');
    end;
}


table 52114 "NLC RowI2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
        Other: Record "NLC Other2";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then begin
            Other."Code" := Rec."Code";
            Other.Insert(true);
            Error('Table modify refused for %1.', Rec."Code");
        end;
    end;
}


page 52116 "NLC ListI2"
{
    PageType = List;
    SourceTable = "NLC RowI2";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52117 "NLC RowXr"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if xRec.Name = 'start' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}


page 52118 "NLC ListXr"
{
    PageType = List;
    SourceTable = "NLC RowXr";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52119 "NLC RowG3"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if (Rec.Name = 'FAILMOD') or (Rec.Note = 'FAILNOTE') or (Rec."Code" = 'BADCODE') then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}


page 52120 "NLC ListG3"
{
    PageType = List;
    SourceTable = "NLC RowG3";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52121 "NLC RowX2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}


tableextension 52122 "NLC RowX2 ExtA" extends "NLC RowX2"
{
    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        if Rec.Name = 'FAILEXT' then begin
            Log.Add('extA modify ' + Rec."Code");
            Error('Extension A refused for %1.', Rec."Code");
        end;
    end;
}


tableextension 52123 "NLC RowX2 ExtB" extends "NLC RowX2"
{
    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        if Rec.Name = 'FAILEX2' then begin
            Log.Add('extB modify ' + Rec."Code");
            Error('Extension B refused for %1.', Rec."Code");
        end;
    end;
}


page 52124 "NLC ListX2"
{
    PageType = List;
    SourceTable = "NLC RowX2";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52125 "NLC RowS2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}


codeunit 52126 "NLC Sub2A"
{
    [EventSubscriber(ObjectType::Table, Database::"NLC RowS2", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NLC RowS2"; var xRec: Record "NLC RowS2"; RunTrigger: Boolean)
    var
        Log: Codeunit "NLC Log";
    begin
        if Rec.Name = 'FAILSUB' then begin
            Log.Add('subA ' + Rec."Code");
            Error('Subscriber A refused for %1.', Rec."Code");
        end;
    end;
}


codeunit 52127 "NLC Sub2B"
{
    [EventSubscriber(ObjectType::Table, Database::"NLC RowS2", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NLC RowS2"; var xRec: Record "NLC RowS2"; RunTrigger: Boolean)
    var
        Log: Codeunit "NLC Log";
    begin
        if Rec.Name = 'FAILSB2' then begin
            Log.Add('subB ' + Rec."Code");
            Error('Subscriber B refused for %1.', Rec."Code");
        end;
    end;
}


page 52128 "NLC ListS2"
{
    PageType = List;
    SourceTable = "NLC RowS2";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52129 "NLC RowS3"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}


codeunit 52130 "NLC Sub3"
{
    [EventSubscriber(ObjectType::Table, Database::"NLC RowS3", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NLC RowS3"; var xRec: Record "NLC RowS3"; RunTrigger: Boolean)
    begin
        Rec.Note := 'sub';
    end;
}


page 52131 "NLC ListS3"
{
    PageType = List;
    SourceTable = "NLC RowS3";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52133 "NLC RowG"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}


page 52140 "NLC GMh"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Helper: Codeunit "NLC Helper";
    begin
        Helper.Note('page modify ' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52141 "NLC GMg"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Counter += 1;
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;

    var
        Counter: Integer;
}


page 52142 "NLC GMr"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Rec.Note := 'PMR';
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52143 "NLC GQv"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose veto');
        exit(false);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52144 "NLC GQe"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Error('QC refused.');
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52145 "NLC GCg"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Counter += 1;
    end;

    var
        Counter: Integer;
}


page 52146 "NLC GNC"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;
}


page 52147 "NLC GHp"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
            part(Sub; "NLC PartPg") { ApplicationArea = All; Visible = false; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


page 52148 "NLC GMn"
{
    PageType = List;
    SourceTable = "NLC RowG";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'trigger' then
            Rec.Name := 'FAILMOD';
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52134 "NLC OtherC"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}


table 52135 "NLC RowC2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
        Other: Record "NLC OtherC";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then begin
            Other."Code" := Rec."Code";
            Other.Insert();
            Commit();
            Error('Table modify refused for %1.', Rec."Code");
        end;
    end;
}


page 52136 "NLC GC2"
{
    PageType = List;
    SourceTable = "NLC RowC2";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52137 "NLC RowS4"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}


codeunit 52138 "NLC Sub4"
{
    [EventSubscriber(ObjectType::Table, Database::"NLC RowS4", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NLC RowS4"; var xRec: Record "NLC RowS4"; RunTrigger: Boolean)
    var
        Log: Codeunit "NLC Log";
    begin
        if Rec.Name = 'FAILSUB' then begin
            Log.Add('sub ' + Rec."Code");
            Error('Subscriber refused for %1.', Rec."Code");
        end;
    end;
}


page 52139 "NLC GS4"
{
    PageType = List;
    SourceTable = "NLC RowS4";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52150 "NLC RowN1"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}


codeunit 52151 "NLC SubN1"
{
    [EventSubscriber(ObjectType::Table, Database::"NLC RowN1", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NLC RowN1"; var xRec: Record "NLC RowN1"; RunTrigger: Boolean)
    var
        Log: Codeunit "NLC Log";
    begin
        if Rec.Name = 'FAILSUB' then begin
            Log.Add('sub ' + Rec."Code");
            Error('Subscriber refused for %1.', Rec."Code");
        end;
    end;
}


page 52152 "NLC ListN1"
{
    PageType = List;
    SourceTable = "NLC RowN1";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52153 "NLC RowN2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}


tableextension 52154 "NLC RowN2 Ext" extends "NLC RowN2"
{
    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        if Rec.Name = 'FAILEXT' then begin
            Log.Add('ext modify ' + Rec."Code");
            Error('Extension refused for %1.', Rec."Code");
        end;
    end;
}


page 52155 "NLC ListN2"
{
    PageType = List;
    SourceTable = "NLC RowN2";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }

        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('page modify ' + Rec."Code" + ' name=' + Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec."Code");
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('close ' + Rec."Code");
    end;
}


table 52156 "NLC RowT3"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Cnt; Integer) { }
        field(4; Tag; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('table modify ' + Rec."Code" + ' name=' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}


page 52157 "NLC ListT3"
{
    PageType = List;
    SourceTable = "NLC RowT3";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NLC Log";
    begin
        Log.Add('open');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Rec.Tag := 'PMR';
        exit(true);
    end;
}

codeunit 52132 "NLC Round7 Tests"
{
    Subtype = Test;

    [Test]
    procedure R7_H1_HelperEmptyError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListHE";
        Row: Record "NLC RowHE";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), '|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H1_HelperUnguardedError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListHU";
        Row: Record "NLC RowHU";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Unguarded refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H1_HelperWrites()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListHW";
        Row: Record "NLC RowHW";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Write refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H1_HelperCallsHelper()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListHD";
        Row: Record "NLC RowHD";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Helper refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H2_WorksheetCommitThenRaise()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC WsC";
        Row: Record "NLC RowC";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H2_DocumentOnModifyAssignsNote()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC DocMr";
        Row: Record "NLC Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H3_AssignsNameNotNote()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GMn";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('trigger');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H3_BareExitInOnOpenPage()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListOe";
        Row: Record "NLC Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H3_InsertTrueOfOtherTable()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListI2";
        Row: Record "NLC RowI2";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Other2 insert refused.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H3_GuardReadsXRec()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListXr";
        Row: Record "NLC RowXr";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('start');
        P.Close();
    end;


    [Test]
    procedure R7_H3_ThreeTermGuard()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListG3";
        Row: Record "NLC RowG3";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H4_TwoTableExtensions()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListX2";
        Row: Record "NLC RowX2";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H4_TwoSubscribers()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListS2";
        Row: Record "NLC RowS2";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R7_H4_SubscriberAssignsOnly()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListS3";
        Row: Record "NLC RowS3";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R8_A_NoOnModify_RaisingSubscriber()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListN1";
        Row: Record "NLC RowN1";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILSUB');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Subscriber refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R8_A_NoOnModify_RaisingExtension()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListN2";
        Row: Record "NLC RowN2";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILEXT');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Extension refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure R8_B_AssignsThirdFieldOutsideKey()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC ListT3";
        Row: Record "NLC RowT3";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|Dialog');
        P.Name.SetValue('ok');
        P.Close();
    end;


    [Test]
    procedure V1_G_HelperLogs()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GMh";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V2_G_WritesGlobal()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GMg";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V3_G_AssignsNote()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GMr";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V4_G_QueryCloseVeto()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GQv";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V5_G_QueryCloseError()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GQe";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V6_G_CloseWritesGlobal()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GCg";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V7_G_NoCloseTriggers()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GNC";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V8_G_HiddenPart()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GHp";
        Row: Record "NLC RowG";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V9_G_TableCommitsThenRaises()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GC2";
        Row: Record "NLC RowC2";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILMOD');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Table modify refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;


    [Test]
    procedure V10_G_SubscriberRaises()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC GS4";
        Row: Record "NLC RowS4";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('FAILSUB');
        asserterror P.Close();
        Steps.Check('close error', Steps.LastError(), 'Subscriber refused for R1.|TestWrapped');
        P.Name.SetValue('ok');
        P.Close();
        Row.Get('R1');
        Steps.Check('stored', Row.Name, 'start');
    end;
}
