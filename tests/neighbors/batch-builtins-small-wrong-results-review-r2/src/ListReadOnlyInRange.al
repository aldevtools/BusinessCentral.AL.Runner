// Statement changes with arguments inside the list. Main answers them already. They have their own codeunit, so that a
// call main refuses in "LT List Read Only Index" does not flag them on main.
codeunit 59977 "LT List RO In Range"
{
    Subtype = Test;

    [Test]
    procedure NAMES_SETOLD1()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.Set(1, 'x', Old);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_INSERT1()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.Insert(1, 9);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_SETOLD1()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.Set(1, 9, Old);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;
}
