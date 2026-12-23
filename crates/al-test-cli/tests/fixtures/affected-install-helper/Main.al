codeunit 50500 "Repro Helper"
{
    procedure Two(): Integer
    begin
        exit(2);
    end;
}
codeunit 50501 "Repro Other"
{
    procedure Three(): Integer
    begin
        exit(3);
    end;
}
codeunit 50502 "Repro Helper Tests"
{
    Subtype = Test;
    [Test]
    procedure UsesHelper()
    var
        H: Codeunit "Repro Helper";
    begin
        if H.Two() <> 2 then Error('two');
    end;
}
codeunit 50503 "Repro Other Tests"
{
    Subtype = Test;
    [Test]
    procedure UsesOther()
    var
        O: Codeunit "Repro Other";
    begin
        if O.Three() <> 3 then Error('three');
    end;
}
table 50506 "Init Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Description; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
}
codeunit 50505 "Init Helper"
{
    procedure Write()
    var
        R: Record "Init Row";
    begin
        R.DeleteAll();
        R."No." := 1;
        R.Description := 'init-one';
        R.Insert();
    end;
}
codeunit 50504 "Init Sub"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        H: Codeunit "Init Helper";
    begin
        H.Write();
    end;
}
codeunit 50507 "Init Row Tests"
{
    Subtype = Test;
    [Test]
    procedure SeesInitRow()
    var
        R: Record "Init Row";
    begin
        R.Get(1);
        if R.Description <> 'init-one' then Error('init row');
    end;
}
