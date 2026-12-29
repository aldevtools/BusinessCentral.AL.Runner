// The extension's own control, and its event with a subscriber.

pageextension 88643 "XB HXR Ext" extends "XA HXR Host"
{
    layout
    {
        addfirst(Content)
        {
            field(ExtCtl; ExtText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    Lib: Codeunit "XA HXR Body";
                begin
                    Lib.Run(Rec, ExtText);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        OnExtOpened();
    end;

    var
        ExtText: Text;

    [IntegrationEvent(false, false)]
    local procedure OnExtOpened()
    begin
    end;
}

codeunit 88643 "XB HXR Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXR Host", 'OnExtOpened', '', false, false)]
    local procedure OnHostExtOpened()
    var
        Log: Codeunit "XA HXR Log";
    begin
        Log.Add('X');
    end;
}
