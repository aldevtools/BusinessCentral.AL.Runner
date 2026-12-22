tableextension 50700 "ALR Reason Ext Z" extends "Reason Code"
{
    // Two table extensions of ONE app both validate Reason Code.Description (see 50701). Name order (A before Z) and object id order (Z 50700 before A 50701) disagree on purpose.
    fields
    {
        field(50700; "ALR Trace"; Text[30])
        {
            Caption = 'ALR Trace';
            DataClassification = SystemMetadata;
        }
        field(50701; "ALR Mark Z"; Boolean)
        {
            Caption = 'ALR Mark Z';
            DataClassification = SystemMetadata;
        }
        modify(Description)
        {
            trigger OnAfterValidate()
            begin
                Rec."ALR Mark Z" := true;
                Rec."ALR Trace" += 'Z';
            end;
        }
    }
}


tableextension 50701 "ALR Reason Ext A" extends "Reason Code"
{
    // Second table extension of the same app on Reason Code.Description. Higher object id, so it runs second on BC.
    fields
    {
        field(50702; "ALR Mark A"; Boolean)
        {
            Caption = 'ALR Mark A';
            DataClassification = SystemMetadata;
        }
        modify(Description)
        {
            trigger OnAfterValidate()
            begin
                Rec."ALR Mark A" := true;
                Rec."ALR Trace" += 'A';
            end;
        }
    }
}
