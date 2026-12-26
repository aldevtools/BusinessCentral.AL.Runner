codeunit 51231 "LWN Tests Two"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Pick')]
    procedure CardWithoutAPageType()
    var
        P: TestPage "LWN Card No Page Type";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ValueLongerThanTheRelatedField()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByLong.Lookup();
        Check(P.CByLong.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ConstantLongerThanTheRelatedField()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CLongConst.Lookup();
        Check(P.CLongConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure NoMatchingRowOK()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CNoMatch.Lookup();
        Check(P.CNoMatch.Value());
    end;

    [Test]
    [HandlerFunctions('PickCancel')]
    procedure NoMatchingRowCancel()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CNoMatch.Lookup();
        Check(P.CNoMatch.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ControlNotEditable()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CNotEditable.Lookup();
        Check(P.CNotEditable.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure TableFieldNotEditable()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CLockedField.Lookup();
        Check(P.CLockedField.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ControlNotEnabled()
    var
        P: TestPage "LWN Card Disabled";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure PageNotEditable()
    var
        P: TestPage "LWN Card Read Only";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('PickDrillDown')]
    procedure RelatedListIsDrillDown()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByDrillDown.Lookup();
        Check(P.CByDrillDown.Value());
    end;

    [Test]
    [HandlerFunctions('PickHiddenColumn')]
    procedure RelatedListIsHiddenColumn()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByHiddenColumn.Lookup();
        Check(P.CByHiddenColumn.Value());
    end;

    [Test]
    [HandlerFunctions('PickSystemPart')]
    procedure RelatedListIsSystemPart()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CBySystemPart.Lookup();
        Check(P.CBySystemPart.Value());
    end;

    [Test]
    [HandlerFunctions('PickCaption')]
    procedure RelatedListIsCaption()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByCaption.Lookup();
        Check(P.CByCaption.Value());
    end;

    [Test]
    [HandlerFunctions('PickAction')]
    procedure RelatedListIsAction()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByAction.Lookup();
        Check(P.CByAction.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure CardControlNotEditableFieldCondition()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByParentLocked.Lookup();
        Check(P.CByParentLocked.Value());
    end;

    [Test]
    [HandlerFunctions('PickParts')]
    procedure RelatedListIsParts()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByParts.Lookup();
        Check(P.CByParts.Value());
    end;

    [Test]
    [HandlerFunctions('PickShownPart')]
    procedure RelatedListIsShownPart()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByShownPart.Lookup();
        Check(P.CByShownPart.Value());
    end;

    [Test]
    [HandlerFunctions('PickShowCaption')]
    procedure RelatedListIsShowCaption()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByShowCaption.Lookup();
        Check(P.CByShowCaption.Value());
    end;

    [Test]
    [HandlerFunctions('PickShownColumn')]
    procedure RelatedListIsShownColumn()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByShownColumn.Lookup();
        Check(P.CByShownColumn.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure DialogControlNotEditable()
    var
        P: TestPage "LWN Dialog Locked";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByParentLocked.Lookup();
        Check(P.CByParentLocked.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FieldValueWithAmpersand()
    var
        P: TestPage "LWN Card Two";
    begin
        PrepareSpecial('R&D');
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByParent.Lookup();
        Check(P.CByParent.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FieldValueWithPipe()
    var
        P: TestPage "LWN Card Two";
    begin
        PrepareSpecial('P|2');
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByParent.Lookup();
        Check(P.CByParent.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FieldValueWithStar()
    var
        P: TestPage "LWN Card Two";
    begin
        PrepareSpecial('P*');
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByParent.Lookup();
        Check(P.CByParent.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FieldValueWithRange()
    var
        P: TestPage "LWN Card Two";
    begin
        PrepareSpecial('A..B');
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByParent.Lookup();
        Check(P.CByParent.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure TableFieldConstWithAmpersand()
    var
        P: TestPage "LWN Card Two";
    begin
        PrepareSpecial('R&D');
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByAmpConst.Lookup();
        Check(P.CByAmpConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ControlConstWithAmpersand()
    var
        P: TestPage "LWN Card Two";
    begin
        PrepareSpecial('R&D');
        P.OpenEdit();
        P.GoToKey('H1');
        P.CAmpConstControl.Lookup();
        Check(P.CAmpConstControl.Value());
    end;

    [Test]
    [HandlerFunctions('PickActFilter')]
    procedure ListActionChangesTheFilter()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByChangingAction.Lookup();
        Check(P.CByChangingAction.Value());
    end;

    [Test]
    [HandlerFunctions('PickCurrFilter')]
    procedure ListCurrRecordChangesTheFilter()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByChangingCurrent.Lookup();
        Check(P.CByChangingCurrent.Value());
    end;

    [Test]
    [HandlerFunctions('PickRecFilter')]
    procedure ListAfterGetRecordChangesTheFilter()
    var
        P: TestPage "LWN Card Two";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByChangingRecord.Lookup();
        Check(P.CByChangingRecord.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure TemporaryCard()
    var
        P: TestPage "LWN Card Temporary";
    begin
        Prepare();
        P.OpenNew();
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure StoredDialogOpenedForEdit()
    var
        P: TestPage "LWN Dialog Stored";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [ModalPageHandler]
    procedure Pick(var L: TestPage "LWN Child List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickCancel(var L: TestPage "LWN Child List")
    begin
        L.First();
        L.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure PickDrillDown(var L: TestPage "LWN DrillDown List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickHiddenColumn(var L: TestPage "LWN HiddenColumn List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickSystemPart(var L: TestPage "LWN SystemPart List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickCaption(var L: TestPage "LWN Caption List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickAction(var L: TestPage "LWN Action List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickActFilter(var L: TestPage "LWN ActFilter List")
    begin
        L.Widen.Invoke();
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickCurrFilter(var L: TestPage "LWN CurrFilter List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickRecFilter(var L: TestPage "LWN RecFilter List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    local procedure PrepareSpecial(ParentCode: Code[10])
    var
        Host: Record "LWN Host Two";
        Child: Record "LWN Child";
    begin
        Prepare();
        Host.Get('H1');
        Host."Parent Code" := ParentCode;
        Host.Modify();
        Child."Parent Code" := ParentCode;
        Child."Code" := 'S1';
        Child.Insert();
    end;

    local procedure Check(Value: Text)
    begin
        if Value <> '' then
            Error('picked %1', Value);
    end;

    local procedure Prepare()
    var
        Host: Record "LWN Host Two";
        Child: Record "LWN Child";
        DrillDown: Record "LWN DrillDown";
        HiddenColumn: Record "LWN HiddenColumn";
        SystemPart: Record "LWN SystemPart";
        Caption: Record "LWN Caption";
        Action: Record "LWN Action";
        ShownColumnRow: Record "LWN ShownColumn";
        ShowCaptionRow: Record "LWN ShowCaption";
        ShownPartRow: Record "LWN ShownPart";
        PartsRow: Record "LWN Parts";
        ActFilterRow: Record "LWN ActFilter";
        CurrFilterRow: Record "LWN CurrFilter";
        RecFilterRow: Record "LWN RecFilter";
    begin
        ActFilterRow.DeleteAll();
        ActFilterRow."Parent Code" := 'P2';
        ActFilterRow."Code" := 'B1';
        ActFilterRow.Insert();
        CurrFilterRow.DeleteAll();
        CurrFilterRow."Parent Code" := 'P2';
        CurrFilterRow."Code" := 'B1';
        CurrFilterRow.Insert();
        RecFilterRow.DeleteAll();
        RecFilterRow."Parent Code" := 'P2';
        RecFilterRow."Code" := 'B1';
        RecFilterRow.Insert();
        PartsRow.DeleteAll();
        PartsRow."Parent Code" := 'P2';
        PartsRow."Code" := 'B1';
        PartsRow.Insert();
        ShownPartRow.DeleteAll();
        ShownPartRow."Parent Code" := 'P2';
        ShownPartRow."Code" := 'B1';
        ShownPartRow.Insert();
        ShowCaptionRow.DeleteAll();
        ShowCaptionRow."Parent Code" := 'P2';
        ShowCaptionRow."Code" := 'B1';
        ShowCaptionRow.Insert();
        ShownColumnRow.DeleteAll();
        ShownColumnRow."Parent Code" := 'P2';
        ShownColumnRow."Code" := 'B1';
        ShownColumnRow.Insert();
        Child.DeleteAll();
        Child."Parent Code" := 'P2';
        Child."Code" := 'B1';
        Child.Insert();
        DrillDown.DeleteAll();
        HiddenColumn.DeleteAll();
        SystemPart.DeleteAll();
        Caption.DeleteAll();
        Action.DeleteAll();
        DrillDown."Parent Code" := 'P2';
        DrillDown."Code" := 'B1';
        DrillDown.Insert();
        HiddenColumn."Parent Code" := 'P2';
        HiddenColumn."Code" := 'B1';
        HiddenColumn.Insert();
        SystemPart."Parent Code" := 'P2';
        SystemPart."Code" := 'B1';
        SystemPart.Insert();
        Caption."Parent Code" := 'P2';
        Caption."Code" := 'B1';
        Caption.Insert();
        Action."Parent Code" := 'P2';
        Action."Code" := 'B1';
        Action.Insert();
        Host.DeleteAll();
        Host."No." := 'H1';
        Host."Parent Code" := 'P2';
        Host."Long Parent" := 'ABCDEFGHIJKL';
        Host.Insert();
    end;

    [ModalPageHandler]
    procedure PickParts(var L: TestPage "LWN Parts List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickShownPart(var L: TestPage "LWN ShownPart List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickShowCaption(var L: TestPage "LWN ShowCaption List")
    begin
        L.First();
        L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PickShownColumn(var L: TestPage "LWN ShownColumn List")
    begin
        L.First();
        L.OK().Invoke();
    end;
}
