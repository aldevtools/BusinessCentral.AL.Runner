table 71102 "IPD D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The AI Test Toolkit's "AIT Test Method Line" shape: a lookup FlowField on a Codeunit row's caption (al-runner issue 6924).
table 71104 "IPD D1 Line"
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

page 71105 "IPD D1 Page"
{
    Caption = 'IPD D1 Page Caption';
}

codeunit 71101 "IPD D1 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "IPD D1 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "IPD D1 Read";
    begin
        Put('CUCAP', R.Describe('CUCAP'));
        Put('CUNAME', R.Describe('CUNAME'));
    end;
}

codeunit 71103 "IPD D1 Read"
{
    Caption = 'IPD D1 Read Caption';

    procedure Describe(Kind: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        M: Record "CodeUnit Metadata";
        K: Record "Feature Key";
        L: Record "IPD D1 Line" temporary;
    begin
        case Kind of
            'CUCAP':
                begin
                    L."Codeunit ID" := 71103;
                    L.CalcFields("Codeunit Name");
                    exit(L."Codeunit Name");
                end;
            'CUNAME':
                begin
                    if O.Get(O."Object Type"::Codeunit, 71103) then
                        exit(O."Object Name" + '|' + Format(O."App Runtime Package ID"));
                end;
        end;
        exit('No');
    end;
}
