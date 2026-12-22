table 71162 "IPD D4 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The AI Test Toolkit's "AIT Test Method Line" shape: a lookup FlowField on a Codeunit row's caption (al-runner issue 6924).
table 71164 "IPD D4 Line"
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

page 71165 "IPD D4 Page"
{
    Caption = 'IPD D4 Page Caption';
}

codeunit 71161 "IPD D4 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "IPD D4 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "IPD D4 Read";
    begin
        Put('LATERPAGE', R.Describe('LATERPAGE'));
        Put('LATERCU', R.Describe('LATERCU'));
    end;
}

codeunit 71163 "IPD D4 Read"
{
    Caption = 'IPD D4 Read Caption';

    procedure Describe(Kind: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        M: Record "CodeUnit Metadata";
        K: Record "Feature Key";
        L: Record "IPD D4 Line" temporary;
    begin
        case Kind of
            'LATERPAGE':
                begin
                    if O.Get(O."Object Type"::Page, 71185) then
                        exit('Yes');
                end;
            'LATERCU':
                begin
                    L."Codeunit ID" := 71180;
                    L.CalcFields("Codeunit Name");
                    exit(L."Codeunit Name");
                end;
        end;
        exit('No');
    end;
}
