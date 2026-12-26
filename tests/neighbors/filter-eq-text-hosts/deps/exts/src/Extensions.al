// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testfilter/testfilter-setfilter-method
// local object: the test checks what these pages, events, triggers and extensions themselves do to TestPage.Filter.SetFilter
// Page extensions and event subscribers of the HXG cells (al-runner issue 8230) for the pages of cross-app fixture A (HxgXaObjects.al). The tests
// are in the main app: tests/al-language/testpage/filters/ExtendedWorksheetCodeFilterTests.al.

pageextension 52427 "XB HXG VisExt Ext" extends "XA HXG Host VisExt"
{
    layout
    {
        modify(HistCtl)
        {
            Visible = IsShown;
        }
        addlast(Lines)
        {
            field("XB HXG ShownCtl"; Rec.DocType)
            {
                ApplicationArea = All;
                Visible = IsShown;
            }
            field("XB HXG HiddenCtl"; Rec.IsHist)
            {
                ApplicationArea = All;
                Visible = not IsShown;
            }
        }
    }

    var
        IsShown: Boolean;

    trigger OnOpenPage()
    var
        Log: Codeunit "XA HXG Log";
    begin
        IsShown := true;
        Log.Add('ExtOpen');
    end;
}

pageextension 52428 "XB HXG All Ext" extends "XA HXG Host All"
{
    layout
    {
        modify(HistCtl)
        {
            Visible = IsShown;
        }
        addlast(Lines)
        {
            field("XB HXG ShownCtl"; Rec.DocType)
            {
                ApplicationArea = All;
                Visible = IsShown;
            }
            field("XB HXG HiddenCtl"; Rec.IsHist)
            {
                ApplicationArea = All;
                Visible = not IsShown;
            }
        }
    }

    var
        IsShown: Boolean;

    trigger OnOpenPage()
    var
        Log: Codeunit "XA HXG Log";
    begin
        IsShown := true;
        Log.Add('ExtOpen');
    end;
}

pageextension 52429 "XB HXG Part Ext" extends "XA HXG Part"
{
    layout
    {
        modify(HistCtl)
        {
            Visible = IsShown;
        }
        addlast(Content)
        {
            field("XB HXG ShownCtl"; Rec.DocType)
            {
                ApplicationArea = All;
                Visible = IsShown;
            }
            field("XB HXG HiddenCtl"; Rec.IsHist)
            {
                ApplicationArea = All;
                Visible = not IsShown;
            }
        }
    }

    var
        IsShown: Boolean;

    trigger OnOpenPage()
    var
        Log: Codeunit "XA HXG Log";
    begin
        IsShown := true;
        Log.Add('PartExtOpen');
    end;
}

codeunit 52427 "XB HXG Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXG Host SubEvent", 'OnBeforeOpen', '', false, false)]
    local procedure SubEventOnBeforeOpen(var Line: Record "XA HXG Line")
    var
        Log: Codeunit "XA HXG Log";
    begin
        Log.Add('EvOpen');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXG Host SubEvent", 'OnBeforeFill', '', false, false)]
    local procedure SubEventOnBeforeFill(var Line: Record "XA HXG Line")
    var
        Log: Codeunit "XA HXG Log";
    begin
        Log.Add('EvFill');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXG Host SubRow", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure SubRowOnAfterGetRecordEvent(var Rec: Record "XA HXG Line")
    var
        Log: Codeunit "XA HXG Log";
    begin
        Log.Add('SR:' + Format(Rec.Id));
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXG Host SubRow", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure SubRowOnAfterGetCurrRecordEvent(var Rec: Record "XA HXG Line")
    var
        Log: Codeunit "XA HXG Log";
    begin
        Log.Add('SC:' + Format(Rec.Id));
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXG Host All", 'OnBeforeOpen', '', false, false)]
    local procedure AllOnBeforeOpen(var Line: Record "XA HXG Line")
    var
        Log: Codeunit "XA HXG Log";
    begin
        Log.Add('EvOpen');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXG Host All", 'OnBeforeFill', '', false, false)]
    local procedure AllOnBeforeFill(var Line: Record "XA HXG Line")
    var
        Log: Codeunit "XA HXG Log";
    begin
        Log.Add('EvFill');
    end;
}
