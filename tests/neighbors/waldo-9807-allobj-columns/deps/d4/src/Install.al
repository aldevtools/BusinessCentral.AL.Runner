table 68042 "AOC D4 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 68041 "AOC D4 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "AOC D4 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "AOC D4 Read";
    begin
        Put('NAME', R.Describe('NAME'));
        Put('CAP', R.Describe('CAP'));
        Put('PLAT', R.Describe('PLAT'));
        Put('COMP', R.Describe('COMP'));
    end;
}

codeunit 68043 "AOC D4 Read"
{
    // RetenPolAllowedTblImpl.ModuleOwnsTable: AllObj.Get(Table, id), Object Name and App Runtime Package ID.
    procedure Describe(Kind: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
    begin
        case Kind of
            'NAME':
                if O.Get(O."Object Type"::Table, 68042) then
                    exit(O."Object Name" + '|' + Format(O."App Runtime Package ID"));
            'CAP':
                // IsAllowedTable: AllObjWithCaption.Get(Table, id); here the TableData row and its other columns.
                if Cap.Get(Cap."Object Type"::TableData, 68042) then
                    exit(Cap."Object Caption" + '|' + Cap."Object Subtype" + '|' + Format(Cap."App ID") + '|' + Cap."AL Namespace");
            'PLAT':
                if O.Get(O."Object Type"::Table, 2000000038) then
                    exit(O."Object Name" + '|' + O."AL Namespace" + '|' + Format(O."App Package ID") + '|' + Format(O."App Runtime Package ID"));
            'COMP':
                if Cap.Get(Cap."Object Type"::Table, 2000000006) then
                    exit(Cap."Object Caption" + '|' + Format(Cap."App ID"));
        end;
        exit('No');
    end;
}
