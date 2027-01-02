codeunit 50112 "FGP Group 1 After"
{
    Subtype = Test;

    trigger OnRun()
    begin
        Cells.OtherVariableReads();
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure Zero()
    begin
        Cells.Go('Zero', Mode());
    end;

    [Test]
    [HandlerFunctions('ListClose')]
    procedure ZeroClose()
    begin
        Cells.Go('ZeroClose', Mode());
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure ZeroHidden()
    begin
        Cells.Go('ZeroHidden', Mode());
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure Id()
    begin
        Cells.Go('Id', Mode());
    end;

    [Test]
    [HandlerFunctions('ListClose')]
    procedure IdClose()
    begin
        Cells.Go('IdClose', Mode());
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure IdHidden()
    begin
        Cells.Go('IdHidden', Mode());
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure Variable()
    begin
        Cells.Go('Var', Mode());
    end;

    [Test]
    [HandlerFunctions('ListClose')]
    procedure VariableClose()
    begin
        Cells.Go('VarClose', Mode());
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure VariableHidden()
    begin
        Cells.Go('VarHidden', Mode());
    end;

    [Test]
    [HandlerFunctions('EdCancel')]
    procedure IdEd()
    begin
        Cells.Go('IdEd', Mode());
    end;

    [Test]
    [HandlerFunctions('EdCancel')]
    procedure IdEdHidden()
    begin
        Cells.Go('IdEdHidden', Mode());
    end;

    [Test]
    [HandlerFunctions('NoInsCancel')]
    procedure IdNoIns()
    begin
        Cells.Go('IdNoIns', Mode());
    end;

    [Test]
    [HandlerFunctions('CardCancel')]
    procedure IdCard()
    begin
        Cells.Go('IdCard', Mode());
    end;

    [Test]
    [HandlerFunctions('CardCancel')]
    procedure IdCardHidden()
    begin
        Cells.Go('IdCardHidden', Mode());
    end;

    [Test]
    [HandlerFunctions('WsOK')]
    procedure IdWsOK()
    begin
        Cells.Go('IdWsOK', Mode());
    end;

    [Test]
    [HandlerFunctions('WsCancel')]
    procedure IdWsCancel()
    begin
        Cells.Go('IdWsCancel', Mode());
    end;

    [Test]
    [HandlerFunctions('TempCancel')]
    procedure IdTemp()
    begin
        Cells.Go('IdTemp', Mode());
    end;

    [Test]
    [HandlerFunctions('EdOK')]
    procedure StmtEd()
    begin
        Cells.Go('StmtEd', Mode());
    end;

    [Test]
    [HandlerFunctions('WsOK')]
    procedure StmtWs()
    begin
        Cells.Go('StmtWs', Mode());
    end;

    [Test]
    [HandlerFunctions('EdOK')]
    procedure StmtEdHidden()
    begin
        Cells.Go('StmtEdHidden', Mode());
    end;

    [Test]
    [HandlerFunctions('CardOK')]
    procedure StmtCardOK()
    begin
        Cells.Go('StmtCardOK', Mode());
    end;

    [Test]
    procedure TrapEd()
    begin
        Cells.Go('TrapEd', Mode());
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "FGP List")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ListClose(var P: TestPage "FGP List")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Close();
    end;

    [ModalPageHandler]
    procedure EdCancel(var P: TestPage "FGP List Ed")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure EdOK(var P: TestPage "FGP List Ed")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure NoInsCancel(var P: TestPage "FGP List NoIns")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CardCancel(var P: TestPage "FGP Card")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CardOK(var P: TestPage "FGP Card")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WsOK(var P: TestPage "FGP Worksheet")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WsCancel(var P: TestPage "FGP Worksheet")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure TempCancel(var P: TestPage "FGP List Temp")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Cancel().Invoke();
    end;

    local procedure Mode(): Integer
    begin
        exit(1);
    end;

    var
        Cells: Codeunit "FGP Cells";
        Log: Codeunit "FGP Log";
}
