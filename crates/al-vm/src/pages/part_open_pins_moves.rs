//! The objects of the cells of corpus PR 2926 (pages/parts/PartRefreshWaitsThenMoves.al, codeunit 77693 "PAG RFW Moves Tests",
//! over tests/al-language-xapp-a/PartRefreshWaitsXaObjects.al; merged, not yet in the pin; al-runner issue 12767), line for line
//! as `pinned_body.rs` renders them: the `Plain_*` cells' host "XA RFW Host", its part "XA RFW Lines", the part's table and the
//! procedures they call. Name slots as in `part_open_pins.rs`, which reads them.

/// Page 77492 "XA RFW Host".
pub(super) const HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "group Options in - {}",
    "field PeriodLen in Options = var PeriodLen: Integer {applicationarea=All}",
    "  trigger onvalidate: begin CurrPage.Lines.SetLength('V', PeriodLen); end",
    "field Again in Options = var Again: Boolean {applicationarea=All}",
    "  trigger onvalidate: begin CurrPage.Lines.AskUpdate('V'); end",
    "part Lines in - page «P» {applicationarea=All}",
    "action AskUpdateAction in - {applicationarea=All}",
    "  trigger onaction: begin CurrPage.Lines.AskUpdate('C'); end",
    "action RefillAction in - {applicationarea=All}",
    "  trigger onaction: begin CurrPage.Lines.SetLength('C', 2); end",
    "area Processing: AskUpdateAction, RefillAction",
    "trigger onaftergetrecord: begin CurrPage.Lines.SetLength('G', PeriodLen); end",
];

/// Page 77490 "XA RFW Lines".
pub(super) const PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "LinksAllowed = false",
    "SaveValues = true",
    "repeater Rows in - {showcaption=false}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "field Capacity in Rows = Capacity {applicationarea=All}",
    "field Allocated in Rows = Allocated {applicationarea=All}",
    "trigger onopenpage: begin Walker.Add('O'); end",
    "trigger onfindrecord: begin exit(Walker.Find(Rec, Pos, Length, Which)); end",
    "trigger onnextrecord: begin exit(Walker.Next(Rec, Pos, Length, Steps)); end",
    "trigger onaftergetrecord: begin Pos := Rec.\"Day No.\"; Walker.Add(('R' + Format(Rec.\"Day No.\"))); end",
];

/// Table 77490 "XA RFW Day".
pub(super) const ROW_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Day No.\": Integer",
    "field 2 \"Capacity\": Integer",
    "field 3 \"Allocated\": Integer",
    "key \"Day No.\" {Clustered=true}",
];

/// The procedures the two pages call, at any depth: the part's SetLength and AskUpdate, and codeunit 77490 "XA RFW Walker".
pub(super) const CALLEES: &[&str] = &[
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«W»\".Next: var Target: Integer; Result: Integer; begin if (Row.\"Day No.\" <> Pos) then begin Pos := Row.\"Day No.\"; end; Target := (Pos + (Steps * Len(Length))); if (Target < 1) then begin Target := 1; end; if (Target > StartOf(LastDayNo, Length)) then begin Target := StartOf(LastDayNo, Length); end; Result := ((Target - Pos) div Len(Length)); if (Result <> 0) then begin Pos := Target; Fill(Row, Pos); end; Add(((((('N(' + Format(Steps)) + ')=') + Format(Result)) + ':') + Format(Pos))); exit(Result); end",
    "\"«W»\".Fill: begin if (not Row.Get(No)) then begin Row.Init(); Row.\"Day No.\" := No; Row.\"Capacity\" := (No * 10); Row.\"Allocated\" := (No * 3); Row.Insert(); end; end",
    "\"«W»\".Len: begin if (Length < 1) then begin exit(1); end; exit(Length); end",
    "\"«W»\".StartOf: begin exit((No - ((No - 1) mod Len(Length)))); end",
    "\"«W»\".Find: var i: Integer; No: Integer; Found: Boolean; YesNo: Text; begin if (Pos = 0) then begin Pos := StartDayNo; end; No := Pos; for i := 1 to StrLen(Which) do begin if (not Found) then begin case Which[i] of '=': begin Found := IsStart(No, Length); end; '>': begin if ((StartOf(No, Length) + Len(Length)) <= StartOf(LastDayNo, Length)) then begin No := (StartOf(No, Length) + Len(Length)); Found := true; end; end; '<': begin if (IsStart(No, Length) and (No > 1)) then begin No := (No - Len(Length)); Found := true; end else begin if ((not IsStart(No, Length)) and (StartOf(No, Length) >= 1)) then begin No := StartOf(No, Length); Found := true; end; end; end; '-': begin No := 1; Found := true; end; '+': begin No := StartOf(LastDayNo, Length); Found := true; end; end; end; end; YesNo := 'N'; if Found then begin Pos := No; Fill(Row, Pos); YesNo := 'Y'; end; Add(((((('F(' + Which) + ')=') + YesNo) + ':') + Format(Pos))); exit(Found); end",
    "\"«W»\".IsStart: begin exit((((No >= 1) and (No <= LastDayNo)) and (((No - 1) mod Len(Length)) = 0))); end",
    "\"«P»\".SetLength: begin Walker.Add(((((('U(' + Who) + '/') + Format(NewLength)) + '):') + Format(Pos))); Rec.DeleteAll(); Length := NewLength; CurrPage.Update(false); end",
    "\"«P»\".AskUpdate: begin Walker.Add(((('A(' + Who) + '):') + Format(Pos))); CurrPage.Update(false); end",
];
