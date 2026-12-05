codeunit 50120 "NB EV Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "NB EV Row";
        Qty: Integer;
        I: Integer;
        N: Integer;
    begin
        Row.DeleteAll();
        N := 1000;
        for Qty := 1 to 7 do
            for I := 1 to Qty do begin
                N += 1;
                Row.Init();
                Row."No." := 'R' + Format(N);
                Row.Qty := Qty;
                Row.Insert();
            end;
    end;

    [Test]
    procedure Main_ViewStaysEmpty()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(9);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_FilterGroup4()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilterGroup4.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_Both()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Both";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_Both_UpdateTrue()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Both";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilterTrue.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_TemporarySource()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr Temp";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Served_Curr_Two()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        if Trace <> 'A:filter;A:done;C:R1002|R1002|Yes|R1003|C:R1003|Yes|R1002' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Served_Curr_One()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(1);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        if Trace <> 'A:filter;A:done;C:R1001|R1001|No|R1001||Yes|R1001' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Served_Curr_Four_Group2()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();
        Log.SetStartKey('GROUP2');
        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(4);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        if Trace <> 'A:filter;A:done;C:R1007|R1007|Yes|R1008|C:R1008|Yes|R1007' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Unread_OnInit_Curr_Two()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr Init";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        if Trace <> 'A:filter;A:done;C:R1002|R1002|Yes|R1003|C:R1003|Yes|R1002' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Unread_ViewOfThree()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(3);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        if Trace <> 'A:filter;A:done;C:R1004|R1004|Yes|R1005|C:R1005|Yes|R1004' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Unread_ViewOfSix()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(6);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        if Trace <> 'A:filter;A:done;C:R1016|R1016|Yes|R1017|C:R1017|Yes|R1016' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Main_ViewOfSeven()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(7);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_UpdateTrue_Curr()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilterTrue.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_FilterGroups0And2()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilterGroups0And2.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_RecOnRow()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilterFind.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_RecMarks()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilterMark.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_OpenEdit_Curr()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenEdit();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_RecOnly()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Rec";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_CurrWithNewRecord()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr New";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_Worksheet()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr Sheet";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_ExtensionDeclaresGetRecord()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr Ext";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_PageExtensionVariable()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.ExtQty.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;

    [Test]
    procedure Main_ExtensionModifiesControl()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilterModified.SetValue(2);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        Error('%1', Trace);
    end;
}
