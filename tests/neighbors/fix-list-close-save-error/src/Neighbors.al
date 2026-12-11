// Neighbors of the TestPage.Close() of a page whose save of the changed row fails with an AL error (al-vm
// pages/close_save_failed.rs). Pinned on a Card by corpus testpage/lifecycle/Y67CloseSaveError.al:239-428; measured on the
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
    procedure Confirm_CleanInsert_NoTriggers_SavesNothing()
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
        Steps.Check('stored', Format(Row.Count()), '0');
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
        // asserterror rolls the transaction back: the seeded row is committed (as Seed of Y67CloseSaveError.al:137).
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
