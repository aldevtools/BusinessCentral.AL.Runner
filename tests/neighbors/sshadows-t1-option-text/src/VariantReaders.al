// The readers of a Variant that holds an Option field with an OptionCaption: only a Format that shows a caption runs
// through variant-of-option-field-caption; every other reader keeps main's result, clean.
codeunit 130407 "NOT Variant Readers"
{
    Subtype = Test;

    var
        Helper: Codeunit "NOT Helper";

    [Test]
    procedure AreEqual_Parameter_Clean()
    var
        Row: Record "NOT Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=%1', Helper.AreEqual(Row.Opt::Closed, Row.Opt));
    end;

    [Test]
    procedure Format2_Clean()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1|%2', Format(V, 0, 2), Format(V, 0, 9));
    end;

    [Test]
    procedure Format0_Flagged()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1', Format(V, 0, 0));
    end;

    [Test]
    procedure FormatText_Flagged()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1', Format(V, 0, '<Text>'));
    end;

    [Test]
    procedure CopyIntoVariant_Flagged()
    var
        Row: Record "NOT Row";
        V: Variant;
        W: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        W := V;
        Error('R=%1', Format(W));
    end;

    [Test]
    procedure BlankMember_SameText_Clean()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::" ";
        V := Row.Opt;
        Error('R=[%1]', Format(V));
    end;

    [Test]
    procedure IsOption_Clean()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        V := Row.Opt;
        Error('R=%1|%2', V.IsOption(), V.IsInteger());
    end;

    [Test]
    procedure IntoOption_Clean()
    var
        Row: Record "NOT Row";
        V: Variant;
        O: Option " ",Open,Closed;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        O := V;
        Error('R=%1|%2', O, O = O::Closed);
    end;

    [Test]
    procedure IntoText_Clean()
    var
        Row: Record "NOT Row";
        V: Variant;
        T: Text;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        asserterror T := V;
        Error('R=%1', GetLastErrorText());
    end;

    [Test]
    procedure ListOfVariant_ThenFormat()
    var
        Row: Record "NOT Row";
        L: List of [Variant];
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        L.Add(V);
        Error('R=%1', Format(L.Get(1)));
    end;
}
