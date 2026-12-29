// Install code copies the rows of a table that has a group 1 set on Flag (rows 2 and 4): main copies all five. The copy stays in
// the store, so a test that makes the call main refuses must not read it.
table 97960 "G1T Row"
{
    fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97961 "G1T Copy"
{
    fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 97960 "G1T Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var R, Holder : Record "G1T Row"; Dt: DataTransfer; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Insert();
        end;
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.FilterGroup(0);
        Dt.SetTables(Database::"G1T Row", Database::"G1T Copy");
        Dt.AddFieldValue(R.FieldNo(Id), R.FieldNo(Id));
        Dt.CopyRows();
    end;
}

codeunit 97961 "G1T Copied Alone"
{
    Subtype = Test;

    [Test]
    procedure T()
    var C: Record "G1T Copy";
    begin
        if C.Count() <> 5 then Error('copied %1', C.Count());
    end;
}

codeunit 97962 "G1T Copied Then Count"
{
    Subtype = Test;

    [Test]
    procedure T()
    var C: Record "G1T Copy"; Holder, Other : Record "G1T Row"; Copied: Integer;
    begin
        Copied := C.Count();
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.FilterGroup(0);
        if Other.Count() <> 2 then Error('count');
        if Copied <> 5 then Error('copied %1', Copied);
    end;
}
