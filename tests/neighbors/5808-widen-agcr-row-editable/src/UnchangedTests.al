// The shapes next to the measured ones where the head answers as main does (Flat60_GoToKeyMissThenLast through the read on,
// flagged), in a codeunit of their own so that the tests main refuses in "NB5808 Tests" do not flag them there. Each one fails
// when the check of al-vm pages/open_read_on.rs that leaves it to main is removed.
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

    // corpus PR 2190 Hidden30_OpenLastFirst: a field hidden by Visible = false does not read on.
    [Test]
    procedure Hidden30_OpenLast()
    var
        P: TestPage "NB5808 Hidden";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Visible = true on the field with the Editable expression: not measured, main's read.
    [Test]
    procedure VisibleTrue30_OpenLast()
    var
        P: TestPage "NB5808 Visible True";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A StyleExpr naming a protected Text variable of the page, on a field a page extension adds: not measured, main's read.
    [Test]
    procedure ExtStyle30_OpenLast()
    var
        P: TestPage "NB5808 Style Base";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Page.Run with a record, caught by TestPage.Trap: BC reads the rows above the row it opens on (corpus PR 2190
    // Flat30_TrapRecordMiddle); the head keeps main's read.
    [Test]
    procedure Flat30_TrapRunWithRecord()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Flat";
    begin
        Stored(10);
        Row.Get(1);
        P.Trap();
        Page.Run(Page::"NB5808 Flat", Row);
        Check('open', 'H1|RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A Page variable after SetRecord, caught by TestPage.Trap (corpus PR 2190 Flat30_TrapVariableSetRecord): main's read.
    [Test]
    procedure Flat30_PageVariableSetRecord()
    var
        Row: Record "NB5808 Row";
        FlatPage: Page "NB5808 Flat";
        P: TestPage "NB5808 Flat";
    begin
        Stored(10);
        Row.Get(1);
        FlatPage.SetRecord(Row);
        P.Trap();
        FlatPage.Run();
        Check('open', 'H1|RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // TestPage.Filter after more calls than the page keeps: the calls before it are not known, main's read.
    [Test]
    procedure Flat60_FilterAfterManyReads()
    var
        P: TestPage "NB5808 Flat";
        i: Integer;
        Read: Text;
    begin
        Stored(20);
        P.OpenEdit();
        for i := 1 to 300 do
            Read := P.CodeCtl.Value();
        Log.Take();
        P.Filter.SetFilter("Line No.", '31..');
        Check('filter', 'H11|RH11;RO11;RC11;RH12;RO12;RC12;RH13;RO13;RC13;RH14;RO14;RC14;RH15;RO15;RC15;RH16;RO16;RC16;RH17;RO17;RH11;RH11;CH11;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The refresh after an action of a List: not measured; the client holds the first window, as on main.
    [Test]
    procedure ListActions60_InsertBefore()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 List Actions";
    begin
        Row.FillRows(60);
        P.OpenEdit();
        Log.Take();
        Log.SetPending(0);
        P.InsertRow.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RN0;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('gotokey', 'Yes|N0|RN0;RN0;CN0;', Format(P.GoToKey(0)) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The refresh after an action of a page without OnAfterGetCurrRecord: not measured, main's.
    [Test]
    procedure NoAgcrActions60_InsertBefore()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 NoAgcr Actions";
    begin
        Row.FillRows(60);
        P.OpenEdit();
        Log.Take();
        Log.SetPending(0);
        P.InsertRow.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RN0;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('gotokey', 'Yes|N0|', Format(P.GoToKey(0)) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The refresh after an action of a List, with the cursor past the first window: not measured, main's (whose walk past row
    // 20 left it reading no longer from the first row).
    [Test]
    procedure ListActions30_WalkThenFlip()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 List Actions";
        I: Integer;
    begin
        Row.FillRows(30);
        P.OpenEdit();
        for I := 1 to 24 do
            P.Next();
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'H9|RH9;RH9;CH9;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The refresh after an action of a page without OnAfterGetCurrRecord, with the cursor past the first window: main's.
    [Test]
    procedure NoAgcrActions30_WalkThenFlip()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 NoAgcr Actions";
        I: Integer;
    begin
        Row.FillRows(30);
        P.OpenEdit();
        for I := 1 to 24 do
            P.Next();
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'H9|RH9;RH9;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A view of exactly one window, opened and read: no step relies on the end the open knows, so the test passes clean, as on
    // main.
    [Test]
    procedure Flat20_OpenRead()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Flat";
    begin
        Row.FillRows(20);
        P.OpenEdit();
        Check('open', 'H1', P.CodeCtl.Value());
        P.Close();
    end;

    // OnAfterGetRecord that reads Rec again with Get: not measured (`row_triggers`), main's read.
    [Test]
    procedure TrigGet30_OpenLast()
    var
        P: TestPage "NB5808 Trig Get";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // OnAfterGetCurrRecord that reads Rec again with Get: not measured (`row_triggers`), main's read.
    [Test]
    procedure AgcrGet30_OpenLast()
    var
        P: TestPage "NB5808 Agcr Get";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A procedure OnAfterGetRecord calls that reads Rec again with Get: not measured (`row_triggers`), main's read.
    [Test]
    procedure CalleeGet30_OpenLast()
    var
        P: TestPage "NB5808 Callee Get";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // An extension's OnAfterGetRecord that reads Rec again with Get: not measured (`row_triggers`), main's read.
    [Test]
    procedure ExtTrigGet30_OpenLast()
    var
        P: TestPage "NB5808 Ext Trig Base";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // An OnAfterGetRecordEvent subscriber that reads Rec again with Get: not measured (`row_triggers`), main's read.
    [Test]
    procedure SubGet30_OpenLast()
    var
        P: TestPage "NB5808 Sub Get";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // OnAfterGetRecord that hands Rec on by var: not measured (`row_triggers`), main's read.
    [Test]
    procedure ByVar30_OpenLast()
    var
        P: TestPage "NB5808 By Var";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // OnAfterGetRecord that writes a field of Rec: not measured (`row_triggers`), main's read.
    [Test]
    procedure FieldWrite30_OpenLast()
    var
        P: TestPage "NB5808 Field Write";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // OnAfterGetCurrRecord that runs ClearAll: not measured (`row_triggers`), main's read.
    [Test]
    procedure ClearAll30_OpenLast()
    var
        P: TestPage "NB5808 Clear All";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // OnAfterGetRecord that raises an event someone subscribes to with Rec: not measured (`row_triggers`), main's read.
    [Test]
    procedure Raises30_OpenLast()
    var
        P: TestPage "NB5808 Raises";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Editable = false on the page: not measured (`page_facts_as_measured`), main's read.
    [Test]
    procedure PageEditable30_OpenLast()
    var
        P: TestPage "NB5808 Page Editable";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // DelayedInsert on the page: not measured (`page_facts_as_measured`), main's read.
    [Test]
    procedure DelayedInsert30_OpenLast()
    var
        P: TestPage "NB5808 Delayed Insert";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // AutoSplitKey on the page: not measured (`page_facts_as_measured`), main's read.
    [Test]
    procedure AutoSplit30_OpenLast()
    var
        P: TestPage "NB5808 Auto Split";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Editable on the repeater: not measured (`page_facts_as_measured`), main's read.
    [Test]
    procedure RepeaterEditable30_OpenLast()
    var
        P: TestPage "NB5808 Repeater Editable";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A FlowField in the repeater: not measured (`page_facts_as_measured`), main's read.
    [Test]
    procedure FlowField30_OpenLast()
    var
        P: TestPage "NB5808 Flow Field";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A field of a page extension carrying the Editable expression on a tree: not measured, main's read (`prop_global_slots`
    // answers the page's own controls only).
    [Test]
    procedure TreeExtField30_OpenLast()
    var
        P: TestPage "NB5808 Tree Ext Base";
    begin
        Log.Take();
        P.OpenEdit();
        Check('open', 'H1|RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|H7|RH7;RH7;CH7;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // TestPage.Filter.SetFilter on a page Page.Run with a record opened, caught by TestPage.Trap, on its first row and on a row
    // in the middle: the filter's read on these routes is not measured, main's.
    [Test]
    procedure Flat60_TrapRunWithRecordFilter()
    begin
        TrapRunWithRecordThenFilter(1);
    end;

    [Test]
    procedure Flat60_TrapRunWithMiddleRecordFilter()
    begin
        TrapRunWithRecordThenFilter(16);
    end;

    local procedure TrapRunWithRecordThenFilter(LineNo: Integer)
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Flat";
        Read: Text;
    begin
        Stored(20);
        Row.Get(LineNo);
        P.Trap();
        Page.Run(Page::"NB5808 Flat", Row);
        Read := P.CodeCtl.Value();
        Log.Take();
        P.Filter.SetFilter("Line No.", '31..');
        Check('filter', 'H11|RH11;RO11;RC11;RH12;RO12;RC12;RH13;RO13;RC13;RH14;RO14;RC14;RH15;RO15;RC15;RH16;RO16;RC16;RH17;RO17;RH11;RH11;CH11;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The same after a Page variable's SetRecord.
    [Test]
    procedure Flat60_PageVariableSetRecordFilter()
    var
        Row: Record "NB5808 Row";
        FlatPage: Page "NB5808 Flat";
        P: TestPage "NB5808 Flat";
        Read: Text;
    begin
        Stored(20);
        Row.Get(1);
        FlatPage.SetRecord(Row);
        P.Trap();
        FlatPage.Run();
        Read := P.CodeCtl.Value();
        Log.Take();
        P.Filter.SetFilter("Line No.", '31..');
        Check('filter', 'H11|RH11;RO11;RC11;RH12;RO12;RC12;RH13;RO13;RC13;RH14;RO14;RC14;RH15;RO15;RC15;RH16;RO16;RC16;RH17;RO17;RH11;RH11;CH11;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The refresh after an action from the third row (the cells stand on the first and the second): main's rows.
    [Test]
    procedure Actions30_FlipEditFromRow3()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Actions";
    begin
        Row.FillRows(30);
        P.OpenEdit();
        P.GoToKey(3);
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'C1|RC1;RC1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RC7;RH8;RC1;RO1;RH1;RC1;RC1;CC1;No', P.CodeCtl.Value() + '|' + Log.Take() + Format(P.QtyCtl.Editable()));
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The same on a tree, from its fourth row (H2): the tree's refresh reads on only with no row behind the cursor
    // (`read_on_after_the_refresh`).
    [Test]
    procedure TreeActions30_FlipEditFromRow4()
    var
        P: TestPage "NB5808 Tree Actions";
    begin
        Log.Take();
        P.OpenEdit();
        P.GoToKey(4);
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'H2|RH2;RH2;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RC7;RH8;RO8;RH2;RC1;RO1;RH1;RH2;RH2;CH2;No', P.CodeCtl.Value() + '|' + Log.Take() + Format(P.QtyCtl.Editable()));
        Check('last', 'Yes|H8|RH8;RH8;CH8;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // OnAfterGetRecord without a trace: the open's read on leaves nothing the test can see, a clean pass as on main.
    [Test]
    procedure NoTrace30_OpenRead()
    var
        P: TestPage "NB5808 No Trace";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1', P.CodeCtl.Value());
        P.Close();
        Log.Take();
    end;

    // OnAfterGetRecord writes a variable of the page: the open's read on leaves a trace, flagged.
    [Test]
    procedure GlobalTrace30_OpenRead()
    var
        P: TestPage "NB5808 Global Trace";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1', P.CodeCtl.Value());
        P.Close();
        Log.Take();
    end;

    // OnAfterGetRecord writes a SingleInstance codeunit: flagged.
    [Test]
    procedure SingleTrace30_OpenRead()
    var
        P: TestPage "NB5808 Single Trace";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1', P.CodeCtl.Value());
        P.Close();
        Log.Take();
    end;

    // OnAfterGetRecord inserts into another table: the rows read on are unchanged, so the trigger runs for each of them.
    [Test]
    procedure DbTrace30_OpenRead()
    var
        Mark: Record "NB5808 Read Mark";
        P: TestPage "NB5808 Db Trace";
    begin
        Mark.DeleteAll();
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|30', P.CodeCtl.Value() + '|' + Format(Mark.Count()));
        Check('last', 'Yes|C10|30', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Format(Mark.Count()));
        P.Close();
    end;

    // OnAfterGetRecord calls a codeunit that inserts into another table: reads on as the direct insert does.
    [Test]
    procedure DbWriteCallee30_OpenLast()
    var
        Mark: Record "NB5808 Read Mark";
        P: TestPage "NB5808 Db Callee Trace";
    begin
        Mark.DeleteAll();
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|30', P.CodeCtl.Value() + '|' + Format(Mark.Count()));
        Check('last', 'Yes|C10|30', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Format(Mark.Count()));
        P.Close();
    end;

    // OnAfterGetRecord modifies another row of the source table: the open reads on (corpus PR 2580 DirectMod30_OpenLast);
    // the row written is the same on both.
    [Test]
    procedure OtherModify30_OpenLast()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Other Modify";
    begin
        Stored(10);
        P.OpenEdit();
        Row.Get(21);
        Check('open', 'H1|99', P.CodeCtl.Value() + '|' + Format(Row.Quantity));
        P.Close();
    end;

    // OnAfterGetRecord calls Commit: keeps main's read (effects/table_write.rs), clean pass on both.
    [Test]
    procedure Commit30_OpenLast()
    var
        P: TestPage "NB5808 Commit Trace";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|' + Reads(20, 30), Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Refresh shapes unmeasured after narrowing `leave_an_unmeasured_refresh_to_main`:
    // 30 rows, standing on row 1, FlipEdit: keeps main's rows.
    [Test]
    procedure Actions30_FlipEditFromRow1()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Actions";
    begin
        Row.FillRows(30);
        P.OpenEdit();
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RH1;CH1;No', P.CodeCtl.Value() + '|' + Log.Take() + Format(P.QtyCtl.Editable()));
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // 45 rows, standing on row 1, InsertBefore: keeps main's rows.
    [Test]
    procedure Actions45_InsertBeforeFromRow1()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Actions";
    begin
        Row.FillRows(45);
        P.OpenEdit();
        Log.Take();
        Log.SetPending(0);
        P.InsertRow.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RN0;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // 60 rows, standing on row 2, InsertBefore: keeps main's rows.
    [Test]
    procedure Actions60_InsertBeforeFromRow2()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Actions";
    begin
        Row.FillRows(60);
        P.OpenEdit();
        P.GoToKey(2);
        Log.Take();
        Log.SetPending(0);
        P.InsertRow.Invoke();
        Check('action', 'O1|RO1;RO1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RC7;RO1;RH1;RN0;RO1;RO1;CO1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // 30 rows, standing on row 2, InsertBefore: keeps main's rows.
    [Test]
    procedure Actions30_InsertBeforeFromRow2()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Actions";
    begin
        Row.FillRows(30);
        P.OpenEdit();
        P.GoToKey(2);
        Log.Take();
        Log.SetPending(0);
        P.InsertRow.Invoke();
        Check('action', 'O1|RO1;RO1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RC7;RO1;RH1;RN0;RO1;RO1;CO1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // OnAfterGetRecord shows a message, whose handler runs: keeps main's read, a clean pass as on main.
    [Test]
    [HandlerFunctions('AnyMessage')]
    procedure MessageTrace30_OpenRead()
    var
        P: TestPage "NB5808 Message Trace";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1', P.CodeCtl.Value());
        P.Close();
        Log.Take();
    end;

    // A procedure OnAfterGetRecord calls writes a variable of the page: flagged.
    [Test]
    procedure CalleeTrace30_OpenRead()
    var
        P: TestPage "NB5808 Callee Trace";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1', P.CodeCtl.Value());
        P.Close();
        Log.Take();
    end;

    // An OnAfterGetRecordEvent subscriber writes a SingleInstance codeunit: flagged.
    [Test]
    procedure SubTrace30_OpenRead()
    var
        P: TestPage "NB5808 Sub Trace";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1', P.CodeCtl.Value());
        P.Close();
        Log.Take();
    end;

    // An extension's OnAfterGetRecord writes a SingleInstance codeunit: flagged.
    [Test]
    procedure ExtTrace30_OpenRead()
    var
        P: TestPage "NB5808 Ext Trace Base";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1', P.CodeCtl.Value());
        P.Close();
        Log.Take();
    end;

    [Test]
    procedure Validate30_OpenLast()
    var
        P: TestPage "NB5808 Validate";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|' + Reads(20, 30), Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    [Test]
    procedure FieldCaption30_OpenLast()
    var
        P: TestPage "NB5808 Field Caption";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|' + Reads(20, 30), Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // The read on reaches row 25, where Get on another table fails: the error rests on the assumption (main reads 20 rows and
    // opens without it, so the test fails there).
    [Test]
    procedure MissingMark30_OpenErrors()
    var
        Mark: Record "NB5808 Read Mark";
        P: TestPage "NB5808 Missing Mark";
        I: Integer;
    begin
        Mark.DeleteAll();
        for I := 1 to 30 do
            if I <> 25 then begin
                Mark."Line No." := I;
                Mark.Insert();
            end;
        Stored(10);
        asserterror P.OpenEdit();
    end;

    // OnAfterGetCurrRecord writes the source table: keeps main's read (effects/table_write.rs).
    [Test]
    procedure AgcrWrite30_OpenLast()
    var
        P: TestPage "NB5808 Agcr Write";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|RO7;RC7;RH8;RO8;RC8;RH9;RO9;RC9;RH10;RO10;RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // DeleteAll on the source table outside a codeunit: keeps main's read (effects/table_write.rs).
    [Test]
    procedure PageDelete30_OpenLast()
    var
        P: TestPage "NB5808 Page Delete";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|' + Reads(20, 30), Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Validate of a key field: keeps main's read (effects/table_write.rs).
    [Test]
    procedure KeyValidate30_OpenLast()
    var
        P: TestPage "NB5808 Key Validate";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|' + Reads(1, 20) + 'RH1;', P.CodeCtl.Value() + '|' + Log.Take());
        Check('last', 'Yes|C10|' + Reads(20, 30), Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A row trigger that writes the source table, on a view filtered after the open: the filtered view keeps main's read.
    [Test]
    procedure WriteFiltered30()
    var
        P: TestPage "NB5808 Run By Id";
    begin
        Stored(10);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Line No.", '>0');
        Check('filter', 'H1|' + Reads(1, 20) + 'RH1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // A row trigger that writes the source table, with a refresh after an action on row 1 of 60 rows: keeps main's rows.
    [Test]
    procedure WriteActions60_FlipEdit()
    var
        Row: Record "NB5808 Row";
        P: TestPage "NB5808 Write Actions";
    begin
        Row.FillRows(60);
        P.OpenEdit();
        Log.Take();
        P.FlipEdit.Invoke();
        Check('action', 'H1|RH1;RH1;RH1;RO1;RC1;RH2;RO2;RC2;RH3;RO3;RC3;RH4;RO4;RC4;RH5;RO5;RC5;RH6;RO6;RC6;RH7;RO7;RH1;RH1;CH1;', P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;

    // Editable() on the row opened on, without OnAfterGetCurrRecord (al-vm pages/open_read_on.rs `prop_reads_rec_only`).
    [Test]
    procedure NoAgcrRecExpr30_Editable()
    var
        P: TestPage "NB5808 NoAgcr RecExpr";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|No', P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        Check('last', 'Yes|C10|No', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        P.Close();
    end;

    // An expression over Rec and a page variable without OnAfterGetCurrRecord: main's read, clean pass on both.
    [Test]
    procedure NoAgcrMixed30_Editable()
    var
        P: TestPage "NB5808 NoAgcr Mixed";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|No', P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        P.Close();
    end;

    // A repeater control over a page variable without OnAfterGetCurrRecord: main's read, clean pass on both.
    [Test]
    procedure NoAgcrVarField30_Editable()
    var
        P: TestPage "NB5808 NoAgcr Var Field";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|No', P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        Check('flag', 'No', P.FlagCtl.Value());
        P.Close();
    end;

    // Editable over Rec and over a page variable on two controls without OnAfterGetCurrRecord: reads on, the same answers as main.
    [Test]
    procedure NoAgcrBothKinds30_Editable()
    var
        P: TestPage "NB5808 NoAgcr Both Kinds";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|No', P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        Check('kind', 'No', Format(P.KindCtl.Editable()));
        P.Close();
    end;

    // The same with OnAfterGetCurrRecord.
    [Test]
    procedure AgcrRecExpr30_Editable()
    var
        P: TestPage "NB5808 Agcr RecExpr";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|No', P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        Check('last', 'Yes|C10|No', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        P.Close();
    end;

    // The same over a page variable.
    [Test]
    procedure AgcrVarExpr30_Editable()
    var
        P: TestPage "NB5808 Agcr VarExpr";
    begin
        Stored(10);
        P.OpenEdit();
        Check('open', 'H1|No', P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        Check('last', 'Yes|C10|No', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Format(P.QtyCtl.Editable()));
        P.Close();
    end;

    [MessageHandler]
    procedure AnyMessage(Text: Text[1024])
    begin
    end;
}
