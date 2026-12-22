// One test per neighbor of review round 5: a subscriber's table procedure that does not read xRec, and DeleteAll(true) rows
// whose OnDelete reads only xRec's fields (both as main, clean); the same two shapes where the code reads xRec (flagged).
codeunit 51910 "NR5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SubProc_NoXRecRead()
    var
        Row: Record "NR5 Quiet";
        Subs: Codeunit "NR5 Subs";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        if Subs.GetSeen() <> 'A' then
            Error('Seen %1', Subs.GetSeen());
    end;

    [Test]
    procedure DeleteAll_FieldsOnly_Filtered()
    var
        Row: Record "NR5 Quiet";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert();
        Row."Entry No." := 2;
        Row.Name := 'B';
        Row.Insert();
        Row."Entry No." := 3;
        Row.Name := 'C';
        Row.Insert();
        Row.SetRange("Entry No.", 1, 2);
        Row.DeleteAll(true);
        if Row.GetDeletedXNames() <> 'A;B;' then
            Error('xRec names %1', Row.GetDeletedXNames());
        Row.Reset();
        if Row.Count() <> 1 then
            Error('Count %1', Row.Count());
    end;

    [Test]
    procedure SubProc_ReadsXRec()
    var
        Row: Record "NR5 Reader";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
    end;

    [Test]
    procedure DeleteAll_ViewRead_Filtered()
    var
        Row: Record "NR5 Reader";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Row.Insert();
        Row.SetRange("Entry No.", 1, 2);
        Row.DeleteAll(true);
    end;
}
