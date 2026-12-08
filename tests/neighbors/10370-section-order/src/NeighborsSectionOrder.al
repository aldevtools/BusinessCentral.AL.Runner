// Neighbors of al-runner issue 10375: objects whose sections are in their kind's order, each before the code members,
// and whose properties come first in every body, which BC compiles (the controls of corpus PRs 1982 and 1992) and the
// member-order check must keep compiling. One test per shape.

table 50300 "NB SO Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }
    fieldgroups
    {
        fieldgroup(DropDown; Id, Name) { }
    }

    var
        Inserted: Boolean;

    trigger OnInsert()
    begin
        Inserted := true;
        if Name = '' then
            Name := 'Inserted';
    end;

    procedure WasInserted(): Boolean
    begin
        exit(Inserted);
    end;
}

table 50301 "NB SO Fields Only"
{
    fields
    {
        field(1; Id; Integer) { }
        // Properties before the trigger in a nested body (the right order of case 4373).
        field(2; Qty; Integer)
        {
            MinValue = 0;
            Caption = 'Qty';

            trigger OnValidate()
            begin
                if Qty > 100 then
                    Qty := 100;
            end;
        }
    }
}

// Properties before the values, and in each value's body (the right order of case 4364).
enum 50314 "NB SO Kind"
{
    Extensible = true;
    Caption = 'Kind';

    value(0; None) { Caption = 'None'; }
    value(1; Some) { Caption = 'Some'; }
}

// Properties before the var section and the procedures (the right order of cases 4361 and 4412).
codeunit 50315 "NB SO Counter"
{
    SingleInstance = true;
    Access = Public;

    var
        N: Integer;

    procedure Bump(): Integer
    begin
        N += 1;
        exit(N);
    end;
}

tableextension 50302 "NB SO Row Keys Only" extends "NB SO Row"
{
    keys
    {
        key(ByNameId; Name, Id) { }
    }
}

tableextension 50303 "NB SO Row Ext" extends "NB SO Row"
{
    fields
    {
        field(50303; Extra; Integer) { }
    }
    keys
    {
        key(ByExtra; Extra) { }
    }
    fieldgroups
    {
        addlast(DropDown; Extra) { }
    }

    procedure ExtraTwice(): Integer
    begin
        exit(Extra * 2);
    end;
}

page 50304 "NB SO List"
{
    PageType = List;
    SourceTable = "NB SO Row";
    ApplicationArea = All;
    UsageCategory = Lists;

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
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Opened += 1;
                end;
            }
        }
    }
    views
    {
        view(Big)
        {
            Caption = 'Big';
            Filters = where(Id = filter(> 10));
        }
    }

    var
        Opened: Integer;

    trigger OnOpenPage()
    begin
        Opened := 1;
    end;

    procedure OpenedCount(): Integer
    begin
        exit(Opened);
    end;
}

page 50305 "NB SO Layout Views"
{
    PageType = List;
    SourceTable = "NB SO Row";
    ApplicationArea = All;
    UsageCategory = Lists;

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
    views
    {
        view(Small)
        {
            Caption = 'Small';
            Filters = where(Id = filter(< 10));
        }
    }
}

page 50306 "NB SO Any Case"
{
    PageType = List;
    SourceTable = "NB SO Row";
    ApplicationArea = All;
    UsageCategory = Lists;

    Layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }
    ACTIONS
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

pageextension 50307 "NB SO List Ext" extends "NB SO List"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Rec.Extra) { ApplicationArea = All; }
        }
    }
    actions
    {
        addlast(Processing)
        {
            action(Go2)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                end;
            }
        }
    }
    views
    {
        addlast
        {
            view(Mid)
            {
                Caption = 'Mid';
                Filters = where(Id = filter(5 .. 15));
            }
        }
    }

    var
        Seen: Boolean;
}

pageextension 50308 "NB SO Any Case Ext" extends "NB SO Any Case"
{
    actions
    {
        addlast(Processing)
        {
            action(Go3)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

pagecustomization "NB SO Customization" customizes "NB SO List"
{
    layout
    {
        modify(Name) { Visible = false; }
    }
    actions
    {
        modify(Go) { Visible = false; }
    }
}

report 50309 "NB SO Report"
{
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    ProcessingOnly = true;
    Extensible = true;

    dataset
    {
        dataitem(Row; "NB SO Row")
        {
            column(Id; Id) { }
        }
    }
    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Options)
                {
                    field(Flag; Flag) { ApplicationArea = All; }
                }
            }
        }
        actions
        {
            area(Processing)
            {
            }
        }
    }
    labels
    {
        Title = 'Title';
    }

    var
        Flag: Boolean;

    procedure Answer(): Integer
    begin
        exit(42);
    end;
}

reportextension 50310 "NB SO Report Ext" extends "NB SO Report"
{
    dataset
    {
        add(Row)
        {
            column(Id2; Id) { }
        }
    }
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(Flag2; Flag2) { ApplicationArea = All; }
            }
        }
    }

    var
        Flag2: Boolean;
}

// A request page with only actions, and rendering in its place between the request page and labels.
report 50313 "NB SO Report Rendering"
{
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    DefaultRenderingLayout = Std;

    dataset
    {
        dataitem(Row; "NB SO Row")
        {
            column(Id; Id) { }
        }
    }
    requestpage
    {
        actions
        {
            area(Processing)
            {
            }
        }
    }
    rendering
    {
        layout(Std)
        {
            Type = Word;
            LayoutFile = './src/NbSoReport.docx';
        }
    }
    labels
    {
        Title = 'Title';
    }

    procedure Answer(): Integer
    begin
        exit(13);
    end;
}

xmlport 50311 "NB SO Xmlport"
{
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB SO Row")
            {
                fieldelement(Id; Row.Id) { }
            }
        }
    }
    requestpage
    {
        layout
        {
            area(Content)
            {
            }
        }
        actions
        {
            area(Processing)
            {
            }
        }
    }

    procedure Answer(): Integer
    begin
        exit(7);
    end;
}

query 50312 "NB SO Query"
{
    QueryType = Normal;

    elements
    {
        dataitem(Row; "NB SO Row")
        {
            column(Id; Id) { }
        }
    }

    procedure Answer(): Integer
    begin
        exit(3);
    end;
}

codeunit 50320 "NB SO Tests"
{
    Subtype = Test;

    [Test]
    procedure TableInOrderWithCodeAfter()
    var
        Row: Record "NB SO Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert(true);
        if not Row.WasInserted() then
            Error('OnInsert did not run');
        Row.Get(1);
        if Row.Name <> 'Inserted' then
            Error('Name is %1', Row.Name);
    end;

    [Test]
    procedure TableFieldsOnly()
    var
        Only: Record "NB SO Fields Only";
    begin
        Only.DeleteAll();
        Only.Id := 5;
        Only.Insert();
        if Only.Count() <> 1 then
            Error('Count is %1', Only.Count());
    end;

    [Test]
    procedure FieldPropertiesBeforeTrigger()
    var
        Only: Record "NB SO Fields Only";
    begin
        Only.Validate(Qty, 150);
        if Only.Qty <> 100 then
            Error('Qty is %1', Only.Qty);
    end;

    [Test]
    procedure EnumPropertiesBeforeValues()
    var
        Kind: Enum "NB SO Kind";
    begin
        Kind := Kind::Some;
        if Format(Kind) <> 'Some' then
            Error('Kind is %1', Format(Kind));
    end;

    [Test]
    procedure CodeunitPropertiesBeforeVar()
    var
        First: Codeunit "NB SO Counter";
        Second: Codeunit "NB SO Counter";
    begin
        First.Bump();
        if Second.Bump() <> 2 then
            Error('SingleInstance did not hold');
    end;

    [Test]
    procedure TableExtensionKeysOnly()
    var
        Row: Record "NB SO Row";
    begin
        Row.DeleteAll();
        Row.SetCurrentKey(Name, Id);
        if not Row.IsEmpty() then
            Error('Rows remain');
    end;

    [Test]
    procedure TableExtensionInOrderWithProcedure()
    var
        Row: Record "NB SO Row";
    begin
        Row.Extra := 4;
        if Row.ExtraTwice() <> 8 then
            Error('ExtraTwice is %1', Row.ExtraTwice());
    end;

    [Test]
    procedure PageInOrderWithCodeAfter()
    var
        Row: Record "NB SO Row";
        List: TestPage "NB SO List";
    begin
        Row.DeleteAll();
        Row.Id := 2;
        Row.Name := 'Two';
        Row.Insert();
        List.OpenView();
        List.First();
        if List.Name.Value() <> 'Two' then
            Error('Name is %1', List.Name.Value());
        List.Close();
    end;

    [Test]
    procedure PageLayoutThenViews()
    var
        Row: Record "NB SO Row";
        List: TestPage "NB SO Layout Views";
    begin
        Row.DeleteAll();
        Row.Id := 3;
        Row.Insert();
        List.OpenView();
        List.First();
        if List.Id.Value() <> '3' then
            Error('Id is %1', List.Id.Value());
        List.Close();
    end;

    [Test]
    procedure PageSectionKeywordsAnyCase()
    var
        Row: Record "NB SO Row";
        List: TestPage "NB SO Any Case";
    begin
        Row.DeleteAll();
        Row.Id := 4;
        Row.Insert();
        List.OpenView();
        List.First();
        if List.Id.Value() <> '4' then
            Error('Id is %1', List.Id.Value());
        List.Close();
    end;

    [Test]
    procedure PageExtensionInOrder()
    var
        Row: Record "NB SO Row";
        List: TestPage "NB SO List";
    begin
        Row.DeleteAll();
        Row.Id := 6;
        Row.Extra := 9;
        Row.Insert();
        List.OpenView();
        List.First();
        if List.Extra.Value() <> '9' then
            Error('Extra is %1', List.Extra.Value());
        List.Close();
    end;

    [Test]
    procedure ReportInOrderWithCodeAfter()
    var
        Rep: Report "NB SO Report";
    begin
        if Rep.Answer() <> 42 then
            Error('Answer is %1', Rep.Answer());
    end;

    [Test]
    procedure ReportRenderingInOrderRequestPageActionsOnly()
    var
        Rep: Report "NB SO Report Rendering";
    begin
        if Rep.Answer() <> 13 then
            Error('Answer is %1', Rep.Answer());
    end;

    [Test]
    procedure XmlportInOrderWithCodeAfter()
    var
        Xp: XmlPort "NB SO Xmlport";
    begin
        if Xp.Answer() <> 7 then
            Error('Answer is %1', Xp.Answer());
    end;

    [Test]
    procedure QueryInOrderWithCodeAfter()
    var
        Q: Query "NB SO Query";
    begin
        if Q.Answer() <> 3 then
            Error('Answer is %1', Q.Answer());
    end;
}
