// A stream opened on the assigned Blob of a temporary record that has no row: the record keeps its buffer over the steps that part
// a record from its row (al-runner issue 11730). Every expected value is what BC 28.5 gave. '-' is a Blob without a value.
// The rule is not served here: a cell that fails gives what it gave before the rule.
codeunit 50130 "NCB No Row Stream Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: List of [Text];
        Expected: List of [Text];

    [Test]
    procedure StreamWithoutRow_NeverInsertedNoKey_NoStep()
    // Temporary record, the record never inserted a row and no key was set. Between the stream and its use: nothing.
    begin
        Initialize();
        Cells('fresh', '');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInsertedNoKey_KeyChanged()
    // Temporary record, the record never inserted a row and no key was set. Between the stream and its use: another key value by := and back.
    begin
        Initialize();
        Cells('fresh', 'key');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInsertedNoKey_KeyValidated()
    // Temporary record, the record never inserted a row and no key was set. Between the stream and its use: another key value by Validate and back.
    begin
        Initialize();
        Cells('fresh', 'validate');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInsertedNoKey_PositionSet()
    // Temporary record, the record never inserted a row and no key was set. Between the stream and its use: SetPosition to another key and back.
    begin
        Initialize();
        Cells('fresh', 'position');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInsertedNoKey_FailedInsert()
    // Temporary record, the record never inserted a row and no key was set. Between the stream and its use: an Insert over a row of another variable that fails.
    begin
        Initialize();
        Cells('fresh', 'failed insert');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInsertedNoKey_FailedRun()
    // Temporary record, the record never inserted a row and no key was set. Between the stream and its use: a Codeunit.Run with the record that fails.
    begin
        Initialize();
        Cells('fresh', 'failed run');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, stored=new');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInsertedNoKey_FailedRename()
    // Temporary record, the record never inserted a row and no key was set. Between the stream and its use: a Rename that fails.
    begin
        Initialize();
        Cells('fresh', 'failed rename');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, stored=new');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInserted_NoStep()
    // Temporary record, the record never inserted a row. Between the stream and its use: nothing.
    begin
        Initialize();
        Cells('never', '');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInserted_KeyChanged()
    // Temporary record, the record never inserted a row. Between the stream and its use: another key value by := and back.
    begin
        Initialize();
        Cells('never', 'key');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInserted_KeyValidated()
    // Temporary record, the record never inserted a row. Between the stream and its use: another key value by Validate and back.
    begin
        Initialize();
        Cells('never', 'validate');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInserted_PositionSet()
    // Temporary record, the record never inserted a row. Between the stream and its use: SetPosition to another key and back.
    begin
        Initialize();
        Cells('never', 'position');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInserted_FailedInsert()
    // Temporary record, the record never inserted a row. Between the stream and its use: an Insert over a row of another variable that fails.
    begin
        Initialize();
        Cells('never', 'failed insert');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=late');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInserted_FailedRun()
    // Temporary record, the record never inserted a row. Between the stream and its use: a Codeunit.Run with the record that fails.
    begin
        Initialize();
        Cells('never', 'failed run');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, stored=new');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_NeverInserted_FailedRename()
    // Temporary record, the record never inserted a row. Between the stream and its use: a Rename that fails.
    begin
        Initialize();
        Cells('never', 'failed rename');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, stored=new');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedAfterValue_NoStep()
    // Temporary record, its row was deleted after the assignment. Between the stream and its use: nothing.
    begin
        Initialize();
        Cells('deleted after', '');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedAfterValue_KeyChanged()
    // Temporary record, its row was deleted after the assignment. Between the stream and its use: another key value by := and back.
    begin
        Initialize();
        Cells('deleted after', 'key');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedAfterValue_KeyValidated()
    // Temporary record, its row was deleted after the assignment. Between the stream and its use: another key value by Validate and back.
    begin
        Initialize();
        Cells('deleted after', 'validate');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedAfterValue_PositionSet()
    // Temporary record, its row was deleted after the assignment. Between the stream and its use: SetPosition to another key and back.
    begin
        Initialize();
        Cells('deleted after', 'position');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedAfterValue_FailedInsert()
    // Temporary record, its row was deleted after the assignment. Between the stream and its use: an Insert over a row of another variable that fails.
    begin
        Initialize();
        Cells('deleted after', 'failed insert');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedAfterValue_FailedRun()
    // Temporary record, its row was deleted after the assignment. Between the stream and its use: a Codeunit.Run with the record that fails.
    begin
        Initialize();
        Cells('deleted after', 'failed run');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, stored=new');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedAfterValue_FailedRename()
    // Temporary record, its row was deleted after the assignment. Between the stream and its use: a Rename that fails.
    begin
        Initialize();
        Cells('deleted after', 'failed rename');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, stored=new');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedBeforeValue_NoStep()
    // Temporary record, its row was deleted before the assignment. Between the stream and its use: nothing.
    begin
        Initialize();
        Cells('deleted before', '');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=late');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedBeforeValue_KeyChanged()
    // Temporary record, its row was deleted before the assignment. Between the stream and its use: another key value by := and back.
    begin
        Initialize();
        Cells('deleted before', 'key');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedBeforeValue_KeyValidated()
    // Temporary record, its row was deleted before the assignment. Between the stream and its use: another key value by Validate and back.
    begin
        Initialize();
        Cells('deleted before', 'validate');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedBeforeValue_PositionSet()
    // Temporary record, its row was deleted before the assignment. Between the stream and its use: SetPosition to another key and back.
    begin
        Initialize();
        Cells('deleted before', 'position');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedBeforeValue_FailedInsert()
    // Temporary record, its row was deleted before the assignment. Between the stream and its use: an Insert over a row of another variable that fails.
    begin
        Initialize();
        Cells('deleted before', 'failed insert');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, stored=-');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedBeforeValue_FailedRun()
    // Temporary record, its row was deleted before the assignment. Between the stream and its use: a Codeunit.Run with the record that fails.
    begin
        Initialize();
        Cells('deleted before', 'failed run');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, stored=new');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    [Test]
    procedure StreamWithoutRow_DeletedBeforeValue_FailedRename()
    // Temporary record, its row was deleted before the assignment. Between the stream and its use: a Rename that fails.
    begin
        Initialize();
        Cells('deleted before', 'failed rename');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, stored=new');
        Expect('InStream opened before=new');
        Expect('InStream opened before, record written after=new');
        Expect('CalcFields=-');
        Check();
    end;

    local procedure Initialize()
    var
        Row: Record "NCB Writer Row";
    begin
        Clear(Seen);
        Clear(Expected);
        Row.DeleteAll();
    end;

    local procedure Cells(State: Text; Step: Text)
    var
        Row: Record "NCB Writer Row" temporary;
        OS: OutStream;
        IS: InStream;
        Part: Text;
    begin
        AssignedWithoutRow(Row, State);
        Row.Data.CreateOutStream(OS);
        SplitStep(Row, Step);
        OS.WriteText('late');
        Observe('OutStream opened before, value', ValueOf(Row));
        Row."Code" := 'C';
        Row.Insert();
        Row.Get('C');
        Row.CalcFields(Data);
        Observe('OutStream opened before, stored', ValueOf(Row));

        AssignedWithoutRow(Row, State);
        Row.Data.CreateInStream(IS);
        SplitStep(Row, Step);
        IS.ReadText(Part);
        Observe('InStream opened before', Part);

        AssignedWithoutRow(Row, State);
        Row.Data.CreateInStream(IS);
        SplitStep(Row, Step);
        WriteInto(Row, 'late');
        Clear(Part);
        IS.ReadText(Part);
        Observe('InStream opened before, record written after', Part);
        Row.CalcFields(Data);
        Observe('CalcFields', ValueOf(Row));
    end;

    local procedure AssignedWithoutRow(var Row: Record "NCB Writer Row" temporary; State: Text)
    var
        Source: Record "NCB Writer Row" temporary;
    begin
        Row.Reset();
        Row.DeleteAll();
        Clear(Row);
        if State <> 'fresh' then
            Row."Code" := 'A';
        WriteInto(Source, 'new');
        if State.StartsWith('deleted') then
            Row.Insert();
        if State = 'deleted before' then
            Row.Delete();
        Row.Data := Source.Data;
        if State = 'deleted after' then
            Row.Delete();
    end;

    local procedure SplitStep(var Row: Record "NCB Writer Row" temporary; Step: Text)
    var
        Other: Record "NCB Writer Row" temporary;
        Position: Text;
    begin
        case Step of
            'key':
                begin
                    Row."Code" := 'B';
                    Row."Code" := 'A';
                end;
            'validate':
                begin
                    Row.Validate("Code", 'B');
                    Row.Validate("Code", 'A');
                end;
            'position':
                begin
                    Position := Row.GetPosition(false);
                    Other."Code" := 'B';
                    Row.SetPosition(Other.GetPosition(false));
                    Row.SetPosition(Position);
                end;
            'failed insert':
                begin
                    Other.Copy(Row, true);
                    Clear(Other.Data);
                    Other.Insert();
                    if Row.Insert() then;
                end;
            'failed run':
                begin
                    Commit();
                    if Codeunit.Run(Codeunit::"NCB Writer Failing Run", Row) then;
                end;
            'failed rename':
                begin
                    Commit();
                    asserterror Row.Rename('B');
                end;
        end;
    end;

    local procedure WriteInto(var Row: Record "NCB Writer Row"; Value: Text)
    var
        OS: OutStream;
    begin
        Row.Data.CreateOutStream(OS);
        OS.WriteText(Value);
    end;

    local procedure ValueOf(var Row: Record "NCB Writer Row"): Text
    var
        IS: InStream;
        Value: Text;
    begin
        if not Row.Data.HasValue() then
            exit('-');
        Row.Data.CreateInStream(IS);
        IS.ReadText(Value);
        exit(Value);
    end;

    local procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Add(Name + '=' + Value);
    end;

    local procedure Expect(Line: Text)
    begin
        Expected.Add(Line);
    end;

    local procedure Check()
    var
        All: Text;
        Line: Text;
        I: Integer;
        Same: Boolean;
    begin
        Same := Seen.Count() = Expected.Count();
        for I := 1 to Seen.Count() do begin
            Seen.Get(I, Line);
            All += Line + ';';
            if Same then
                Same := Line = Expected.Get(I);
        end;
        if not Same then
            Error('SEEN[%1]SEEN', All);
    end;
}
