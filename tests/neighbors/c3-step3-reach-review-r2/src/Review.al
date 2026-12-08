// Review round 2 of the step 3 shared-buffer marks: a buffer mark lives as long as the content it marks, and only on
// values that share that content. A whole-content write (assignment, Clear, Copy) replaces the target buffer's marks; a
// builtin writes no marks into a record or array it takes by value. RR Row's V is marked by install code in My Company
// that read User Login there; Num is an Integer field, so no length check takes part.
table 53170 "RR Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 53171 "RR Buf"
{
    TableType = Temporary;
    fields
    {
        field(1; K; Integer) { }
        field(2; Num; Integer) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53172 "RR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "RR Row";
        Answer: Text;
    begin
        UserLogin.Open(9008);
        Answer := 'no row';
        if not UserLogin.IsEmpty() then
            Answer := 'row';
        R.K := 'M';
        R.V := Answer;
        if R.Insert() then;
    end;
}

codeunit 53173 "RR Runner"
{
    TableNo = "RR Buf";

    trigger OnRun()
    var
        R: Record "RR Row";
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
        Rec.Num := StrLen(R.V);
    end;
}

codeunit 53174 "RR Tests"
{
    Subtype = Test;

    local procedure Open(var R: Record "RR Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    // An assignment replaces the whole record: the marks of the earlier field write go with the old content.
    [Test]
    procedure Reach_RecordAssignAfterMarkedWrite_Clean()
    var
        R: Record "RR Row";
        Rec: Record "RR Buf";
        Clean: Record "RR Buf";
    begin
        Open(R);
        Rec.Num := StrLen(R.V);
        Rec := Clean;
        if Rec.Num = 0 then
            exit;
    end;

    // Clear empties the whole record.
    [Test]
    procedure Reach_RecordClearAfterMarkedWrite_Clean()
    var
        R: Record "RR Row";
        Rec: Record "RR Buf";
    begin
        Open(R);
        Rec.Num := StrLen(R.V);
        Clear(Rec);
        if Rec.Num = 0 then
            exit;
    end;

    // Copy replaces the whole record with the source's.
    [Test]
    procedure Reach_RecordCopyAfterMarkedWrite_Clean()
    var
        R: Record "RR Row";
        Rec: Record "RR Buf";
        Clean: Record "RR Buf";
    begin
        Open(R);
        Rec.Num := StrLen(R.V);
        Rec.Copy(Clean);
        if Rec.Num = 0 then
            exit;
    end;

    // Guard: the assignment carries the source's marks.
    [Test]
    procedure Reach_RecordAssignFromMarked_Jump()
    var
        R: Record "RR Row";
        Rec1: Record "RR Buf";
        Rec2: Record "RR Buf";
    begin
        Open(R);
        Rec1.Num := StrLen(R.V);
        Rec2 := Rec1;
        if Rec2.Num > 0 then
            exit;
    end;

    // Guard: the assignment carries marks a builtin wrote into the source's buffer only (a filter).
    [Test]
    procedure Reach_RecordAssignFromMarkedFilter_Jump()
    var
        R: Record "RR Row";
        Rec1: Record "RR Buf";
        Rec2: Record "RR Buf";
    begin
        Open(R);
        Rec1.SetRange(Num, StrLen(R.V));
        Rec2 := Rec1;
        if Rec2.GetFilter(Num) <> '' then
            exit;
    end;

    // Guard: Copy carries the source's marks.
    [Test]
    procedure Reach_RecordCopyFromMarked_Jump()
    var
        R: Record "RR Row";
        Rec1: Record "RR Buf";
        Rec2: Record "RR Buf";
    begin
        Open(R);
        Rec1.Num := StrLen(R.V);
        Rec2.Copy(Rec1);
        if Rec2.Num > 0 then
            exit;
    end;

    // TransferFields reads its source and writes only its target.
    [Test]
    procedure Reach_TransferFieldsSource_Clean()
    var
        R: Record "RR Row";
        Target: Record "RR Buf";
        Source: Record "RR Buf";
    begin
        Open(R);
        Target.Num := StrLen(R.V);
        Source.Num := 1;
        Target.TransferFields(Source);
        if Source.Num = 1 then
            exit;
    end;

    // Copy reads its source and writes only its target.
    [Test]
    procedure Reach_CopySource_Clean()
    var
        R: Record "RR Row";
        Target: Record "RR Buf";
        Source: Record "RR Buf";
    begin
        Open(R);
        Target.Num := StrLen(R.V);
        Source.Num := 1;
        Target.Copy(Source);
        if Source.Num = 1 then
            exit;
    end;

    // CopyFilters reads its source and writes only its target.
    [Test]
    procedure Reach_CopyFiltersSource_Clean()
    var
        R: Record "RR Row";
        Target: Record "RR Buf";
        Source: Record "RR Buf";
    begin
        Open(R);
        Target.Num := StrLen(R.V);
        Source.Num := 1;
        Target.CopyFilters(Source);
        if Source.Num = 1 then
            exit;
    end;

    // RecordRef.GetTable reads the record and writes only the RecordRef.
    [Test]
    procedure Reach_GetTableSource_Clean()
    var
        R: Record "RR Row";
        Marked: Record "RR Buf";
        Source: Record "RR Buf";
        RecRef: RecordRef;
    begin
        Open(R);
        Marked.Num := StrLen(R.V);
        RecRef.GetTable(Marked);
        Source.Num := 1;
        RecRef.GetTable(Source);
        if Source.Num = 1 then
            exit;
    end;

    // CopyArray reads its by-value source array and writes only the target.
    [Test]
    procedure Reach_CopyArraySource_Clean()
    var
        R: Record "RR Row";
        Target: array[2] of Integer;
        Source: array[2] of Integer;
    begin
        Open(R);
        Target[1] := StrLen(R.V);
        Source[1] := 1;
        CopyArray(Target, Source, 1);
        if Source[1] = 1 then
            exit;
    end;

    // Guard: CopyArray carries its source's marks into the target.
    [Test]
    procedure Reach_CopyArrayFromMarked_Jump()
    var
        R: Record "RR Row";
        Target: array[2] of Integer;
        Source: array[2] of Integer;
    begin
        Open(R);
        Source[1] := StrLen(R.V);
        CopyArray(Target, Source, 1);
        if Target[1] > 0 then
            exit;
    end;

    // Guard: Codeunit.Run hands the record to OnRun, whose write reaches the caller's record.
    [Test]
    procedure Reach_CodeunitRunRecord_Jump()
    var
        Rec: Record "RR Buf";
    begin
        Codeunit.Run(Codeunit::"RR Runner", Rec);
        if Rec.Num > 0 then
            exit;
    end;
}

codeunit 53175 "RR Global Tests"
{
    Subtype = Test;

    var
        GRec: Record "RR Buf";

    // A global record of the test codeunit gets a marked field in one test; the next test clears it first.
    [Test]
    procedure Reach_GlobalRecordCleared_SetInFirstTest()
    var
        R: Record "RR Row";
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
        GRec.Num := StrLen(R.V);
    end;

    [Test]
    procedure Reach_GlobalRecordCleared_ReadInSecondTest()
    begin
        Clear(GRec);
        GRec.Num := 5;
        if GRec.Num = 5 then
            exit;
    end;
}

// Each test is its own unit of marks: the test runner's code around a test does not take what an earlier test left in
// the test codeunit's globals. A later test that reads the global still gets its marks.
codeunit 53176 "RR Global Guard Tests"
{
    Subtype = Test;

    var
        GRec: Record "RR Buf";

    [Test]
    procedure Reach_GlobalRecordMarked_SetInFirstTest()
    var
        R: Record "RR Row";
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
        GRec.Num := StrLen(R.V);
    end;

    [Test]
    procedure Reach_GlobalRecordMarked_UnreadInSecondTest()
    begin
    end;

    [Test]
    procedure Reach_GlobalRecordMarked_ReadInThirdTest()
    begin
        if GRec.Num > 0 then
            exit;
    end;
}
