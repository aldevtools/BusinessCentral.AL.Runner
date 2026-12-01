// Review round 1 of the runner pull request for issue 6924: which child rows hold their OnAfterInitRecord Skip.
// Its own codeunit: it reads no state of the log codeunit, which the refused tests of the others leave behind.
codeunit 50122 "NB SKS Hold Tests"
{
    Subtype = Test;

    var
        L: Codeunit "NB SKS Log";
        First: Label '<Root><Suite Code="A" Description="da"><Line LineNo="10000" Cu="5"/></Suite></Root>', Locked = true;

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

    local procedure RunPort(XmlportId: Integer; Xml: Text)
    var
        Src: Record "NB SKS Src";
        InS: InStream;
    begin
        Source(Xml, Src, InS);
        Xmlport.Import(XmlportId, InS);
    end;

    local procedure RunChildTrig(Mode: Option Log,Break,Quit,LaterBreak; Xml: Text)
    var
        Imp: XmlPort "NB SKS ChildTrig";
        Src: Record "NB SKS Src";
        InS: InStream;
    begin
        Source(Xml, Src, InS);
        Imp.SetMode(Mode);
        Imp.SetSource(InS);
        Imp.Import();
    end;

    local procedure Wipe()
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

    local procedure Rows(): Text
    var
        Suite: Record "NB SKS Suite";
        Lang: Record "NB SKS Lang";
        Line: Record "NB SKS Line";
        Eval: Record "NB SKS Eval";
        Txt: Text;
    begin
        if Suite.FindSet() then
            repeat
                Txt += 'S' + Suite.Code + '/' + Suite.Description + '/' + Suite.AppId + ';';
            until Suite.Next() = 0;
        if Lang.FindSet() then
            repeat
                Txt += 'L' + Lang.SuiteCode + '/' + Lang.Tag + ';';
            until Lang.Next() = 0;
        if Line.FindSet() then
            repeat
                Txt += 'N' + Line.SuiteCode + '/' + Format(Line.LineNo) + '/' + Format(Line.Cu) + ';';
            until Line.Next() = 0;
        if Eval.FindSet() then
            repeat
                Txt += 'E' + Eval.SuiteCode + '/' + Format(Eval.LineNo) + '/' + Eval.Name + ';';
            until Eval.Next() = 0;
        exit(Txt);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    // The skipped Language row's key is stored already (the first import had it): the row stays as it was (corpus PR 1765,
    // XpAutoUpdateAssign.al:2114 SkipChild_LangKeyStored).
    [Test]
    procedure Skips_LangKeyStored()
    begin
        Wipe();
        RunPort(Xmlport::"NB SKS Quiet", '<Root><Suite Code="A" Description="da"><Language Tag="en"/><Line LineNo="10000" Cu="5"/></Suite></Root>');
        RunPort(Xmlport::"NB SKS Quiet", '<Root><Suite Code="A" Description="db"><Language Tag="en"/><Line LineNo="20000" Cu="6"/></Suite></Root>');
        AreEqual('SA/da/app1;LA/en;NA/10000/5;', Rows());
    end;

    // The skipped leaf Line row is UseTemporary: nothing of it (corpus PR 1765, :2144 SkipChild_TempLang, measured on Language).
    [Test]
    procedure Skips_TempLeafChild()
    begin
        Wipe();
        RunPort(Xmlport::"NB SKS TempLeaf", First);
        RunPort(Xmlport::"NB SKS TempLeaf", '<Root><Suite Code="A" Description="db"><Line LineNo="20000" Cu="6"/></Suite></Root>');
        AreEqual('SA/da/app1;', Rows());
    end;

    // The skipped leaf Line row has AutoReplace: nothing of it (corpus PR 1765, :2176 SkipChild_ReplLang_NewKey, on Language).
    [Test]
    procedure Skips_AutoReplaceLeafChild()
    begin
        Wipe();
        RunPort(Xmlport::"NB SKS ReplLeaf", First);
        RunPort(Xmlport::"NB SKS ReplLeaf", '<Root><Suite Code="A" Description="db"><Line LineNo="20000" Cu="6"/></Suite></Root>');
        AreEqual('SA/da/app1;NA/10000/5;', Rows());
    end;

    // A text attribute trigger of the skipped Line row would ask Break: it never runs, suite B is imported (corpus PR 1765,
    // :2292 SkipChild_LangTagBreak, on Language).
    [Test]
    procedure Skips_ChildTextAttrBreak()
    var
        Mode: Option Log,Break,Quit,LaterBreak;
    begin
        Wipe();
        RunChildTrig(Mode::Log, First);
        RunChildTrig(Mode::Break, '<Root><Suite Code="A" Description="db"><Line Note="n" LineNo="20000" Cu="6"/></Suite><Suite Code="B"><Line LineNo="10000" Cu="7"/></Suite></Root>');
        AreEqual('SA/da/app1;SB//app1;NA/10000/5;NB/10000/7;', Rows());
    end;

    // A text attribute trigger of the skipped Line row would ask Quit: it never runs (corpus PR 1765, :2344 SkipChild_LangTagQuit).
    [Test]
    procedure Skips_ChildTextAttrQuit()
    var
        Mode: Option Log,Break,Quit,LaterBreak;
    begin
        Wipe();
        RunChildTrig(Mode::Log, First);
        RunChildTrig(Mode::Quit, '<Root><Suite Code="A" Description="db"><Line Note="n" LineNo="20000" Cu="6"/></Suite><Suite Code="B"><Line LineNo="10000" Cu="7"/></Suite></Root>');
        AreEqual('SA/da/app1;SB//app1;NA/10000/5;NB/10000/7;', Rows());
    end;

    // The skipped Line row's triggers would log: none runs, the row is not stored (corpus PR 1765, :2068 SkipChild_TriggersLog).
    [Test]
    procedure Skips_ChildTriggersLog()
    var
        Mode: Option Log,Break,Quit,LaterBreak;
    begin
        Wipe();
        RunChildTrig(Mode::Log, First);
        L.Take();
        RunChildTrig(Mode::Log, '<Root><Suite Code="A" Description="db"><Line Note="n" LineNo="20000" Cu="6"/></Suite></Root>');
        AreEqual('', L.Take());
        AreEqual('SA/da/app1;NA/10000/5;', Rows());
    end;

    // An Evaluator row right below the skipped suite with a SourceTableView const: nothing of it (corpus PR 1765, :2087
    // SkipChild_SuiteEvaluator).
    [Test]
    procedure Skips_SuiteEvaluator()
    begin
        Wipe();
        RunPort(Xmlport::"NB SKS SuiteEval", '<Root><Suite Code="A" Description="da"/></Root>');
        RunPort(Xmlport::"NB SKS SuiteEval", '<Root><Suite Code="A" Description="db"><Evaluator Name="e0"/></Suite></Root>');
        AreEqual('SA/da/app1;', Rows());
    end;
}

// Its own codeunit: a test of the codeunit above that main refuses mid-run would leave main's runs of this one not run.
codeunit 50123 "NB SKS Hold Break Tests"
{
    Subtype = Test;

    var
        L: Codeunit "NB SKS Log";
        First: Label '<Root><Suite Code="A" Description="da"><Line LineNo="10000" Cu="5"/></Suite></Root>', Locked = true;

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

    local procedure RunPort(XmlportId: Integer; Xml: Text)
    var
        Src: Record "NB SKS Src";
        InS: InStream;
    begin
        Source(Xml, Src, InS);
        Xmlport.Import(XmlportId, InS);
    end;

    local procedure RunChildTrig(Mode: Option Log,Break,Quit,LaterBreak; Xml: Text)
    var
        Imp: XmlPort "NB SKS ChildTrig";
        Src: Record "NB SKS Src";
        InS: InStream;
    begin
        Source(Xml, Src, InS);
        Imp.SetMode(Mode);
        Imp.SetSource(InS);
        Imp.Import();
    end;

    local procedure Wipe()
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

    local procedure Rows(): Text
    var
        Suite: Record "NB SKS Suite";
        Lang: Record "NB SKS Lang";
        Line: Record "NB SKS Line";
        Eval: Record "NB SKS Eval";
        Txt: Text;
    begin
        if Suite.FindSet() then
            repeat
                Txt += 'S' + Suite.Code + '/' + Suite.Description + '/' + Suite.AppId + ';';
            until Suite.Next() = 0;
        if Lang.FindSet() then
            repeat
                Txt += 'L' + Lang.SuiteCode + '/' + Lang.Tag + ';';
            until Lang.Next() = 0;
        if Line.FindSet() then
            repeat
                Txt += 'N' + Line.SuiteCode + '/' + Format(Line.LineNo) + '/' + Format(Line.Cu) + ';';
            until Line.Next() = 0;
        if Eval.FindSet() then
            repeat
                Txt += 'E' + Eval.SuiteCode + '/' + Format(Eval.LineNo) + '/' + Eval.Name + ';';
            until Eval.Next() = 0;
        exit(Txt);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    // The skipped Language row is not stored (corpus PR 1765, :2068); then the OnBeforeInsertRecord of a Line that is not
    // skipped ends the import before the suite's second save (P112_Import_Break).
    [Test]
    procedure Skips_LaterChildBreak()
    var
        Mode: Option Log,Break,Quit,LaterBreak;
    begin
        Wipe();
        RunChildTrig(Mode::Log, First);
        RunChildTrig(Mode::LaterBreak, '<Root><Suite Code="A" Description="db"><Language Tag="en"/><Line LineNo="20000" Cu="6"/></Suite></Root>');
        AreEqual('SA/da/app1;NA/10000/5;', Rows());
    end;
}

// Its own codeunit: main refuses it mid-run, which would mark main's later runs of the same codeunit.
codeunit 50124 "NB SKS Hold Quiet Tests"
{
    Subtype = Test;

    var
        L: Codeunit "NB SKS Log";
        First: Label '<Root><Suite Code="A" Description="da"><Line LineNo="10000" Cu="5"/></Suite></Root>', Locked = true;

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

    local procedure RunPort(XmlportId: Integer; Xml: Text)
    var
        Src: Record "NB SKS Src";
        InS: InStream;
    begin
        Source(Xml, Src, InS);
        Xmlport.Import(XmlportId, InS);
    end;

    local procedure RunChildTrig(Mode: Option Log,Break,Quit,LaterBreak; Xml: Text)
    var
        Imp: XmlPort "NB SKS ChildTrig";
        Src: Record "NB SKS Src";
        InS: InStream;
    begin
        Source(Xml, Src, InS);
        Imp.SetMode(Mode);
        Imp.SetSource(InS);
        Imp.Import();
    end;

    local procedure Wipe()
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

    local procedure Rows(): Text
    var
        Suite: Record "NB SKS Suite";
        Lang: Record "NB SKS Lang";
        Line: Record "NB SKS Line";
        Eval: Record "NB SKS Eval";
        Txt: Text;
    begin
        if Suite.FindSet() then
            repeat
                Txt += 'S' + Suite.Code + '/' + Suite.Description + '/' + Suite.AppId + ';';
            until Suite.Next() = 0;
        if Lang.FindSet() then
            repeat
                Txt += 'L' + Lang.SuiteCode + '/' + Lang.Tag + ';';
            until Lang.Next() = 0;
        if Line.FindSet() then
            repeat
                Txt += 'N' + Line.SuiteCode + '/' + Format(Line.LineNo) + '/' + Format(Line.Cu) + ';';
            until Line.Next() = 0;
        if Eval.FindSet() then
            repeat
                Txt += 'E' + Eval.SuiteCode + '/' + Format(Eval.LineNo) + '/' + Eval.Name + ';';
            until Eval.Next() = 0;
        exit(Txt);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    // The pinned cell (corpus PR 1550, XpAutoUpdateAssign.al:1062-1076 Suite_SameAppSameHash_Skips) with child rows that
    // have no trigger but OnAfterInitRecord: no Language, Line or Evaluator row of the skipped suite, suite B stored.
    [Test]
    procedure Hold_QuietChildren()
    begin
        Wipe();
        RunPort(Xmlport::"NB SKS Quiet", First);
        RunPort(Xmlport::"NB SKS Quiet", '<Root><Suite Code="A" Description="db"><Language Tag="en"/><Line LineNo="20000" Cu="6"><Evaluator Name="e1"/></Line></Suite><Suite Code="B"><Line LineNo="10000" Cu="7"/></Suite></Root>');
        AreEqual('SA/da/app1;SB//app1;NA/10000/5;NB/10000/7;', Rows());
    end;
}
