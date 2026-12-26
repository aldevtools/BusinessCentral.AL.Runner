// Extensions and subscribers of the pages of deps/hosts/src/NeighborHosts.al.

pageextension 52440 "HXN OwnVis Ext" extends "HXN Host OwnVis"
{
    layout
    {
        addlast(Lines)
        {
            field("HXN ExtCtl"; Rec.DocType) { ApplicationArea = All;  }
        }
    }
}

pageextension 52441 "HXN ExtEnabled Ext" extends "HXN Host ExtEnabled"
{
    layout
    {
        addlast(Lines)
        {
            field("HXN ExtCtl"; Rec.DocType) { ApplicationArea = All; Enabled = IsOn; }
        }
    }

    var
        IsOn: Boolean;
}

pageextension 52442 "HXN ExtVisRec Ext" extends "HXN Host ExtVisRec"
{
    layout
    {
        addlast(Lines)
        {
            field("HXN ExtCtl"; Rec.DocType) { ApplicationArea = All; Visible = Rec.IsHist; }
        }
    }
}

pageextension 52443 "HXN PartRow Ext" extends "HXN Part Row"
{
    trigger OnAfterGetRecord()
    begin
    end;
}

pageextension 52444 "HXN PartQuiet Ext" extends "HXN Part Quiet"
{
    trigger OnOpenPage()
    begin
    end;
}

codeunit 52440 "HXN Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"HXN Host SenderParam", 'OnBeforeOpen', '', false, false)]
    local procedure SenderParamRuns(var Sender: Page "HXN Host SenderParam"; var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXN Host Sender", 'OnBeforeOpen', '', false, false)]
    local procedure SenderRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXN Host Business", 'OnBeforeOpen', '', false, false)]
    local procedure BusinessRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXN Host Isolated", 'OnBeforeOpen', '', false, false)]
    local procedure IsolatedRuns(var Line: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXN Host OpenEvent", 'OnOpenPageEvent', '', false, false)]
    local procedure OpenEventRuns(var Rec: Record "XA HXG Line")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"HXN Part Sub", 'OnPartOpen', '', false, false)]
    local procedure PartSubRuns()
    begin
    end;
}
