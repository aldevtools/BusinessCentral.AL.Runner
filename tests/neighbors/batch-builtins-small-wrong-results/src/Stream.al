report 79251 "LT AM Word Rpt"
{
    DefaultRenderingLayout = PrbWordLayout;

    dataset
    {
        dataitem(AmRow; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = filter(1 .. 3));
            column(AmNum; Number)
            {
            }
            column(AmReq; ReqText)
            {
            }
            column(AmMark; 'AMMARK')
            {
            }
        }
    }

    rendering
    {
        layout(PrbWordLayout)
        {
            Type = Word;
            LayoutFile = './reports/layouts-saveas/LtAmWordLayout.docx';
        }
    }

    var
        ReqText: Text[30];
}

// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/media/media-importstream-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160), report "LT AM Word Rpt" (AMReports.al)
// BC versions: 27.5, 28.5, 29.0

// Area: where the InStream stands after Media.ImportStream and MediaSet.ImportStream.
table 59966 "LT Media Import Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(4; Doc; Media) { }
        field(5; Docs; MediaSet) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 59965 "LT Media Import Position"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure NewRow(var Row: Record "LT Media Import Row" temporary; Id: Integer)
    begin
        Row.Init();
        Row.Id := Id;
        Row.Insert();
    end;

    local procedure Rel(V: Integer; Full: Integer): Text
    begin
        case V of
            0:
                exit('zero');
            Full:
                exit('full');
            Full - 4:
                exit('full-4');
        end;
        exit('other');
    end;

    local procedure Make(Kind: Text; var Holder: Codeunit "Temp Blob"; var InS: InStream) Full: Integer
    var
        OutS: OutStream;
    begin
        Holder.CreateOutStream(OutS, TextEncoding::Windows);
        if Kind = 'report' then
            Report.SaveAs(Report::"LT AM Word Rpt", '', ReportFormat::Pdf, OutS)
        else
            OutS.WriteText('abcdefghij');
        Full := Holder.Length();
        Holder.CreateInStream(InS, TextEncoding::Windows);
    end;

    // Kind: report or text. After: what follows the import. Half: read 4 characters first. UseSet: MediaSet.
    local procedure Cell(Kind: Text; After: Text; Half: Boolean; UseSet: Boolean; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        Holder, Target, Exp : Codeunit "Temp Blob";
        Row: Record "LT Media Import Row" temporary;
        InS: InStream;
        OutS, ExpS : OutStream;
        Full, Pos0, Pos1, N : Integer;
        T: Text;
        R: Text;
    begin
        Full := Make(Kind, Holder, InS);
        if Half then
            InS.Read(T, 4);
        NewRow(Row, 1);
        Pos0 := InS.Position();
        if UseSet then
            Row.Docs.ImportStream(InS, '')
        else
            Row.Doc.ImportStream(InS, '');
        Pos1 := InS.Position();
        R := StrSubstNo('len=%1|pos=%2>%3|eos=%4', InS.Length() = Full, Pos0, Pos1, InS.EOS());
        if not UseSet then begin
            Exp.CreateOutStream(ExpS);
            Row.Doc.ExportStream(ExpS);
            R += '|media=' + Rel(Exp.Length(), Full);
        end else
            R += '|media=' + Format(Row.Docs.Count());
        Target.CreateOutStream(OutS);
        case After of
            'copy':
                begin
                    CopyStream(OutS, InS);
                    R += '|copy=' + Rel(Target.Length(), Full);
                    Clear(Target);
                    Target.CreateOutStream(OutS);
                    CopyStream(OutS, InS);
                    R += '|copy2=' + Rel(Target.Length(), Full) + '|eos=' + Format(InS.EOS());
                end;
            'read':
                begin
                    N := InS.Read(T, 4);
                    R += StrSubstNo('|read=%1,%2', N, CopyStr(T, 1, 4));
                end;
            'readtext':
                begin
                    N := InS.ReadText(T);
                    if Kind = 'report' then
                        R += StrSubstNo('|readtext>0=%1,head=%2', N > 0, CopyStr(T, 1, 4))
                    else
                        R += StrSubstNo('|readtext=%1,%2', N, T);
                end;
            'import':
                begin
                    NewRow(Row, 2);
                    Row.Doc.ImportStream(InS, '');
                    R += '|second=' + Format(Row.Doc.HasValue());
                    Clear(Exp);
                    Exp.CreateOutStream(ExpS);
                    if Row.Doc.HasValue() then
                        Row.Doc.ExportStream(ExpS);
                    R += ',' + Rel(Exp.Length(), Full);
                end;
        end;
        Observer.Observe('result', R);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure TEXT_COPY()
    begin
        Cell('text', 'copy', false, false, 'len=Yes|pos=1>1|eos=No|media=full|copy=full|copy2=zero|eos=Yes');
    end;

    [Test]
    procedure TEXT_READ()
    begin
        Cell('text', 'read', false, false, 'len=Yes|pos=1>1|eos=No|media=full|read=4,abcd');
    end;

    [Test]
    procedure TEXT_READTEXT()
    begin
        Cell('text', 'readtext', false, false, 'len=Yes|pos=1>1|eos=No|media=full|readtext=10,abcdefghij');
    end;

    [Test]
    procedure TEXT_IMPORT()
    begin
        Cell('text', 'import', false, false, 'len=Yes|pos=1>1|eos=No|media=full|second=Yes,full');
    end;

    [Test]
    procedure TEXT_HALF()
    begin
        Cell('text', 'copy', true, false, 'len=Yes|pos=5>5|eos=No|media=full-4|copy=full-4|copy2=zero|eos=Yes');
    end;

    [Test]
    procedure TEXT_HALF_IMPORT()
    begin
        Cell('text', 'import', true, false, 'len=Yes|pos=5>5|eos=No|media=full-4|second=Yes,full-4');
    end;

    [Test]
    procedure TEXT_SET()
    begin
        Cell('text', 'copy', false, true, 'len=Yes|pos=1>1|eos=No|media=1|copy=full|copy2=zero|eos=Yes');
    end;

    // ResetPosition and Position := n end the dependence on where the import left the stream: main and head both clean.
    local procedure MoveAfterImport(UseReset: Boolean)
    var
        Holder: Codeunit "Temp Blob";
        Row: Record "LT Media Import Row" temporary;
        Observer: Codeunit "Probe Observer";
        InS: InStream;
        T: Text;
        N: Integer;
    begin
        Make('text', Holder, InS);
        NewRow(Row, 1);
        Row.Doc.ImportStream(InS, '');
        if UseReset then
            InS.ResetPosition()
        else
            InS.Position := 1;
        N := InS.Read(T, 4);
        Observer.Observe('result', StrSubstNo('%1,%2', N, T));
        Observer.Expect('result', '4,abcd');
        Observer.Verify();
    end;

    [Test]
    procedure TEXT_THEN_RESET()
    begin
        MoveAfterImport(true);
    end;

    [Test]
    procedure TEXT_THEN_POSITION()
    begin
        MoveAfterImport(false);
    end;

    [Test]
    procedure REPORT_COPY()
    begin
        Cell('report', 'copy', false, false, 'len=Yes|pos=1>1|eos=No|media=full|copy=full|copy2=zero|eos=Yes');
    end;

    [Test]
    procedure REPORT_READ()
    begin
        Cell('report', 'read', false, false, 'len=Yes|pos=1>1|eos=No|media=full|read=4,%PDF');
    end;

    [Test]
    procedure REPORT_READTEXT()
    begin
        Cell('report', 'readtext', false, false, 'len=Yes|pos=1>1|eos=No|media=full|readtext>0=Yes,head=%PDF');
    end;

    [Test]
    procedure REPORT_IMPORT()
    begin
        Cell('report', 'import', false, false, 'len=Yes|pos=1>1|eos=No|media=full|second=Yes,full');
    end;

    [Test]
    procedure REPORT_HALF()
    begin
        Cell('report', 'copy', true, false, 'len=Yes|pos=5>5|eos=No|media=full-4|copy=full-4|copy2=zero|eos=Yes');
    end;

    [Test]
    procedure REPORT_SET()
    begin
        Cell('report', 'copy', false, true, 'len=Yes|pos=1>1|eos=No|media=1|copy=full|copy2=zero|eos=Yes');
    end;
}
