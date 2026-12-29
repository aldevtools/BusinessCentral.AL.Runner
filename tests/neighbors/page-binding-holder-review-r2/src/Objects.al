table 78940 "NB2 Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer)
        {
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 78940 "NB2 Log"
{
    SingleInstance = true;

    var
        T: Text;
        Cell: Integer;
        OpenBinds: Boolean;

    procedure Start(NewCell: Integer; NewOpenBinds: Boolean)
    begin
        T := '';
        Cell := NewCell;
        OpenBinds := NewOpenBinds;
    end;

    procedure Add(S: Text)
    begin
        T += S + ';';
    end;

    procedure Get(): Text
    begin
        exit(T);
    end;

    procedure CurrCell(): Integer
    begin
        exit(Cell);
    end;

    procedure BindsOnOpen(): Boolean
    begin
        exit(OpenBinds);
    end;
}

codeunit 78941 "NB2 Pub"
{
    procedure Raise(Tag: Text)
    var
        Log: Codeunit "NB2 Log";
    begin
        Log.Add(Tag);
        OnRaise();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise()
    begin
    end;
}

codeunit 78942 "NB2 Sub"
{
    EventSubscriberInstance = Manual;

    var
        MyCell: Integer;

    procedure SetCell(NewCell: Integer)
    begin
        MyCell := NewCell;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB2 Pub", 'OnRaise', '', false, false)]
    local procedure OnRaise()
    var
        Log: Codeunit "NB2 Log";
    begin
        if MyCell = Log.CurrCell() then
            Log.Add('SUB');
    end;
}

page 78940 "NB2 Document"
{
    PageType = Document;
    SourceTable = "NB2 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Sub: Codeunit "NB2 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB2 Log";
    begin
        if Log.BindsOnOpen() then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "NB2 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

page 78941 "NB2 ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB2 Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "NB2 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB2 Log";
    begin
        if Log.BindsOnOpen() then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "NB2 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

page 78942 "NB2 Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB2 Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "NB2 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB2 Log";
    begin
        if Log.BindsOnOpen() then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "NB2 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

page 78943 "NB2 StandardDialog"
{
    PageType = StandardDialog;
    SourceTable = "NB2 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Sub: Codeunit "NB2 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB2 Log";
    begin
        if Log.BindsOnOpen() then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "NB2 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

page 78944 "NB2 ConfirmationDialog"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB2 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Sub: Codeunit "NB2 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB2 Log";
    begin
        if Log.BindsOnOpen() then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "NB2 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

page 78945 "NB2 XCard"
{
    PageType = Card;
    SourceTable = "NB2 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Other) { ApplicationArea = All; }
        }
    }
}

page 78946 "NB2 XList"
{
    PageType = List;
    SourceTable = "NB2 Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Other) { ApplicationArea = All; }
        }
    }
}

page 78947 "NB2 CardPart"
{
    PageType = CardPart;
    SourceTable = "NB2 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Sub: Codeunit "NB2 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB2 Log";
    begin
        if not Log.BindsOnOpen() then
            exit;
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

pageextension 78940 "NB2 XCard Ext" extends "NB2 XCard"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtBind)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ExtHold();
                end;
            }
        }
    }

    var
        ExtSub: Codeunit "NB2 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB2 Log";
    begin
        if Log.BindsOnOpen() then
            ExtHold();
    end;

    procedure ExtHold()
    var
        Log: Codeunit "NB2 Log";
    begin
        ExtSub.SetCell(Log.CurrCell());
        BindSubscription(ExtSub);
    end;
}

pageextension 78941 "NB2 XList Ext" extends "NB2 XList"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtBind)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ExtHold();
                end;
            }
        }
    }

    var
        ExtSub: Codeunit "NB2 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB2 Log";
    begin
        if Log.BindsOnOpen() then
            ExtHold();
    end;

    procedure ExtHold()
    var
        Log: Codeunit "NB2 Log";
    begin
        ExtSub.SetCell(Log.CurrCell());
        BindSubscription(ExtSub);
    end;
}
