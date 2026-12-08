// Review round 3 of the step 3 shared-buffer marks. RecordRef.SetTable writes the caller's record in place, though its
// parameter is by value: the record's buffer takes the RecordRef's marks. Clear of an array resets its elements in place:
// the array's buffer drops its old marks. RR3 Row's V is marked by install code in My Company that read User Login
// there; Num is an Integer field, so no length check takes part.
table 53180 "RR3 Row"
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

table 53181 "RR3 Buf"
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

codeunit 53182 "RR3 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "RR3 Row";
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

page 53183 "RR3 Row List"
{
    PageType = List;
    SourceTable = "RR3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(K; Rec.K) { }
                field(V; Rec.V) { }
            }
        }
    }
}

codeunit 53184 "RR3 Tests"
{
    Subtype = Test;

    local procedure Open(var R: Record "RR3 Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    local procedure ClearIt(var A: array[2] of Integer)
    begin
        Clear(A);
    end;

    // B1: SetTable writes the RecordRef's marked content into the record the caller holds.
    [Test]
    procedure Reach_SetTableFromMarkedBuffer_Jump()
    var
        R: Record "RR3 Row";
        Marked: Record "RR3 Buf";
        Target: Record "RR3 Buf";
        RecRef: RecordRef;
    begin
        Open(R);
        Marked.Num := StrLen(R.V);
        RecRef.GetTable(Marked);
        RecRef.SetTable(Target);
        if Target.Num > 0 then
            exit;
    end;

    // B1: SetTable writes the marked row the RecordRef read into the record.
    [Test]
    procedure Reach_SetTableFromMarkedRow_Jump()
    var
        Row2: Record "RR3 Row";
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"RR3 Row", false, 'My Company');
        RecRef.FindFirst();
        RecRef.SetTable(Row2);
        if Row2.V <> '' then
            exit;
    end;

    // B1: SetTable(Rec, false) writes as SetTable(Rec).
    [Test]
    procedure Reach_SetTableShareTableFromMarked_Jump()
    var
        R: Record "RR3 Row";
        Marked: Record "RR3 Buf";
        Target: Record "RR3 Buf";
        RecRef: RecordRef;
    begin
        Open(R);
        Marked.Num := StrLen(R.V);
        RecRef.GetTable(Marked);
        RecRef.SetTable(Target, false);
        if Target.Num > 0 then
            exit;
    end;

    // B1, other writer of a whole record: Page.GetRecord hands back the page's Rec, which read the marked row.
    [Test]
    [HandlerFunctions('OkHandler')]
    procedure Reach_PageGetRecordFromMarkedRow_Jump()
    var
        R: Record "RR3 Row";
        Row2: Record "RR3 Row";
        Target: Record "RR3 Row";
        P: Page "RR3 Row List";
    begin
        Open(R);
        Row2.K := 'C';
        Row2.V := R.V;
        Row2.Insert();
        P.SetRecord(Row2);
        P.RunModal();
        P.GetRecord(Target);
        if Target.V <> '' then
            exit;
    end;

    [ModalPageHandler]
    procedure OkHandler(var P: TestPage "RR3 Row List")
    begin
        P.OK().Invoke();
    end;

    // B2: Clear resets the array in place; the earlier marked element write goes with the old content.
    [Test]
    procedure Reach_ArrayClearAfterMarkedWrite_Clean()
    var
        R: Record "RR3 Row";
        Arr: array[2] of Integer;
    begin
        Open(R);
        Arr[1] := StrLen(R.V);
        Clear(Arr);
        Arr[1] := 5;
        if Arr[1] = 5 then
            exit;
    end;

    // B2: the same through a var parameter that shares the array.
    [Test]
    procedure Reach_ArrayClearViaVarParam_Clean()
    var
        R: Record "RR3 Row";
        Arr: array[2] of Integer;
    begin
        Open(R);
        Arr[1] := StrLen(R.V);
        ClearIt(Arr);
        Arr[1] := 5;
        if Arr[1] = 5 then
            exit;
    end;

    // B2: an array of records; Clear resets every element.
    [Test]
    procedure Reach_RecordArrayClearAfterMarkedWrite_Clean()
    var
        R: Record "RR3 Row";
        RecArr: array[2] of Record "RR3 Buf";
    begin
        Open(R);
        RecArr[1].Num := StrLen(R.V);
        Clear(RecArr);
        RecArr[1].Num := 5;
        if RecArr[1].Num = 5 then
            exit;
    end;

    // B2 guard: a marked write after the Clear stays.
    [Test]
    procedure Reach_ArrayClearThenMarked_Jump()
    var
        R: Record "RR3 Row";
        Arr: array[2] of Integer;
    begin
        Open(R);
        Clear(Arr);
        Arr[1] := StrLen(R.V);
        if Arr[1] > 0 then
            exit;
    end;
}
