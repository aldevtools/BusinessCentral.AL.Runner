// The open of a list whose repeater has a control with an Editable or Enabled expression reads past the window (al-vm
// pages/open_read_on.rs, assumption list-open-reads-on-editable-expression). Every test copies cells of corpus PR 2147
// (testpage/RowEditableAfterGetCurrRecord.al), 2180 (testpage/EditableExpressionReadOn.al) or 2190
// (testpage/EditableExpressionReadOnEdges.al) where the head answers what BC does and main does not; the shapes the head leaves to main are in "NB5808 Unchanged Tests".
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

    // Moves onto rows From to Upto, each over the rows held: the row read twice, then OnAfterGetCurrRecord.
    local procedure Moves(From: Integer; Upto: Integer) Result: Text
    var
        I: Integer;
    begin
        for I := From to Upto do
            Result += 'R' + RowCode(I) + ';R' + RowCode(I) + ';C' + RowCode(I) + ';';
    end;

    local procedure KeyOf(LineNo: Integer) Row: Record "NB5808 Row"
    begin
        Row."Line No." := LineNo;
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

    local procedure StoredRows(Rows: Integer)
    var
        Row: Record "NB5808 Row";
    begin
        Row.FillRows(Rows);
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

    // corpus PR 2180 RecExpr30_OpenLastFirst: an Editable expression over a field of Rec reads on as one over a page variable.
    [Test]
    procedure RecExpr30_OpenLastFirst()
    var
        P: TestPage "NB5808 Rec Expr";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 EnabledOnly30_OpenLastFirst: an Enabled expression alone reads on too.
    [Test]
    procedure EnabledOnly30_OpenLastFirst()
    var
        P: TestPage "NB5808 Enabled Only";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 FlatTrapped30_OpenLastFirst: the page Page.Run opened behind TestPage.Trap reads on as OpenEdit does.
    [Test]
    procedure Trapped30_OpenLastFirst()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(10);
        P.Trap();
        Page.Run(Page::"NB5808 Flat");
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 ViewedRange_OpenLastFirst: a range of Line No. set in OnOpenPage reads on from its first row.
    [Test]
    procedure Ranged60_OpenLastFirst()
    var
        P: TestPage "NB5808 Ranged";
    begin
        Stored(20);
        P.OpenEdit();
        Check('open', 'O4|' + Reads(11, 30) + 'RO4;' + Reads(30, 40) + 'RO4;RO4;CO4;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|H14|RH14;RH14;CH14;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 Flat20_OpenLastFirst: a view of exactly one window reads no row past it, and Last moves over the rows held
    // (main refused Last there).
    [Test]
    procedure Flat20_OpenLast()
    var
        P: TestPage "NB5808 Flat";
    begin
        StoredRows(20);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|O7|RO7;RO7;CO7;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 Flat40_OpenLastFirst: Last after a block that ended the view without the client knowing reads the last row
    // again, finds no row, and moves onto it as onto a row held.
    [Test]
    procedure Flat40_OpenLast()
    var
        P: TestPage "NB5808 Flat";
    begin
        StoredRows(40);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 40) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|H14|RH14;RH14;RH14;CH14;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 Flat60_NextFrom36To45: GoToKey walks the rows held; Next onto the last of them reads the next block first.
    [Test]
    procedure Flat60_NextPastTheRowsHeld()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(20);
        P.OpenEdit();
        Log.Take();
        Check('gotokey36', 'Yes|C12|' + Moves(2, 36), Format(P.GoToKey(36)) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Next();
        P.Next();
        P.Next();
        Log.Take();
        Check('next40', 'Yes|H14|' + Reads(40, 60) + 'RH14;RH14;CH14;', Format(P.Next()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('next41', 'Yes|O14:Yes|RO14;RO14;CO14;', Format(P.Next()) + '|' + P.CodeCtl.Value() + ':' + Format(P.QtyCtl.Editable()) + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 Flat60_PreviousAndNext, Flat60_GoToRecord: Previous on the first row reads nothing; GoToRecord walks past the
    // rows held, reading the next block on the way.
    [Test]
    procedure Flat60_PreviousThenGoToRecord()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(20);
        P.OpenEdit();
        Log.Take();
        Check('previous', 'No|H1|', Format(P.Previous()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('gotorecord55', 'Yes|H19:No|' + Moves(2, 39) + Reads(40, 60) + 'RH14;RH14;CH14;' + Moves(41, 55),
            Format(P.GoToRecord(KeyOf(55))) + '|' + P.CodeCtl.Value() + ':' + Format(P.QtyCtl.Editable()) + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 Flat60_SetValuePastTheBlock: SetValue past the rows the open held runs no trigger and is stored at Close.
    [Test]
    procedure Flat60_SetValuePastTheBlock()
    var
        P: TestPage "NB5808 Flat";
        Row: Record "NB5808 Row";
    begin
        Stored(20);
        P.OpenEdit();
        Log.Take();
        Check('gotokey50', 'Yes|O17|' + Moves(2, 39) + Reads(40, 60) + 'RH14;RH14;CH14;' + Moves(41, 50),
            Format(P.GoToKey(50)) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.QtyCtl.SetValue(888);
        Check('setvalue', '', Log.Take());
        Check('next', 'Yes|C17|RC17;RC17;CC17;', Format(P.Next()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
        Row.Get(50);
        Check('stored', '888', Format(Row.Quantity));
    end;

    // corpus PR 2180 Flat60_Filter: TestPage.Filter reads the new view as the open does, the block past the window included.
    [Test]
    procedure Flat60_Filter()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(20);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Line No.", '31..');
        Check('filter', 'H11|' + Reads(31, 50) + 'RH11;' + Reads(50, 60) + 'RH11;RH11;CH11;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C20|RC20;RC20;CC20;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 Flat30_Filter: a filter that leaves one window knows the end of the view, and Last moves over the rows held
    // (main refused Last there).
    [Test]
    procedure Flat30_FilterToOneWindow()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(10);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Line No.", '11..');
        Check('filter', 'O4|' + Reads(11, 30) + 'RO4;RO4;CO4;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 FlatInsert60_LastFirst: Last with the new-row line reads on, runs OnAfterGetCurrRecord on the new line, then
    // moves onto the last row as onto a row held.
    [Test]
    procedure Flat60_NewLine_Last()
    var
        P: TestPage "NB5808 Flat New Line";
    begin
        Stored(20);
        P.OpenEdit();
        Log.Take();
        Check('last', 'Yes|C20|' + Reads(40, 60) + 'C;RC20;RC20;CC20;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 FlatNoAgcr60_LastFirst: without OnAfterGetCurrRecord Last reads the row it stands on, then the rest, and no
    // more.
    [Test]
    procedure FlatNoAgcr60_OpenLastFirst()
    var
        P: TestPage "NB5808 Flat NoAgcr";
    begin
        Stored(20);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 40), P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C20|RH1;' + Reads(40, 60), Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('first', 'Yes|H1|', Format(P.First()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 Flat60_PropertyReads: reads of the page's and a control's properties run no trigger.
    [Test]
    procedure Flat60_PropertyReads()
    var
        P: TestPage "NB5808 Flat";
    begin
        Stored(20);
        P.OpenEdit();
        Log.Take();
        Check('reads', 'Yes/Yes/', Format(P.Editable()) + '/' + Format(P.QtyCtl.Visible()) + '/' + Log.Take());
        Check('last', 'Yes|C20|' + Reads(40, 60) + 'RC20;CC20;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 StyleExpr30_OpenLastFirst: a StyleExpr naming a Text variable OnAfterGetRecord sets reads on as an Editable
    // expression does.
    [Test]
    procedure StyleExpr30_OpenLastFirst()
    var
        P: TestPage "NB5808 Style Expr";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('first', 'Yes|H1|RH1;RH1;CH1;', Format(P.First()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2180 FlatNoAgcr60_NextFrom36To45: without OnAfterGetCurrRecord GoToKey runs no trigger, and Next onto the last
    // row held reads the row it stands on first, then the next block; Last then reads the row it stands on and the last row.
    [Test]
    procedure FlatNoAgcr60_NextPastTheRowsHeld()
    var
        P: TestPage "NB5808 Flat NoAgcr";
        I: Integer;
    begin
        Stored(20);
        P.OpenEdit();
        Log.Take();
        Check('gotokey36', 'Yes|C12|', Format(P.GoToKey(36)) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Next();
        P.Next();
        P.Next();
        Check('next39', 'C13|', P.CodeCtl.Value() + '|' + Log.Take());
        Check('next40', 'Yes|H14|RC13;' + Reads(40, 60), Format(P.Next()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        for I := 41 to 45 do
            P.Next();
        Check('next45', 'C15|', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C20|RC15;RC20;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2190 ExtBase30_OpenLastFirst: an Editable expression on a field a page extension adds reads on as the page's
    // own does.
    [Test]
    procedure ExtField30_OpenLastFirst()
    var
        P: TestPage "NB5808 Ext Base";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2190 Flat45_GoToKeyLastRow `last` `Yes|450|`: after a read on that reached the end of the view, Last on the
    // last row runs no trigger.
    [Test]
    procedure Flat45_GoToKeyLastThenLast()
    var
        P: TestPage "NB5808 Flat";
    begin
        StoredRows(45);
        P.OpenEdit();
        P.GoToKey(45);
        Log.Take();
        Check('last', 'Yes|C15|', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2190 Actions60_InsertBefore: the refresh after an action reads on as the open does, and holds a row the action
    // inserted before the rows held.
    [Test]
    procedure Actions60_InsertBefore()
    var
        P: TestPage "NB5808 Actions";
    begin
        StoredRows(60);
        P.OpenEdit();
        Log.Take();
        Log.SetPending(0);
        P.InsertRow.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RN0;RH1;RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RH11;RO11;RC11;RH12;RO12;RC12;RH13;RO13;RC13;RH14;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('gotokey', 'Yes|N0|RN0;RN0;CN0;', Format(P.GoToKey(0)) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C20|RH14;RO14;RC14;RH15;RO15;RC15;RH16;RO16;RC16;RH17;RO17;RC17;RH18;RO18;RC18;RH19;RO19;RC19;RH20;RO20;RC20;RC20;CC20;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // corpus PR 2190 Actions30_FlipEdit: the refresh after an action that inserts nothing reads on too.
    [Test]
    procedure Actions30_FlipEdit()
    var
        P: TestPage "NB5808 Actions";
    begin
        StoredRows(30);
        P.OpenEdit();
        P.GoToKey(2);
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'O1|RO1;RO1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RC7;RO1;RH1;RO1;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RO1;RO1;CO1;Yes', P.CodeCtl.Value() + '|' + Log.Take() + Format(P.QtyCtl.Editable()));
        P.Close();
    end;

    // corpus PR 2190 TreeAction30_FlipEdit: the refresh of a tree after an action reads on after its OnAfterGetCurrRecord.
    [Test]
    procedure TreeActions30_FlipEdit()
    var
        P: TestPage "NB5808 Tree Actions";
    begin
        Log.Take();
        P.OpenEdit();
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RH1;CH1;RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;No', P.CodeCtl.Value() + '|' + Log.Take() + Format(P.QtyCtl.Editable()));
        P.Close();
    end;

    // 80 rows: the open reads rows 1 to 40, and Next onto row 40 reads rows 40 to 60 (corpus PR 2190 Flat80_NextOntoTheLastRowHeld).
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

    // Last from a later block reads from the last row held to the end, then moves (corpus PR 2190 Flat99_NextOntoTheLastRowHeld
    // `last` `R800-980;M990;`).
    [Test]
    procedure Flat80_LastPastTheSecondBlock()
    var
        P: TestPage "NB5808 Flat";
    begin
        OpenAndReadTheSecondBlock(P);
        Check('last', 'Yes|O27|RC20;RH21;RO21;RC21;RH22;RO22;RC22;RH23;RO23;RC23;RH24;RO24;RC24;RH25;RO25;RC25;RH26;RO26;RC26;RH27;RO27;RO27;CO27;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Next onto the last row of a later block reads it again and up to 20 rows after it (corpus PR 2190
    // Flat80_NextOntoTheLastRowHeld `next onto 600` `R600-800;M600;`).
    [Test]
    procedure Flat80_NextPastTheSecondBlock()
    var
        P: TestPage "NB5808 Flat";
    begin
        OpenAndReadTheSecondBlock(P);
        P.GoToKey(59);
        Log.Take();
        Check('next60', 'Yes|C20|RC20;RH21;RO21;RC21;RH22;RO22;RC22;RH23;RO23;RC23;RH24;RO24;RC24;RH25;RO25;RC25;RH26;RO26;RC26;RH27;RO27;RC20;RC20;CC20;', Format(P.Next()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        Check('next61', 'Yes|H21|RH21;RH21;CH21;', Format(P.Next()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // 60 rows, standing on row 1 right after the open, FlipEdit: the refresh reads on (corpus PR 2580 Act60_block_flip measured
    // it after a second block).
    [Test]
    procedure Actions60_FlipEditFromRow1()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Actions";
    begin
        Row.FillRows(60);
        P.OpenEdit();
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RH11;RO11;RC11;RH12;RO12;RC12;RH13;RO13;RC13;RH14;RH1;RH1;CH1;No', P.CodeCtl.Value() + '|' + Log.Take() + Format(P.QtyCtl.Editable()));
        P.Close();
    end;

    // 60 rows, a walk that reads a further block, back to row 1, InsertBefore: the refresh reads on (corpus PR 2580
    // Act60_block_ins).
    [Test]
    procedure Actions60_InsertBeforeAfterFurtherBlock()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Actions";
        I: Integer;
    begin
        Row.FillRows(60);
        P.OpenEdit();
        for I := 2 to 40 do
            P.Next();
        P.First();
        Log.Take();
        Log.SetPending(0);
        P.InsertRow.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RN0;RH1;RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RH11;RO11;RC11;RH12;RO12;RC12;RH13;RO13;RC13;RH14;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('next', 'Yes|O1|RO1;RO1;CO1;', Format(P.Next()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // OnAfterGetRecord modifies a later source row through Codeunit.Run of a codeunit instance: reads on (corpus PR 2580
    // RunInstMod30_OpenLast).
    [Test]
    procedure RunInstance30_OpenLast()
    var
        P: TestPage "NB5808 Run Instance";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30), P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The same by codeunit id (corpus PR 2580 RunIdMod30_OpenLast).
    [Test]
    procedure RunById30_OpenLast()
    var
        P: TestPage "NB5808 Run By Id";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30), P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A filtered Truncate of the source table: reads on (corpus PR 2580 TruncLater30_OpenLast).
    [Test]
    procedure Truncate30_OpenLast()
    var
        P: TestPage "NB5808 Truncate";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;' + Reads(20, 30), P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;
}
