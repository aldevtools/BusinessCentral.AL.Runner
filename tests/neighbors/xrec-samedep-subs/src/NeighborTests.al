// The shapes next to the cells of corpus PR 1812 XRecSameDepSubTests.al (subscribers of the table events of a table and its
// extension in one dependency app). Each table "XA NB <Tag>" is placed as the Sub tables and differs in its subscribers:
// - OtherField: an OnBeforeValidateEvent subscriber on Serial, a field without OnValidate (the cells: Name only);
// - EmptyField: an OnBeforeValidateEvent subscriber with an empty field name;
// - Manual: a manual subscriber, bound;
// - TwoSubs: two subscribers of OnAfterInsertEvent in the app under test (the cells: one per app);
// - OwnEvent: a subscriber of an integration event the table declares (the cells: the table events only);
// - Raise: an OnBeforeInsertEvent subscriber that raises an error (header "Not measured");
// - ThirdDep: subscribers in XApp B and XApp C, two dependency apps besides the table's (the cells: B only);
// - Served: one OnAfterInsertEvent subscriber in the app under test (the subscriber apps of the cells, a subset);
// - Bulk: subscribers of OnBeforeModifyEvent and OnBeforeDeleteEvent, for the bulk shapes next to the measured ones.
// Each insert test reads xRec.Name in the extension's OnBeforeInsert (main refuses that read on a table whose placement
// is not measured). The expected values are BC's where the cells measure them, else main's.
codeunit 78310 "LT NB Sub Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA NB Log";

    [Test]
    procedure OtherField_Insert_True()
    var
        Row: Record "XA NB OtherField";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
        if Log.Get() <> 'BI x=NEW;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure EmptyField_Insert_True()
    var
        Row: Record "XA NB EmptyField";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
        if Log.Get() <> 'BI x=NEW;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Manual_Insert_True()
    var
        Row: Record "XA NB Manual";
        Sub: Codeunit "LT NB Manual Sub";
    begin
        Log.Reset();
        Row.DeleteAll();
        BindSubscription(Sub);
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
        UnbindSubscription(Sub);
        if Log.Get() <> 'BI x=NEW;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure TwoSubs_Insert_True()
    var
        Row: Record "XA NB TwoSubs";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
        if Log.Get() <> 'BI x=NEW;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure OwnEvent_Insert_True()
    var
        Row: Record "XA NB OwnEvent";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
        if Log.Get() <> 'BI x=NEW;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Raise_Insert_True()
    var
        Row: Record "XA NB Raise";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        asserterror Row.Insert(true);
        if GetLastErrorText() <> 'NB raised' then
            Error('error %1', GetLastErrorText());
        if Log.Get() <> '' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure ThirdDep_Insert_True()
    var
        Row: Record "XA NB ThirdDep";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
        if Log.Get() <> 'BI x=NEW;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Served_Insert_True()
    var
        Row: Record "XA NB Served";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
        if Log.Get() <> 'BI x=NEW;' then
            Error('log %1', Log.Get());
    end;
}

// The bulk shapes next to the measured ones on "XA NB Bulk" (subscribers of OnBeforeModifyEvent and OnBeforeDeleteEvent in
// the app under test): the row's record of a ModifyAll and of a DeleteAll. A codeunit of their own, so that a refusal of the
// insert tests above leaves them running on main.
codeunit 78311 "LT NB Bulk Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA NB Log";

    local procedure SeedBulk(var Row: Record "XA NB Bulk")
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(false);
        Row."Entry No." := 2;
        Row.Name := 'B';
        Row.Insert(false);
        Log.Reset();
    end;

    [Test]
    procedure Bulk_ModifyAll_True_PrimaryKey()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.SetFilter("Entry No.", '1..2');
        Row.ModifyAll(Name, 'Z', true);
        if Log.Get() <> 'BM rk=Entry No. xk=Entry No.;BM rk=Entry No. xk=Entry No.;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_ModifyAll_True_Temporary()
    var
        Row: Record "XA NB Bulk" temporary;
    begin
        SeedBulk(Row);
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Row.ModifyAll(Name, 'Z', true);
        if Log.Get() <> 'BM rk=Name xk=Name;BM rk=Name xk=Name;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_ModifyAll_True_MarkedOnly()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.SetCurrentKey(Name);
        Row.FindFirst();
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.ModifyAll(Name, 'Z', true);
        if Log.Get() <> 'BM rk=Name xk=Name;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_ModifyAll_True_SecondKey()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Row.ModifyAll(Name, 'Z', true);
        if Log.Get() <> 'BM rk=Entry No. xk=Entry No.;BM rk=Entry No. xk=Entry No.;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_DeleteAll_True_NoFilter()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.DeleteAll(true);
        if Log.Get() <> 'BD rf=;BD rf=;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_DeleteAll_True_FilterGroup()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.FilterGroup(2);
        Row.SetFilter("Entry No.", '1..2');
        Row.FilterGroup(0);
        Row.DeleteAll(true);
        if Log.Get() <> 'BD rf=;BD rf=;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_DeleteAll_True_Filtered()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.SetFilter("Entry No.", '1..2');
        Row.DeleteAll(true);
        if Log.Get() <> 'BD rf=Entry No.: 1..2;BD rf=Entry No.: 1..2;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_DeleteAll_True_OrFilter()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.SetFilter("Entry No.", '1|2');
        Row.DeleteAll(true);
        if Log.Get() <> 'BD rf=;BD rf=;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_DeleteAll_True_WildcardFilter()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.SetFilter(Name, '@?');
        Row.DeleteAll(true);
        if Log.Get() <> 'BD rf=;BD rf=;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_DeleteAll_True_NoRowMatches()
    var
        Row: Record "XA NB Bulk";
    begin
        SeedBulk(Row);
        Row.SetFilter("Entry No.", '8..9');
        Row.DeleteAll(true);
        if Log.Get() <> '' then
            Error('log %1', Log.Get());
    end;
}
