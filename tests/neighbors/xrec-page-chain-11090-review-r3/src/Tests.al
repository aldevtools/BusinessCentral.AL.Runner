codeunit 52310 "NB3 Tests"
{
    Subtype = Test;

    var
        Seen: Text;

    local procedure Init()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
        I: Integer;
    begin
        How.Set('');
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Insert();
        end;
        Seen := '';
    end;

    local procedure Check(Expected: Text)
    begin
        if Seen <> Expected then
            Error('got [%1] expected [%2]', Seen, Expected);
    end;

    [MessageHandler]
    procedure Msg(Text: Text)
    begin
        Seen += Text + ';';
    end;

    [Test]
    procedure Del_excl_R()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('exclR');
        Row.DeleteAll(true);
        Row.Reset();
        if Row.Count() <> 1 then
            Error('rows left %1, BC leaves 1', Row.Count());
    end;

    [Test]
    procedure Del_excl_X()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('exclX');
        Row.DeleteAll(true);
        Row.Reset();
        if Row.Count() <> 0 then
            Error('rows left %1, BC leaves 0', Row.Count());
    end;

    [Test]
    procedure Del_desc_R()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('descR');
        Row.DeleteAll(true);
        Row.Reset();
        if Row.Count() <> 1 then
            Error('rows left %1, BC leaves 1', Row.Count());
    end;

    [Test]
    procedure Del_desc_X()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('descX');
        Row.DeleteAll(true);
        Row.Reset();
        if Row.Count() <> 0 then
            Error('rows left %1, BC leaves 0', Row.Count());
    end;

    [Test]
    procedure Del_mark_R()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('markR');
        Row.DeleteAll(true);
        Row.Reset();
        if Row.Count() <> 2 then
            Error('rows left %1, BC leaves 2', Row.Count());
    end;

    [Test]
    procedure Del_mark_X()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('markX');
        Row.DeleteAll(true);
        Row.Reset();
        if Row.Count() <> 0 then
            Error('rows left %1, BC leaves 0', Row.Count());
    end;

    [Test]
    procedure Mod_excl_R()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('exclR');
        Row.ModifyAll(Amount, 9, true);
        Row.Reset();
        Row.SetRange(Amount, 0);
        if Row.Count() <> 1 then
            Error('rows left %1, BC leaves 1', Row.Count());
    end;

    [Test]
    procedure Mod_excl_X()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('exclX');
        Row.ModifyAll(Amount, 9, true);
        Row.Reset();
        Row.SetRange(Amount, 0);
        if Row.Count() <> 0 then
            Error('rows left %1, BC leaves 0', Row.Count());
    end;

    [Test]
    procedure Mod_desc_R()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('descR');
        Row.ModifyAll(Amount, 9, true);
        Row.Reset();
        Row.SetRange(Amount, 0);
        if Row.Count() <> 1 then
            Error('rows left %1, BC leaves 1', Row.Count());
    end;

    [Test]
    procedure Mod_desc_X()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('descX');
        Row.ModifyAll(Amount, 9, true);
        Row.Reset();
        Row.SetRange(Amount, 0);
        if Row.Count() <> 0 then
            Error('rows left %1, BC leaves 0', Row.Count());
    end;

    [Test]
    procedure Mod_mark_R()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('markR');
        Row.ModifyAll(Amount, 9, true);
        Row.Reset();
        Row.SetRange(Amount, 0);
        if Row.Count() <> 2 then
            Error('rows left %1, BC leaves 2', Row.Count());
    end;

    [Test]
    procedure Mod_mark_X()
    var
        Row: Record "NB3 Row";
        How: Codeunit "NB3 How";
    begin
        Init();
        How.Set('markX');
        Row.ModifyAll(Amount, 9, true);
        Row.Reset();
        Row.SetRange(Amount, 0);
        if Row.Count() <> 0 then
            Error('rows left %1, BC leaves 0', Row.Count());
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Bare_QueryClose()
    var
        Card: TestPage "NB3 Bare Card";
    begin
        Init();
        Card.OpenEdit();
        Card.First();
        Card.Close();
        Check('q Amount: 0;');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Bare_Validate()
    var
        Card: TestPage "NB3 Bare Card";
    begin
        Init();
        Card.OpenEdit();
        Card.Id.SetValue(1);
        Card.Close();
        Check('v Amount: 0;q Amount: 0;');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Bare_AssistEdit()
    var
        Card: TestPage "NB3 Bare Card";
    begin
        Init();
        Card.OpenEdit();
        Card.Amount.AssistEdit();
        Card.Close();
        Check('a Amount: 0;q Amount: 0;');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Bare_DrillDown()
    var
        Card: TestPage "NB3 Bare Card";
    begin
        Init();
        Card.OpenEdit();
        Card.Amount.Drilldown();
        Card.Close();
        Check('d Amount: 0;q Amount: 0;');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Bare_Action()
    var
        Card: TestPage "NB3 Bare Card";
    begin
        Init();
        Card.OpenEdit();
        Card.Act.Invoke();
        Card.Close();
        Check('act Amount: 0;q Amount: 0;');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure OnClosePage()
    var
        Card: TestPage "NB3 Close Card";
    begin
        Init();
        Card.OpenEdit();
        Card.First();
        Card.Close();
        Check('c Amount: 0;');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure ExtensionAction()
    var
        Card: TestPage "NB3 Close Card";
    begin
        Init();
        Card.OpenEdit();
        Card.ExtAct.Invoke();
        Card.Close();
        Check('x Amount: 0;c Amount: 0;');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Temporary_Action()
    var
        Card: TestPage "NB3 Temp Card";
    begin
        Init();
        Card.OpenEdit();
        Card.Act.Invoke();
        Card.Close();
        Check('t ;');
    end;
}
