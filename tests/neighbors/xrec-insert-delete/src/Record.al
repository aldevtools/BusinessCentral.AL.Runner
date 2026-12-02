// Neighbors of the record facts `record_as_measured` reads (crates/al-vm/src/records/insert_delete_xrec.rs): an adhoc key
// (the probe sets only a declared key, XRecInsDelTests.al:881) and marks without MarkedOnly (the probe marks only together with
// MarkedOnly, :856, :1055). Both keep main's xRec.

codeunit 50946 "NXI Insert_AdhocKey"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    [Test]
    procedure Insert_AdhocKey()
    var
        Row: Record "NXI Row";
    begin
        Log.Reset('');
        Row.SetCurrentKey(Name);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50947 "NXI Delete_MarksNoMarkedOnly"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    [Test]
    procedure Delete_MarksNoMarkedOnly()
    var
        Row: Record "NXI Row";
    begin
        Row."Entry No." := 1;
        Row.Name := 'OLD';
        Row.Insert(false);
        Log.Reset('');
        Row.Get(1);
        Row.Mark(true);
        Row.Delete(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}
