// First on the first row (_First) and Last on the last row (_Last) after the drill-down. Each trace starts at the step: a PR or PC in
// it is a read of the part. The tests that do not run stay last.
codeunit 50164 "NB HP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        W: Codeunit "NB Work";
        L: Codeunit "NB Log";
        F: Codeunit "NB HP Fills";

    local procedure Start(Mode: Text)
    begin
        W.Rows(Mode);
        F.Start(1);
    end;

    local procedure Done(Seen: Text)
    begin
        Error('OBS<%1>', Seen + W.Stored());
    end;

    [Test] procedure Cells_First() var P: TestPage "NB HP Host"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure Cells_Last() var P: TestPage "NB HP Host"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure Closed_First() var P: TestPage "NB HP Closed"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure Closed_Last() var P: TestPage "NB HP Closed"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;

    [Test] procedure Assigned_First() var P: TestPage "NB HP Host"; begin Start('ASSIGN'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure Assigned_Last() var P: TestPage "NB HP Host"; begin Start('ASSIGN'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure ClosedAssigned_First() var P: TestPage "NB HP Closed"; begin Start('ASSIGN'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure ClosedAssigned_Last() var P: TestPage "NB HP Closed"; begin Start('ASSIGN'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;

    [Test] procedure PartReadByTest_First() var P: TestPage "NB HP Host"; begin Start('MODIFY'); P.OpenView(); P.Lines.No.Value(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure BackOnRow_First() var P: TestPage "NB HP Host"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Previous(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure TwoDrillDowns_First() var P: TestPage "NB HP Host"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure NextFoundNone_Last() var P: TestPage "NB HP Host"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value()); end;

    [Test] procedure HostDatabase_First() var P: TestPage "NB HP Database"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure HostDatabase_Last() var P: TestPage "NB HP Database"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value()); end;
    [Test] procedure HostAfterGet_First() var P: TestPage "NB HP After Get"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure HostAfterGet_Last() var P: TestPage "NB HP After Get"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value()); end;
    [Test] procedure ClosedAfterGet_First() var P: TestPage "NB HP Closed After Get"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure ClosedAfterGet_Last() var P: TestPage "NB HP Closed After Get"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value()); end;
    [Test] procedure HostProperty_First() var P: TestPage "NB HP No Delete"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure HostExtended_First() var P: TestPage "NB HP Extended"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure PartControl_First() var P: TestPage "NB HP Part Control"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure HostCallsPart_First() var P: TestPage "NB HP Calls Part"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure HostCallsPart_Last() var P: TestPage "NB HP Calls Part"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value()); end;

    [Test] procedure PartDatabase_First() var P: TestPage "NB HP Over Database"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure PartDatabase_Last() var P: TestPage "NB HP Over Database"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value()); end;
    [Test] procedure PartProperty_First() var P: TestPage "NB HP Over No Insert"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure PartCode_First() var P: TestPage "NB HP Over Counting"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure PartVariable_First() var P: TestPage "NB HP Over Variable"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure PartFlowField_First() var P: TestPage "NB HP Over Counted"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure PartRowsWritten_First() var P: TestPage "NB HP Over Shared"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure PartRowsWritten_Last() var P: TestPage "NB HP Over Shared"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); L.Add('STEP'); P.Last(); Done(P.No.Value()); end;
    [Test] procedure PartLastRow_First() var P: TestPage "NB HP Over Last Row"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;

    [Test] procedure PlainFilled_First() var P: TestPage "NB HP Plain Filled"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure PlainFilled_Last() var P: TestPage "NB HP Plain Filled"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure PlainFilledClosed_First() var P: TestPage "NB HP Plain Filled Closed"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure PlainFilledClosed_Last() var P: TestPage "NB HP Plain Filled Closed"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;

    [Test] procedure PlainFilledRow3_First() var P: TestPage "NB HP Plain Filled"; begin Start('MODIFY'); F.Start(3); P.OpenView(); P.DD.DrillDown(); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure PlainFilledRow3Closed_Last() var P: TestPage "NB HP Plain Filled Closed"; begin Start('MODIFY'); F.Start(3); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure PlainFilledEmpty_First() var P: TestPage "NB HP Plain Filled"; begin Start('MODIFY'); F.Start(0); P.OpenView(); P.DD.DrillDown(); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure PlainFilledEmptyClosed_First() var P: TestPage "NB HP Plain Filled Closed"; begin Start('MODIFY'); F.Start(0); P.OpenView(); P.DD.DrillDown(); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;

    [Test] procedure PartFind_First() var P: TestPage "NB HP Over Find"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); L.Add('STEP'); P.First(); Done(P.No.Value()); end;
    [Test] procedure BothFilled_First() var P: TestPage "NB HP Both Filled"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure BothFilled_Last() var P: TestPage "NB HP Both Filled"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure BothGetFilled_First() var P: TestPage "NB HP Both Get Filled"; begin Start('MODIFY'); P.OpenView(); P.DD.DrillDown(); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure BothGetFilledEmpty_First() var P: TestPage "NB HP Both Get Filled"; begin Start('MODIFY'); F.Start(0); P.OpenView(); P.DD.DrillDown(); P.First(); Done(P.No.Value() + P.Lines.No.Value()); end;
    [Test] procedure BothGetFilled_Last() var P: TestPage "NB HP Both Get Filled"; begin Start('MODIFY'); P.OpenView(); P.Next(); P.Next(); P.DD.DrillDown(); P.Last(); Done(P.No.Value() + P.Lines.No.Value()); end;
}
