codeunit 50105 "TK G5" { Subtype = Test;

 local procedure Seed(Zero: Boolean; BlankLine: Boolean; H0: Boolean)
 var H: Record "TK Head"; L: Record "TK Line"; D: Record "TK Detail"; Lg: Codeunit "TK Log";
 begin
  H.DeleteAll(); L.DeleteAll(); D.DeleteAll();
  if H0 then begin H."No." := 'H0'; H.Insert(); end;
  H."No." := 'H1'; H.Insert(); H."No." := 'H2'; H.Insert();
  L."Doc No." := 'H1'; L."Line No." := 10; L."Line Code" := 'C10'; L.Insert();
  if BlankLine then begin L."Doc No." := ''; L."Line No." := 5; L."Line Code" := 'C5'; L.Insert(); end;
  D."Entry No." := 1; D."Line Ref" := 10; D.Info := 'ten'; D.Insert();
  D."Entry No." := 3; D."Line Ref" := 7; D.Info := 'seven'; D.Insert();
  D."Entry No." := 4; D."Line Ref" := 20; D.Info := 'twenty'; D.Insert();
  if Zero then InsZero();
  Lg.Reset();
 end;
 local procedure InsZero() var D: Record "TK Detail"; begin D."Entry No." := 2; D."Line Ref" := 0; D.Info := 'zero'; D.Insert(); end;
 local procedure InsLine() var L: Record "TK Line"; begin L."Doc No." := 'H2'; L."Line No." := 20; L."Line Code" := 'C20'; L.Insert(); end;
 local procedure St(): Text var L: Record "TK Line"; D: Record "TK Detail"; R: Text; begin
  R := ' L=' + Format(L.Count()) + ':'; if L.FindSet() then repeat R += L."Doc No." + '/' + Format(L."Line No.") + '/' + L."Line Code" + ','; until L.Next() = 0;
  R += ' D=' + Format(D.Count()) + ':'; if D.FindSet() then repeat R += Format(D."Entry No.") + '/' + Format(D."Line Ref") + '/' + D.Info + ','; until D.Next() = 0; exit(R); end;
 [Test]
 
 procedure N_CardOneRO_Lines_Read_BL()
 var P: TestPage "TK CardOneRORO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, true, false); P.OpenNew(); S := 'open=' + Lg.Dump();
  S += ' v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get(''));
  P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
  P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
  if S.TrimEnd() <> 'open=host-row() | lr(5) |  v=5 call= blank=No typed=lr(5) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure N_CardOneRO_Lines_PVis_BL()
 var P: TestPage "TK CardOneRORO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, true, false); P.OpenNew(); S := 'open=' + Lg.Dump();
  S += ' v=' + Format(P.Lines.Visible()); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get(''));
  P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
  P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
  if S.TrimEnd() <> 'open=host-row() | lr(5) |  v=Yes call= blank=No typed=lr(5) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure N_CardOneCP_Lines_Read_BL()
 var P: TestPage "TK CardOneCPRO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, true, false); P.OpenNew(); S := 'open=' + Lg.Dump();
  S += ' v=' + P.Lines.LineNo.Value(); S += ' call=' + Lg.Dump() + ' blank=' + Format(H.Get(''));
  P."No.".SetValue('H3'); S += ' typed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3'));
  P.Close(); S += ' closed=' + Lg.Dump() + ' stored=' + Format(H.Get('H3')) + ' blank=' + Format(H.Get(''));
  if S.TrimEnd() <> 'open=host-row() | lr(5) |  v=5 call= blank=No typed=lr(5) |  stored=No closed=h-insrec(H3) | t-ins(H3) |  stored=Yes blank=No' then Error('differs from BC: %1', S);
 end;
}
