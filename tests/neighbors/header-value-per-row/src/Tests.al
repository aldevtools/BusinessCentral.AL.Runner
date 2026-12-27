codeunit 79700 "NB HV Tests"
{
    Subtype = Test;

    var
        Steps: Text;
        Got: Text;

    // The pinned shape: Next and Previous show the value of the row the page stands on.
    [Test]
    [HandlerFunctions('HCard')]
    procedure CardTempModalMoves()
    begin
        RunCard('moves');
        Same('10 10|20 20|30 30|20 20');
    end;

    [Test]
    [HandlerFunctions('HPlus')]
    procedure ListPlusTempModalMoves()
    begin
        Seed();
        RunPlus();
        Same('10 10|20 20|30 30|20 20');
    end;

    // Neighbors: each prints what it shows, so any difference from main is listed.
    [Test]
    [HandlerFunctions('HCard')]
    procedure ExpressionOverVariable()
    begin
        RunCard('expression');
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure PageFunction()
    begin
        RunCard('function');
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure IntegerVariable()
    begin
        RunCard('integer');
        Show();
    end;

    [Test]
    [HandlerFunctions('HExtd')]
    procedure PageExtensionRowTrigger()
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Got := '';
        Page.RunModal(Page::"NB HV Extd", P);
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure GoToKeyAfterMove()
    begin
        RunCard('gotokey');
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure AssertEqualsAfterNext()
    begin
        RunCard('assertequals');
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure FirstAfterMove()
    begin
        RunCard('first');
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure ActionWritesVariable()
    begin
        RunCard('actionwrite');
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure ActionWritesNothing()
    begin
        RunCard('actionnop');
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure SetValueIntoHeaderThenMoves()
    begin
        RunCard('sethv');
        Show();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure SetValueIntoOtherVariableThenNext()
    begin
        RunCard('settyped');
        Show();
    end;

    [Test]
    [HandlerFunctions('HWrites')]
    procedure FunctionWritesVariableOnRead()
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Got := '';
        Page.RunModal(Page::"NB HV Writes", P);
        Show();
    end;

    [Test]
    [HandlerFunctions('HList')]
    procedure ListTempModal()
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Got := '';
        Page.RunModal(Page::"NB HV List", P);
        Show();
    end;

    [Test]
    [HandlerFunctions('HSheet')]
    procedure WorksheetTempModal()
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Got := '';
        Page.RunModal(Page::"NB HV Sheet", P);
        Show();
    end;

    [Test]
    [HandlerFunctions('HPlain')]
    procedure CardWithoutRepeater()
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Got := '';
        Page.RunModal(Page::"NB HV Plain", P);
        Show();
    end;

    [Test]
    [HandlerFunctions('HCurr')]
    procedure CardWithAfterGetCurrRecord()
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Got := '';
        Page.RunModal(Page::"NB HV Curr", P);
        Show();
    end;

    [Test]
    [HandlerFunctions('HHost')]
    procedure CardWithPart()
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Got := '';
        Page.RunModal(Page::"NB HV Host", P);
        Show();
    end;

    [Test]
    [HandlerFunctions('HStored')]
    procedure StoredCardModal()
    begin
        Seed();
        Got := '';
        Page.RunModal(Page::"NB HV Stored");
        Show();
    end;

    [Test]
    procedure StoredCardOpenEdit()
    var
        P: TestPage "NB HV Stored";
    begin
        Seed();
        P.OpenEdit();
        Got := P.HV.Value() + ' ' + P.RV.Value();
        P.Next();
        Got += '|' + P.HV.Value() + ' ' + P.RV.Value();
        P.Next();
        Got += '|' + P.HV.Value() + ' ' + P.RV.Value();
        Show();
    end;

    local procedure RunCard(Which: Text)
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Steps := Which;
        Got := '';
        Page.RunModal(Page::"NB HV Card", P);
    end;

    local procedure RunPlus()
    var
        P: Record "NB HV Row" temporary;
    begin
        Fill(P);
        Got := '';
        Page.RunModal(Page::"NB HV Plus", P);
    end;

    [ModalPageHandler]
    procedure HCard(var P: TestPage "NB HV Card")
    begin
        case Steps of
            'moves':
                begin
                    Note(P.HV.Value() + ' ' + P.RV.Value());
                    P.Next();
                    Note(P.HV.Value() + ' ' + P.RV.Value());
                    P.Next();
                    Note(P.HV.Value() + ' ' + P.RV.Value());
                    P.Previous();
                    Note(P.HV.Value() + ' ' + P.RV.Value());
                end;
            'expression':
                begin
                    P.Next();
                    Note(P.HE.Value());
                end;
            'function':
                begin
                    P.Next();
                    Note(P.HF.Value());
                end;
            'integer':
                begin
                    P.Next();
                    Note(P.HI.Value());
                end;
            'gotokey':
                begin
                    P.Next();
                    P.GoToKey(20);
                    Note(P.HV.Value());
                    // OK right after GoToKey is refused on main: move once before the page closes.
                    P.Previous();
                end;
            'assertequals':
                begin
                    P.Next();
                    P.HV.AssertEquals('none');
                end;
            'first':
                begin
                    P.Next();
                    P.First();
                    Note(P.HV.Value());
                end;
            'actionwrite':
                begin
                    P.Next();
                    P.Write.Invoke();
                    Note(P.HV.Value());
                    P.Next();
                    Note(P.HV.Value());
                end;
            'actionnop':
                begin
                    P.Next();
                    P.Nop.Invoke();
                    Note(P.HV.Value());
                end;
            'sethv':
                begin
                    P.HV.SetValue('y');
                    Note(P.HV.Value());
                    P.Next();
                    Note(P.HV.Value());
                    P.Previous();
                    Note(P.HV.Value());
                end;
            'settyped':
                begin
                    P.Typed.SetValue('x');
                    P.Next();
                    Note(P.HV.Value() + ' ' + P.Typed.Value());
                end;
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HPlus(var P: TestPage "NB HV Plus")
    begin
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.Next();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.Next();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.Previous();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HExtd(var P: TestPage "NB HV Extd")
    begin
        P.Next();
        Note(P.HV.Value() + ' ' + P.EV.Value());
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HList(var P: TestPage "NB HV List")
    begin
        P.Next();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HSheet(var P: TestPage "NB HV Sheet")
    begin
        P.Next();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HPlain(var P: TestPage "NB HV Plain")
    begin
        P.Next();
        Note(P.HV.Value());
        P.Next();
        Note(P.HV.Value());
        P.Previous();
        Note(P.HV.Value());
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HCurr(var P: TestPage "NB HV Curr")
    begin
        P.Next();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HHost(var P: TestPage "NB HV Host")
    begin
        P.Next();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HWrites(var P: TestPage "NB HV Writes")
    begin
        P.Next();
        Note(P.HV.Value());
        Note(P.HW.Value());
        Note(P.HV.Value());
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HStored(var P: TestPage "NB HV Stored")
    begin
        P.Next();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.Next();
        Note(P.HV.Value() + ' ' + P.RV.Value());
        P.OK().Invoke();
    end;

    local procedure Fill(var P: Record "NB HV Row" temporary)
    var
        i: Integer;
    begin
        for i := 1 to 3 do begin
            P."Entry No." := i * 10;
            P.Insert();
        end;
        P.FindFirst();
    end;

    local procedure Seed()
    var
        R: Record "NB HV Row";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 3 do begin
            R."Entry No." := i * 10;
            R.Insert();
        end;
    end;

    local procedure Note(Value: Text)
    begin
        if Got <> '' then
            Got += '|';
        Got += Value;
    end;

    local procedure Show()
    begin
        Error('shows %1', Got);
    end;

    local procedure Same(Want: Text)
    begin
        if Got <> Want then
            Error('shows %1 want %2', Got, Want);
    end;
}
