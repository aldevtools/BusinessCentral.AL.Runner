// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/list/list-data-type
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: changes with a bad index of the list of Enum.Names() and Enum.Ordinals(), outside a foreach.
enum 59973 "LT RO List Color"
{
    Extensible = false;

    value(0; Red) { }
    value(1; Green) { }
    value(2; Blue) { }
}

codeunit 59973 "LT List Read Only Index"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure NAMES_INSERT0()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.Insert(0, 'x');
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_INSERT10()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.Insert(10, 'x');
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_INSERT1()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.Insert(1, 'x');
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_SET0()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.Set(0, 'x');
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_SET4()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.Set(4, 'x');
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_SETOLD0()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.Set(0, 'x', Old);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange|3');
    end;

    [Test]
    procedure NAMES_SETOLD4()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.Set(4, 'x', Old);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange|3');
    end;

    [Test]
    procedure NAMES_REMOVEAT0()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.RemoveAt(0);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMOVEAT4()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.RemoveAt(4);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMRNG01()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.RemoveRange(0, 1);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMRNG1N()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.RemoveRange(1, -1);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMRNG41()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        asserterror L.RemoveRange(4, 1);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_SET0_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Set(0, 'x');
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMOVEAT0_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.RemoveAt(0);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMRNG01_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.RemoveRange(0, 1);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_INSERT0_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Insert(0, 'x');
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_SETOLD0_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Set(0, 'x', Old);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange|3');
    end;

    [Test]
    procedure NAMES_SET1_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Set(1, 'x');
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_SET4_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Set(4, 'x');
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_INSERT1_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Insert(1, 'x');
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_INSERT10_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Insert(10, 'x');
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMOVEAT1_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.RemoveAt(1);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMOVEAT4_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.RemoveAt(4);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMRNG11_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.RemoveRange(1, 1);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_REMRNG41_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.RemoveRange(4, 1);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_SETOLD1_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Set(1, 'x', Old);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure NAMES_SETOLD4_USED()
    var
        L: List of [Text];
        Old: Text;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Names();
        ClearLastError();
        b := L.Set(4, 'x', Old);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange|3');
    end;

    [Test]
    procedure ORD_INSERT0()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.Insert(0, 9);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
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
    procedure ORD_SET0()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.Set(0, 9);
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

    [Test]
    procedure ORD_SETOLD4()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.Set(4, 9, Old);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange|3');
    end;

    [Test]
    procedure ORD_REMOVEAT0()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.RemoveAt(0);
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
    procedure ORD_REMRNG01()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.RemoveRange(0, 1);
        Msg := GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMRNG1N()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        asserterror L.RemoveRange(1, -1);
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
    procedure ORD_SET0_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Set(0, 9);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMOVEAT0_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.RemoveAt(0);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMRNG01_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.RemoveRange(0, 1);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_INSERT0_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Insert(0, 9);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_SETOLD0_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Set(0, 9, Old);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange|3');
    end;

    [Test]
    procedure ORD_SET1_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Set(1, 9);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_SET4_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Set(4, 9);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_INSERT1_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Insert(1, 9);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_INSERT10_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Insert(10, 9);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMOVEAT1_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.RemoveAt(1);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMOVEAT4_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.RemoveAt(4);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMRNG11_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.RemoveRange(1, 1);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_REMRNG41_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.RemoveRange(4, 1);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_SETOLD1_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Set(1, 9, Old);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure ORD_SETOLD4_USED()
    var
        L: List of [Integer];
        Old: Integer;
        Msg, Code, R : Text;
        b: Boolean;
    begin
        L := Enum::"LT RO List Color".Ordinals();
        ClearLastError();
        b := L.Set(4, 9, Old);
        Msg := Format(b) + '|' + GetLastErrorText();
        Code := GetLastErrorCode();
        R := Msg + '|' + Code + '|' + Format(L.Count());
        Check(R, 'No|An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange|3');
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
}
