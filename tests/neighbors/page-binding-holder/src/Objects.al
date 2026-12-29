codeunit 78920 "NB Log"
{
    SingleInstance = true;

    var
        T: Text;
        Cell: Integer;
        Refuse: Boolean;

    procedure Start(NewCell: Integer; NewRefuse: Boolean)
    begin
        T := '';
        Cell := NewCell;
        Refuse := NewRefuse;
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

    procedure MayClose(): Boolean
    begin
        exit(not Refuse);
    end;
}

codeunit 78921 "NB Pub"
{
    procedure Raise(Tag: Text)
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add(Tag);
        OnRaise();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise()
    begin
    end;
}

codeunit 78922 "NB Sub"
{
    EventSubscriberInstance = Manual;

    var
        MyCell: Integer;

    procedure SetCell(NewCell: Integer)
    begin
        MyCell := NewCell;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Pub", 'OnRaise', '', false, false)]
    local procedure OnRaise()
    var
        Log: Codeunit "NB Log";
    begin
        if MyCell = Log.CurrCell() then
            Log.Add('SUB');
    end;
}

codeunit 78923 "NB Holder"
{
    var
        Sub: Codeunit "NB Sub";

    procedure Hold()
    var
        Log: Codeunit "NB Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

table 78924 "NB Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 78920 "NB Card"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Holder: Codeunit "NB Holder";

    trigger OnOpenPage()
    begin
        Holder.Hold();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        exit(Log.MayClose());
    end;
}

page 78921 "NB List"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    var
        Holder: Codeunit "NB Holder";

    trigger OnOpenPage()
    begin
        Holder.Hold();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        exit(Log.MayClose());
    end;
}

page 78922 "NB Plain"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    actions
    {
        area(Processing)
        {
            action(DoHold)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Hold();
                end;
            }
        }
    }

    var
        Holder: Codeunit "NB Holder";

    procedure Hold()
    begin
        Holder.Hold();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        exit(Log.MayClose());
    end;
}

page 78923 "NB Part"
{
    PageType = ListPart;
    ApplicationArea = All;
    SourceTable = "NB Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    var
        Holder: Codeunit "NB Holder";

    procedure Hold()
    begin
        Holder.Hold();
    end;
}

page 78924 "NB Host"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    begin
        CurrPage.Lines.Page.Hold();
    end;
}

page 78925 "NB Auto Part"
{
    PageType = ListPart;
    ApplicationArea = All;
    SourceTable = "NB Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    var
        Holder: Codeunit "NB Holder";

    trigger OnOpenPage()
    begin
        Holder.Hold();
    end;
}

page 78926 "NB Auto Host"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB Auto Part") { ApplicationArea = All; }
        }
    }
}
