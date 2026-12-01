table 71122 "IPD D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The AI Test Toolkit's "AIT Test Method Line" shape: a lookup FlowField on a Codeunit row's caption (al-runner issue 6924).
table 71124 "IPD D2 Line"
{
    fields
    {
        field(1; "Codeunit ID"; Integer) { }
        field(2; "Codeunit Name"; Text[249])
        {
            FieldClass = FlowField;
            CalcFormula = lookup(AllObjWithCaption."Object Caption" where("Object Type" = const(Codeunit), "Object ID" = field("Codeunit ID")));
        }
    }
    keys { key(PK; "Codeunit ID") { Clustered = true; } }
}

page 71125 "IPD D2 Page"
{
    Caption = 'IPD D2 Page Caption';
}

codeunit 71121 "IPD D2 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "IPD D2 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "IPD D2 Read";
    begin
        Put('PAGECAP', R.Describe('PAGECAP'));
        Put('BYNAME', R.Describe('BYNAME'));
    end;
}

codeunit 71123 "IPD D2 Read"
{
    Caption = 'IPD D2 Read Caption';

    procedure Describe(Kind: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        M: Record "CodeUnit Metadata";
        K: Record "Feature Key";
        L: Record "IPD D2 Line" temporary;
    begin
        case Kind of
            'PAGECAP':
                begin
                    if Cap.Get(Cap."Object Type"::Page, 71125) then
                        exit(Cap."Object Caption" + '|' + Cap."Object Subtype" + '|' + Format(Cap."App ID"));
                end;
            'BYNAME':
                begin
                    O.SetRange("Object Type", O."Object Type"::Table);
                    O.SetRange("Object Name", 'IPD D2 Log');
                    exit(Format(O.Count()));
                end;
        end;
        exit('No');
    end;
}
