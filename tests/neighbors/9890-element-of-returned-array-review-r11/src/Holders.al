interface "X IHold" { procedure Seed(); procedure Boxes(): array[3] of Codeunit "X Box"; }
codeunit 50302 "X Box" { var V: Text; procedure SetVal(T: Text) begin V := T; end; procedure GetVal(): Text begin exit(V); end; }
codeunit 50303 "X Hold" implements "X IHold" {
    var B: array[3] of Codeunit "X Box"; M: array[2, 3] of Codeunit "X Box"; Nxt: Codeunit "X Hold";
    procedure Tie(H: Codeunit "X Hold") begin Nxt := H; end;
    procedure Seed() begin B[2].SetVal('b'); M[1, 2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
    procedure Row(): array[3] of Codeunit "X Box" begin exit(Echo(M[1])); end;
    local procedure Echo(var A: array[3] of Codeunit "X Box"): array[3] of Codeunit "X Box" begin exit(A); end;
}
codeunit 50304 "X Rec Hold" { var R: Record "X Rec"; procedure Boxes(): array[3] of Codeunit "X Box" begin R.Seed(); exit(R.Boxes()); end; }
table 50300 "X Rec" {
    fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } }
    var B: array[3] of Codeunit "X Box";
    procedure Seed() begin B[2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
}
tableextension 50300 "X Ext" extends "X Rec" {
    var E: array[3] of Codeunit "X Box";
    procedure SeedE() begin E[2].SetVal('b'); end;
    procedure BoxesE(): array[3] of Codeunit "X Box" begin exit(E); end;
}
page 50300 "X Page" {
    var B: array[3] of Codeunit "X Box"; N: array[3] of Integer;
    procedure Seed() begin B[2].SetVal('b'); N[2] := 7; end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
    procedure Ints(): array[3] of Integer begin exit(N); end;
}
report 50300 "X Report" {
    ProcessingOnly = true;
    var B: array[3] of Codeunit "X Box"; N: array[3] of Integer;
    procedure Seed() begin B[2].SetVal('b'); N[2] := 7; end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
    procedure Ints(): array[3] of Integer begin exit(N); end;
}
page 50301 "X Page Two" {
    var B: array[3] of Codeunit "X Box"; H: Codeunit "X Hold"; S: Codeunit "X Single";
    procedure Seed() begin B[2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
    procedure GetHold(): Codeunit "X Hold" begin H.Seed(); exit(H); end;
    procedure UseSingle() begin S.Seed(); end;
}
pageextension 50300 "X Page Ext" extends "X Page Two" {
    var E: array[3] of Codeunit "X Box";
    procedure SeedE() begin E[2].SetVal('b'); end;
    procedure BoxesE(): array[3] of Codeunit "X Box" begin exit(E); end;
}
codeunit 50305 "X Single" {
    SingleInstance = true;
    var B: array[3] of Codeunit "X Box";
    procedure Seed() begin B[2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
}
report 50301 "X Req Report" {
    ProcessingOnly = true;
    requestpage { layout { area(Content) { field(N; N) { ApplicationArea = All; } } } }
    var N: Integer; B: array[3] of Codeunit "X Box";
    procedure Seed() begin B[2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
}
codeunit 50301 Prov {
    var GR: Record "X Rec"; GP: Page "X Page Two"; GRep: Report "X Report";
    procedure OfPageTwo(): array[3] of Codeunit "X Box" var P: Page "X Page Two"; begin P.Seed(); exit(P.Boxes()); end;
    procedure OfPageExtension(): array[3] of Codeunit "X Box" var P: Page "X Page Two"; begin P.SeedE(); exit(P.BoxesE()); end;
    procedure OfPageHold(): array[3] of Codeunit "X Box" var P: Page "X Page Two"; H: Codeunit "X Hold"; begin H := P.GetHold(); exit(H.Boxes()); end;
    procedure OfGlobalPage(): array[3] of Codeunit "X Box" begin GP.Seed(); exit(GP.Boxes()); end;
    procedure OfGlobalReport(): array[3] of Codeunit "X Box" begin GRep.Seed(); exit(GRep.Boxes()); end;
    procedure OfRequested(): array[3] of Codeunit "X Box" var R: Report "X Req Report"; begin R.Seed(); R.RunRequestPage(); exit(R.Boxes()); end;
    procedure OfSingle(): array[3] of Codeunit "X Box" var S: Codeunit "X Single"; begin GP.UseSingle(); exit(S.Boxes()); end;
    procedure OfGlobalExtension(): array[3] of Codeunit "X Box" begin GR.SeedE(); exit(GR.BoxesE()); end;
    procedure OfRecord(): array[3] of Codeunit "X Box" var R: Record "X Rec"; begin R.Seed(); exit(R.Boxes()); end;
    procedure OfTemporary(): array[3] of Codeunit "X Box" var R: Record "X Rec" temporary; begin R.Seed(); exit(R.Boxes()); end;
    procedure OfRecords(): array[3] of Codeunit "X Box" var R: array[2] of Record "X Rec"; begin R[1].Seed(); exit(R[1].Boxes()); end;
    procedure OfExtension(): array[3] of Codeunit "X Box" var R: Record "X Rec"; begin R.SeedE(); exit(R.BoxesE()); end;
    procedure OfPage(): array[3] of Codeunit "X Box" var P: Page "X Page"; begin P.Seed(); exit(P.Boxes()); end;
    procedure OfReport(): array[3] of Codeunit "X Box" var P: Report "X Report"; begin P.Seed(); exit(P.Boxes()); end;
    procedure IntsOfPage(): array[3] of Integer var P: Page "X Page"; begin P.Seed(); exit(P.Ints()); end;
    procedure IntsOfReport(): array[3] of Integer var P: Report "X Report"; begin P.Seed(); exit(P.Ints()); end;
    procedure OfNested(): array[3] of Codeunit "X Box" var H: Codeunit "X Rec Hold"; begin exit(H.Boxes()); end;
    procedure OfInterface(): array[3] of Codeunit "X Box" var I: Interface "X IHold"; begin I := Make(); exit(I.Boxes()); end;
    procedure OfVariant(): array[3] of Codeunit "X Box" var H: Codeunit "X Hold"; V: Variant; begin H.Seed(); V := H; exit(H.Boxes()); end;
    procedure OfCodeunits(): array[3] of Codeunit "X Box" var H: array[2] of Codeunit "X Hold"; begin H[1].Seed(); exit(H[1].Boxes()); end;
    procedure OfCall(): array[3] of Codeunit "X Box" begin exit(Make().Boxes()); end;
    procedure OfRow(): array[3] of Codeunit "X Box" var H: array[2] of Codeunit "X Hold"; begin H[1].Seed(); exit(H[1].Row()); end;
    procedure Forwarded(): array[3] of Codeunit "X Box" begin exit(OfRecord()); end;
    procedure OfCodeunit(): array[3] of Codeunit "X Box" var H: Codeunit "X Hold"; begin H.Seed(); exit(H.Boxes()); end;
    procedure OfVarRecord(var R: Record "X Rec"): array[3] of Codeunit "X Box" begin R.Seed(); exit(R.Boxes()); end;
    procedure OfByValue(R: Record "X Rec"): array[3] of Codeunit "X Box" begin R.Seed(); exit(R.Boxes()); end;
    procedure OfGlobal(): array[3] of Codeunit "X Box" begin GR.Seed(); exit(GR.Boxes()); end;
    procedure Ring1(): Text begin exit(Ringed1()[2].GetVal()); end;
    procedure Ring2(): Text begin exit(Ringed2()[2].GetVal()); end;
    procedure Ring3(): Text begin exit(Ringed3()[2].GetVal()); end;
    local procedure Ringed1(): array[3] of Codeunit "X Box" var H: Codeunit "X Hold";
    begin H.Seed(); H.Tie(H); exit(H.Boxes()); end;
    local procedure Ringed2(): array[3] of Codeunit "X Box" var H, I: Codeunit "X Hold";
    begin H.Seed(); H.Tie(I); I.Tie(H); exit(H.Boxes()); end;
    local procedure Ringed3(): array[3] of Codeunit "X Box" var H, I, J: Codeunit "X Hold";
    begin H.Seed(); H.Tie(I); I.Tie(J); J.Tie(H); exit(H.Boxes()); end;
    local procedure Make(): Codeunit "X Hold" var H: Codeunit "X Hold"; begin H.Seed(); exit(H); end;
    local procedure Echo(var A: array[3] of Codeunit "X Box"): array[3] of Codeunit "X Box" begin exit(A); end;

    procedure ReadVar(): Text var R: Record "X Rec"; begin exit(OfVarRecord(R)[2].GetVal()); end;
    procedure ReadDirect(): Text var R: Record "X Rec"; begin R.Seed(); exit(R.Boxes()[2].GetVal()); end;
    procedure ReadNamed() A: array[3] of Codeunit "X Box" begin A[2].SetVal('b'); exit(Echo(A)); end;
    procedure Read_OfRecords(): Text begin exit(OfRecords()[2].GetVal()); end;
    procedure Copy_OfRecords(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfRecords(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfInterface(): Text begin exit(OfInterface()[2].GetVal()); end;
    procedure Copy_OfInterface(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfInterface(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfVariant(): Text begin exit(OfVariant()[2].GetVal()); end;
    procedure Copy_OfVariant(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfVariant(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfCodeunits(): Text begin exit(OfCodeunits()[2].GetVal()); end;
    procedure Copy_OfCodeunits(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfCodeunits(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfCall(): Text begin exit(OfCall()[2].GetVal()); end;
    procedure Copy_OfCall(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfCall(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfRow(): Text begin exit(OfRow()[2].GetVal()); end;
    procedure Copy_OfRow(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfRow(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfRecord(): Text begin exit(OfRecord()[2].GetVal()); end;
    procedure Copy_OfRecord(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfRecord(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfPage(): Text begin exit(OfPage()[2].GetVal()); end;
    procedure Copy_OfPage(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfPage(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfReport(): Text begin exit(OfReport()[2].GetVal()); end;
    procedure Copy_OfReport(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfReport(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfGlobal(): Text begin exit(OfGlobal()[2].GetVal()); end;
    procedure Copy_OfGlobal(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfGlobal(), 1); exit(L[2].GetVal()); end;
    procedure Read_OfCodeunit(): Text begin exit(OfCodeunit()[2].GetVal()); end;
    procedure Copy_OfCodeunit(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfCodeunit(), 1); exit(L[2].GetVal()); end;
    procedure Read_IntsOfPage(): Text begin exit(Format(IntsOfPage()[2])); end;
    procedure Read_IntsOfReport(): Text begin exit(Format(IntsOfReport()[2])); end;
    procedure Read_OfPageTwo(): Text begin exit(OfPageTwo()[2].GetVal()); end;
    procedure Read_OfPageExtension(): Text begin exit(OfPageExtension()[2].GetVal()); end;
    procedure Read_OfPageHold(): Text begin exit(OfPageHold()[2].GetVal()); end;
    procedure Read_OfGlobalPage(): Text begin exit(OfGlobalPage()[2].GetVal()); end;
    procedure Read_OfGlobalReport(): Text begin exit(OfGlobalReport()[2].GetVal()); end;
    procedure Read_OfRequested(): Text begin exit(OfRequested()[2].GetVal()); end;
    procedure Read_OfSingle(): Text begin exit(OfSingle()[2].GetVal()); end;
    procedure Read_OfGlobalExtension(): Text begin exit(OfGlobalExtension()[2].GetVal()); end;
    procedure Copy_OfGlobalExtension(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, OfGlobalExtension(), 1); exit(L[2].GetVal()); end;
}
