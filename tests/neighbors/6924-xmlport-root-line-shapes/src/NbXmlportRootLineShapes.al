// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-minoccurs-property
// Scope: in-scope
// local object: neighbors of the al-runner issue 6924 change that serves the shapes of corpus PR 2076 (XpRootLineShapes.al, ROZM_*): the
//   export of a root table element with MaxOccurs = Once and MinOccurs = Zero that has a linked line table element below it, in the
//   declarations, triggers and assignments that PR measures. The asserted texts are copied from its Expect lines (BC 27, 28 and 29 agree).
//   The codeunits "NB RL Observer" and "NB RL Temp Blob" stand in for the corpus fixtures Probe Observer and Temp Blob.
// Fixtures used: tables 88400-88402, xmlports 88420-88446, 88450 and 88460-88466, helper codeunits 88400-88401, test codeunits 88410-88412.
// BC versions: 27, 28, 29

table 88400 "NB RL Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 88401 "NB RL Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Head No.", "Line No.") { Clustered = true; }
    }
}

table 88402 "NB RL Blob"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

codeunit 88400 "NB RL Temp Blob"
{
    var
        Buf: Record "NB RL Blob" temporary;

    procedure CreateOutStream(var OutS: OutStream)
    begin
        Buf.Reset();
        Buf.DeleteAll();
        Buf.Code := 'X';
        Buf.Insert();
        Buf.Data.CreateOutStream(OutS);
    end;

    procedure CreateInStream(var InS: InStream; Encoding: TextEncoding)
    begin
        Buf.Get('X');
        Buf.CalcFields(Data);
        Buf.Data.CreateInStream(InS, Encoding);
    end;
}

codeunit 88401 "NB RL Observer"
{
    var
        Names: List of [Text];
        Values: List of [Text];
        WantNames: List of [Text];
        WantValues: List of [Text];

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    begin
        Names.Add(ObservedName);
        Values.Add(ObservedValue);
    end;

    procedure ObserveError(ObservedName: Text)
    begin
        Observe(ObservedName, GetLastErrorText());
        ClearLastError();
    end;

    procedure Expect(ExpectedName: Text; ExpectedValue: Text)
    begin
        WantNames.Add(ExpectedName);
        WantValues.Add(ExpectedValue);
    end;

    procedure Verify()
    var
        Index: Integer;
        Got: Text;
        Want: Text;
        Count: Integer;
    begin
        Count := Names.Count();
        if Count <> WantNames.Count() then begin
            Got := Format(Count);
            Want := Format(WantNames.Count());
            Reset();
            Error('%1 observations, %2 expected', Got, Want);
        end;
        for Index := 1 to WantNames.Count() do
            if (Names.Get(Index) <> WantNames.Get(Index)) or (Values.Get(Index) <> WantValues.Get(Index)) then begin
                Got := Names.Get(Index) + ' = ' + Values.Get(Index);
                Want := WantNames.Get(Index) + ' = ' + WantValues.Get(Index);
                Reset();
                Error('observation %1: expected [%2] but was [%3]', Index, Want, Got);
            end;
        Reset();
    end;

    local procedure Reset()
    begin
        Clear(Names);
        Clear(Values);
        Clear(WantNames);
        Clear(WantValues);
    end;
}

codeunit 88410 "NB RL Shapes"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB RL Observer";

    local procedure SeedRozm()
    var
        Head: Record "NB RL Head";
        Line: Record "NB RL Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Name := 'Name H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Name := 'Name H2';
        Head.Insert();
        Head."No." := 'H3';
        Head.Name := 'Name H3';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10;
        Line.Qty := 5;
        Line.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 20;
        Line.Qty := 7;
        Line.Insert();
        Line."Head No." := 'H3';
        Line."Line No." := 10;
        Line.Qty := 9;
        Line.Insert();
    end;

    local procedure ExportRozm(PortId: Integer; var Head: Record "NB RL Head"; Name: Text)
    var
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Part: Text;
        Result: Text;
    begin
        TempBlob.CreateOutStream(OutS);
        if not Xmlport.Export(PortId, OutS, Head) then begin
            Observer.ObserveError(Name + ' error');
            exit;
        end;
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            if Result <> '' then
                Result += '|';
            Result += Part;
        end;
        Observer.Observe(Name, Result);
    end;

    local procedure ExportThree(PortId: Integer)
    var
        Head: Record "NB RL Head";
    begin
        SeedRozm();
        Head.Get('H1');
        Head.SetRecFilter();
        ExportRozm(PortId, Head, 'h1 two lines');
        Head.Reset();
        Head.Get('H2');
        Head.SetRecFilter();
        ExportRozm(PortId, Head, 'h2 no lines');
        Head.Reset();
        Head.SetRange("No.", 'NONE');
        ExportRozm(PortId, Head, 'no head');
    end;

    [Test]
    procedure ROZM_RootDecLineBare()
    // NB RL RootDecLineBare: root texts MinOccurs = Once + MaxOccurs = Once, bare line and line texts: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootDecLineBare");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RootBareLineMinMax()
    // NB RL RootBareLineMinMax: bare root texts, line MinOccurs = Once + MaxOccurs = Unbounded, bare line texts: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootBareLineMinMax");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RootBareLineMin()
    // NB RL RootBareLineMin: bare root texts, line MinOccurs = Once only, bare line texts: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootBareLineMin");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RootBareLineMax()
    // NB RL RootBareLineMax: bare root texts, line MaxOccurs = Unbounded only, bare line texts: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootBareLineMax");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RootTextMinOnly()
    // NB RL RootTextMinOnly: root texts with MinOccurs = Once only, bare line and line texts: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootTextMinOnly");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RootTextMaxOnly()
    // NB RL RootTextMaxOnly: root texts with MaxOccurs = Once only, bare line and line texts: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootTextMaxOnly");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RootTextMixed()
    // NB RL RootTextMixed: first root text MinOccurs = Once + MaxOccurs = Once, second root text bare, bare line: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootTextMixed");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_LineTextMinOnly()
    // NB RL LineTextMinOnly: bare root texts and line, line texts with MinOccurs = Once only: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL LineTextMinOnly");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_LineTextMaxOnly()
    // NB RL LineTextMaxOnly: bare root texts and line, line texts with MaxOccurs = Once only: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL LineTextMaxOnly");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_LineTextMinMax()
    // NB RL LineTextMinMax: bare root texts and line, line texts MinOccurs = Once + MaxOccurs = Once: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL LineTextMinMax");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_DecNoLineTrigger()
    // NB RL DecNoLineTrigger: all declared as in NB RL Utf8 MinOnce, but the line has no OnAfterGetRecord: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL DecNoLineTrigger");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_BareNoLineTrigger()
    // NB RL BareNoLineTrigger: nothing declared, the line has no OnAfterGetRecord: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL BareNoLineTrigger");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_DecNoRootTrigger()
    // NB RL DecNoRootTrigger: all declared as in NB RL Utf8 MinOnce, but the root has no OnAfterGetRecord: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL DecNoRootTrigger");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber />|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber />|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_DecNoTriggers()
    // NB RL DecNoTriggers: all declared as in NB RL Utf8 MinOnce, neither root nor line has an OnAfterGetRecord: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL DecNoTriggers");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber />|  <Line>|    <Reference />|    <Status />|  </Line>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber />|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;
}

codeunit 88411 "NB RL Triggers"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB RL Observer";

    local procedure SeedRozm()
    var
        Head: Record "NB RL Head";
        Line: Record "NB RL Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Name := 'Name H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Name := 'Name H2';
        Head.Insert();
        Head."No." := 'H3';
        Head.Name := 'Name H3';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10;
        Line.Qty := 5;
        Line.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 20;
        Line.Qty := 7;
        Line.Insert();
        Line."Head No." := 'H3';
        Line."Line No." := 10;
        Line.Qty := 9;
        Line.Insert();
    end;

    local procedure ExportRozm(PortId: Integer; var Head: Record "NB RL Head"; Name: Text)
    var
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Part: Text;
        Result: Text;
    begin
        TempBlob.CreateOutStream(OutS);
        if not Xmlport.Export(PortId, OutS, Head) then begin
            Observer.ObserveError(Name + ' error');
            exit;
        end;
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            if Result <> '' then
                Result += '|';
            Result += Part;
        end;
        Observer.Observe(Name, Result);
    end;

    local procedure ExportThree(PortId: Integer)
    var
        Head: Record "NB RL Head";
    begin
        SeedRozm();
        Head.Get('H1');
        Head.SetRecFilter();
        ExportRozm(PortId, Head, 'h1 two lines');
        Head.Reset();
        Head.Get('H2');
        Head.SetRecFilter();
        ExportRozm(PortId, Head, 'h2 no lines');
        Head.Reset();
        Head.SetRange("No.", 'NONE');
        ExportRozm(PortId, Head, 'no head');
    end;

    [Test]
    procedure ROZM_RootSetsLineText()
    // NB RL RootSetsLineText: all declared; the root trigger sets the line text Reference, the line trigger sets Status: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootSetsLineText");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>root H1</Reference>|    <Status>10</Status>|  </Line>|  <Line>|    <Reference>root H1</Reference>|    <Status>20</Status>|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference>root H2</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_LineSetsRootText()
    // NB RL LineSetsRootText: all declared; the line trigger sets the root text SenderID besides Reference: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL LineSetsRootText");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_BothSetRootText()
    // NB RL BothSetRootText: all declared; root and line trigger both set the root text DocumentNumber: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL BothSetRootText");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>root H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>root H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_BothSetLineText()
    // NB RL BothSetLineText: all declared; root and line trigger both set the line text Reference: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL BothSetLineText");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>line 10</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>line 20</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference>root H2</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_InitSetsSender()
    // NB RL InitSetsSender: all declared; OnInitXmlPort sets SenderID: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL InitSetsSender");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID>init</SenderID>|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID>init</SenderID>|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_PreSetsSender()
    // NB RL PreSetsSender: all declared; OnPreXmlPort sets SenderID: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL PreSetsSender");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID>pre</SenderID>|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID>pre</SenderID>|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_PreFiltersHead()
    // NB RL PreFiltersHead: all declared; OnPreXmlPort sets a filter on the root table element: Document.SetRange("No.", 'H3'): head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL PreFiltersHead");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RootProcedure()
    // NB RL RootProcedure: all declared; the root trigger calls a procedure of the port that sets DocumentNumber: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RootProcedure");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RequestPageDefined()
    // NB RL RequestPageDefined: all declared; a requestpage section is declared (UseRequestPage = false): head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RequestPageDefined");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RozTempLine()
    // NB RL RozTempLine: all declared as in NB RL Utf8 MinOnce, line UseTemporary = true: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RozTempLine");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_RozViewLine()
    // NB RL RozViewLine: all declared as in NB RL Utf8 MinOnce, line SourceTableView = where("Line No." = filter(20)): head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL RozViewLine");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_NmoTempLine()
    // NB RL NmoTempLine: Root > Head > linked line with MinOccurs = Once as XP NMO Linked Min, line UseTemporary = true: head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL NmoTempLine");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root>|  <Head No="H1">|    <Line LineNo="0">|      <Qty>0</Qty>|    </Line>|  </Head>|</Root>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root>|  <Head No="H2">|    <Line LineNo="0">|      <Qty>0</Qty>|    </Line>|  </Head>|</Root>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root>|  <Head No="">|    <Line LineNo="0">|      <Qty>0</Qty>|    </Line>|  </Head>|</Root>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_NmoViewLine()
    // NB RL NmoViewLine: Root > Head > linked line with MinOccurs = Once as XP NMO Linked Min, line SourceTableView = where("Line No." = filter(20)): head with two lines, head without lines, no head.
    begin
        ExportThree(Xmlport::"NB RL NmoViewLine");
        Observer.Expect('h1 two lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root>|  <Head No="H1">|    <Line LineNo="20">|      <Qty>7</Qty>|    </Line>|  </Head>|</Root>');
        Observer.Expect('h2 no lines', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root>|  <Head No="H2">|    <Line LineNo="0">|      <Qty>0</Qty>|    </Line>|  </Head>|</Root>');
        Observer.Expect('no head', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root>|  <Head No="">|    <Line LineNo="0">|      <Qty>0</Qty>|    </Line>|  </Head>|</Root>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_Existing_ThreeHeads()
    // NB RL Utf8 MinOnce (75208): filters that select three heads, and heads one and three.
    var
        Head: Record "NB RL Head";
    begin
        SeedRozm();
        ExportRozm(Xmlport::"NB RL Utf8 MinOnce", Head, 'all three heads');
        Head.SetFilter("No.", 'H1|H3');
        ExportRozm(Xmlport::"NB RL Utf8 MinOnce", Head, 'heads one and three');
        Head.SetFilter("No.", 'H3|H1|H2');
        ExportRozm(Xmlport::"NB RL Utf8 MinOnce", Head, 'filter in reverse order');
        Observer.Expect('all three heads', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('heads one and three', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('filter in reverse order', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_Existing_InstanceForm()
    // NB RL Utf8 MinOnce (75208) run as an instance: SetTableView, SetDestination, Export.
    var
        Head: Record "NB RL Head";
        Xp: XmlPort "NB RL Utf8 MinOnce";
    begin
        SeedRozm();
        Head.Get('H1');
        Head.SetRecFilter();
        ExportInstance(Xp, Head, 'view h1');
        Head.Reset();
        Head.Get('H2');
        Head.SetRecFilter();
        ExportInstance(Xp, Head, 'view h2');
        Head.Reset();
        Head.SetRange("No.", 'NONE');
        ExportInstance(Xp, Head, 'view none');
        Observer.Expect('view h1', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Expect('view h2', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Expect('view none', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_Existing_InstanceNoView()
    // NB RL Utf8 MinOnce (75208) run as an instance without SetTableView.
    var
        Xp: XmlPort "NB RL Utf8 MinOnce";
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
    begin
        SeedRozm();
        TempBlob.CreateOutStream(OutS);
        Xp.SetDestination(OutS);
        Xp.Export();
        ObserveBlob(TempBlob, 'no view');
        Observer.Expect('no view', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_Existing_NoRecordArgument()
    // NB RL Utf8 MinOnce (75208) through Xmlport.Export(Id, OutStream) without a record.
    var
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
    begin
        SeedRozm();
        TempBlob.CreateOutStream(OutS);
        if not Xmlport.Export(Xmlport::"NB RL Utf8 MinOnce", OutS) then
            Observer.ObserveError('no record error')
        else
            ObserveBlob(TempBlob, 'no record');
        Observer.Expect('no record', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Verify();
    end;

    local procedure ExportInstance(var Xp: XmlPort "NB RL Utf8 MinOnce"; var Head: Record "NB RL Head"; Name: Text)
    var
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
    begin
        TempBlob.CreateOutStream(OutS);
        Clear(Xp);
        Xp.SetTableView(Head);
        Xp.SetDestination(OutS);
        Xp.Export();
        ObserveBlob(TempBlob, Name);
    end;

    local procedure ObserveBlob(var TempBlob: Codeunit "NB RL Temp Blob"; Name: Text)
    var
        InS: InStream;
        Part: Text;
        Result: Text;
    begin
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            if Result <> '' then
                Result += '|';
            Result += Part;
        end;
        Observer.Observe(Name, Result);
    end;
}

xmlport 88420 "NB RL RootDecLineBare"
{
    // local object: root texts MinOccurs = Once + MaxOccurs = Once, bare line and line texts.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88421 "NB RL RootBareLineMinMax"
{
    // local object: bare root texts, line MinOccurs = Once + MaxOccurs = Unbounded, bare line texts.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88422 "NB RL RootBareLineMin"
{
    // local object: bare root texts, line MinOccurs = Once only, bare line texts.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88423 "NB RL RootBareLineMax"
{
    // local object: bare root texts, line MaxOccurs = Unbounded only, bare line texts.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB RL Line")
            {
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88424 "NB RL RootTextMinOnly"
{
    // local object: root texts with MinOccurs = Once only, bare line and line texts.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88425 "NB RL RootTextMaxOnly"
{
    // local object: root texts with MaxOccurs = Once only, bare line and line texts.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88426 "NB RL RootTextMixed"
{
    // local object: first root text MinOccurs = Once + MaxOccurs = Once, second root text bare, bare line.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB RL Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88427 "NB RL LineTextMinOnly"
{
    // local object: bare root texts and line, line texts with MinOccurs = Once only.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB RL Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                    MinOccurs = Once;
                }
                textelement(Status)
                {
                    TextType = Text;
                    MinOccurs = Once;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88428 "NB RL LineTextMaxOnly"
{
    // local object: bare root texts and line, line texts with MaxOccurs = Once only.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB RL Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                    MaxOccurs = Once;
                }
                textelement(Status)
                {
                    TextType = Text;
                    MaxOccurs = Once;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88429 "NB RL LineTextMinMax"
{
    // local object: bare root texts and line, line texts MinOccurs = Once + MaxOccurs = Once.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB RL Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                    MinOccurs = Once;
                    MaxOccurs = Once;
                }
                textelement(Status)
                {
                    TextType = Text;
                    MinOccurs = Once;
                    MaxOccurs = Once;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88430 "NB RL DecNoLineTrigger"
{
    // local object: all declared as in NB RL Utf8 MinOnce, but the line has no OnAfterGetRecord.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88431 "NB RL BareNoLineTrigger"
{
    // local object: nothing declared, the line has no OnAfterGetRecord.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB RL Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88432 "NB RL DecNoRootTrigger"
{
    // local object: all declared as in NB RL Utf8 MinOnce, but the root has no OnAfterGetRecord.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }
        }
    }
}

xmlport 88433 "NB RL DecNoTriggers"
{
    // local object: all declared as in NB RL Utf8 MinOnce, neither root nor line has an OnAfterGetRecord.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }
            }
        }
    }
}

xmlport 88434 "NB RL RootSetsLineText"
{
    // local object: all declared; the root trigger sets the line text Reference, the line trigger sets Status.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Status := Format(Line."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
                Reference := 'root ' + Document."No.";
            end;
        }
    }
}

xmlport 88435 "NB RL LineSetsRootText"
{
    // local object: all declared; the line trigger sets the root text SenderID besides Reference.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                    SenderID := 'line ' + Format(Line."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88436 "NB RL BothSetRootText"
{
    // local object: all declared; root and line trigger both set the root text DocumentNumber.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                    DocumentNumber := 'line ' + Format(Line."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := 'root ' + Document."No.";
            end;
        }
    }
}

xmlport 88437 "NB RL BothSetLineText"
{
    // local object: all declared; root and line trigger both set the line text Reference.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := 'line ' + Format(Line."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
                Reference := 'root ' + Document."No.";
            end;
        }
    }
}

xmlport 88438 "NB RL InitSetsSender"
{
    // local object: all declared; OnInitXmlPort sets SenderID.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    var

    trigger OnInitXmlPort()
    begin
        SenderID := 'init';
    end;
}

xmlport 88439 "NB RL PreSetsSender"
{
    // local object: all declared; OnPreXmlPort sets SenderID.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    var

    trigger OnPreXmlPort()
    begin
        SenderID := 'pre';
    end;
}

xmlport 88440 "NB RL PreFiltersHead"
{
    // local object: all declared; OnPreXmlPort sets a filter on the root table element: Document.SetRange("No.", 'H3').
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    var

    trigger OnPreXmlPort()
    begin
        Document.SetRange("No.", 'H3');
    end;
}

xmlport 88441 "NB RL RootProcedure"
{
    // local object: all declared; the root trigger calls a procedure of the port that sets DocumentNumber.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                SetNumber();
            end;
        }
    }

    var

    local procedure SetNumber()
    begin
        DocumentNumber := Document."No.";
    end;
}

xmlport 88442 "NB RL RequestPageDefined"
{
    // local object: all declared; a requestpage section is declared (UseRequestPage = false).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Opt; OptVar)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    var
        OptVar: Boolean;
}

xmlport 88443 "NB RL RozTempLine"
{
    // local object: all declared as in NB RL Utf8 MinOnce, line UseTemporary = true.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                UseTemporary = true;
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88444 "NB RL RozViewLine"
{
    // local object: all declared as in NB RL Utf8 MinOnce, line SourceTableView = where("Line No." = filter(20)).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                SourceTableView = where("Line No." = filter(20));
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88445 "NB RL NmoTempLine"
{
    // local object: Root > Head > linked line with MinOccurs = Once as XP NMO Linked Min, line UseTemporary = true.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB RL Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB RL Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    UseTemporary = true;
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

xmlport 88446 "NB RL NmoViewLine"
{
    // local object: Root > Head > linked line with MinOccurs = Once as XP NMO Linked Min, line SourceTableView = where("Line No." = filter(20)).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB RL Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB RL Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    SourceTableView = where("Line No." = filter(20));
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

xmlport 88450 "NB RL Utf8 MinOnce"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, Encoding = UTF8, text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

codeunit 88413 "NB RL Pre Filters"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB RL Observer";

    local procedure SeedPre()
    var
        Head: Record "NB RL Head";
        Line: Record "NB RL Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Name := 'A';
        Head.Insert();
        Head."No." := 'H2';
        Head.Name := 'B';
        Head.Insert();
        Head."No." := 'H3';
        Head.Name := 'A';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10;
        Line.Qty := 5;
        Line.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 20;
        Line.Qty := 7;
        Line.Insert();
        Line."Head No." := 'H3';
        Line."Line No." := 10;
        Line.Qty := 9;
        Line.Insert();
    end;

    local procedure ObserveBlob(var TempBlob: Codeunit "NB RL Temp Blob"; Name: Text)
    var
        InS: InStream;
        Part: Text;
        Result: Text;
    begin
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            if Result <> '' then
                Result += '|';
            Result += Part;
        end;
        Observer.Observe(Name, Result);
    end;

    local procedure ExportStatic(var Head: Record "NB RL Head"; Name: Text)
    var
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
    begin
        TempBlob.CreateOutStream(OutS);
        if not Xmlport.Export(Xmlport::"NB RL PreFiltersHead", OutS, Head) then begin
            Observer.ObserveError(Name + ' error');
            exit;
        end;
        ObserveBlob(TempBlob, Name);
    end;

    [Test]
    procedure ROZM_PreFiltersHead_NameA()
    // NB RL PreFiltersHead (OnPreXmlPort sets "No." = H3 on the root) with a passed filter on another field: Name = A (heads H1 and H3).
    var
        Head: Record "NB RL Head";
    begin
        SeedPre();
        Head.SetRange(Name, 'A');
        ExportStatic(Head, 'name a');
        Observer.Expect('name a', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_PreFiltersHead_NameB()
    // NB RL PreFiltersHead with a passed filter Name = B (head H2 only).
    var
        Head: Record "NB RL Head";
    begin
        SeedPre();
        Head.SetRange(Name, 'B');
        ExportStatic(Head, 'name b');
        Observer.Expect('name b', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_PreFiltersHead_FilterGroupTwo()
    // NB RL PreFiltersHead with the passed filter "No." = H1 set in FilterGroup(2).
    var
        Head: Record "NB RL Head";
    begin
        SeedPre();
        Head.FilterGroup(2);
        Head.SetRange("No.", 'H1');
        Head.FilterGroup(0);
        ExportStatic(Head, 'group two');
        Observer.Expect('group two', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_PreFiltersHead_InstanceView()
    // NB RL PreFiltersHead as an instance (SetTableView with "No." = H1, SetDestination, Export).
    var
        Head: Record "NB RL Head";
        Xp: XmlPort "NB RL PreFiltersHead";
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
    begin
        SeedPre();
        Head.SetRange("No.", 'H1');
        TempBlob.CreateOutStream(OutS);
        Xp.SetTableView(Head);
        Xp.SetDestination(OutS);
        Xp.Export();
        ObserveBlob(TempBlob, 'instance view');
        Observer.Expect('instance view', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_NmoTempLineTextTrigger()
    // NB RL Nmo Temp Trig: Root > Head > linked temporary line with MinOccurs = Once, a field attribute, a text element and a line OnAfterGetRecord; head H1.
    var
        Head: Record "NB RL Head";
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
    begin
        SeedPre();
        Head.SetRange("No.", 'H1');
        TempBlob.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"NB RL Nmo Temp Trig", OutS, Head);
        ObserveBlob(TempBlob, 'temp trigger');
        Observer.Expect('temp trigger', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root>|  <Head No="H1">|    <Line LineNo="0">|      <Reference />|    </Line>|  </Head>|</Root>');
        Observer.Verify();
    end;

    [Test]
    procedure ROZM_NmoViewLineTextTrigger()
    // NB RL Nmo View Trig: as Nmo Temp Trig with SourceTableView = where("Line No." = filter(20)); head H1.
    var
        Head: Record "NB RL Head";
        TempBlob: Codeunit "NB RL Temp Blob";
        OutS: OutStream;
    begin
        SeedPre();
        Head.SetRange("No.", 'H1');
        TempBlob.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"NB RL Nmo View Trig", OutS, Head);
        ObserveBlob(TempBlob, 'view trigger');
        Observer.Expect('view trigger', '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Root>|  <Head No="H1">|    <Line LineNo="20">|      <Reference>trig 20</Reference>|    </Line>|  </Head>|</Root>');
        Observer.Verify();
    end;
}

codeunit 88412 "NB RL Refused"
{
    Subtype = Test;

    var
        Buf: Record "NB RL Blob" temporary;

    local procedure NewOut(var OutS: OutStream)
    begin
        Clear(Buf);
        Buf.Data.CreateOutStream(OutS);
    end;

    local procedure Doc() Text: Text
    var
        InS: InStream;
        Part: Text;
    begin
        Buf.Data.CreateInStream(InS, TextEncoding::UTF16);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            Text += Part;
        end;
    end;

    local procedure Has(Part: Text)
    begin
        if StrPos(Doc(), Part) = 0 then
            Error('missing %1 in %2', Part, Doc());
    end;

    local procedure HasNot(Part: Text)
    begin
        if StrPos(Doc(), Part) <> 0 then
            Error('unexpected %1 in %2', Part, Doc());
    end;

    local procedure Run(PortId: Integer)
    var
        Head: Record "NB RL Head";
        OutS: OutStream;
    begin
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        NewOut(OutS);
        Xmlport.Export(PortId, OutS, Head);
    end;

    local procedure Seed()
    var
        Head: Record "NB RL Head";
        Line: Record "NB RL Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Insert();
        Head."No." := 'H3';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10;
        Line.Qty := 5;
        Line.Insert();
    end;

    [Test]
    procedure Refused_Utf16NoLineTrigger()
    begin
        Run(Xmlport::"NB RL Utf16 No Line Trigger");
    end;

    [Test]
    procedure Refused_Utf16Init()
    begin
        Run(Xmlport::"NB RL Utf16 Init");
    end;

    [Test]
    procedure Served_U16RootConstField()
    begin
        Run(Xmlport::"NB RL U16 Root Const Field");
        Has('<DocumentNumber>root H1</DocumentNumber>');
        Has('<Reference>10/5</Reference>');
    end;

    [Test]
    procedure Served_U16RootSetsSender()
    begin
        Run(Xmlport::"NB RL U16 Root Sets Sender");
        Has('<SenderID>H1</SenderID>');
        Has('<Reference>10/5</Reference>');
    end;

    [Test]
    procedure Served_U16LineSetsStatus()
    begin
        Run(Xmlport::"NB RL U16 Line Sets Status");
        Has('<DocumentNumber>H1</DocumentNumber>');
        Has('<Status>10/5</Status>');
    end;

    [Test]
    procedure Refused_TempAndView()
    begin
        Run(Xmlport::"NB RL Temp And View");
    end;

    [Test]
    procedure Refused_NmoTempMaxUnbounded()
    begin
        Run(Xmlport::"NB RL Nmo Temp Max Unb");
    end;

    [Test]
    procedure Refused_NmoTempAndView()
    begin
        Run(Xmlport::"NB RL Nmo Temp And View");
    end;

    [Test]
    procedure Refused_SortedView()
    begin
        Run(Xmlport::"NB RL Sorted View");
    end;

    [Test]
    procedure Refused_RequestPageUseDefault()
    begin
        Run(Xmlport::"NB RL Request Page Use Default");
    end;

    [Test]
    procedure Refused_PreFilterNoRecord()
    var
        Buf: Record "NB RL Blob" temporary;
        OutS: OutStream;
    begin
        Seed();
        NewOut(OutS);
        Xmlport.Export(Xmlport::"NB RL Pre Filter Unfiltered", OutS);
    end;

    [Test]
    procedure Refused_PostXmlPort()
    begin
        Run(Xmlport::"NB RL Post Trigger");
    end;

    [Test]
    procedure Served_U16Instance()
    var
        Head: Record "NB RL Head";
        Xp: XmlPort "NB RL U16 Pinned";
        OutS: OutStream;
    begin
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        NewOut(OutS);
        Xp.SetTableView(Head);
        Xp.SetDestination(OutS);
        Xp.Export();
        Has('<DocumentNumber>H1</DocumentNumber>');
        Has('<Reference>10/5</Reference>');
    end;

    [Test]
    procedure Served_U16Unfiltered()
    var
        Head: Record "NB RL Head";
        OutS: OutStream;
    begin
        Seed();
        NewOut(OutS);
        Xmlport.Export(Xmlport::"NB RL U16 Pinned", OutS, Head);
        Has('<DocumentNumber>H1</DocumentNumber>');
        Has('<Reference>10/5</Reference>');
    end;

    [Test]
    procedure Served_U16ThreeHeads()
    var
        Head: Record "NB RL Head";
        OutS: OutStream;
    begin
        Seed();
        Head.SetFilter("No.", 'H1|H2|H3');
        NewOut(OutS);
        Xmlport.Export(Xmlport::"NB RL U16 Pinned", OutS, Head);
        Has('<DocumentNumber>H1</DocumentNumber>');
        Has('<Reference>10/5</Reference>');
        HasNot('H2');
        HasNot('H3');
    end;

    [Test]
    procedure Refused_U16StaticNoRecord()
    var
        OutS: OutStream;
    begin
        // UTF-16 static Export without a record: not measured, refused.
        Seed();
        NewOut(OutS);
        Xmlport.Export(Xmlport::"NB RL U16 Pinned", OutS);
    end;

    [Test]
    procedure Refused_PreFilterTwoFilters()
    var
        Head: Record "NB RL Head";
    begin
        Seed();
        Head.SetRange(Name, 'A');
        Head.SetRange("No.", 'H1');
        RunWith(Xmlport::"NB RL PreFiltersHead", Head);
    end;

    [Test]
    procedure Refused_PreFilterGroupThree()
    var
        Head: Record "NB RL Head";
    begin
        Seed();
        Head.FilterGroup(3);
        Head.SetRange("No.", 'H1');
        Head.FilterGroup(0);
        RunWith(Xmlport::"NB RL PreFiltersHead", Head);
    end;

    [Test]
    procedure Refused_PreFilterOrExpression()
    var
        Head: Record "NB RL Head";
    begin
        Seed();
        Head.SetFilter("No.", 'H1|H2');
        RunWith(Xmlport::"NB RL PreFiltersHead", Head);
    end;

    local procedure RunWith(PortId: Integer; var Head: Record "NB RL Head")
    var
        Buf: Record "NB RL Blob" temporary;
        OutS: OutStream;
    begin
        NewOut(OutS);
        Xmlport.Export(PortId, OutS, Head);
    end;

    [Test]
    procedure Refused_NmoTempConstTrigger()
    begin
        Run(Xmlport::"NB RL Nmo Temp Const Trig");
    end;

    [Test]
    procedure Refused_NmoTempTwoFields()
    begin
        Run(Xmlport::"NB RL Nmo Temp Two Fields");
    end;
}

xmlport 88460 "NB RL Utf16 No Line Trigger"
{
    // local object: as DecNoLineTrigger without Encoding = UTF8 (UTF-16).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88461 "NB RL Utf16 Init"
{
    // local object: as InitSetsSender without Encoding = UTF8 (UTF-16).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    var

    trigger OnInitXmlPort()
    begin
        SenderID := 'init';
    end;
}

xmlport 88462 "NB RL Temp And View"
{
    // local object: line UseTemporary = true and a SourceTableView.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                UseTemporary = true;
                SourceTableView = where("Line No." = filter(20));
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88463 "NB RL Nmo Temp And View"
{
    // local object: NmoTempLine with a SourceTableView.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB RL Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB RL Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    UseTemporary = true;
                    SourceTableView = where("Line No." = filter(20));
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

xmlport 88464 "NB RL Sorted View"
{
    // local object: line SourceTableView with sorting.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                SourceTableView = sorting("Line No.") where("Line No." = filter(20));
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88465 "NB RL Request Page Use Default"
{
    // local object: request page declared, UseRequestPage not set.
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Opt; OptVar)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    var
        OptVar: Boolean;
}

xmlport 88466 "NB RL Pre Filter Unfiltered"
{
    // local object: as PreFiltersHead, run without a record.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    var

    trigger OnPreXmlPort()
    begin
        Document.SetRange("No.", 'H3');
    end;
}

xmlport 88467 "NB RL U16 Root Const Field"
{
    // local object: the UTF-16 port of ROZL_Utf16MinOnce (no Encoding) with a root value of a constant and a field.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := 'root ' + Document."No.";
            end;
        }
    }
}

xmlport 88468 "NB RL U16 Root Sets Sender"
{
    // local object: the UTF-16 port of ROZL_Utf16MinOnce (no Encoding) with the root trigger setting the first text element.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                SenderID := Document."No.";
            end;
        }
    }
}

xmlport 88469 "NB RL U16 Line Sets Status"
{
    // local object: the UTF-16 port of ROZL_Utf16MinOnce (no Encoding) with the line trigger setting the second text element.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    TextType = Text;
                }
                textelement(Status)
                {
                    TextType = Text;
                }

                trigger OnAfterGetRecord()
                begin
                    Status := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88470 "NB RL Nmo Temp Max Unb"
{
    // local object: NmoTempLine with MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB RL Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB RL Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    UseTemporary = true;
                    MaxOccurs = Unbounded;
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

xmlport 88471 "NB RL Post Trigger"
{
    // local object: as Utf8 MinOnce with an OnPostXmlPort trigger.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        SenderID := 'post';
    end;
}

xmlport 88472 "NB RL U16 Pinned"
{
    // local object: as Utf8 MinOnce without Encoding = UTF8 (UTF-16): the port of ROZL_*.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB RL Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB RL Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88473 "NB RL Nmo Temp Trig"
{
    // local object: as NmoTempLine with a text element and a line trigger.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB RL Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB RL Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    UseTemporary = true;
                    fieldattribute(LineNo; Line."Line No.") { }
                    textelement(Reference)
                    {
                        TextType = Text;
                    }

                    trigger OnAfterGetRecord()
                    begin
                        Reference := 'trig ' + Format(Line."Line No.");
                    end;
                }
            }
        }
    }
}

xmlport 88474 "NB RL Nmo View Trig"
{
    // local object: as NmoViewLine with a text element and a line trigger.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB RL Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB RL Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    SourceTableView = where("Line No." = filter(20));
                    fieldattribute(LineNo; Line."Line No.") { }
                    textelement(Reference)
                    {
                        TextType = Text;
                    }

                    trigger OnAfterGetRecord()
                    begin
                        Reference := 'trig ' + Format(Line."Line No.");
                    end;
                }
            }
        }
    }
}

xmlport 88475 "NB RL Nmo Temp Const Trig"
{
    // local object: as Nmo Temp Trig with a constant alone assigned.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB RL Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB RL Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    UseTemporary = true;
                    fieldattribute(LineNo; Line."Line No.") { }
                    textelement(Reference)
                    {
                        TextType = Text;
                    }

                    trigger OnAfterGetRecord()
                    begin
                        Reference := 'trig';
                    end;
                }
            }
        }
    }
}

xmlport 88476 "NB RL Nmo Temp Two Fields"
{
    // local object: as NmoTempLine with a second field element.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB RL Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB RL Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    UseTemporary = true;
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                    fieldelement(Qty2; Line.Qty) { }
                }
            }
        }
    }
}
