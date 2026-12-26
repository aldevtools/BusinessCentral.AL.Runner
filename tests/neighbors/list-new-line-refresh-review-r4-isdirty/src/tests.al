codeunit 50150 "K Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var L: Codeunit "K Log";
    local procedure Rows() var Row: Record "K Row"; begin
        L.Set(0, 0); Row.Batch := 3; Row."No." := 'B1'; Row.Insert(); Row."No." := 'B2'; Row.Insert(); Row."No." := 'B3'; Row.Insert();
        Row.Batch := 1; Row."No." := 'A0'; Row.Insert(); if L.Take() <> '' then; end;
    local procedure V(var P: TestPage "K Rows"): Text begin exit(P.NoCtl.Value() + ',' + P.RowBatchCtl.Value() + ',' + P.NoteCtl.Value() + ' ' + L.Take() + ' | '); end;
    local procedure Stored() T: Text var Row: Record "K Row"; begin T := L.Take(); if Row.FindSet() then repeat T += Row."No." + '=' + Format(Row.Batch) + Row.Note + ' '; until Row.Next() = 0; end;
    [Test] procedure Fld_IsDirty() var P: TestPage "K Rows"; X: Record "K Row"; T: Text; begin
        Rows(); L.Set(1, 1); P.OpenEdit(); P.BatchCtl.SetValue(3); if P.NoCtl.Value() <> '' then T := 'ROW '; if L.Take() <> '' then;
        P.NoteCtl.SetValue('zz');  T += V(P); T += Format(P.First()) + ':' + V(P); T += Format(P.Next()) + ':' + V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure View_IsDirty() var P: TestPage "K Rows"; X: Record "K Row"; T: Text; begin
        Rows(); L.Set(3, 1); P.OpenEdit(); P.BatchCtl.SetValue(3); if P.NoCtl.Value() <> '' then T := 'ROW '; if L.Take() <> '' then;
        P.ViewCtl.SetValue(7); T += V(P); P.ProbeCtl.SetValue(7); T += V(P); T += Format(P.First()) + ':' + V(P); T += Format(P.Next()) + ':' + V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Hdr_IsDirty() var P: TestPage "K Rows"; X: Record "K Row"; T: Text; begin
        Rows(); L.Set(3, 1); P.OpenEdit(); P.BatchCtl.SetValue(3); if P.NoCtl.Value() <> '' then T := 'ROW '; if L.Take() <> '' then;
        P.ProbeCtl.SetValue(7);  T += V(P); T += Format(P.First()) + ':' + V(P); T += Format(P.Next()) + ':' + V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
}
