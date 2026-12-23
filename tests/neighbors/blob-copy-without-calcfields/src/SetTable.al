// Issue 11072: a temporary RecordRef reads T1 and SetTable carries it into a temporary record C (corpus pull request 2495,
// BlobInsertUnloadedTempForms.al, SetTable_*): a Blob the RecordRef never loaded is not written. Own: C has its own table with a T1
// 'own'; Shared: SetTable(C, true) onto the table of the RecordRef. The rows are those of "NB PF Lib".
codeunit 50101 "NB ST Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB PF Lib";
        L: Codeunit "NB BI Lib";

    [Test] procedure Own_Get_Modify() begin At(false, false, false, 'Modify', 'copy Yes[own]'); end;
    [Test] procedure Own_Get_Insert() begin At(false, false, false, 'Insert', 'copy No[]'); end;
    [Test] procedure Own_FindSet_Modify() begin At(false, true, false, 'Modify', 'copy Yes[own]'); end;
    [Test] procedure Own_FindSet_Insert() begin At(false, true, false, 'Insert', 'copy No[]'); end;
    [Test] procedure Own_CalcField_Modify() begin At(false, false, true, 'Modify', 'copy Yes[hello-1]'); end;
    [Test] procedure Own_CalcField_Insert() begin At(false, false, true, 'Insert', 'copy Yes[hello-1]'); end;
    [Test] procedure Shared_Get_Modify() begin At(true, false, false, 'Modify', 'copy Yes[hello-1]'); end;
    [Test] procedure Shared_Get_Insert() begin At(true, false, false, 'Insert', 'copy No[]'); end;
    [Test] procedure Shared_Get_OtherWrote() begin At(true, false, false, 'OtherWrote', 'copy Yes[changed]'); end;
    [Test] procedure Shared_FindSet_Modify() begin At(true, true, false, 'Modify', 'copy Yes[hello-1]'); end;
    [Test] procedure Shared_FindSet_Insert() begin At(true, true, false, 'Insert', 'copy No[]'); end;
    [Test] procedure Shared_FindSet_OtherWrote() begin At(true, true, false, 'OtherWrote', 'copy Yes[changed]'); end;
    [Test] procedure Shared_CalcField_Modify() begin At(true, false, true, 'Modify', 'copy Yes[hello-1]'); end;
    [Test] procedure Shared_CalcField_Insert() begin At(true, false, true, 'Insert', 'copy Yes[hello-1]'); end;

    local procedure At(Shared: Boolean; ByFindSet: Boolean; Calculated: Boolean; Action: Text; Want: Text)
    var
        A: Record "NB PF Row" temporary;
        C: Record "NB PF Row" temporary;
        W: Record "NB PF Row" temporary;
        Ref: RecordRef;
        Id: RecordId;
        Name: Code[20];
    begin
        Lib.Seed(A);
        if not Shared then begin
            C.K := 'T1';
            Lib.Write(C, 'own');
            C.Insert();
        end;
        A.Get('T1');
        Id := A.RecordId();
        Clear(A);
        Ref.GetTable(A);
        if ByFindSet then begin
            Ref.Field(1).SetRange('T1');
            Ref.FindSet();
        end else
            Ref.Get(Id);
        if Calculated then
            Ref.Field(2).CalcField();
        if Shared then
            Ref.SetTable(C, true)
        else
            Ref.SetTable(C);
        if Action = 'OtherWrote' then begin
            W.Copy(A, true);
            W.Get('T1');
            Lib.Write(W, 'changed');
            W.Modify();
        end;
        C.Note := 'copy';
        Name := 'T1';
        if Action = 'Insert' then begin
            Name := 'T9';
            C.K := Name;
            C.Insert();
        end else
            C.Modify();
        Clear(W);
        W.Copy(C, true);
        W.Reset();
        W.Get(Name);
        W.CalcFields(Body);
        L.Expect(W.Note + ' ' + Lib.Show(W), Want);
    end;
}
