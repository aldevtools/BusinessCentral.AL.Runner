// al-runner PR 11106 review round 6: `Clear(xRec)` in the triggers of a single `Insert(true)` and `Delete(true)` on a
// Rec with a view. The last argument of each cell is BC's answer (28 series, minor 5).
codeunit 50134 "Z Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Go(Site: Text; View: Text; Act: Text; Bc: Text)
    var
        T: Record "Z Row";
        Mode: Codeunit "Z Mode";
        Ok: Boolean;
        Out: Text;
        I: Integer;
    begin
        T.DeleteAll(false);
        for I := 1 to 4 do begin
            T.K := 'K' + Format(I);
            T.A := 'a1';
            T.Insert(false);
        end;
        Mode.Arm(Site, View, Act);
        Commit();
        ClearLastError();
        Ok := Codeunit.Run(Codeunit::"Z Worker");
        Out := Format(Ok) + '|' + GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 90) + '|' + Mode.All() + '|db ';
        T.Reset();
        if T.FindSet() then
            repeat
                Out += T.K + ';';
            until T.Next() = 0;
        if Out <> Bc then
            Error('BC: %1 HERE: %2', Bc, Out);
    end;

    [Test]
    procedure V_BI_F_CLR()
    begin
        Go('BI', 'F', 'CLR', 'Yes|||[BI x=/K/ r=/K/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_BI_FK_CLR()
    begin
        Go('BI', 'FK', 'CLR', 'Yes|||[BI x=/K/ r=/K/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_I_F_CLR()
    begin
        Go('I', 'F', 'CLR', 'Yes|||[BI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][TI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_I_FK_CLR()
    begin
        Go('I', 'FK', 'CLR', 'Yes|||[BI x=K: K1..K3/A/K9 r=K: K1..K3/A/K9][TI x=K: K1..K3/A/K9 r=K: K1..K3/A/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_AI_F_CLR()
    begin
        Go('AI', 'F', 'CLR', 'Yes|||[BI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][TI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][I x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_AI_FK_CLR()
    begin
        Go('AI', 'FK', 'CLR', 'Yes|||[BI x=K: K1..K3/A/K9 r=K: K1..K3/A/K9][TI x=K: K1..K3/A/K9 r=K: K1..K3/A/K9][I x=K: K1..K3/A/K9 r=K: K1..K3/A/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_BD_F_CLR()
    begin
        Go('BD', 'F', 'CLR', 'Yes|||[BD x=/K/ r=/K/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_BD_FK_CLR()
    begin
        Go('BD', 'FK', 'CLR', 'Yes|||[BD x=/K/ r=/K/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_D_F_CLR()
    begin
        Go('D', 'F', 'CLR', 'Yes|||[BD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][TD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_D_FK_CLR()
    begin
        Go('D', 'FK', 'CLR', 'Yes|||[BD x=K: K1..K3/A/K1 r=K: K1..K3/A/K1][TD x=K: K1..K3/A/K1 r=K: K1..K3/A/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_AD_F_CLR()
    begin
        Go('AD', 'F', 'CLR', 'Yes|||[BD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][TD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][D x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_AD_FK_CLR()
    begin
        Go('AD', 'FK', 'CLR', 'Yes|||[BD x=K: K1..K3/A/K1 r=K: K1..K3/A/K1][TD x=K: K1..K3/A/K1 r=K: K1..K3/A/K1][D x=K: K1..K3/A/K1 r=K: K1..K3/A/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_TI_F_CLR()
    begin
        Go('TI', 'F', 'CLR', 'Yes|||[BI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_TI_FK_CLR()
    begin
        Go('TI', 'FK', 'CLR', 'Yes|||[BI x=K: K1..K3/A/K9 r=K: K1..K3/A/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_TD_F_CLR()
    begin
        Go('TD', 'F', 'CLR', 'Yes|||[BD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_TD_FK_CLR()
    begin
        Go('TD', 'FK', 'CLR', 'Yes|||[BD x=K: K1..K3/A/K1 r=K: K1..K3/A/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_BI_F_NONE()
    begin
        Go('BI', 'F', 'NONE', 'Yes|||[BI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][TI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][I x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][AI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9] after=K: K1..K3/K/K9/3/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_BI_NO_CLR()
    begin
        Go('BI', 'NO', 'CLR', 'Yes|||[BI x=/K/ r=/K/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_BI_K_CLR()
    begin
        Go('BI', 'K', 'CLR', 'Yes|||[BI x=/K/ r=/K/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_BI_F_PROC()
    begin
        Go('BI', 'F', 'PROC', 'Yes|||[BI x=/K/ r=/K/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_AI_F_NONE()
    begin
        Go('AI', 'F', 'NONE', 'Yes|||[BI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][TI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][I x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][AI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9] after=K: K1..K3/K/K9/3/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_AI_NO_CLR()
    begin
        Go('AI', 'NO', 'CLR', 'Yes|||[BI x=/K/K9 r=/K/K9][TI x=/K/K9 r=/K/K9][I x=/K/K9 r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_AI_K_CLR()
    begin
        Go('AI', 'K', 'CLR', 'Yes|||[BI x=/A/K9 r=/A/K9][TI x=/A/K9 r=/A/K9][I x=/A/K9 r=/A/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_AI_F_PROC()
    begin
        Go('AI', 'F', 'PROC', 'Yes|||[BI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][TI x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][I x=K: K1..K3/K/K9 r=K: K1..K3/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_BD_F_NONE()
    begin
        Go('BD', 'F', 'NONE', 'Yes|||[BD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][TD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][D x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][AD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1] after=K: K1..K3/K/K1/2/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_BD_NO_CLR()
    begin
        Go('BD', 'NO', 'CLR', 'Yes|||[BD x=/K/ r=/K/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_BD_K_CLR()
    begin
        Go('BD', 'K', 'CLR', 'Yes|||[BD x=/K/ r=/K/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_BD_F_PROC()
    begin
        Go('BD', 'F', 'PROC', 'Yes|||[BD x=/K/ r=/K/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_AD_F_NONE()
    begin
        Go('AD', 'F', 'NONE', 'Yes|||[BD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][TD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][D x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][AD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1] after=K: K1..K3/K/K1/2/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_AD_NO_CLR()
    begin
        Go('AD', 'NO', 'CLR', 'Yes|||[BD x=/K/K1 r=/K/K1][TD x=/K/K1 r=/K/K1][D x=/K/K1 r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_AD_K_CLR()
    begin
        Go('AD', 'K', 'CLR', 'Yes|||[BD x=/A/K1 r=/A/K1][TD x=/A/K1 r=/A/K1][D x=/A/K1 r=/A/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_AD_F_PROC()
    begin
        Go('AD', 'F', 'PROC', 'Yes|||[BD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][TD x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][D x=K: K1..K3/K/K1 r=K: K1..K3/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_BI_G2_CLR()
    begin
        Go('BI', 'G2', 'CLR', 'Yes|||[BI x=/K/ r=/K/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_BI_F_TWICE()
    begin
        Go('BI', 'F', 'TWICE', 'Yes|||[BI x=/K/ r=/K/K9][TI x=/K/ r=/K/K9][I x=/K/ r=/K/K9][AI x=/K/ r=/K/K9] after=/K/K9/5/g2=|db K1;K2;K3;K4;K9;');
    end;

    [Test]
    procedure V_BD_G2_CLR()
    begin
        Go('BD', 'G2', 'CLR', 'Yes|||[BD x=/K/ r=/K/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;

    [Test]
    procedure V_BD_F_TWICE()
    begin
        Go('BD', 'F', 'TWICE', 'Yes|||[BD x=/K/ r=/K/K1][TD x=/K/ r=/K/K1][D x=/K/ r=/K/K1][AD x=/K/ r=/K/K1] after=/K/K1/3/g2=|db K2;K3;K4;');
    end;
}
