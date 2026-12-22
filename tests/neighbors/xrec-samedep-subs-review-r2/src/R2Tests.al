// Review round 2 of PR 9954. The shapes next to the bulk cells of corpus PR 1812 XRecSameDepSubTests.al (`rf=`, `rk=`,
// logged by subscribers) where no subscriber observes the row record, and a rename across two apps whose order nothing
// reads. The expected values are main's: no cell measures a trigger that reads the row record's filters or key.

// An extension in the app under test, with a lower id than XApp A's: the rename triggers of both apps run, in an order
// nothing reads.
tableextension 78421 "LT R2 Ren Ext" extends "XA R2 Ren"
{
    trigger OnBeforeRename()
    begin
    end;

    trigger OnRename()
    begin
    end;

    trigger OnAfterRename()
    begin
    end;
}

codeunit 78420 "LT R2 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA R2 Log";

    local procedure Seed(var Row: Record "XA R2 Row")
    var
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Row.Init();
            Row."Entry No." := i;
            Row.Name := Format(i);
            Row.Insert(false);
        end;
        Log.Reset();
    end;

    [Test]
    procedure Bulk_DeleteAll_True_NoSubscriber_TriggerReadsFilters()
    var
        Row: Record "XA R2 Row";
    begin
        Seed(Row);
        Row.SetFilter("Entry No.", '1..2');
        Row.DeleteAll(true);
        if Log.Get() <> 'D f=;D f=;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_ModifyAll_True_NoSubscriber_TriggerReadsKey()
    var
        Row: Record "XA R2 Row";
    begin
        Seed(Row);
        Row.SetFilter("Entry No.", '1..2');
        Row.SetCurrentKey(Name);
        Row.ModifyAll(Name, 'Z', true);
        if Log.Get() <> 'M k=Name;M k=Name;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Bulk_DeleteAll_True_NoSubscriber_TriggerReadsNothing()
    var
        Row: Record "XA R2 Plain";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Row.Init();
            Row."Entry No." := i;
            Row.Insert(false);
        end;
        Row.SetFilter("Entry No.", '1..2');
        Row.DeleteAll(true);
        Row.Reset();
        if Row.Count() <> 1 then
            Error('rows %1', Row.Count());
    end;

    [Test]
    procedure Rename_True_NoOrderRead()
    var
        Row: Record "XA R2 Ren";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert(false);
        Row.Rename(2);
    end;
}
