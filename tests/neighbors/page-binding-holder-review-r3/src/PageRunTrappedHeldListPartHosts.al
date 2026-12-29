// The hosts of "PTL Held List Part Tests": one per root page type, each with the four List parts of
// PageRunTrappedHeldListPartObjects.al.
page 93210 "PTL Card Host"
{
    PageType = Card;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    HoldInPart();
                end;
            }
            part(P1; "PTL Part 1") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P3; "PTL Part 3") { ApplicationArea = All; Visible = false; }
        }
        area(FactBoxes)
        {
            part(P2; "PTL Part 2") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P4; "PTL Part 4") { ApplicationArea = All; Visible = false; }
        }
    }

    var
        GoText: Text;
        Vis: Boolean;
        En: Boolean;

    trigger OnInit()
    var
        Log: Codeunit "PTL Log";
    begin
        Vis := Log.Variant() <> 1;
        En := Log.Variant() <> 2;
    end;

    procedure HoldInPart()
    var
        Log: Codeunit "PTL Log";
    begin
        case Log.Slot() of
            1:
                if Log.Ext() then CurrPage.P1.Page.XHold() else CurrPage.P1.Page.Hold();
            2:
                if Log.Ext() then CurrPage.P2.Page.XHold() else CurrPage.P2.Page.Hold();
            3:
                if Log.Ext() then CurrPage.P3.Page.XHold() else CurrPage.P3.Page.Hold();
            4:
                if Log.Ext() then CurrPage.P4.Page.XHold() else CurrPage.P4.Page.Hold();
        end;
    end;
}

page 93211 "PTL List Host"
{
    PageType = List;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    HoldInPart();
                end;
            }
            part(P1; "PTL Part 1") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P3; "PTL Part 3") { ApplicationArea = All; Visible = false; }
        }
        area(FactBoxes)
        {
            part(P2; "PTL Part 2") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P4; "PTL Part 4") { ApplicationArea = All; Visible = false; }
        }
    }

    var
        GoText: Text;
        Vis: Boolean;
        En: Boolean;

    trigger OnInit()
    var
        Log: Codeunit "PTL Log";
    begin
        Vis := Log.Variant() <> 1;
        En := Log.Variant() <> 2;
    end;

    procedure HoldInPart()
    var
        Log: Codeunit "PTL Log";
    begin
        case Log.Slot() of
            1:
                if Log.Ext() then CurrPage.P1.Page.XHold() else CurrPage.P1.Page.Hold();
            2:
                if Log.Ext() then CurrPage.P2.Page.XHold() else CurrPage.P2.Page.Hold();
            3:
                if Log.Ext() then CurrPage.P3.Page.XHold() else CurrPage.P3.Page.Hold();
            4:
                if Log.Ext() then CurrPage.P4.Page.XHold() else CurrPage.P4.Page.Hold();
        end;
    end;
}

page 93212 "PTL ListPlus Host"
{
    PageType = ListPlus;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    HoldInPart();
                end;
            }
            part(P1; "PTL Part 1") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P3; "PTL Part 3") { ApplicationArea = All; Visible = false; }
        }
        area(FactBoxes)
        {
            part(P2; "PTL Part 2") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P4; "PTL Part 4") { ApplicationArea = All; Visible = false; }
        }
    }

    var
        GoText: Text;
        Vis: Boolean;
        En: Boolean;

    trigger OnInit()
    var
        Log: Codeunit "PTL Log";
    begin
        Vis := Log.Variant() <> 1;
        En := Log.Variant() <> 2;
    end;

    procedure HoldInPart()
    var
        Log: Codeunit "PTL Log";
    begin
        case Log.Slot() of
            1:
                if Log.Ext() then CurrPage.P1.Page.XHold() else CurrPage.P1.Page.Hold();
            2:
                if Log.Ext() then CurrPage.P2.Page.XHold() else CurrPage.P2.Page.Hold();
            3:
                if Log.Ext() then CurrPage.P3.Page.XHold() else CurrPage.P3.Page.Hold();
            4:
                if Log.Ext() then CurrPage.P4.Page.XHold() else CurrPage.P4.Page.Hold();
        end;
    end;
}

page 93213 "PTL Document Host"
{
    PageType = Document;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    HoldInPart();
                end;
            }
            part(P1; "PTL Part 1") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P3; "PTL Part 3") { ApplicationArea = All; Visible = false; }
        }
        area(FactBoxes)
        {
            part(P2; "PTL Part 2") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P4; "PTL Part 4") { ApplicationArea = All; Visible = false; }
        }
    }

    var
        GoText: Text;
        Vis: Boolean;
        En: Boolean;

    trigger OnInit()
    var
        Log: Codeunit "PTL Log";
    begin
        Vis := Log.Variant() <> 1;
        En := Log.Variant() <> 2;
    end;

    procedure HoldInPart()
    var
        Log: Codeunit "PTL Log";
    begin
        case Log.Slot() of
            1:
                if Log.Ext() then CurrPage.P1.Page.XHold() else CurrPage.P1.Page.Hold();
            2:
                if Log.Ext() then CurrPage.P2.Page.XHold() else CurrPage.P2.Page.Hold();
            3:
                if Log.Ext() then CurrPage.P3.Page.XHold() else CurrPage.P3.Page.Hold();
            4:
                if Log.Ext() then CurrPage.P4.Page.XHold() else CurrPage.P4.Page.Hold();
        end;
    end;
}

page 93214 "PTL Worksheet Host"
{
    PageType = Worksheet;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    HoldInPart();
                end;
            }
            part(P1; "PTL Part 1") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P3; "PTL Part 3") { ApplicationArea = All; Visible = false; }
        }
        area(FactBoxes)
        {
            part(P2; "PTL Part 2") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P4; "PTL Part 4") { ApplicationArea = All; Visible = false; }
        }
    }

    var
        GoText: Text;
        Vis: Boolean;
        En: Boolean;

    trigger OnInit()
    var
        Log: Codeunit "PTL Log";
    begin
        Vis := Log.Variant() <> 1;
        En := Log.Variant() <> 2;
    end;

    procedure HoldInPart()
    var
        Log: Codeunit "PTL Log";
    begin
        case Log.Slot() of
            1:
                if Log.Ext() then CurrPage.P1.Page.XHold() else CurrPage.P1.Page.Hold();
            2:
                if Log.Ext() then CurrPage.P2.Page.XHold() else CurrPage.P2.Page.Hold();
            3:
                if Log.Ext() then CurrPage.P3.Page.XHold() else CurrPage.P3.Page.Hold();
            4:
                if Log.Ext() then CurrPage.P4.Page.XHold() else CurrPage.P4.Page.Hold();
        end;
    end;
}

page 93215 "PTL Navigate Host"
{
    PageType = NavigatePage;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    HoldInPart();
                end;
            }
            part(P1; "PTL Part 1") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P3; "PTL Part 3") { ApplicationArea = All; Visible = false; }
        }
        area(FactBoxes)
        {
            part(P2; "PTL Part 2") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P4; "PTL Part 4") { ApplicationArea = All; Visible = false; }
        }
    }

    var
        GoText: Text;
        Vis: Boolean;
        En: Boolean;

    trigger OnInit()
    var
        Log: Codeunit "PTL Log";
    begin
        Vis := Log.Variant() <> 1;
        En := Log.Variant() <> 2;
    end;

    procedure HoldInPart()
    var
        Log: Codeunit "PTL Log";
    begin
        case Log.Slot() of
            1:
                if Log.Ext() then CurrPage.P1.Page.XHold() else CurrPage.P1.Page.Hold();
            2:
                if Log.Ext() then CurrPage.P2.Page.XHold() else CurrPage.P2.Page.Hold();
            3:
                if Log.Ext() then CurrPage.P3.Page.XHold() else CurrPage.P3.Page.Hold();
            4:
                if Log.Ext() then CurrPage.P4.Page.XHold() else CurrPage.P4.Page.Hold();
        end;
    end;
}

page 93216 "PTL StdDialog Host"
{
    PageType = StandardDialog;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    HoldInPart();
                end;
            }
            part(P1; "PTL Part 1") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P3; "PTL Part 3") { ApplicationArea = All; Visible = false; }
        }
        area(FactBoxes)
        {
            part(P2; "PTL Part 2") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P4; "PTL Part 4") { ApplicationArea = All; Visible = false; }
        }
    }

    var
        GoText: Text;
        Vis: Boolean;
        En: Boolean;

    trigger OnInit()
    var
        Log: Codeunit "PTL Log";
    begin
        Vis := Log.Variant() <> 1;
        En := Log.Variant() <> 2;
    end;

    procedure HoldInPart()
    var
        Log: Codeunit "PTL Log";
    begin
        case Log.Slot() of
            1:
                if Log.Ext() then CurrPage.P1.Page.XHold() else CurrPage.P1.Page.Hold();
            2:
                if Log.Ext() then CurrPage.P2.Page.XHold() else CurrPage.P2.Page.Hold();
            3:
                if Log.Ext() then CurrPage.P3.Page.XHold() else CurrPage.P3.Page.Hold();
            4:
                if Log.Ext() then CurrPage.P4.Page.XHold() else CurrPage.P4.Page.Hold();
        end;
    end;
}

page 93217 "PTL Confirm Host"
{
    PageType = ConfirmationDialog;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    HoldInPart();
                end;
            }
            part(P1; "PTL Part 1") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P3; "PTL Part 3") { ApplicationArea = All; Visible = false; }
        }
        area(FactBoxes)
        {
            part(P2; "PTL Part 2") { ApplicationArea = All; Visible = Vis; Enabled = En; Editable = En; }
            part(P4; "PTL Part 4") { ApplicationArea = All; Visible = false; }
        }
    }

    var
        GoText: Text;
        Vis: Boolean;
        En: Boolean;

    trigger OnInit()
    var
        Log: Codeunit "PTL Log";
    begin
        Vis := Log.Variant() <> 1;
        En := Log.Variant() <> 2;
    end;

    procedure HoldInPart()
    var
        Log: Codeunit "PTL Log";
    begin
        case Log.Slot() of
            1:
                if Log.Ext() then CurrPage.P1.Page.XHold() else CurrPage.P1.Page.Hold();
            2:
                if Log.Ext() then CurrPage.P2.Page.XHold() else CurrPage.P2.Page.Hold();
            3:
                if Log.Ext() then CurrPage.P3.Page.XHold() else CurrPage.P3.Page.Hold();
            4:
                if Log.Ext() then CurrPage.P4.Page.XHold() else CurrPage.P4.Page.Hold();
        end;
    end;
}
