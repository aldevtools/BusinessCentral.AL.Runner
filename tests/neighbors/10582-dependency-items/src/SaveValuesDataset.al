// The page's Save as XML stores values and filter of a report with a dataset and an extension; SaveAs then starts from them, a
// static SaveAs from the first values. Cells of corpus "RPT SVX Dataset Tests" (PR 2736).
enum 50883 "SVS Dataset Enum"
{
    Extensible = false;
    value(0; First) { }
    value(1; Second) { }
}

codeunit 50883 "SVS Dataset Log"
{
    SingleInstance = true;
    var
        Events: Text;

    procedure Add(Entry: Text)
    begin
        Events += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Events;
        Events := '';
    end;
}

report 50883 "SVS Dataset"
{
    DefaultLayout = RDLC;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number);
            RequestFilterFields = Number;
            column(RowNo; Number) { }
            trigger OnPreDataItem()
            begin
                Log.Add('filter ' + GetFilter(Number));
                if GetFilter(Number) = '' then
                    SetRange(Number, 1, 5);
            end;
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(OwnBoo; OwnBoo) { ApplicationArea = All; }
                field(OwnTxt; OwnTxt) { ApplicationArea = All; }
                field(OwnCod; OwnCod) { ApplicationArea = All; }
                field(OwnInt; OwnInt) { ApplicationArea = All; }
                field(OwnDec; OwnDec) { ApplicationArea = All; }
                field(OwnDat; OwnDat) { ApplicationArea = All; }
                field(OwnDtm; OwnDtm) { ApplicationArea = All; }
                field(OwnOpt; OwnOpt) { ApplicationArea = All; }
                field(OwnEnu; OwnEnu) { ApplicationArea = All; }
                field(OwnGui; OwnGui) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('own ' + Format(OwnBoo, 0, 9) + '|' + Format(OwnTxt, 0, 9) + '|' + Format(OwnCod, 0, 9) + '|' + Format(OwnInt, 0, 9) + '|' + Format(OwnDec, 0, 9) + '|' + Format(OwnDat, 0, 9) + '|' + Format(OwnDtm, 0, 9) + '|' + Format(OwnOpt, 0, 9) + '|' + Format(OwnEnu, 0, 9) + '|' + Format(OwnGui, 0, 9));
    end;

    var
        Log: Codeunit "SVS Dataset Log";
        OwnBoo: Boolean;
        OwnTxt: Text[30];
        OwnCod: Code[20];
        OwnInt: Integer;
        OwnDec: Decimal;
        OwnDat: Date;
        OwnDtm: DateTime;
        OwnOpt: Option A,B,C;
        OwnEnu: Enum "SVS Dataset Enum";
        OwnGui: Guid;
}

reportextension 50883 "SVS Dataset Ext" extends "SVS Dataset"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(ExtBoo; ExtBoo) { ApplicationArea = All; }
                field(ExtTxt; ExtTxt) { ApplicationArea = All; }
                field(ExtCod; ExtCod) { ApplicationArea = All; }
                field(ExtInt; ExtInt) { ApplicationArea = All; }
                field(ExtDec; ExtDec) { ApplicationArea = All; }
                field(ExtDat; ExtDat) { ApplicationArea = All; }
                field(ExtDtm; ExtDtm) { ApplicationArea = All; }
                field(ExtOpt; ExtOpt) { ApplicationArea = All; }
                field(ExtEnu; ExtEnu) { ApplicationArea = All; }
                field(ExtGui; ExtGui) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    var
        Log: Codeunit "SVS Dataset Log";
    begin
        Log.Add('ext ' + Format(ExtBoo, 0, 9) + '|' + Format(ExtTxt, 0, 9) + '|' + Format(ExtCod, 0, 9) + '|' + Format(ExtInt, 0, 9) + '|' + Format(ExtDec, 0, 9) + '|' + Format(ExtDat, 0, 9) + '|' + Format(ExtDtm, 0, 9) + '|' + Format(ExtOpt, 0, 9) + '|' + Format(ExtEnu, 0, 9) + '|' + Format(ExtGui, 0, 9));
    end;

    var
        ExtBoo: Boolean;
        ExtTxt: Text[30];
        ExtCod: Code[20];
        ExtInt: Integer;
        ExtDec: Decimal;
        ExtDat: Date;
        ExtDtm: DateTime;
        ExtOpt: Option A,B,C;
        ExtEnu: Enum "SVS Dataset Enum";
        ExtGui: Guid;
}

codeunit 50884 "SVS Dataset Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SVS Dataset Log";

    local procedure Store()
    begin
        Commit();
        Report.RunModal(Report::"SVS Dataset");
        Commit();
        Log.Take();
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "SVS Dataset")
    begin
        RP.Row.SetFilter(Number, '2..3');
        RP.OwnBoo.SetValue(true);
        RP.OwnTxt.SetValue('stored');
        RP.OwnCod.SetValue('CODE');
        RP.OwnInt.SetValue(7);
        RP.OwnDec.SetValue(2.5);
        RP.OwnDat.SetValue(DMY2Date(17, 3, 2031));
        RP.OwnDtm.SetValue(CreateDateTime(DMY2Date(17, 3, 2031), 101112T));
        RP.OwnOpt.SetValue(2);
        RP.OwnEnu.SetValue(Enum::"SVS Dataset Enum"::Second);
        RP.OwnGui.SetValue('{11111111-2222-3333-4444-555555555555}');
        RP.ExtBoo.SetValue(true);
        RP.ExtTxt.SetValue('stored');
        RP.ExtCod.SetValue('CODE');
        RP.ExtInt.SetValue(7);
        RP.ExtDec.SetValue(2.5);
        RP.ExtDat.SetValue(DMY2Date(17, 3, 2031));
        RP.ExtDtm.SetValue(CreateDateTime(DMY2Date(17, 3, 2031), 101112T));
        RP.ExtOpt.SetValue(2);
        RP.ExtEnu.SetValue(Enum::"SVS Dataset Enum"::Second);
        RP.ExtGui.SetValue('{11111111-2222-3333-4444-555555555555}');
        RP.SaveAsXml('svxp.xml', 'svxd.xml');
    end;

    local procedure Show(var Sink: Record "SVX Row"; Saved: Boolean; ExpectedLog: Text; ExpectedRows: Text)
    var
        Input: InStream;
        Line: Text;
        Xml: Text;
        Rows: Text;
        Mark: Text;
        At: Integer;
        Logged: Text;
    begin
        Logged := Log.Take();
        if Saved then begin
            Sink.Data.CreateInStream(Input, TextEncoding::UTF8);
            while not Input.EOS() do begin
                Input.ReadText(Line);
                Xml += Line;
            end;
            Mark := 'name="RowNo"';
            At := Xml.IndexOf(Mark);
            while At > 0 do begin
                Xml := CopyStr(Xml, At + StrLen(Mark));
                At := Xml.IndexOf('>');
                Xml := CopyStr(Xml, At + 1);
                At := Xml.IndexOf('<');
                Rows += CopyStr(Xml, 1, At - 1) + ',';
                At := Xml.IndexOf(Mark);
            end;
        end;
        if (not Saved) or (Logged <> ExpectedLog) or (Rows <> ExpectedRows) then
            Error('saved %1, log "%2", rows "%3"', Saved, Logged, Rows);
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure SaveAs_FreshVariable()
    var
        Rep: Report "SVS Dataset";
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store();
        Sink.Data.CreateOutStream(Output, TextEncoding::UTF8);
        Show(Sink, Rep.SaveAs('', ReportFormat::Xml, Output), 'own true|stored|CODE|7|2.5|2031-03-17|2031-03-17T10:11:00Z|2|1|{11111111-2222-3333-4444-555555555555};ext true|stored|CODE|7|2.5|2031-03-17|2031-03-17T10:11:00Z|2|1|{11111111-2222-3333-4444-555555555555};filter 2..3;', '2,3,');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure SaveAs_AfterSetTableView()
    var
        Rep: Report "SVS Dataset";
        Row: Record Integer;
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store();
        Row.SetRange(Number, 4, 5);
        Rep.SetTableView(Row);
        Sink.Data.CreateOutStream(Output, TextEncoding::UTF8);
        Show(Sink, Rep.SaveAs('', ReportFormat::Xml, Output), 'own true|stored|CODE|7|2.5|2031-03-17|2031-03-17T10:11:00Z|2|1|{11111111-2222-3333-4444-555555555555};ext true|stored|CODE|7|2.5|2031-03-17|2031-03-17T10:11:00Z|2|1|{11111111-2222-3333-4444-555555555555};filter 4..5;', '4,5,');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure SaveAs_AfterSetTableViewUnfiltered()
    var
        Rep: Report "SVS Dataset";
        Row: Record Integer;
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store();
        Rep.SetTableView(Row);
        Sink.Data.CreateOutStream(Output, TextEncoding::UTF8);
        Show(Sink, Rep.SaveAs('', ReportFormat::Xml, Output), 'own true|stored|CODE|7|2.5|2031-03-17|2031-03-17T10:11:00Z|2|1|{11111111-2222-3333-4444-555555555555};ext true|stored|CODE|7|2.5|2031-03-17|2031-03-17T10:11:00Z|2|1|{11111111-2222-3333-4444-555555555555};filter ;', '1,2,3,4,5,');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure StaticSaveAs()
    var
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store();
        Sink.Data.CreateOutStream(Output, TextEncoding::UTF8);
        Show(Sink, Report.SaveAs(Report::"SVS Dataset", '', ReportFormat::Xml, Output), 'own false|||0|0|||0|0|{00000000-0000-0000-0000-000000000000};ext false|||0|0|||0|0|{00000000-0000-0000-0000-000000000000};filter ;', '1,2,3,4,5,');
    end;
}
