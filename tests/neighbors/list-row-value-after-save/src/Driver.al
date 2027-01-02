// Steps: N Next, P Previous, F First, L Last, V SetValue on Value, R SetValue on Name, S SetValue of the value shown, A action, D test code changes row B, K GoToRecord(C), B GoToRecord(B).
codeunit 70600 "LRV Driver" { var L: Codeunit "LRV Log";
procedure DPlain(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Plain"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DWork(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Work"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DPlus(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Plus"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DFind(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Find"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DFindNext(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV FindNext"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DModTrue(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV ModTrue"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DModFalse(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV ModFalse"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DModOwn(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV ModOwn"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DSort2(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Sort2"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DDesc(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Desc"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DUpd(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Upd"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DUpdT(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV UpdT"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DSave(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Save"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DVal(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Val"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DDelayed(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Delayed"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DNoIns(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV NoIns"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DAgrFlow(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV AgrFlow"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DAgrExit(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV AgrExit"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DNoAgr(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV NoAgr"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DCurr(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Curr"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DFiltName(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV FiltName"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DFindFilt(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV FindFilt"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DFindNextFilt(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV FindNextFilt"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DFindFiltAgr(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV FindFiltAgr"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DAgrRec(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV AgrRec"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DAgrValue(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV AgrValue"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DAgrRecFind(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV AgrRecFind"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DExt(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Ext"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
procedure DTemp(Rows: Integer; Seq: Text; Mode: Integer; Expected: Text) var R: Record "LRV Row"; P: TestPage "LRV Temp"; T: Text; Ok: Boolean; I: Integer; C: Integer; begin
 R.DeleteAll(); for I := 1 to Rows do begin R.Init(); if I <= 3 then R.Name := CopyStr('ABC', I, 1) else R.Name := 'C' + Format(100 + I); R.Insert(); end; L.SetMode(Mode); L.Take(); P.OpenEdit(); T := '';
 for I := 1 to StrLen(Seq) do begin
  case Seq[I] of 'N': Ok := P.Next(); 'P': Ok := P.Previous(); 'F': Ok := P.First(); 'L': Ok := P.Last();
   'V': begin C += 1; P.Value.SetValue('V' + Format(C)); end; 'R': P.Name.SetValue(P.Name.Value + 'Z'); 'S': P.Value.SetValue(P.Value.Value); 'W': P.New(); 'A': P.Nop.Invoke();
   'D': if R.Get('B') then begin R.Note := 'd'; R.Modify(); end; 'K': begin R.Get('C'); Ok := P.GoToRecord(R); end; 'B': begin R.Get('B'); Ok := P.GoToRecord(R); end; end;
  T += StrSubstNo(' %1%2=', CopyStr(Seq, I, 1), Ok) + P.Name.Value + '/' + P.Value.Value + '/' + P.Note.Value + '/' + P.Xp.Value + '/' + P.Cnt.Value;  end;
 L.SetMode(0); R.Reset(); R.FindSet(); repeat if R.Value + R.Note <> '' then T += '|' + R.Name + R.Value + R.Note; until R.Next() = 0; if T <> Expected then Error('expected %1, shown %2', Expected, T); end;
}
