table 71142 "IPD D3 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The AI Test Toolkit's "AIT Test Method Line" shape: a lookup FlowField on a Codeunit row's caption (al-runner issue 6924).
table 71144 "IPD D3 Line"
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

page 71145 "IPD D3 Page"
{
    Caption = 'IPD D3 Page Caption';
}

codeunit 71141 "IPD D3 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "IPD D3 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "IPD D3 Read";
    begin
        Put('CMOWN', R.Describe('CMOWN'));
        Put('FKCANTRY', R.Describe('FKCANTRY'));
    end;
}

codeunit 71143 "IPD D3 Read"
{
    Caption = 'IPD D3 Read Caption';

    procedure Describe(Kind: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        M: Record "CodeUnit Metadata";
        K: Record "Feature Key";
        L: Record "IPD D3 Line" temporary;
    begin
        case Kind of
            'CMOWN':
                begin
                    if M.Get(71143) then
                        exit(M.Name + '|' + Format(M.SingleInstance) + '|' + Format(M.SubType));
                end;
            'FKCANTRY':
                begin
                    K.SetRange("Can Try", true);
                    exit(Format(K.Count()));
                end;
        end;
        exit('No');
    end;
}
