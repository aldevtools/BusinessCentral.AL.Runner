// Page extension and subscribers of tests/al-language/testpage/filters/ExtendedWorksheetSenderTests.al (al-runner issue 8230).
pageextension 52403 "XB HXS ExtSnd Ext" extends "XA HXS ExtSnd"
{
    layout
    {
        addlast(Lines)
        {
            field("XB HXS ExtCtl"; Criterion)
            {
                ApplicationArea = All;
                Caption = 'Criterion';

                trigger OnValidate()
                begin
                    OnSndValidate(Rec);
                end;
            }
        }
    }

    var
        Criterion: Text;

    trigger OnOpenPage()
    begin
        OnSndOpen(Rec);
    end;

    procedure "XB HXS Clear"()
    begin
        OnSndClear(Rec);
    end;

    [IntegrationEvent(true, false)]
    local procedure OnSndOpen(var Line: Record "XA HXS Line")
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnSndValidate(var Line: Record "XA HXS Line")
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnSndClear(var Line: Record "XA HXS Line")
    begin
    end;
}

codeunit 52403 "XB HXS Snd Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXS ExtSnd", 'OnSndOpen', '', false, false)]
    local procedure OnSndOpen(var Line: Record "XA HXS Line"; sender: Page "XA HXS ExtSnd")
    var
        Log: Codeunit "XA HXS Log";
    begin
        Log.Add('XOpen');
        sender."XB HXS Clear"();
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXS ExtSnd", 'OnSndValidate', '', false, false)]
    local procedure OnSndValidate(var Line: Record "XA HXS Line"; sender: Page "XA HXS ExtSnd")
    var
        Log: Codeunit "XA HXS Log";
    begin
        Log.Add('XVal');
        sender."XB HXS Clear"();
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXS ExtSnd", 'OnSndClear', '', false, false)]
    local procedure OnSndClear(var Line: Record "XA HXS Line")
    var
        Log: Codeunit "XA HXS Log";
    begin
        Log.Add('XClear');
    end;
}
