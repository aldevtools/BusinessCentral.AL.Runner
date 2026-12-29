// One part for every host page type of the part matrix (cells: Shared.al PartMode).
page 79000 "NB3 Part"
{
    PageType = ListPart;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "NB3 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 Log";
    begin
        if Log.PartOpenBinds(false) then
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

pageextension 79000 "NB3 Part Ext" extends "NB3 Part"
{
    var
        XSub: Codeunit "NB3 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 Log";
    begin
        if Log.PartOpenBinds(true) then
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
