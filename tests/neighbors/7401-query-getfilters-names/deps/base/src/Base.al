table 50100 "QFNB Base Row"
{
    fields
    {
        field(1; "Base Key"; Code[10]) { }
        field(2; "Base Text"; Text[30]) { Caption = 'Base Caption'; }
        field(3; "Base Two Languages"; Text[30]) { CaptionML = ENU = 'Base Two English', SVE = 'Base Two Swedish'; }
    }
    keys { key(PK; "Base Key") { } }
}
