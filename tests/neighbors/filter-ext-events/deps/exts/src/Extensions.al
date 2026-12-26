// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testfilter/testfilter-setfilter-method
// local object: the test checks what these pages, events, triggers and extensions themselves do to TestPage.Filter.SetFilter
// Page extensions and event subscribers of the HXE cells (al-runner issue 8230) for the pages of cross-app fixture A (HxeXaObjects.al). The tests
// are in the main app: tests/al-language/testpage/filters/ExtendedWorksheetExtEventFilterTests.al.

pageextension 52430 "XB HXE ExtOpen Ext" extends "XA HXE Host ExtOpen"
{
    trigger OnOpenPage()
    begin
        OnExtOpen(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtOpen(var Line: Record "XA HXE Line")
    begin
    end;
}

pageextension 52431 "XB HXE ExtVal Ext" extends "XA HXE Host ExtVal"
{
    layout
    {
        addfirst(Content)
        {
            field("XB HXE CritCtl"; Criterion)
            {
                ApplicationArea = All;
                Caption = 'Criterion';

                trigger OnValidate()
                begin
                    OnExtCriterion(Rec, Criterion);
                end;
            }
        }
    }

    var
        Criterion: Text;

    [IntegrationEvent(false, false)]
    local procedure OnExtCriterion(var Line: Record "XA HXE Line"; Value: Text)
    begin
    end;
}

pageextension 52432 "XB HXE CallBack Ext" extends "XA HXE Host CallBack"
{
    procedure "XB HXE Clear"()
    begin
        OnExtClear(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtClear(var Line: Record "XA HXE Line")
    begin
    end;
}

pageextension 52433 "XB HXE All Ext" extends "XA HXE Host All"
{
    layout
    {
        addfirst(Content)
        {
            field("XB HXE CritCtl"; Criterion)
            {
                ApplicationArea = All;
                Caption = 'Criterion';

                trigger OnValidate()
                begin
                    OnExtCriterion(Rec, Criterion);
                end;
            }
        }
    }

    var
        Criterion: Text;

    trigger OnOpenPage()
    begin
        OnExtOpen(Rec);
    end;

    procedure "XB HXE Clear"()
    begin
        OnExtClear(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtOpen(var Line: Record "XA HXE Line")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtCriterion(var Line: Record "XA HXE Line"; Value: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtClear(var Line: Record "XA HXE Line")
    begin
    end;
}

codeunit 52430 "XB HXE Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host ExtOpen", 'OnExtOpen', '', false, false)]
    local procedure ExtOpenOnExtOpen(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('XOpen');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host ExtVal", 'OnExtCriterion', '', false, false)]
    local procedure ExtValOnExtCriterion(var Line: Record "XA HXE Line"; Value: Text)
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('XCrit ' + Value);
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host CallBack", 'OnExtClear', '', false, false)]
    local procedure CallBackOnExtClear(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('XClear');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host CallBack", 'OnBeforeOpen', '', false, false)]
    local procedure CallBackOnBeforeOpen(var Line: Record "XA HXE Line"; sender: Page "XA HXE Host CallBack")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('EvOpen');
        sender."XB HXE Clear"();
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host CallBack", 'OnBeforeFill', '', false, false)]
    local procedure CallBackOnBeforeFill(var Line: Record "XA HXE Line"; sender: Page "XA HXE Host CallBack")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('EvFill');
        sender."XB HXE Clear"();
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host All", 'OnExtOpen', '', false, false)]
    local procedure AllOnExtOpen(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('XOpen');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host All", 'OnExtCriterion', '', false, false)]
    local procedure AllOnExtCriterion(var Line: Record "XA HXE Line"; Value: Text)
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('XCrit ' + Value);
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host All", 'OnExtClear', '', false, false)]
    local procedure AllOnExtClear(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('XClear');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host All", 'OnBeforeOpen', '', false, false)]
    local procedure AllOnBeforeOpen(var Line: Record "XA HXE Line"; sender: Page "XA HXE Host All")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('EvOpen');
        sender."XB HXE Clear"();
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host All", 'OnBeforeFill', '', false, false)]
    local procedure AllOnBeforeFill(var Line: Record "XA HXE Line"; sender: Page "XA HXE Host All")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('EvFill');
        sender."XB HXE Clear"();
    end;
}

codeunit 52431 "XB HXE Manual Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host Manual", 'OnBeforeOpen', '', false, false)]
    local procedure ManualOnBeforeOpen(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('MOpen');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host Manual", 'OnBeforeFill', '', false, false)]
    local procedure ManualOnBeforeFill(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('MFill');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host All", 'OnBeforeOpen', '', false, false)]
    local procedure AllOnBeforeOpen(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('MOpen');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXE Host All", 'OnBeforeFill', '', false, false)]
    local procedure AllOnBeforeFill(var Line: Record "XA HXE Line")
    var
        Log: Codeunit "XA HXE Log";
    begin
        Log.Add('MFill');
    end;
}
