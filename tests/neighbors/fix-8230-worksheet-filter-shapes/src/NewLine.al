// The blank line after the last record of a Worksheet (probe 8230 rule 2, corpus branch p1219-worksheet-filters, WorksheetListFiltersTests.al
// Cell_Dfnac_drop_Edit and _View, Cell_Lfnac_drop_View; the same on BC 27.5, 28.5 and 29.0). One test per neighbor shape.
page 82340 "NB NL Part"
{
    PageType = ListPart; SourceTable = "NB Log Line"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}
page 82341 "NB NL Db Plain"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}
page 82342 "NB NL Db Part"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } area(FactBoxes) { part(Sub; "NB NL Part") { ApplicationArea = All; } } }
}
page 82343 "NB NL Db Next"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
    var Log: Codeunit "NB Log";
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('H.Next:' + Format(Steps) + '>' + Format(Moved)); exit(Moved); end;
}
page 82344 "NB NL Db List"
{
    PageType = List; SourceTable = "NB Log Line"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}
page 82345 "NB NL List Next"
{
    PageType = List; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('H.Next:' + Format(Steps) + '>' + Format(Moved)); exit(Moved); end;
}
page 82346 "NB NL Temp Next"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('H.Next:' + Format(Steps) + '>' + Format(Moved)); exit(Moved); end;
}
page 82347 "NB NL Land One"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Reset(); Rec.DeleteAll(); Rec.Init(); Rec.Id := 3; Rec.Insert(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('H.Find:' + Which); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('H.Next:' + Format(Steps) + '>' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('H.AGR:' + Format(Rec.Id)); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('H.AGCR:' + Format(Rec.Id)); end;
}
page 82349 "NB NL List Next Get"
{
    PageType = List; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('H.Next:' + Format(Steps) + '>' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('H.AGR:' + Format(Rec.Id)); end;
}
codeunit 82348 "NB NewLine Neighbors"
{
    Subtype = Test;
    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then Error('got [%1] want [%2]', Got, Want);
    end;
    local procedure Seed() var L: Record "NB Log Line"; begin L.Rows(); end;

    // Served: a database Worksheet without a part opened for view has the line (Cell_Dfnac_drop_View).
    [Test] procedure DatabaseWorksheetView_NextPastLast() var P: TestPage "NB NL Db Plain"; begin Seed(); P.OpenView(); P.Last(); Check(Format(P.Next()), 'Yes'); end;
    // Main's answer (no assertion: the plain walk of a host with OnNextRecord and no other record trigger is not measured; Cell_Dfn___drop measures it after a drop).
    [Test] procedure DatabaseWorksheetEdit_OnNextRecord_NextPastLast() var P: TestPage "NB NL Db Next"; begin Seed(); P.OpenEdit(); P.Last(); if P.Next() then; end;
    [Test] procedure DatabaseWorksheetView_OnNextRecord_NextPastLast() var P: TestPage "NB NL Db Next"; begin Seed(); P.OpenView(); P.Last(); if P.Next() then; end;
    // Served: a one-row view that a dropped text landed on: Next goes onto the line without OnNextRecord, First comes back to the row (Cell_Wfnac_drop_unch_r3).
    [Test] procedure LandedOneRow_NextThenFirst() var P: TestPage "NB NL Land One"; Log: Codeunit "NB Log"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Doc, '=Order'); Log.Take(); Check(Format(P.Next()), 'Yes'); Check(Log.Take(), 'H.AGCR:0;'); Check(Format(P.First()), 'Yes'); Check(Log.Take(), 'H.AGR:3;H.Find:=;H.AGR:3;H.AGCR:3;'); end;
    // Main's answer: a database Worksheet with a part keeps its view without a line (no assertion: the shape is not measured).
    [Test] procedure DatabaseWorksheetView_WithPart_NextPastLast() var P: TestPage "NB NL Db Part"; begin Seed(); P.OpenView(); P.Last(); if P.Next() then; end;
    // Main's answer: a List over a database table opened for view has no line (Cell_Lfnac_drop_View).
    [Test] procedure DatabaseListView_NextPastLast() var P: TestPage "NB NL Db List"; begin Seed(); P.OpenView(); P.Last(); Check(Format(P.Next()), 'No'); end;
    // Main's answer: a temporary List opened for edit with OnNextRecord keeps its refusal of Next onto the line.
    [Test] procedure TempListEdit_OnNextRecord_NextPastLast() var P: TestPage "NB NL List Next"; begin P.OpenEdit(); P.Fill.Invoke(); P.Last(); if P.Next() then; end;
    // Main's answer: the temporary Worksheet with OnNextRecord (pinned, QR_TempWsNext_OpenView_NoMove).
    [Test] procedure TempWorksheetEdit_OnNextRecord_NextPastLast() var P: TestPage "NB NL Temp Next"; begin P.OpenEdit(); P.Fill.Invoke(); P.Last(); if P.Next() then; end;
    // Main's answer: a temporary List with OnNextRecord and OnAfterGetRecord, filled by an action, then Last and Next onto the line (the fill walk is not served there: Next onto the line of a List with OnNextRecord is refused where the client rows end).
    [Test] procedure TempListEdit_OnNextRecordAndGetRecord_FillThenNext() var P: TestPage "NB NL List Next Get"; begin P.OpenEdit(); P.Fill.Invoke(); P.Last(); if P.Next() then; end;
    // Main's answer: a database Worksheet opened for view over an empty table has no line (only a view with rows is measured); no assertion.
    [Test] procedure DatabaseWorksheetView_EmptyView_Next() var P: TestPage "NB NL Db Plain"; L: Record "NB Log Line"; begin L.DeleteAll(); P.OpenView(); if P.Next() then; end;
}
