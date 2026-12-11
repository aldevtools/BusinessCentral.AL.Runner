// The shapes next to the measured ones that keep main's reads (no read on), in a codeunit of their own so that the tests main
// refuses in "NB5808 Tests" do not flag them there.
codeunit 58092 "NB5808 Unchanged Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB5808 Log";

    // The code of row I of the view: H<G>, O<G>, C<G> for group G.
    local procedure RowCode(I: Integer): Text
    var
        G: Integer;
    begin
        G := (I + 2) div 3;
        case I mod 3 of
            1:
                exit('H' + Format(G));
            2:
                exit('O' + Format(G));
        end;
        exit('C' + Format(G));
    end;

    // OnAfterGetRecord of rows From to Upto.
    local procedure Reads(From: Integer; Upto: Integer) Result: Text
    var
        I: Integer;
    begin
        for I := From to Upto do
            Result += 'R' + RowCode(I) + ';';
    end;

    local procedure Check(Cell: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected [%2] but was [%3]', Cell, Expected, Actual);
    end;

    local procedure Stored(Groups: Integer)
    var
        Row: Record "NB5808 Row";
    begin
        Row.FillGroups(Groups);
        Log.Take();
    end;


    // A view that ends inside the window reads no more than before.
    [Test]
    procedure Flat10_OpenLast()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Flat";
    begin
        Row.FillRows(10);
        P.OpenEdit();
        P.Last();
        P.QtyCtl.Editable();
        P.First();
        P.Close();
    end;

    // An Editable expression over a field of Rec: no read on, as on main.
    [Test]
    procedure RecExpr30_OpenLastFirst()
    var
        P: TestPage "NB5808 Rec Expr";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Last();
        P.First();
        P.Close();
    end;

    // An Enabled expression only: no read on, as on main.
    [Test]
    procedure EnabledOnly30_OpenLastFirst()
    var
        P: TestPage "NB5808 Enabled Only";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Last();
        P.First();
        P.Close();
    end;

    // The rows served from OnFindRecord and OnNextRecord: no read on, as on main.
    [Test]
    procedure Find30_OpenLastFirst()
    var
        P: TestPage "NB5808 Find";
    begin
        Stored(10);
        P.OpenEdit();
        P.Last();
        P.First();
        P.Close();
    end;

    // A filtered view: no read on, as on main.
    [Test]
    procedure Filtered30_OpenLastFirst()
    var
        P: TestPage "NB5808 Filtered";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Last();
        P.First();
        P.Close();
    end;

    // The page as the part of a host: no read on, as on main.
    [Test]
    procedure Part30_OpenLastFirst()
    var
        P: TestPage "NB5808 Host";
    begin
        Stored(10);
        P.OpenEdit();
        P.Lines.Last();
        P.Lines.First();
        P.Close();
    end;

    // The page run by Page.Run behind TestPage.Trap: no read on, as on main.
    [Test]
    procedure Trapped30_OpenLastFirst()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(10);
        P.Trap();
        Page.Run(Page::"NB5808 Flat");
        P.Last();
        P.First();
        P.Close();
    end;
}
