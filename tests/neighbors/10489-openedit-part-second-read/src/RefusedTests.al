// Review of runner PR 10509, third pass, round 4, HIGH 2: the part's Last after a host read that asks no Update. BC reads
// day 30, then day 49 and on to day 60 and past it, and Close reads nothing (probe PR 2158
// OpenEdit_HostNext_AsksNoUpdate_ThenPartLast_ThenClose `1|60|R30;R49;N(1)=1:50;...;N(1)=0:60;`, the same on each supported
// major). The runner refuses it as main does: Last on a list whose open read stepped back (al-vm held_above.rs), as on
// every cell. Its own codeunit, so that the refusal flags no test of "NB10489 Tests".
codeunit 51482 "NB10489 Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure OpenEdit_TwoHostRows_NoAskThenPartLast()
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Walker";
        Once: Codeunit "NB10489 Once";
        Host: TestPage "NB10489 List Host";
        Day: Integer;
        Want: Text;
        Got: Text;
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Walker.SetAsk(1, false, false);
        Walker.Take();
        Once.Reset();
        Host.OpenEdit();
        Walker.Take();
        Walker.SetAsk(0, false, false);
        Host.Next();
        Walker.Take();
        Want := 'Yes|60|R30;R49;';
        for Day := 50 to 60 do
            Want += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        Want += 'N(1)=0:60;';
        Got := Format(Host.Lines.Last()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take();
        if Got <> Want then
            Error('last: got [%1] want [%2]', Got, Want);
        Host.Close();
        Got := Walker.Take();
        if Got <> '' then
            Error('close: got [%1] want []', Got);
    end;
}
