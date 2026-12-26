// Extensions and subscribers of the pages of deps/hosts/src/ReviewR1Hosts.al.

pageextension 52445 "HXR VisNoIns Ext" extends "HXR VisNoIns"
{
    layout
    {
        addlast(Lines)
        {
            field("HXR ExtCtl"; Rec.IsHist) { ApplicationArea = All; Visible = IsOn; }
        }
    }

    var
        IsOn: Boolean;
}

pageextension 52446 "HXR RowExt Ext" extends "HXR RowExt"
{
    trigger OnAfterGetRecord()
    begin
        Runs += 1;
    end;

    var
        Runs: Integer;
}

pageextension 52447 "HXR CurrExt Ext" extends "HXR CurrExt"
{
    trigger OnAfterGetCurrRecord()
    begin
        Runs += 1;
    end;

    var
        Runs: Integer;
}

codeunit 52445 "HXR Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"HXR SubNoIns", 'OnOwnEvent', '', false, false)]
    local procedure SubNoInsRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR EvRow", 'OnOwnEvent', '', false, false)]
    local procedure EvRowRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR EvCurr", 'OnOwnEvent', '', false, false)]
    local procedure EvCurrRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR EvRowProc", 'OnOwnEvent', '', false, false)]
    local procedure EvRowProcRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR EvValidate", 'OnOwnEvent', '', false, false)]
    local procedure EvValidateRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR EvProc", 'OnOwnEvent', '', false, false)]
    local procedure EvProcRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR RowSub", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure RowSubRuns(var Rec: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR CurrSub", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure CurrSubRuns(var Rec: Record "XA HXG Line")
    begin
    end;
}

pageextension 52448 "HXR ValModify Ext" extends "HXR ValModify"
{
    layout
    {
        modify(HistCtl)
        {
            trigger OnAfterValidate()
            begin
                RaiseIt();
            end;
        }
    }
}

pageextension 52449 "HXR OpenExt Ext" extends "HXR OpenExt"
{
    trigger OnOpenPage()
    begin
        RaiseIt();
    end;
}

pageextension 52450 "HXR ActExt Ext" extends "HXR ActExt"
{
    actions
    {
        addlast(Processing)
        {
            action(RaiseCtl)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    RaiseIt();
                end;
            }
        }
    }
}

codeunit 52446 "HXR Site Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"HXR ValModify", 'OnOwnEvent', '', false, false)]
    local procedure ValModifyRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR OpenExt", 'OnOwnEvent', '', false, false)]
    local procedure OpenExtRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXR ActExt", 'OnOwnEvent', '', false, false)]
    local procedure ActExtRuns(var Line: Record "XA HXG Line")
    begin
    end;
}
