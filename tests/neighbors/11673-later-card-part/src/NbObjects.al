page 60300 "NB Card"
{
    PageType = CardPart;
    SourceTable = "NB Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Visible = false;
                Style = StrongAccent;
                StyleExpr = true;
            }

        }
    }

    actions
    {
        area(Processing) { action(Refresh) { ApplicationArea = All; trigger OnAction() begin end; } }
    }

    var
        Status: Text;
}

page 60301 "NB Card Bare"
{
    PageType = CardPart;
    SourceTable = "NB Line";

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Visible = false;
                Style = StrongAccent;
                StyleExpr = true;
            }
        }
    }

    var
        Status: Text;
}

page 60302 "NB Card Shown"
{
    PageType = CardPart;
    SourceTable = "NB Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Visible = false;
                Style = StrongAccent;
                StyleExpr = true;
            }
            field(Shown; Status) { ApplicationArea = All; }
        }
    }

    var
        Status: Text;
}

page 60303 "NB Card Open"
{
    PageType = CardPart;
    SourceTable = "NB Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Visible = false;
                Style = StrongAccent;
                StyleExpr = true;
            }

        }
    }

    trigger OnOpenPage()
    begin
    end;

    var
        Status: Text;
}

page 60304 "NB Plain List"
{
    PageType = ListPart;
    SourceTable = "NB Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
}

page 60305 "NB Coded List"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    LinksAllowed = false;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('coded(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Log: Codeunit "NB Log";
}

page 60306 "NB Card Action Visible"
{
    PageType = CardPart;
    SourceTable = "NB Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Visible = false;
                Style = StrongAccent;
                StyleExpr = true;
            }

        }
    }

    actions
    {
        area(Processing) { action(Refresh) { ApplicationArea = All; Visible = false; trigger OnAction() begin end; } }
    }

    var
        Status: Text;
}

page 60307 "NB Card Extended"
{
    PageType = CardPart;
    SourceTable = "NB Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Visible = false;
                Style = StrongAccent;
                StyleExpr = true;
            }

        }
    }

    var
        Status: Text;
}

pageextension 60308 "NB Card Ext" extends "NB Card Extended"
{
}

page 60309 "NB Card Editable"
{
    PageType = CardPart;
    SourceTable = "NB Line";
    Editable = false;
    Extensible = false;
    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Visible = false;
                Style = StrongAccent;
                StyleExpr = true;
            }

        }
    }

    var
        Status: Text;
}

codeunit 60310 "NB Card Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Card Subscribed", OnOpenPageEvent, '', false, false)]
    local procedure OnOpen()
    begin
    end;
}

page 60311 "NB Card Subscribed"
{
    PageType = CardPart;
    SourceTable = "NB Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Visible = false;
                Style = StrongAccent;
                StyleExpr = true;
            }

        }
    }

    var
        Status: Text;
}

pageextension 60100 "NB Host Ext 0" extends "NB Host 0"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60200 "NB Lines Ext 0" extends "NB Lines 0"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60101 "NB Host Ext 1" extends "NB Host 1"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60201 "NB Lines Ext 1" extends "NB Lines 1"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60102 "NB Host Ext 2" extends "NB Host 2"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60202 "NB Lines Ext 2" extends "NB Lines 2"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60103 "NB Host Ext 3" extends "NB Host 3"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60203 "NB Lines Ext 3" extends "NB Lines 3"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60104 "NB Host Ext 4" extends "NB Host 4"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Plain List") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Coded List") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60204 "NB Lines Ext 4" extends "NB Lines 4"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60105 "NB Host Ext 5" extends "NB Host 5"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Plain List") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Coded List") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60205 "NB Lines Ext 5" extends "NB Lines 5"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60106 "NB Host Ext 6" extends "NB Host 6"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Plain List") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Coded List") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60206 "NB Lines Ext 6" extends "NB Lines 6"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60107 "NB Host Ext 7" extends "NB Host 7"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Coded List") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60207 "NB Lines Ext 7" extends "NB Lines 7"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60108 "NB Host Ext 8" extends "NB Host 8"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Coded List") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60208 "NB Lines Ext 8" extends "NB Lines 8"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60109 "NB Host Ext 9" extends "NB Host 9"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60209 "NB Lines Ext 9" extends "NB Lines 9"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60110 "NB Host Ext 10" extends "NB Host 10"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60210 "NB Lines Ext 10" extends "NB Lines 10"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60111 "NB Host Ext 11" extends "NB Host 11"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60211 "NB Lines Ext 11" extends "NB Lines 11"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60112 "NB Host Ext 12" extends "NB Host 12"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60212 "NB Lines Ext 12" extends "NB Lines 12"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60113 "NB Host Ext 13" extends "NB Host 13"
{

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60213 "NB Lines Ext 13" extends "NB Lines 13"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60114 "NB Host Ext 14" extends "NB Host 14"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Shown") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60214 "NB Lines Ext 14" extends "NB Lines 14"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60115 "NB Host Ext 15" extends "NB Host 15"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card Open") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60215 "NB Lines Ext 15" extends "NB Lines 15"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60116 "NB Host Ext 16" extends "NB Host 16"
{
    layout
    {
        addfirst(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60216 "NB Lines Ext 16" extends "NB Lines 16"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60117 "NB Host Ext 17" extends "NB Host 17"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60118 "NB Host Ext 18" extends "NB Host 18"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60218 "NB Lines Ext 18" extends "NB Lines 18"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60119 "NB Host Ext 19" extends "NB Host 19"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60219 "NB Lines Ext 19" extends "NB Lines 19"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60120 "NB Host Ext 20" extends "NB Host 20"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60220 "NB Lines Ext 20" extends "NB Lines 20"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60121 "NB Host Ext 21" extends "NB Host 21"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Touch();
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60221 "NB Lines Ext 21" extends "NB Lines 21"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60122 "NB Host Ext 22" extends "NB Host 22"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Update(false);
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60222 "NB Lines Ext 22" extends "NB Lines 22"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60123 "NB Host Ext 23" extends "NB Host 23"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60223 "NB Lines Ext 23" extends "NB Lines 23"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60124 "NB Host Ext 24" extends "NB Host 24"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60224 "NB Lines Ext 24" extends "NB Lines 24"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60125 "NB Host Ext 25" extends "NB Host 25"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60225 "NB Lines Ext 25" extends "NB Lines 25"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All; AutoFormatType = 0; }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60126 "NB Host Ext 26" extends "NB Host 26"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60226 "NB Lines Ext 26" extends "NB Lines 26"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All; Style = Strong; }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60127 "NB Host Ext 27" extends "NB Host 27"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60227 "NB Lines Ext 27" extends "NB Lines 27"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

codeunit 60428 "NB Sub 28"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Lines 28", OnOpenPageEvent, '', false, false)]
    local procedure OnOpen()
    begin
    end;
}

pageextension 60128 "NB Host Ext 28" extends "NB Host 28"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60228 "NB Lines Ext 28" extends "NB Lines 28"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

codeunit 60429 "NB Sub 29"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Host 29", OnOpenPageEvent, '', false, false)]
    local procedure OnOpen()
    begin
    end;
}

pageextension 60129 "NB Host Ext 29" extends "NB Host 29"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60229 "NB Lines Ext 29" extends "NB Lines 29"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60130 "NB Host Ext 30" extends "NB Host 30"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card Action Visible") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60230 "NB Lines Ext 30" extends "NB Lines 30"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60131 "NB Host Ext 31" extends "NB Host 31"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All;   }
            part(P1; "NB Card Bare") { ApplicationArea = All;   }
            part(P2; "NB Card") { ApplicationArea = All;   }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60231 "NB Lines Ext 31" extends "NB Lines 31"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60132 "NB Host Ext 32" extends "NB Host 32"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60232 "NB Lines Ext 32" extends "NB Lines 32"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60133 "NB Host Ext 33" extends "NB Host 33"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60233 "NB Lines Ext 33" extends "NB Lines 33"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60134 "NB Host Ext 34" extends "NB Host 34"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60234 "NB Lines Ext 34" extends "NB Lines 34"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60135 "NB Host Ext 35" extends "NB Host 35"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60235 "NB Lines Ext 35" extends "NB Lines 35"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60136 "NB Host Ext 36" extends "NB Host 36"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card Extended") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60236 "NB Lines Ext 36" extends "NB Lines 36"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60137 "NB Host Ext 37" extends "NB Host 37"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card Editable") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60237 "NB Lines Ext 37" extends "NB Lines 37"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60138 "NB Host Ext 38" extends "NB Host 38"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card Subscribed") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60238 "NB Lines Ext 38" extends "NB Lines 38"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60139 "NB Host Ext 39" extends "NB Host 39"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag; SubPageLink = "Line No." = const(1); }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60239 "NB Lines Ext 39" extends "NB Lines 39"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60140 "NB Host Ext 40" extends "NB Host 40"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60240 "NB Lines Ext 40" extends "NB Lines 40"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60141 "NB Host Ext 41" extends "NB Host 41"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60241 "NB Lines Ext 41" extends "NB Lines 41"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60142 "NB Host Ext 42" extends "NB Host 42"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60242 "NB Lines Ext 42" extends "NB Lines 42"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60143 "NB Host Ext 43" extends "NB Host 43"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60243 "NB Lines Ext 43" extends "NB Lines 43"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60144 "NB Host Ext 44" extends "NB Host 44"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60244 "NB Lines Ext 44" extends "NB Lines 44"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60145 "NB Host Ext 45" extends "NB Host 45"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60245 "NB Lines Ext 45" extends "NB Lines 45"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60146 "NB Host Ext 46" extends "NB Host 46"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("No.", 'ROW');
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60246 "NB Lines Ext 46" extends "NB Lines 46"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60147 "NB Host Ext 47" extends "NB Host 47"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60247 "NB Lines Ext 47" extends "NB Lines 47"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60148 "NB Host Ext 48" extends "NB Host 48"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60248 "NB Lines Ext 48" extends "NB Lines 48"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60149 "NB Host Ext 49" extends "NB Host 49"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60249 "NB Lines Ext 49" extends "NB Lines 49"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Update(false);
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60150 "NB Host Ext 50" extends "NB Host 50"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(true);
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60250 "NB Lines Ext 50" extends "NB Lines 50"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60151 "NB Host Ext 51" extends "NB Host 51"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60251 "NB Lines Ext 51" extends "NB Lines 51"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}

pageextension 60152 "NB Host Ext 52" extends "NB Host 52"
{
    layout
    {
        addlast(Content)
        {
            part(P0; "NB Card") { ApplicationArea = All; Visible = Flag;  }
            part(P1; "NB Card Bare") { ApplicationArea = All; Visible = Flag;  }
            part(P2; "NB Card") { ApplicationArea = All; Visible = Flag;  }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        
    end;

    trigger OnClosePage()
    begin
    end;

    var
        Flag: Boolean;
}

pageextension 60252 "NB Lines Ext 52" extends "NB Lines 52"
{
    layout
    {
        addlast(Rows)
        {
            field(Extra; Extra) { ApplicationArea = All;  }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(true);
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Extra: Integer;
}
