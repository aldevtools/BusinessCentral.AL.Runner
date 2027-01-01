table 58700 "NB FC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Num; Integer) { }
    }
}

codeunit 58700 "NB FC Log"
{
    SingleInstance = true;

    var
        Log: Text;
        VetoNow: Boolean;
        RaiseNow: Boolean;
        RaiseCloseNow: Boolean;

    procedure Reset()
    begin
        Log := '';
        VetoNow := false;
        RaiseNow := false;
        RaiseCloseNow := false;
    end;

    procedure SetRaiseClose(Value: Boolean)
    begin
        RaiseCloseNow := Value;
    end;

    procedure RaiseClose(): Boolean
    begin
        exit(RaiseCloseNow);
    end;

    procedure Add(Entry: Text)
    begin
        Log += Entry + ';';
    end;

    procedure Get(): Text
    begin
        exit(Log);
    end;

    procedure SetVeto(Value: Boolean)
    begin
        VetoNow := Value;
    end;

    procedure Veto(): Boolean
    begin
        exit(VetoNow);
    end;

    procedure SetRaise(Value: Boolean)
    begin
        RaiseNow := Value;
    end;

    procedure Raise(): Boolean
    begin
        exit(RaiseNow);
    end;
}

page 58700 "NB FC Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "NB FC Row";
    SourceTableView = where(Num = const(1));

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
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
            action(DeleteByObject)
            {
                ApplicationArea = All;
                RunObject = codeunit "NB FC Deleter";
            }
            action(Leave)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Num := 2;
                    Rec.Modify();
                end;
            }
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Trace.Add('nothing ' + Format(Rec.Id));
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Trace.Add('agr ' + Format(Rec.Id));
    end;

    trigger OnClosePage()
    begin
        Trace.Add('trigger close ' + Format(Rec.Id));
    end;

    var
        Trace: Codeunit "NB FC Log";
}

page 58701 "NB FC Plain Part"
{
    PageType = ListPart;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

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
}

page 58702 "NB FC Heard Part"
{
    PageType = ListPart;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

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
}

page 58703 "NB FC Doc Plain Part"
{
    PageType = Document;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB FC Plain Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }
}

page 58704 "NB FC Doc Heard Part"
{
    PageType = Document;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB FC Heard Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }
}

page 58705 "NB FC Unheard Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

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
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }
}

page 58706 "NB FC List"
{
    PageType = List;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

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
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }
}

page 58707 "NB FC Temp Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "NB FC Row";
    SourceTableTemporary = true;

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
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 10;
        Rec.Insert();
    end;
}

page 58708 "NB FC Find Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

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
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

codeunit 58704 "NB FC Deleter"
{
    TableNo = "NB FC Row";

    trigger OnRun()
    begin
        Rec.Delete(true);
    end;
}

// A manual subscriber that no test binds: it must not flag Card_NoSubscriber.
codeunit 58705 "NB FC Unbound Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Unheard Card", 'OnClosePageEvent', '', false, false)]
    local procedure Closed()
    begin
    end;
}

page 58709 "NB FC Trig Part"
{
    PageType = ListPart;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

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

    trigger OnAfterGetRecord()
    begin
        Trace.Add('P.agr ' + Format(Rec.Id));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('P.query ' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('P.close');
    end;

    var
        Trace: Codeunit "NB FC Log";
}

page 58710 "NB FC Trig Doc"
{
    PageType = Document;
    ApplicationArea = All;
    SourceTable = "NB FC Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB FC Trig Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }
}

codeunit 58706 "NB FC Trig Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"NB FC Trig Doc", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Query(var Rec: Record "NB FC Row"; var AllowClose: Boolean)
    begin
        Trace.Add('E.query');
        if Trace.Veto() then
            AllowClose := false;
    end;

    var
        Trace: Codeunit "NB FC Log";
}

pageextension 58700 "NB FC Base Card Ext" extends "NB FC Base Card"
{
    trigger OnClosePage()
    var
        Trace: Codeunit "NB FC Log";
    begin
        Trace.Add('extension close ' + Format(Rec.Id));
    end;
}

codeunit 58701 "NB FC Subs"
{
    var
        Trace: Codeunit "NB FC Log";

    local procedure Query(Id: Integer; var AllowClose: Boolean)
    begin
        Trace.Add('event query ' + Format(Id));
        if Trace.Raise() then
            Error('subscriber raised');
        if Trace.Veto() then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Card", 'OnQueryClosePageEvent', '', false, false)]
    local procedure QueryCard(var Rec: Record "NB FC Row"; var AllowClose: Boolean)
    begin
        Query(Rec.Id, AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Card", 'OnClosePageEvent', '', false, false)]
    local procedure CloseCard(var Rec: Record "NB FC Row")
    begin
        Trace.Add('event close ' + Format(Rec.Id));
        if Trace.RaiseClose() then
            Error('close subscriber raised');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Doc Plain Part", 'OnClosePageEvent', '', false, false)]
    local procedure ClosePlain(var Rec: Record "NB FC Row")
    begin
        Trace.Add('event close ' + Format(Rec.Id));
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Doc Heard Part", 'OnClosePageEvent', '', false, false)]
    local procedure CloseHeard(var Rec: Record "NB FC Row")
    begin
        Trace.Add('event close ' + Format(Rec.Id));
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Heard Part", 'OnClosePageEvent', '', false, false)]
    local procedure ClosePart(var Rec: Record "NB FC Row")
    begin
        Trace.Add('part event close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC List", 'OnClosePageEvent', '', false, false)]
    local procedure CloseList(var Rec: Record "NB FC Row")
    begin
        Trace.Add('event close ' + Format(Rec.Id));
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Temp Card", 'OnClosePageEvent', '', false, false)]
    local procedure CloseTemp(var Rec: Record "NB FC Row")
    begin
        Trace.Add('event close ' + Format(Rec.Id));
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Find Card", 'OnClosePageEvent', '', false, false)]
    local procedure CloseFind(var Rec: Record "NB FC Row")
    begin
        Trace.Add('event close ' + Format(Rec.Id));
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC Base Card", 'OnClosePageEvent', '', false, false)]
    local procedure CloseBase(var Rec: Record "NB FC Base Row")
    begin
        Trace.Add('event close ' + Format(Rec.Id));
    end;
}

// A card without a source table has no record for any step of the rule.
page 58711 "NB FC No Source Card"
{
    PageType = Card;
    ApplicationArea = All;
}

codeunit 58707 "NB FC No Source Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"NB FC No Source Card", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Query(var AllowClose: Boolean)
    begin
        Trace.Add('event query');
        if Trace.Raise() then
            Error('subscriber raised');
        if Trace.Veto() then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB FC No Source Card", 'OnClosePageEvent', '', false, false)]
    local procedure Close()
    begin
        Trace.Add('event close');
        if Trace.RaiseClose() then
            Error('close subscriber raised');
    end;

    var
        Trace: Codeunit "NB FC Log";
}
