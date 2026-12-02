table 71302 "IPC D1 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The AI Test Toolkit's "AIT Test Method Line" shape: a lookup FlowField on a Codeunit row's caption (al-runner issue 6924).
table 71304 "IPC D1 Line"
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

page 71305 "IPC D1 Page"
{
    Caption = 'IPC D1 Page Caption';
}

codeunit 71301 "IPC D1 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "IPC D1 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "IPC D1 Read";
    begin
        Put('OTHERCM', R.Describe('OTHERCM'));
    end;
}

codeunit 71303 "IPC D1 Read"
{
    Caption = 'IPC D1 Read Caption';

    procedure Describe(Kind: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        M: Record "CodeUnit Metadata";
        K: Record "Feature Key";
        L: Record "IPC D1 Line" temporary;
    begin
        case Kind of
            'OTHERCM':
                begin
                    if M.Get(71323) then
                        exit(M.Name);
                end;
        end;
        exit('No');
    end;
}
