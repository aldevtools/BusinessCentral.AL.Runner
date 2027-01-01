enum 50100 "RXN Cat"
{
    Extensible = true;

    value(0; Zero) { Caption = 'Zero cap'; }
    value(1; One) { Caption = 'enum-one'; }
    value(2; NoCap) { }
    value(3; Empty) { Caption = ''; }
}

table 50100 "RXN Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Cat; Enum "RXN Cat") { }
        field(3; Kind; Option)
        {
            OptionMembers = Alpha,Beta;
            OptionCaption = 'alpha-cap,enum-beta';
        }
        field(4; Blank; Enum "RXN Cat") { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// Every column the change reaches. A run of this report is a flagged pass.
report 50100 "RXN Rpt"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RXN Row")
        {
            column(VarEnum; GEnum) { }
            column(OwnEmpty; Blank) { }
            column(OwnEmptyQual; Row.Blank) { }
            column(VarEmpty; GEmpty) { }

            dataitem(Child; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(ParEnum; Row.Cat) { }
            }

            trigger OnAfterGetRecord()
            begin
                GEnum := Cat;
                GEmpty := Blank;
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Ctl; Ctl) { ApplicationArea = All; }
            }
        }
    }

    var
        Ctl: Integer;
        GEnum: Enum "RXN Cat";
        GEmpty: Enum "RXN Cat";
}

// Only columns that keep main's text. A run of this report is a clean pass.
report 50102 "RXN Plain"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RXN Row")
        {
            column(NoCapVar; GNoCap) { }
            column(OwnEnum; Cat) { }
            column(VarOpt; GOpt) { }
            column(OwnOpt; Kind) { }

            trigger OnAfterGetRecord()
            begin
                GNoCap := GNoCap::NoCap;
                GOpt := Kind;
            end;
        }
    }

    var
        GNoCap: Enum "RXN Cat";
        GOpt: Option Alpha,Beta;
}

reportextension 50101 "RXN Plain Ext" extends "RXN Plain"
{
    dataset
    {
        add(Row)
        {
            column(ExtVar; ExtEnum) { }
            column(ExtEmpty; Blank) { }
        }
        modify(Row)
        {
            trigger OnAfterAfterGetRecord()
            begin
                ExtEnum := ExtEnum::One;
            end;
        }
    }

    var
        ExtEnum: Enum "RXN Cat";
}

codeunit 50100 "RXN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        DataPath: Text;

    local procedure Seed()
    var
        Row: Record "RXN Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Cat := "RXN Cat"::One;
        Row.Kind := 1;
        Row.Blank := "RXN Cat"::Empty;
        Row.Insert();
    end;

    local procedure Check(Name: Text; Expected: Text)
    begin
        CheckReport(Report::"RXN Rpt", Name, Expected);
    end;

    local procedure CheckPlain(Name: Text; Expected: Text)
    begin
        CheckReport(Report::"RXN Plain", Name, Expected);
    end;

    local procedure CheckReport(ReportId: Integer; Name: Text; Expected: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        Line: Text;
        Head: Text;
    begin
        Seed();
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutStr);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        Head := '<Column name="' + Name + '">';
        while not InStr.EOS() do begin
            InStr.ReadText(Line);
            Line := Line.Trim();
            if Line.StartsWith(Head) then begin
                if Line <> Head + Expected + '</Column>' then
                    Error('%1: %2', Name, Line);
                exit;
            end;
        end;
        Error('%1: no column', Name);
    end;

    [Test]
    procedure EnumVariable()
    begin
        Check('VarEnum', 'One');
    end;

    [Test]
    procedure ParentFieldInChild()
    begin
        Check('ParEnum', 'One');
    end;

    [Test]
    procedure OwnFieldEmptyCaptionWritesNothing()
    begin
        Check('OwnEmpty', '');
        Check('OwnEmptyQual', '');
    end;

    [Test]
    procedure VariableEmptyCaptionWritesTheName()
    begin
        Check('VarEmpty', 'Empty');
    end;

    [Test]
    procedure MemberWithoutCaptionIsNotMarked()
    begin
        CheckPlain('NoCapVar', 'NoCap');
    end;

    [Test]
    procedure OwnFieldKeepsCaption()
    begin
        CheckPlain('OwnEnum', 'enum-one');
    end;

    [Test]
    procedure OptionVariable()
    begin
        CheckPlain('VarOpt', 'Beta');
    end;

    [Test]
    procedure OwnOptionField()
    begin
        CheckPlain('OwnOpt', 'enum-beta');
    end;

    [Test]
    procedure ReportExtensionColumnKeepsMain()
    begin
        CheckPlain('ExtVar', 'enum-one');
    end;

    [Test]
    procedure ReportExtensionEmptyCaptionKeepsMain()
    begin
        CheckPlain('ExtEmpty', '3');
    end;

    [Test]
    [HandlerFunctions('RptHandler')]
    procedure RequestPageDataFileKeepsMain()
    var
        DataFile: File;
        InStr: InStream;
        Line: Text;
    begin
        Seed();
        Commit();
        DataPath := TemporaryPath() + 'rxn-data.xml';
        Report.Run(Report::"RXN Rpt");
        DataFile.Open(DataPath);
        DataFile.CreateInStream(InStr);
        while not InStr.EOS() do begin
            InStr.ReadText(Line);
            if Line.Contains('VarEnum') and Line.Contains('>enum-one<') then
                exit;
        end;
        Error('no VarEnum with the caption');
    end;

    [RequestPageHandler]
    procedure RptHandler(var RP: TestRequestPage "RXN Rpt")
    begin
        RP.SaveAsXml(TemporaryPath() + 'rxn-params.xml', DataPath);
    end;
}
