// Review round 1 of the xRec chains (al-runner issue 6924): chain A of corpus PR 1837 (WxcXaObjects.al:73-138, mode varchg) in an
// app the test app does not declare: the test app declares only the middle app, which declares this one. In the probe the test
// app declares XApp A itself (tests/al-language/app.json:22-27).
codeunit 54990 "NWI Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        CurMode: Text;

    procedure SetMode(NewMode: Text)
    begin
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Reset()
    begin
        Clear(Lines);
        CurMode := '';
    end;
}

codeunit 54991 "NWI SL Reader"
{
    procedure ReadSalesLine(xSalesLine: Record "Sales Line")
    var
        Log: Codeunit "NWI Log";
    begin
        Log.Add('C x=' + Format(xSalesLine.Quantity) + '|' + xSalesLine."Description 2");
    end;
}

tableextension 54992 "NWI SL Ext" extends "Sales Line"
{
    trigger OnInsert()
    begin
        ChainNwi();
    end;

    local procedure ChainNwi()
    var
        Log: Codeunit "NWI Log";
    begin
        if Log.Mode() = '' then
            exit;
        HandleSalesLineNwi(xRec);
        Log.Add('T2 x=' + Format(xRec.Quantity) + '|' + xRec."Description 2");
    end;

    procedure HandleSalesLineNwi(var xSalesLine: Record "Sales Line")
    var
        Reader: Codeunit "NWI SL Reader";
    begin
        xSalesLine."Description 2" := 'P';
        xSalesLine.Quantity := 98;
        Reader.ReadSalesLine(xSalesLine);
    end;
}
