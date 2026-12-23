// al-runner PR 11106 review round 5: `Modify` through an xRec of `Insert(true)` that has a `SetLoadFields` list, and the
// other ways to reach row version 0 on a stored row. The last argument of each cell is BC's answer (28 series, minor 5).
codeunit 50124 "Y Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Go(Site: Text; List: Text; Pre: Text; Wr: Text; Md: Text; Bc: Text)
    var
        T: Record "Y Row";
        Mode: Codeunit "Y Mode";
        Ok: Boolean;
        Out: Text;
        I: Integer;
    begin
        T.DeleteAll(false);
        for I := 1 to 2 do begin
            T.K := 'K' + Format(I);
            T.A := 'a1';
            T.B := 'b1';
            T.C := 'c1';
            T.Insert(false);
        end;
        if Pre = 'CLB' then begin
            T.K := '';
            T.Insert(false);
        end;
        Mode.Arm(Site, List, Pre, Wr, Md);
        Commit();
        ClearLastError();
        Ok := Codeunit.Run(Codeunit::"Y Worker");
        Out := Format(Ok) + '|' + GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 90) + '|' + Mode.All() + '|db ';
        T.Reset();
        if T.FindSet() then
            repeat
                if (T.K <> 'K2') or (T.A <> 'a1') or (T.B <> 'b1') or (T.C <> 'c1') then
                    Out += T.K + '/' + T.A + '/' + T.B + '/' + T.C + ';';
            until T.Next() = 0;
        if Out <> Bc then
            Error('BC: %1 HERE: %2', Bc, Out);
    end;

    [Test]
    procedure L_BI_NO_x_A_F()
    begin
        Go('BI', 'NO', 'x', 'A', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_NO_x_A_T()
    begin
        Go('BI', 'NO', 'x', 'A', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_NO_x_C_F()
    begin
        Go('BI', 'NO', 'x', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_NO_x_C_T()
    begin
        Go('BI', 'NO', 'x', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_NO_x_N_F()
    begin
        Go('BI', 'NO', 'x', 'N', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_NO_x_N_T()
    begin
        Go('BI', 'NO', 'x', 'N', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_x_A_F()
    begin
        Go('BI', 'ONE', 'x', 'A', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_x_A_T()
    begin
        Go('BI', 'ONE', 'x', 'A', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_x_C_F()
    begin
        Go('BI', 'ONE', 'x', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_x_C_T()
    begin
        Go('BI', 'ONE', 'x', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_x_N_F()
    begin
        Go('BI', 'ONE', 'x', 'N', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_x_N_T()
    begin
        Go('BI', 'ONE', 'x', 'N', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_TWO_x_A_F()
    begin
        Go('BI', 'TWO', 'x', 'A', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_TWO_x_A_T()
    begin
        Go('BI', 'TWO', 'x', 'A', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_TWO_x_C_F()
    begin
        Go('BI', 'TWO', 'x', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_TWO_x_C_T()
    begin
        Go('BI', 'TWO', 'x', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_TWO_x_N_F()
    begin
        Go('BI', 'TWO', 'x', 'N', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_TWO_x_N_T()
    begin
        Go('BI', 'TWO', 'x', 'N', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_A_F()
    begin
        Go('I', 'NO', 'x', 'A', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_A_T()
    begin
        Go('I', 'NO', 'x', 'A', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_C_F()
    begin
        Go('I', 'NO', 'x', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_C_T()
    begin
        Go('I', 'NO', 'x', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_N_F()
    begin
        Go('I', 'NO', 'x', 'N', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_N_T()
    begin
        Go('I', 'NO', 'x', 'N', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_A_F()
    begin
        Go('I', 'ONE', 'x', 'A', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_A_T()
    begin
        Go('I', 'ONE', 'x', 'A', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_C_F()
    begin
        Go('I', 'ONE', 'x', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_C_T()
    begin
        Go('I', 'ONE', 'x', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_N_F()
    begin
        Go('I', 'ONE', 'x', 'N', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_N_T()
    begin
        Go('I', 'ONE', 'x', 'N', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_TWO_x_A_F()
    begin
        Go('I', 'TWO', 'x', 'A', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_TWO_x_A_T()
    begin
        Go('I', 'TWO', 'x', 'A', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_TWO_x_C_F()
    begin
        Go('I', 'TWO', 'x', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_TWO_x_C_T()
    begin
        Go('I', 'TWO', 'x', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_TWO_x_N_F()
    begin
        Go('I', 'TWO', 'x', 'N', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_TWO_x_N_T()
    begin
        Go('I', 'TWO', 'x', 'N', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_NO_x_A_F()
    begin
        Go('AI', 'NO', 'x', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_NO_x_A_T()
    begin
        Go('AI', 'NO', 'x', 'A', 'T', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_NO_x_C_F()
    begin
        Go('AI', 'NO', 'x', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_NO_x_C_T()
    begin
        Go('AI', 'NO', 'x', 'C', 'T', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_NO_x_N_F()
    begin
        Go('AI', 'NO', 'x', 'N', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/c9;');
    end;

    [Test]
    procedure L_AI_NO_x_N_T()
    begin
        Go('AI', 'NO', 'x', 'N', 'T', 'Yes|||[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9][done No]|db K1/a1/b1/c1;K9/a9/b9/c9;');
    end;

    [Test]
    procedure L_AI_ONE_x_A_F()
    begin
        Go('AI', 'ONE', 'x', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_ONE_x_A_T()
    begin
        Go('AI', 'ONE', 'x', 'A', 'T', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_ONE_x_C_F()
    begin
        Go('AI', 'ONE', 'x', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ONE_x_C_T()
    begin
        Go('AI', 'ONE', 'x', 'C', 'T', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ONE_x_N_F()
    begin
        Go('AI', 'ONE', 'x', 'N', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/c9;');
    end;

    [Test]
    procedure L_AI_ONE_x_N_T()
    begin
        Go('AI', 'ONE', 'x', 'N', 'T', 'Yes|||[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9][done No]|db K1/a1/b1/c1;K9/a9/b9/c9;');
    end;

    [Test]
    procedure L_AI_TWO_x_A_F()
    begin
        Go('AI', 'TWO', 'x', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_TWO_x_A_T()
    begin
        Go('AI', 'TWO', 'x', 'A', 'T', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_TWO_x_C_F()
    begin
        Go('AI', 'TWO', 'x', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_TWO_x_C_T()
    begin
        Go('AI', 'TWO', 'x', 'C', 'T', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_TWO_x_N_F()
    begin
        Go('AI', 'TWO', 'x', 'N', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/c9;');
    end;

    [Test]
    procedure L_AI_TWO_x_N_T()
    begin
        Go('AI', 'TWO', 'x', 'N', 'T', 'Yes|||[T.M x=K9/a9/b9/c9 r=K9/a9/b9/c9][done No]|db K1/a1/b1/c1;K9/a9/b9/c9;');
    end;

    [Test]
    procedure L_AI_ZERO_x_A_F()
    begin
        Go('AI', 'ZERO', 'x', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_ZERO_x_A_T()
    begin
        Go('AI', 'ZERO', 'x', 'A', 'T', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_ZERO_x_C_F()
    begin
        Go('AI', 'ZERO', 'x', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ZERO_x_C_T()
    begin
        Go('AI', 'ZERO', 'x', 'C', 'T', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_CLEARED_x_A_F()
    begin
        Go('AI', 'CLEARED', 'x', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_CLEARED_x_A_T()
    begin
        Go('AI', 'CLEARED', 'x', 'A', 'T', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_CLEARED_x_C_F()
    begin
        Go('AI', 'CLEARED', 'x', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_CLEARED_x_C_T()
    begin
        Go('AI', 'CLEARED', 'x', 'C', 'T', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_TWO_x_B_F()
    begin
        Go('AI', 'TWO', 'x', 'B', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/MB/c9;');
    end;

    [Test]
    procedure L_AI_TWO_x_B_T()
    begin
        Go('AI', 'TWO', 'x', 'B', 'T', 'Yes|||[T.M x=K9/a9/MB/c9 r=K9/a9/MB/c9][done No]|db K1/a1/b1/c1;K9/a9/MB/c9;');
    end;

    [Test]
    procedure L_AI_GETNO_x_A_F()
    begin
        Go('AI', 'GETNO', 'x', 'A', 'F', 'No|DB:RecordChanged|The changes to the Y Row record cannot be saved because some information on the page is no||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_GETNO_x_A_T()
    begin
        Go('AI', 'GETNO', 'x', 'A', 'T', 'No|DB:RecordChanged|The changes to the Y Row record cannot be saved because some information on the page is no|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_GETONE_x_A_F()
    begin
        Go('AI', 'GETONE', 'x', 'A', 'F', 'No|DB:RecordChanged|The changes to the Y Row record cannot be saved because some information on the page is no||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_GETONE_x_A_T()
    begin
        Go('AI', 'GETONE', 'x', 'A', 'T', 'No|DB:RecordChanged|The changes to the Y Row record cannot be saved because some information on the page is no|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_NO_x_A_VF()
    begin
        Go('AI', 'NO', 'x', 'A', 'VF', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_NO_x_A_VT()
    begin
        Go('AI', 'NO', 'x', 'A', 'VT', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_NO_x_C_VF()
    begin
        Go('AI', 'NO', 'x', 'C', 'VF', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_NO_x_C_VT()
    begin
        Go('AI', 'NO', 'x', 'C', 'VT', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ONE_x_A_VF()
    begin
        Go('AI', 'ONE', 'x', 'A', 'VF', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_ONE_x_A_VT()
    begin
        Go('AI', 'ONE', 'x', 'A', 'VT', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_ONE_x_C_VF()
    begin
        Go('AI', 'ONE', 'x', 'C', 'VF', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ONE_x_C_VT()
    begin
        Go('AI', 'ONE', 'x', 'C', 'VT', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_I_NO_x_A_VF()
    begin
        Go('I', 'NO', 'x', 'A', 'VF', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_A_VT()
    begin
        Go('I', 'NO', 'x', 'A', 'VT', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_C_VF()
    begin
        Go('I', 'NO', 'x', 'C', 'VF', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_NO_x_C_VT()
    begin
        Go('I', 'NO', 'x', 'C', 'VT', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_A_VF()
    begin
        Go('I', 'ONE', 'x', 'A', 'VF', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_A_VT()
    begin
        Go('I', 'ONE', 'x', 'A', 'VT', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_C_VF()
    begin
        Go('I', 'ONE', 'x', 'C', 'VF', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_I_ONE_x_C_VT()
    begin
        Go('I', 'ONE', 'x', 'C', 'VT', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_NO_x_C_UF()
    begin
        Go('AI', 'NO', 'x', 'C', 'UF', 'Yes|||[done Yes]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_NO_x_C_UT()
    begin
        Go('AI', 'NO', 'x', 'C', 'UT', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done Yes]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ONE_x_C_UF()
    begin
        Go('AI', 'ONE', 'x', 'C', 'UF', 'Yes|||[done Yes]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ONE_x_C_UT()
    begin
        Go('AI', 'ONE', 'x', 'C', 'UT', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done Yes]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_NO_SLF_A_F()
    begin
        Go('AI', 'NO', 'SLF', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_NO_SLF_A_T()
    begin
        Go('AI', 'NO', 'SLF', 'A', 'T', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_NO_SLF_C_F()
    begin
        Go('AI', 'NO', 'SLF', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_NO_SLF_C_T()
    begin
        Go('AI', 'NO', 'SLF', 'C', 'T', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ONE_SLF_A_F()
    begin
        Go('AI', 'ONE', 'SLF', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_ONE_SLF_A_T()
    begin
        Go('AI', 'ONE', 'SLF', 'A', 'T', 'Yes|||[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9][done No]|db K1/a1/b1/c1;K9/MA/b9/c9;');
    end;

    [Test]
    procedure L_AI_ONE_SLF_C_F()
    begin
        Go('AI', 'ONE', 'SLF', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_AI_ONE_SLF_C_T()
    begin
        Go('AI', 'ONE', 'SLF', 'C', 'T', 'Yes|||[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC][done No]|db K1/a1/b1/c1;K9/a9/b9/MC;');
    end;

    [Test]
    procedure L_BI_NO_SLF_A_F()
    begin
        Go('BI', 'NO', 'SLF', 'A', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_NO_SLF_A_T()
    begin
        Go('BI', 'NO', 'SLF', 'A', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_NO_SLF_C_F()
    begin
        Go('BI', 'NO', 'SLF', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_NO_SLF_C_T()
    begin
        Go('BI', 'NO', 'SLF', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_SLF_A_F()
    begin
        Go('BI', 'ONE', 'SLF', 'A', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_SLF_A_T()
    begin
        Go('BI', 'ONE', 'SLF', 'A', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/MA/b9/c9 r=K9/MA/b9/c9]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_SLF_C_F()
    begin
        Go('BI', 'ONE', 'SLF', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_BI_ONE_SLF_C_T()
    begin
        Go('BI', 'ONE', 'SLF', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K9''|[T.M x=K9/a9/b9/MC r=K9/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_NO_GET_A_F()
    begin
        Go('AI', 'NO', 'GET', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/rb/rc;');
    end;

    [Test]
    procedure L_AI_NO_GET_A_T()
    begin
        Go('AI', 'NO', 'GET', 'A', 'T', 'Yes|||[T.M x=K9/MA/rb/rc r=K9/MA/rb/rc][done No]|db K1/a1/b1/c1;K9/MA/rb/rc;');
    end;

    [Test]
    procedure L_AI_NO_GET_C_F()
    begin
        Go('AI', 'NO', 'GET', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/rb/MC;');
    end;

    [Test]
    procedure L_AI_NO_GET_C_T()
    begin
        Go('AI', 'NO', 'GET', 'C', 'T', 'Yes|||[T.M x=K9/a9/rb/MC r=K9/a9/rb/MC][done No]|db K1/a1/b1/c1;K9/a9/rb/MC;');
    end;

    [Test]
    procedure L_AI_ONE_GET_A_F()
    begin
        Go('AI', 'ONE', 'GET', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/rb/rc;');
    end;

    [Test]
    procedure L_AI_ONE_GET_A_T()
    begin
        Go('AI', 'ONE', 'GET', 'A', 'T', 'Yes|||[T.M x=K9/MA/rb/rc r=K9/MA/rb/rc][done No]|db K1/a1/b1/c1;K9/MA/rb/rc;');
    end;

    [Test]
    procedure L_AI_ONE_GET_C_F()
    begin
        Go('AI', 'ONE', 'GET', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/rb/MC;');
    end;

    [Test]
    procedure L_AI_ONE_GET_C_T()
    begin
        Go('AI', 'ONE', 'GET', 'C', 'T', 'Yes|||[T.M x=K9/a9/rb/MC r=K9/a9/rb/MC][done No]|db K1/a1/b1/c1;K9/a9/rb/MC;');
    end;

    [Test]
    procedure L_AI_TWO_GET_A_F()
    begin
        Go('AI', 'TWO', 'GET', 'A', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/MA/rb/rc;');
    end;

    [Test]
    procedure L_AI_TWO_GET_A_T()
    begin
        Go('AI', 'TWO', 'GET', 'A', 'T', 'Yes|||[T.M x=K9/MA/rb/rc r=K9/MA/rb/rc][done No]|db K1/a1/b1/c1;K9/MA/rb/rc;');
    end;

    [Test]
    procedure L_AI_TWO_GET_C_F()
    begin
        Go('AI', 'TWO', 'GET', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9/a9/rb/MC;');
    end;

    [Test]
    procedure L_AI_TWO_GET_C_T()
    begin
        Go('AI', 'TWO', 'GET', 'C', 'T', 'Yes|||[T.M x=K9/a9/rb/MC r=K9/a9/rb/MC][done No]|db K1/a1/b1/c1;K9/a9/rb/MC;');
    end;

    [Test]
    procedure L_AI_NO_CLR_C_F()
    begin
        Go('AI', 'NO', 'CLR', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_NO_CLR_C_T()
    begin
        Go('AI', 'NO', 'CLR', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''''|[T.M x=///MC r=///MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_NO_CLB_C_F()
    begin
        Go('AI', 'NO', 'CLB', 'C', 'F', 'Yes|||[done No]|db ///MC;K1/a1/b1/c1;K9/a9/rb/rc;');
    end;

    [Test]
    procedure L_AI_NO_CLB_C_T()
    begin
        Go('AI', 'NO', 'CLB', 'C', 'T', 'Yes|||[T.M x=///MC r=///MC][done No]|db ///MC;K1/a1/b1/c1;K9/a9/rb/rc;');
    end;

    [Test]
    procedure L_AI_NO_KEY_C_F()
    begin
        Go('AI', 'NO', 'KEY', 'C', 'F', 'Yes|||[done No]|db K1/a9/b9/MC;K9/a9/rb/rc;');
    end;

    [Test]
    procedure L_AI_NO_KEY_C_T()
    begin
        Go('AI', 'NO', 'KEY', 'C', 'T', 'Yes|||[T.M x=K1/a9/b9/MC r=K1/a9/b9/MC][done No]|db K1/a9/b9/MC;K9/a9/rb/rc;');
    end;

    [Test]
    procedure L_AI_NO_KEYN_C_F()
    begin
        Go('AI', 'NO', 'KEYN', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K8''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_NO_KEYN_C_T()
    begin
        Go('AI', 'NO', 'KEYN', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K8''|[T.M x=K8/a9/b9/MC r=K8/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_NO_INIT_C_F()
    begin
        Go('AI', 'NO', 'INIT', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9///MC;');
    end;

    [Test]
    procedure L_AI_NO_INIT_C_T()
    begin
        Go('AI', 'NO', 'INIT', 'C', 'T', 'Yes|||[T.M x=K9///MC r=K9///MC][done No]|db K1/a1/b1/c1;K9///MC;');
    end;

    [Test]
    procedure L_AI_ONE_CLR_C_F()
    begin
        Go('AI', 'ONE', 'CLR', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_ONE_CLR_C_T()
    begin
        Go('AI', 'ONE', 'CLR', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''''|[T.M x=///MC r=///MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_ONE_CLB_C_F()
    begin
        Go('AI', 'ONE', 'CLB', 'C', 'F', 'Yes|||[done No]|db ///MC;K1/a1/b1/c1;K9/a9/rb/rc;');
    end;

    [Test]
    procedure L_AI_ONE_CLB_C_T()
    begin
        Go('AI', 'ONE', 'CLB', 'C', 'T', 'Yes|||[T.M x=///MC r=///MC][done No]|db ///MC;K1/a1/b1/c1;K9/a9/rb/rc;');
    end;

    [Test]
    procedure L_AI_ONE_KEY_C_F()
    begin
        Go('AI', 'ONE', 'KEY', 'C', 'F', 'Yes|||[done No]|db K1/a9/b9/MC;K9/a9/rb/rc;');
    end;

    [Test]
    procedure L_AI_ONE_KEY_C_T()
    begin
        Go('AI', 'ONE', 'KEY', 'C', 'T', 'Yes|||[T.M x=K1/a9/b9/MC r=K1/a9/b9/MC][done No]|db K1/a9/b9/MC;K9/a9/rb/rc;');
    end;

    [Test]
    procedure L_AI_ONE_KEYN_C_F()
    begin
        Go('AI', 'ONE', 'KEYN', 'C', 'F', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K8''||db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_ONE_KEYN_C_T()
    begin
        Go('AI', 'ONE', 'KEYN', 'C', 'T', 'No|DB:RecordNotFound|The Y Row does not exist. Identification fields and values: K=''K8''|[T.M x=K8/a9/b9/MC r=K8/a9/b9/MC]|db K1/a1/b1/c1;');
    end;

    [Test]
    procedure L_AI_ONE_INIT_C_F()
    begin
        Go('AI', 'ONE', 'INIT', 'C', 'F', 'Yes|||[done No]|db K1/a1/b1/c1;K9///MC;');
    end;

    [Test]
    procedure L_AI_ONE_INIT_C_T()
    begin
        Go('AI', 'ONE', 'INIT', 'C', 'T', 'Yes|||[T.M x=K9///MC r=K9///MC][done No]|db K1/a1/b1/c1;K9///MC;');
    end;
}
