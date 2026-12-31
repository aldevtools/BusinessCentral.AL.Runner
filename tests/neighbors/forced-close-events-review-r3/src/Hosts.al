page 93110 "GQ Card"
{
    PageType = Card;
    SourceTable = "GQ Head";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(ValCtl; Rec.Val) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; }
            action(Again) { ApplicationArea = All; trigger OnAction() begin Trace.Add('again ' + Format(Rec.Id)); end; }
            action(RunObj) { ApplicationArea = All; RunObject = page "GQ Other"; }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('T.query ' + Format(CloseAction) + ' ' + Trace.State(Rec));
        Trace.Act('tq', Rec);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('T.close ' + Trace.State(Rec));
        Trace.Act('tc', Rec);
    end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93111 "GQ Doc"
{
    PageType = Document;
    SourceTable = "GQ Head";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(ValCtl; Rec.Val) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; }
            action(Again) { ApplicationArea = All; trigger OnAction() begin Trace.Add('again ' + Format(Rec.Id)); end; }
            action(RunObj) { ApplicationArea = All; RunObject = page "GQ Other"; }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('T.query ' + Format(CloseAction) + ' ' + Trace.State(Rec));
        Trace.Act('tq', Rec);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('T.close ' + Trace.State(Rec));
        Trace.Act('tc', Rec);
    end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93112 "GQ Card B"
{
    PageType = Card;
    SourceTable = "GQ Head";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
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
                    if Trace.GetBind() = 'unbindAction' then
                        UnbindSubscription(Manual);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        if (Trace.GetBind() = 'page') or (Trace.GetBind() = 'unbindAction') then
            BindSubscription(Manual);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('T.close ' + Trace.State(Rec));
    end;

    var
        Trace: Codeunit "GQ Trace";
        Manual: Codeunit "GQ Manual";
}

page 93113 "GQ Doc B"
{
    PageType = Document;
    SourceTable = "GQ Head";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    actions { area(Processing) { action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; } } }

    trigger OnClosePage()
    begin
        Trace.Add('T.close ' + Trace.State(Rec));
    end;

    var
        Trace: Codeunit "GQ Trace";
}

codeunit 93101 "GQ Subs"
{
    var
        Trace: Codeunit "GQ Trace";

    [EventSubscriber(ObjectType::Page, Page::"GQ Card", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q1(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card", 'OnClosePageEvent', '', false, false)]
    local procedure C1(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Doc", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q2(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Doc", 'OnClosePageEvent', '', false, false)]
    local procedure C2(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card P", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q3(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card P", 'OnClosePageEvent', '', false, false)]
    local procedure C3(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Doc P", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q4(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Doc P", 'OnClosePageEvent', '', false, false)]
    local procedure C4(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card XQ", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q5(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card XQ", 'OnClosePageEvent', '', false, false)]
    local procedure C5(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card XC", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q6(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card XC", 'OnClosePageEvent', '', false, false)]
    local procedure C6(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card XB", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q7(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card XB", 'OnClosePageEvent', '', false, false)]
    local procedure C7(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Doc XB", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q8(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Doc XB", 'OnClosePageEvent', '', false, false)]
    local procedure C8(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;
}

codeunit 93102 "GQ Manual"
{
    EventSubscriberInstance = Manual;

    var
        Trace: Codeunit "GQ Trace";

    [EventSubscriber(ObjectType::Page, Page::"GQ Card B", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q1(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Card B", 'OnClosePageEvent', '', false, false)]
    local procedure C1(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Doc B", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q2(var Rec: Record "GQ Head"; var AllowClose: Boolean) begin Trace.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GQ Doc B", 'OnClosePageEvent', '', false, false)]
    local procedure C2(var Rec: Record "GQ Head") begin Trace.Closed(Rec); end;
}
