// Issue 8570: a copy of a record and the record it was made from are written one at a time; the other side keeps its values.
codeunit 50105 "RC Tests"
{
    Subtype = Test;

    var
        Callees: Codeunit "RC Callees";

    [Test]
    procedure AssignedRecord_EitherSideWrites()
    var
        A: Record "RC Row";
        B: Record "RC Row";
    begin
        Fresh(A);
        B := A;
        B.Name := 'b';
        Same(A.Name + B.Name, 'ab');
        A.Name := 'c';
        Same(A.Name + B.Name, 'cb');
    end;

    [Test]
    procedure ByValueParameter_CalleeWrites()
    var
        A: Record "RC Row";
    begin
        Fresh(A);
        Same(Callees.RenameByValue(A) + A.Name, 'calleea');
    end;

    [Test]
    procedure VarParameter_CalleeWritesTheCallersRecord()
    var
        A: Record "RC Row";
        B: Record "RC Row";
    begin
        Fresh(A);
        B := A;
        Callees.RenameByVar(A);
        Same(A.Name + B.Name, 'calleea');
    end;

    [Test]
    procedure TwoCopiesOfOneRecord_EachWritten()
    var
        A: Record "RC Row";
    begin
        Fresh(A);
        Same(Callees.RenameTwoCopies(A, A) + A.Name, 'first1a7a');
    end;

    [Test]
    procedure XRecInOnModify_ModifyFromCode()
    var
        A: Record "RC Row";
    begin
        Fresh(A);
        A.Insert();
        A.Name := 'b';
        A.Modify(true);
        A.Get('K');
        Same(A.Seen, 'b>b');
    end;

    [Test]
    procedure RowWrittenAfterInsert_StoredRowStays()
    var
        A: Record "RC Row";
        B: Record "RC Row";
    begin
        Fresh(A);
        A.Insert();
        A.Name := 'b';
        B.Get('K');
        Same(A.Name + B.Name, 'ba');
    end;

    [Test]
    procedure RowReadTwice_OneWritten()
    var
        A: Record "RC Row";
        B: Record "RC Row";
    begin
        Fresh(A);
        A.Insert();
        B.Get('K');
        A.Get('K');
        A.Name := 'x';
        Same(A.Name + B.Name, 'xa');
    end;

    [Test]
    procedure LoopOverRows_LastCopyWritten()
    var
        A: Record "RC Row";
        B: Record "RC Row";
        Names: Text;
    begin
        Fresh(A);
        A.Insert();
        A."Code" := 'L';
        A.Name := 'l';
        A.Insert();
        A.FindSet();
        repeat
            B := A;
            B.Name += '!';
            Names += A.Name + B.Name;
        until A.Next() = 0;
        Same(Names, 'aa!ll!');
    end;

    [Test]
    procedure TemporaryCopyWithSharedTable_FieldsApart()
    var
        A: Record "RC Row";
        B: Record "RC Row" temporary;
        C: Record "RC Row" temporary;
    begin
        Fresh(A);
        B := A;
        B.Insert();
        C.Copy(B, true);
        C.Name := 'c';
        Same(B.Name + C.Name, 'ac');
        C.Modify();
        B.Get('K');
        Same(B.Name, 'c');
    end;

    [Test]
    procedure RecordRefOfARecord_FieldWritten()
    var
        A: Record "RC Row";
        B: Record "RC Row";
        Ref: RecordRef;
    begin
        Fresh(A);
        Ref.GetTable(A);
        Ref.Field(2).Value := 'ref';
        Ref.SetTable(B);
        Same(A.Name + B.Name, 'aref');
    end;

    [Test]
    procedure RecordInAVariant_CopyWritten()
    var
        A: Record "RC Row";
        V: Variant;
    begin
        Fresh(A);
        V := A;
        Same(Callees.RenameVariant(V) + A.Name, 'varianta');
        Same(Format(V.IsRecord()) + Format(V.IsText()), Format(true) + Format(false));
    end;

    [Test]
    procedure RecordsInAnArray_OneWritten()
    var
        A: Record "RC Row";
        R: array[3] of Record "RC Row";
    begin
        Fresh(A);
        R[1] := A;
        R[2] := R[1];
        R[3] := R[2];
        R[2].Name := 'two';
        Same(R[1].Name + R[2].Name + R[3].Name, 'atwoa');
    end;

    [Test]
    procedure RecordsOfASingleInstance_OneWritten()
    var
        A: Record "RC Row";
        Holder: Codeunit "RC Holder";
    begin
        Fresh(A);
        Holder.Hold(A);
        A.Name := 'later';
        Same(Holder.Names(), 'a,second');
    end;

    [Test]
    procedure InitAfterACopy_ClearsOneSide()
    var
        A: Record "RC Row";
        B: Record "RC Row";
    begin
        Fresh(A);
        B := A;
        A.Init();
        Same(A."Code" + A.Name + B.Name, 'Ka');
    end;

    [Test]
    procedure ClearAfterACopy_ClearsOneSide()
    var
        A: Record "RC Row";
        B: Record "RC Row";
    begin
        Fresh(A);
        B := A;
        Clear(A);
        Same(A."Code" + A.Name + B.Name, 'a');
    end;

    [Test]
    procedure TransferFieldsAfterACopy_TargetOnly()
    var
        A: Record "RC Row";
        B: Record "RC Row";
        C: Record "RC Row";
    begin
        Fresh(A);
        C := B;
        B.TransferFields(A);
        Same(B.Name + C.Name, 'a');
    end;

    [Test]
    procedure FailedRunOnACopy_CallersRecordStays()
    var
        A: Record "RC Row";
    begin
        Fresh(A);
        A.Insert();
        Commit();
        if Codeunit.Run(Codeunit::"RC Failing Run", A) then;
        A.Get('K');
        Same(A.Name, 'a');
    end;

    [Test]
    procedure ElementOfAText_WrittenInACopy()
    var
        A: Record "RC Row";
        B: Record "RC Row";
    begin
        Fresh(A);
        B := A;
        B.Name[1] := 'z';
        Same(A.Name + B.Name, 'az');
    end;

    [Test]
    procedure FreshRecords_OneWritten()
    var
        A: Record "RC Row";
        B: Record "RC Row";
        C: Record "RC Row";
    begin
        Fresh(A);
        B.Name := 'b';
        Same(B.Name + C.Name, 'b');
    end;

    [Test]
    procedure EmptyTexts_OneAppended()
    var
        A: Record "RC Row";
        S: Text;
        T: Text;
    begin
        Fresh(A);
        S += 'x';
        Same(S + '|' + T, 'x|');
    end;

    [Test]
    procedure BlobRecordAssigned_EitherSideWrites()
    var
        A: Record "RC Blob Row";
        B: Record "RC Blob Row";
        Writer: OutStream;
    begin
        A."Code" := 'K';
        A.Name := 'a';
        A.Body.CreateOutStream(Writer);
        Writer.WriteText('body');
        B := A;
        B.Name := 'b';
        Clear(B.Body);
        Same(A.Name + B.Name + Format(A.Body.HasValue()) + Format(B.Body.HasValue()), 'ab' + Format(true) + Format(false));
    end;

    local procedure Fresh(var Row: Record "RC Row")
    var
        Stored: Record "RC Row";
    begin
        Stored.DeleteAll();
        Row."Code" := 'K';
        Row.Name := 'a';
        Row.Amount := 1;
    end;

    local procedure Same(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;
}
