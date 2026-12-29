// A CardPart on every host page type, once in the content area ("NB3 Card Part") and once in the FactBoxes area
// ("NB3 Fact Part"). Cells: Shared.al InFactBox; tests: CardPartTests.al.
page 79020 "NB3 Fact Part"
{
    PageType = CardPart;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Sub: Codeunit "NB3 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 Log";
    begin
        if Log.FactBoxOpenBinds(false) then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "NB3 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

pageextension 79020 "NB3 Fact Part Ext" extends "NB3 Fact Part"
{
    var
        XSub: Codeunit "NB3 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 Log";
    begin
        if Log.FactBoxOpenBinds(true) then
            XHold();
    end;

    procedure XHold()
    var
        Log: Codeunit "NB3 Log";
    begin
        XSub.SetCell(Log.CurrCell());
        BindSubscription(XSub);
    end;
}

page 79021 "NB3 CP Card"
{
    PageType = Card;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 Fact Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    var
        Log: Codeunit "NB3 Log";
    begin
        case true of
            Log.InFactBox() and Log.PartExt():
                CurrPage.Facts.Page.XHold();
            Log.InFactBox():
                CurrPage.Facts.Page.Hold();
            Log.PartExt():
                CurrPage.Lines.Page.XHold();
            else
                CurrPage.Lines.Page.Hold();
        end;
    end;
}

page 79022 "NB3 CP List"
{
    PageType = List;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 Fact Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    var
        Log: Codeunit "NB3 Log";
    begin
        case true of
            Log.InFactBox() and Log.PartExt():
                CurrPage.Facts.Page.XHold();
            Log.InFactBox():
                CurrPage.Facts.Page.Hold();
            Log.PartExt():
                CurrPage.Lines.Page.XHold();
            else
                CurrPage.Lines.Page.Hold();
        end;
    end;
}

page 79023 "NB3 CP Document"
{
    PageType = Document;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 Fact Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    var
        Log: Codeunit "NB3 Log";
    begin
        case true of
            Log.InFactBox() and Log.PartExt():
                CurrPage.Facts.Page.XHold();
            Log.InFactBox():
                CurrPage.Facts.Page.Hold();
            Log.PartExt():
                CurrPage.Lines.Page.XHold();
            else
                CurrPage.Lines.Page.Hold();
        end;
    end;
}

page 79024 "NB3 CP ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 Fact Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    var
        Log: Codeunit "NB3 Log";
    begin
        case true of
            Log.InFactBox() and Log.PartExt():
                CurrPage.Facts.Page.XHold();
            Log.InFactBox():
                CurrPage.Facts.Page.Hold();
            Log.PartExt():
                CurrPage.Lines.Page.XHold();
            else
                CurrPage.Lines.Page.Hold();
        end;
    end;
}

page 79025 "NB3 CP Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 Fact Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    var
        Log: Codeunit "NB3 Log";
    begin
        case true of
            Log.InFactBox() and Log.PartExt():
                CurrPage.Facts.Page.XHold();
            Log.InFactBox():
                CurrPage.Facts.Page.Hold();
            Log.PartExt():
                CurrPage.Lines.Page.XHold();
            else
                CurrPage.Lines.Page.Hold();
        end;
    end;
}

page 79026 "NB3 CP NavigatePage"
{
    PageType = NavigatePage;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 Fact Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    var
        Log: Codeunit "NB3 Log";
    begin
        case true of
            Log.InFactBox() and Log.PartExt():
                CurrPage.Facts.Page.XHold();
            Log.InFactBox():
                CurrPage.Facts.Page.Hold();
            Log.PartExt():
                CurrPage.Lines.Page.XHold();
            else
                CurrPage.Lines.Page.Hold();
        end;
    end;
}

page 79027 "NB3 CP StandardDialog"
{
    PageType = StandardDialog;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 Fact Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    var
        Log: Codeunit "NB3 Log";
    begin
        case true of
            Log.InFactBox() and Log.PartExt():
                CurrPage.Facts.Page.XHold();
            Log.InFactBox():
                CurrPage.Facts.Page.Hold();
            Log.PartExt():
                CurrPage.Lines.Page.XHold();
            else
                CurrPage.Lines.Page.Hold();
        end;
    end;
}

page 79028 "NB3 CP ConfirmationDialog"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 Fact Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    var
        Log: Codeunit "NB3 Log";
    begin
        case true of
            Log.InFactBox() and Log.PartExt():
                CurrPage.Facts.Page.XHold();
            Log.InFactBox():
                CurrPage.Facts.Page.Hold();
            Log.PartExt():
                CurrPage.Lines.Page.XHold();
            else
                CurrPage.Lines.Page.Hold();
        end;
    end;
}
