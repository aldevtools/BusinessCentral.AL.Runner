// B reads the committed row K (N = 1, M = 1); a step; another variable writes the row; B writes N + 10, deletes or renames.
// The step 'same' is B.Modify() with no field changed. Every expected value is the answer of a local BC of the 28 series.
codeunit 50110 "SUM Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "SUM Assert";
        RC: Label 'DB:RecordChanged', Locked = true;

    local procedure Seed()
    var
        R: Record "SUM Row";
    begin
        R.DeleteAll();
        R.PK := 'K';
        R.N := 1;
        R.M := 1;
        R.Insert();
        R.PK := 'X';
        R.Insert();
        Commit();
    end;

    local procedure AddN()
    var
        A: Record "SUM Row";
    begin
        A.Get('K');
        A.N += 1;
        A.Modify();
    end;

    local procedure AddM()
    var
        A: Record "SUM Row";
    begin
        A.Get('K');
        A.M += 1;
        A.Modify();
    end;

    local procedure Stored(): Text
    var
        S: Record "SUM Row";
    begin
        if S.Get('K') then
            exit(StrSubstNo('N=%1 M=%2', S.N, S.M));
        if S.Get('Z') then
            exit(StrSubstNo('Z N=%1 M=%2', S.N, S.M));
        exit('gone');
    end;

    local procedure Expect(Expected: Text)
    begin
        if GetLastErrorCode() = RC then
            Assert.AreEqual(Expected, GetLastErrorCode())
        else
            Assert.AreEqual(Expected, GetLastErrorText());
    end;

    local procedure SameByValue(B: Record "SUM Row")
    begin
        B.Modify();
    end;

    local procedure SameByVar(var B: Record "SUM Row")
    begin
        B.Modify();
    end;

    local procedure RunStep(var B: Record "SUM Row"; What: Text)
    var
        C: Record "SUM Row";
        Temp: Record "SUM Row" temporary;
        Ref: RecordRef;
    begin
        case What of
            'same':
                B.Modify();
            'sametrue':
                B.Modify(true);
            'changeback':
                begin
                    B.N += 1;
                    B.N -= 1;
                    B.Modify();
                end;
            'changed':
                begin
                    B.N += 5;
                    B.Modify();
                end;
            'readagain':
                begin
                    B.Modify();
                    B.Get('K');
                end;
            'samecommit':
                begin
                    B.Modify();
                    Commit();
                end;
            'byvalue':
                SameByValue(B);
            'byvar':
                SameByVar(B);
            'othervar':
                begin
                    C := B;
                    C.Modify();
                end;
            'copyback':
                begin
                    C := B;
                    C.Modify();
                    B := C;
                end;
            'copybefore':
                begin
                    C := B;
                    B.Modify();
                    B := C;
                end;
            'ref':
                begin
                    Ref.GetTable(B);
                    Ref.Modify();
                end;
            'refback':
                begin
                    Ref.GetTable(B);
                    Ref.Modify();
                    Ref.SetTable(B);
                end;
            'duplicate':
                begin
                    Ref.GetTable(B);
                    Ref.Modify();
                    Ref := Ref.Duplicate();
                    Ref.SetTable(B);
                end;
            'tempassign':
                begin
                    B.Modify();
                    Temp := B;
                    B := Temp;
                end;
            'tempinsert':
                begin
                    B.Modify();
                    Temp := B;
                    Temp.Insert();
                    B := Temp;
                end;
            'tempinsertget':
                begin
                    B.Modify();
                    Temp := B;
                    Temp.Insert();
                    Temp.Get('K');
                    B := Temp;
                end;
        end;
    end;

    local procedure RunOther(What: Text)
    var
        D: Record "SUM Row";
    begin
        case What of
            'var':
                AddN();
            'varM':
                AddM();
            'varcommit':
                begin
                    AddN();
                    Commit();
                end;
            'modifyall':
                D.ModifyAll(N, 2);
            'renameback':
                begin
                    D.Get('K');
                    D.Rename('Y');
                    D.Rename('K');
                end;
            'deleteinsert':
                begin
                    D.Get('K');
                    D.Delete();
                    D.Insert();
                end;
        end;
    end;

    local procedure RunWrite(var B: Record "SUM Row"; What: Text)
    var
        Ref: RecordRef;
        F: FieldRef;
    begin
        case What of
            'modify':
                begin
                    B.N += 10;
                    B.Modify();
                end;
            'modifyM':
                begin
                    B.M += 10;
                    B.Modify();
                end;
            'nochange':
                B.Modify();
            'refmodify':
                begin
                    Ref.GetTable(B);
                    F := Ref.Field(B.FieldNo(N));
                    F.Value := B.N + 10;
                    Ref.Modify();
                end;
            'delete':
                B.Delete();
            'rename':
                B.Rename('Z');
        end;
    end;

    local procedure Cell(Step: Text; Other: Text; Write: Text; Expected: Text)
    var
        B: Record "SUM Row";
    begin
        Seed();
        asserterror
        begin
            B.Get('K');
            RunStep(B, Step);
            RunOther(Other);
            RunWrite(B, Write);
            Error(Stored());
        end;
        Expect(Expected);
    end;

    // B loads N only. How: what happens to the load list, or a read of M, around the unchanged Modify.
    local procedure Partial(How: Text; Other: Text; Write: Text; Expected: Text)
    var
        B: Record "SUM Row";
        X: Integer;
    begin
        Seed();
        asserterror
        begin
            B.SetLoadFields(N);
            B.Get('K');
            case How of
                'addbefore':
                    B.AddLoadFields(M);
                'readbefore':
                    X := B.M;
            end;
            B.Modify();
            case How of
                'addafter':
                    B.AddLoadFields(M);
                'setafter':
                    B.SetLoadFields(N, M);
                'readafter':
                    X := B.M;
            end;
            RunOther(Other);
            if How = 'readlast' then
                X := B.M;
            RunWrite(B, Write);
            Error(Stored());
        end;
        Expect(Expected);
    end;

    // C gets the content of B, another variable adds 1 to N, C writes.
    local procedure Moved(How: Text; Write: Text; Expected: Text)
    var
        B: Record "SUM Row";
        C: Record "SUM Row";
        Ref: RecordRef;
    begin
        Seed();
        asserterror
        begin
            B.Get('K');
            case How of
                // C takes the row of B with TransferFields and runs the unchanged Modify itself.
                'tfnone':
                    begin
                        C.TransferFields(B);
                        C.Modify();
                    end;
                'tfcleared':
                    begin
                        C.Get('K');
                        Clear(C);
                        C.TransferFields(B);
                        C.Modify();
                    end;
                'tfsame':
                    begin
                        C.Get('K');
                        C.TransferFields(B);
                        C.Modify();
                    end;
                // SetTable into a variable that did not read the row.
                'settablenone', 'settableother':
                    begin
                        if How = 'settableother' then
                            C.Get('X');
                        Ref.GetTable(B);
                        Ref.Modify();
                        Ref.SetTable(C);
                    end;
                'fresh':
                    begin
                        B.Modify();
                        C.TransferFields(B);
                    end;
                'freshbefore':
                    begin
                        C.TransferFields(B);
                        B.Modify();
                    end;
                'cleared':
                    begin
                        C.Get('K');
                        Clear(C);
                        B.Modify();
                        C.TransferFields(B);
                    end;
                'read':
                    begin
                        C.Get('K');
                        B.Modify();
                        C.TransferFields(B);
                    end;
                'readnone':
                    begin
                        C.Get('K');
                        C.TransferFields(B);
                    end;
                'readpartial':
                    begin
                        C.SetLoadFields(N);
                        C.Get('K');
                        B.Modify();
                        C.TransferFields(B);
                    end;
                'readother':
                    begin
                        C.Get('X');
                        B.Modify();
                        C.TransferFields(B);
                    end;
                'own':
                    begin
                        C.Get('K');
                        C.Modify();
                        C.TransferFields(B);
                    end;
                'nokey':
                    begin
                        C.Get('K');
                        B.Modify();
                        C.TransferFields(B, false);
                    end;
                'ownnokey':
                    begin
                        C.Get('K');
                        C.Modify();
                        C.TransferFields(B, false);
                    end;
                'copy':
                    begin
                        B.Modify();
                        C.Copy(B);
                    end;
                'copybefore':
                    begin
                        C.Copy(B);
                        B.Modify();
                    end;
                'init':
                    begin
                        B.Modify();
                        B.Init();
                        C := B;
                    end;
                'loadlist':
                    begin
                        B.SetLoadFields(N);
                        B.Modify();
                        B.AddLoadFields(M);
                        C := B;
                    end;
                'committedread':
                    begin
                        B.Modify();
                        Commit();
                        C.Get('K');
                    end;
            end;
            AddN();
            RunWrite(C, Write);
            Error(Stored());
        end;
        Expect(Expected);
    end;

    // The shape of the report: Get, an unchanged Modify, a RecordRef whose Modify(true) changes the row, a second one.
    local procedure TwoRefs(Same: Boolean; Expected: Text)
    var
        B: Record "SUM Trig";
        Ref: RecordRef;
        Ref2: RecordRef;
        F: FieldRef;
    begin
        B.DeleteAll();
        B.PK := 'K';
        B.N := 1;
        B.Insert();
        Commit();
        Clear(B);
        asserterror
        begin
            B.Get('K');
            if Same then
                B.Modify();
            Ref.GetTable(B);
            Ref.Modify(true);
            Ref2.GetTable(B);
            F := Ref2.Field(B.FieldNo(N));
            F.Value := 11;
            Ref2.Modify(true);
            B.Get('K');
            Error('N=%1', B.N);
        end;
        Expect(Expected);
    end;

    local procedure SeedAfter()
    var
        T: Record "SUM After";
    begin
        T.DeleteAll();
        T.PK := 'K';
        T.N := 1;
        T.Insert();
        Commit();
    end;

    [Test]
    procedure Report_TwoRefs_Same()
    begin
        TwoRefs(true, 'N=11');
    end;

    [Test]
    procedure Report_TwoRefs_NoStep()
    begin
        TwoRefs(false, RC);
    end;

    [Test]
    procedure None_Modify()
    begin
        Cell('', 'var', 'modify', RC);
    end;

    [Test]
    procedure None_Rename()
    begin
        Cell('', 'var', 'rename', RC);
    end;

    [Test]
    procedure Same_Modify()
    begin
        Cell('same', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure Same_NoChange()
    begin
        Cell('same', 'var', 'nochange', 'N=1 M=1');
    end;

    [Test]
    procedure Same_RefModify()
    begin
        Cell('same', 'var', 'refmodify', 'N=11 M=1');
    end;

    [Test]
    procedure Same_Delete()
    begin
        Cell('same', 'var', 'delete', 'gone');
    end;

    [Test]
    procedure Same_Rename()
    begin
        Cell('same', 'var', 'rename', 'Z N=1 M=1');
    end;

    [Test]
    procedure SameTrue_Modify()
    begin
        Cell('sametrue', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure ChangeBack_Modify()
    begin
        Cell('changeback', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure Changed_Modify()
    begin
        Cell('changed', 'var', 'modify', 'N=16 M=1');
    end;

    [Test]
    procedure ReadAgain_Modify()
    begin
        Cell('readagain', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure SameCommit_Modify()
    begin
        Cell('samecommit', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure SameCommit_Delete()
    begin
        Cell('samecommit', 'var', 'delete', 'gone');
    end;

    [Test]
    procedure SameCommit_Rename()
    begin
        Cell('samecommit', 'var', 'rename', 'Z N=1 M=1');
    end;

    [Test]
    procedure Same_OtherCommits_Modify()
    begin
        Cell('same', 'varcommit', 'modify', RC);
    end;

    [Test]
    procedure Same_OtherCommits_Delete()
    begin
        Cell('same', 'varcommit', 'delete', RC);
    end;

    [Test]
    procedure ByValue_Modify()
    begin
        Cell('byvalue', 'var', 'modify', RC);
    end;

    [Test]
    procedure ByVar_Modify()
    begin
        Cell('byvar', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure OtherVar_Modify()
    begin
        Cell('othervar', 'var', 'modify', RC);
    end;

    [Test]
    procedure CopyBack_Modify()
    begin
        Cell('copyback', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure CopyBefore_Modify()
    begin
        Cell('copybefore', 'var', 'modify', RC);
    end;

    [Test]
    procedure Ref_Modify()
    begin
        Cell('ref', 'var', 'modify', RC);
    end;

    [Test]
    procedure Ref_Delete()
    begin
        Cell('ref', 'var', 'delete', RC);
    end;

    [Test]
    procedure Ref_Rename()
    begin
        Cell('ref', 'var', 'rename', RC);
    end;

    [Test]
    procedure RefBack_Modify()
    begin
        Cell('refback', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure Duplicate_Modify()
    begin
        Cell('duplicate', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure TempAssign_Modify()
    begin
        Cell('tempassign', 'var', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure TempInsert_Modify()
    begin
        Cell('tempinsert', 'var', 'modify', RC);
    end;

    [Test]
    procedure TempInsertGet_Modify()
    begin
        Cell('tempinsertget', 'var', 'modify', RC);
    end;

    [Test]
    procedure Same_ModifyAll_Modify()
    begin
        Cell('same', 'modifyall', 'modify', RC);
    end;

    [Test]
    procedure Same_RenameBack_Modify()
    begin
        Cell('same', 'renameback', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure Same_DeleteInsert_Modify()
    begin
        Cell('same', 'deleteinsert', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure Same_NoOther_Modify()
    begin
        Cell('same', '', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure TransferFresh_Modify()
    begin
        Moved('fresh', 'modify', RC);
    end;

    [Test]
    procedure TransferFresh_Delete()
    begin
        Moved('fresh', 'delete', RC);
    end;

    [Test]
    procedure TransferFresh_Rename()
    begin
        Moved('fresh', 'rename', RC);
    end;

    [Test]
    procedure TransferFreshBefore_Modify()
    begin
        Moved('freshbefore', 'modify', RC);
    end;

    [Test]
    procedure TransferCleared_Modify()
    begin
        Moved('cleared', 'modify', RC);
    end;

    [Test]
    procedure TransferRead_Modify()
    begin
        Moved('read', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure TransferRead_Delete()
    begin
        Moved('read', 'delete', 'gone');
    end;

    [Test]
    procedure TransferRead_Rename()
    begin
        Moved('read', 'rename', 'Z N=1 M=1');
    end;

    [Test]
    procedure TransferReadNone_Modify()
    begin
        Moved('readnone', 'modify', RC);
    end;

    // Not measured: main writes the row, and so does this head.
    [Test]
    procedure TransferReadPartial_Modify()
    begin
        Moved('readpartial', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure TransferReadOther_Modify()
    begin
        Moved('readother', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure TransferOwn_Modify()
    begin
        Moved('own', 'modify', RC);
    end;

    [Test]
    procedure TransferNoKey_Modify()
    begin
        Moved('nokey', 'modify', RC);
    end;

    [Test]
    procedure TransferOwnNoKey_Modify()
    begin
        Moved('ownnokey', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure Copy_Modify()
    begin
        Moved('copy', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure Copy_Delete()
    begin
        Moved('copy', 'delete', 'gone');
    end;

    [Test]
    procedure Copy_Rename()
    begin
        Moved('copy', 'rename', 'Z N=1 M=1');
    end;

    [Test]
    procedure CopyMethodBefore_Modify()
    begin
        Moved('copybefore', 'modify', RC);
    end;

    [Test]
    procedure Init_Modify()
    begin
        Moved('init', 'modify', 'N=10 M=0');
    end;

    // The load list of a record that fetched every field changes nothing.
    [Test]
    procedure Full_LoadList_Modify()
    begin
        Moved('loadlist', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure CommittedRead_Modify()
    begin
        Moved('committedread', 'modify', RC);
    end;

    // A record that left fields out keeps the runner's error, in every order of SetLoadFields, AddLoadFields and reads
    // (al-runner issue 12998). BC: N=11 M=1.
    [Test]
    procedure Partial_Same_N_Modify_Difference()
    begin
        Partial('same', 'var', 'modify', RC);
    end;

    // BC: N=1 M=1.
    [Test]
    procedure Partial_Same_N_NoChange_Difference()
    begin
        Partial('same', 'var', 'nochange', RC);
    end;

    // BC raises "has changed in the database between initial and JIT load" at the read of M.
    [Test]
    procedure Partial_ReadLast_N_Modify_Difference()
    begin
        Partial('readlast', 'var', 'modify', RC);
    end;

    [Test]
    procedure Partial_ReadBefore_N_Modify_Difference()
    begin
        Partial('readbefore', 'var', 'modify', RC);
    end;

    [Test]
    procedure Partial_ReadBefore_M_Modify_Difference()
    begin
        Partial('readbefore', 'varM', 'modify', RC);
    end;

    [Test]
    procedure Partial_ReadAfter_M_Modify_Difference()
    begin
        Partial('readafter', 'varM', 'modify', RC);
    end;

    [Test]
    procedure Partial_AddBefore_M_Modify_Difference()
    begin
        Partial('addbefore', 'varM', 'modify', RC);
    end;

    [Test]
    procedure Partial_AddAfter_N_Modify_Difference()
    begin
        Partial('addafter', 'var', 'modify', RC);
    end;

    [Test]
    procedure Partial_AddAfter_M_Modify_Difference()
    begin
        Partial('addafter', 'varM', 'modify', RC);
    end;

    [Test]
    procedure Partial_SetAfter_M_Modify_Difference()
    begin
        Partial('setafter', 'varM', 'modify', RC);
    end;

    // BC: N=11 M=2. The runner keeps its error: it would write the M it loaded at the first Modify.
    [Test]
    procedure Partial_Same_M_Modify_Difference()
    begin
        Partial('same', 'varM', 'modify', RC);
    end;

    // BC: N=1 M=12.
    [Test]
    procedure Partial_Same_M_ModifyM_Difference()
    begin
        Partial('same', 'varM', 'modifyM', RC);
    end;

    // BC raises "has changed in the database between initial and JIT load" at the read of M, at Delete and at Rename.
    [Test]
    procedure Partial_Same_N_ModifyM_Difference()
    begin
        Partial('same', 'var', 'modifyM', RC);
    end;

    [Test]
    procedure Partial_Same_N_Delete_Difference()
    begin
        Partial('same', 'var', 'delete', RC);
    end;

    [Test]
    procedure Partial_Same_N_Rename_Difference()
    begin
        Partial('same', 'var', 'rename', RC);
    end;

    // B reads the row whole, then again after SetLoadFields, and runs the unchanged Modify.
    local procedure Refetch(Cleared: Boolean; Other: Text)
    var
        B: Record "SUM Row";
    begin
        Seed();
        asserterror
        begin
            B.Get('K');
            if Cleared then
                Clear(B);
            B.SetLoadFields(N);
            B.Get('K');
            B.Modify();
            RunOther(Other);
            RunWrite(B, 'modify');
            Error(Stored());
        end;
        Expect(RC);
    end;

    [Test]
    procedure Refetch_NChanged_Modify()
    begin
        Refetch(false, 'var');
    end;

    [Test]
    procedure Refetch_MChanged_Modify()
    begin
        Refetch(false, 'varM');
    end;

    [Test]
    procedure RefetchCleared_NChanged_Modify()
    begin
        Refetch(true, 'var');
    end;

    [Test]
    procedure RefetchCleared_MChanged_Modify()
    begin
        Refetch(true, 'varM');
    end;

    [Test]
    procedure TransferNoRowOwnSame_Modify()
    begin
        Moved('tfnone', 'modify', RC);
    end;

    [Test]
    procedure TransferClearedOwnSame_Modify()
    begin
        Moved('tfcleared', 'modify', RC);
    end;

    [Test]
    procedure TransferSameOwnSame_Modify()
    begin
        Moved('tfsame', 'modify', 'N=11 M=1');
    end;

    [Test]
    procedure SetTableNoRow_Modify()
    begin
        Moved('settablenone', 'modify', RC);
    end;

    [Test]
    procedure SetTableOtherRow_Modify()
    begin
        Moved('settableother', 'modify', RC);
    end;

    // The subscriber of the unchanged Modify changes the row through another variable.
    [Test]
    procedure AfterEvent_ChangesRow()
    var
        B: Record "SUM After";
        S: Record "SUM After";
        Subscriber: Codeunit "SUM Subscriber";
    begin
        SeedAfter();
        asserterror
        begin
            B.Get('K');
            Subscriber.Arm();
            B.Modify();
            B.N += 10;
            B.Modify();
            S.Get('K');
            Error('N=%1', S.N);
        end;
        Expect('N=11');
    end;
}
