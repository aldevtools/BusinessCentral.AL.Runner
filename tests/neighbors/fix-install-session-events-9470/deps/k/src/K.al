// K: per-company install code only; installed after D, E and F (dependency path K -> F -> E -> D).
codeunit 52968 "IS K Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('K install per company');
    end;
}
