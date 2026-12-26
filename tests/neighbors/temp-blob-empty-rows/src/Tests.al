// A temporary record variable inserts rows while its Blob is empty, moves to another key and writes the Blob
// (corpus pull request 2847). "Served" holds shapes next to its cells, "Unchanged" the shapes it does not measure.
codeunit 78710 "NEB Lib"
{
    procedure InsertEmpty(var R: Record "NEB Row" temporary; Rows: Integer)
    var
        i: Integer;
    begin
        for i := 1 to Rows do begin
            R.Key1 := i;
            R.Insert();
        end;
    end;

    procedure Write(var R: Record "NEB Row" temporary; T: Text)
    var
        O: OutStream;
    begin
        R.Data.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText(T);
    end;

    procedure Rows(var R: Record "NEB Row" temporary; Last: Integer) Result: Text
    var
        I: InStream;
        T: Text;
        K: Integer;
    begin
        for K := 1 to Last do
            if not R.Get(K) then
                Result += '-'
            else begin
                R.CalcFields(Data);
                T := '';
                if R.Data.HasValue() then begin
                    R.Data.CreateInStream(I, TextEncoding::UTF8);
                    I.ReadText(T);
                    Result += T;
                end else
                    Result += '0';
            end;
    end;

    procedure Same(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;
}

codeunit 78711 "NEB Served"
{
    Subtype = Test;

    var
        Lib: Codeunit "NEB Lib";

    [Test]
    procedure OneRow()
    begin
        RowsThenWrite(1);
    end;

    [Test]
    procedure TwoRows()
    begin
        RowsThenWrite(2);
    end;

    [Test]
    procedure ThreeRows()
    begin
        RowsThenWrite(3);
    end;

    [Test]
    procedure FortyRows()
    begin
        RowsThenWrite(40);
    end;

    local procedure RowsThenWrite(Count: Integer)
    var
        R: Record "NEB Row" temporary;
    begin
        Lib.InsertEmpty(R, Count);
        R.Key1 := Count + 1;
        Lib.Write(R, 'X');
        R.Insert();
        Lib.Same(Lib.Rows(R, Count + 1), PadStr('', Count, '0') + 'X');
    end;

    [Test]
    procedure ThreeRows_WriteOfText()
    var
        R: Record "NEB Row" temporary;
        O: OutStream;
        T: Text;
    begin
        Lib.InsertEmpty(R, 3);
        R.Key1 := 4;
        R.Data.CreateOutStream(O);
        T := 'X';
        O.Write(T);
        R.Insert();
        Lib.Same(CopyStr(Lib.Rows(R, 4), 1, 3), '000');
    end;

    [Test]
    procedure ThreeRows_FallingKeys()
    var
        R: Record "NEB Row" temporary;
        i: Integer;
    begin
        for i := 4 downto 2 do begin
            R.Key1 := i;
            R.Insert();
        end;
        R.Key1 := 1;
        Lib.Write(R, 'X');
        R.Insert();
        Lib.Same(Lib.Rows(R, 4), 'X000');
    end;

    [Test]
    procedure ThreeRows_OneDeletedBeforeTheWrite()
    var
        R: Record "NEB Row" temporary;
        R2: Record "NEB Row" temporary;
    begin
        R2.Copy(R, true);
        Lib.InsertEmpty(R, 4);
        R2.Get(2);
        R2.Delete();
        R.Key1 := 5;
        Lib.Write(R, 'X');
        R.Insert();
        Lib.Same(Lib.Rows(R, 5), '0-00X');
    end;

    [Test]
    procedure ThreeRowsTwice_WrittenRowBetween()
    var
        R: Record "NEB Row" temporary;
        i: Integer;
    begin
        Lib.InsertEmpty(R, 3);
        R.Key1 := 4;
        Clear(R.Data);
        Lib.Write(R, 'X');
        R.Insert();
        for i := 5 to 7 do begin
            R.Key1 := i;
            Clear(R.Data);
            R.Insert();
        end;
        R.Key1 := 8;
        Clear(R.Data);
        Lib.Write(R, 'Y');
        R.Insert();
        Lib.Same(Lib.Rows(R, 8), '000X000Y');
    end;

    [Test]
    procedure ThreeOtherVariables_OneRow()
    var
        R: Record "NEB Row" temporary;
        R2: Record "NEB Row" temporary;
        R3: Record "NEB Row" temporary;
        R4: Record "NEB Row" temporary;
    begin
        R2.Copy(R, true);
        R3.Copy(R, true);
        R4.Copy(R, true);
        Lib.InsertEmpty(R, 1);
        R.Key1 := 2;
        Lib.Write(R, 'X');
        R.Insert();
        Lib.Same(Lib.Rows(R4, 2), '0X');
    end;

    [Test]
    procedure ArrayOfThree_ElementByVar_ThreeRows()
    var
        R: array[3] of Record "NEB Row" temporary;
    begin
        Lib.InsertEmpty(R[2], 3);
        R[2].Key1 := 4;
        Lib.Write(R[2], 'X');
        R[2].Insert();
        Lib.Same(Lib.Rows(R[2], 4), '000X');
    end;

    [Test]
    procedure TableTypeTemporary_ThreeRows()
    var
        R: Record "NEB Temp Row";
        O: OutStream;
        i: Integer;
    begin
        for i := 1 to 3 do begin
            R.Key1 := i;
            R.Insert();
        end;
        R.Key1 := 4;
        R.Data.CreateOutStream(O);
        O.WriteText('X');
        R.Insert();
        for i := 1 to 3 do begin
            R.Get(i);
            Lib.Same(Format(R.Data.HasValue()), Format(false));
        end;
    end;

    [Test]
    procedure TwoIntegerKey_ThreeRows()
    var
        R: Record "NEB Two Integers Row" temporary;
        O: OutStream;
        i: Integer;
    begin
        R.Key1 := 1;
        for i := 1 to 3 do begin
            R.Key2 := i;
            R.Insert();
        end;
        R.Key1 := 2;
        R.Data.CreateOutStream(O);
        O.WriteText('X');
        R.Insert();
        for i := 1 to 3 do begin
            R.Get(1, i);
            Lib.Same(Format(R.Data.HasValue()), Format(false));
        end;
    end;

    [Test]
    procedure CodeKey_OneRow()
    begin
        CodeRows(1);
    end;

    [Test]
    procedure CodeKey_ThreeRows()
    begin
        CodeRows(3);
    end;

    local procedure CodeRows(Count: Integer)
    var
        R: Record "NEB Code Row" temporary;
        O: OutStream;
        i: Integer;
    begin
        for i := 1 to Count do begin
            R.Key1 := 'K' + Format(i);
            R.Insert();
        end;
        R.Key1 := 'L';
        R.Data.CreateOutStream(O);
        O.WriteText('X');
        R.Insert();
        for i := 1 to Count do begin
            R.Get('K' + Format(i));
            Lib.Same(Format(R.Data.HasValue()), Format(false));
        end;
    end;
}

codeunit 78712 "NEB Unchanged"
{
    Subtype = Test;

    var
        Lib: Codeunit "NEB Lib";

    [Test]
    procedure Import_ThreeRows()
    var
        R: Record "NEB Row" temporary;
    begin
        Lib.InsertEmpty(R, 3);
        R.Key1 := 4;
        R.Data.Import('missing.txt');
        Lib.Same(Lib.Rows(R, 3), '000');
    end;

    [Test]
    procedure CopyStreamIntoTheStream_ThreeRows()
    var
        R: Record "NEB Row" temporary;
        Src: Record "NEB Row" temporary;
        I: InStream;
        O: OutStream;
    begin
        Lib.Write(Src, 'X');
        Src.Data.CreateInStream(I);
        Lib.InsertEmpty(R, 3);
        R.Key1 := 4;
        R.Data.CreateOutStream(O);
        CopyStream(O, I);
        R.Insert();
        Lib.Same(Lib.Rows(R, 4), '000X');
    end;

    [Test]
    procedure StreamOpenedBeforeTheKeyMoved_ThreeRows()
    var
        R: Record "NEB Row" temporary;
        O: OutStream;
    begin
        Lib.InsertEmpty(R, 3);
        R.Data.CreateOutStream(O, TextEncoding::UTF8);
        R.Key1 := 4;
        O.WriteText('X');
        R.Insert();
        Lib.Same(Lib.Rows(R, 4), '000X');
    end;

    [Test]
    procedure KeyMovedBetweenOpenAndWrite_ThreeRows()
    var
        R: Record "NEB Row" temporary;
        O: OutStream;
    begin
        Lib.InsertEmpty(R, 3);
        R.Key1 := 4;
        R.Data.CreateOutStream(O, TextEncoding::UTF8);
        R.Key1 := 5;
        O.WriteText('X');
        R.Insert();
        Lib.Same(Lib.Rows(R, 5), '000-X');
    end;

    [Test]
    procedure ModifyOfAnEmptyRow_ThreeRows()
    var
        R: Record "NEB Row" temporary;
    begin
        Lib.InsertEmpty(R, 3);
        R.Key1 := 2;
        Lib.Write(R, 'X');
        R.Modify();
        Lib.Same(Lib.Rows(R, 3), '0X0');
    end;

    [Test]
    procedure InsertThenWriteThenModify_ThreeRows()
    var
        R: Record "NEB Row" temporary;
    begin
        Lib.InsertEmpty(R, 3);
        R.Key1 := 4;
        R.Insert();
        Lib.Write(R, 'X');
        R.Modify();
        Lib.Same(Lib.Rows(R, 4), '000X');
    end;

    [Test]
    procedure TwoBlobFields_OneRow()
    begin
        TwoBlobRows(1);
    end;

    [Test]
    procedure TwoBlobFields_ThreeRows()
    begin
        TwoBlobRows(3);
    end;

    local procedure TwoBlobRows(Count: Integer)
    var
        R: Record "NEB Two Blobs Row" temporary;
        O: OutStream;
        i: Integer;
    begin
        for i := 1 to Count do begin
            R.Key1 := i;
            R.Insert();
        end;
        R.Key1 := Count + 1;
        R.Data.CreateOutStream(O);
        O.WriteText('X');
        R.Insert();
        for i := 1 to Count do begin
            R.Get(i);
            Lib.Same(Format(R.Data.HasValue()), Format(false));
        end;
    end;

    [Test]
    procedure RecordRefMovesTheKey_ThreeRows()
    var
        R: Record "NEB Row" temporary;
        RecRef: RecordRef;
    begin
        Lib.InsertEmpty(R, 3);
        RecRef.GetTable(R);
        RecRef.Field(1).Value := 4;
        RecRef.SetTable(R);
        Lib.Write(R, 'X');
        R.Insert();
        Lib.Same(Lib.Rows(R, 4), '000X');
    end;

    [Test]
    procedure RecordRefWritesTheBlob_ThreeRows()
    var
        R: Record "NEB Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        O: OutStream;
    begin
        TempBlob.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText('X');
        Lib.InsertEmpty(R, 3);
        RecRef.GetTable(R);
        RecRef.Field(1).Value := 4;
        TempBlob.ToRecordRef(RecRef, 2);
        RecRef.Insert();
        Lib.Same(Lib.Rows(R, 4), '000X');
    end;

    [Test]
    procedure ArrayElementInPlace_ThreeRows()
    var
        R: array[2] of Record "NEB Row" temporary;
        O: OutStream;
    begin
        Lib.InsertEmpty(R[1], 3);
        R[1].Key1 := 4;
        R[1].Data.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText('X');
        R[1].Insert();
        Lib.Same(Lib.Rows(R[1], 4), '000X');
    end;

    [Test]
    procedure AnotherVariableInsertedTheLastEmptyRow()
    var
        R: Record "NEB Row" temporary;
        R2: Record "NEB Row" temporary;
    begin
        R2.Copy(R, true);
        Lib.InsertEmpty(R, 3);
        R2.Key1 := 4;
        R2.Insert();
        R.Key1 := 5;
        Lib.Write(R, 'X');
        R.Insert();
        Lib.Same(Lib.Rows(R, 5), '0000X');
    end;

    [Test]
    procedure TextKey_OneRow()
    var
        R: Record "NEB Text Row" temporary;
        O: OutStream;
    begin
        R.Key1 := 'A';
        R.Insert();
        R.Key1 := 'B';
        R.Data.CreateOutStream(O);
        O.WriteText('X');
        R.Insert();
        R.Get('A');
        Lib.Same(Format(R.Data.HasValue()), Format(false));
    end;

    [Test]
    procedure CodeAndIntegerKey_OneRow()
    var
        R: Record "NEB Code Integer Row" temporary;
        O: OutStream;
    begin
        R.Key1 := 'A';
        R.Insert();
        R.Key1 := 'B';
        R.Data.CreateOutStream(O);
        O.WriteText('X');
        R.Insert();
        R.Get('A', 0);
        Lib.Same(Format(R.Data.HasValue()), Format(false));
    end;

    [Test]
    procedure WriteOfAnEmptyText_ThreeRows()
    var
        R: Record "NEB Row" temporary;
    begin
        Lib.InsertEmpty(R, 3);
        R.Key1 := 4;
        Lib.Write(R, '');
        R.Insert();
        Lib.Same(Lib.Rows(R, 4), '0000');
    end;

    [Test]
    procedure ByValueCopyWrites_ThreeRows()
    var
        R: Record "NEB Row" temporary;
    begin
        Lib.InsertEmpty(R, 3);
        R.Key1 := 4;
        WriteByValue(R);
        Lib.Same(Lib.Rows(R, 3), '000');
    end;

    local procedure WriteByValue(R: Record "NEB Row" temporary)
    begin
        Lib.Write(R, 'X');
    end;
}
