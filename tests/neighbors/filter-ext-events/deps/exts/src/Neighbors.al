// Extensions of the neighbor hosts.

// The event is raised in the source expression of a control: a filter runs it for every row
pageextension 52435 "HXV Source Ext" extends "HXV Host Source"
{
    layout
    {
        addlast(Content)
        {
            field("HXV Shown"; Shown()) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        OnExtRaise(Rec);
    end;

    local procedure Shown(): Text
    begin
        OnExtRaise(Rec);
        exit('x');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtRaise(var Line: Record "XA HXE Line")
    begin
    end;
}

// The procedure that raises the event is also called by a codeunit that nothing but a test calls
pageextension 52436 "HXV Other Ext" extends "HXV Host Other"
{
    trigger OnOpenPage()
    begin
        "HXV Raise"();
    end;

    procedure "HXV Raise"()
    begin
        OnExtRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtRaise(var Line: Record "XA HXE Line")
    begin
    end;
}

// The event of the extension has IncludeSender
pageextension 52437 "HXV Sender Ext" extends "HXV Host Sender"
{
    trigger OnOpenPage()
    begin
        OnExtRaise(Rec);
    end;

    [IntegrationEvent(true, false)]
    local procedure OnExtRaise(var Line: Record "XA HXE Line")
    begin
    end;
}

codeunit 52435 "HXV Caller"
{
    procedure Go()
    var
        Host: Page "HXV Host Other";
    begin
        Host."HXV Raise"();
    end;
}

codeunit 52436 "HXV Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"HXV Host Source", 'OnExtRaise', '', false, false)]
    local procedure OnSource(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXV Host Other", 'OnExtRaise', '', false, false)]
    local procedure OnOther(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXV Host Sender", 'OnExtRaise', '', false, false)]
    local procedure OnSender(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('X');
    end;
}
