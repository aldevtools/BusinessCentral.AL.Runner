// Every move that can answer No on a held row of a Card with a part, after a drill-down that changes the part's rows. No cell
// measures such a drill-down (issue 13025), so each move reads the part where main reads it. "Own" parts are filled by the
// drill-down, "Db" parts have their row written by it, "Get" parts are filled by the host's OnAfterGetRecord.
page 50170 "NB HM Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    var H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    procedure Show(Value: Text[30])
    begin
        Rec.ModifyAll(Status, Value);
        Rec.FindFirst();
    end;
}

page 50171 "NB HM Own"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); CurrPage.Lines.Page.Show('drill'); end; } part(Lines; "NB HM Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50172 "NB HM Own Closed"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    ModifyAllowed = false;
    InsertAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); CurrPage.Lines.Page.Show('drill'); end; } part(Lines; "NB HM Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50173 "NB HM Db"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); WriteRow(); end; } part(Lines; "NB HP Database Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    local procedure WriteRow() var R: Record "NB Row"; begin R.Get(1); R.Status := 'drill'; R.Modify(); end;
}

page 50174 "NB HM Db Closed"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    ModifyAllowed = false;
    InsertAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); WriteRow(); end; } part(Lines; "NB HP Database Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    local procedure WriteRow() var R: Record "NB Row"; begin R.Get(1); R.Status := 'drill'; R.Modify(); end;
}

page 50175 "NB HM Get"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HM Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() begin CurrPage.Lines.Page.Show(Rec.Status); end;
}

page 50176 "NB HM Get Closed"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    ModifyAllowed = false;
    InsertAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HM Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() begin CurrPage.Lines.Page.Show(Rec.Status); end;
}

codeunit 50177 "NB HM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        W: Codeunit "NB Work";
        L: Codeunit "NB Log";

    local procedure Start()
    begin
        W.Rows('MODIFY');
    end;

    local procedure Step(Answer: Boolean)
    begin
        L.Add(Format(Answer));
    end;

    local procedure Done(Seen: Text)
    begin
        Error('OBS<%1>', Seen + W.Stored());
    end;

    local procedure Missing(var Row: Record "NB Row")
    begin
        Row."No." := 9;
    end;

    [Test] procedure Own_LastLast() var P: TestPage "NB HM Own"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Last()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Own_NextEnd() var P: TestPage "NB HM Own"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Next()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Own_PreviousEnd() var P: TestPage "NB HM Own"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Previous()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Own_FirstFirst() var P: TestPage "NB HM Own"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.First()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Own_KeyMissing() var P: TestPage "NB HM Own"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.GoToKey(9)); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Own_RecordMissing() var P: TestPage "NB HM Own"; Row: Record "NB Row"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Missing(Row); Step(P.GoToRecord(Row)); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;

    [Test] procedure OwnClosed_LastLast() var P: TestPage "NB HM Own Closed"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Last()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure OwnClosed_NextEnd() var P: TestPage "NB HM Own Closed"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Next()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure OwnClosed_PreviousEnd() var P: TestPage "NB HM Own Closed"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Previous()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure OwnClosed_FirstFirst() var P: TestPage "NB HM Own Closed"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.First()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure OwnClosed_KeyMissing() var P: TestPage "NB HM Own Closed"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.GoToKey(9)); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure OwnClosed_RecordMissing() var P: TestPage "NB HM Own Closed"; Row: Record "NB Row"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Missing(Row); Step(P.GoToRecord(Row)); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;

    [Test] procedure Db_LastLast() var P: TestPage "NB HM Db"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Last()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Db_NextEnd() var P: TestPage "NB HM Db"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Next()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Db_PreviousEnd() var P: TestPage "NB HM Db"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Previous()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Db_FirstFirst() var P: TestPage "NB HM Db"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.First()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Db_KeyMissing() var P: TestPage "NB HM Db"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.GoToKey(9)); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Db_RecordMissing() var P: TestPage "NB HM Db"; Row: Record "NB Row"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Missing(Row); Step(P.GoToRecord(Row)); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;

    [Test] procedure DbClosed_LastLast() var P: TestPage "NB HM Db Closed"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Last()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure DbClosed_NextEnd() var P: TestPage "NB HM Db Closed"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Next()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure DbClosed_PreviousEnd() var P: TestPage "NB HM Db Closed"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Previous()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure DbClosed_FirstFirst() var P: TestPage "NB HM Db Closed"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.First()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure DbClosed_KeyMissing() var P: TestPage "NB HM Db Closed"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.GoToKey(9)); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure DbClosed_RecordMissing() var P: TestPage "NB HM Db Closed"; Row: Record "NB Row"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Missing(Row); Step(P.GoToRecord(Row)); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;

    [Test] procedure Get_LastLast() var P: TestPage "NB HM Get"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Last()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Get_NextEnd() var P: TestPage "NB HM Get"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Next()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure Get_PreviousEnd() var P: TestPage "NB HM Get"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Previous()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure GetClosed_LastLast() var P: TestPage "NB HM Get Closed"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Last()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure GetClosed_NextEnd() var P: TestPage "NB HM Get Closed"; begin Start(); P.OpenView(); P.Last(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Next()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
    [Test] procedure GetClosed_PreviousEnd() var P: TestPage "NB HM Get Closed"; begin Start(); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); Step(P.Previous()); Done(P.No.Value() + P.Lines.No.Value() + P.Lines.Status.Value()); end;
}
