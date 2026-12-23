codeunit 51230 "LWN Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FieldOfTheRecord()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByField.Lookup();
        Check(P.CByField.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure OneConstant()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ValueOrBlank()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByFilter.Lookup();
        Check(P.CByFilter.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ValidateTriggerOfTheField()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CValidated.Lookup();
        Check(P.CValidated.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure TwoConditions()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CTwoConditions.Lookup();
        Check(P.CTwoConditions.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ConstantOfAnIntegerField()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CConstOtherType.Lookup();
        Check(P.CConstOtherType.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FieldOfAnIntegerField()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CFieldOtherType.Lookup();
        Check(P.CFieldOtherType.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FilterOfTwoValues()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CFilterTwoValues.Lookup();
        Check(P.CFilterTwoValues.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FilterRange()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CFilterRange.Lookup();
        Check(P.CFilterRange.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FilterOfOneValue()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CFilterOneValue.Lookup();
        Check(P.CFilterOneValue.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ConstantBlank()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CConstBlank.Lookup();
        Check(P.CConstBlank.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ConditionalRelation()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CConditional.Lookup();
        Check(P.CConditional.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure RelationWithoutAField()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CNoFieldNamed.Lookup();
        Check(P.CNoFieldNamed.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ConditionOnTheLookedUpField()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CCodeConditionOnItself.Lookup();
        Check(P.CCodeConditionOnItself.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure HostValueOfTextType()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CTextValue.Lookup();
        Check(P.CTextValue.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure FieldThatHoldsAValue()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CByConst.SetValue('B2');
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure OnOpenPageSetsAFilter()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CFilteringOpen.Lookup();
        Check(P.CFilteringOpen.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure LookupPageThatIsEditable()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CEditable.Lookup();
        Check(P.CEditable.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure LookupPageWithAnotherTrigger()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CReadingRows.Lookup();
        Check(P.CReadingRows.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure LookupPageWithAView()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CViewed.Lookup();
        Check(P.CViewed.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ControlRelationWithALookupPageId()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenEdit();
        P.GoToKey('H1');
        P.CtlLookupPageId.Lookup();
        Check(P.CtlLookupPageId.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure CardOpenedInViewMode()
    var
        P: TestPage "LWN Card";
    begin
        Prepare();
        P.OpenView();
        P.GoToKey('H1');
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure ListHost()
    var
        P: TestPage "LWN Host List";
    begin
        Prepare();
        P.OpenEdit();
        P.First();
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure WorksheetHost()
    var
        P: TestPage "LWN Worksheet";
    begin
        Prepare();
        P.OpenEdit();
        P.First();
        P.CByConst.Lookup();
        Check(P.CByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick,ModalCard')]
    procedure CardRunModalByCode()
    begin
        Prepare();
        Page.RunModal(Page::"LWN Card");
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure VariableOfThePage()
    var
        P: TestPage "LWN Variables";
    begin
        Prepare();
        P.OpenEdit();
        P.VarByConst.Lookup();
        Check(P.VarByConst.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure VariableWithAPlainRelation()
    var
        P: TestPage "LWN Variables";
    begin
        Prepare();
        P.OpenEdit();
        P.VarPlain.Lookup();
        Check(P.VarPlain.Value());
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure VariableOfTextType()
    var
        P: TestPage "LWN Variables";
    begin
        Prepare();
        P.OpenEdit();
        P.VarText.Lookup();
        Check(P.VarText.Value());
    end;

    [ModalPageHandler]
    procedure ModalCard(var P: TestPage "LWN Card")
    begin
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

    local procedure Check(Value: Text)
    begin
        if Value <> '' then
            Error('picked %1', Value);
    end;

    local procedure Prepare()
    var
        Host: Record "LWN Host";
        Child: Record "LWN Child";
        ChildFilteringOpen: Record "LWN Child Filtering Open";
        ChildEditable: Record "LWN Child Editable";
        ChildReadingRows: Record "LWN Child Reading Rows";
        ChildViewed: Record "LWN Child Viewed";
    begin
        Child.DeleteAll();
        Child."Parent Code" := '';
        Child."Code" := 'N1';
        Child.Kind := 0;
        Child.Insert();
        Child."Parent Code" := 'P1';
        Child."Code" := 'A1';
        Child.Kind := 1;
        Child.Insert();
        Child."Parent Code" := 'P2';
        Child."Code" := 'B1';
        Child.Kind := 0;
        Child.Insert();
        Child."Parent Code" := 'P2';
        Child."Code" := 'B2';
        Child.Kind := 1;
        Child.Insert();
        ChildFilteringOpen.DeleteAll();
        ChildFilteringOpen."Parent Code" := '';
        ChildFilteringOpen."Code" := 'N1';
        ChildFilteringOpen.Kind := 0;
        ChildFilteringOpen.Insert();
        ChildFilteringOpen."Parent Code" := 'P1';
        ChildFilteringOpen."Code" := 'A1';
        ChildFilteringOpen.Kind := 1;
        ChildFilteringOpen.Insert();
        ChildFilteringOpen."Parent Code" := 'P2';
        ChildFilteringOpen."Code" := 'B1';
        ChildFilteringOpen.Kind := 0;
        ChildFilteringOpen.Insert();
        ChildFilteringOpen."Parent Code" := 'P2';
        ChildFilteringOpen."Code" := 'B2';
        ChildFilteringOpen.Kind := 1;
        ChildFilteringOpen.Insert();
        ChildEditable.DeleteAll();
        ChildEditable."Parent Code" := '';
        ChildEditable."Code" := 'N1';
        ChildEditable.Kind := 0;
        ChildEditable.Insert();
        ChildEditable."Parent Code" := 'P1';
        ChildEditable."Code" := 'A1';
        ChildEditable.Kind := 1;
        ChildEditable.Insert();
        ChildEditable."Parent Code" := 'P2';
        ChildEditable."Code" := 'B1';
        ChildEditable.Kind := 0;
        ChildEditable.Insert();
        ChildEditable."Parent Code" := 'P2';
        ChildEditable."Code" := 'B2';
        ChildEditable.Kind := 1;
        ChildEditable.Insert();
        ChildReadingRows.DeleteAll();
        ChildReadingRows."Parent Code" := '';
        ChildReadingRows."Code" := 'N1';
        ChildReadingRows.Kind := 0;
        ChildReadingRows.Insert();
        ChildReadingRows."Parent Code" := 'P1';
        ChildReadingRows."Code" := 'A1';
        ChildReadingRows.Kind := 1;
        ChildReadingRows.Insert();
        ChildReadingRows."Parent Code" := 'P2';
        ChildReadingRows."Code" := 'B1';
        ChildReadingRows.Kind := 0;
        ChildReadingRows.Insert();
        ChildReadingRows."Parent Code" := 'P2';
        ChildReadingRows."Code" := 'B2';
        ChildReadingRows.Kind := 1;
        ChildReadingRows.Insert();
        ChildViewed.DeleteAll();
        ChildViewed."Parent Code" := '';
        ChildViewed."Code" := 'N1';
        ChildViewed.Kind := 0;
        ChildViewed.Insert();
        ChildViewed."Parent Code" := 'P1';
        ChildViewed."Code" := 'A1';
        ChildViewed.Kind := 1;
        ChildViewed.Insert();
        ChildViewed."Parent Code" := 'P2';
        ChildViewed."Code" := 'B1';
        ChildViewed.Kind := 0;
        ChildViewed.Insert();
        ChildViewed."Parent Code" := 'P2';
        ChildViewed."Code" := 'B2';
        ChildViewed.Kind := 1;
        ChildViewed.Insert();
        Host.DeleteAll();
        Host."No." := 'H1';
        Host."Parent Code" := 'P1';
        Host.Insert();
    end;
}
