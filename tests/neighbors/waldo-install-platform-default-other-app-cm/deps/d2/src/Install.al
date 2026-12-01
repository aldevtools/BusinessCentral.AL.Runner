table 71322 "IPC D2 Log"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Value; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The AI Test Toolkit's "AIT Test Method Line" shape: a lookup FlowField on a Codeunit row's caption (al-runner issue 6924).
table 71324 "IPC D2 Line"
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

page 71325 "IPC D2 Page"
{
    Caption = 'IPC D2 Page Caption';
}

codeunit 71321 "IPC D2 Install"
{
    Subtype = Install;

    local procedure Put(Code: Code[20]; Value: Text)
    var
        Log: Record "IPC D2 Log";
    begin
        Log."Code" := Code;
        Log.Value := Value;
        if Log.Insert() then;
    end;

    trigger OnInstallAppPerCompany()
    var
        R: Codeunit "IPC D2 Read";
    begin
    end;
}

codeunit 71323 "IPC D2 Read"
{
    Caption = 'IPC D2 Read Caption';

    procedure Describe(Kind: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        M: Record "CodeUnit Metadata";
        K: Record "Feature Key";
        L: Record "IPC D2 Line" temporary;
    begin
        case Kind of
        end;
        exit('No');
    end;
}
