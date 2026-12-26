codeunit 50190 "D Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Take() R: Text begin R := T; T := ''; end;
}
table 50100 "D Row"
{
    fields { field(1; "No."; Code[20]) {} field(2; Batch; Integer) { } field(3; Note; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() begin L.Add('OnInsert ' + "No."); end;
    trigger OnModify() begin L.Add('OnModify ' + "No."); end;
    var L: Codeunit "D Log";
}
table 50101 "D NbRow"
{
    fields { field(1; "No."; Code[20]) { NotBlank = true; } field(2; Batch; Integer) { } field(3; Note; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() begin L.Add('OnInsert ' + "No."); end;
    trigger OnModify() begin L.Add('OnModify ' + "No."); end;
    var L: Codeunit "D Log";
}
page 50100 "D Rows"
{
    PageType = List; SourceTable = "D Row"; DelayedInsert = true;
    layout { area(Content) {
        field(BatchCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); if Mode = 1 then CurrPage.SaveRecord(); CurrPage.Update(Mode = 2); end; }
        field(FiltCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); end; }
        field(PlainCtl; Plain) { }
        field(ReadCtl; Plain) { trigger OnValidate() begin L.Add('read ' + Rec."No."); end; }
        field(SelCtl; Plain) { trigger OnValidate() var Sel: Record "D Row"; begin CurrPage.SetSelectionFilter(Sel); L.Add('sel ' + Sel.GetFilters()); end; }
        field(ModeCtl; Mode) { }
        field(MoveUpdCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); CurrPage.Update(false); end; }
        field(MoveSaveCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); Rec.Note := 'mv'; CurrPage.SaveRecord(); end; }
        repeater(Lines) { field(NoCtl; Rec."No.") { } field(RowBatchCtl; Rec.Batch) { } field(NoteCtl; Rec.Note) { } }
    } }
    actions { area(Processing) {
        action(Nothing) { trigger OnAction() begin L.Add('A' + Rec."No."); end; }
        action(AddTwo) { trigger OnAction() var Row: Record "D Row"; begin Row.Batch := BatchFilter; Row."No." := 'Z1'; Row.Insert(); Row."No." := 'Z2'; Row.Insert(); CurrPage.Update(false); end; }
    } }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C' + Rec."No." + '/' + xRec."No."); end;
    trigger OnAfterGetRecord() begin L.Add('R' + Rec."No."); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('N' + xRec."No."); end;
    var L: Codeunit "D Log"; BatchFilter: Integer; Plain: Integer; Mode: Integer;
    local procedure FilterRows() begin Rec.FilterGroup(2); Rec.SetRange(Batch, BatchFilter); Rec.FilterGroup(0); end;
}
page 50101 "D NbRows"
{
    PageType = List; SourceTable = "D NbRow"; DelayedInsert = true;
    layout { area(Content) {
        field(BatchCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); if Mode = 1 then CurrPage.SaveRecord(); CurrPage.Update(Mode = 2); end; }
        field(FiltCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); end; }
        field(PlainCtl; Plain) { }
        field(ReadCtl; Plain) { trigger OnValidate() begin L.Add('read ' + Rec."No."); end; }
        field(SelCtl; Plain) { trigger OnValidate() var Sel: Record "D NbRow"; begin CurrPage.SetSelectionFilter(Sel); L.Add('sel ' + Sel.GetFilters()); end; }
        field(ModeCtl; Mode) { }
        field(MoveUpdCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); CurrPage.Update(false); end; }
        field(MoveSaveCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); Rec.Note := 'mv'; CurrPage.SaveRecord(); end; }
        repeater(Lines) { field(NoCtl; Rec."No.") { } field(RowBatchCtl; Rec.Batch) { } field(NoteCtl; Rec.Note) { } }
    } }
    actions { area(Processing) {
        action(Nothing) { trigger OnAction() begin L.Add('A' + Rec."No."); end; }
        action(AddTwo) { trigger OnAction() var Row: Record "D NbRow"; begin Row.Batch := BatchFilter; Row."No." := 'Z1'; Row.Insert(); Row."No." := 'Z2'; Row.Insert(); CurrPage.Update(false); end; }
    } }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C' + Rec."No." + '/' + xRec."No."); end;
    trigger OnAfterGetRecord() begin L.Add('R' + Rec."No."); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('N' + xRec."No."); end;
    var L: Codeunit "D Log"; BatchFilter: Integer; Plain: Integer; Mode: Integer;
    local procedure FilterRows() begin Rec.FilterGroup(2); Rec.SetRange(Batch, BatchFilter); Rec.FilterGroup(0); end;
}
page 50102 "D Descs"
{
    PageType = List; SourceTable = "D Row"; DelayedInsert = true; SourceTableView = sorting("No.") order(descending);
    layout { area(Content) {
        field(BatchCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); if Mode = 1 then CurrPage.SaveRecord(); CurrPage.Update(Mode = 2); end; }
        field(FiltCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); end; }
        field(PlainCtl; Plain) { }
        field(ReadCtl; Plain) { trigger OnValidate() begin L.Add('read ' + Rec."No."); end; }
        field(SelCtl; Plain) { trigger OnValidate() var Sel: Record "D Row"; begin CurrPage.SetSelectionFilter(Sel); L.Add('sel ' + Sel.GetFilters()); end; }
        field(ModeCtl; Mode) { }
        field(MoveUpdCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); CurrPage.Update(false); end; }
        field(MoveSaveCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); Rec.Note := 'mv'; CurrPage.SaveRecord(); end; }
        repeater(Lines) { field(NoCtl; Rec."No.") { } field(RowBatchCtl; Rec.Batch) { } field(NoteCtl; Rec.Note) { } }
    } }
    actions { area(Processing) {
        action(Nothing) { trigger OnAction() begin L.Add('A' + Rec."No."); end; }
        action(AddTwo) { trigger OnAction() var Row: Record "D Row"; begin Row.Batch := BatchFilter; Row."No." := 'Z1'; Row.Insert(); Row."No." := 'Z2'; Row.Insert(); CurrPage.Update(false); end; }
    } }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C' + Rec."No." + '/' + xRec."No."); end;
    trigger OnAfterGetRecord() begin L.Add('R' + Rec."No."); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('N' + xRec."No."); end;
    var L: Codeunit "D Log"; BatchFilter: Integer; Plain: Integer; Mode: Integer;
    local procedure FilterRows() begin Rec.FilterGroup(2); Rec.SetRange(Batch, BatchFilter); Rec.FilterGroup(0); end;
}
page 50103 "D NbBares"
{
    PageType = List; SourceTable = "D NbRow"; DelayedInsert = true;
    layout { area(Content) {
        field(BatchCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); if Mode = 1 then CurrPage.SaveRecord(); CurrPage.Update(Mode = 2); end; }
        field(FiltCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); end; }
        field(PlainCtl; Plain) { }
        field(ReadCtl; Plain) { trigger OnValidate() begin L.Add('read ' + Rec."No."); end; }
        field(SelCtl; Plain) { trigger OnValidate() var Sel: Record "D NbRow"; begin CurrPage.SetSelectionFilter(Sel); L.Add('sel ' + Sel.GetFilters()); end; }
        field(ModeCtl; Mode) { }
        field(MoveUpdCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); CurrPage.Update(false); end; }
        field(MoveSaveCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); Rec.Note := 'mv'; CurrPage.SaveRecord(); end; }
        repeater(Lines) { field(NoCtl; Rec."No.") { } field(RowBatchCtl; Rec.Batch) { } field(NoteCtl; Rec.Note) { } }
    } }
    actions { area(Processing) {
        action(Nothing) { trigger OnAction() begin L.Add('A' + Rec."No."); end; }
        action(AddTwo) { trigger OnAction() var Row: Record "D NbRow"; begin Row.Batch := BatchFilter; Row."No." := 'Z1'; Row.Insert(); Row."No." := 'Z2'; Row.Insert(); CurrPage.Update(false); end; }
    } }
    trigger OnOpenPage() begin FilterRows(); end;
    var L: Codeunit "D Log"; BatchFilter: Integer; Plain: Integer; Mode: Integer;
    local procedure FilterRows() begin Rec.FilterGroup(2); Rec.SetRange(Batch, BatchFilter); Rec.FilterGroup(0); end;
}
page 50104 "D Emptys"
{
    PageType = List; SourceTable = "D NbRow"; DelayedInsert = true;
    layout { area(Content) {
        field(BatchCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); if Mode = 1 then CurrPage.SaveRecord(); CurrPage.Update(Mode = 2); end; }
        field(FiltCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); end; }
        field(PlainCtl; Plain) { }
        field(ReadCtl; Plain) { trigger OnValidate() begin L.Add('read ' + Rec."No."); end; }
        field(SelCtl; Plain) { trigger OnValidate() var Sel: Record "D NbRow"; begin CurrPage.SetSelectionFilter(Sel); L.Add('sel ' + Sel.GetFilters()); end; }
        field(ModeCtl; Mode) { }
        field(MoveUpdCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); CurrPage.Update(false); end; }
        field(MoveSaveCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); Rec.Note := 'mv'; CurrPage.SaveRecord(); end; }
        repeater(Lines) { field(NoCtl; Rec."No.") { } field(RowBatchCtl; Rec.Batch) { } field(NoteCtl; Rec.Note) { } }
    } }
    actions { area(Processing) {
        action(Nothing) { trigger OnAction() begin L.Add('A' + Rec."No."); end; }
        action(AddTwo) { trigger OnAction() var Row: Record "D NbRow"; begin Row.Batch := BatchFilter; Row."No." := 'Z1'; Row.Insert(); Row."No." := 'Z2'; Row.Insert(); CurrPage.Update(false); end; }
    } }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetCurrRecord() begin end;
    trigger OnAfterGetRecord() begin end;
    trigger OnNewRecord(BelowxRec: Boolean) begin end;
    var L: Codeunit "D Log"; BatchFilter: Integer; Plain: Integer; Mode: Integer;
    local procedure FilterRows() begin Rec.FilterGroup(2); Rec.SetRange(Batch, BatchFilter); Rec.FilterGroup(0); end;
}
page 50105 "D CloseReadss"
{
    PageType = List; SourceTable = "D Row"; DelayedInsert = true;
    layout { area(Content) {
        field(BatchCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); if Mode = 1 then CurrPage.SaveRecord(); CurrPage.Update(Mode = 2); end; }
        field(FiltCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); end; }
        field(PlainCtl; Plain) { }
        field(ReadCtl; Plain) { trigger OnValidate() begin L.Add('read ' + Rec."No."); end; }
        field(SelCtl; Plain) { trigger OnValidate() var Sel: Record "D Row"; begin CurrPage.SetSelectionFilter(Sel); L.Add('sel ' + Sel.GetFilters()); end; }
        field(ModeCtl; Mode) { }
        field(MoveUpdCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); CurrPage.Update(false); end; }
        field(MoveSaveCtl; Plain) { trigger OnValidate() begin Rec.FindLast(); Rec.Note := 'mv'; CurrPage.SaveRecord(); end; }
        repeater(Lines) { field(NoCtl; Rec."No.") { } field(RowBatchCtl; Rec.Batch) { } field(NoteCtl; Rec.Note) { } }
    } }
    actions { area(Processing) {
        action(Nothing) { trigger OnAction() begin L.Add('A' + Rec."No."); end; }
        action(AddTwo) { trigger OnAction() var Row: Record "D Row"; begin Row.Batch := BatchFilter; Row."No." := 'Z1'; Row.Insert(); Row."No." := 'Z2'; Row.Insert(); CurrPage.Update(false); end; }
    } }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C' + Rec."No." + '/' + xRec."No."); end;
    trigger OnAfterGetRecord() begin L.Add('R' + Rec."No."); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('N' + xRec."No."); end;
    trigger OnClosePage() begin L.Add('closed ' + Rec."No."); end;
    var L: Codeunit "D Log"; BatchFilter: Integer; Plain: Integer; Mode: Integer;
    local procedure FilterRows() begin Rec.FilterGroup(2); Rec.SetRange(Batch, BatchFilter); Rec.FilterGroup(0); end;
}
codeunit 50150 "D Row Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var L: Codeunit "D Log";
    local procedure Rows() var Row: Record "D Row"; begin
        Row.Batch := 3; Row."No." := 'B1'; Row.Insert(); Row."No." := 'B2'; Row.Insert(); Row."No." := 'B3'; Row.Insert();
        Row.Batch := 1; Row."No." := 'A0'; Row.Insert(); if L.Take() <> '' then; end;
    local procedure V(var P: TestPage "D Rows"): Text begin exit(P.NoCtl.Value() + ',' + P.RowBatchCtl.Value() + ',' + P.NoteCtl.Value() + ' ' + L.Take() + ' | '); end;
    local procedure Stored() T: Text var Row: Record "D Row"; begin T := L.Take(); if Row.FindSet() then repeat T += Row."No." + '=' + Format(Row.Batch) + Row.Note + ' '; until Row.Next() = 0; end;
    [Test] procedure Note_SaveRec() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.ModeCtl.SetValue(1); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_UpdTrue() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.ModeCtl.SetValue(2); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_UpdFalse() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_NoUpdate() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.FiltCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_Close() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P);  P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_First() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_Action() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.Nothing.Invoke(); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Key_SaveRec() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.ModeCtl.SetValue(1); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Key_UpdTrue() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.ModeCtl.SetValue(2); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Key_UpdFalse() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Key_NoUpdate() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.FiltCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Key_Close() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P);  P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Key_First() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Key_Action() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.Nothing.Invoke(); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure KeyNote_SaveRec() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P); P.ModeCtl.SetValue(1); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure KeyNote_UpdTrue() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P); P.ModeCtl.SetValue(2); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure KeyNote_UpdFalse() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure KeyNote_NoUpdate() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P); P.FiltCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure KeyNote_Close() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P);  P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure KeyNote_First() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure KeyNote_Action() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoCtl.SetValue('Y1'); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P); P.Nothing.Invoke(); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_OtherFilterDropsTheRow() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.BatchCtl.SetValue(1); T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure OtherFilterThenNote() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.BatchCtl.SetValue(1); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_MoveFindLastUpdate() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.MoveUpdCtl.SetValue(7); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_MoveFindLastSave() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.MoveSaveCtl.SetValue(7); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Plain_Close() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.PlainCtl.SetValue(7); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Filter_Next() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        T += Format(P.Next()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Plain_Read() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.PlainCtl.SetValue(7); T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Plain_Next() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.PlainCtl.SetValue(7); T += Format(P.Next()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Plain_Typed() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.PlainCtl.SetValue(7); P.NoteCtl.SetValue('zz'); T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure ReadsRec_Typed() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.ReadCtl.SetValue(7); P.NoteCtl.SetValue('zz'); T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure FiltersOnly_Typed() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.FiltCtl.SetValue(3); P.NoteCtl.SetValue('zz'); T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure SelectionFilter_Typed() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.SelCtl.SetValue(7); P.NoteCtl.SetValue('zz'); T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure NoRow_AddTwo_Typed() var P: TestPage "D Rows"; T: Text; begin
        Rows(); P.OpenEdit();  T := V(P);
        P.AddTwo.Invoke(); T += V(P); P.NoteCtl.SetValue('zz'); T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
}
codeunit 50151 "D NbRow Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var L: Codeunit "D Log";
    local procedure Rows() var Row: Record "D NbRow"; begin
        Row.Batch := 3; Row."No." := 'B1'; Row.Insert(); Row."No." := 'B2'; Row.Insert(); Row."No." := 'B3'; Row.Insert();
        Row.Batch := 1; Row."No." := 'A0'; Row.Insert(); if L.Take() <> '' then; end;
    local procedure V(var P: TestPage "D NbRows"): Text begin exit(P.NoCtl.Value() + ',' + P.RowBatchCtl.Value() + ',' + P.NoteCtl.Value() + ' ' + L.Take() + ' | '); end;
    local procedure Stored() T: Text var Row: Record "D NbRow"; begin T := L.Take(); if Row.FindSet() then repeat T += Row."No." + '=' + Format(Row.Batch) + Row.Note + ' '; until Row.Next() = 0; end;
    [Test] procedure Note_SaveRec() var P: TestPage "D NbRows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.ModeCtl.SetValue(1); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_UpdTrue() var P: TestPage "D NbRows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.ModeCtl.SetValue(2); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_UpdFalse() var P: TestPage "D NbRows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_NoUpdate() var P: TestPage "D NbRows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.FiltCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_Close() var P: TestPage "D NbRows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P);  P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_First() var P: TestPage "D NbRows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_Action() var P: TestPage "D NbRows"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.Nothing.Invoke(); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
}
codeunit 50152 "D Desc Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var L: Codeunit "D Log";
    local procedure Rows() var Row: Record "D Row"; begin
        Row.Batch := 3; Row."No." := 'B1'; Row.Insert(); Row."No." := 'B2'; Row.Insert(); Row."No." := 'B3'; Row.Insert();
        Row.Batch := 1; Row."No." := 'A0'; Row.Insert(); if L.Take() <> '' then; end;
    local procedure V(var P: TestPage "D Descs"): Text begin exit(P.NoCtl.Value() + ',' + P.RowBatchCtl.Value() + ',' + P.NoteCtl.Value() + ' ' + L.Take() + ' | '); end;
    local procedure Stored() T: Text var Row: Record "D Row"; begin T := L.Take(); if Row.FindSet() then repeat T += Row."No." + '=' + Format(Row.Batch) + Row.Note + ' '; until Row.Next() = 0; end;
    [Test] procedure Note_Close() var P: TestPage "D Descs"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P);  P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_First() var P: TestPage "D Descs"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_Action() var P: TestPage "D Descs"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.Nothing.Invoke(); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_UpdFalse() var P: TestPage "D Descs"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
}
codeunit 50153 "D NbBare Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var L: Codeunit "D Log";
    local procedure Rows() var Row: Record "D NbRow"; begin
        Row.Batch := 3; Row."No." := 'B1'; Row.Insert(); Row."No." := 'B2'; Row.Insert(); Row."No." := 'B3'; Row.Insert();
        Row.Batch := 1; Row."No." := 'A0'; Row.Insert(); if L.Take() <> '' then; end;
    local procedure V(var P: TestPage "D NbBares"): Text begin exit(P.NoCtl.Value() + ',' + P.RowBatchCtl.Value() + ',' + P.NoteCtl.Value() + ' ' + L.Take() + ' | '); end;
    local procedure Stored() T: Text var Row: Record "D NbRow"; begin T := L.Take(); if Row.FindSet() then repeat T += Row."No." + '=' + Format(Row.Batch) + Row.Note + ' '; until Row.Next() = 0; end;
    [Test] procedure Note_Close() var P: TestPage "D NbBares"; T: Text; begin
        Rows(); P.OpenEdit(); P.FiltCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P);  P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_First() var P: TestPage "D NbBares"; T: Text; begin
        Rows(); P.OpenEdit(); P.FiltCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_Action() var P: TestPage "D NbBares"; T: Text; begin
        Rows(); P.OpenEdit(); P.FiltCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.Nothing.Invoke(); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_UpdFalse() var P: TestPage "D NbBares"; T: Text; begin
        Rows(); P.OpenEdit(); P.FiltCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
}
codeunit 50154 "D Empty Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var L: Codeunit "D Log";
    local procedure Rows() var Row: Record "D NbRow"; begin
        Row.Batch := 3; Row."No." := 'B1'; Row.Insert(); Row."No." := 'B2'; Row.Insert(); Row."No." := 'B3'; Row.Insert();
        Row.Batch := 1; Row."No." := 'A0'; Row.Insert(); if L.Take() <> '' then; end;
    local procedure V(var P: TestPage "D Emptys"): Text begin exit(P.NoCtl.Value() + ',' + P.RowBatchCtl.Value() + ',' + P.NoteCtl.Value() + ' ' + L.Take() + ' | '); end;
    local procedure Stored() T: Text var Row: Record "D NbRow"; begin T := L.Take(); if Row.FindSet() then repeat T += Row."No." + '=' + Format(Row.Batch) + Row.Note + ' '; until Row.Next() = 0; end;
    [Test] procedure Note_Close() var P: TestPage "D Emptys"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P);  P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_First() var P: TestPage "D Emptys"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_Action() var P: TestPage "D Emptys"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.Nothing.Invoke(); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
    [Test] procedure Note_UpdFalse() var P: TestPage "D Emptys"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.NoteCtl.SetValue('zz'); T += V(P); P.BatchCtl.SetValue(3); T += V(P); T += Format(P.First()) + ':'; T += V(P); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
}
codeunit 50155 "D CloseReads Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var L: Codeunit "D Log";
    local procedure Rows() var Row: Record "D Row"; begin
        Row.Batch := 3; Row."No." := 'B1'; Row.Insert(); Row."No." := 'B2'; Row.Insert(); Row."No." := 'B3'; Row.Insert();
        Row.Batch := 1; Row."No." := 'A0'; Row.Insert(); if L.Take() <> '' then; end;
    local procedure V(var P: TestPage "D CloseReadss"): Text begin exit(P.NoCtl.Value() + ',' + P.RowBatchCtl.Value() + ',' + P.NoteCtl.Value() + ' ' + L.Take() + ' | '); end;
    local procedure Stored() T: Text var Row: Record "D Row"; begin T := L.Take(); if Row.FindSet() then repeat T += Row."No." + '=' + Format(Row.Batch) + Row.Note + ' '; until Row.Next() = 0; end;
    [Test] procedure Plain_Close() var P: TestPage "D CloseReadss"; T: Text; begin
        Rows(); P.OpenEdit(); P.BatchCtl.SetValue(3); T := V(P);
        P.PlainCtl.SetValue(7); P.Close(); T += Stored(); Error('%1', 'OBS ' + T); end;
}
