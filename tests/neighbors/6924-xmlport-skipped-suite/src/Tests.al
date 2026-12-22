codeunit 50120 "NB SKS Tests"
{
    Subtype = Test;

    var
        L: Codeunit "NB SKS Log";
        WaldoXml: Label '<Root><Suite Code="S" Description="d" Dataset="ds1.yaml" Frequency="1" TestRunnerId="130451" TestType="1"><Line Cu="5" Description="l1" Dataset="ds1.yaml"/><Line Cu="5" Description="l2" Dataset="ds2.yaml"/><Line Cu="5" Description="l3" Dataset="ds3.yaml"/><Line Cu="5" Description="l4" Dataset="ds4.yaml"/><Line Cu="5" Description="l5" Dataset="ds5.yaml"/><Line Cu="5" Description="l6" Dataset="ds6.yaml"/><Line Cu="5" Description="l7" Dataset="ds7.yaml"/><Line Cu="5" Description="l8" Dataset="ds8.yaml"/><Line Cu="5" Description="l9" Dataset="ds9.yaml"/><Line Cu="5" Description="l10" Dataset="ds10.yaml"/></Suite></Root>', Locked = true;

    local procedure Source(Xml: Text; var Src: Record "NB SKS Src"; var InS: InStream)
    var
        OutS: OutStream;
    begin
        Src.DeleteAll();
        Src.Id := 1;
        Src.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Xml);
        Src.Insert();
        Src.CalcFields(Data);
        Src.Data.CreateInStream(InS, TextEncoding::UTF8);
    end;

    // KeySkip: the key trigger asks Skip for a stored suite; KeySkipAlways: it asks Skip for every suite.
    // BeforeInsert: 0 Skip, 1 BreakUnbound, 2 nothing (for a suite the key trigger saw stored).
    local procedure RunSuite(Xml: Text; KeySkip: Boolean; KeySkipAlways: Boolean; ChildSkip: Boolean; BeforeInsert: Option Skip,BreakUnbound,Nothing)
    var
        Imp: XmlPort "NB SKS Suite";
        Src: Record "NB SKS Src";
        InS: InStream;
    begin
        Source(Xml, Src, InS);
        Imp.SetCaller('app1', 'h1');
        Imp.SetKeySkip(KeySkip, KeySkipAlways);
        Imp.SetChildSkip(ChildSkip);
        Imp.SetBeforeInsert(BeforeInsert);
        Imp.SetSource(InS);
        Imp.Import();
    end;

    local procedure RunSuite(Xml: Text)
    var
        BeforeInsert: Option Skip,BreakUnbound,Nothing;
    begin
        RunSuite(Xml, true, false, true, BeforeInsert::Skip);
    end;

    local procedure RunPort(XmlportId: Integer; Xml: Text)
    var
        Src: Record "NB SKS Src";
        InS: InStream;
    begin
        Source(Xml, Src, InS);
        Xmlport.Import(XmlportId, InS);
    end;

    local procedure SuiteRows(): Text
    var
        Suite: Record "NB SKS Suite";
        Lang: Record "NB SKS Lang";
        Line: Record "NB SKS Line";
        Eval: Record "NB SKS Eval";
        Txt: Text;
    begin
        if Suite.FindSet() then
            repeat
                Txt += 'S' + L.SuiteRow(Suite) + ';';
            until Suite.Next() = 0;
        if Lang.FindSet() then
            repeat
                Txt += 'L' + Lang.SuiteCode + '/' + Lang.Tag + ';';
            until Lang.Next() = 0;
        if Line.FindSet() then
            repeat
                Txt += 'N' + Line.SuiteCode + '/' + Format(Line.LineNo) + '/' + Format(Line.Cu) + '/' + Line.Dataset + ';';
            until Line.Next() = 0;
        if Eval.FindSet() then
            repeat
                Txt += 'E' + Eval.SuiteCode + '/' + Format(Eval.LineNo) + '/' + Eval.Name + ';';
            until Eval.Next() = 0;
        exit(Txt);
    end;

    local procedure WipeSuites()
    var
        Suite: Record "NB SKS Suite";
        Lang: Record "NB SKS Lang";
        Line: Record "NB SKS Line";
        Eval: Record "NB SKS Eval";
    begin
        Suite.DeleteAll();
        Lang.DeleteAll();
        Line.DeleteAll();
        Eval.DeleteAll();
        L.Take();
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    // The pinned cell (corpus PR 1550, XpAutoUpdateAssign.al:1062-1076 Suite_SameAppSameHash_Skips): trace and rows.
    [Test]
    procedure Skips_SameAppSameHash()
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        L.Take();
        RunSuite('<Root><Suite Code="A" Description="db" Validation="true"><Language Tag="en"/><Line Cu="6"><Evaluator Name="e1"/></Line></Suite><Suite Code="B"><Line Cu="7"/></Suite></Root>');
        AreEqual('code:A////No/0;bi:A/db///Yes/0;code:B////No/0;bi:B//app1/h1/No/0;bm:B//app1/h1/No/7;am:B//app1/h1/No/7;', L.Take());
        AreEqual('SA/da/app1/h1/No/7;SB//app1/h1/No/7;NA/10000/5/;NB/10000/7/;', SuiteRows());
    end;

    // The skipped suite with one line and no grandchild row (the 8877 neighbor's shape).
    [Test]
    procedure Skips_OneLine()
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        L.Take();
        RunSuite('<Root><Suite Code="A" Description="db"><Line Cu="6"/></Suite></Root>');
        AreEqual('code:A////No/0;bi:A/db///No/0;', L.Take());
        AreEqual('SA/da/app1/h1/No/7;NA/10000/5/;', SuiteRows());
    end;

    // The reporter's shape (al-runner issue 6924): optional field attributes, ten lines with one codeunit, each its dataset.
    [Test]
    procedure Skips_TenLinesSameCu()
    begin
        WipeSuites();
        RunSuite(WaldoXml);
        L.Take();
        RunSuite(WaldoXml);
        AreEqual('code:S////No/0;bi:S/d///No/130451;', L.Take());
        AreEqual('SS/d/app1/h1/No/130451;NS/10000/5/ds1.yaml;NS/20000/5/ds2.yaml;NS/30000/5/ds3.yaml;NS/40000/5/ds4.yaml;NS/50000/5/ds5.yaml;NS/60000/5/ds6.yaml;NS/70000/5/ds7.yaml;NS/80000/5/ds8.yaml;NS/90000/5/ds9.yaml;NS/100000/5/ds10.yaml;', SuiteRows());
    end;

    // OnBeforeInsertRecord does not ask Skip after the key trigger's Skip: the first save inserts a stored key.
    [Test]
    procedure KeySkip_NoBeforeInsertSkip()
    var
        BeforeInsert: Option Skip,BreakUnbound,Nothing;
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        RunSuite('<Root><Suite Code="A" Description="db"><Line Cu="6"/></Suite></Root>', true, false, true, BeforeInsert::Nothing);
        AreEqual('', SuiteRows());
    end;

    // OnBeforeInsertRecord asks Skip, the key trigger does not.
    [Test]
    procedure BeforeInsertSkip_NoKeySkip()
    var
        BeforeInsert: Option Skip,BreakUnbound,Nothing;
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        RunSuite('<Root><Suite Code="A" Description="db"><Line Cu="6"/></Suite></Root>', false, false, true, BeforeInsert::Skip);
        AreEqual('', SuiteRows());
    end;

    // The child rows of the skipped suite are not skipped: a line is stored under it.
    [Test]
    procedure Skips_ChildStored()
    var
        BeforeInsert: Option Skip,BreakUnbound,Nothing;
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        RunSuite('<Root><Suite Code="A" Description="db"><Line Cu="6"/></Suite></Root>', true, false, false, BeforeInsert::Skip);
        AreEqual('', SuiteRows());
    end;

    // OnBeforeInsertRecord asks BreakUnbound, not Skip.
    [Test]
    procedure Skips_BeforeInsertBreakUnbound()
    var
        BeforeInsert: Option Skip,BreakUnbound,Nothing;
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        RunSuite('<Root><Suite Code="A" Description="db"><Line Cu="6"/></Suite></Root>', true, false, true, BeforeInsert::BreakUnbound);
        AreEqual('', SuiteRows());
    end;

    // The skipped suite's key is not stored.
    [Test]
    procedure Skips_NewRow()
    var
        BeforeInsert: Option Skip,BreakUnbound,Nothing;
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="db"><Line Cu="6"/></Suite></Root>', true, true, true, BeforeInsert::Skip);
        AreEqual('', SuiteRows());
    end;

    // The Skip comes from the trigger of a field attribute outside the key.
    [Test]
    procedure DescSkip_NotKey()
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        RunPort(Xmlport::"NB SKS DescSkip", '<Root><Suite Code="A" Description="db"><Line Cu="6"/></Suite></Root>');
        AreEqual('', SuiteRows());
    end;

    // The Skip comes from the trigger of the key field element, not a field attribute.
    [Test]
    procedure ElemKeySkip()
    begin
        WipeSuites();
        RunSuite('<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        RunPort(Xmlport::"NB SKS ElemKey", '<Root><Suite><Code>A</Code><Line Cu="6"/></Suite></Root>');
        AreEqual('', SuiteRows());
    end;

}

// Its own codeunit: it reads no state of the log codeunit, which the refused tests above leave behind.
codeunit 50121 "NB SKS Shape Tests"
{
    Subtype = Test;

    local procedure RunPort(XmlportId: Integer; Xml: Text)
    var
        Src: Record "NB SKS Src";
        OutS: OutStream;
        InS: InStream;
    begin
        Src.DeleteAll();
        Src.Id := 1;
        Src.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Xml);
        Src.Insert();
        Src.CalcFields(Data);
        Src.Data.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(XmlportId, InS);
    end;

    local procedure Rows(): Text
    var
        Suite: Record "NB SKS Suite";
        Line: Record "NB SKS Line";
        Txt: Text;
    begin
        if Suite.FindSet() then
            repeat
                Txt += 'S' + Suite.Code + '/' + Suite.Description + '/' + Suite.AppId + ';';
            until Suite.Next() = 0;
        if Line.FindSet() then
            repeat
                Txt += 'N' + Line.SuiteCode + '/' + Format(Line.LineNo) + '/' + Format(Line.Cu) + '/' + Line.Description + ';';
            until Line.Next() = 0;
        exit(Txt);
    end;

    // The suite element has a text element child, outside the measured shape (stored_again_assigned): the Line rows below it
    // keep main's path, and the suite's second save keeps main's refusal. Expected: the rows of the pinned shape.
    [Test]
    procedure Skips_TextChild_LineKeepsMain()
    var
        Suite: Record "NB SKS Suite";
        Line: Record "NB SKS Line";
    begin
        Suite.DeleteAll();
        Line.DeleteAll();
        RunPort(Xmlport::"NB SKS TextChild", '<Root><Suite Code="A" Description="da"><Line Cu="5"/></Suite></Root>');
        RunPort(Xmlport::"NB SKS TextChild", '<Root><Suite Code="A" Description="db"><Line Cu="6" Description="x"/></Suite></Root>');
        if Rows() <> 'SA/da/app1;NA/10000/5/;' then
            Error('rows <%1>', Rows());
    end;
}
