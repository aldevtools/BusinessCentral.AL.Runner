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
    procedure Served_ViewOfTwentyFive()
    var
        Row: Record "NB EV Row";
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr";
        Trace: Text;
        I: Integer;
    begin
        Seed();
        for I := 1 to 25 do begin
            Row.Init();
            Row."No." := 'R' + Format(2000 + I);
            Row.Qty := 25;
            Row.Insert();
        end;
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyFilter.SetValue(25);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        for I := 1 to 20 do
            Trace += '|' + Format(P.Next());
        Trace += '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Log.ClearEntries();
        Trace += '|' + Format(P.Last()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Log.ClearEntries();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        P.Close();
        if Trace <> 'A:filter;A:done;C:R2001|R2001|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|Yes|R2021|C:R2002;C:R2003;C:R2004;C:R2005;C:R2006;C:R2007;C:R2008;C:R2009;C:R2010;C:R2011;C:R2012;C:R2013;C:R2014;C:R2015;C:R2016;C:R2017;C:R2018;C:R2019;C:R2020;C:R2021|Yes|R2025|C:R2025|Yes|R2001|C:R2001' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Served_StoredRowsSameFilter()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr Cells";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.AddRows.SetValue(1);
        Trace := Log.Dump() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        if Trace <> 'A:insert;A:done;C:R3001|R3001|Yes|R3002|C:R3002|Yes|R3001' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Served_Lookup_Two()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Curr Cells";
        Trace: Text;
    begin
        Seed();
        Log.Clear();

        P.OpenView();
        Log.ClearEntries();
        P.QtyLookup.Lookup();
        Trace := Log.Dump() + '|' + P.QtyLookup.Value() + '|' + P.NoCtl.Value();
        Log.ClearEntries();
        Trace += '|' + Format(P.Next()) + '|' + P.NoCtl.Value() + '|' + Log.Dump();
        Trace += '|' + Format(P.First()) + '|' + P.NoCtl.Value();
        P.Close();
        if Trace <> 'L;A:filter;A:done|2||No|R1002|C:R1002|Yes|R1002' then
            Error('%1', Trace);
    end;

    [Test]
    procedure Served_ExtensionDeclaresCurr()
    var
        Log: Codeunit "NB EV Log";
        P: TestPage "NB EV Plain";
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

// The refusals after a Lookup's held empty page, in their own codeunit: a refused test leaves the session refused for the tests
// after it in the same codeunit.
codeunit 50121 "NB EV Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure Refused_Lookup_FirstBeforeNext()
    var
        P: TestPage "NB EV Curr Cells";
    begin
        SeedTwo();
        P.OpenView();
        P.QtyLookup.Lookup();
        P.First();
        P.Close();
    end;

    [Test]
    procedure Refused_Lookup_SecondNext()
    var
        P: TestPage "NB EV Curr Cells";
    begin
        SeedTwo();
        P.OpenView();
        P.QtyLookup.Lookup();
        P.Next();
        P.Next();
        P.Close();
    end;

    local procedure SeedTwo()
    var
        Row: Record "NB EV Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'R1002';
        Row.Qty := 2;
        Row.Insert();
        Row."No." := 'R1003';
        Row.Insert();
    end;
}
