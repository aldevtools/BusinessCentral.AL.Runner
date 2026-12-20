codeunit 50300 "N10774 Writer Tests"
{
    Subtype = Test;

    // The same table written by a dependency app's own subscriber: not the writer the probe measured, it keeps its mark.
    [Test]
    procedure SignupContextValues_RowOfDependencyApp()
    var
        Values: Record "Signup Context Values";
    begin
        if Values.Count() = 0 then
            Error('row missing');
    end;

    // A table another app's Company Triggers subscriber writes (not measured): still reads its install row, flagged.
    [Test]
    procedure DependencyRow_WrittenByItsSubscriber()
    var
        Row: Record "N10774 Dep Row";
    begin
        if Row.Count() = 0 then
            Error('row missing');
    end;

    // What the app's own install code wrote after it read the table the other app's subscriber wrote: the mark follows it too.
    [Test]
    procedure InstallResult_ReadsTheDependencyRows()
    var
        Result: Record "N10774 Install Result";
    begin
        if not Result.Get('X') then
            Error('row missing');
    end;

    // A table the app's own Company Triggers subscriber writes in its own install session: pinned, no mark.
    [Test]
    procedure OwnRow_WrittenByOwnSubscriber()
    var
        Own: Record "N10774 Own Row";
    begin
        if Own.Count() = 0 then
            Error('row missing');
    end;

    // A test that touches no table.
    [Test]
    procedure NoTableRead()
    begin
    end;
}

table 50302 "N10774 Install Result"
{
    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Seen; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50303 "N10774 Own Row"
{
    fields { field(1; Id; Code[10]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50302 "N10774 Own Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Own: Record "N10774 Own Row";
    begin
        Own.Id := CopyStr(Format(Own.Count() + 1), 1, MaxStrLen(Own.Id));
        Own.Insert();
    end;
}

// Per-company install code of the app under test: the Company Triggers subscribers of the apps installed before it run in its
// install session, and what they write marks the tests that read it (assumption install-company-triggers-all-apps).
codeunit 50301 "N10774 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Result: Record "N10774 Install Result";
        Dep: Record "N10774 Dep Row";
    begin
        Result.Id := 'X';
        Result.Seen := Dep.Count();
        Result.Insert();
    end;
}
