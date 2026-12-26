// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/list/list-data-type
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: which List calls inside a foreach over the list end the loop with "Collection was modified".
codeunit 59960 "LT List Unchanged Foreach"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Fill(var L: List of [Integer])
    var
        i: Integer;
    begin
        Clear(L);
        for i := 1 to 3 do
            L.Add(i);
    end;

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
        E: List of [Integer];
        x: Integer;
        b: Boolean;
    begin
        foreach x in L do begin
            Seen += Format(x) + ',';
            if StrLen(Seen) <= 2 then
                case Op of
                    'INS5':
                        asserterror L.Insert(5, 9);
                    'INS0':
                        asserterror L.Insert(0, 9);
                    'INS6':
                        asserterror L.Insert(6, 9);
                    'REMAT':
                        asserterror L.RemoveAt(9);
                    'REMAT0':
                        asserterror L.RemoveAt(0);
                    'REMRNG':
                        asserterror L.RemoveRange(1, 9);
                    'REMRNG0':
                        L.RemoveRange(1, 0);
                    'REMMISS':
                        Info := Format(L.Remove(99));
                    'REMATB':
                        begin
                            b := L.RemoveAt(9);
                            Info := Format(b);
                        end;
                    'REMRNGB':
                        begin
                            b := L.RemoveRange(1, 9);
                            Info := Format(b);
                        end;
                    'ADDE':
                        L.AddRange(E);
                    'REV':
                        L.Reverse();
                    'ADD':
                        L.Add(4);
                    'INSOK':
                        L.Insert(1, 9);
                    'REMOK':
                        Info := Format(L.Remove(2));
                    'SETOK':
                        L.Set(2, 9);
                end;
        end;
    end;

    local procedure Run(Op: Code[20]; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        L: List of [Integer];
        Seen, Info, Result : Text;
    begin
        Fill(L);
        ClearLastError();
        if Loop(Op, L, Seen, Info) then
            Result := StrSubstNo('ran|seen=%1|info=%2|after=%3', Seen, Info, Join(L))
        else
            Result := StrSubstNo('raised|seen=%1|info=%2|after=%3|%4', Seen, Info, Join(L), GetLastErrorText());
        Observer.Observe(Op, Result);
        Observer.Expect(Op, Expected);
        Observer.Verify();
    end;

    [Test]
    procedure Foreach_InsertPastEndRaises()
    begin
        Run('INS5', 'ran|seen=1,2,3,|info=|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_InsertAtZeroRaises()
    begin
        Run('INS0', 'ran|seen=1,2,3,|info=|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_InsertFarPastEndRaises()
    begin
        Run('INS6', 'ran|seen=1,2,3,|info=|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveAtPastEndRaises()
    begin
        Run('REMAT', 'ran|seen=1,2,3,|info=|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveAtZeroRaises()
    begin
        Run('REMAT0', 'ran|seen=1,2,3,|info=|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveRangePastEndRaises()
    begin
        Run('REMRNG', 'ran|seen=1,2,3,|info=|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveRangeOfNothing()
    begin
        Run('REMRNG0', 'ran|seen=1,2,3,|info=|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveMissingValue()
    begin
        Run('REMMISS', 'ran|seen=1,2,3,|info=No|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveAtPastEndAnswersFalse()
    begin
        Run('REMATB', 'ran|seen=1,2,3,|info=No|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_RemoveRangePastEndAnswersFalse()
    begin
        Run('REMRNGB', 'ran|seen=1,2,3,|info=No|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_AddRangeOfEmptyList()
    begin
        Run('ADDE', 'ran|seen=1,2,3,|info=|after=1,2,3,');
    end;

    [Test]
    procedure Foreach_Reverse()
    begin
        Run('REV', 'raised|seen=1,|info=|after=3,2,1,|Collection was modified; enumeration operation may not execute.');
    end;

    [Test]
    procedure Foreach_Add()
    begin
        Run('ADD', 'raised|seen=1,|info=|after=1,2,3,4,|Collection was modified; enumeration operation may not execute.');
    end;

    [Test]
    procedure Foreach_Insert()
    begin
        Run('INSOK', 'raised|seen=1,|info=|after=9,1,2,3,|Collection was modified; enumeration operation may not execute.');
    end;

    [Test]
    procedure Foreach_Remove()
    begin
        Run('REMOK', 'raised|seen=1,|info=Yes|after=1,3,|Collection was modified; enumeration operation may not execute.');
    end;

    [Test]
    procedure Foreach_Set()
    begin
        Run('SETOK', 'raised|seen=1,|info=|after=1,9,3,|Collection was modified; enumeration operation may not execute.');
    end;

    [Test]
    procedure AddRange_OfTheListItself()
    var
        Observer: Codeunit "Probe Observer";
        L: List of [Integer];
    begin
        Fill(L);
        L.AddRange(L);
        Observer.Observe('list', Join(L));
        Observer.Expect('list', '1,2,3,1,2,3,');
        Observer.Verify();
    end;
}
