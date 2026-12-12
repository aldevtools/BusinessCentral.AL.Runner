// Install code runs Page.Run and Page.RunModal with a record of an unrelated table on a sourceless List, on a page without triggers
// and on one with OnOpenPage. The install rule decides first on both binaries (the tests read what the install code stored).
table 50951 "PRI Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 50952 "PRI List Plain" { PageType = List; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50953 "PRI List Trigger" { PageType = List; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } trigger OnOpenPage() begin Txt := 'x'; end; var Txt: Text; }
table 50954 "PRI Install Out" { fields { field(1; Id; Code[20]) { } field(2; Txt; Text[250]) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50955 "PRI Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Out: Record "PRI Install Out"; Row: Record "PRI Row";
    begin
        Out.DeleteAll();
        Put('RunPlain', TryRunPlain(Row)); Put('RunModalPlain', TryRunModalPlain(Row));
        Put('RunTrig', TryRunTrig(Row)); Put('RunModalTrig', TryRunModalTrig(Row));
    end;
    local procedure Put(K: Code[20]; Ok: Boolean)
    var Out: Record "PRI Install Out";
    begin
        Out.Id := K; Out.Txt := Format(Ok) + '|' + GetLastErrorCode() + '|' + GetLastErrorText(); Out.Insert();
    end;
    [TryFunction] local procedure TryRunPlain(var Row: Record "PRI Row") begin Page.Run(Page::"PRI List Plain", Row); end;
    [TryFunction] local procedure TryRunModalPlain(var Row: Record "PRI Row") begin Page.RunModal(Page::"PRI List Plain", Row); end;
    [TryFunction] local procedure TryRunTrig(var Row: Record "PRI Row") begin Page.Run(Page::"PRI List Trigger", Row); end;
    [TryFunction] local procedure TryRunModalTrig(var Row: Record "PRI Row") begin Page.RunModal(Page::"PRI List Trigger", Row); end;
}
codeunit 50956 "PRI Install Read"
{
    Subtype = Test;
    [Test] procedure Install_RunPlainRec() var Out: Record "PRI Install Out"; begin Out.Get('RunPlain'); Error('MEASURED install %1', Out.Txt); end;
    [Test] procedure Install_RunModalPlainRec() var Out: Record "PRI Install Out"; begin Out.Get('RunModalPlain'); Error('MEASURED install %1', Out.Txt); end;
    [Test] procedure Install_RunTriggerPageRec() var Out: Record "PRI Install Out"; begin Out.Get('RunTrig'); Error('MEASURED install %1', Out.Txt); end;
    [Test] procedure Install_RunModalTriggerPageRec() var Out: Record "PRI Install Out"; begin Out.Get('RunModalTrig'); Error('MEASURED install %1', Out.Txt); end;
}
codeunit 50957 "PRI Control"
{
    Subtype = Test;
    [Test] procedure Control_Passes() begin end;
}
