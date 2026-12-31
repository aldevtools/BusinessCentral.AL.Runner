table 50100 "M Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Plain; Integer) { Caption = 'PlainCap'; }
        field(3; NoCap; Integer) { }
        field(4; Ml; Integer) { CaptionML = ENU = 'MlEn', DEU = 'MlDe'; }
        field(5; MlNo; Integer) { CaptionML = ENU = 'MlNoEn'; }
        field(6; Modi; Integer) { Caption = 'ModBase'; }
        field(7; Cc; Integer)
        {
            Caption = 'CcCap';
            CaptionClass = '987,x';
        }
        field(8; Rx; Integer) { Caption = 'RxCap'; }
        field(9; OnlyDE; Integer) { Caption = 'OnlyDECap'; }
        field(10; OnlyAT; Integer) { Caption = 'OnlyATCap'; }
        field(11; Two; Integer) { Caption = 'TwoCap'; }
        field(12; Second; Integer) { Caption = 'SecondCap'; }
        field(13; NoUnit; Integer) { Caption = 'NoUnitCap'; }
    }
}

tableextension 50101 "M Row Ext" extends "M Row"
{
    fields
    {
        field(50100; InExt; Integer) { Caption = 'InExtCap'; }
        modify(Modi) { Caption = 'ModNew'; }
    }
}

report 50110 "M Rep"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;
    Caption = 'RepCap';

    dataset
    {
        dataitem(R; "M Row")
        {
            column(Plain; Plain) { IncludeCaption = true; }
            column(NoCap; NoCap) { IncludeCaption = true; }
            column(Ml; Ml) { IncludeCaption = true; }
            column(MlNo; MlNo) { IncludeCaption = true; }
            column(Modi; Modi) { IncludeCaption = true; }
            column(OnlyDE; OnlyDE) { IncludeCaption = true; }
            column(OnlyAT; OnlyAT) { IncludeCaption = true; }
            column(Two; Two) { IncludeCaption = true; }
            column(Second; Second) { IncludeCaption = true; }
            column(NoUnit; NoUnit) { IncludeCaption = true; }
            column(InExt; InExt) { IncludeCaption = true; }
            column(Oid; CurrReport.ObjectId(true)) { }
            column(Lg; CurrReport.Language) { }
            column(GLg; GlobalLanguage()) { }
            column(Fc; FieldCaption(Plain)) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r7';
        }
    }
    labels
    {
        LblA = 'Alpha';
        LblSib = 'Sib';
        LblNone = 'NoneLbl';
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
        Log: Codeunit "M Log";
}

reportextension 50103 "M Rep Ext" extends "M Rep"
{
    dataset
    {
        add(R)
        {
            column(Rx; Rx) { IncludeCaption = true; }
        }
    }
    labels
    {
        LblExt = 'ExtLbl';
    }
}

report 50111 "M Rep F"
{
    UseRequestPage = false;
    FormatRegion = 'de-CH';
    DefaultRenderingLayout = Cus;

    dataset
    {
        dataitem(R; "M Row")
        {
            column(Plain; Plain) { IncludeCaption = true; }
            column(Lg; CurrReport.Language) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r7';
        }
    }
    labels
    {
        LblA = 'Alpha';
    }

    trigger OnInitReport()
    begin
        if Log.Init() <> 0 then
            CurrReport.Language := Log.Init();
    end;

    var
        Log: Codeunit "M Log";
}

report 50112 "M Outer"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;

    dataset
    {
        dataitem(R; "M Row")
        {
            column(Plain; Plain) { IncludeCaption = true; }
            column(Lg; CurrReport.Language) { }
            column(GLg; GlobalLanguage()) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r7';
        }
    }
    labels
    {
        LblA = 'Alpha';
    }

    trigger OnInitReport()
    begin
        if Log.OuterInit() <> 0 then
            CurrReport.Language := Log.OuterInit();
    end;

    trigger OnPreReport()
    begin
        if Log.OuterPre() <> 0 then
            CurrReport.Language := Log.OuterPre();
        Run.Inner();
        Log.Add('after Lg=' + Format(CurrReport.Language) + ' GLg=' + Format(GlobalLanguage()));
    end;

    var
        Log: Codeunit "M Log";
        Run: Codeunit "M Run";
}

codeunit 50100 "M Log"
{
    SingleInstance = true;

    var
        S: Text;
        VInit: Integer;
        VPre: Integer;
        VOInit: Integer;
        VOPre: Integer;

    procedure Reset(I: Integer; P: Integer; OI: Integer; OP: Integer)
    begin
        S := '';
        VInit := I;
        VPre := P;
        VOInit := OI;
        VOPre := OP;
    end;

    procedure Init(): Integer
    begin
        exit(VInit);
    end;

    procedure Pre(): Integer
    begin
        exit(VPre);
    end;

    procedure OuterInit(): Integer
    begin
        exit(VOInit);
    end;

    procedure OuterPre(): Integer
    begin
        exit(VOPre);
    end;

    procedure Add(Part: Text)
    begin
        S += Part + '#';
    end;

    procedure Get(): Text
    begin
        exit(S);
    end;
}

codeunit 50102 "M Run"
{
    var
        Log: Codeunit "M Log";

    local procedure Cut(var R: Text; FromTag: Text; ToTag: Text): Text
    var
        P: Integer;
        Q: Integer;
    begin
        P := StrPos(R, FromTag);
        Q := StrPos(R, ToTag);
        if (P = 0) or (Q < P) then
            exit('');
        exit(CopyStr(R, P, Q - P));
    end;

    local procedure Short(var InS: InStream): Text
    var
        Line: Text;
        R: Text;
        Head: Text;
        Items: Text;
        P: Integer;
    begin
        while not InS.EOS() do begin
            InS.ReadText(Line);
            R += DelChr(Line, '<>', ' ');
        end;
        Head := Cut(R, '<ReportDataSet ', '<BCReportInformation');
        Items := Cut(R, '<Columns>', '</Columns>');
        exit(Head + Cut(R, '<Language>', '<DateTimeValues') + Cut(R, '<Labels', '<DataItems') + Items);
    end;

    local procedure Seed()
    var
        Row: Record "M Row";
    begin
        Row.Id := 1;
        if Row.Insert() then;
        Commit();
    end;

    // Init/Pre: language OnInitReport/OnPreReport assigns. V: the variable before SaveAs. Form X or P.
    procedure Go(Init: Integer; Pre: Integer; V: Integer; Session: Integer; VarRegion: Boolean; Kind: Code[2]; Form: Code[1])
    var
        M: Report "M Rep";
        MF: Report "M Rep F";
        Blob: Record "M Blob";
        O: OutStream;
        I: InStream;
        Ok: Boolean;
    begin
        Seed();
        GlobalLanguage(Session);
        Log.Reset(Init, Pre, 0, 0);
        Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
        if Kind = 'F' then begin
            if V <> 0 then
                MF.Language := V;
            Ok := MF.SaveAs('', ReportFormat::Xml, O);
        end else begin
            if V <> 0 then
                M.Language := V;
            if VarRegion then
                M.FormatRegion := 'de-CH';
            if Form = 'P' then
                Ok := M.SaveAs('', ReportFormat::Pdf, O)
            else
                Ok := M.SaveAs('', ReportFormat::Xml, O);
        end;
        if not Ok then
            Log.Add('E=' + CopyStr(GetLastErrorText(), 1, 150))
        else
            if Form = 'X' then begin
                Blob.Data.CreateInStream(I, TextEncoding::UTF8);
                Log.Add('XML ' + Short(I));
            end;
        GlobalLanguage(1033);
    end;

    procedure Inner()
    var
        M: Report "M Rep";
        Blob: Record "M Blob";
        O: OutStream;
        I: InStream;
    begin
        Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
        if M.SaveAs('', ReportFormat::Xml, O) then begin
            Blob.Data.CreateInStream(I, TextEncoding::UTF8);
            Log.Add('INNER ' + Short(I));
        end else
            Log.Add('E=' + CopyStr(GetLastErrorText(), 1, 150));
    end;

    procedure Nest(OI: Integer; OP: Integer; Inner: Integer; Session: Integer)
    var
        Rep: Report "M Outer";
        Blob: Record "M Blob";
        O: OutStream;
        I: InStream;
    begin
        Seed();
        GlobalLanguage(Session);
        Log.Reset(Inner, 0, OI, OP);
        Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
        if Rep.SaveAs('', ReportFormat::Xml, O) then begin
            Blob.Data.CreateInStream(I, TextEncoding::UTF8);
            Log.Add('OUTER ' + Short(I));
        end else
            Log.Add('E=' + CopyStr(GetLastErrorText(), 1, 150));
        GlobalLanguage(1033);
    end;
}
