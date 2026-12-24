table 50100 "NB AC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Ok; Boolean) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure BareFindSet()
    begin
        FindSet := true;
    end;

    procedure GetOwn(RowId: Integer)
    begin
        Rec.Get := RowId;
    end;

    procedure FindSetOwn()
    begin
        Rec.FindSet := true;
    end;

    procedure RunOwn()
    var
        Runner: Codeunit "NB AC Runner";
    begin
        Runner.Run := Rec;
    end;
}

table 50101 "NB AC Guid Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Guid) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// A table procedure with the name of a builtin method: the procedure is a candidate of the name too.
table 50102 "NB AC Own Get Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Seen; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure FindSet(Value: Boolean)
    begin
        Seen := 7;
    end;
}

table 50103 "NB AC XRec Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    begin
        xRec.Get := 2;
        Rec.Txt := xRec.Txt;
    end;
}

table 50104 "NB AC Blob Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50104 "NB AC Own Get Runner"
{
    TableNo = "NB AC Row";

    trigger OnRun()
    begin
        Rec.Get := 2;
    end;
}

codeunit 50100 "NB AC Runner"
{
    TableNo = "NB AC Row";

    trigger OnRun()
    begin
        Rec.Txt := 'ran ' + Format(Rec.Id);
    end;
}

codeunit 50101 "NB AC Bare Runner"
{
    TableNo = "NB AC Row";

    trigger OnRun()
    begin
        Rec.Txt := 'bare ran ' + Format(Rec.Id);
    end;

    procedure RunThis(var Row: Record "NB AC Row")
    begin
        this.Run := Row;
    end;

    procedure RunBare(var Row: Record "NB AC Row")
    begin
        Run := Row;
    end;
}

codeunit 50102 "NB AC Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnPing()
    begin
    end;

    procedure Ping()
    begin
        OnPing();
    end;
}

codeunit 50103 "NB AC Subscriber"
{
    EventSubscriberInstance = Manual;

    var
        Fired: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB AC Publisher", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
        Fired += 1;
    end;

    procedure Count(): Integer
    begin
        exit(Fired);
    end;

    procedure BindThis()
    begin
        BindSubscription := this;
    end;
}

page 50100 "NB AC Card"
{
    PageType = Card;
    SourceTable = "NB AC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            field(Txt; Rec.Txt)
            {
                trigger OnValidate()
                begin
                    CurrPage.Update := true;
                end;
            }
        }
    }
}

page 50103 "NB AC Part Host"
{
    PageType = Card;
    SourceTable = "NB AC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            part(Lines; "NB AC Part") { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdatePart)
            {
                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Update := false;
                end;
            }
        }
    }
}

page 50104 "NB AC Variant Card"
{
    PageType = Card;
    SourceTable = "NB AC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdateVariant)
            {
                trigger OnAction()
                var
                    B: Variant;
                begin
                    B := true;
                    CurrPage.Update := B;
                end;
            }
        }
    }
}

page 50105 "NB AC Bare Ext Base"
{
    PageType = Card;
    SourceTable = "NB AC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'base';
                end;
            }
        }
    }
}

page 50101 "NB AC Part"
{
    PageType = ListPart;
    SourceTable = "NB AC Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
            }
        }
    }
}

pageextension 50100 "NB AC Card Ext" extends "NB AC Card"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtCurrPageUpdate)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'ext';
                    CurrPage.Update := true;
                end;
            }
        }
    }
}

pageextension 50101 "NB AC Bare Ext" extends "NB AC Bare Ext Base"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtBareUpdate)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'ext';
                    Update := true;
                end;
            }
        }
    }
}

// A page with an own procedure of the platform method's name.
page 50102 "NB AC Own Update"
{
    PageType = Card;
    SourceTable = "NB AC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Txt; Rec.Txt) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OwnUpdate)
            {
                trigger OnAction()
                begin
                    Update := true;
                end;
            }
        }
    }

    local procedure Update(Value: Boolean)
    begin
        Rec.Txt := 'own update';
    end;
}

// The page's own Rec and xRec as the target and as the value.
page 50106 "NB AC Own Rec Card"
{
    PageType = Card;
    SourceTable = "NB AC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            field(Txt; Rec.Txt) { }
            field(Seen; SeenText) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RecGet)
            {
                trigger OnAction()
                begin
                    Rec.Get := 2;
                end;
            }
            action(RecFindSet)
            {
                trigger OnAction()
                begin
                    Rec.FindSet := true;
                end;
            }
            action(XRecGet)
            {
                trigger OnAction()
                begin
                    xRec.Get := 2;
                    SeenText := xRec.Txt;
                end;
            }
            action(RunRec)
            {
                trigger OnAction()
                var
                    Runner: Codeunit "NB AC Runner";
                begin
                    Runner.Run := Rec;
                    SeenText := Rec.Txt;
                end;
            }
            action(XRecFindSet)
            {
                trigger OnAction()
                begin
                    xRec.FindSet := true;
                end;
            }
        }
    }

    var
        SeenText: Text;
}

pageextension 50102 "NB AC Own Rec Ext" extends "NB AC Own Rec Card"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtRecGet)
            {
                trigger OnAction()
                begin
                    Rec.Get := 2;
                end;
            }
        }
    }
}

// A data item and an XMLport's elements are variables that no var section declares.
report 50100 "NB AC Data Item"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB AC Row")
        {
            trigger OnAfterGetRecord()
            begin
                Item.Get := 2;
                CurrReport.Break();
            end;
        }
    }
}

xmlport 50100 "NB AC Element"
{
    Direction = Export;

    schema
    {
        textelement(Root)
        {
            textelement(Line)
            {
                trigger OnBeforePassVariable()
                begin
                    Line := 'a,b';
                    Line.Split := ',';
                end;
            }
        }
    }
}
