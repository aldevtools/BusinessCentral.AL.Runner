//! al-runner issue 12425: `ModifyAll(.., true)` gives each row's record its own copy of a stored Blob, as a read does, so
//! what the OnModify trigger writes into `Rec`'s Blob stays out of the stored row the other codeunits (on other test
//! threads) and a rollback read.

use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

const SRC: &str = r#"
table 50570 "MAB Row"
{
    fields { field(1; Id; Integer) { } field(2; Qty; Integer) { } field(3; Content; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify()
    var
        O: OutStream;
    begin
        Content.CreateOutStream(O);
        O.WriteText('TRIGGERED');
    end;
}
codeunit 50570 "MAB Seed"
{
    procedure Add(RowId: Integer)
    var
        R: Record "MAB Row";
        O: OutStream;
    begin
        R.Id := RowId;
        R.Content.CreateOutStream(O);
        O.WriteText('installed');
        R.Insert();
    end;

    procedure Read(RowId: Integer) T: Text
    var
        R: Record "MAB Row";
        I: InStream;
    begin
        R.Get(RowId);
        R.CalcFields(Content);
        R.Content.CreateInStream(I);
        I.ReadText(T);
    end;
}
codeunit 50571 "MAB Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Seed: Codeunit "MAB Seed";
    begin
        Seed.Add(1);
    end;
}
codeunit 50572 "MAB Writer"
{
    Subtype = Test;

    [Test]
    procedure ModifyAllWritesTheInstalledRow()
    var
        R: Record "MAB Row";
    begin
        R.ModifyAll(Qty, 1, true);
    end;
}
codeunit 50573 "MAB Reader"
{
    Subtype = Test;

    [Test]
    procedure TheInstalledContentIsStillThere()
    var
        Seed: Codeunit "MAB Seed";
    begin
        if Seed.Read(1) <> 'installed' then
            Error('content %1', Seed.Read(1));
    end;
}
codeunit 50574 "MAB Rollback"
{
    Subtype = Test;

    [Test]
    procedure ARollbackRestoresTheContent()
    var
        Seed: Codeunit "MAB Seed";
    begin
        Seed.Add(2);
        Commit();
        asserterror ModifyAllAndFail();
        if Seed.Read(2) <> 'installed' then
            Error('content %1', Seed.Read(2));
    end;

    local procedure ModifyAllAndFail()
    var
        R: Record "MAB Row";
    begin
        R.SetRange(Id, 2);
        R.ModifyAll(Qty, 1, true);
        Error('stop');
    end;
}

table 50575 "MAB Del"
{
    fields { field(1; Id; Integer) { } field(3; Content; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnDelete()
    var
        O: OutStream;
    begin
        Content.CreateOutStream(O);
        O.WriteText('TRIGGERED');
    end;
}
// The rename of a row of another company raises the related table's events (`RenameRaisesRelatedRowEvents`).
table 2000000006 Company
{
    DataPerCompany = false;
    fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } }
}
table 2000000068 "Record Link"
{
    fields { field(1; "Link ID"; Integer) { AutoIncrement = true; } field(2; "Record ID"; RecordId) { } field(12; Company; Text[30]) { } }
    keys { key(PK; "Link ID") { Clustered = true; } }
}
table 50576 "MAB Parent"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}
table 50577 "MAB Child"
{
    fields { field(1; Id; Integer) { } field(2; Parent; Code[10]) { TableRelation = "MAB Parent"; } field(3; Content; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50578 "MAB Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"MAB Child", OnAfterModifyEvent, '', false, false)]
    local procedure Written(var Rec: Record "MAB Child"; var xRec: Record "MAB Child")
    var
        O: OutStream;
        X: OutStream;
    begin
        Rec.Content.CreateOutStream(O);
        O.WriteText('TRIGGERED');
        xRec.Content.CreateOutStream(X);
        X.WriteText('TRIGGERED');
    end;

    [EventSubscriber(ObjectType::Table, Database::"MAB Key Child", OnAfterRenameEvent, '', false, false)]
    local procedure Renamed(var Rec: Record "MAB Key Child"; var xRec: Record "MAB Key Child")
    var
        O: OutStream;
        X: OutStream;
    begin
        Rec.Content.CreateOutStream(O);
        O.WriteText('TRIGGERED');
        xRec.Content.CreateOutStream(X);
        X.WriteText('TRIGGERED');
    end;
}
// The relation field is part of the key: the cascade renames the row and raises OnAfterRenameEvent.
table 50582 "MAB Key Child"
{
    fields { field(1; Parent; Code[10]) { TableRelation = "MAB Parent"; } field(2; Id; Integer) { } field(3; Content; Blob) { } }
    keys { key(PK; Parent, Id) { Clustered = true; } }
}
codeunit 50579 "MAB Seed Others"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        D: Record "MAB Del";
        P: Record "MAB Parent";
        C: Record "MAB Child";
        K: Record "MAB Key Child";
        O: OutStream;
        O2: OutStream;
        O3: OutStream;
        Co: Record Company;
    begin
        D.Id := 1;
        D.Content.CreateOutStream(O);
        O.WriteText('installed');
        D.Insert();
        Co.Name := 'OTHER';
        Co.Insert();
        P.ChangeCompany('OTHER');
        C.ChangeCompany('OTHER');
        P.Code := 'A';
        P.Insert();
        C.Id := 1;
        C.Parent := 'A';
        C.Content.CreateOutStream(O2);
        O2.WriteText('installed');
        C.Insert();
        P.Code := 'K';
        P.Insert();
        K.ChangeCompany('OTHER');
        K.Parent := 'K';
        K.Id := 1;
        K.Content.CreateOutStream(O3);
        O3.WriteText('installed');
        K.Insert();
    end;
}
codeunit 50580 "MAB Other Writers"
{
    Subtype = Test;

    [Test]
    procedure DeleteAllWritesTheInstalledRow()
    var
        D: Record "MAB Del";
    begin
        D.DeleteAll(true);
    end;

    [Test]
    procedure RenameReKeysTheRelatedRow()
    var
        P: Record "MAB Parent";
    begin
        P.ChangeCompany('OTHER');
        P.Get('K');
        P.Rename('L');
    end;

    [Test]
    procedure RenameWritesTheRelatedRow()
    var
        P: Record "MAB Parent";
    begin
        P.ChangeCompany('OTHER');
        P.Get('A');
        P.Rename('B');
    end;
}
codeunit 50581 "MAB Other Readers"
{
    Subtype = Test;

    [Test]
    procedure TheDeletedRowHasItsContent()
    var
        D: Record "MAB Del";
        I: InStream;
        T: Text;
    begin
        D.Get(1);
        D.CalcFields(Content);
        D.Content.CreateInStream(I);
        I.ReadText(T);
        if T <> 'installed' then
            Error('content %1', T);
    end;

    [Test]
    procedure TheRelatedRowHasItsContent()
    var
        C: Record "MAB Child";
        I: InStream;
        T: Text;
    begin
        C.ChangeCompany('OTHER');
        C.Get(1);
        C.CalcFields(Content);
        C.Content.CreateInStream(I);
        I.ReadText(T);
        if T <> 'installed' then
            Error('content %1', T);
    end;

    [Test]
    procedure TheReKeyedRowHasItsContent()
    var
        K: Record "MAB Key Child";
        I: InStream;
        T: Text;
    begin
        K.ChangeCompany('OTHER');
        K.Get('K', 1);
        K.CalcFields(Content);
        K.Content.CreateInStream(I);
        I.ReadText(T);
        if T <> 'installed' then
            Error('content %1', T);
    end;
}
"#;

#[test]
fn what_a_row_by_row_write_puts_into_a_blob_stays_out_of_the_stored_row() {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), SRC.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        // One thread, the writer before the reader: the result does not depend on timing.
        &RunOptions {
            strict_order: true,
            ..Default::default()
        },
    );
    let got: Vec<(&str, Outcome)> = [
        (50572, "ModifyAllWritesTheInstalledRow"),
        (50573, "TheInstalledContentIsStillThere"),
        (50574, "ARollbackRestoresTheContent"),
        (50580, "DeleteAllWritesTheInstalledRow"),
        (50580, "RenameReKeysTheRelatedRow"),
        (50580, "RenameWritesTheRelatedRow"),
        (50581, "TheDeletedRowHasItsContent"),
        (50581, "TheRelatedRowHasItsContent"),
        (50581, "TheReKeyedRowHasItsContent"),
    ]
    .map(|(codeunit, name)| {
        let id = CaseId {
            codeunit,
            name: name.into(),
        };
        (name, rt.first_outcome(&id))
    })
    .to_vec();
    assert!(got.iter().all(|(_, o)| *o == Outcome::Pass), "{got:?}");
}
