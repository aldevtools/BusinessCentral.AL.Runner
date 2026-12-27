InstallCompanyOpenSoapClient => {
    id: "install-company-open-soap-client",
    assumed: "The Company Triggers OnCompanyOpen and OnCompanyOpenCompleted subscribers of every app run in each app's install session with a SOAP client, Session.CurrentClientType() answers SOAP there: Microsoft's and the late apps' company open in the install baseline, as the apps under test's and the partner dependency apps' did. So a subscriber that writes only for a Web, Windows, Desktop, Tablet or Phone client (System Application's System Initialization Impl., codeunit 151, for the table Signup Context Values) writes nothing there, and the install run follows what the subscribers did write (`install-company-triggers-all-apps`).",
    tests: "No Microsoft test: the tables the subscribers of other apps write marked nearly every test of a run with install-company-triggers-all-apps, among them Signup Context Values that System Initialization Impl. writes only for a client (al-runner issue 10774).",
    probe: "Corpus branch probe-10774-install-company-triggers, commit ca697fadf (draft corpus PR 2215), install-upgrade/IeInstallSessionTests.al and the Login Tables column: measured on the three BC versions the corpus CI runs, identical. The install session of every app (14 sessions, both companies and the blank company, every call of OnAfterInitialization, OnCompanyOpen, OnAfterLogin and OnCompanyOpenCompleted) reports client SOAP and reads 0 rows of Signup Context Values; the test session (Web) also reads 0 rows. Not measured: the writes of Microsoft's subscribers to other tables in the install session, and User Login there (the blank company cannot be read).",
    awaiting: Awaiting {
        issues: &[10774],
        cases: &["no-open-probe:probe-10774-install-company-triggers"],
        since: "2026-12-13",
    },
}
