// The log a host with record-read triggers writes right after a dropped '=' text on a Worksheet (probe 8230 cell L, WorksheetLandingTriggers.al
// Cell_*_drop `log2`, on BC 27.5, 28.5 and 29.0): one host per trigger set, only the log after the drop is compared. Six rows, the cursor on row 3 when the text is set (GoToKey), the field an Enum with a control.
table 82326 "NB Log Line"
{
    fields { field(1; Id; Integer) { } field(2; IsHist; Boolean) { } field(3; Doc; Enum "NB Doc") { } }
    keys { key(PK; Id) { Clustered = true; } }
    procedure Rows()
    var I: Integer;
    begin
        Rec.Reset(); Rec.DeleteAll();
        for I := 1 to 6 do begin Rec.Init(); Rec.Id := I; Rec.IsHist := I > 3; Rec.Doc := "NB Doc".FromInteger(I mod 3); Rec.Insert(); end;
    end;
}
codeunit 82327 "NB Log"
{
    SingleInstance = true;
    var Text: Text;
    procedure Add(Entry: Text) begin Text += Entry + ';'; end;
    procedure Take(): Text var Result: Text; begin Result := Text; Text := ''; exit(Result); end;
}
page 82328 "NB Log Host Wf___"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('H.Find:' + Which); exit(Rec.Find(Which)); end;
}
page 82329 "NB Log Host Wf__c"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('H.Find:' + Which); exit(Rec.Find(Which)); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('H.AGCR:' + Format(Rec.Id)); end;
}
page 82330 "NB Log Host Wfn_c"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('H.Find:' + Which); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('H.Next:' + Format(Steps) + '>' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('H.AGCR:' + Format(Rec.Id)); end;
}
page 82331 "NB Log Host W__a_"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnAfterGetRecord() begin Log.Add('H.AGR:' + Format(Rec.Id)); end;
}
page 82332 "NB Log Host W___c"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var Log: Codeunit "NB Log";
    trigger OnAfterGetCurrRecord() begin Log.Add('H.AGCR:' + Format(Rec.Id)); end;
}
page 82333 "NB Log Host Code Filter"
{
    PageType = Worksheet; SourceTable = "NB Log Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); Rec.SetFilter(Doc, '<>%1', "NB Doc"::Quote); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
codeunit 82334 "NB Log Neighbors"
{
    Subtype = Test;
    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then Error('got [%1] want [%2]', Got, Want);
    end;

    // The log after the drop, one host per trigger set.
    [Test] procedure LogAfterTheDrop_WfUUU() var P: TestPage "NB Log Host Wf___"; Log: Codeunit "NB Log"; begin P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3); Log.Take(); P.Filter.SetFilter(Doc, '=Order'); Check(Log.Take(), 'H.Find:-;'); end;
    [Test] procedure LogAfterTheDrop_WfUUc() var P: TestPage "NB Log Host Wf__c"; Log: Codeunit "NB Log"; begin P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3); Log.Take(); P.Filter.SetFilter(Doc, '=Order'); Check(Log.Take(), 'H.Find:-;H.Find:=;H.AGCR:1;'); end;
    [Test] procedure LogAfterTheDrop_WfnUc() var P: TestPage "NB Log Host Wfn_c"; Log: Codeunit "NB Log"; begin P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3); Log.Take(); P.Filter.SetFilter(Doc, '=Order'); Check(Log.Take(), 'H.Find:-;H.Next:1>1;H.Next:1>1;H.Next:1>1;H.Next:1>1;H.Next:1>1;H.Next:1>0;H.Find:=;H.AGCR:1;'); end;
    [Test] procedure LogAfterTheDrop_WUUUc() var P: TestPage "NB Log Host W___c"; Log: Codeunit "NB Log"; begin P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3); Log.Take(); P.Filter.SetFilter(Doc, '=Order'); Check(Log.Take(), 'H.AGCR:1;'); end;

    // A drop keeps an earlier filter on the field: one the test typed, and one the page code wrote.
    [Test] procedure DropKeepsAnEarlierFilterTheTestTyped() var P: TestPage "NB Log Host Wf___"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Doc, '<>Quote'); P.Filter.SetFilter(Doc, '=Order'); Check(P.Filter.GetFilter(Doc), '<>0'); end;
    [Test] procedure DropKeepsAnEarlierFilterThePageCodeWrote() var P: TestPage "NB Log Host Code Filter"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Doc, '=Order'); Check(P.Filter.GetFilter(Doc), '<>Quote'); end;
}
