table 50821 "NB Move Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Bin; Blob) { }
        field(4; BinU; Blob) { Compressed = false; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50822 "NB Move Row Ext" extends "NB Move Row"
{
    fields
    {
        field(50821; BinE; Blob) { }
    }
}

// A record variable A saved 'abc', then one step. `Got` compares a value of A or of the step's target C through FieldRef.Value,
// per Blob kind (plain, Compressed = false, table extension), against row 2 ('wxyz') read with Get, and with a row of 'abc' loaded:
// T equal, F not. 'TT' is the saved state, 'FT' a loaded value.
codeunit 50821 "NB Blob Moves"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Global: Record "NB Move Row";

    local procedure Write(var Row: Record "NB Move Row"; Content: Text)
    var
        O1: OutStream;
        O2: OutStream;
        O3: OutStream;
    begin
        Row.Bin.CreateOutStream(O1);
        O1.WriteText(Content);
        Row.BinU.CreateOutStream(O2);
        O2.WriteText(Content);
        Row.BinE.CreateOutStream(O3);
        O3.WriteText(Content);
    end;

    local procedure NewRow(var Row: Record "NB Move Row"; Id: Integer; Content: Text)
    begin
        Row.Init();
        Row.Id := Id;
        Write(Row, Content);
        Row.Insert();
    end;

    // Seeds rows 2 ('wxyz') and 3 ('abc'), then A saves 'abc' in row 20 by Insert.
    local procedure Save(var A: Record "NB Move Row")
    var
        Row: Record "NB Move Row";
    begin
        Row.DeleteAll();
        NewRow(Row, 2, 'wxyz');
        NewRow(Row, 3, 'abc');
        Commit();
        NewRow(A, 20, 'abc');
    end;

    local procedure Got(var A: Record "NB Move Row"): Text
    var
        U: Record "NB Move Row";
        L: Record "NB Move Row";
        RA: RecordRef;
        RU: RecordRef;
        RL: RecordRef;
        Res: Text;
        No: Integer;
        Nos: List of [Integer];
    begin
        U.Get(2);
        L.Get(3);
        L.CalcFields(Bin, BinU, BinE);
        RA.GetTable(A);
        RU.GetTable(U);
        RL.GetTable(L);
        Nos.Add(2);
        Nos.Add(4);
        Nos.Add(50821);
        foreach No in Nos do begin
            Res += Letter(RA.Field(No).Value = RU.Field(No).Value);
            Res += Letter(RA.Field(No).Value = RL.Field(No).Value);
            Res += '.';
        end;
        exit(Res);
    end;

    local procedure Letter(Equal: Boolean): Text
    begin
        if Equal then
            exit('T');
        exit('F');
    end;

    local procedure Saved(Result: Text)
    begin
        if Result <> 'TT.TT.TT.' then
            Error('got %1, expected the saved state', Result);
    end;

    local procedure Loaded(Result: Text)
    begin
        if Result <> 'FT.FT.FT.' then
            Error('got %1, expected a loaded value', Result);
    end;

    [Test]
    procedure TransferFields_TargetLoaded_SourceSaved()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.TransferFields(A);
        Loaded(Got(C));
        Saved(Got(A));
    end;

    [Test]
    procedure TransferFieldsWithFlag_TargetLoaded()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.TransferFields(A, true);
        Loaded(Got(C));
    end;

    [Test]
    procedure FieldAssignment_TargetLoaded_SourceSaved()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.Bin := A.Bin;
        C.BinU := A.BinU;
        C.BinE := A.BinE;
        Loaded(Got(C));
        Saved(Got(A));
    end;

    [Test]
    procedure RecordValidate_TargetLoaded()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.Validate(Bin, A.Bin);
        C.Validate(BinU, A.BinU);
        C.Validate(BinE, A.BinE);
        Loaded(Got(C));
    end;

    // The source is a global variable, or one filled before the Commit.
    [Test]
    procedure RecordValidateFromGlobal_TargetLoaded()
    var
        C: Record "NB Move Row";
    begin
        Save(Global);
        C.Validate(Bin, Global.Bin);
        C.Validate(BinU, Global.BinU);
        C.Validate(BinE, Global.BinE);
        Loaded(Got(C));
    end;

    [Test]
    procedure RecordValidateFromRecordFilledBeforeCommit_TargetLoaded()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        Commit();
        C.Validate(Bin, A.Bin);
        C.Validate(BinU, A.BinU);
        C.Validate(BinE, A.BinE);
        Loaded(Got(C));
    end;

    [Test]
    procedure RecordValidateWithoutValue_Saved()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        A.Validate(Bin);
        A.Validate(BinU);
        A.Validate(BinE);
        Saved(Got(A));
    end;

    [Test]
    procedure RecordValidateOfItsOwnValue_Loaded()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        A.Validate(Bin, A.Bin);
        A.Validate(BinU, A.BinU);
        A.Validate(BinE, A.BinE);
        Loaded(Got(A));
    end;

    [Test]
    procedure FieldRefValueSet_TargetLoaded_SourceSaved()
    var
        A: Record "NB Move Row";
        RA: RecordRef;
        RC: RecordRef;
        C: Record "NB Move Row";
    begin
        Save(A);
        RA.GetTable(A);
        RC.GetTable(C);
        RC.Field(2).Value := RA.Field(2).Value;
        RC.Field(4).Value := RA.Field(4).Value;
        RC.Field(50821).Value := RA.Field(50821).Value;
        RC.SetTable(C);
        Loaded(Got(C));
        Saved(Got(A));
    end;

    [Test]
    procedure FieldRefValidate_TargetLoaded_SourceSaved()
    var
        A: Record "NB Move Row";
        RA: RecordRef;
        RC: RecordRef;
        C: Record "NB Move Row";
    begin
        Save(A);
        RA.GetTable(A);
        RC.GetTable(C);
        RC.Field(2).Validate(RA.Field(2).Value);
        RC.Field(4).Validate(RA.Field(4).Value);
        RC.Field(50821).Validate(RA.Field(50821).Value);
        RC.SetTable(C);
        Loaded(Got(C));
        Saved(Got(A));
    end;

    [Test]
    procedure FieldAssignedToItself_Loaded()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        A.Bin := A.Bin;
        A.BinU := A.BinU;
        A.BinE := A.BinE;
        Loaded(Got(A));
    end;

    [Test]
    procedure PassedByValue_Saved()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        Saved(ByValue(A));
    end;

    [Test]
    procedure PassedByVar_Saved()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        Saved(Got(A));
    end;

    [Test]
    procedure RecordCopy_Saved()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.Copy(A);
        Saved(Got(C));
    end;

    [Test]
    procedure RecordFromVariant_Saved()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
        V: Variant;
    begin
        Save(A);
        V := A;
        C := V;
        Saved(Got(C));
    end;

    [Test]
    procedure GlobalRecordTransferred_Loaded_ThenCopied_Saved()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(Global);
        C.TransferFields(Global);
        Loaded(Got(C));
        C.Copy(Global);
        Saved(Got(C));
    end;

    [Test]
    procedure TransferredThenSourceWritten_TargetKeepsContent()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.TransferFields(A, true);
        Write(A, 'zzzz');
        Loaded(Got(C));
    end;

    [Test]
    procedure TransferredThenTargetWritten_SourceKeepsContent()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.TransferFields(A, true);
        Write(C, 'zzzz');
        Saved(Got(A));
    end;

    // No write into either after the field write: nothing differs from main.
    [Test]
    procedure ValidatedThenInsertedAndRead_TargetKeepsContent()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.Id := 30;
        C.Validate(Bin, A.Bin);
        C.Validate(BinU, A.BinU);
        C.Validate(BinE, A.BinE);
        C.Insert();
        if not (C.Bin.HasValue() and A.Bin.HasValue() and (C.Bin.Length() = A.Bin.Length())) then
            Error('the target lost its content');
    end;

    [Test]
    procedure Deleted_Saved()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        A.Delete();
        Saved(Got(A));
    end;

    [Test]
    procedure RolledBack_Saved()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        asserterror Error('x');
        Saved(Got(A));
    end;

    [Test]
    procedure FailedInsertAfterSave_Saved()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        if A.Insert() then
            Error('inserted');
        Saved(Got(A));
    end;

    [Test]
    procedure FailedModifyAfterSave_Saved()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
    begin
        Save(A);
        C.Get(20);
        C.Delete();
        if A.Modify() then
            Error('modified');
        Saved(Got(A));
    end;

    [Test]
    procedure Renamed_EmptyAfterInsert()
    var
        A: Record "NB Move Row";
    begin
        Save(A);
        A.Rename(30);
        if Got(A) <> 'FF.FF.FF.' then
            Error('got %1', Got(A));
    end;

    [Test]
    procedure TwoSavedValues_SameBytes()
    var
        A: Record "NB Move Row";
        RA: RecordRef;
        RC: RecordRef;
        C: Record "NB Move Row";
    begin
        Save(A);
        NewRow(C, 21, 'abc');
        RA.GetTable(A);
        RC.GetTable(C);
        if (RA.Field(2).Value = RC.Field(2).Value) <> true then
            Error('field 2');
        if (RA.Field(4).Value = RC.Field(4).Value) <> true then
            Error('field 4');
        if (RA.Field(50821).Value = RC.Field(50821).Value) <> true then
            Error('field 50821');
    end;

    [Test]
    procedure TwoSavedValues_OtherBytes()
    var
        A: Record "NB Move Row";
        RA: RecordRef;
        RC: RecordRef;
        C: Record "NB Move Row";
    begin
        Save(A);
        NewRow(C, 21, 'xyz');
        RA.GetTable(A);
        RC.GetTable(C);
        if (RA.Field(2).Value = RC.Field(2).Value) <> false then
            Error('field 2');
        if (RA.Field(4).Value = RC.Field(4).Value) <> false then
            Error('field 4');
        if (RA.Field(50821).Value = RC.Field(50821).Value) <> false then
            Error('field 50821');
    end;

    local procedure ByValue(A: Record "NB Move Row"): Text
    begin
        exit(Got(A));
    end;

    // A Variant cannot be a compare operand (the BC compiler rejects it, AL0175), so it is written back into a field: of the
    // same RecordRef, or of an empty second one, with or without a CalcField between the take and the write. Measured on
    // BC 28.5 as a standalone app (2026-12-23).
    local procedure VariantBack(Calc: Boolean; Other: Boolean): Text
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
        U: Record "NB Move Row";
        L: Record "NB Move Row";
        RA: RecordRef;
        RC: RecordRef;
        RU: RecordRef;
        RL: RecordRef;
        V: Variant;
        Res: Text;
        No: Integer;
        Nos: List of [Integer];
    begin
        Save(A);
        U.Get(2);
        L.Get(3);
        L.CalcFields(Bin, BinU, BinE);
        RA.GetTable(A);
        RC.GetTable(C);
        RU.GetTable(U);
        RL.GetTable(L);
        Nos.Add(2);
        Nos.Add(4);
        Nos.Add(50821);
        foreach No in Nos do begin
            V := RA.Field(No).Value;
            if Calc then
                RA.Field(No).CalcField();
            if Other then begin
                RC.Field(No).Value := V;
                Res += Letter(RC.Field(No).Value = RU.Field(No).Value);
                Res += Letter(RC.Field(No).Value = RL.Field(No).Value);
                Res += '/';
            end else
                RA.Field(No).Value := V;
            Res += Letter(RA.Field(No).Value = RU.Field(No).Value);
            Res += Letter(RA.Field(No).Value = RL.Field(No).Value);
            Res += '.';
        end;
        exit(Res);
    end;

    local procedure Expect(Result: Text; Expected: Text)
    begin
        if Result <> Expected then
            Error('got %1, expected %2', Result, Expected);
    end;

    [Test]
    procedure VariantWrittenBackIntoAField()
    begin
        Expect(VariantBack(false, false), 'FT.FT.FT.');
        Expect(VariantBack(true, false), 'FT.FT.FT.');
        Expect(VariantBack(false, true), 'FT/TT.FT/TT.FT/TT.');
        Expect(VariantBack(true, true), 'FT/FT.FT/FT.FT/FT.');
    end;
}
