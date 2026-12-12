// The shapes next to the measured ones where the head answers as main does (Flat60_GoToKeyMissThenLast through the read on,
// flagged), in a codeunit of their own so that the tests main refuses in "NB5808 Tests" do not flag them there.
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

    // Moves onto rows From to Upto, each over the rows held: the row read twice, then OnAfterGetCurrRecord.
    local procedure Moves(From: Integer; Upto: Integer) Result: Text
    var
        I: Integer;
    begin
        for I := From to Upto do
            Result += 'R' + RowCode(I) + ';R' + RowCode(I) + ';C' + RowCode(I) + ';';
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

    // A view SourceTableView filters (not measured): no read on, as on main.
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

    // The Editable expression on a field below the repeater only (corpus PR 2180 Outside30_OpenLastFirst): no read on, as on
    // main.
    [Test]
    procedure Outside30_OpenLastFirst()
    var
        P: TestPage "NB5808 Outside";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|' + Reads(20, 30) + 'RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A Visible expression in the repeater (corpus PR 2180 VisibleExpr30_OpenLastFirst): no read on, as on main.
    [Test]
    procedure VisibleExpr30_OpenLastFirst()
    var
        P: TestPage "NB5808 Visible Expr";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|' + Reads(20, 30) + 'RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('first', 'Yes|H1|RH1;RH1;CH1;', Format(P.First()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Editable = false in the repeater (corpus PR 2180 EditableLiteral30_OpenLastFirst): no read on, as on main.
    [Test]
    procedure EditableLiteral30_OpenLastFirst()
    var
        P: TestPage "NB5808 Editable Literal";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|' + Reads(20, 30) + 'RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('first', 'Yes|H1|RH1;RH1;CH1;', Format(P.First()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // GoToKey of a key past the rows held walks them all, reads the last row once more where the view ends, and returns; Last
    // then moves over the rows held (corpus PR 2180 Flat60_GoToKeyBack): as on main, the walk read the rest of the view.
    [Test]
    procedure Flat60_GoToKeyMissThenLast()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(20);
        P.OpenEdit();
        Log.Take();
        Check('gotokey50', 'Yes|O17', Format(P.GoToKey(50)) + '|' + P.CodeCtl.Value());
        Log.Take();
        Check('gotokey35', 'Yes|O12|' + Moves(1, 35), Format(P.GoToKey(35)) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('gotokey61', 'No|O12|' + Moves(1, 59) + 'RC20;' + Moves(60, 60) + 'RO12;RO12;CO12;', Format(P.GoToKey(61)) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C20|RC20;RC20;CC20;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // 80 rows: the open reads rows 1 to 40, and Next onto row 40 reads rows 40 to 60. The client then holds a later block than
    // the open's, and the view goes on: the cells do not reach a read on from there, so the head leaves the move to main's path
    // (al-vm open_read_on.rs `leaves_a_later_block_to_main`). The expected values are main's answers, not measured on BC.
    local procedure OpenAndReadTheSecondBlock(var P: TestPage "NB5808 Flat")
    var
        Row: Record "NB5808 Row";
    begin
        Row.FillRows(80);
        P.OpenEdit();
        P.GoToKey(39);
        P.Next();
        Log.Take();
    end;

    // Last from a later block into more rows: main's move.
    [Test]
    procedure Flat80_LastPastTheSecondBlock()
    var
        P: TestPage "NB5808 Flat";
    begin
        OpenAndReadTheSecondBlock(P);
        Check('last', 'Yes|O27|RO27;CO27;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Next onto the last row of a later block, and on, into more rows: main's moves.
    [Test]
    procedure Flat80_NextPastTheSecondBlock()
    var
        P: TestPage "NB5808 Flat";
    begin
        OpenAndReadTheSecondBlock(P);
        P.GoToKey(59);
        Log.Take();
        Check('next60', 'Yes|C20|CC20;', Format(P.Next()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('next61', 'Yes|H21|' + Reads(61, 80) + 'RH21;CH21;', Format(P.Next()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;
}
