codeunit 52110 "NB11090 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB11090 Log";

    local procedure Start()
    var
        Loc: Record Location;
    begin
        Loc.SetFilter(Code, 'XPC*|XPB');
        Loc.DeleteAll(false);
        Log.Reset();
    end;

    local procedure Seed(CodeValue: Code[10]; NameValue: Text[100])
    var
        Loc: Record Location;
    begin
        Loc.Init();
        Loc.Code := CodeValue;
        Loc.Name := NameValue;
        Loc.Insert(false);
        Log.Reset();
    end;

    local procedure Done(Expected: Text)
    var
        Loc: Record Location;
        T: Text;
        Got: Text;
    begin
        Loc.SetFilter(Code, 'XPC*|XPB');
        if Loc.FindSet() then
            repeat
                T += Loc.Code + '|' + Loc.Name + '|' + Format(Loc."NB11090 Chain") + '|' + Format(Loc."NB11090 Chain X") + ' ; ';
            until Loc.Next() = 0;
        Got := StrSubstNo('OBS %1 STORED %2', Log.Dump(), T);
        if DelChr(Got, '>', ' ') <> Expected then
            Error('got %1, BC 28.5 gave %2', Got, Expected);
    end;

    [Test]
    procedure DirectInsert_chain1()
    var
        R: Record Location;
        M: Text;
    begin
        Start();
        M := 'chain1';
        R.Init(); R.Code := 'XPC1'; R.Validate(R.Name, 'CALLER'); Log.SetMode(M); R.Insert(true);
        Done('OBS BI r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## I r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## AI r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## chain1 rp=XPC1|CALLER|Yes ##  STORED XPC1|CALLER|0|0 ;');
    end;

    [Test]
    procedure DirectInsert_chain2()
    var
        R: Record Location;
        M: Text;
    begin
        Start();
        M := 'chain2';
        R.Init(); R.Code := 'XPC1'; R.Validate(R.Name, 'CALLER'); Log.SetMode(M); R.Insert(true);
        Done('OBS BI r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## I r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## AI r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## chain2 rp=XPC1|CALLER|Yes ##  STORED XPC1|CALLER|0|0 ;');
    end;

    [Test]
    procedure DirectInsert_chain3()
    var
        R: Record Location;
        M: Text;
    begin
        Start();
        M := 'chain3';
        R.Init(); R.Code := 'XPC1'; R.Validate(R.Name, 'CALLER'); Log.SetMode(M); R.Insert(true);
        Done('OBS BI r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## I r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## AI r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## chain3 V r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes xi=XPC1|CALLER|0 ri=1 ## chain2 rp=XPC1|CALLER|Yes ##  STORED XPC1|CALLER|0|0 ;');
    end;

    [Test]
    procedure DirectDelete_chain1()
    var
        R: Record Location;
        M: Text;
    begin
        Start();
        M := 'chain1';
        Seed('XPC1', 'CALLER'); R.Get('XPC1'); Log.SetMode(M); R.Delete(true);
        Done('OBS BD r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## D r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## AD r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## chain1 rp=XPC1|CALLER|Yes ##  STORED');
    end;

    [Test]
    procedure DirectDelete_chain2()
    var
        R: Record Location;
        M: Text;
    begin
        Start();
        M := 'chain2';
        Seed('XPC1', 'CALLER'); R.Get('XPC1'); Log.SetMode(M); R.Delete(true);
        Done('OBS BD r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## D r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## AD r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## chain2 rp=XPC1|CALLER|Yes ##  STORED');
    end;

    [Test]
    procedure DirectDelete_chain3()
    var
        R: Record Location;
        M: Text;
    begin
        Start();
        M := 'chain3';
        Seed('XPC1', 'CALLER'); R.Get('XPC1'); Log.SetMode(M); R.Delete(true);
        Done('OBS BD r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## D r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## AD r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes f=Yes rp=XPC1|CALLER|Yes ## chain3 V r=XPC1|CALLER|Yes x=XPC1|CALLER|Yes xi=XPC1|CALLER|0 ri=1 ## chain2 rp=XPC1|CALLER|Yes ##  STORED');
    end;

    [Test]
    procedure CardKeyName_chain1()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Name.SetValue('PAGE'); Card.Close();
        Done('OBS BI r=XPC1||Yes x=||Yes f=No rp=||Yes ## I r=XPC1||Yes x=||Yes f=No rp=||Yes ## AI r=XPC1||Yes x=||Yes f=No rp=||Yes ## chain1 rp=||Yes ##  STORED XPC1|PAGE|0|0 ;');
    end;

    [Test]
    procedure CardKeyName_chain2()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Name.SetValue('PAGE'); Card.Close();
        Done('OBS BI r=XPC1||Yes x=||Yes f=No rp=||Yes ## I r=XPC1||Yes x=||Yes f=No rp=||Yes ## AI r=XPC1||Yes x=||Yes f=No rp=||Yes ## chain2 rp=||Yes ##  STORED XPC1|PAGE|1|0 ;');
    end;

    [Test]
    procedure CardKeyName_chain3()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Name.SetValue('PAGE'); Card.Close();
        Done('OBS BI r=XPC1||Yes x=||Yes f=No rp=||Yes ## I r=XPC1||Yes x=||Yes f=No rp=||Yes ## AI r=XPC1||Yes x=||Yes f=No rp=||Yes ## chain3 V r=XPC1||Yes x=||Yes xi=||0 ri=1 ## chain2 rp=||Yes ##  STORED XPC1|PAGE|0|1 ;');
    end;

    [Test]
    procedure CardKeyClose_chain1()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1||Yes x=||Yes f=No rp=||Yes ## I r=XPC1||Yes x=||Yes f=No rp=||Yes ## AI r=XPC1||Yes x=||Yes f=No rp=||Yes ## chain1 rp=||Yes ##  STORED XPC1||0|0 ;');
    end;

    [Test]
    procedure CardKeyClose_chain2()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1||Yes x=||Yes f=No rp=||Yes ## I r=XPC1||Yes x=||Yes f=No rp=||Yes ## AI r=XPC1||Yes x=||Yes f=No rp=||Yes ## chain2 rp=||Yes ##  STORED XPC1||0|0 ;');
    end;

    [Test]
    procedure CardKeyClose_chain3()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1||Yes x=||Yes f=No rp=||Yes ## I r=XPC1||Yes x=||Yes f=No rp=||Yes ## AI r=XPC1||Yes x=||Yes f=No rp=||Yes ## chain3 V r=XPC1||Yes x=||Yes xi=||0 ri=1 ## chain2 rp=||Yes ##  STORED XPC1||0|0 ;');
    end;

    [Test]
    procedure ListNew_chain1()
    var
        List: TestPage "NB11090 List";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Seed('XPC1', 'ONE'); Log.SetMode(M); List.OpenEdit(); List.GoToKey('XPC1'); List.New(); List.Code.SetValue('XPC2'); List.Name.SetValue('PAGE'); List.Close();
        Done('OBS BI r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## I r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## AI r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## chain1 rp=XPC1|ONE|Yes ##  STORED XPC1|ONE|0|0 ; XPC2|PAGE|0|0 ;');
    end;

    [Test]
    procedure ListNew_chain2()
    var
        List: TestPage "NB11090 List";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Seed('XPC1', 'ONE'); Log.SetMode(M); List.OpenEdit(); List.GoToKey('XPC1'); List.New(); List.Code.SetValue('XPC2'); List.Name.SetValue('PAGE'); List.Close();
        Done('OBS BI r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## I r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## AI r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## chain2 rp=XPC1|ONE|Yes ##  STORED XPC1|ONE|0|0 ; XPC2|PAGE|1|0 ;');
    end;

    [Test]
    procedure ListNew_chain3()
    var
        List: TestPage "NB11090 List";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Seed('XPC1', 'ONE'); Log.SetMode(M); List.OpenEdit(); List.GoToKey('XPC1'); List.New(); List.Code.SetValue('XPC2'); List.Name.SetValue('PAGE'); List.Close();
        Done('OBS BI r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## I r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## AI r=XPC2||Yes x=XPC1|ONE|Yes f=No rp=XPC1|ONE|Yes ## chain3 V r=XPC2||Yes x=XPC1|ONE|Yes xi=XPC1|ONE|0 ri=1 ## chain2 rp=XPC1|ONE|Yes ##  STORED XPC1|ONE|0|0 ; XPC2|PAGE|0|1 ;');
    end;

    [Test]
    procedure CardDef_chain1()
    var
        Card: TestPage "NB11090 Card Def";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## I r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## AI r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## chain1 rp=|DEF|Yes ##  STORED XPC1|DEF|0|0 ;');
    end;

    [Test]
    procedure CardDef_chain2()
    var
        Card: TestPage "NB11090 Card Def";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## I r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## AI r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## chain2 rp=|DEF|Yes ##  STORED XPC1|DEF|0|0 ;');
    end;

    [Test]
    procedure CardDef_chain3()
    var
        Card: TestPage "NB11090 Card Def";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## I r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## AI r=XPC1|DEF|Yes x=|DEF|Yes f=No rp=|DEF|Yes ## chain3 V r=XPC1|DEF|Yes x=|DEF|Yes xi=|DEF|0 ri=1 ## chain2 rp=|DEF|Yes ##  STORED XPC1|DEF|0|0 ;');
    end;

    [Test]
    procedure CardSelf_chain1()
    var
        Card: TestPage "NB11090 Card Self";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## I r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## AI r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## chain1 rp=XPC1|SELF|Yes ##  STORED XPC1|SELF|0|0 ;');
    end;

    [Test]
    procedure CardSelf_chain2()
    var
        Card: TestPage "NB11090 Card Self";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## I r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## AI r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## chain2 rp=XPC1|SELF|Yes ##  STORED XPC1|SELF|0|0 ;');
    end;

    [Test]
    procedure CardSelf_chain3()
    var
        Card: TestPage "NB11090 Card Self";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Log.SetMode(M); Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        Done('OBS BI r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## I r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## AI r=XPC1|SELF|Yes x=XPC1|SELF|Yes f=Yes rp=XPC1|SELF|Yes ## chain3 V r=XPC1|SELF|Yes x=XPC1|SELF|Yes xi=XPC1|SELF|0 ri=1 ## chain2 rp=XPC1|SELF|Yes ##  STORED XPC1|SELF|0|0 ;');
    end;

    [Test]
    procedure CardActionInsert_chain1()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.InsertWithCode.Invoke(); Card.Close();
        Done('OBS BI r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## I r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## AI r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## chain1 rp=XPB|ACT|Yes ##  STORED XPB|ACT|0|0 ; XPC1|ONE|0|0 ;');
    end;

    [Test]
    procedure CardActionInsert_chain2()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.InsertWithCode.Invoke(); Card.Close();
        Done('OBS BI r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## I r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## AI r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## chain2 rp=XPB|ACT|Yes ##  STORED XPB|ACT|0|0 ; XPC1|ONE|0|0 ;');
    end;

    [Test]
    procedure CardActionInsert_chain3()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.InsertWithCode.Invoke(); Card.Close();
        Done('OBS BI r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## I r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## AI r=XPB|ACT|Yes x=XPB|ACT|Yes f=Yes rp=XPB|ACT|Yes ## chain3 V r=XPB|ACT|Yes x=XPB|ACT|Yes xi=XPB|ACT|0 ri=1 ## chain2 rp=XPB|ACT|Yes ##  STORED XPB|ACT|0|0 ; XPC1|ONE|0|0 ;');
    end;

    [Test]
    procedure CardActionDelete_chain1()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.DeleteTrue.Invoke();
        Done('OBS BD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## D r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## AD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## chain1 rp=XPC1|ONE|Yes ##  STORED');
    end;

    [Test]
    procedure CardActionDelete_chain2()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.DeleteTrue.Invoke();
        Done('OBS BD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## D r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## AD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## chain2 rp=XPC1|ONE|Yes ##  STORED');
    end;

    [Test]
    procedure CardActionDelete_chain3()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.DeleteTrue.Invoke();
        Done('OBS BD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## D r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## AD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## chain3 V r=XPC1|ONE|Yes x=XPC1|ONE|Yes xi=XPC1|ONE|0 ri=1 ## chain2 rp=XPC1|ONE|Yes ##  STORED');
    end;

    [Test]
    procedure CardActionDeleteEdited_chain1()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.Name.SetValue('EDITED'); Card.DeleteTrue.Invoke();
        Done('OBS BD r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## D r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## AD r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## chain1 rp=XPC1|EDITED|Yes ##  STORED');
    end;

    [Test]
    procedure CardActionDeleteEdited_chain2()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.Name.SetValue('EDITED'); Card.DeleteTrue.Invoke();
        Done('OBS BD r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## D r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## AD r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## chain2 rp=XPC1|EDITED|Yes ##  STORED');
    end;

    [Test]
    procedure CardActionDeleteEdited_chain3()
    var
        Card: TestPage "NB11090 Card";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Seed('XPC1', 'ONE'); Log.SetMode(M); Card.OpenEdit(); Card.GoToKey('XPC1'); Card.Name.SetValue('EDITED'); Card.DeleteTrue.Invoke();
        Done('OBS BD r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## D r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## AD r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes f=Yes rp=XPC1|EDITED|Yes ## chain3 V r=XPC1|EDITED|Yes x=XPC1|EDITED|Yes xi=XPC1|EDITED|0 ri=1 ## chain2 rp=XPC1|EDITED|Yes ##  STORED');
    end;

    [Test]
    procedure ListActionDelete_chain1()
    var
        List: TestPage "NB11090 List";
        M: Text;
    begin
        Start();
        M := 'chain1';
        Seed('XPC1', 'ONE'); Log.SetMode(M); List.OpenEdit(); List.GoToKey('XPC1'); List.DeleteTrue.Invoke(); List.Close();
        Done('OBS BD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## D r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## AD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## chain1 rp=XPC1|ONE|Yes ##  STORED');
    end;

    [Test]
    procedure ListActionDelete_chain2()
    var
        List: TestPage "NB11090 List";
        M: Text;
    begin
        Start();
        M := 'chain2';
        Seed('XPC1', 'ONE'); Log.SetMode(M); List.OpenEdit(); List.GoToKey('XPC1'); List.DeleteTrue.Invoke(); List.Close();
        Done('OBS BD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## D r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## AD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## chain2 rp=XPC1|ONE|Yes ##  STORED');
    end;

    [Test]
    procedure ListActionDelete_chain3()
    var
        List: TestPage "NB11090 List";
        M: Text;
    begin
        Start();
        M := 'chain3';
        Seed('XPC1', 'ONE'); Log.SetMode(M); List.OpenEdit(); List.GoToKey('XPC1'); List.DeleteTrue.Invoke(); List.Close();
        Done('OBS BD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## D r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## AD r=XPC1|ONE|Yes x=XPC1|ONE|Yes f=Yes rp=XPC1|ONE|Yes ## chain3 V r=XPC1|ONE|Yes x=XPC1|ONE|Yes xi=XPC1|ONE|0 ri=1 ## chain2 rp=XPC1|ONE|Yes ##  STORED');
    end;

}