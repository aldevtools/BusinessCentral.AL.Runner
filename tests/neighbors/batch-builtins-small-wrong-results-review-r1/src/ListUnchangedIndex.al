// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/list/list-data-type
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: List calls with an index below 1, and changes of an Enum.Names() list, inside a foreach over the list.
enum 59967 "LT List Probe Color"
{
    Extensible = false;

    value(0; Red) { }
    value(1; Green) { }
    value(2; Blue) { }
}

codeunit 59969 "LT List Unchanged Index"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Join(var L: List of [Integer]) R: Text
    var
        v: Integer;
    begin
        foreach v in L do
            R += Format(v) + ',';
    end;

    [TryFunction]
    local procedure Loop(Op: Code[20]; var L: List of [Integer]; var Seen: Text; var Info: Text)
    var
        x: Integer;
        b: Boolean;
    begin
        foreach x in L do begin
            Seen += Format(x) + ',';
            if StrLen(Seen) <= 2 then
                case Op of
                    'REMRNG01':
                        begin
                            asserterror L.RemoveRange(0, 1);
                            Info := GetLastErrorText();
                        end;
                    'REMRNG1N':
                        begin
                            asserterror L.RemoveRange(1, -1);
                            Info := GetLastErrorText();
                        end;
                    'SET0':
                        begin
                            asserterror L.Set(0, 9);
                            Info := GetLastErrorText();
                        end;
                    'REMRNG01B':
                        begin
                            b := L.RemoveRange(0, 1);
                            Info := Format(b);
                        end;
                    'REMRNG1NB':
                        begin
                            b := L.RemoveRange(1, -1);
                            Info := Format(b);
                        end;
                end;
        end;
    end;

    local procedure Run(Op: Code[20]; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        L: List of [Integer];
        Seen, Info, Result : Text;
        i: Integer;
    begin
        for i := 1 to 3 do
            L.Add(i);
        ClearLastError();
        if Loop(Op, L, Seen, Info) then
            Result := StrSubstNo('ran|seen=%1|info=%2|after=%3', Seen, Info, Join(L))
        else
            Result := StrSubstNo('raised|seen=%1|info=%2|after=%3|%4', Seen, Info, Join(L), GetLastErrorText());
        Observer.Observe(Op, Result);
        Observer.Expect(Op, Expected);
        Observer.Verify();
    end;

    [TryFunction]
    local procedure NamesLoop(Op: Code[20]; var L: List of [Text]; var Seen: Text; var Info: Text)
    var
        x: Text;
        First: Boolean;
    begin
        First := true;
        foreach x in L do begin
            Seen += x + ',';
            if First then
                case Op of
                    'ADD':
                        begin
                            asserterror L.Add('z');
                            Info := GetLastErrorText();
                        end;
                    'SET':
                        begin
                            asserterror L.Set(1, 'z');
                            Info := GetLastErrorText();
                        end;
                    'REMAT0':
                        begin
                            asserterror L.RemoveAt(0);
                            Info := GetLastErrorText();
                        end;
                    'REMMISS':
                        Info := Format(L.Remove('nothing'));
                end;
            First := false;
        end;
    end;

    local procedure RunNames(Op: Code[20]; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        L: List of [Text];
        v, Seen, Info, Result, After : Text;
    begin
        L := Enum::"LT List Probe Color".Names();
        ClearLastError();
        if NamesLoop(Op, L, Seen, Info) then
            Result := 'ran'
        else
            Result := 'raised ' + GetLastErrorText();
        foreach v in L do
            After += v + ',';
        Observer.Observe(Op, StrSubstNo('%1|seen=%2|info=%3|after=%4', Result, Seen, Info, After));
        Observer.Expect(Op, Expected);
        Observer.Verify();
    end;

    [Test]
    procedure Foreach_RemoveRangeAtZeroRaises()
    begin
        Run('REMRNG01', 'ran|seen=1,2,3,|info=An invalid argument was passed to a ''List'' data type method.|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveRangeNegativeCountRaises()
    begin
        Run('REMRNG1N', 'ran|seen=1,2,3,|info=An invalid argument was passed to a ''List'' data type method.|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_SetAtZeroRaises()
    begin
        Run('SET0', 'ran|seen=1,2,3,|info=An invalid argument was passed to a ''List'' data type method.|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveRangeAtZeroAnswersFalse()
    begin
        Run('REMRNG01B', 'ran|seen=1,2,3,|info=No|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveRangeNegativeCountAnswersFalse()
    begin
        Run('REMRNG1NB', 'ran|seen=1,2,3,|info=No|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_EnumNames_Add()
    begin
        RunNames('ADD', 'ran|seen=Red,Green,Blue,|info=The requested operation is not supported.|after=Red,Green,Blue,');
    end;

    [Test]
    procedure Foreach_EnumNames_Set()
    begin
        RunNames('SET', 'ran|seen=Red,Green,Blue,|info=The requested operation is not supported.|after=Red,Green,Blue,');
    end;

    [Test]
    procedure Foreach_EnumNames_RemoveAtZero()
    begin
        RunNames('REMAT0', 'ran|seen=Red,Green,Blue,|info=The requested operation is not supported.|after=Red,Green,Blue,');
    end;

    [Test]
    procedure Foreach_EnumNames_RemoveMissingValue()
    begin
        RunNames('REMMISS', 'raised The requested operation is not supported.|seen=Red,|info=|after=Red,Green,Blue,');
    end;
}
