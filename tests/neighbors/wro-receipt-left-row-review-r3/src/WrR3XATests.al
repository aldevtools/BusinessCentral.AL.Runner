// A pageextension of another app with OnAfterValidate on the control (al-runner issue 6924). The base pages are in
// tests/al-language-xapp-a. CurrPage.Update(false) in the base OnValidate takes effect after the extension's trigger:
// a filter set there is already applied to the rows. The Plain cells are the control without an extension.

codeunit 50118 "LT WR3 L1 XA Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT XA WR3 Log";
        Expected: Text;
        Out: Text;
        Value: Code[20];

    [Test]
    [HandlerFunctions('HHPlain')]
    procedure L1_Plain_nochg()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val2=A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,:|res=OK:B5';
        CellPlain('X');
    end;

    [Test]
    [HandlerFunctions('HHPlain')]
    procedure L1_Plain_p2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|val2=B1:[B1 ]B1 B1 B2 B3 B4 B5 B1|rows=B1,B2,B3,B4,B5,:|res=OK:B5';
        CellPlain('P2');
    end;

    [Test]
    [HandlerFunctions('HHPlain')]
    procedure L1_Plain_none()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=:[A1 ]A1|val2=:[ ]|rows=:|res=OK:';
        CellPlain('P9');
    end;

    [Test]
    [HandlerFunctions('HHExt')]
    procedure L1_Ext_nochg()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=A1:[A1 ]A1 x:A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val2=A1:[A1 ]A1 x:A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,:|res=OK:B5';
        CellExt('X');
    end;

    [Test]
    [HandlerFunctions('HHExt')]
    procedure L1_Ext_p2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=B1:[A1 ]A1 x:A1 B1 B2 B3 B4 B5 B1|val2=B1:[B1 ]B1 x:B1 B1 B2 B3 B4 B5 B1|rows=B1,B2,B3,B4,B5,:|res=OK:B5';
        CellExt('P2');
    end;

    [Test]
    [HandlerFunctions('HHExt')]
    procedure L1_Ext_none()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=:[A1 ]A1 x:A1|val2=:[ ] x:|rows=:|res=OK:';
        CellExt('P9');
    end;

    [Test]
    [HandlerFunctions('HHExtF')]
    procedure L1_ExtF_nochg()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=A2:[A1 ]A1 x:A1 A2 A3 B2 B3 A2|val2=A2:[A2 ]A2 x:A2 A2 A3 B2 B3 A2|rows=A2,A3,B2,B3,:|res=OK:B3';
        CellExtF('X');
    end;

    [Test]
    [HandlerFunctions('HHExtF')]
    procedure L1_ExtF_p2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=B2:[A1 ]A1 x:A1 B2 B3 B2|val2=B2:[B2 ]B2 x:B2 B2 B3 B2|rows=B2,B3,:|res=OK:B3';
        CellExtF('P2');
    end;

    [Test]
    [HandlerFunctions('HHExtF')]
    procedure L1_ExtF_none()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=:[A1 ]A1 x:A1|val2=:[ ] x:|rows=:|res=OK:';
        CellExtF('P9');
    end;

    local procedure CellPlain(NewValue: Code[20])
    var
        TempLine: Record "LT XA WR3 Line" temporary;
        Lines: Page "LT XA WR3 Plain";
        Result: Action;
        N: Integer;
    begin
        Out := '';
        Value := NewValue;
        for N := 1 to 10 do begin
            TempLine.Init();
            TempLine."Document No." := 'P' + Format((N - 1) div 5 + 1);
            TempLine."Line No." := ((N - 1) mod 5 + 1) * 10000;
            TempLine.Tag := CopyStr('AB', (N - 1) div 5 + 1, 1) + Format((N - 1) mod 5 + 1);
            TempLine.Insert();
        end;
        if TempLine.FindSet() then;
        Log.Take();
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Out += '|res=' + Format(Result) + ':' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    [ModalPageHandler]
    procedure HHPlain(var P: TestPage "LT XA WR3 Plain")
    var
        Rows: Text;
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        P.OrderNoFld.SetValue(Value);
        Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        P.OrderNoFld.SetValue(Value);
        Out += '|val2=' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value() + ',';
            until not P.Next();
        Out += '|rows=' + Rows + ':' + Log.Take();
        P.OK().Invoke();
    end;

    local procedure CellExt(NewValue: Code[20])
    var
        TempLine: Record "LT XA WR3 Line" temporary;
        Lines: Page "LT XA WR3 Ext";
        Result: Action;
        N: Integer;
    begin
        Out := '';
        Value := NewValue;
        for N := 1 to 10 do begin
            TempLine.Init();
            TempLine."Document No." := 'P' + Format((N - 1) div 5 + 1);
            TempLine."Line No." := ((N - 1) mod 5 + 1) * 10000;
            TempLine.Tag := CopyStr('AB', (N - 1) div 5 + 1, 1) + Format((N - 1) mod 5 + 1);
            TempLine.Insert();
        end;
        if TempLine.FindSet() then;
        Log.Take();
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Out += '|res=' + Format(Result) + ':' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    [ModalPageHandler]
    procedure HHExt(var P: TestPage "LT XA WR3 Ext")
    var
        Rows: Text;
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        P.OrderNoFld.SetValue(Value);
        Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        P.OrderNoFld.SetValue(Value);
        Out += '|val2=' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value() + ',';
            until not P.Next();
        Out += '|rows=' + Rows + ':' + Log.Take();
        P.OK().Invoke();
    end;

    local procedure CellExtF(NewValue: Code[20])
    var
        TempLine: Record "LT XA WR3 Line" temporary;
        Lines: Page "LT XA WR3 ExtF";
        Result: Action;
        N: Integer;
    begin
        Out := '';
        Value := NewValue;
        for N := 1 to 10 do begin
            TempLine.Init();
            TempLine."Document No." := 'P' + Format((N - 1) div 5 + 1);
            TempLine."Line No." := ((N - 1) mod 5 + 1) * 10000;
            TempLine.Tag := CopyStr('AB', (N - 1) div 5 + 1, 1) + Format((N - 1) mod 5 + 1);
            TempLine.Insert();
        end;
        if TempLine.FindSet() then;
        Log.Take();
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Out += '|res=' + Format(Result) + ':' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    [ModalPageHandler]
    procedure HHExtF(var P: TestPage "LT XA WR3 ExtF")
    var
        Rows: Text;
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        P.OrderNoFld.SetValue(Value);
        Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        P.OrderNoFld.SetValue(Value);
        Out += '|val2=' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value() + ',';
            until not P.Next();
        Out += '|rows=' + Rows + ':' + Log.Take();
        P.OK().Invoke();
    end;
}
