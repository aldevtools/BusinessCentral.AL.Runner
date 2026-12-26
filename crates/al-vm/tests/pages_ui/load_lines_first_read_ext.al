// The extensions, the added parts and the runs of load_lines_first_read.rs.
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
codeunit 60000 "NB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "NB Row";
        Log: Codeunit "NB Log";

    local procedure Initialize()
    var
        Line: Record "NB Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Row."No." := 'ROW';
        Row.Insert();
        Log.Take();
    end;

    local procedure Check(Want: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('asked %1, not %2', Got, Want);
    end;

    [Test]
    procedure Cards_OpenEdit()
    var
        Host: TestPage "NB Host 0";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=>);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure Lists_OpenEdit()
    var
        Host: TestPage "NB Host 1";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=>);coded(=>);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure CardsAndLists()
    var
        Host: TestPage "NB Host 2";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);coded(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;

    [Test]
    procedure HostCodeCallsLines()
    var
        Host: TestPage "NB Host 3";
        Want: Text;
    begin
        Initialize();
        Want := 'lines(=><);';
        Host.OpenEdit();
        Check(Want);
        Host.Close();
    end;
}
