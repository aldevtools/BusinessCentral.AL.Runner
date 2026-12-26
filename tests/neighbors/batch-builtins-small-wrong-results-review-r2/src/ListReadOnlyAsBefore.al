// Cells that answer as before the change. In their own codeunit, so that no refused test runs before them.
codeunit 59978 "LT List RO As Before"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure NAMES_FOREACH_REVERSE()
    var
        L: List of [Text];
        x: Text;
        Seen, Info : Text;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        foreach x in L do begin
            Seen += Format(x) + ',';
            if x = 'Red' then begin
                asserterror L.Reverse();
                Info := GetLastErrorText() + '|' + GetLastErrorCode();
            end;
        end;
        Check(Seen + '|' + Info + '|' + Format(L.Get(1)), 'Red,Green,Blue,|The requested operation is not supported.|NotSupportedOperation|Red');
    end;

    [Test]
    procedure ORD_FOREACH_ADD()
    var
        L: List of [Integer];
        x: Integer;
        Seen, Info : Text;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        foreach x in L do begin
            Seen += Format(x) + ',';
            if x = 0 then begin
                asserterror L.Add(9);
                Info := GetLastErrorText() + '|' + GetLastErrorCode();
            end;
        end;
        Check(Seen + '|' + Info + '|' + Format(L.Count()), '0,1,2,|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_FOREACH_REVERSE()
    var
        L: List of [Integer];
        x: Integer;
        Seen, Info : Text;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        foreach x in L do begin
            Seen += Format(x) + ',';
            if x = 0 then begin
                asserterror L.Reverse();
                Info := GetLastErrorText() + '|' + GetLastErrorCode();
            end;
        end;
        Check(Seen + '|' + Info + '|' + Format(L.Get(1)), '0,1,2,|The requested operation is not supported.|NotSupportedOperation|0');
    end;

    [Test]
    procedure ORD_INSERT10()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.Insert(10, 9);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMOVEAT4()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.RemoveAt(4);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMRNG41()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.RemoveRange(4, 1);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_SET4()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.Set(4, 9);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_SETOLD0()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.Set(0, 9, Old);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange|3');
    end;
}
