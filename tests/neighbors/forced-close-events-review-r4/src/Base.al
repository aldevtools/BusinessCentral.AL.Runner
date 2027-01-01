table 93200 "GR Row"
{
    LookupPageId = "GR Card";

    fields
    {
        field(1; Id; Integer) { }
        field(2; Num; Integer) { }
    }
    keys { key(PK; Id) { } }
}

table 93203 "GR Rel"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Ref; Integer) { TableRelation = "GR Row"; }
    }
    keys { key(PK; Id) { } }
}

page 93200 "GR Card"
{
    PageType = Card;
    SourceTable = "GR Row";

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
            action(Del)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Delete();
                end;
            }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        T.Add('T.query ' + Format(CloseAction) + ' ' + T.State(Rec));
        exit(true);
    end;

    var
        T: Codeunit "GR Trace";
}

// No event subscriber of this page: only the blank record of a filtered view applies.
page 93201 "GR Bare"
{
    PageType = Card;
    SourceTable = "GR Row";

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
            action(Del)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Delete();
                end;
            }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        T.Add('T.query ' + Format(CloseAction) + ' ' + T.State(Rec));
        exit(true);
    end;

    var
        T: Codeunit "GR Trace";
}

page 93205 "GR RelCard"
{
    PageType = Card;
    SourceTable = "GR Rel";

    layout
    {
        area(Content)
        {
            field(Ref; Rec.Ref) { ApplicationArea = All; }
        }
    }
}

page 93203 "GR List"
{
    PageType = List;
    SourceTable = "GR Row";
    CardPageId = "GR Card";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(OnRec)
            {
                ApplicationArea = All;
                RunObject = page "GR Card";
                RunPageOnRec = true;
            }
            action(PView)
            {
                ApplicationArea = All;
                RunObject = page "GR Card";
                RunPageView = where(Id = const(1));
            }
        }
    }
}

codeunit 93200 "GR Trace"
{
    SingleInstance = true;

    var
        Log: Text;
        Mode: Text;

    procedure Start(M: Text)
    begin
        Log := '';
        Mode := M;
    end;

    procedure SetMode(M: Text)
    begin
        Mode := M;
    end;

    procedure Add(L: Text)
    begin
        Log += L + ';';
    end;

    procedure Clean()
    begin
        Log := '';
    end;

    procedure Take(): Text
    begin
        exit(Log);
    end;

    procedure State(var R: Record "GR Row"): Text
    var
        S: Record "GR Row";
    begin
        exit(Format(R.Id) + ':' + Format(R.Num) + ' ' + Format(S.Get(R.Id), 0, 9) + ' c' + Format(R.Count()));
    end;

    procedure Query(var R: Record "GR Row"; var Allow: Boolean)
    begin
        Add('E.query ' + State(R));
        if Mode = 'V' then
            Allow := false;
    end;

    procedure Close(var R: Record "GR Row")
    begin
        Add('E.close ' + State(R));
    end;
}

codeunit 93201 "GR Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"GR Card", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Query(var Rec: Record "GR Row"; var AllowClose: Boolean)
    begin
        T.Query(Rec, AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"GR Card", 'OnClosePageEvent', '', false, false)]
    local procedure Closed(var Rec: Record "GR Row")
    begin
        T.Close(Rec);
    end;

    var
        T: Codeunit "GR Trace";
}
