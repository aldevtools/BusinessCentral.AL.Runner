// Session-open code copies the login's value. This app's Company Triggers subscriber copies it to a row of this app, the
// dependency app's second login subscriber to another key and to a row of its own.
table 81201 "LIC Own Copy"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
}

codeunit 81202 "LIC Own Copier"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure CopyAtOpen()
    var
        Copied: Record "LIC Own Copy";
        Login: Codeunit "LIC Login";
    begin
        if Copied.Get(1) then
            Copied.Delete();
        Copied."Entry No." := 1;
        Copied.Name := CopyStr(Login.ReadKey(), 1, MaxStrLen(Copied.Name));
        Copied.Insert();
    end;
}

codeunit 81205 "LIC Held Copy"
{
    SingleInstance = true;

    var
        Value: Text;

    procedure Keep(NewValue: Text)
    begin
        Value := NewValue;
    end;

    procedure Kept(): Text
    begin
        exit(Value);
    end;
}

// Runs after OnAfterLogin (corpus:"LT IE9 Tests A" measured that order) and keeps the value in a SingleInstance global
// and in a key of this app.
codeunit 81206 "LIC Open Copier"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure KeepAtOpen()
    var
        Held: Codeunit "LIC Held Copy";
        Login: Codeunit "LIC Login";
    begin
        Held.Keep(Login.ReadKey());
        IsolatedStorage.Set('LicOwnCopy', Login.ReadKey(), DataScope::Module);
    end;
}

codeunit 81200 "LIC Copy Tests"
{
    Subtype = Test;

    [Test]
    procedure Test_Copy1_RowHoldsTheLoginValue()
    var
        Copied: Record "LIC Copy";
    begin
        Copied.Get(1);
        if Copied.Name <> 'vLogin' then
            Error('copy %1', Copied.Name);
    end;
}

// Its reach has no isolated storage: main runs it, and it stays unmarked.
codeunit 81203 "LIC Reads No Storage"
{
    Subtype = Test;

    [Test]
    procedure Test_Copy2_OwnRowCanBeRead()
    var
        Copied: Record "LIC Own Copy";
    begin
        if Copied.IsEmpty() then
            Error('no copy');
    end;

    [Test]
    procedure Test_Copy3_NothingRead()
    begin
    end;

    [Test]
    procedure Test_Copy6_GlobalHeldAtOpen()
    var
        Held: Codeunit "LIC Held Copy";
    begin
        if Held.Kept() <> 'vLogin' then
            Error('copy %1', Held.Kept());
    end;
}

codeunit 81204 "LIC Uses Storage"
{
    Subtype = Test;

    [Test]
    procedure Test_Copy4_OwnRowOnly()
    var
        Copied: Record "LIC Own Copy";
    begin
        if Copied.IsEmpty() then
            Error('no copy');
    end;

    [Test]
    procedure Test_Copy5_OtherKeyHoldsTheLoginValue()
    var
        Login: Codeunit "LIC Login";
    begin
        if Login.ReadCopiedKey() <> 'vLogin' then
            Error('copy %1', Login.ReadCopiedKey());
    end;

    [Test]
    procedure Test_Copy7_KeyCopiedAtOpenByCompanyTriggers()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('LicOwnCopy', DataScope::Module, Value) then
            Error('no key');
        if Value <> 'vLogin' then
            Error('copy %1', Value);
    end;
}
