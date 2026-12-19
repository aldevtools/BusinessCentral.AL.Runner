codeunit 50300 "N10774 Tests"
{
    Subtype = Test;

    // The table System Application's System Initialization writes when the company opens, for a client of the Web,
    // Windows, Desktop, Tablet or Phone type only: the install session has a SOAP client (corpus branch
    // probe-10774-install-company-triggers), so it holds no row after the install and none in the test session.
    [Test]
    procedure SignupContextValues_HasNoRows()
    var
        Values: Record "Signup Context Values";
    begin
        if Values.Count() <> 0 then
            Error('Signup Context Values holds %1 rows', Values.Count());
    end;

    [Test]
    procedure SignupContextValues_IsEmpty()
    var
        Values: Record "Signup Context Values";
    begin
        if not Values.IsEmpty() then
            Error('Signup Context Values is not empty');
    end;

    // The environment login row System Initialization writes in the same guarded block: the test session (Web) has it.
    [Test]
    procedure UserLoggedInEnvironment_CurrentUser()
    var
        Tracker: Codeunit "User Login Time Tracker";
    begin
        if not Tracker.UserLoggedInEnvironment(UserSecurityId()) then
            Error('the current user has no environment login');
    end;

    // A test that touches neither table.
    [Test]
    procedure NoTableRead()
    begin
    end;
}

// Per-company install code of the app under test: the Company Triggers subscribers of the apps installed before it run in its
// install session, and what they write marks the tests that read it (assumption install-company-triggers-all-apps).
codeunit 50301 "N10774 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}
