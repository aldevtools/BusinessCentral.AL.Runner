// Install code keeps the name or number of the pair outside a table: in isolated storage, in a number sequence and in a
// single instance that a later install routine writes to a table.
table 50604 "MTM From Single"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50660 "MTM Install Single"
{
    SingleInstance = true;

    var
        Kept: Integer;

    procedure Keep(Value: Integer)
    begin
        Kept := Value;
    end;

    procedure Get(): Integer
    begin
        exit(Kept);
    end;
}

codeunit 50661 "MTM Install Keeps"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Obj: Record AllObj;
        Single: Codeunit "MTM Install Single";
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        IsolatedStorage.Set('mtm-install', Obj."Object Name", DataScope::Module);
        NumberSequence.Insert('MTM Install', Obj."Object ID");
        Single.Keep(Obj."Object ID");
    end;
}

codeunit 50662 "MTM Install Writes Single"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        FromSingle: Record "MTM From Single";
        Single: Codeunit "MTM Install Single";
    begin
        FromSingle.Id := Single.Get();
        FromSingle.Insert();
    end;
}

codeunit 50663 "MTM Install Kept Reads"
{
    Subtype = Test;

    [Test]
    procedure Install_ReadsIsolatedStorage()
    var
        Kept: Text;
    begin
        if not IsolatedStorage.Get('mtm-install', DataScope::Module, Kept) then
            Error('no value');
    end;

    [Test]
    procedure Install_ReadsNumberSequence()
    begin
        if NumberSequence.Current('MTM Install') <> 50600 then
            Error('number');
    end;

    [Test]
    procedure Install_ReadsTableWrittenFromSingle()
    var
        FromSingle: Record "MTM From Single";
    begin
        if not FromSingle.Get(50600) then
            Error('no row');
    end;
}
