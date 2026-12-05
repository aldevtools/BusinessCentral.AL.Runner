// Readers of a row that per-company install code in My Company wrote after it read User Login there. Step 3 flags a
// value only where it reaches a sink (a jump, a TestField operand, a raise, a write to a codeunit global); a value that
// is only read flags nothing (ADR-086, "Step 3 built as the middle path").
table 53150 "RN Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
        field(3; B; Blob) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 53151 "RN Buf"
{
    TableType = Temporary;
    fields
    {
        field(1; K; Integer) { }
        field(2; B; Blob) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53152 "RN Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "RN Row";
        OutS: OutStream;
        Answer: Text;
    begin
        UserLogin.Open(9008);
        Answer := 'no row';
        if not UserLogin.IsEmpty() then
            Answer := 'row';
        R.K := 'M';
        R.V := Answer;
        R.B.CreateOutStream(OutS);
        OutS.WriteText(Answer);
        if R.Insert() then;
    end;
}

codeunit 53153 "RN State"
{
    SingleInstance = true;

    var
        Held: Text;
        Armed: Boolean;

    procedure Hold(T: Text)
    begin
        Held := T;
    end;

    procedure Arm(On: Boolean)
    begin
        Armed := On;
    end;

    procedure IsArmed(): Boolean
    begin
        exit(Armed);
    end;
}

codeunit 53154 "RN Trigger Setup"
{
    // Answers all-false from the marked row without a jump on it (the known Global Triggers gap: globaltriggers.rs take).
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        State: Codeunit "RN State";
        R: Record "RN Row";
    begin
        if not State.IsArmed() then
            exit;
        if TableId <> Database::"RN Buf" then
            exit;
        R.ChangeCompany('My Company');
        R.Get('M');
        OnDatabaseInsert := R.V = 'never';
    end;
}

codeunit 53155 "RN Tests"
{
    Subtype = Test;

    local procedure Open(var R: Record "RN Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    // The marked value is read and copied into a local, and reaches no sink.
    [Test]
    procedure Reach_ReadOnly()
    var
        R: Record "RN Row";
        T: Text;
    begin
        Open(R);
        T := R.V;
    end;

    // The marked value decides a conditional jump.
    [Test]
    procedure Reach_Jump()
    var
        R: Record "RN Row";
    begin
        Open(R);
        if R.V = 'row' then
            exit;
    end;

    // The marked value is an operand of TestField.
    [Test]
    procedure Reach_TestField()
    var
        R: Record "RN Row";
    begin
        Open(R);
        R.TestField(V);
    end;

    // The marked value is an operand of an instruction that raises.
    [Test]
    procedure Reach_Raise()
    var
        R: Record "RN Row";
    begin
        Open(R);
        asserterror Error(R.V);
    end;

    // The marked value is written to a codeunit global of the app under test: followed, not a sink (only a base or
    // extension global is).
    [Test]
    procedure Reach_BaseGlobalWrite()
    var
        R: Record "RN Row";
        State: Codeunit "RN State";
    begin
        Open(R);
        State.Hold(R.V);
    end;

    // A foreach over a list that holds the marked value.
    [Test]
    procedure Reach_ForeachList()
    var
        R: Record "RN Row";
        L: List of [Text];
        T: Text;
    begin
        Open(R);
        L.Add(R.V);
        foreach T in L do;
    end;

    // OutStream write of the marked value into a Blob, InStream read back, then a jump on it.
    [Test]
    procedure Reach_StreamBlob_Jump()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        OutS: OutStream;
        InS: InStream;
        T: Text;
    begin
        Open(R);
        Buf.B.CreateOutStream(OutS);
        OutS.WriteText(R.V);
        Buf.B.CreateInStream(InS);
        InS.ReadText(T);
        if T = 'row' then
            exit;
    end;

    // The same stream transfer without a jump on the text read back.
    [Test]
    procedure Reach_StreamBlob_ReadOnly()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        OutS: OutStream;
        InS: InStream;
        T: Text;
    begin
        Open(R);
        Buf.B.CreateOutStream(OutS);
        OutS.WriteText(R.V);
        Buf.B.CreateInStream(InS);
        InS.ReadText(T);
    end;

    // A Blob assignment copies the marked content; a jump on the copy's text.
    [Test]
    procedure Reach_BlobCopy_Jump()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        Buf2: Record "RN Buf";
        OutS: OutStream;
        InS: InStream;
        T: Text;
    begin
        Open(R);
        Buf.B.CreateOutStream(OutS);
        OutS.WriteText(R.V);
        Buf2.B := Buf.B;
        Buf2.B.CreateInStream(InS);
        InS.ReadText(T);
        if T = 'row' then
            exit;
    end;

    // CalcFields loads the Blob the install code wrote; a jump on its text.
    [Test]
    procedure Reach_CalcFieldsLoad_Jump()
    var
        R: Record "RN Row";
        InS: InStream;
        T: Text;
    begin
        Open(R);
        R.CalcFields(B);
        R.B.CreateInStream(InS);
        InS.ReadText(T);
        if T = 'row' then
            exit;
    end;

    // CalcFields loads the Blob; its text is read and reaches no sink.
    [Test]
    procedure Reach_CalcFieldsLoad_ReadOnly()
    var
        R: Record "RN Row";
        InS: InStream;
        T: Text;
    begin
        Open(R);
        R.CalcFields(B);
        R.B.CreateInStream(InS);
        InS.ReadText(T);
    end;

    // A Global Triggers setup answer computed from the marked value enables no trigger: the known gap drops its marks.
    [Test]
    procedure Reach_GlobalTriggers_AllFalse()
    var
        State: Codeunit "RN State";
        Buf: Record "RN Buf";
    begin
        State.Arm(true);
        Buf.K := 1;
        Buf.Insert();
        State.Arm(false);
    end;
}
