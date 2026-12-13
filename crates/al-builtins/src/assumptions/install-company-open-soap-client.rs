InstallCompanyOpenSoapClient => {
    id: "install-company-open-soap-client",
    assumed: "The Company Triggers OnCompanyOpen and OnCompanyOpenCompleted subscribers of every app run in each app's install session with a SOAP client, Session.CurrentClientType() answers SOAP there: Microsoft's and the late apps' company open in the install baseline, as the apps under test's and the partner dependency apps' did. So System Application's System Initialization Impl. (codeunit 151), whose OnCompanyOpen subscriber writes only for a Web, Windows, Desktop, Tablet or Phone client, writes nothing in the install session, and the table Signup Context Values holds no row after the install and none in the test session, where Base Application's Checklist Events reads it at the login. Only that table, for that writer, is left unmarked by install-company-triggers-all-apps; every other table the subscribers of the other apps write stays marked.",
    tests: "No Microsoft test: the reading of Signup Context Values at the login marked nearly every test of a run with install-company-triggers-all-apps (al-runner issue 10774).",
    probe: "Corpus branch probe-10774-install-company-triggers, commit ca697fadf (draft PR not open yet), install-upgrade/IeInstallSessionTests.al and the Login Tables column: measured on a local server of each of the three supported majors, identical. The install session of every app (14 sessions, both companies and the blank company, every call of OnAfterInitialization, OnCompanyOpen, OnAfterLogin and OnCompanyOpenCompleted) reports client SOAP and reads 0 rows of Signup Context Values; the test session (Web) also reads 0 rows. Not measured: the writes of Microsoft's subscribers to other tables in the install session, and User Login there (the blank company cannot be read).",
    awaiting: Awaiting {
        issues: &[10774],
        cases: &["no-open-probe:probe-10774-install-company-triggers"],
        since: "2026-12-13",
    },
}
