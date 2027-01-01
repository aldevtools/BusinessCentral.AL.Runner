// Control characters in a report dataset column (al-runner issue 12764).
codeunit 50372 "N12762 Dataset Tests"
{
    Subtype = Test;

    [Test]
    procedure Static_ControlCharacter()
    var
        Holder: Record "N12762 Row";
        OutS: OutStream;
        RepOk: Boolean;
    begin
        Seed('plain');
        Holder.Body.CreateOutStream(OutS);
        RepOk := Report.SaveAs(Report::"N12762 Own Field", '', ReportFormat::Xml, OutS);
        Seed('a' + One(1) + 'b');
        Clear(Holder);
        Holder.Body.CreateOutStream(OutS);
        Report.SaveAs(Report::"N12762 Own Field", '', ReportFormat::Xml, OutS);
        ExpectXml(Holder, 'a&#x1;b');
    end;

    [Test]
    procedure Variable_ControlCharacter()
    begin
        ExpectGlobal('a' + One(1) + 'b', 'a&#x1;b');
    end;

    [Test]
    procedure Variable_LineBreak()
    begin
        ExpectGlobal('a' + One(13) + 'b', 'a|b');
    end;

    [Test]
    procedure Variable_OwnFieldLineBreak()
    var
        Holder: Record "N12762 Row";
        Own: Report "N12762 Own Field";
        OutS: OutStream;
    begin
        Seed('a' + One(10) + 'b');
        Holder.Body.CreateOutStream(OutS);
        Own.SaveAs('', ReportFormat::Xml, OutS);
        ExpectXml(Holder, 'a|b');
    end;

    [Test]
    procedure Static_OwnFieldLineBreak()
    var
        Holder: Record "N12762 Row";
        OutS: OutStream;
    begin
        Seed('a' + One(10) + 'b');
        Holder.Body.CreateOutStream(OutS);
        Report.SaveAs(Report::"N12762 Own Field", '', ReportFormat::Xml, OutS);
        ExpectXml(Holder, 'a|b');
    end;

    [Test]
    procedure Variable_OtherControlCharacter()
    begin
        ExpectGlobal('a' + One(2) + 'b', 'a&#x2;b');
    end;

    [Test]
    procedure Variable_CodeValue()
    var
        Holder: Record "N12762 Row";
        CodeRep: Report "N12762 Code Value";
        OutS: OutStream;
    begin
        Seed('x');
        CodeRep.SetValue('A' + One(1) + 'B');
        Holder.Body.CreateOutStream(OutS);
        CodeRep.SaveAs('', ReportFormat::Xml, OutS);
        ExpectXml(Holder, 'A&#x1;B');
    end;

    [Test]
    procedure Variable_RecordRef()
    var
        Holder: Record "N12762 Row";
        Own: Report "N12762 Own Field";
        RecRef: RecordRef;
        OutS: OutStream;
    begin
        Seed('a' + One(1) + 'b');
        RecRef.Open(Database::"N12762 Row");
        Holder.Body.CreateOutStream(OutS);
        Own.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        ExpectXml(Holder, 'a&#x1;b');
    end;

    local procedure ExpectGlobal(Value: Text; Expected: Text)
    var
        Holder: Record "N12762 Row";
        Glob: Report "N12762 Global";
        OutS: OutStream;
    begin
        Seed('x');
        Glob.SetValue(Value);
        Holder.Body.CreateOutStream(OutS);
        Glob.SaveAs('', ReportFormat::Xml, OutS);
        ExpectXml(Holder, Expected);
    end;

    local procedure Seed(Txt: Text)
    var
        Row: Record "N12762 Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'A';
        Row.Txt := CopyStr(Txt, 1, MaxStrLen(Row.Txt));
        Row.Insert();
    end;

    // The column element of the dataset, its lines joined with a bar.
    local procedure ExpectXml(var Holder: Record "N12762 Row"; Expected: Text)
    var
        InS: InStream;
        Line: Text;
        Xml: Text;
        Start: Integer;
    begin
        Holder.Body.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            if Xml = '' then
                Xml := Line
            else
                Xml := Xml + '|' + Line;
        end;
        Start := StrPos(Xml, '<Column name="V">');
        Xml := CopyStr(Xml, Start + 17);
        Xml := CopyStr(Xml, 1, StrPos(Xml, '</Column>') - 1);
        if Xml <> Expected then
            Error('expected [%1] but got [%2]', Expected, Xml);
    end;

    local procedure One(Number: Integer): Text
    var
        C: Char;
    begin
        C := Number;
        exit(Format(C));
    end;
}
