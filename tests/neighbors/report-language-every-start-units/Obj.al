// Names as in the measured app of corpus PR 3103: the translation units are hashed from them.
table 50100 "N Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(4; Rx; Integer) { Caption = 'RxCap'; }
        field(5; N0; Integer) { Caption = 'N0Cap'; }
        field(6; U1; Integer) { Caption = 'U1Cap'; }
        field(9; D1; Integer) { Caption = 'D1Cap'; }
    }
}

table 50101 "M Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

report 50110 "N Txt"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;
    Caption = 'TxtCap';

    dataset
    {
        dataitem(R; "N Row")
        {
            column(N0; N0) { IncludeCaption = true; }
            column(U1; U1) { IncludeCaption = true; }
            column(D1; D1) { IncludeCaption = true; }
            column(Oid; CurrReport.ObjectId(true)) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r8';
        }
    }
    labels
    {
        LblU1 = 'U1Lbl';
        LblD1 = 'D1Lbl';
    }

    trigger OnInitReport()
    begin
        if Log.Init() <> 0 then
            CurrReport.Language := Log.Init();
    end;

    trigger OnPreReport()
    begin
        if Log.Pre() <> 0 then
            CurrReport.Language := Log.Pre();
    end;

    var
        Log: Codeunit "N Log";
}

report 50114 "N ExtPl"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;

    dataset
    {
        dataitem(R; "N Row")
        {
            column(Id; Id) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r8';
        }
    }
}

reportextension 50114 "N ExtPl Ext" extends "N ExtPl"
{
    dataset
    {
        add(R)
        {
            column(Rx; Rx) { IncludeCaption = true; }
        }
    }

    trigger OnPreReport()
    begin
        if ExtLog.Pre() <> 0 then
            CurrReport.Language := ExtLog.Pre();
    end;

    var
        ExtLog: Codeunit "N Log";
}

codeunit 50100 "N Log"
{
    SingleInstance = true;

    var
        VInit: Integer;
        VPre: Integer;

    procedure Reset(I: Integer; P: Integer)
    begin
        VInit := I;
        VPre := P;
    end;

    procedure Init(): Integer
    begin
        exit(VInit);
    end;

    procedure Pre(): Integer
    begin
        exit(VPre);
    end;
}

codeunit 50102 "N Run"
{
    var
        Log: Codeunit "N Log";

    local procedure Read(var Blob: Record "M Blob") R: Text
    var
        I: InStream;
        Line: Text;
    begin
        Blob.Data.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS() do begin
            I.ReadText(Line);
            R += DelChr(Line, '<>', ' ');
        end;
    end;

    local procedure Seed()
    var
        Row: Record "N Row";
    begin
        Row.Id := 1;
        if Row.Insert() then;
        Commit();
    end;

    // Rep: 1 N Txt, 5 N ExtPl. Init/Pre: what the triggers assign. V: the variable before SaveAs.
    procedure Go(Rep: Integer; Init: Integer; Pre: Integer; V: Integer; Session: Integer; Region: Text; Static: Boolean): Text
    var
        R1: Report "N Txt";
        R5: Report "N ExtPl";
        Blob: Record "M Blob";
        O: OutStream;
        Ok: Boolean;
    begin
        Seed();
        GlobalLanguage(Session);
        Log.Reset(Init, Pre);
        Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
        if Rep = 5 then
            Ok := R5.SaveAs('', ReportFormat::Xml, O)
        else
            if Static then
                Ok := Report.SaveAs(Report::"N Txt", '', ReportFormat::Xml, O)
            else begin
                if V <> 0 then
                    R1.Language := V;
                if Region <> '' then
                    R1.FormatRegion := Region;
                Ok := R1.SaveAs('', ReportFormat::Xml, O);
            end;
        GlobalLanguage(1033);
        if not Ok then
            Error('not saved: %1', GetLastErrorText());
        exit(Read(Blob));
    end;

    // ObjectId(true) of the variable outside the run, before and after its SaveAs.
    procedure Outside(V: Integer; Session: Integer; Expected: Text)
    var
        R1: Report "N Txt";
        Blob: Record "M Blob";
        O: OutStream;
        Got: Text;
    begin
        Seed();
        GlobalLanguage(Session);
        Log.Reset(0, 0);
        if V <> 0 then
            R1.Language := V;
        Got := R1.ObjectId(true);
        if Session <> 1036 then begin
            Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
            R1.SaveAs('', ReportFormat::Xml, O);
            Got += '|' + R1.ObjectId(true);
        end;
        GlobalLanguage(1033);
        if Got <> Expected then
            Error('want %1, got %2', Expected, Got);
    end;

    // One entry of the Labels block.
    procedure Has(Xml: Text; Name: Text; Value: Text)
    var
        Open: Text;
        P: Integer;
    begin
        Open := '<Label name="' + Name + '">';
        if StrPos(Xml, Open + Value + '</Label>') = 0 then begin
            P := StrPos(Xml, Open);
            if P = 0 then
                Error('%1: missing', Name);
            Error('%1: want %2, got %3', Name, Value, CopyStr(Xml, P, 60));
        end;
    end;

    // The texts of N Txt in German: the de-DE unit, else the en-US unit, else the source; the report has an en-US unit only.
    procedure German(Xml: Text)
    begin
        Has(Xml, 'N0Caption', 'N0Cap');
        Has(Xml, 'U1Caption', 'U1Cap-US');
        Has(Xml, 'D1Caption', 'D1Cap-DE');
        Has(Xml, 'LblU1', 'U1Lbl-US');
        Has(Xml, 'LblD1', 'D1Lbl-DE');
        Caption(Xml);
    end;

    procedure English(Xml: Text)
    begin
        Has(Xml, 'U1Caption', 'U1Cap-US');
        Has(Xml, 'LblU1', 'U1Lbl-US');
        Caption(Xml);
    end;

    // The header writes the report caption from BC 29 on only.
    local procedure Caption(Xml: Text)
    begin
        if StrPos(Xml, 'Report TxtCap-US') = 0 then
            Error('ObjectId: not TxtCap-US');
        if StrPos(Xml, '<ReportCaption>') > 0 then
            if StrPos(Xml, '<ReportCaption>TxtCap-US</ReportCaption>') = 0 then
                Error('ReportCaption: not TxtCap-US');
    end;
}
