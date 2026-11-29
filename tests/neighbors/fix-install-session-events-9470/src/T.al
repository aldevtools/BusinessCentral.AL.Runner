// App under test T: its own install codeunit and its own Company Triggers and System Initialization subscribers, and the
// tests that read the log of the install sessions of D and T.
codeunit 52950 "IS T Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('T install per company');
    end;

    trigger OnInstallAppPerDatabase()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('T install per database');
    end;
}

codeunit 52951 "IS T Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('T OnCompanyOpen');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure CompanyOpenCompleted()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('T OnCompanyOpenCompleted');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure AfterInitialization()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('T OnAfterInitialization');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('T OnAfterLogin');
    end;
}

codeunit 52952 "IS Events Tests"
{
    Subtype = Test;

    // The log rows from the first row of kind `FromKind` (empty: the first row) up to, without, the first later row of kind
    // `ToKind`.
    local procedure Between(FromKind: Text; ToKind: Text): Text
    var
        Log: Record "IS Log";
        Seq: Text;
        Started: Boolean;
    begin
        Started := FromKind = '';
        Log.SetCurrentKey(Id);
        if Log.FindSet() then
            repeat
                if Started and (Log.Kind = ToKind) then
                    exit(Seq);
                if Started then
                    Seq += Log.Kind + ';';
                if Log.Kind = FromKind then
                    Started := true;
            until Log.Next() = 0;
        exit('no row ' + ToKind + ': ' + Seq);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1', Actual);
    end;

    [Test]
    procedure AppUnderTest_OwnSession_LoginEventsBeforeCompanyOpen()
    var
        W: Codeunit "IS Log Write";
    begin
        // IsInstallSessionTests.al:65 (corpus PR 1589): OnAfterInitialization, OnCompanyOpen, OnAfterLogin,
        // OnCompanyOpenCompleted, then the per-company and the per-database install code.
        Check(W.Sequence('T '), 'T OnAfterInitialization;T OnCompanyOpen;T OnAfterLogin;T OnCompanyOpenCompleted;T install per company;T install per database;');
    end;

    [Test]
    procedure PartnerDependency_OwnSubscribers_BeforeItsInstallCode()
    begin
        // D's own install session: its own subscribers before its install code (BfInstallTests.al:125-140,
        // G1sInstallSessionTests.al:99).
        Check(Between('', 'D install per company'), 'D OnAfterInitialization;D OnCompanyOpen;D OnAfterLogin;D OnCompanyOpenCompleted;');
    end;

    [Test]
    procedure PartnerDependency_NoInstallCode_NoCompanyOpen()
    begin
        // E has no install code, F only per-database install code: neither session raises the Company Triggers.
        Check(Between('D install per database', 'F install per database'), '');
    end;

    [Test]
    procedure PartnerDependency_PerDatabaseOnly_NoCompanyOpen()
    begin
        Check(Format(StrPos(Between('', 'F install per database'), 'F OnCompanyOpen') = 0), 'Yes');
    end;

    [Test]
    procedure PartnerDependency_EarlierAppsSubscribers_RunInItsSession()
    begin
        // K's install session: the subscribers of D, E and F (installed before it), in ascending codeunit id per event.
        Check(Between('F install per database', 'K install per company'), 'D OnAfterInitialization;D OnCompanyOpen;F OnCompanyOpen;D OnAfterLogin;D OnCompanyOpenCompleted;E OnCompanyOpenCompleted;');
    end;

    [Test]
    procedure PartnerDependency_SubscriberFails_InstallCodeRunsWithoutThem()
    begin
        // G's OnCompanyOpen subscriber fails in G's own session: the runner rolls the Company Triggers back and runs G's
        // install code as before.
        Check(Between('K install per company', 'G install per company'), '');
    end;
}
