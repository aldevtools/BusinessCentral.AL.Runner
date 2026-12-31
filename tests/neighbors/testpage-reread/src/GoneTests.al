// The row a page would read again is no longer what the page's view holds: deleted, renamed, moved out of a filter. The value
// is read in a TryFunction, so the log still shows the triggers when the page is closed.
codeunit 50211 "RN Gone Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RN Log";
        Change: Codeunit "RN Change";

    local procedure Init()
    var
        Row: Record "RN Row";
        Line: Record "RN Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Row."No." := 'X';
        Row.Txt := 'old';
        Row.Kind := 'A';
        Row.Insert();
        Row."No." := 'Y';
        Row.Txt := 'yold';
        Row.Insert();
        Line.Owner := 'W';
        Line."Line No." := 1;
        Line.Insert();
        Commit();
        Log.Take();
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got:%1', Got);
    end;

    [TryFunction]
    local procedure TryCard(var P: TestPage "RN Card"; var T: Text)
    begin
        T := P."No.".Value() + ',' + P.Txt.Value();
    end;

    local procedure Card(var P: TestPage "RN Card") T: Text
    begin
        if not TryCard(P, T) then
            T := GetLastErrorText();
        T += ' e=' + Log.Take();
    end;

    [TryFunction]
    local procedure TryFiltered(var P: TestPage "RN Filtered"; var T: Text)
    begin
        T := P."No.".Value() + ',' + P.Txt.Value();
    end;

    local procedure Filtered(var P: TestPage "RN Filtered") T: Text
    begin
        if not TryFiltered(P, T) then
            T := GetLastErrorText();
        T += ' e=' + Log.Take();
    end;

    [TryFunction]
    local procedure TryList(var P: TestPage "RN List"; var T: Text)
    begin
        T := P."No.".Value() + ',' + P.Txt.Value();
    end;

    local procedure List(var P: TestPage "RN List") T: Text
    begin
        if not TryList(P, T) then
            T := GetLastErrorText();
        T += ' e=' + Log.Take();
    end;

    [TryFunction]
    local procedure TryJump(var P: TestPage "RN Jump"; var T: Text)
    begin
        T := P."No.".Value() + ',' + P.Txt.Value();
    end;

    local procedure Jump(var P: TestPage "RN Jump") T: Text
    begin
        if not TryJump(P, T) then
            T := GetLastErrorText();
        T += ' e=' + Log.Take();
    end;

    [Test]
    procedure RowDeleted()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
        W.Del.Invoke();
        Check(Card(P), 'The TestPage is not open. e=');
    end;

    [Test]
    procedure RowRenamed()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
        W.Ren.Invoke();
        Check(Card(P), 'X2,old e=GX2 F(=) GX2 CX2');
    end;

    [Test]
    procedure RowLeavesTableView()
    var
        P: TestPage "RN Filtered";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
        W.Out.Invoke();
        Check(Filtered(P), 'The TestPage is not open. e=Q Z');
    end;

    [Test]
    procedure RowLeftView_ThenClose()
    var
        P: TestPage "RN Filtered";
        W: TestPage "RN Writer";
        T: Text;
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        W.Out.Invoke();
        Log.Take();
        asserterror P.Close();
        T := GetLastErrorText();
        P.OpenEdit();
        Check(T + ' e=' + Log.Take(), 'The TestPage is not open. e=GX CX');
    end;

    [Test]
    procedure RowLeavesTestFilter()
    var
        P: TestPage "RN Card";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        P.Filter.SetFilter(Txt, 'old');
        P.First();
        Log.Take();
        W.PutX.Invoke();
        Check(Card(P), 'The TestPage is not open. e=F(=)');
    end;

    [Test]
    procedure View_RowLeftTableView()
    var
        P: TestPage "RN Filtered";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Change.Kind('X', 'B');
        Log.Take();
        P.View().Invoke();
        Check(Filtered(P), 'The TestPage is not open. e=Q Z');
    end;

    [Test]
    procedure View_RowDeleted()
    var
        Row: Record "RN Row";
        P: TestPage "RN Card";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Row.Get('X');
        Row.Delete();
        Log.Take();
        P.View().Invoke();
        Check(Card(P), 'The TestPage is not open. e=F(=)');
    end;

    [Test]
    procedure View_RowRenamed()
    var
        Row: Record "RN Row";
        P: TestPage "RN Card";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Row.Get('X');
        Row.Rename('X2');
        Log.Take();
        P.View().Invoke();
        Check(Card(P), 'The TestPage is not open. e=F(=)');
    end;

    [Test]
    procedure View_OnFindRecordMoves()
    var
        P: TestPage "RN Jump";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Change.Txt('X', 'code');
        Log.Take();
        P.View().Invoke();
        Check(Jump(P), 'The TestPage is not open. e=F(=) GY CY');
    end;

    [Test]
    procedure OnFindRecordMoves()
    var
        P: TestPage "RN Jump";
        W: TestPage "RN Writer";
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
        W.PutX.Invoke();
        Check(Jump(P), 'The TestPage is not open. e=F(=) GY CY');
    end;

    local procedure OpenList(var P: TestPage "RN List"; var W: TestPage "RN Writer")
    begin
        Init();
        P.OpenEdit();
        P.First();
        W.OpenEdit();
        Log.Take();
    end;

    [Test]
    procedure List_RowDeleted()
    var
        P: TestPage "RN List";
        W: TestPage "RN Writer";
    begin
        OpenList(P, W);
        W.Del.Invoke();
        Check(List(P), 'Y,yold e=GY F(=) GY CY');
    end;

    [Test]
    procedure List_RowRenamed()
    var
        P: TestPage "RN List";
        W: TestPage "RN Writer";
    begin
        OpenList(P, W);
        W.Ren.Invoke();
        Check(List(P), 'X2,old e=GX2 F(=) GX2 CX2');
    end;

    [Test]
    procedure List_RowInserted()
    var
        P: TestPage "RN List";
        W: TestPage "RN Writer";
    begin
        OpenList(P, W);
        W.Ins.Invoke();
        Check(List(P), 'X,old e=GW F(=) GW CW');
    end;

    [Test]
    procedure List_RowLeavesTestFilter()
    var
        P: TestPage "RN List";
        W: TestPage "RN Writer";
    begin
        OpenList(P, W);
        P.Filter.SetFilter(Txt, '*old');
        P.First();
        Log.Take();
        W.PutX.Invoke();
        Check(List(P), 'Y,yold e=F(=) GY F(=) GY CY');
    end;

    [Test]
    procedure List_OnlyRowLeavesTestFilter()
    var
        P: TestPage "RN List";
        W: TestPage "RN Writer";
    begin
        OpenList(P, W);
        P.Filter.SetFilter(Txt, 'old');
        P.First();
        Log.Take();
        W.PutX.Invoke();
        Check(List(P), ', e=F(=) C');
    end;

    [Test]
    procedure List_View_RowDeleted()
    var
        Row: Record "RN Row";
        P: TestPage "RN List";
    begin
        Init();
        P.OpenEdit();
        P.First();
        Row.Get('X');
        Row.Delete();
        Log.Take();
        P.View().Invoke();
        Check(List(P), 'Y,yold e=F(=) GY F(=) GY CY');
    end;

    [Test]
    procedure List_View_RowLeftTestFilter()
    var
        P: TestPage "RN List";
    begin
        Init();
        P.OpenEdit();
        P.Filter.SetFilter(Txt, '*old');
        P.First();
        Change.Txt('X', 'code');
        Log.Take();
        P.View().Invoke();
        Check(List(P), 'Y,yold e=F(=) GY F(=) GY CY');
    end;

    [Test]
    procedure Doc_LineDeleted()
    var
        Line: Record "RN Line";
        P: TestPage "RN Doc";
        W: TestPage "RN Writer";
        T: Text;
    begin
        Init();
        Line.Owner := 'X';
        Line."Line No." := 1;
        Line.Txt := 'l1';
        Line.Insert();
        Line."Line No." := 2;
        Line.Txt := 'l2';
        Line.Insert();
        P.OpenEdit();
        P.First();
        P.Lines.First();
        W.OpenEdit();
        Log.Take();
        W.DelLine.Invoke();
        T := P.Lines.Txt.Value();
        Check(T + ' e=' + Log.Take(), 'l2 e=pG2 pG2 pC2');
    end;
}
