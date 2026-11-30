table 71202 "IPO D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The AI Test Toolkit's "AIT Test Method Line" shape: a lookup FlowField on a Codeunit row's caption (al-runner issue 6924).
table 71204 "IPO D1 Line"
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

page 71205 "IPO D1 Page"
{
    Caption = 'IPO D1 Page Caption';
}

codeunit 71201 "IPO D1 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "IPO D1 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "IPO D1 Read";
    begin
        Put('OTHERCAP', R.Describe('OTHERCAP'));
    end;
}

codeunit 71203 "IPO D1 Read"
{
    Caption = 'IPO D1 Read Caption';

    procedure Describe(Kind: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        M: Record "CodeUnit Metadata";
        K: Record "Feature Key";
        L: Record "IPO D1 Line" temporary;
    begin
        case Kind of
            'OTHERCAP':
                begin
                    L."Codeunit ID" := 71223;
                    L.CalcFields("Codeunit Name");
                    exit(L."Codeunit Name");
                end;
        end;
        exit('No');
    end;
}
