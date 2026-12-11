// The open of a list whose repeater has a control with an Editable expression over the page's variables reads past the
// window (al-vm pages/open_read_on.rs, assumption list-open-reads-on-editable-expression). The first tests copy cells of
// corpus PR 2147 (testpage/RowEditableAfterGetCurrRecord.al); every other test changes one fact of the measured shape and
// expects what main does there, or refuses on the head where the head now refuses.
codeunit 58090 "NB5808 Tests"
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

    // corpus PR 2147 OpenByTest_OpenLog_ReadsOfTheOpen: the window, H1, the last row of the window again and the rows after
    // it, then H1 twice and OnAfterGetCurrRecord; Last and First move over the rows held.
    [Test]
    procedure Flat30_OpenLastFirst_ReadsPastTheWindow()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('first', 'Yes|H1|RH1;RH1;CH1;', Format(P.First()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2147 AgcrFlatStored_Walk_EditableOfLandedRow `walkO9`: past row 20 Editable() answers the landed row's value
    // (main refused it: OnAfterGetRecord had run with another row last).
    [Test]
    procedure Flat30_WalkPastRow20_EditableOfLandedRow()
    var
        P: TestPage "NB5808 Flat";
        I: Integer;
    begin
        Stored(10);
        P.OpenEdit();
        P.First();
        for I := 2 to 26 do
            P.Next();
        Log.Take();
        Check('walkO9', 'O9:Yes', P.CodeCtl.Value() + ':' + Format(P.QtyCtl.Editable()));
        Check('next', 'Yes|C9:No|RC9;RC9;CC9;', Format(P.Next()) + '|' + P.CodeCtl.Value() + ':' + Format(P.QtyCtl.Editable()) + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2147 OpenByTestTree_OpenLog_ReadsOfTheOpen and AgcrTreeTemp_Moves_EditableOfLandedRow: the tree reads the rows
    // after the window after OnAfterGetCurrRecord; Editable() of H1 answers its own value; Last lands on H10.
    [Test]
    procedure Tree30_OpenLast_ReadsTheWholeView()
    var
        P: TestPage "NB5808 Tree";
    begin
        Log.Take();
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;' + Reads(20, 30), P.CodeCtl.Value() + '|' + Log.Take());
        Check('editable', 'No', Format(P.QtyCtl.Editable()));
        Check('last', 'Yes|H10:No|RH10;RH10;CH10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + ':' + Format(P.QtyCtl.Editable()) + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2147 AgcrTreeTemp_Walk_EditableOfLandedRow: expanding each header on the way, past row 20 and back with First.
    [Test]
    procedure Tree30_WalkExpanding_EditableOfLandedRow()
    var
        P: TestPage "NB5808 Tree";
        I: Integer;
    begin
        P.OpenEdit();
        P.First();
        for I := 2 to 26 do begin
            if P.CodeCtl.Value().StartsWith('H') then
                P.Expand(true);
            P.Next();
        end;
        Check('walkO9', 'O9:Yes', P.CodeCtl.Value() + ':' + Format(P.QtyCtl.Editable()));
        P.First();
        P.Next();
        Check('next', 'O1:Yes', P.CodeCtl.Value() + ':' + Format(P.QtyCtl.Editable()));
        P.Close();
    end;

    // corpus PR 2147 Open60Rows_OpenLog_ReadsOfTheOpen: one block of 20 rows past the window at the open, the rest at Last.
    [Test]
    procedure Flat60_OpenLastFirst_ReadsOneBlockThenTheRest()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(20);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 40) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C20|' + Reads(40, 60) + 'RC20;CC20;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('first', 'Yes|H1|RH1;RH1;CH1;', Format(P.First()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The new-row line over 30 rows (corpus PR 2147 OpenBareInsert_OpenLog_ReadsOfTheOpen reads on as without it).
    [Test]
    procedure Flat30_NewLine_OpenLast()
    var
        P: TestPage "NB5808 Flat New Line";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Last();
        P.Close();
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
