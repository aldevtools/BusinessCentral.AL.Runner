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
        field(16; SharedNo; Integer) { FieldClass = FlowField; CalcFormula = count(Shared where(K = field(K))); } } keys { key(PK; K) { } } }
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
// install), FlowFields over two per-company tables, and a normal field.
#[test]
fn an_unmeasured_calcfields_with_no_company_refuses() {
    for fields in ["Picture", "Lines, Picture", "Lines, Others", "K"] {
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
        ("P.Find('>')", "Find"),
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

/// The tables and rows of the review round 4 cells: line rows A 2, B 0, C 1 per company, the same in the shared table, so that
/// every FlowField order differs from the primary key order.
const SORTED: &str = "table 60900 Db { DataPerCompany = false; fields { field(1; K; Code[30]) { } field(2; Info; Text[250]) { } } }
    table 2000000006 Company { DataPerCompany = false;
        fields { field(1; Name; Text[30]) { } field(2; \"Evaluation Company\"; Boolean) { } field(3; \"Display Name\"; Text[250]) { } field(8000; Id; Guid) { } }
        keys { key(PK; Name) { } } }
    table 60903 Line { Caption = 'Line Words'; fields { field(1; K; Code[10]) { } field(2; No; Integer) { } } keys { key(PK; K, No) { } } }
    table 60904 Shared { DataPerCompany = false; Caption = 'Shared Words'; fields { field(1; K; Code[10]) { } field(2; No; Integer) { }
        field(3; HasLine; Boolean) { FieldClass = FlowField; CalcFormula = exist(Line where(K = field(K))); }
        field(4; HasLeaf; Boolean) { FieldClass = FlowField; CalcFormula = exist(Leaf where(K = field(K))); } } keys { key(PK; K, No) { } } }
    table 60906 Leaf { Caption = 'Leaf Words'; fields { field(1; K; Code[10]) { } } }
    table 60907 Mid { Caption = 'Mid Words'; fields { field(1; K; Code[10]) { } field(2; No; Integer) { }
        field(3; HasLeaf; Boolean) { FieldClass = FlowField; CalcFormula = exist(Leaf where(K = field(K))); } } }
    table 60905 Head { fields { field(1; K; Code[10]) { }
        field(10; Lines; Integer) { FieldClass = FlowField; CalcFormula = count(Line where(K = field(K))); }
        field(11; SharedNo; Integer) { FieldClass = FlowField; CalcFormula = count(Shared where(K = field(K))); }
        field(20; SharedWithLine; Integer) { FieldClass = FlowField; CalcFormula = count(Shared where(HasLine = const(true))); }
        field(22; Leaves; Integer) { FieldClass = FlowField; CalcFormula = count(Leaf where(K = field(K))); }
        field(23; SharedByOwn; Integer) { FieldClass = FlowField; CalcFormula = count(Shared where(No = field(Lines))); }
        field(25; MidWithLeaf; Integer) { FieldClass = FlowField; CalcFormula = count(Mid where(HasLeaf = const(true))); }
        field(26; MidByOwn; Integer) { FieldClass = FlowField; CalcFormula = count(Mid where(No = field(Leaves))); }
        field(27; TwoOwn; Integer) { FieldClass = FlowField; CalcFormula = count(Shared where(No = field(Leaves), K = field(LineKey))); }
        field(28; SharedAll; Integer) { FieldClass = FlowField; CalcFormula = count(Shared); }
        field(29; LineKey; Code[10]) { FieldClass = FlowField; CalcFormula = lookup(Line.K where(K = field(K))); }
        field(30; LinesByShared; Integer) { FieldClass = FlowField; CalcFormula = count(Line where(No = field(SharedWithLine))); }
        field(31; MidHasLeaf; Boolean) { FieldClass = FlowField; CalcFormula = lookup(Mid.HasLeaf where(No = field(Lines))); }
        field(32; TwoConditions; Integer) { FieldClass = FlowField; CalcFormula = count(Shared where(HasLine = const(true), HasLeaf = const(true))); } } keys { key(PK; K) { } } }";

// A read of a named company sorted by a FlowField (assumption install-named-company-reads, the sort cells): the order comes from
// the FlowField's values in that company, ties in primary key order, and the row holds that FlowField's value and 0 in the other.
#[test]
fn per_database_install_code_sorts_by_a_flowfield_of_the_company_a_record_names() {
    let src = format!(
        "{SORTED}
        codeunit 60908 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var C: Record Company; D: Record Db; begin
                C.Name := 'My Company'; C.Insert(); D.K := 'SESSION'; D.Info := CopyStr(CompanyName(), 1, 250); D.Insert();
                Head('A'); Head('B'); Head('C'); Row('A', 1); Row('A', 2); Row('C', 1); end;
            local procedure Head(K: Code[10]) var H: Record Head; begin H.K := K; H.Insert(); end;
            local procedure Row(K: Code[10]; No: Integer) var L: Record Line; S: Record Shared; begin
                L.K := K; L.No := No; L.Insert(); S.K := K; S.No := No; S.Insert(); end;
            trigger OnInstallAppPerDatabase() var D: Record Db; KeyName: Text; Op: Text; Facts: Text; Company: Text; begin
                D.Get('SESSION'); Company := D.Info;
                foreach KeyName in 'PK,LINE,SHARED'.Split(',') do foreach Op in 'FF,FL,F-,F+,FS,DESC'.Split(',') do begin
                    Clear(Facts); Clear(D); D.K := CopyStr(KeyName + Op, 1, 30);
                    if TryRead(CopyStr(Company, 1, 30), KeyName, Op, Facts) then D.Info := CopyStr(Facts, 1, 250) else D.Info := CopyStr('error:' + GetLastErrorText(), 1, 250);
                    D.Insert(); end; end;
            [TryFunction] local procedure TryRead(Company: Text[30]; KeyName: Text; Op: Text; var Facts: Text) var H: Record Head; begin
                H.ChangeCompany(Company);
                case KeyName of 'LINE': H.SetCurrentKey(Lines); 'SHARED': H.SetCurrentKey(SharedNo); end;
                case Op of
                    'FF': H.FindFirst(); 'FL': H.FindLast(); 'F-': H.Find('-'); 'F+': H.Find('+');
                    else begin if Op = 'DESC' then H.Ascending(false);
                        if H.FindSet() then repeat Facts += H.K; until H.Next() = 0; exit; end; end;
                Facts := StrSubstNo('%1 %2/%3', H.K, H.Lines, H.SharedNo); end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure Cells() begin
                Check('PK', 'A 0/0', 'C 0/0', 'ABC', 'CBA');
                Check('LINE', 'B 0/0', 'A 2/0', 'BCA', 'ACB');
                Check('SHARED', 'B 0/0', 'A 0/2', 'BCA', 'ACB'); end;
            local procedure Check(KeyName: Text; First: Text; Last: Text; Up: Text; Down: Text) begin
                Is(KeyName + 'FF', First); Is(KeyName + 'F-', First); Is(KeyName + 'FL', Last); Is(KeyName + 'F+', Last);
                Is(KeyName + 'FS', Up); Is(KeyName + 'DESC', Down); end;
            local procedure Is(K: Text; Expected: Text) var R: Record Db; begin
                R.Get(CopyStr(K, 1, 30)); if R.Info <> Expected then Error('%1: %2, expected %3', K, R.Info, Expected); end; }}"
    );
    let o = outcomes(&src);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

/// Runs `calc` in per-database install code that chose no company; the test passes when it answered `expected`.
fn calculated_with_no_company(calc: &str, expected: &str) -> String {
    format!(
        "{SORTED}
        codeunit 60908 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var L: Record Line; S: Record Shared; I: Integer; begin
                L.K := 'A'; L.Insert(); for I := 1 to 2 do begin S.K := 'A'; S.No := I; S.Insert(); end; end;
            trigger OnInstallAppPerDatabase() var D: Record Db; Facts: Text; begin
                if not TryCalc(Facts) then Facts := GetLastErrorText(); D.Info := CopyStr(Facts, 1, 250); D.Insert(); end;
            [TryFunction] local procedure TryCalc(var Facts: Text) var H: Record Head; R: RecordRef; F: FieldRef; begin
                H.K := 'A'; {calc} end; }}
        codeunit 60102 T {{ Subtype = Test; [Test] procedure Answer() var D: Record Db; begin
            if not D.Get('') then Error('no row'); if D.Info <> '{expected}' then Error(D.Info); end; }}"
    )
}

fn by_record(field: &str) -> String {
    format!("H.CalcFields({field}); Facts := Format(H.{field});")
}

fn by_field_ref(field: &str) -> String {
    format!("R.GetTable(H); F := R.Field(H.FieldNo({field})); F.CalcField(); Facts := Format(F.Value());")
}

// A FlowField of a record that names no company (assumption install-named-company-reads, the cells without a company): a compared
// FlowField of the record is calculated first and its table is named, else the source table; a condition on an inner FlowField of a
// per-company source table does not change that.
#[test]
fn a_flowfield_with_no_company_names_the_table_bc_reads_first() {
    for (field, table) in [
        ("SharedByOwn", "Line Words"),
        ("MidByOwn", "Leaf Words"),
        ("MidWithLeaf", "Mid Words"),
    ] {
        for calc in [by_record(field), by_field_ref(field)] {
            let text = format!("You must choose a company before you can access the \"{table}\" table.");
            let o = outcomes(&calculated_with_no_company(&calc, &text));
            assert_eq!(o[0].1, Outcome::Pass, "{calc} {o:?}");
        }
    }
    for calc in [by_record("SharedAll"), by_field_ref("SharedAll")] {
        let o = outcomes(&calculated_with_no_company(&calc, "2"));
        assert_eq!(o[0].1, Outcome::Pass, "{calc} {o:?}");
    }
}

// A condition on a FlowField of a source table that is not per company: BC's install fails and no TryFunction catches it, so the
// runner refuses, also for FieldRef.CalcField, which answered 2 (a pass BC does not have).
#[test]
fn a_shared_source_table_filtered_by_its_own_per_company_flowfield_ends_the_install() {
    // The note cuts the refusal before what BC does.
    for (calc, read, field) in [
        (by_record("SharedWithLine"), "CalcFields", "SharedWithLine"),
        (by_field_ref("SharedWithLine"), "FieldRef.CalcField", "SharedWithLine"),
        // Two conditions that fail over two tables: each one alone ends the install.
        (by_record("TwoConditions"), "CalcFields", "TwoConditions"),
        (by_field_ref("TwoConditions"), "FieldRef.CalcField", "TwoConditions"),
    ] {
        let refusal = format!("could not run: {read} of Head.{field}");
        let o = super::tests::after_refused_of(&calculated_with_no_company(&calc, "2"), "T");
        assert!(
            o[0].3.as_ref().is_some_and(|line| line.contains(&refusal)),
            "{calc} {o:?}"
        );
    }
}

// Two compared FlowFields over two per-company tables: no cell says which table BC names. CalcFields refuses and
// FieldRef.CalcField answers, both as before.
#[test]
fn a_flowfield_that_compares_two_per_company_flowfields_is_not_measured() {
    let o = super::tests::after_refused_of(&calculated_with_no_company(&by_record("TwoOwn"), ""), "T");
    assert!(
        o[0].3
            .as_ref()
            .is_some_and(|line| line.contains("could not run: CalcFields on the per-company table Head with no")),
        "{o:?}"
    );
    let o = outcomes(&calculated_with_no_company(&by_field_ref("TwoOwn"), "0"));
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// A compared FlowField that would end the install, and a value taken from a FlowField whatever is compared: no cell measures
// them. CalcFields refuses and FieldRef.CalcField answers, both as before.
#[test]
fn a_flowfield_with_no_company_that_no_cell_measures_keeps_the_answer_of_field_ref() {
    for (field, answer) in [("LinesByShared", "0"), ("MidHasLeaf", "No")] {
        let o = super::tests::after_refused_of(&calculated_with_no_company(&by_record(field), ""), "T");
        assert!(
            o[0].3
                .as_ref()
                .is_some_and(|line| line.contains("could not run: CalcFields on the per-company table Head with no")),
            "{field} {o:?}"
        );
        let o = outcomes(&calculated_with_no_company(&by_field_ref(field), answer));
        assert_eq!(o[0].1, Outcome::Pass, "{field} {o:?}");
    }
}

// GetLastErrorCode of the error a blank-company read raises is DB:Ok (assumption `no-company-read-error-code`); the error
// of a CalcFields is not measured and refuses.
#[test]
fn the_error_code_of_a_read_with_no_company_is_answered() {
    let o = outcomes(&format!(
        "{TABLES}
        codeunit 60907 Inst {{ Subtype = Install;
            trigger OnInstallAppPerDatabase() var D: Record Db; begin
                D.K := 'CODE'; if TryCount() then D.Info := 'ok' else D.Info := CopyStr(GetLastErrorCode(), 1, 250); D.Insert(); end;
            [TryFunction] local procedure TryCount() var P: Record Plain; begin if P.Count() = 0 then; end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure Code() var D: Record Db; begin D.Get('CODE'); if D.Info <> 'DB:Ok' then Error('code: %1', D.Info); end; }}"
    ));
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    let calc_fields = format!(
        "{SORTED}
        codeunit 60908 Inst {{ Subtype = Install;
            trigger OnInstallAppPerDatabase() var D: Record Db; begin
                if TryCalc() then D.Info := 'ok' else D.Info := CopyStr(GetLastErrorCode(), 1, 250); D.Insert(); end;
            [TryFunction] local procedure TryCalc() var H: Record Head; begin H.K := 'A'; H.CalcFields(SharedByOwn); end; }}
        codeunit 60102 T {{ Subtype = Test; [Test] procedure Code() var D: Record Db; begin if D.Get('') then; end; }}"
    );
    let o = super::tests::after_refused_of(&calc_fields, "T");
    let note = o[0].3.as_ref();
    assert!(
        note.is_some_and(|n| n.contains("could not run: GetLastErrorCode")),
        "{o:?}"
    );
}
