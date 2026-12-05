codeunit 62553 "NB FS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB FS Log";
        Data: Codeunit "NB FS Data";

    local procedure NoPartRan(Entries: Text)
    begin
        if (StrPos(Entries, 'S.') > 0) or (StrPos(Entries, 'L.') > 0) or (StrPos(Entries, 'F.') > 0) then
            Error('a part ran: %1', Entries);
    end;

    // Served: the shapes the probe measures. No part runs a trigger.

    [Test]
    procedure List_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure Card_FirstStays()
    var
        Host: TestPage "NB FS Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure List_LastStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.Last();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure Worksheet_LastStays()
    var
        Host: TestPage "NB FS Worksheet";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.Last();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure List_PartMovedThenFirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Lines.Next();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
        if Host.Lines.ChildNo.Value <> '12' then
            Error('the part left its row: %1', Host.Lines.ChildNo.Value);
    end;

    // Refused: the stays the probe does not measure.

    [Test]
    procedure Card_LastStays()
    var
        Host: TestPage "NB FS Card";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.Last();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure List_ChangedRowFirst()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.Name.SetValue('Changed');
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure FilterLink_FirstStays()
    var
        Host: TestPage "NB FS Filter Link List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure FindPart_FirstStays()
    var
        Host: TestPage "NB FS Find Part List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure LinkValueChange_FirstStays()
    var
        Host: TestPage "NB FS Link Change Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure PartFiltered_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Entry No.", '12');
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
    end;
}

codeunit 62554 "NB FS Report Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB FS Log";
        Data: Codeunit "NB FS Data";

    // Unchanged: the shapes beside a stay. Each reports its log, so any change shows as another message.

    [Test]
    procedure Report_List_FirstMoves()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Next();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_List_GoToKeyStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.GoToKey(1);
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_PlainList_FirstStays()
    var
        Host: TestPage "NB FS Plain List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_PartOwnFirst()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Lines.Next();
        Log.Take();
        Host.Lines.First();
        Error('log: %1', Log.Take());
    end;
}
