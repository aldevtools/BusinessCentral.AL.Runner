// Cross-app fixture of the probe of al-runner issue 10470 (test: AL Language Coverage Tests app,
// pages/extensions/ModifyVariableControlLoadPartReads.al).
// - "XA ModVarLP ListPlus": a ListPlus page with a source table, two controls bound to protected page variables of an enum
//   type, each with its own OnValidate, and a ListPart, as page 99000887 "Work Center Load" of Base Application is; the
//   dependent app extends it with modify(ViewBy), modify(ViewAs), ListParts and actions of its own.
// - "XA ModVarLP Lines": that ListPart, with the facts of page 99000888 "Work Center Load Lines": Editable = false,
//   SourceTableTemporary, DeleteAllowed, InsertAllowed, LinksAllowed and SaveValues; OnOpenPage, OnFindRecord, OnNextRecord
//   and OnAfterGetRecord; a repeater with ShowCaption = false; fields with Caption, ToolTip and DecimalPlaces, two of them with
//   OnDrillDown and AutoFormatType = 0 (page 99000890 "Machine Center Load Lines" declares it). The dependent app extends it with modify() and two fields of its own.
// - "XA ModVarLP Bare ListPlus" and "XA ModVarLP Bare Lines": the same two pages, the ListPart never extended.
// - "XA ModVarLP Line": the ListPart's table. The ListParts fill their temporary records in OnOpenPage and stand on the first.
// - "XA ModVarLP Log": two logs, one for the validate triggers and one for every trigger of the ListParts, a SingleInstance
//   codeunit of this probe's own so that no other test codeunit shares its state (check-singleinstance-fixture-owners.py).
// The pages' source table and the member list are those of the probe of issue 9956 (ModVarPTXaObjects.al).

table 78820 "XA ModVarLP Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Capacity; Decimal) { }
        field(3; "Allocated Qty."; Decimal) { }
        field(4; Available; Decimal) { }
        field(5; Load; Decimal) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    procedure FillLines()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec.Capacity := 8;
        Rec."Allocated Qty." := 3;
        Rec.Available := 5;
        Rec.Insert();
        Rec.Init();
        Rec."Line No." := 2;
        Rec.Capacity := 16;
        Rec."Allocated Qty." := 4;
        Rec.Available := 12;
        Rec.Insert();
        Rec.FindFirst();
    end;
}

codeunit 78821 "XA ModVarLP Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        PartEntries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;

    procedure AddPart(Entry: Text)
    begin
        PartEntries += Entry + ';';
    end;

    procedure TakePart(): Text
    var
        Result: Text;
    begin
        Result := PartEntries;
        PartEntries := '';
        exit(Result);
    end;
}

page 78822 "XA ModVarLP Lines"
{
    Caption = 'XA ModVarLP Lines';
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "XA ModVarLP Line";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.")
                {
                    ApplicationArea = All;
                    Caption = 'Line No.';
                    ToolTip = 'The line.';
                }
                field(Capacity; Rec.Capacity)
                {
                    ApplicationArea = All;
                    AutoFormatType = 0;
                    Caption = 'Capacity';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'The capacity of the line.';

                    trigger OnDrillDown()
                    begin
                        Log.AddPart('lines.Capacity.OnDrillDown');
                    end;
                }
                field(Allocated; Rec."Allocated Qty.")
                {
                    ApplicationArea = All;
                    AutoFormatType = 0;
                    Caption = 'Allocated Qty.';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'The allocated quantity of the line.';

                    trigger OnDrillDown()
                    begin
                        Log.AddPart('lines.Allocated.OnDrillDown');
                    end;
                }
                field(Available; Rec.Available)
                {
                    ApplicationArea = All;
                    Caption = 'Available';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'What is left of the capacity.';
                }
                field(Load; Rec.Load)
                {
                    ApplicationArea = All;
                    Caption = 'Load';
                    DecimalPlaces = 0 : 5;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.AddPart('lines.OnOpenPage');
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.AddPart('lines.OnFindRecord(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.AddPart('lines.OnNextRecord(' + Format(Steps) + ')');
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.AddPart('lines.OnAfterGetRecord(' + Format(Rec."Line No.") + ')');
        Rec.Load := Rec."Allocated Qty." * 100 div Rec.Capacity;
    end;

    var
        Log: Codeunit "XA ModVarLP Log";
}

page 78823 "XA ModVarLP Bare Lines"
{
    Caption = 'XA ModVarLP Bare Lines';
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "XA ModVarLP Line";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.")
                {
                    ApplicationArea = All;
                    Caption = 'Line No.';
                    ToolTip = 'The line.';
                }
                field(Capacity; Rec.Capacity)
                {
                    ApplicationArea = All;
                    AutoFormatType = 0;
                    Caption = 'Capacity';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'The capacity of the line.';

                    trigger OnDrillDown()
                    begin
                        Log.AddPart('bare.Capacity.OnDrillDown');
                    end;
                }
                field(Allocated; Rec."Allocated Qty.")
                {
                    ApplicationArea = All;
                    AutoFormatType = 0;
                    Caption = 'Allocated Qty.';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'The allocated quantity of the line.';

                    trigger OnDrillDown()
                    begin
                        Log.AddPart('bare.Allocated.OnDrillDown');
                    end;
                }
                field(Available; Rec.Available)
                {
                    ApplicationArea = All;
                    Caption = 'Available';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'What is left of the capacity.';
                }
                field(Load; Rec.Load)
                {
                    ApplicationArea = All;
                    Caption = 'Load';
                    DecimalPlaces = 0 : 5;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.AddPart('bare.OnOpenPage');
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.AddPart('bare.OnFindRecord(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.AddPart('bare.OnNextRecord(' + Format(Steps) + ')');
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.AddPart('bare.OnAfterGetRecord(' + Format(Rec."Line No.") + ')');
        Rec.Load := Rec."Allocated Qty." * 100 div Rec.Capacity;
    end;

    var
        Log: Codeunit "XA ModVarLP Log";
}

page 78824 "XA ModVarLP ListPlus"
{
    PageType = ListPlus;
    SourceTable = "XA ModVarPT Row";
    UsageCategory = None;
    Caption = 'XA ModVarLP ListPlus';

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    ApplicationArea = All;
                    Caption = 'View by';

                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
                field(ViewAs; ViewAs)
                {
                    ApplicationArea = All;
                    Caption = 'View as';

                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewAs(' + Format(ViewAs) + ')');
                    end;
                }
            }
            part(Lines; "XA ModVarLP Lines")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Log: Codeunit "XA ModVarLP Log";

    protected var
        ViewBy: Enum "XA ModVarPT Period";
        ViewAs: Enum "XA ModVarPT Period";
}

page 78825 "XA ModVarLP Bare ListPlus"
{
    PageType = ListPlus;
    SourceTable = "XA ModVarPT Row";
    UsageCategory = None;
    Caption = 'XA ModVarLP Bare ListPlus';

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    ApplicationArea = All;
                    Caption = 'View by';

                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
            }
            part(Lines; "XA ModVarLP Bare Lines")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Log: Codeunit "XA ModVarLP Log";

    protected var
        ViewBy: Enum "XA ModVarPT Period";
}

// The pages of ModVarLP again, for the cells whose extensions add AutoFormatType columns and chart CardParts (a page takes one
// pageextension per app).
page 78826 "XA ModVarCP Lines"
{
    Caption = 'XA ModVarCP Lines';
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "XA ModVarLP Line";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.")
                {
                    ApplicationArea = All;
                    Caption = 'Line No.';
                    ToolTip = 'The line.';
                }
                field(Capacity; Rec.Capacity)
                {
                    ApplicationArea = All;
                    AutoFormatType = 0;
                    Caption = 'Capacity';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'The capacity of the line.';

                    trigger OnDrillDown()
                    begin
                        Log.AddPart('lines.Capacity.OnDrillDown');
                    end;
                }
                field(Allocated; Rec."Allocated Qty.")
                {
                    ApplicationArea = All;
                    AutoFormatType = 0;
                    Caption = 'Allocated Qty.';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'The allocated quantity of the line.';

                    trigger OnDrillDown()
                    begin
                        Log.AddPart('lines.Allocated.OnDrillDown');
                    end;
                }
                field(Available; Rec.Available)
                {
                    ApplicationArea = All;
                    Caption = 'Available';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'What is left of the capacity.';
                }
                field(Load; Rec.Load)
                {
                    ApplicationArea = All;
                    Caption = 'Load';
                    DecimalPlaces = 0 : 5;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.AddPart('lines.OnOpenPage');
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.AddPart('lines.OnFindRecord(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.AddPart('lines.OnNextRecord(' + Format(Steps) + ')');
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.AddPart('lines.OnAfterGetRecord(' + Format(Rec."Line No.") + ')');
        Rec.Load := Rec."Allocated Qty." * 100 div Rec.Capacity;
    end;

    var
        Log: Codeunit "XA ModVarLP Log";
}

page 78827 "XA ModVarCP ListPlus"
{
    PageType = ListPlus;
    SourceTable = "XA ModVarPT Row";
    UsageCategory = None;
    Caption = 'XA ModVarCP ListPlus';

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    ApplicationArea = All;
                    Caption = 'View by';

                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
                field(ViewAs; ViewAs)
                {
                    ApplicationArea = All;
                    Caption = 'View as';

                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewAs(' + Format(ViewAs) + ')');
                    end;
                }
            }
            part(Lines; "XA ModVarCP Lines")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Log: Codeunit "XA ModVarLP Log";

    protected var
        ViewBy: Enum "XA ModVarPT Period";
        ViewAs: Enum "XA ModVarPT Period";
}
