codeunit 52119 "R6 Tests"
{
    Subtype = Test;

    [Test]
    procedure KeyCode()
    var
        R: Record "R6 Code Row";
        C: TestPage "R6 Code Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure KeyDate()
    var
        R: Record "R6 Date Row";
        C: TestPage "R6 Date Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure KeyComposite()
    var
        R: Record "R6 Pair Row";
        C: TestPage "R6 Pair Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure FlagInPrimaryKey()
    var
        R: Record "R6 Flagkey Row";
        C: TestPage "R6 Flagkey Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure FieldOfTableExtension()
    var
        R: Record "R6 Base Row";
        C: TestPage "R6 Ext Field Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure FieldIsAFlowField()
    var
        R: Record "R6 Flow Row";
        C: TestPage "R6 Flow Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure WlSetRange()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.WlSetRange.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure WlModifyTxt()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.WlModifyTxt.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdModifyAfterFindFirst()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdModifyAfterFindFirst.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdModifyAfterGet()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdModifyAfterGet.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdModifyAfterNext()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdModifyAfterNext.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdFlagFalseModify()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdFlagFalseModify.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdUpdateAfterGet()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdUpdateAfterGet.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdModifyThenUpdate()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdModifyThenUpdate.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdFindFirstBeforeSetRange()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdFindFirstBeforeSetRange.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdSetRangeTwice()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdSetRangeTwice.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OrdFindFirstFindLast()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OrdFindFirstFindLast.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure RefRoundTrip()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.RefRoundTrip.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CallSetRange()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.CallSetRange.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CallSetRangeBare()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.CallSetRangeBare.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CallTwice()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.CallTwice.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Loop()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Loop.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure VarText()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.VarText.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure VarOption()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.VarOption.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure VarInteger()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.VarInteger.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure VarFormatted()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.VarFormatted.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure VarReadOnly()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.VarReadOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdOnly()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdFindFirst()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdFindFirst.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdFindLast()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdFindLast.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdNext()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdNext.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdGetOne()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdGetOne.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdGetMissing()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdGetMissing.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdModifyTxt()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdModifyTxt.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdUpdate()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdUpdate.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdSetFilter()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdSetFilter.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdRange()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdRange.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObserveRead()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveRead.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObserveWritesField()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveWritesField.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObserveInserts()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveInserts.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObserveOtherText()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveOtherText.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObserveSetRange()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveSetRange.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObserveCodeunitRun()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveCodeunitRun.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObserveRecursive()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveRecursive.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObserveDeepChain()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveDeepChain.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    [HandlerFunctions('MessageHandlerR6')]
    procedure ObserveMessage()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ObserveMessage.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [MessageHandler]
    procedure MessageHandlerR6(Msg: Text[1024])
    begin
    end;

    [Test]
    procedure MatchOnlyBeforeStart()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.SeedMatchBefore();
        C.OpenView();
        C.GoToKey(3);
        C.WlSetRange.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure NoMatchingRow()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.SeedNoMatch();
        C.OpenView();
        C.WlSetRange.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prop_InsertAllowedFalse()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Prop InsertAllowedFalse";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prop_ModifyAllowedFalse()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Prop ModifyAllowedFalse";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prop_DeleteAllowedFalse()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Prop DeleteAllowedFalse";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prop_DelayedInsertTrue()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Prop DelayedInsertTrue";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prop_AutoSplitKeyTrue()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Prop AutoSplitKeyTrue";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prop_SourceTableViewSorting()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Prop SourceTableViewSorting";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prop_SourceTableViewWhere()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Prop SourceTableViewWhere";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prop_EditableFalse()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Prop EditableFalse";
    begin
        R.Seed();
        C.OpenView();
        C.SetFlagAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ExtTrigger_BeforeEmpty()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Ext Card";
    begin
        R.Seed();
        C.OpenView();
        C.BeforeEmptyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ExtTrigger_BeforeDeleteNext()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Ext Card";
    begin
        R.Seed();
        C.OpenView();
        C.BeforeDeleteNextAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ExtTrigger_BeforeSetRangeFalse()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Ext Card";
    begin
        R.Seed();
        C.OpenView();
        C.BeforeSetRangeFalseAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ExtTrigger_AfterEmpty()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Ext Card";
    begin
        R.Seed();
        C.OpenView();
        C.AfterEmptyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ExtTrigger_AfterDeleteNext()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Ext Card";
    begin
        R.Seed();
        C.OpenView();
        C.AfterDeleteNextAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ExtTrigger_AfterModify()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Ext Card";
    begin
        R.Seed();
        C.OpenView();
        C.AfterModifyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52120 "R6 Key Tests"
{
    Subtype = Test;

    [Test]
    procedure VarKey()
    var
        R: Record "R6 Row";
        C: TestPage "R6 Card";
    begin
        R.Seed();
        C.OpenView();
        C.VarKey.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}
