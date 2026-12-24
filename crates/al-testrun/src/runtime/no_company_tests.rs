//! Record reads of per-database install code, which runs with no company chosen (`al-vm` `records::no_company`).
use super::tests::outcomes;
use super::*;

// Count of User Login with no company raises BC's text (assumption install-user-login-count-no-company, corpus pull request 2510).
// A record on a named company reads that company: IsEmpty, Count, FindFirst, Find('=')
// (corpus:"LT UL9 Install Read Tests"/InstallPerDatabase_UserLoginRows).
#[test]
fn a_user_login_read_in_the_per_database_part_looks_at_the_records_company() {
    let o = outcomes(
        "table 60900 Db { DataPerCompany = false; fields { field(1; K; Code[10]) { } field(2; Info; Text[250]) { } } }
            table 9008 \"User Login\" { fields { field(1; \"User SID\"; Guid) { } } }
            table 2000000006 Company { DataPerCompany = false;
                fields { field(1; Name; Text[30]) { } field(2; \"Evaluation Company\"; Boolean) { } field(3; \"Display Name\"; Text[250]) { } field(8000; Id; Guid) { } }
                keys { key(PK; Name) { } } }
            codeunit 60907 Inst { Subtype = Install;
                trigger OnInstallAppPerDatabase() var R: Record Db; C: Record Company; begin
                    C.Name := 'My Company'; C.Insert();
                    R.K := 'BLANK'; if TryBlankCount() then R.Info := 'ok' else R.Info := CopyStr(GetLastErrorText(), 1, 250); R.Insert();
                    R.K := 'NAMED'; if TryNamed() then R.Info := 'ok' else R.Info := CopyStr(GetLastErrorText(), 1, 250); R.Insert(); end;
                [TryFunction] local procedure TryBlankCount() var U: Record \"User Login\"; begin if U.Count() = 0 then; end;
                [TryFunction] local procedure TryNamed() var U: Record \"User Login\"; begin
                    U.ChangeCompany('My Company');
                    if not U.IsEmpty() then Error('isempty');
                    if U.Count() <> 0 then Error('count');
                    if U.FindFirst() then Error('findfirst');
                    if U.Find('=') then Error('find'); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure Text() var R: Record Db; begin
                    R.Get('BLANK'); if R.Info <> 'You must choose a company before you can access the \"User Login\" table.' then Error('blank: %1', R.Info);
                    R.Get('NAMED'); if R.Info <> 'ok' then Error('named: %1', R.Info); end; }",
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

const TABLES: &str = "table 60900 Db { DataPerCompany = false; fields { field(1; K; Code[20]) { } field(2; Info; Text[250]) { } } }
    table 60901 Plain { fields { field(1; K; Code[10]) { } field(2; V; Integer) { } } }
    table 60902 Captioned { Caption = 'Other Words'; fields { field(1; K; Code[10]) { } field(2; V; Integer) { } } }
    table 2000000006 Company { DataPerCompany = false;
        fields { field(1; Name; Text[30]) { } field(2; \"Evaluation Company\"; Boolean) { } field(3; \"Display Name\"; Text[250]) { } field(8000; Id; Guid) { } }
        keys { key(PK; Name) { } } }";

/// Every measured read of table `no` on a record that names `Company` through `Via` (`none`: names no company), one row of
/// `Db` each: `ok:` and what the read gave, or `error:` and the text.
const READS: &str = "codeunit 60908 Reads {
    procedure All(No: Integer; Via: Text; Company: Text; FirstKey: Code[10]; Prefix: Text) var R: Record Db; Op: Text; Facts: Text; begin
        foreach Op in 'IE,CO,CA,CF,FF,FL,F-,F=,FZ,GE,GZ,FS'.Split(',') do begin
            Clear(Facts);
            R.K := CopyStr(Prefix + Op, 1, 20);
            if TryRead(No, Via, Company, FirstKey, Op, Facts) then R.Info := CopyStr('ok:' + Facts, 1, 250) else R.Info := CopyStr('error:' + GetLastErrorText(), 1, 250);
            R.Insert();
        end;
    end;
    [TryFunction] local procedure TryRead(No: Integer; Via: Text; Company: Text; FirstKey: Code[10]; Op: Text; var Facts: Text)
    var R: RecordRef; K: FieldRef; V: FieldRef; Id: RecordId; Found: Boolean; Step: Integer; begin
        if Via = 'open' then R.Open(No, false, CopyStr(Company, 1, 30)) else R.Open(No);
        if Via = 'change' then R.ChangeCompany(CopyStr(Company, 1, 30));
        K := R.Field(1); V := R.Field(2);
        case Op of
            'IE': Facts := Format(R.IsEmpty());
            'CO': Facts := Format(R.Count());
            'CA': Facts := Format(R.CountApprox());
            'CF': begin K.SetFilter('<>%1', 'A'); Facts := Format(R.Count()); end;
            'FF': begin Found := R.FindFirst(); Facts := Row(Found, K, V); end;
            'FL': begin Found := R.FindLast(); Facts := Row(Found, K, V); end;
            'F-': begin Found := R.Find('-'); Facts := Row(Found, K, V); end;
            'F=': begin K.Value := FirstKey; Found := R.Find('='); Facts := Row(Found, K, V); end;
            'FZ': begin K.Value := 'Z'; Found := R.Find('='); Facts := Row(Found, K, V); end;
            'GE', 'GZ': begin
                if Op = 'GE' then K.Value := FirstKey else K.Value := 'Z';
                Id := R.RecordId(); K.Value := ''; Found := R.Get(Id); Facts := Row(Found, K, V); end;
            'FS': begin Found := R.FindSet(); Facts := Format(Found);
                if Found then repeat Facts += ' ' + Format(K.Value()) + '/' + Format(V.Value()); Step := R.Next(); Facts += ' next=' + Format(Step); until Step = 0; end;
        end; end;
    local procedure Row(Found: Boolean; K: FieldRef; V: FieldRef): Text begin exit(Format(Found) + ' ' + Format(K.Value()) + '/' + Format(V.Value())); end; }";

const INSTALL: &str = "codeunit 60907 Inst { Subtype = Install;
    trigger OnInstallAppPerCompany() var C: Record Company; D: Record Db; begin
        C.Name := 'My Company'; C.Insert();
        D.K := 'SESSION'; D.Info := CopyStr(CompanyName(), 1, 250); D.Insert();
        Seed(60901); Seed(60902); end;
    local procedure Seed(No: Integer) begin Put(No, '', 'A', 10); Put(No, '', 'B', 20); Put(No, 'My Company', 'C', 30); end;
    local procedure Put(No: Integer; Company: Text[30]; K: Code[10]; V: Integer) var R: RecordRef; begin
        R.Open(No); if Company <> '' then R.ChangeCompany(Company); R.Field(1).Value := K; R.Field(2).Value := V; R.Insert(); end;
    trigger OnInstallAppPerDatabase() var D: Record Db; Reads: Codeunit Reads; No: Integer; Via: Text; begin
        D.Get('SESSION');
        for No := 60901 to 60902 do begin
            foreach Via in 'open,change'.Split(',') do begin
                Reads.All(No, Via, D.Info, 'A', Format(No) + Via + 'S');
                Reads.All(No, Via, 'My Company', 'C', Format(No) + Via + 'M');
            end;
            Reads.All(No, 'none', '', 'A', Format(No) + 'none');
        end; end; }";

// What per-database install code reads of a company that holds rows, and the error of a record that names no company
// (assumption install-named-company-reads, corpus pull request 2729, the cells of "LT NCI Named Company Tests").
#[test]
fn per_database_install_code_reads_the_rows_of_the_company_a_record_names() {
    let session = [
        "No",
        "2",
        "2",
        "1",
        "Yes A/10",
        "Yes B/20",
        "Yes A/10",
        "Yes A/10",
        "No Z/0",
        "Yes A/10",
        "No /0",
        "Yes A/10 next=1 B/20 next=0",
    ];
    let other = [
        "No",
        "1",
        "1",
        "1",
        "Yes C/30",
        "Yes C/30",
        "Yes C/30",
        "Yes C/30",
        "No Z/0",
        "Yes C/30",
        "No /0",
        "Yes C/30 next=0",
    ];
    let ops = ["IE", "CO", "CA", "CF", "FF", "FL", "F-", "F=", "FZ", "GE", "GZ", "FS"];
    let mut checks = String::new();
    for (no, words) in [(60901, "Plain"), (60902, "Other Words")] {
        for (i, op) in ops.iter().enumerate() {
            for via in ["open", "change"] {
                checks += &format!(
                    "Check('{no}{via}S{op}', 'ok:{}'); Check('{no}{via}M{op}', 'ok:{}');\n",
                    session[i], other[i]
                );
            }
            checks += &format!(
                "Check('{no}none{op}', 'error:You must choose a company before you can access the \"{words}\" table.');\n"
            );
        }
    }
    let src = format!(
        "{TABLES} {READS} {INSTALL}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure Cells() begin
                {checks} end;
            local procedure Check(K: Code[20]; Expected: Text) var R: Record Db; begin
                R.Get(K); if R.Info <> Expected then Error('%1: %2, expected %3', K, R.Info, Expected); end; }}"
    );
    let o = outcomes(&src);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

const HEADS: &str = "table 60900 Db { DataPerCompany = false; fields { field(1; K; Code[30]) { } field(2; Info; Text[250]) { } } }
    table 2000000006 Company { DataPerCompany = false;
        fields { field(1; Name; Text[30]) { } field(2; \"Evaluation Company\"; Boolean) { } field(3; \"Display Name\"; Text[250]) { } field(8000; Id; Guid) { } }
        keys { key(PK; Name) { } } }
    table 60903 Line { Caption = 'Line Words'; fields { field(1; K; Code[10]) { } field(2; No; Integer) { } field(3; Amount; Integer) { } field(4; Words; Text[30]) { } } keys { key(PK; K, No) { } } }
    table 60904 Shared { DataPerCompany = false; fields { field(1; K; Code[10]) { } field(2; No; Integer) { } } keys { key(PK; K, No) { } } }
    table 60906 Other { fields { field(1; K; Code[10]) { } } }
    table 60905 Head { fields { field(1; K; Code[10]) { } field(2; Picture; Blob) { }
        field(10; Lines; Integer) { FieldClass = FlowField; CalcFormula = count(Line where(K = field(K))); }
        field(11; HasLine; Boolean) { FieldClass = FlowField; CalcFormula = exist(Line where(K = field(K))); }
        field(12; Total; Integer) { FieldClass = FlowField; CalcFormula = sum(Line.Amount where(K = field(K))); }
        field(13; Words; Text[30]) { FieldClass = FlowField; CalcFormula = lookup(Line.Words where(K = field(K))); }
        field(14; Most; Integer) { FieldClass = FlowField; CalcFormula = max(Line.Amount where(K = field(K))); }
        field(15; Others; Integer) { FieldClass = FlowField; CalcFormula = count(Other); }
        field(16; SharedNo; Integer) { FieldClass = FlowField; CalcFormula = count(Shared where(K = field(K))); }
        field(17; Nested; Integer) { FieldClass = FlowField; CalcFormula = count(Other where(K = field(Words))); } } keys { key(PK; K) { } } }
    codeunit 60907 Inst { Subtype = Install;
        trigger OnInstallAppPerCompany() var C: Record Company; D: Record Db; S: Record Shared; I: Integer; begin
            C.Name := 'My Company'; C.Insert();
            D.K := 'SESSION'; D.Info := CopyStr(CompanyName(), 1, 250); D.Insert();
            Seed('', 'A'); Seed('', 'B'); Seed('My Company', 'C');
            Rows('', 'A', 1, 4); Rows('', 'A', 2, 3);
            Rows('My Company', 'C', 1, 5); Rows('My Company', 'C', 2, 6); Rows('My Company', 'C', 3, 7);
            S.K := 'A'; S.No := 1; S.Insert();
            S.K := 'C'; for I := 1 to 4 do begin S.No := I; S.Insert(); end; end;
        local procedure Seed(Company: Text[30]; K: Code[10]) var H: Record Head; S: OutStream; begin
            if Company <> '' then H.ChangeCompany(Company); H.K := K; H.Picture.CreateOutStream(S); S.WriteText('picture'); H.Insert(); end;
        local procedure Rows(Company: Text[30]; K: Code[10]; No: Integer; Amount: Integer) var L: Record Line; begin
            if Company <> '' then L.ChangeCompany(Company); L.K := K; L.No := No; L.Amount := Amount; L.Words := 'words ' + K + Format(No); L.Insert(); end;
        trigger OnInstallAppPerDatabase() var D: Record Db; Reads: Codeunit Reads; begin
            D.Get('SESSION');
            Reads.All(D.Info, 'A', 'S'); Reads.All('My Company', 'C', 'M'); Reads.All('', 'A', 'N'); end; }
    codeunit 60908 Reads {
        procedure All(Company: Text; FirstKey: Code[10]; Prefix: Text) var R: Record Db; Op: Text; Facts: Text; begin
            foreach Op in 'CALC,NOKEY,SHARED,BLOB,REF,COUNT,NUMBER,SHAREDF,EMPTY,FIRST,AUTO,GET'.Split(',') do
                if (Company <> '') or (Op <> 'BLOB') then begin
                    Clear(Facts); R.K := CopyStr(Prefix + Op, 1, 30);
                    if TryRead(Company, FirstKey, Op, Facts) then R.Info := CopyStr('ok:' + Facts, 1, 250) else R.Info := CopyStr('error:' + GetLastErrorText(), 1, 250);
                    R.Insert();
                end; end;
        [TryFunction] local procedure TryRead(Company: Text; FirstKey: Code[10]; Op: Text; var Facts: Text)
        var H: Record Head; Ref: RecordRef; F: FieldRef; begin
            if Company <> '' then H.ChangeCompany(CopyStr(Company, 1, 30));
            H.K := FirstKey;
            case Op of
                'CALC': begin H.CalcFields(Lines, HasLine, Total, Words, Most); Facts := All5(H); end;
                'NOKEY': begin H.K := 'Z'; H.CalcFields(Lines, HasLine, Total, Words, Most); Facts := All5(H); end;
                'SHARED': begin H.CalcFields(SharedNo); Facts := Format(H.SharedNo); end;
                'BLOB': begin H.CalcFields(Picture); Facts := Format(H.Picture.HasValue()); end;
                'REF': begin if Company = '' then Ref.Open(60905) else Ref.Open(60905, false, CopyStr(Company, 1, 30));
                    Ref.Field(1).Value := FirstKey; F := Ref.Field(10); F.CalcField(); Facts := Format(F.Value()); end;
                'COUNT': begin H.SetRange(HasLine, true); Facts := Format(H.Count()) + ' ' + Format(H.CountApprox()); end;
                'NUMBER': begin H.SetFilter(Lines, '>=3'); Facts := Format(H.Count()); end;
                'SHAREDF': begin H.SetFilter(SharedNo, '>0'); Facts := Format(H.Count()); end;
                'EMPTY': begin H.SetRange(HasLine, true); Facts := Format(H.IsEmpty()); end;
                'FIRST': begin H.SetRange(HasLine, true); Facts := Format(H.FindFirst()) + ' ' + H.K; end;
                'AUTO': begin H.SetAutoCalcFields(Lines, HasLine, Total, Words, Most); if H.FindSet() then repeat Facts += H.K + ': ' + All5(H) + ';'; until H.Next() = 0; end;
                'GET': begin H.SetAutoCalcFields(Lines); Facts := Format(H.Get(FirstKey)) + ' ' + Format(H.Lines); end;
            end; end;
        local procedure All5(H: Record Head): Text begin exit(StrSubstNo('%1 %2 %3 %4 %5', H.Lines, H.HasLine, H.Total, H.Words, H.Most)); end; }";

// FlowFields in per-database install code (assumption install-named-company-reads, corpus pull request 2729): a FlowField of a
// record on a named company reads its source table in that company. CalcFields of a record that names no company fails with the
// caption of the source table, and answers over a table that is not per company.
#[test]
fn per_database_install_code_calculates_flowfields_in_the_company_a_record_names() {
    let (head, line) = ("Head", "Line Words");
    let cells = [
        ("CALC", "2 Yes 7 words A1 4", "3 Yes 18 words C1 7", line),
        ("NOKEY", "0 No 0  0", "0 No 0  0", line),
        ("SHARED", "1", "4", ""),
        ("REF", "2", "3", line),
        ("COUNT", "1 1", "1 1", head),
        ("NUMBER", "0", "1", head),
        ("SHAREDF", "1", "1", head),
        ("EMPTY", "No", "No", head),
        ("FIRST", "Yes A", "Yes C", head),
        (
            "AUTO",
            "A: 2 Yes 7 words A1 4;B: 0 No 0  0;",
            "C: 3 Yes 18 words C1 7;",
            head,
        ),
        ("GET", "Yes 2", "Yes 3", head),
    ];
    let mut checks = "Check('SBLOB', 'ok:Yes'); Check('MBLOB', 'ok:Yes');\n".to_string();
    for (op, session, other, asked) in cells {
        let none = match asked {
            "" => "ok:1".to_string(),
            table => format!("error:You must choose a company before you can access the \"{table}\" table."),
        };
        checks += &format!("Check('S{op}', 'ok:{session}'); Check('M{op}', 'ok:{other}'); Check('N{op}', '{none}');\n");
    }
    let src = format!(
        "{HEADS}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure Cells() begin
                {checks} end;
            local procedure Check(K: Code[30]; Expected: Text) var R: Record Db; begin
                R.Get(K); if R.Info <> Expected then Error('%1: %2, expected %3', K, R.Info, Expected); end; }}"
    );
    let o = outcomes(&src);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// CalcFields of a record that names no company, in the shapes no cell gives an answer for: a Blob (BC's error ends the whole
// install), FlowFields over two per-company tables, also when a condition names the second one, and a normal field.
#[test]
fn an_unmeasured_calcfields_with_no_company_refuses() {
    for fields in ["Picture", "Lines, Picture", "Lines, Others", "Nested", "K"] {
        let src = format!(
            "{}
            codeunit 60909 Calc {{ Subtype = Install;
                trigger OnInstallAppPerDatabase() var D: Record Db; H: Record Head; begin H.K := 'A'; H.CalcFields({fields}); D.K := 'N'; D.Insert(); end; }}
            codeunit 60102 T {{ Subtype = Test; [Test] procedure Reads() var D: Record Db; begin if D.IsEmpty() then; end; }}",
            HEADS
        );
        let o = super::tests::after_refused_of(&src, "T");
        assert!(
            o[0].3
                .as_ref()
                .is_some_and(|line| line.contains("could not run: CalcFields on the per-company table Head with no")),
            "{fields} {o:?}"
        );
    }
}

// The operations no cell of the probe covers refuse, and a record on a named company says so with its own reason, not with
// the error BC raises for a record that names none.
#[test]
fn an_unmeasured_operation_on_a_named_company_refuses_with_its_own_reason() {
    for (op, named) in [
        ("P.Find('+')", "Find"),
        ("P.FindSet(true)", "FindSet"),
        ("P.CalcSums(V)", "CalcSums"),
        ("P.Insert()", "Insert"),
    ] {
        for (company, reason) in [
            (
                "P.ChangeCompany('My Company');",
                format!("could not run: {named} on a named company's rows of the p"),
            ),
            (
                "",
                format!("could not run: {named} on the per-company table Plain with no"),
            ),
        ] {
            let src = format!(
                "{TABLES}
                codeunit 60907 Inst {{ Subtype = Install;
                    trigger OnInstallAppPerCompany() var C: Record Company; begin C.Name := 'My Company'; C.Insert(); end;
                    trigger OnInstallAppPerDatabase() var D: Record Db; P: Record Plain; begin {company} P.K := 'N'; {op}; D.Insert(); end; }}
                codeunit 60102 T {{ Subtype = Test; [Test] procedure Reads() var D: Record Db; begin if D.IsEmpty() then; end; }}"
            );
            let o = super::tests::after_refused_of(&src, "T");
            assert!(
                o[0].3.as_ref().is_some_and(|line| line.contains(&reason)),
                "{op} {company} {o:?}"
            );
        }
    }
}
