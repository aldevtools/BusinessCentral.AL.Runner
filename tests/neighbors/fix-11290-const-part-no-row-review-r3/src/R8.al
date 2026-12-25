table 77920 "R8 Head" { DataClassification = CustomerContent; fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 77921 "R8 Line" { DataClassification = CustomerContent; fields { field(1; Head; Code[10]) { } field(2; "No."; Code[10]) { } field(3; Qty; Integer) { } } keys { key(PK; Head, "No.") { } } }
page 77922 "R8 C P" { PageType = CardPart; SourceTable = "R8 Line"; ApplicationArea = All; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } action(Chg) { ApplicationArea = All; trigger OnAction() begin Rec.Qty := 9; end; } action(Ren) { ApplicationArea = All; trigger OnAction() begin Rec."No." := 'K9'; end; } } }
 trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin if Rec."No." = 'K1' then Error('ins raised'); exit(true); end; }
page 77923 "R8 C H" { PageType = Card; SourceTable = "R8 Head"; ApplicationArea = All; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(P; "R8 C P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(HAct) { ApplicationArea = All; trigger OnAction() begin end; } } } }
page 77924 "R8 L P" { PageType = ListPart; SourceTable = "R8 Line"; ApplicationArea = All; layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } action(Chg) { ApplicationArea = All; trigger OnAction() begin Rec.Qty := 9; end; } action(Ren) { ApplicationArea = All; trigger OnAction() begin Rec."No." := 'K9'; end; } } }
 trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin if Rec."No." = 'K1' then Error('ins raised'); exit(true); end; }
page 77925 "R8 L H" { PageType = Card; SourceTable = "R8 Head"; ApplicationArea = All; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(P; "R8 L P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(HAct) { ApplicationArea = All; trigger OnAction() begin end; } } } }
codeunit 77940 "R8 T"
{
    Subtype = Test;
    [Test] procedure C_N_P() var L: Record "R8 Line"; H: TestPage "R8 C H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'A'; L.Qty := 1; L.Insert(); L.Head := 'H1'; L."No." := 'B'; L.Qty := 2; L.Insert(); H.OpenEdit();
 A += ' s:' + Format(H.P.Next()); A += ' b=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); H.P.Act.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' x:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure C_F_P() var L: Record "R8 Line"; H: TestPage "R8 C H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'A'; L.Qty := 1; L.Insert(); L.Head := 'H1'; L."No." := 'B'; L.Qty := 2; L.Insert(); H.OpenEdit();
 A += ' s:' + Format(H.P.First()); A += ' b=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); H.P.Act.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' x:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure C_N_H() var L: Record "R8 Line"; H: TestPage "R8 C H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'A'; L.Qty := 1; L.Insert(); L.Head := 'H1'; L."No." := 'B'; L.Qty := 2; L.Insert(); H.OpenEdit();
 A += ' s:' + Format(H.P.Next()); A += ' b=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); H.HAct.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' x:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure L_F_P() var L: Record "R8 Line"; H: TestPage "R8 L H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'A'; L.Qty := 1; L.Insert(); L.Head := 'H1'; L."No." := 'B'; L.Qty := 2; L.Insert(); H.OpenEdit();
 A += ' s:' + Format(H.P.First()); A += ' b=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); H.P.Act.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' x:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure C_Ref_Qty() var L: Record "R8 Line"; H: TestPage "R8 C H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'L1'; L.Qty := 8; L.Insert(); H.OpenEdit();
 H.P."No.".SetValue('K1'); A += ' n:' + Format(H.P.Next()); H.P.Chg.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' n2:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure C_Ref_QtyX() var L: Record "R8 Line"; H: TestPage "R8 C H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'L1'; L.Qty := 8; L.Insert(); H.OpenEdit();
 H.P."No.".SetValue('K1'); A += ' n:' + Format(H.P.Next()); H.P.Chg.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); H.Close(); A += ' closed';  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure C_Ref_Key() var L: Record "R8 Line"; H: TestPage "R8 C H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'L1'; L.Qty := 8; L.Insert(); H.OpenEdit();
 H.P."No.".SetValue('K1'); A += ' n:' + Format(H.P.Next()); H.P.Ren.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' n2:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure C_Ref_KeyW() var L: Record "R8 Line"; H: TestPage "R8 C H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'L1'; L.Qty := 8; L.Insert(); H.OpenEdit();
 H.P."No.".SetValue('K1'); A += ' n:' + Format(H.P.Next()); H.P.Ren.Invoke(); H.P.Qty.SetValue(5); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' n2:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure L_Ref_Qty() var L: Record "R8 Line"; H: TestPage "R8 L H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'L1'; L.Qty := 8; L.Insert(); H.OpenEdit();
 H.P."No.".SetValue('K1'); A += ' n:' + Format(H.P.Next()); H.P.Chg.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' n2:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure L_Ref_QtyX() var L: Record "R8 Line"; H: TestPage "R8 L H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'L1'; L.Qty := 8; L.Insert(); H.OpenEdit();
 H.P."No.".SetValue('K1'); A += ' n:' + Format(H.P.Next()); H.P.Chg.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); H.Close(); A += ' closed';  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure L_Ref_Key() var L: Record "R8 Line"; H: TestPage "R8 L H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'L1'; L.Qty := 8; L.Insert(); H.OpenEdit();
 H.P."No.".SetValue('K1'); A += ' n:' + Format(H.P.Next()); H.P.Ren.Invoke(); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' n2:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    [Test] procedure L_Ref_KeyW() var L: Record "R8 Line"; H: TestPage "R8 L H"; A: Text; begin L.DeleteAll(); L.Head := 'H1'; L."No." := 'L1'; L.Qty := 8; L.Insert(); H.OpenEdit();
 H.P."No.".SetValue('K1'); A += ' n:' + Format(H.P.Next()); H.P.Ren.Invoke(); H.P.Qty.SetValue(5); A += ' a=' + H.P."No.".Value() + '/' + H.P.Qty.Value(); A += ' n2:' + Format(H.P.Next()); A += ' c=' + H.P."No.".Value() + '/' + H.P.Qty.Value();  Error('R=%1 rows=%2', A, Rows()); end;
    local procedure Rows(): Text var L: Record "R8 Line"; T: Text; begin if L.FindSet() then repeat T += '/' + L."No." + ':' + Format(L.Qty); until L.Next() = 0; exit(T); end;
}
