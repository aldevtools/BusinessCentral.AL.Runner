codeunit 72090 "G8 Order Tests"
{
    Subtype = Test;
    [Test] procedure ThreeApps_OneEach_ByAppId()
    var R: Record "G8 Row"; Log: Codeunit "G8 Log"; Rep: Report "G8 Report 1"; Got: Text;
    begin
        R.DeleteAll(); R.Id := 1; R.Insert();
        Log.Clear();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'E1;B1;D1;base;' then
            Error('order: %1', Got);
    end;
    [Test] procedure TwoApps_NamesAgainstIds_ByAppId()
    var R: Record "G8 Row"; Log: Codeunit "G8 Log"; Rep: Report "G8 Report 2"; Got: Text;
    begin
        R.DeleteAll(); R.Id := 1; R.Insert();
        Log.Clear();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'B2;D2;base;' then
            Error('order: %1', Got);
    end;
    [Test] procedure TwoApps_SeveralInOne_NamesAgainstIds()
    var R: Record "G8 Row"; Log: Codeunit "G8 Log"; Rep: Report "G8 Report 3"; Got: Text;
    begin
        R.DeleteAll(); R.Id := 1; R.Insert();
        Log.Clear();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'B3a;B3b;D3;base;' then
            Error('order: %1', Got);
    end;
    [Test] procedure TwoApps_SeveralInOne_NamesAgree()
    var R: Record "G8 Row"; Log: Codeunit "G8 Log"; Rep: Report "G8 Report 4"; Got: Text;
    begin
        R.DeleteAll(); R.Id := 1; R.Insert();
        Log.Clear();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'E4a;E4b;F4;base;' then
            Error('order: %1', Got);
    end;
}
