//! GetBySystemId reads the rows of the company the record was changed to, or the RecordRef was opened in (al-runner issue 10911;
//! corpus PR 2351, record/system-fields/GetBySystemIdOtherCompany.al, the same on every supported major). The routines carry the
//! names of its cells.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;

const SRC: &str = r#"
table 50910 "SID Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { } }
}
table 50911 "SID Shared"
{
    DataPerCompany = false;
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { } }
}
table 2000000006 Company
{
    DataPerCompany = false;
    fields
    {
        field(1; Name; Text[30]) { }
        field(2; "Evaluation Company"; Boolean) { }
        field(3; "Display Name"; Text[250]) { }
        field(8000; Id; Guid) { }
        field(8005; "Business Profile Id"; Text[250]) { }
    }
    keys { key(PK; Name) { } }
}
codeunit 50100 C
{
    local procedure Setup(InOwn: Boolean; InOther: Boolean)
    var
        Company: Record Company;
        Row: Record "SID Row";
    begin
        Company.Name := 'B';
        Company.Insert();
        if InOwn then
            InsertRow(Row, 'own', Same());
        if InOther then begin
            Row.ChangeCompany('B');
            if InOwn then
                InsertRow(Row, 'other', Same())
            else
                InsertRow(Row, 'other', Another());
        end;
    end;

    local procedure InsertRow(var Row: Record "SID Row"; Name: Text; Id: Guid)
    begin
        Row.Init();
        Row.Id := 1;
        Row.Name := Name;
        Row.SystemId := Id;
        Row.Insert(false, true);
    end;

    local procedure Same() G: Guid begin Evaluate(G, '{6D1C2B6E-4A1F-4E1B-9C3A-7A51D0A11911}'); end;
    local procedure Another() G: Guid begin Evaluate(G, '{2F7B5C11-9E0D-4C6A-8B42-1D3E5A9B1911}'); end;

    local procedure ReadRecord(Name: Text; Id: Guid): Text
    var
        Row: Record "SID Row";
        Found: Boolean;
    begin
        Row.ChangeCompany(Name);
        Found := Row.GetBySystemId(Id);
        exit(Format(Found) + '|' + Row.Name);
    end;

    local procedure ReadRef(Id: Guid): Text
    var
        RR: RecordRef;
        Found: Boolean;
    begin
        RR.Open(Database::"SID Row", false, 'B');
        Found := RR.GetBySystemId(Id);
        exit(Format(Found) + '|' + Format(RR.Field(2).Value));
    end;

    local procedure LastError(): Text
    begin
        exit(GetLastErrorCode() + '|' + GetLastErrorText().Replace(Format(Same()), '<id>'));
    end;

    procedure R1(): Text begin Setup(false, true); exit(ReadRecord('B', Another())); end;
    procedure R2(): Text begin Setup(true, false); exit(ReadRecord('B', Same())); end;
    procedure R3(): Text begin Setup(true, true); exit(ReadRecord('B', Same())); end;
    procedure R4(): Text
    var
        Row: Record "SID Row";
    begin
        Setup(true, false);
        Row.ChangeCompany('B');
        asserterror Row.GetBySystemId(Same());
        exit(LastError());
    end;
    procedure F1(): Text begin Setup(false, true); exit(ReadRef(Another())); end;
    procedure F2(): Text begin Setup(true, false); exit(ReadRef(Same())); end;
    procedure F3(): Text begin Setup(true, true); exit(ReadRef(Same())); end;
    procedure F4(): Text
    var
        RR: RecordRef;
    begin
        Setup(true, false);
        RR.Open(Database::"SID Row", false, 'B');
        asserterror RR.GetBySystemId(Same());
        exit(LastError());
    end;
    procedure F5(): Text
    var
        RR: RecordRef;
        Found: Boolean;
    begin
        Setup(true, true);
        RR.Open(Database::"SID Row");
        RR.ChangeCompany('B');
        Found := RR.GetBySystemId(Same());
        exit(Format(Found) + '|' + Format(RR.Field(2).Value));
    end;
    procedure MissInBoth(): Text begin Setup(true, true); exit(ReadRecord('B', Another()) + ' ' + ReadRef(Another())); end;
    procedure C1(): Text begin Setup(true, false); exit(ReadRecord(CompanyName(), Same())); end;
    procedure NoChange(): Text
    var
        Row: Record "SID Row";
    begin
        Setup(true, true);
        Row.GetBySystemId(Same());
        exit(Row.Name);
    end;
    procedure T1(): Text
    var
        Temp: Record "SID Row" temporary;
        NullId: Guid;
        Found: Boolean;
    begin
        Setup(false, false);
        Temp.Id := 1;
        Temp.Name := 'temp';
        Temp.Insert();
        Temp.ChangeCompany('B');
        Found := Temp.GetBySystemId(NullId);
        exit(Format(Found) + '|' + Temp.Name);
    end;
    procedure Install()
    var
        Row: Record "SID Row";
    begin
        InsertRow(Row, 'installed', Same());
    end;

    procedure FreshCompany(ByRef: Boolean; Id: Guid): Text
    var
        Company: Record Company;
        Row: Record "SID Row";
        RR: RecordRef;
    begin
        Company.Name := 'Fresh';
        Company.Insert();
        Commit();
        if ByRef then begin
            RR.Open(Database::"SID Row", false, 'Fresh');
            exit(Format(RR.GetBySystemId(Id)));
        end;
        Row.ChangeCompany('Fresh');
        exit(Format(Row.GetBySystemId(Id)));
    end;

    procedure FreshRecordHit(): Text begin exit(FreshCompany(false, Same())); end;
    procedure FreshRecordMiss(): Text begin exit(FreshCompany(false, Another())); end;
    procedure FreshRefHit(): Text begin exit(FreshCompany(true, Same())); end;
    procedure FreshRefMiss(): Text begin exit(FreshCompany(true, Another())); end;
    procedure Shared(): Text
    var
        Row: Record "SID Shared";
        Found: Boolean;
    begin
        Setup(false, false);
        Row.Id := 1;
        Row.Name := 'shared';
        Row.SystemId := Same();
        Row.Insert(false, true);
        Clear(Row);
        Row.ChangeCompany('B');
        Found := Row.GetBySystemId(Same());
        exit(Format(Found) + '|' + Row.Name);
    end;
}
"#;

/// The answer of routine `name`, and whether it rests on the assumption.
fn answer(name: &str) -> (String, bool) {
    take_hits();
    let text = match al_testkit::run_in(SRC, "C", name) {
        Err(Signal::Error(e)) => format!("raised {}", e.message),
        other => al_testkit::text(other),
    };
    (text, take_hits().contains(&Assumption::GetBySystemIdRecordCompany))
}

#[test]
fn issue_10911_get_by_system_id_reads_the_records_company() {
    const MISS: &str = "DB:RecordNotFound|The SID Row does not exist. Identification fields and values: <id>";
    let mut wrong = Vec::new();
    for (cell, want) in [
        ("R1", "Yes|other"),
        ("R2", "No|"),
        ("R3", "Yes|other"),
        ("R4", MISS),
        ("F1", "Yes|other"),
        ("F2", "No|"),
        ("F3", "Yes|other"),
        ("F4", MISS),
        ("F5", "Yes|other"),
    ] {
        let got = answer(cell);
        if got != (want.to_string(), true) {
            wrong.push(format!("{cell}: {got:?}"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// The session's own company, a temporary record and a table that all companies share: main's answer, without the assumption.
#[test]
fn a_lookup_in_the_session_company_a_temporary_record_and_a_shared_table_stay_as_they_were() {
    for (cell, want) in [
        ("C1", "Yes|own"),
        ("NoChange", "own"),
        ("T1", "Yes|temp"),
        ("Shared", "Yes|shared"),
    ] {
        assert_eq!(answer(cell), (want.to_string(), false), "{cell}");
    }
}

/// A SystemId neither company has: both answers are a miss, so the test does not rest on the assumption (review of al-runner PR 11095,
/// round 2, HIGH 2).
#[test]
fn a_miss_in_both_companies_is_not_flagged() {
    assert_eq!(answer("MissInBoth"), ("No| No|".to_string(), false));
}

/// A company the run made holds the rows that installing the apps makes there, which the runtime made for the session company only
/// (`cx_for`): what their SystemIds are is not known, so the lookup is refused, found or not, as `Get` is there. `main` answered from
/// the session company's rows (review of al-runner PR 11095, round 1, MED 1).
#[test]
fn a_table_with_install_rows_is_refused_in_a_company_the_run_made() {
    let mut b = al_testkit::Built::from_source(SRC);
    b.run_in("C", "Install").unwrap();
    let baseline = b.session.capture_baseline();
    for routine in ["FreshRecordHit", "FreshRecordMiss", "FreshRefHit", "FreshRefMiss"] {
        b.session.restore_baseline(&baseline);
        let got = b.run_in("C", routine);
        assert!(
            matches!(&got, Err(Signal::Unsupported(why)) if why.contains("a company BC creates holds the rows")),
            "{routine}: {got:?}"
        );
    }
}
