// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-provider-property
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); self-contained tables, log, part pages, host pages and page extensions 65465..65490
// A Provider part that shows no row, and the first part call on a new host, per area of the parts.
// BC versions: 27, 28, 29

// local object: the tables, part pages and host pages are the fixtures under test (their areas, Provider and page extensions).
// singleinstance-shared-on-purpose: "OBJ PLP Log" is read by the pages of this file; every test calls Seed, which resets it.
table 65465 "OBJ PLP Head" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } }
    trigger OnInsert() var L: Codeunit "OBJ PLP Log"; begin L.Add('t-ins(' + "No." + ')'); end; }

table 65466 "OBJ PLP Line" { fields { field(1; "Doc No."; Code[10]) { } field(2; "Line No."; Integer) { } field(3; "Line Code"; Code[10]) { } } keys { key(PK; "Doc No.", "Line No.") { } } }

table 65467 "OBJ PLP Detail" { fields { field(1; "Entry No."; Integer) { } field(2; "Line Ref"; Integer) { } field(3; "Code Ref"; Code[10]) { } field(4; Kind; Option) { OptionMembers = A,B,C; } field(5; Info; Text[30]) { } } keys { key(PK; "Entry No.") { } } }

codeunit 65468 "OBJ PLP Log" { SingleInstance = true; var E: Text;
 procedure Reset() begin E := ''; end; procedure Add(V: Text) begin E += V + ' | '; end; procedure Dump(): Text var R: Text; begin R := E; E := ''; exit(R); end; }

page 65469 "OBJ PLP LinesRO" { PageType = ListPart; SourceTable = "OBJ PLP Line"; Editable = false;
    layout { area(Content) { repeater(R) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
    trigger OnNewRecord(B: Boolean) var L: Codeunit "OBJ PLP Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 65470 "OBJ PLP LinesRW" { PageType = ListPart; SourceTable = "OBJ PLP Line"; 
    layout { area(Content) { repeater(R) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
    trigger OnNewRecord(B: Boolean) var L: Codeunit "OBJ PLP Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 65471 "OBJ PLP DetRO" { PageType = ListPart; SourceTable = "OBJ PLP Detail"; Editable = false;
    layout { area(Content) { repeater(R) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
    trigger OnNewRecord(B: Boolean) var L: Codeunit "OBJ PLP Log"; begin L.Add('dnew(' + Format(Rec."Line Ref") + ';' + Rec."Code Ref" + ';' + Format(Rec.Kind) + ';' + Rec.GetFilters() + ')'); end; }

page 65472 "OBJ PLP DetRW" { PageType = ListPart; SourceTable = "OBJ PLP Detail"; 
    layout { area(Content) { repeater(R) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
    trigger OnNewRecord(B: Boolean) var L: Codeunit "OBJ PLP Log"; begin L.Add('dnew(' + Format(Rec."Line Ref") + ';' + Rec."Code Ref" + ';' + Format(Rec.Kind) + ';' + Rec.GetFilters() + ')'); end; }

page 65473 "OBJ PLP Host Base" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
  area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
   part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); }  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65474 "OBJ PLP Host Edit" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
  area(FactBoxes) { part(Lines; "OBJ PLP LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
   part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); }  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65475 "OBJ PLP Host Comp" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
  area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
   part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."), "Code Ref" = field("Line Code"); }  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65476 "OBJ PLP Host Const" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
  area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
   part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."), Kind = const(A); }  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65477 "OBJ PLP Host Filt" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
  area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
   part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."), Kind = filter(A|B); }  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65478 "OBJ PLP Host Code" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
  area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
   part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Code Ref" = field("Line Code"); }  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65479 "OBJ PLP Host DetRW" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
  area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
   part(Detail; "OBJ PLP DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); }  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65480 "OBJ PLP Host ContentBase" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65481 "OBJ PLP Host ExtContent" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

pageextension 65481 "OBJ PLP Host ExtContent X" extends "OBJ PLP Host ExtContent" { layout { addlast(Content) { part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 65482 "OBJ PLP Host BothExt" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  }  }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

pageextension 65482 "OBJ PLP Host BothExt X" extends "OBJ PLP Host BothExt" { layout { addlast(Content) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 65483 "OBJ PLP Host Mixed" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

pageextension 65483 "OBJ PLP Host Mixed X" extends "OBJ PLP Host Mixed" { layout { addlast(Content) { part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 65484 "OBJ PLP Host ExtFB" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

pageextension 65484 "OBJ PLP Host ExtFB X" extends "OBJ PLP Host ExtFB" { layout { addlast(FactBoxes) { part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 65485 "OBJ PLP Host BothExtFB" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

pageextension 65485 "OBJ PLP Host BothExtFB X" extends "OBJ PLP Host BothExtFB" { layout { addlast(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "OBJ PLP DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 65486 "OBJ PLP Host OneCard" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65487 "OBJ PLP Host OneDoc" { PageType = Document; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65488 "OBJ PLP Host ExtOne" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

pageextension 65488 "OBJ PLP Host ExtOne X" extends "OBJ PLP Host ExtOne" { layout { addlast(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } } }

page 65489 "OBJ PLP Host FBRW" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "OBJ PLP DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 65490 "OBJ PLP Host ContentRW" { PageType = Card; SourceTable = "OBJ PLP Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "OBJ PLP LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "OBJ PLP DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
    trigger OnAfterGetCurrRecord() var L: Codeunit "OBJ PLP Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
    trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "OBJ PLP Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
